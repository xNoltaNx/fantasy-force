-- FantasyForce RP pie, sets: the character's equipment sets by flick, from the pie's own held key (RpPie.lua), a ring
-- of the pie's like every fly-out's (RpPieRing.lua: the flick in, the pie set back behind it, the secure release). The
-- pie gains one slice, Sets, after every situation (the game's own sets, C_EquipmentSet; none: no slice; one: the
-- slice is that set). Flick out past Sets and its ring opens round it: the sets, each its own picture; flick on toward
-- one and let go: that set goes on. Let go in the ring's middle: nothing. Back to the pie's middle: the ring shuts and
-- the situations come back. A tap, then a click on Sets: the ring, to click.
--
-- The set goes on through the game's own secure command, /equipset, run by the key's own button (the ring's snippets
-- pick it), so it works in a fight too (the game swaps only weapons there; the rest goes on, whole, once the fight
-- ends). A click in the ring puts it on out of combat only: in a fight it says how.
--
-- Talents and a look tied to a set (the character page's, ns.ff.setTalents and ns.ff.setLook) go on with it through
-- ns.ff.applySetTalents and ns.ff.applySetLook, when the page is there; its line says what the game makes of it (a
-- short cast, or once the fight's over).
-- Nothing of the game's is written to: our own frames, our own attributes, the game's own calls.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPieRing or not ns.ff or not ns.ffx then return end
local rp, wheel, G, ff, x = ns.rp, ns.rpWheel, ns.rpPieRing, ns.ff, ns.ffx
local try, print_ = ns.try, ns.print
local newFrame = x.newFrame
local type, ipairs, pcall, tonumber = type, ipairs, pcall, tonumber

local S = { ICON = "Interface\\Icons\\INV_Chest_Cloth_17" }
ns.rpPieSets = S
S.FIGHT_CLICK = "In a fight, hold the wheel key and flick to a set: a click can't put one on there."

local function inCombat() return try(InCombatLockdown) and true or false end

-- ------------------------------------------------------------------ the sets --

-- The character's sets as the game lists them: { id, name, icon, worn }; none when the client has none.
function S.list()
  local E = C_EquipmentSet
  if type(E) ~= "table" or type(E.GetEquipmentSetIDs) ~= "function" then return {} end
  if type(E.CanUseEquipmentSets) == "function" and try(E.CanUseEquipmentSets) == false then return {} end
  local out = {}
  local ids = try(E.GetEquipmentSetIDs)
  for _, id in ipairs(type(ids) == "table" and ids or {}) do
    local name, icon, setID, worn = try(E.GetEquipmentSetInfo, id)
    if type(name) == "string" and name ~= "" then
      out[#out + 1] = { id = tonumber(setID) or id, name = name, icon = icon, worn = worn and true or false }
    end
  end
  return out
end

-- What goes on with a set, as the character page ties them (ns.ff.setTalents, ns.ff.setLook): { "talents", "look" },
-- either, or none.
function S.withSet(id)
  local out = {}
  for _, w in ipairs({ { ff.setTalents, "talents" }, { ff.setLook, "look" } }) do
    if type(w[1]) == "function" then
      local ok, t = pcall(w[1], id)
      if ok and t then out[#out + 1] = w[2] end
    end
  end
  return out
end

-- The pie's Sets slice: none without sets; one set: that set, by its name and picture.
function S.slices()
  local sets = S.list()
  S.sets = sets
  if #sets == 0 then return {} end
  local sit = { key = "sets", sets = true, lines = {}, click = S.sliceClick, tip = S.tip }
  if #sets == 1 then
    sit.label, sit.texture, sit.only = sets[1].name, sets[1].icon or S.ICON, sets[1]
  else
    local worn
    for _, s in ipairs(sets) do if s.worn then worn = worn or s end end
    sit.label, sit.texture = "Sets", (worn and worn.icon) or sets[1].icon or S.ICON
  end
  return { sit }
end

-- ------------------------------------------------------------------ the ring --

-- The Sets ring: each set by its picture, what goes on with it under its name, and the game's /equipset for it.
S.KIND = G.kind({
  match = function(sit) return sit.sets and true or false end,
  items = function()
    local out = {}
    for _, set in ipairs(S.list()) do
      local with = S.withSet(set.id)
      out[#out + 1] = { label = set.name .. (#with > 0 and (" + " .. table.concat(with, ", ")) or ""),
        icon = set.icon or S.ICON, macro = "/equipset " .. set.name, set = set }
    end
    return out
  end,
  -- the key let go on one: its /equipset ran in that click; the rest after a fight, and its talents and look
  released = function(item) S.wentOn(item.set, true) end,
  clicked = function(rb) S.clickSet(rb.item.set) end,
})

-- After a set was put on: in a fight, the armour the game kept off goes on once it's over; its tied talents switch,
-- and its look goes on (the character page's, which knows what the game allows when). Says only what needs saying,
-- in one line.
function S.wentOn(set, byKey)
  local said = {}
  if inCombat() and byKey then
    S.pendingSet = set
    if S.armourLeft(set.id) then said[#said + 1] = set.name .. ": the rest once the fight's over." end
  end
  for _, apply in ipairs({ ff.applySetTalents, ff.applySetLook }) do
    if type(apply) == "function" then
      local ok, line = pcall(apply, set.id)
      if ok and type(line) == "string" and line ~= "" then said[#said + 1] = line end
    end
  end
  if #said > 0 then print_(table.concat(said, " ")) end
end

-- Whether a set has armour still to go on (anything but the weapons differs from what's worn).
local WEAPONS = { [16] = true, [17] = true, [18] = true }
function S.armourLeft(id)
  local items = try(C_EquipmentSet.GetItemIDs, id)
  if type(items) ~= "table" then return false end
  for slot = 1, 19 do
    local want = tonumber(items[slot])
    if not WEAPONS[slot] and want and want > 1 and try(GetInventoryItemID, "player", slot) ~= want then return true end
  end
  return false
end

-- The fight over: a set picked in it goes on whole, if it isn't yet.
function S.finish()
  local set = S.pendingSet
  S.pendingSet = nil
  if not set then return end
  local _, _, _, worn = try(C_EquipmentSet.GetEquipmentSetInfo, set.id)
  if not worn then try(C_EquipmentSet.UseEquipmentSet, set.id) end
end

-- Sets clicked (the pie open to click): its ring, to click; one set: it goes on. Right-click: Wheel spells.
function S.sliceClick(b, mouse)
  if mouse == "RightButton" then
    rp.togglePicker(b.sit, b, wheel.placePicker, function() wheel.close() end)
    return
  end
  if b.sit.only then return S.clickSet(b.sit.only) end
  return G.sliceClick(b)
end

-- A set clicked in the ring: out of combat it goes on, its talents with it, and the pie closes; in a fight only the
-- key's own button may put one on, so it says how.
function S.clickSet(set)
  if inCombat() then return print_(S.FIGHT_CLICK) end
  try(C_EquipmentSet.UseEquipmentSet, set.id)
  wheel.close()
  S.wentOn(set, false)
end

-- The Sets slice's tooltip (the pie open to click).
function S.tip(tt, s)
  try(tt.SetText, tt, s.label)
  if s.only then
    try(tt.AddLine, tt, "Click: put it on.", 1, 0.82, 0, true)
  else
    local names = {}
    for _, set in ipairs(S.sets or {}) do names[#names + 1] = set.name end
    try(tt.AddLine, tt, table.concat(names, ", "), 1, 1, 1, true)
    try(tt.AddLine, tt, "Click: your sets, to click. Held key: flick to Sets, then to a set.", 1, 0.82, 0, true)
  end
  try(tt.Show, tt)
end

-- --------------------------------------------------------------------- events --

local ev = newFrame("Frame")
if ev then
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
  ev:SetScript("OnEvent", function() pcall(S.finish) end)
end
