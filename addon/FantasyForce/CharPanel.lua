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
