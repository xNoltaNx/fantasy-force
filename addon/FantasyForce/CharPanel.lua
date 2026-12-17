-- FantasyForce: the character panel (/ff char, a key binding, the FF window's button, or beside the game's own character
-- window). Your gear by slot (its rarity colour, item level and enchant), a chevron on each slot Enchanting can enchant
-- (amber when it has none; its tip: the best enchants on Forever today for your class and role, who in the guild can make
-- each, and Request, which opens the Crafting tab's request wizard), your stats with your class's best at the top, and
-- the hero page (your 3D model against your race's painting, in your spec's light and your RP voice's mood) with Hero
-- View. Its data (enchants by slot and role, stats by class, the looks) is CharData.lua's, each line's source in
-- docs/research/char-panel-data.md. Loaded after FantasyForce.lua, which hands it its pieces (ns.ff, ns.ffx).
-- Nothing of the game's is written, hooked or replaced: its character window is only read (shown or not). Hero View
-- alone hides UIParent and moves the camera, and puts both back.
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

-- The hero page's look: the race's painting, the spec's light and effects (the class's when no spec), the voice's mood.
function C.look()
  local D = ns.charData
  local class, spec, voice = C.class(), C.spec(), C.voice()
  local token = C.race()
  local art = D.RACE_ART[token] or (token:find("Sky") and D.RACE_ART.Skyborne) or D.RACE_ART.neutral
  local byClass = D.SPEC_LOOK[class] or {}
  local fx = (spec and byClass[spec]) or D.CLASS_LOOK[class] or D.CLASS_LOOK.default
  return { art = art, fx = fx, mood = D.MOODS[voice or "neutral"], spec = spec, voice = voice, class = class, race = token }
end

-- --------------------------------------------------------------- the look --
local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
local floor, sin, cos, pi, random = math.floor, math.sin, math.cos, math.pi, math.random
C.W, C.H, C.TOP = 1010, 640, -62
C.HERO_W, C.GEAR_W, C.ROW_H, C.TITLE_H = 392, 330, 30, 118
-- a reading page: charcoal, off-white text, one warm gold
C.INK = {
  page = { 0.094, 0.098, 0.11, 1 }, well = { 0.063, 0.065, 0.074, 1 }, side = { 0.125, 0.13, 0.145, 1 },
  tip = { 0.11, 0.104, 0.097, 1 }, edge = { 0.62, 0.5, 0.26, 0.55 }, stripe = { 1, 1, 1, 0.035 },
  row = { 0.12, 0.12, 0.13 }, -- the lightest a gear row gets (striped, under the mouse): rarity colours are lifted to read on it
  text = { 0.93, 0.9, 0.85 }, quiet = { 0.66, 0.64, 0.6 }, gold = { 1, 0.82, 0.45 }, amber = { 1, 0.64, 0.24 },
  green = { 0.36, 0.93, 0.46 },
}
C.FONT = { body = MEDIA .. "CharBody.ttf", heading = MEDIA .. "CharHeading.ttf" }

-- Our two fonts at a size, made once (CreateFont); the game's own font if ours won't load.
C.fonts = {}
function C.font(kind, size)
  local key = kind .. size
  if C.fonts[key] then return C.fonts[key] end
  local fo = try(CreateFont, "FantasyForceChar" .. (kind == "heading" and "Heading" or "Body") .. size)
  if fo then
    local ok, set = pcall(fo.SetFont, fo, C.FONT[kind], size, "")
    if not ok or set == false then pcall(fo.SetFont, fo, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "") end
    pcall(fo.SetShadowColor, fo, 0, 0, 0, 0.85)
    pcall(fo.SetShadowOffset, fo, 1, -1)
  end
  C.fonts[key] = fo or GameFontHighlight
  return C.fonts[key]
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

-- A fade from c at alpha a to clear: "up" (a at the bottom), "down", "right" (a at the left) or "left".
local function fadeTex(parent, layer, sub, c, a, way)
  local t = tex(parent, layer, sub, "Interface\\Buttons\\WHITE8X8")
  local solid, clear = CreateColor and CreateColor(c[1], c[2], c[3], a), CreateColor and CreateColor(c[1], c[2], c[3], 0)
  local ok = solid and t.SetGradient and pcall(t.SetGradient, t, (way == "up" or way == "down") and "VERTICAL" or "HORIZONTAL",
    (way == "up" or way == "right") and solid or clear, (way == "up" or way == "right") and clear or solid)
  if not ok then t:SetColorTexture(c[1], c[2], c[3], a * 0.5) end
  return t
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

-- --------------------------------------------------------------- the frame --
function C.make()
  if C.frame then return C.frame end
  local f = ui.makeChrome("CharPanel", "Character", C.W, C.H, true)
  if not f then return nil end
  C.frame = f
  if f.ffPortrait then ui.setPortrait(f, MEDIA .. "Icon") end
  C.grip = ui.sizeGrip(f, "CharPanel")
  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, C.TOP)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  ui.panel(page, { fill = C.INK.page }, 0)
  C.page = page
  local pageH = C.H + C.TOP - 6
  local statsX = C.HERO_W + C.GEAR_W + 16
  C.statsX = statsX
  C.makeHeader(f)
  C.makeHero(page, 2, -2, C.HERO_W, pageH - 4)
  C.makeGear(page, C.HERO_W + 8, -2, C.GEAR_W, pageH - 4)
  C.makeStats(page, statsX, -2, C.W - 12 - statsX - 2, pageH - 4)
  C.makeTip(f)
  f:SetScript("OnShow", function()
    if not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_OPEN", 839) end
    pcall(C.refresh)
  end)
  f:SetScript("OnHide", function()
    if not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_CLOSE", 840) end
    x.hideTooltip()
    C.hideTip(true)
  end)
  ui.closeOnEscape(f, true)
  return f
end

-- The header band beside the window's portrait: the switch that opens the panel with the game's character window.
function C.makeHeader(f)
  local b = ui.toggleIcon(f, 20, function(t) t:SetTexture("Interface\\Icons\\INV_Chest_Cloth_17") end,
    "Open with your character window",
    function() return C.settings().withCharacter and "On: it opens beside the game's character window. Click: off."
      or "Off. Click: it opens beside the game's character window (C) too." end,
    function() C.setWithCharacter(not C.settings().withCharacter) end)
  if b then b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -30) end
  C.autoButton = b
end

-- ---------------------------------------------------------------- the hero --
-- The hero page: the name, then the character full length against its race's painting, lit and dressed in its spec's
-- colours and effects, with its RP voice's mood. The 3D model is the game's (a model frame of ours, SetUnit "player");
-- every model call goes through pcall, so a client without one only loses that touch.
C.POSES = {
  { key = "ready", name = "Ready", icon = "Interface\\Icons\\Ability_Warrior_OffensiveStance", emote = "SALUTE" },
  { key = "casting", name = "Casting", anim = 52, icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", emote = "FLEX", glow = 1.5 },
  { key = "roar", name = "Battle roar", anim = 55, icon = "Interface\\Icons\\Ability_Warrior_BattleShout", emote = "ROAR" },
  { key = "idle", name = "Idle", anim = 0, icon = "Interface\\Icons\\Spell_Nature_Sleep", emote = "SALUTE" },
}
C.HERO = { facing = 0.45, pitch = -0.12, zoom = 1, minZoom = 0.78, maxZoom = 1.2 }
-- how strong the added light is (rays, glow, bursts, particles): soft and subdued, never a glare (the Director, 17 Dec:
-- "soft subdued heroic paintings not hyper hdr")
C.SOFT = 0.6
-- the game's stances by what's in the hands: a two-hander, a one-hander, nothing
C.READY = { ["2h"] = 27, weapon = 26, none = 25 }

-- This character's hero settings (pose, zoom), kept per character.
function C.heroState()
  local s = C.settings()
  if type(s.hero) ~= "table" then s.hero = {} end
  local me = x.readName()
  if type(s.hero[me]) ~= "table" then s.hero[me] = {} end
  local h = s.hero[me]
  if not h.pose then h.pose = "ready" end
  h.zoom = math.max(C.HERO.minZoom, math.min(C.HERO.maxZoom, num(h.zoom, C.HERO.zoom)))
  return h
end

function C.pose()
  local key = C.heroState().pose
  for i, p in ipairs(C.POSES) do if p.key == key then return p, i end end
  return C.POSES[1], 1
end

function C.makeHero(page, l, t, w, h)
  local hero = x.newFrame("Frame", nil, page)
  hero:SetPoint("TOPLEFT", page, "TOPLEFT", l, t)
  hero:SetSize(w, h)
  C.hero = hero
  hero.name = C.text(hero, "heading", 24, C.INK.gold)
  hero.name:SetPoint("TOPLEFT", hero, "TOPLEFT", 10, -6)
  hero.name:SetWidth(w - 20)
  try(hero.name.SetWordWrap, hero.name, false)
  hero.epithet = C.text(hero, "heading", 13, C.INK.gold)
  hero.epithet:SetPoint("TOPLEFT", hero.name, "BOTTOMLEFT", 1, -1)
  hero.line = C.text(hero, "body", 13, C.INK.text)
  hero.rank = C.text(hero, "body", 12, C.INK.quiet)
  hero.glance = C.text(hero, "body", 11, C.INK.quiet)
  hero.rank:SetPoint("TOPLEFT", hero.line, "BOTTOMLEFT", 0, -3)
  hero.glance:SetPoint("TOPLEFT", hero.rank, "BOTTOMLEFT", 0, -3)

  local box = x.newFrame("Frame", nil, hero)
  box:SetPoint("TOPLEFT", hero, "TOPLEFT", 0, -C.TITLE_H)
  box:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", 0, 0)
  C.box = box
  local bw, bh = w, h - C.TITLE_H
  C.boxW, C.boxH = bw, bh
  -- behind the model: the painting, its fog, the spec's rays and glow, the rune ring, the floor's shadow
  box.art = tex(box, "BACKGROUND", -8)
  box.art:SetAllPoints(box)
  box.grade = tex(box, "BACKGROUND", -6, "Interface\\Buttons\\WHITE8X8")
  box.grade:SetAllPoints(box)
  box.haze = fadeTex(box, "BACKGROUND", -5, { 1, 1, 1 }, 0.5, "up")
  box.haze:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0)
  box.haze:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
  box.haze:SetHeight(bh * 0.55)
  local fx = ns.favorsFx and ns.favorsFx.MEDIA or MEDIA
  -- everything drawn over the painting stays inside the box: what's on frames of its own is clipped where the game can
  -- (SetClipsChildren), and the rays are cut to the box: their fan's centre a little below its top, as if the fan
  -- were 1.5 times the box's width
  try(box.SetClipsChildren, box, true)
  box.rays = tex(box, "BORDER", 0, fx .. "FavorRays", "ADD")
  box.rays:SetAllPoints(box)
  local span = bw * 1.5
  box.rays:SetTexCoord(0.5 - bw / 2 / span, 0.5 + bw / 2 / span, 0.5 - bh * 0.18 / span, 0.5 + bh * 0.82 / span)
  box.glow = tex(box, "BORDER", 1, fx .. "FavorGlow", "ADD")
  box.glow:SetSize(bw * 0.8, bh * 0.85)
  box.glow:SetPoint("CENTER", box, "CENTER", 0, 4)
  box.burst = tex(box, "BORDER", 2, fx .. "FavorRing", "ADD")
  box.burst:SetPoint("CENTER", box, "CENTER", 0, 10)
  box.burst:Hide()
  box.runes = tex(box, "ARTWORK", 0, MEDIA .. "CharRunes", "ADD")
  box.runes:SetSize(bw * 0.72, bw * 0.2)
  box.runes:SetPoint("CENTER", box, "BOTTOM", 0, 44)
  box.floor = tex(box, "ARTWORK", 1, fx .. "FavorGlow")
  box.floor:SetVertexColor(0, 0, 0, 0.8)
  box.floor:SetSize(bw * 0.62, 46)
  box.floor:SetPoint("CENTER", box, "BOTTOM", 0, 40)
  -- the vignette: dark edges, darker at the foot
  local black = { 0, 0, 0 }
  box.vTop = fadeTex(box, "ARTWORK", 3, black, 0.7, "down")
  box.vTop:SetPoint("TOPLEFT") box.vTop:SetPoint("TOPRIGHT") box.vTop:SetHeight(bh * 0.22)
  box.vBottom = fadeTex(box, "ARTWORK", 3, black, 0.85, "up")
  box.vBottom:SetPoint("BOTTOMLEFT") box.vBottom:SetPoint("BOTTOMRIGHT") box.vBottom:SetHeight(bh * 0.2)
  box.vLeft = fadeTex(box, "ARTWORK", 3, black, 0.65, "right")
  box.vLeft:SetPoint("TOPLEFT") box.vLeft:SetPoint("BOTTOMLEFT") box.vLeft:SetWidth(bw * 0.2)
  box.vRight = fadeTex(box, "ARTWORK", 3, black, 0.65, "left")
  box.vRight:SetPoint("TOPRIGHT") box.vRight:SetPoint("BOTTOMRIGHT") box.vRight:SetWidth(bw * 0.2)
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
  for i = 1, 2 do
    local m = tex(box.front, "ARTWORK", 0, MEDIA .. "CharWisp")
    m:SetSize(bw * 0.7, 70)
    box.mist[i] = m
  end
  local rim = x.newFrame("Frame", nil, box)
  rim:SetAllPoints(box)
  try(rim.SetFrameLevel, rim, num(try(box.GetFrameLevel, box), 1) + 8)
  edge(rim, { 0.12, 0.09, 0.04, 1 }, 1, 0)
  edge(rim, C.INK.gold, 2, 1)
  edge(rim, { 0.62, 0.5, 0.26, 0.9 }, 1, 3)
  box.rim = rim
  -- the buttons: the pose (a click goes to the next), and Hero View
  C.poseButton = ui.iconButton(rim, C.POSES[1].icon, 26, function() return "Pose: " .. C.pose().name end,
    function()
      local _, i = C.pose()
      return "Click: " .. C.POSES[i % #C.POSES + 1].name .. ". Kept for this character."
    end, function(self)
      C.nextPose()
      local onEnter = self:GetScript("OnEnter")
      if onEnter then onEnter(self) end
    end)
  if C.poseButton then C.poseButton:SetPoint("TOPRIGHT", rim, "TOPRIGHT", -10, -10) end
  C.viewButton = ui.iconButton(rim, "Interface\\Icons\\Spell_Holy_MindVision", 26, "Hero View", function()
    if try(InCombatLockdown) then return "Not in a fight." end
    return "See your character in the world, in the game's own light: the interface hides and the camera turns to you. "
      .. "A click, Escape, moving or a fight brings everything back as it was."
  end, function() C.heroView(true) end)
  if C.viewButton then C.viewButton:SetPoint("TOPRIGHT", rim, "TOPRIGHT", -10, -42) end
  -- the particles
  C.parts = { list = {}, clock = 0, spawn = 0 }
  hero:SetScript("OnUpdate", function(_, elapsed) pcall(C.heroTick, elapsed or 0) end)
end

-- The model: a dress-up model shows what you wear and can draw your weapons; a plain player model if not.
function C.makeModel(box)
  local m
  for _, kind in ipairs({ "DressUpModel", "PlayerModel" }) do
    local ok, made = pcall(CreateFrame, kind, nil, box)
    if ok and made then m = made break end
  end
  if not m then return nil end
  m:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -8)
  m:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -8, 26)
  try(m.SetFrameLevel, m, num(try(box.GetFrameLevel, box), 1) + 3)
  try(m.EnableMouse, m, true)
  try(m.EnableMouseWheel, m, true)
  m:SetScript("OnMouseDown", function(_, button)
    if button ~= "RightButton" then C.drag = { x = cursorX(), facing = C.facing or C.HERO.facing } end
  end)
  m:SetScript("OnMouseUp", function()
    C.drag = nil
    C.returnAt = now() + 1.2
  end)
  m:SetScript("OnMouseWheel", function(_, delta)
    local s = C.heroState()
    s.zoom = math.max(C.HERO.minZoom, math.min(C.HERO.maxZoom, s.zoom - num(delta, 0) * 0.05))
    pcall(m.SetCamDistanceScale, m, s.zoom)
  end)
  ui.tip(m, "Your character", "Drag to turn, the mouse wheel to come closer. It turns back to face you when you let go.")
  C.model = m
  return m
end

-- Light, fog and pose on the model: a warm key light from low in front, the spec's colour all round (one light is all
-- a model frame has), the painting's colour as a light fog, and the pose's animation, weapons drawn.
function C.dressModel()
  local m = C.model
  if not m then return end
  local look, pose = C.look(), C.pose()
  pcall(m.SetUnit, m, "player")
  pcall(m.SetSheathed, m, false)
  pcall(m.SetPortraitZoom, m, 0)
  pcall(m.SetCamDistanceScale, m, C.heroState().zoom)
  pcall(m.SetPosition, m, 0, 0, 0)
  C.facing = C.facing or C.HERO.facing
  pcall(m.SetFacing, m, C.facing)
  pcall(m.SetPitch, m, C.HERO.pitch)
  local key, tint, mood = look.mood.key or { 1, 0.86, 0.66 }, look.fx.tint, look.mood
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
  local fog = look.art.fog
  pcall(m.SetFogColor, m, fog[1], fog[2], fog[3])
  pcall(m.SetFogNear, m, 4)
  pcall(m.SetFogFar, m, 28)
  C.playPose()
end

function C.readyAnim()
  for _, r in ipairs(C.gear()) do
    if r.key == "mainhand" then return C.READY[r.item and r.kind or "none"] or C.READY.weapon end
  end
  return C.READY.none
end

function C.playPose()
  local m, pose = C.model, C.pose()
  if not m then return end
  pcall(m.SetAnimation, m, pose.anim or C.readyAnim())
  C.poseAt = now()
end

function C.nextPose()
  local _, i = C.pose()
  C.heroState().pose = C.POSES[i % #C.POSES + 1].key
  C.drawHero()
end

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
    -- a battle roar now and then, the ready stance between
    local pose = C.pose()
    if pose.key == "roar" and C.poseAt then
      local since = t - C.poseAt
      if since > 2 and not C.roarDone then C.roarDone = true pcall(m.SetAnimation, m, C.readyAnim()) end
      if since > 8 then C.roarDone = false C.playPose() end
    end
  end
  local look, box = C.lookNow, C.box
  local mood = look.mood
  C.parts.clock = C.parts.clock + elapsed
  local clock = C.parts.clock
  -- the rays breathe slowly (they're cut to the box, so they don't turn)
  box.rays:SetAlpha((C.raysAlpha or 0) * (0.8 + 0.2 * sin(clock * 0.35 * (mood.speed or 1))))
  if box.runes:IsShown() then box.runes:SetRotation(-clock * 0.12) end
  for i, mi in ipairs(box.mist) do
    if mi:IsShown() then
      local dx = sin(clock * 0.07 * (mood.speed or 1) + i * 2.1) * C.boxW * 0.06
      mi:ClearAllPoints()
      mi:SetPoint("CENTER", box, "BOTTOM", dx + (i == 1 and -20 or 20), 30 + i * 6)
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
  local D = ns.charData
  local epithet = look.voice and D.EPITHETS[look.voice]
  hero.epithet:SetText(epithet or "")
  hero.line:ClearAllPoints()
  hero.line:SetPoint("TOPLEFT", epithet and hero.epithet or hero.name, "BOTTOMLEFT", epithet and -1 or 1, -3)
  hero.line:SetText("Level " .. level .. " " .. raceName .. " " .. (look.spec and (look.spec .. " ") or "") .. className)
  local guild, rank = try(GetGuildInfo, "player")
  hero.rank:SetText(guild and (str(rank) ~= "" and (rank .. " of " .. guild) or guild) or "")
  local ilvl, n = 0, 0
  for _, r in ipairs(C.gear()) do
    if r.item and r.item.level and r.key ~= "ranged" then ilvl, n = ilvl + r.item.level, n + 1 end
  end
  local health, mana = try(UnitHealthMax, "player"), try(UnitPowerMax, "player", 0)
  local parts = {}
  if health then parts[#parts + 1] = health .. " health" end
  if mana and num(mana, 0) > 0 then parts[#parts + 1] = mana .. " mana" end
  if n > 0 then parts[#parts + 1] = "item level " .. floor(ilvl / n + 0.5) end
  hero.glance:SetText(table.concat(parts, "  \194\183  "))
  -- the painting, cropped to the box, and over it the spec's grade and the painting's haze
  -- the file holds the picture already cut to the box's shape (392 x 450), squeezed into 512 x 512 (Media/SOURCES.md)
  box.art:SetTexture(MEDIA .. art.file)
  box.art:SetTexCoord(0, 1, 0, 1)
  local g = fx.grade or { 0, 0, 0, 0 }
  box.grade:SetVertexColor(g[1], g[2], g[3], (g[4] or 0.15) * (mood.grade or 1))
  local fog = art.fog
  box.haze:SetVertexColor(fog[1], fog[2], fog[3], 0.35)
  local rim = mood.rim or fx.tint
  box.rays:SetVertexColor(fx.raysTint and fx.raysTint[1] or rim[1], fx.raysTint and fx.raysTint[2] or rim[2], fx.raysTint and fx.raysTint[3] or rim[3])
  C.raysAlpha = math.min(1, (fx.rays or 0.2) * (mood.rays or 1) * C.SOFT)
  box.rays:SetAlpha(C.raysAlpha)
  box.glow:SetVertexColor(rim[1], rim[2], rim[3])
  box.glow:SetAlpha(math.min(1, (fx.glow or 0.35) * (C.pose().glow or 1) * (mood.bright or 1) * C.SOFT))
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
  if C.viewButton then
    local fight = try(InCombatLockdown) and true or false
    try(C.viewButton.icon.SetDesaturated, C.viewButton.icon, fight)
  end
  C.dressModel()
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
  for i = 1, #ns.charData.SLOTS do g.rows[i] = C.gearRow(g, i, w - 8) end
  C.gearView = g
end

function C.gearRow(g, i, w)
  local row = x.newFrame("Button", nil, g)
  row:SetSize(w, C.ROW_H)
  row:SetPoint("TOPLEFT", g, "TOPLEFT", 4, -34 - (i - 1) * C.ROW_H)
  if i % 2 == 0 then
    local s = tex(row, "BACKGROUND", 0, "Interface\\Buttons\\WHITE8X8")
    s:SetAllPoints(row)
    s:SetVertexColor(1, 1, 1, C.INK.stripe[4])
  end
  local hl = tex(row, "HIGHLIGHT", 0, "Interface\\Buttons\\WHITE8X8")
  hl:SetAllPoints(row)
  hl:SetVertexColor(1, 1, 1, 0.07)
  row.slot = C.text(row, "body", 10, C.INK.quiet)
  row.slot:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.slot:SetWidth(60)
  row.icon = tex(row, "ARTWORK", 0)
  row.icon:SetSize(24, 24)
  row.icon:SetPoint("LEFT", row, "LEFT", 68, 0)
  row.border = tex(row, "ARTWORK", 1, "Interface\\Common\\WhiteIconFrame")
  row.border:SetAllPoints(row.icon)
  row.name = C.text(row, "body", 13)
  row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 99, -2)
  row.name:SetWidth(w - 99 - 62)
  try(row.name.SetWordWrap, row.name, false)
  row.sub = C.text(row, "body", 11)
  row.sub:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 99, 3)
  row.sub:SetWidth(w - 99 - 40)
  try(row.sub.SetWordWrap, row.sub, false)
  row.level = C.text(row, "body", 11, C.INK.quiet)
  row.level:SetPoint("TOPRIGHT", row, "TOPRIGHT", -26, -4)
  row.level:SetJustifyH("RIGHT")
  local ch = x.newFrame("Button", nil, row)
  ch:SetSize(20, 20)
  ch:SetPoint("RIGHT", row, "RIGHT", -3, 0)
  ch.icon = tex(ch, "ARTWORK", 0, MEDIA .. "CharChevron")
  ch.icon:SetAllPoints(ch)
  local chl = tex(ch, "HIGHLIGHT", 0, MEDIA .. "CharChevron", "ADD")
  chl:SetAllPoints(ch)
  ch:SetScript("OnEnter", function() C.showTip(row, false) end)
  ch:SetScript("OnLeave", function() C.leaveTip() end)
  ch:SetScript("OnClick", function() C.showTip(row, C.tipPinned ~= row or not C.tipView:IsShown()) end)
  row.chevron = ch
  row:SetScript("OnEnter", function(self)
    local tt = GameTooltip
    if not tt or not self.data then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if not (self.data.item and try(tt.SetInventoryItem, tt, "player", self.data.slot)) then
      try(tt.SetText, tt, self.data.label)
      local r, g2, b = ui.quiet()
      try(tt.AddLine, tt, "Nothing worn here", r, g2, b)
    end
    try(tt.Show, tt)
  end)
  row:SetScript("OnLeave", x.hideTooltip)
  row:SetScript("OnClick", function(self)
    if x.shiftDown() and self.data and self.data.item then x.linkInChat(self.data.item.link) end
  end)
  return row
end

function C.drawGear()
  local g = C.gearView
  if not g then return end
  local rows = C.gear()
  local missing = 0
  for i, r in ipairs(rows) do
    local row = g.rows[i]
    row.data = r
    row.slot:SetText(r.label)
    if r.item then
      row.icon:SetTexture(r.item.icon or x.QUESTION_ICON)
      try(row.icon.SetDesaturated, row.icon, false)
      row.icon:SetAlpha(1)
      local cr, cg, cb = quality(r.item.quality)
      row.border:SetVertexColor(cr, cg, cb, r.item.quality and r.item.quality >= 2 and 1 or 0.35)
      row.border:Show()
      row.name:SetText(r.item.name or "")
      row.name:SetTextColor(cr, cg, cb)
      row.level:SetText(r.item.level and tostring(r.item.level) or "")
    else
      local _, empty = try(GetInventorySlotInfo, ({ head = "HeadSlot", neck = "NeckSlot", shoulder = "ShoulderSlot",
        back = "BackSlot", chest = "ChestSlot", wrist = "WristSlot", hands = "HandsSlot", waist = "WaistSlot", legs = "LegsSlot",
        feet = "FeetSlot", finger1 = "Finger0Slot", finger2 = "Finger1Slot", trinket1 = "Trinket0Slot", trinket2 = "Trinket1Slot",
        mainhand = "MainHandSlot", offhand = "SecondaryHandSlot", ranged = "RangedSlot" })[r.key])
      row.icon:SetTexture(empty or x.QUESTION_ICON)
      try(row.icon.SetDesaturated, row.icon, true)
      row.icon:SetAlpha(0.45)
      row.border:Hide()
      row.name:SetText("Empty")
      row.name:SetTextColor(C.INK.quiet[1], C.INK.quiet[2], C.INK.quiet[3])
      row.level:SetText("")
    end
    if r.missing then
      missing = missing + 1
      row.sub:SetText("No enchant")
      row.sub:SetTextColor(C.INK.amber[1], C.INK.amber[2], C.INK.amber[3])
    elseif r.enchantText then
      row.sub:SetText(r.enchantText)
      row.sub:SetTextColor(C.INK.green[1], C.INK.green[2], C.INK.green[3])
    else
      row.sub:SetText("")
    end
    -- the name sits in the middle when there's no second line
    row.name:ClearAllPoints()
    if row.sub:GetText() == "" then row.name:SetPoint("LEFT", row, "LEFT", 99, 0)
    else row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 99, -2) end
    if r.enchantable and r.item then
      local c = r.missing and C.INK.amber or C.INK.gold
      row.chevron.icon:SetVertexColor(c[1], c[2], c[3], r.missing and 1 or 0.7)
      row.chevron:Show()
    else
      row.chevron:Hide()
    end
  end
  if missing > 0 then
    g.summary:SetText(missing == 1 and "1 enchant missing" or (missing .. " enchants missing"))
  else
    g.summary:SetText("")
  end
end

-- -------------------------------------------------------------- the chevron --
-- The tip by a slot's chevron: the best enchants for your class and role there, what each gives, where its formula
-- comes from, who in the guild can make it, and Request. Hovering shows it; a click keeps it open (for Request).
C.TIP_W = 250 -- the stats column's width, less a margin: the tip lies over it
function C.makeTip(f)
  local p = x.newFrame("Frame", "FantasyForceCharTip", f)
  p:SetSize(C.TIP_W, 200)
  try(p.SetFrameStrata, p, "DIALOG")
  try(p.EnableMouse, p, true)
  ui.panel(p, { fill = C.INK.tip, edge = C.INK.gold }, 0)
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
  p:SetScript("OnEnter", function() C.tipHover = true end)
  p:SetScript("OnLeave", function() C.tipHover = false C.leaveTip() end)
  p:Hide()
  C.tipView = p
end

local function tipEntry(p, i)
  local e = p.entries[i]
  if e then return e end
  e = {}
  e.name = C.text(p, "body", 13, C.INK.text)
  e.name:SetWidth(C.TIP_W - 24 - 84) -- clear of Request beside it
  try(e.name.SetWordWrap, e.name, false)
  e.effect = C.text(p, "body", 12, C.INK.green)
  e.source = C.text(p, "body", 11, C.INK.quiet)
  e.source:SetWidth(C.TIP_W - 24)
  try(e.source.SetSpacing, e.source, 2)
  e.who = C.text(p, "body", 11, C.INK.text)
  e.who:SetWidth(C.TIP_W - 24)
  e.ask = ui.button(p, 0, 0, 76, "Request", function() if e.data then C.requestEnchant(e.data) end end,
    "Ask the guild's enchanters for it: the Crafting tab's request, with this enchant picked.")
  if e.ask then e.ask:SetHeight(20) end
  p.entries[i] = e
  return e
end

function C.requestEnchant(e)
  C.hideTip(true)
  if not C.ask(e) then ns.print(e.name .. ": nobody in the guild has shared this formula yet.") end
end

function C.showTip(row, pin)
  local p, r = C.tipView, row.data
  if not p or not r or not r.kind then return end
  if C.tipPinned and C.tipPinned ~= row and not pin then return end -- a kept tip stays until closed
  C.tipPinned = pin and row or nil
  C.tipRow = row
  local class, role = C.class(), C.role()
  local D = ns.charData
  local list = C.bestEnchants(r.kind, class, role)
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
    w.name:ClearAllPoints()
    w.name:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y)
    w.name:SetText((e.new and "|cffffd173New|r  " or "") .. e.name)
    w.effect:ClearAllPoints()
    w.effect:SetPoint("TOPLEFT", w.name, "BOTTOMLEFT", 0, -2)
    -- a note says who it's best for: shown to that role only
    local note = e.note and e.roles and e.roles[role] == 1 and e.note
    w.effect:SetText(e.effect .. (note and ("  |cffa8a399" .. note .. "|r") or ""))
    w.source:ClearAllPoints()
    w.source:SetPoint("TOPLEFT", w.effect, "BOTTOMLEFT", 0, -3)
    w.source:SetText(e.source)
    w.who:ClearAllPoints()
    w.who:SetPoint("TOPLEFT", w.source, "BOTTOMLEFT", 0, -3)
    local m = C.makers(e)
    local names = {}
    for j, c in ipairs(m.guild) do
      if j <= 3 then names[#names + 1] = (c.online and x.ONLINE_ICON or "") .. ui.nameHex(c.class) .. c.name .. "|r" end
    end
    local line
    if m.own then line = "|cff5ced75You can make it|r" .. (#names > 0 and ("; also " .. table.concat(names, ", ")) or "")
    elseif #names > 0 then line = "Guild: " .. table.concat(names, ", ") .. (#m.guild > 3 and (" and " .. (#m.guild - 3) .. " more") or "")
    else line = "|cffa8a399No one in the guild has it yet|r" end
    w.who:SetText(line)
    if w.ask then
      w.ask:ClearAllPoints()
      w.ask:SetPoint("TOPRIGHT", p, "TOPRIGHT", -10, y - 2)
      if #m.guild > 0 then w.ask:Show() else w.ask:Hide() end
    end
    for _, fs in ipairs({ w.name, w.effect, w.source, w.who }) do fs:Show() end
    y = y - num(try(w.name.GetStringHeight, w.name), 15) - 2 - num(try(w.effect.GetStringHeight, w.effect), 14) - 3
      - num(try(w.source.GetStringHeight, w.source), 13) - 3 - num(try(w.who.GetStringHeight, w.who), 13) - 12
  end
  for i = #list + 1, #p.entries do
    local w = p.entries[i]
    for _, fs in ipairs({ w.name, w.effect, w.source, w.who }) do fs:Hide() end
    if w.ask then w.ask:Hide() end
    w.data = nil
  end
  p:SetHeight(-y + 4)
  if p.close then if pin then p.close:Show() else p.close:Hide() end end
  -- over the stats column, level with the row (lower when it would run past the panel's foot), so the chevron and
  -- the row stay in sight
  local fTop, fBottom = num(try(C.frame.GetTop, C.frame), 0), num(try(C.frame.GetBottom, C.frame), 0)
  local off = math.min(0, num(try(row.GetTop, row), fTop) + 8 - fTop)
  off = math.max(off, (fBottom - fTop) + 10 - y + 4)
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", C.frame, "TOPLEFT", 6 + (C.statsX or C.HERO_W + C.GEAR_W + 16) + 4, off)
  p:Show()
end

function C.leaveTip()
  if C.tipPinned then return end
  local function hide()
    if not C.tipPinned and not C.tipHover then C.hideTip(false) end
  end
  if ns.after then ns.after(0.2, hide) else hide() end
end

function C.hideTip(all)
  if all then C.tipPinned = nil end
  if C.tipView and not C.tipPinned then C.tipView:Hide() end
end

-- ---------------------------------------------------------------- the stats --
function C.makeStats(page, l, t, w, h)
  local s = x.newFrame("Frame", nil, page)
  s:SetPoint("TOPLEFT", page, "TOPLEFT", l, t)
  s:SetSize(w, h)
  ui.panel(s, { fill = C.INK.side, edge = C.INK.edge }, 0)
  s.w = w
  s.title = C.text(s, "heading", 15, C.INK.gold)
  s.title:SetPoint("TOPLEFT", s, "TOPLEFT", 10, -9)
  s.title:SetText("Best stats")
  s.sub = C.text(s, "body", 11, C.INK.quiet)
  s.sub:SetPoint("TOPLEFT", s.title, "BOTTOMLEFT", 0, -2)
  s.sub:SetWidth(w - 20)
  s.chips = {}
  s.rows, s.heads = {}, {}
  C.statsView = s
end

local function statRow(s, i)
  local r = s.rows[i]
  if r then return r end
  r = {}
  r.badge = tex(s, "ARTWORK", 0, MEDIA .. "CharBadge")
  r.badge:SetSize(18, 18)
  r.num = C.text(s, "body", 11, { 0.12, 0.09, 0.04 })
  r.num:SetPoint("CENTER", r.badge, "CENTER", 0, 0)
  r.num:SetJustifyH("CENTER")
  r.name = C.text(s, "body", 13, C.INK.text)
  r.value = C.text(s, "body", 13, C.INK.gold)
  r.value:SetJustifyH("RIGHT")
  r.line = C.text(s, "body", 11, C.INK.quiet)
  r.line:SetWidth(s.w - 44)
  try(r.line.SetSpacing, r.line, 1)
  s.rows[i] = r
  return r
end

local function statHead(s, i)
  local h = s.heads[i]
  if h then return h end
  h = C.text(s, "body", 11, C.INK.gold)
  h:SetWidth(s.w - 20)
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
  -- the role chips, for a class with more than one role
  local roles = D.CLASS_ROLES[class] or {}
  local y = -46
  for i, rk in ipairs(roles) do
    local b = s.chips[i]
    if not b then
      b = ui.choiceButton(s, 18)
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
      b:SetPoint("TOPLEFT", s, "TOPLEFT", 10 + (i - 1) * 64, y)
      ui.styleChoice(b, rk == role)
      if #roles > 1 then b:Show() else b:Hide() end
    end
  end
  for i = #roles + 1, #s.chips do s.chips[i]:Hide() end
  if #roles > 1 then y = y - 26 end
  local st = C.stats(class, role)
  local n, hn = 0, 0
  local function head(text)
    hn = hn + 1
    local h = statHead(s, hn)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", s, "TOPLEFT", 10, y)
    h:SetText(text)
    h:Show()
    y = y - 18
  end
  local function put(row, ranked, faded)
    n = n + 1
    local r = statRow(s, n)
    r.badge:ClearAllPoints()
    r.badge:SetPoint("TOPLEFT", s, "TOPLEFT", 10, y)
    if ranked then r.num:SetText(tostring(row.rank)) r.badge:Show() r.num:Show() else r.badge:Hide() r.num:Hide() end
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", s, "TOPLEFT", 34, y - 1)
    r.name:SetFontObject(C.font("body", ranked and 13 or 12))
    r.name:SetText(row.name)
    r.value:ClearAllPoints()
    r.value:SetPoint("TOPRIGHT", s, "TOPRIGHT", -10, y - 1)
    r.value:SetFontObject(C.font("body", ranked and 13 or 12))
    r.value:SetText(row.value or "")
    -- a ranked stat says what it does under it; the others are one line each, name and value
    r.line:ClearAllPoints()
    r.line:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
    r.line:SetText(ranked and row.line or "")
    local a = faded and 0.8 or 1
    for _, fs in ipairs({ r.name, r.value, r.line }) do fs:SetAlpha(a) fs:Show() end
    if ranked then r.value:SetTextColor(C.INK.gold[1], C.INK.gold[2], C.INK.gold[3])
    else r.value:SetTextColor(C.INK.text[1], C.INK.text[2], C.INK.text[3]) end
    if ranked then y = y - 16 - num(try(r.line.GetStringHeight, r.line), 13) - 8
    else y = y - 19 end
  end
  head("Your best, in order")
  for _, row in ipairs(st.best) do put(row, true) end
  y = y - 4
  if #st.also > 0 then
    head("Also counts")
    for _, row in ipairs(st.also) do put(row, false, true) end
  end
  for i = n + 1, #s.rows do
    local r = s.rows[i]
    for _, fs in ipairs({ r.name, r.value, r.line, r.num }) do fs:Hide() end
    r.badge:Hide()
  end
  -- what does little: one faded line
  if #st.little > 0 then
    y = y - 4
    head("Little use to you")
    local parts = {}
    for _, row in ipairs(st.little) do parts[#parts + 1] = row.name .. (row.value and (" " .. row.value) or "") end
    if not s.little then
      s.little = C.text(s, "body", 11, C.INK.quiet)
      s.little:SetWidth(s.w - 20)
    end
    s.little:ClearAllPoints()
    s.little:SetPoint("TOPLEFT", s, "TOPLEFT", 10, y)
    s.little:SetText(table.concat(parts, "  \194\183  "))
    s.little:SetAlpha(0.6)
    s.little:Show()
  elseif s.little then s.little:Hide() end
  for i = hn + 1, #s.heads do s.heads[i]:Hide() end
end

-- ------------------------------------------------------------ open and close --
-- Everything shown again from the game (only while the panel shows).
function C.refresh()
  if not (C.frame and C.frame:IsVisible()) then return end
  pcall(C.drawGear)
  pcall(C.drawStats)
  pcall(C.drawHero)
  if C.autoButton then ui.setToggle(C.autoButton, C.settings().withCharacter and true or false, false) end
  if C.tipView and C.tipView:IsShown() and C.tipRow then pcall(C.showTip, C.tipRow, C.tipPinned ~= nil) end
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
  if not f:IsShown() then f:Show() else pcall(C.refresh) end
  return true
end

function C.close()
  if C.frame then C.frame:Hide() end
  C.openedBy = nil
end

function C.toggle()
  if C.frame and C.frame:IsVisible() then C.close() return false end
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
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_STARTED_MOVING" }) do
    pcall(C.watch.RegisterEvent, C.watch, ev)
  end
  C.watch:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_STARTED_MOVING" then
      pcall(C.heroView, false)
      if event == "PLAYER_STARTED_MOVING" then return end
    end
    if (event == "UNIT_INVENTORY_CHANGED" or event == "UNIT_STATS" or event == "UNIT_AURA") and unit ~= "player" then return end
    C.refreshSoon()
  end)
end

-- The key binding.
function FantasyForce_ToggleCharPanel()
  pcall(C.toggle)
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
-- Your character in the world, in the game's own light: the interface hidden (UIParent, the one thing of the game's
-- touched, and shown again), the camera turned to face you, brought in to show you whole and turning slowly, and the
-- pose's emote. The camera is put back exactly from a saved view (C.VIEW, the game's view 5). A click anywhere, Escape,
-- moving, a fight starting, or 40 seconds ends it. Out of a fight only.
C.VIEW, C.VIEW_DIST, C.VIEW_SPIN, C.VIEW_MAX = 5, 8, 0.05, 40

function C.heroView(on)
  local hv = C.hv or {}
  C.hv = hv
  if not on then
    if not hv.on then return end
    hv.on = false
    pcall(MoveViewRightStop)
    pcall(SetView, C.VIEW)
    if hv.ui then pcall(UIParent.Show, UIParent) end
    if hv.catcher then
      try(ClearOverrideBindings, hv.catcher)
      hv.catcher:Hide()
    end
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
  if type(SaveView) ~= "function" or type(SetView) ~= "function" or type(FlipCameraYaw) ~= "function" then
    ns.print("this game can't turn its camera for Hero View.")
    return
  end
  if not hv.catcher then
    -- a frame of ours with no parent, so it stays while the interface is hidden: it catches the click and Escape
    local b = x.newFrame("Button", "FantasyForceHeroView", nil)
    if not b then return end
    b:SetAllPoints(WorldFrame or UIParent)
    try(b.SetFrameStrata, b, "FULLSCREEN_DIALOG")
    try(b.EnableMouse, b, true)
    try(b.RegisterForClicks, b, "AnyUp")
    b:SetScript("OnClick", function() C.heroView(false) end)
    b.hint = C.text(b, "body", 14, C.INK.text)
    b.hint:SetPoint("BOTTOM", b, "BOTTOM", 0, 60)
    b.hint:SetJustifyH("CENTER")
    b.hint:SetText("Click, move or press Escape to come back")
    b:SetScript("OnUpdate", function(self, elapsed)
      self.age = (self.age or 0) + num(elapsed, 0)
      self.hint:SetAlpha(math.max(0, 1 - math.max(0, self.age - 3) / 2))
      if self.age > C.VIEW_MAX then C.heroView(false) end
      local speed = try(GetUnitSpeed, "player")
      if num(speed, 0) > 0 then C.heroView(false) end
    end)
    b:Hide()
    hv.catcher = b
  end
  hv.on, hv.ui = true, UIParent:IsShown() and true or false
  hv.panel, hv.openedBy = C.frame and C.frame:IsShown() or false, C.openedBy
  hv.ff = ff.panel.frame and ff.panel.frame:IsShown() or false
  -- our own windows that hold Escape go first, so the catcher alone has it
  C.quiet = true
  if hv.panel then C.frame:Hide() end
  C.quiet = false
  if hv.ff then ff.panel.frame:Hide() end
  hv.catcher.age = 0
  hv.catcher:Show()
  try(SetOverrideBindingClick, hv.catcher, true, "ESCAPE", "FantasyForceHeroView")
  pcall(SaveView, C.VIEW)
  pcall(UIParent.Hide, UIParent)
  pcall(FlipCameraYaw, 180)
  local zoom = tonumber((try(GetCameraZoom)))
  if zoom then
    if zoom > C.VIEW_DIST then pcall(CameraZoomIn, zoom - C.VIEW_DIST) else pcall(CameraZoomOut, C.VIEW_DIST - zoom) end
  end
  pcall(MoveViewRightStart, C.VIEW_SPIN)
  local emote = C.pose().emote
  if emote then pcall(DoEmote, emote) end
end
