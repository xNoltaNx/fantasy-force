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
local num, newFrame = x.num, x.newFrame
local type, ipairs, pairs, pcall, tonumber, tostring = type, ipairs, pairs, pcall, tonumber, tostring
local floor = math.floor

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
    -- the set you're in, as the character page tells it (sets can hold the same gear); without the page, the first worn
    local worn
    if type(ff.activeSet) == "function" then
      local ok, s = pcall(ff.activeSet)
      worn = ok and s or nil
    else
      for _, s in ipairs(sets) do if s.worn then worn = worn or s end end
    end
    sit.label, sit.texture = "Sets", (worn and worn.icon) or sets[1].icon or S.ICON
  end
  return { sit }
end

-- ------------------------------------------------------------------ the ring --

-- The line saying why a set can't go on now, its tied talents not being able to change (the character page's,
-- ns.ff.talentSwitchBlock); nil when it can. Nothing of a set goes on then: no gear, no look, nothing kept for later.
function S.blocked(set)
  if type(set) ~= "table" or type(ff.talentSwitchBlock) ~= "function" then return nil end
  local ok, why, msg = pcall(ff.talentSwitchBlock, set.id)
  return ok and why and msg or nil
end

-- Secure macro body for a set: /equipset <name>, plus /click FantasyForceLookBtn_<index> when its tied look isn't on;
-- nil while its talents can't change.
function S.macroFor(set)
  if type(set) ~= "table" or S.blocked(set) then return nil end
  if type(ff.setMacro) == "function" then
    local ok, m = pcall(ff.setMacro, set)
    if ok and type(m) == "string" and m ~= "" then return m end
  end
  return (type(set.name) == "string" and set.name ~= "") and ("/equipset " .. set.name) or nil
end

-- The Sets ring: each set by its picture, what goes on with it under its name, and the game's /equipset + look click.
S.KIND = G.kind({
  match = function(sit) return sit.sets and true or false end,
  items = function()
    local out = {}
    for _, set in ipairs(S.list()) do
      local with = S.withSet(set.id)
      out[#out + 1] = { label = set.name .. (#with > 0 and (" + " .. table.concat(with, ", ")) or ""),
        icon = set.icon or S.ICON, macro = S.macroFor(set), set = set }
    end
    return out
  end,
  -- looked at again just before the key's release: you may have mounted, landed or begun a cast with the pie open
  macro = function(item) return S.macroFor(item.set) end,
  -- the key let go on one: its /equipset ran in that click; the rest after a fight, and its talents and look
  released = function(item) S.wentOn(item.set, true, true) end,
  clicked = function(rb) S.clickSet(rb.item.set) end,
})

-- After a set was put on: in a fight, the armour the game kept off goes on once it's over, and a set picked while dead
-- or in a cast goes on after that (the character page's queue, ns.ff.wearLater, the same for a set picked there); its
-- tied talents switch, and its look goes on (the character page's, which knows what the game allows when). Says only
-- what needs saying, in one line. A set held back for its talents never went on (its macro did nothing): why, no more.
function S.wentOn(set, byKey, fromMacro)
  local no = S.blocked(set)
  if no then return print_(no) end
  local said = {}
  local why = type(ff.swapBlock) == "function" and ff.swapBlock() or nil
  if why and (byKey or not inCombat()) then
    if S.armourLeft(set.id) then
      said[#said + 1] = set.name .. (inCombat() and ": the rest once the fight's over."
        or why == "dead" and ": it goes on once you're alive again." or ": it goes on once your cast is done.")
    end
    ff.wearLater(set.id)
  end
  if type(ff.applySetTalents) == "function" then
    local ok, line = pcall(ff.applySetTalents, set.id, not why and { afterSwap = true } or nil)
    if ok and type(line) == "string" and line ~= "" then said[#said + 1] = line end
  end
  if not why and not inCombat() and type(ff.onSetEquipped) == "function" then
    pcall(ff.onSetEquipped, set, nil, fromMacro and { fromMacro = true } or nil)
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
-- key's own button may put one on, so it says how. One whose talents can't change now: it says why, and the pie stays.
function S.clickSet(set)
  local no = S.blocked(set)
  if no then return print_(no) end
  if inCombat() then return print_(S.FIGHT_CLICK) end
  if type(ff.recordCombatState) == "function" then
    pcall(ff.recordCombatState)
  end
  if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then
    pcall(ns.fishingMode.recordCombatState)
  end
  if type(ff.swapBlock) ~= "function" or ff.swapBlock() == nil then try(C_EquipmentSet.UseEquipmentSet, set.id) end
  S.wentOn(set, false)
  wheel.close()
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

-- ------------------------------------------------ tap-mode secure overlays --
-- Lightweight SecureActionButtonTemplate overlays laid over Sets buttons in tap-T click mode (out of combat only) so
-- clicking a set executes /equipset + /click FantasyForceLookBtn_<index> inside one Blizzard secure hardware click.
S.overlays = {}

function S.overlay(j)
  local o = S.overlays[j]
  if o then return o end
  if inCombat() then return nil end
  o = newFrame("Button", "FantasyForceRpSetBtn_" .. tostring(j), UIParent, "SecureActionButtonTemplate")
  if not o then return nil end
  S.overlays[j] = o
  o:Hide()
  o:SetFrameStrata("HIGH")
  o:SetFrameLevel(40)
  try(o.RegisterForClicks, o, "AnyDown", "AnyUp")
  o:SetAttribute("useOnKeyDown", false)
  o:SetAttribute("type", "macro")
  o:SetAttribute("type2", "")
  o:SetAttribute("macrotext", "")
  local function pass(script)
    return function(self, ...)
      local v = self.visual
      local fn = v and v:GetScript(script)
      if fn then pcall(fn, v, ...) end
    end
  end
  o:SetScript("OnEnter", pass("OnEnter"))
  o:SetScript("OnLeave", pass("OnLeave"))
  o:SetScript("OnMouseDown", pass("OnMouseDown"))
  o:SetScript("OnMouseUp", pass("OnMouseUp"))
  o:SetScript("PreClick", function(self, mouse, down)
    if mouse == "RightButton" or inCombat() then return end
    -- its macro as things are now: you may have mounted, landed or begun a cast since the ring opened
    local macro = S.macroFor(self.set) or ""
    if self.macroText ~= macro then
      self:SetAttribute("macrotext", macro)
      self.macroText = macro
    end
    if down or macro == "" then return end
    if type(ff.recordCombatState) == "function" then
      pcall(ff.recordCombatState)
    end
    if ns.fishingMode and type(ns.fishingMode.recordCombatState) == "function" then
      pcall(ns.fishingMode.recordCombatState)
    end
  end)
  o:SetScript("PostClick", function(self, mouse, down)
    if down then return end
    if mouse == "RightButton" then
      if self.slice and self.visual then pcall(S.sliceClick, self.visual, "RightButton") end
      return
    end
    local set = self.set
    if not set then return end
    local no = S.blocked(set)
    if no then return print_(no) end
    if inCombat() then return print_(S.FIGHT_CLICK) end
    S.wentOn(set, false, true)
    wheel.close()
  end)
  return o
end

function S.hideOverlays()
  if inCombat() then return end
  for _, o in pairs(S.overlays) do
    if o:IsShown() then o:Hide() end
    o.visual, o.set, o.slice, o.at = nil, nil, nil, nil
  end
end

function S.syncOverlays()
  if inCombat() then return end
  local want = {}
  if wheel.isOpen and not wheel.held then
    local cur = G.cur
    if cur and cur.mode == "tap" and cur.slice and cur.slice.sit and cur.slice.sit.sets then
      for j, rb in ipairs(G.buttons or {}) do
        if rb.item and rb.item.set and rb.p >= (wheel.MOUSE_AT or 0.7) then
          want[j] = { visual = rb, set = rb.item.set, macro = rb.item.macro or S.macroFor(rb.item.set), slice = false }
        end
      end
    elseif not cur then
      for i = 1, #(wheel.list or {}) do
        local b = wheel.slices[i]
        if b and b.sit and b.sit.sets and b.sit.only and b.p >= (wheel.MOUSE_AT or 0.7) then
          want[1] = { visual = b, set = b.sit.only, macro = S.macroFor(b.sit.only), slice = true }
          break
        end
      end
    end
  end
  for j, w in pairs(want) do
    local o = S.overlay(j)
    if o then
      local macro = w.macro or ""
      if o.macroText ~= macro then
        o:SetAttribute("macrotext", macro)
        o.macroText = macro
      end
      o.set, o.slice = w.set, w.slice
      local b = w.visual
      local cx, cy = b:GetCenter()
      if cx then
        local k = num(try(b.GetEffectiveScale, b), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
        local at = floor(cx * k + 0.5) .. ":" .. floor(cy * k + 0.5)
        if o.visual ~= b or o.at ~= at or not o:IsShown() then
          o.visual, o.at = b, at
          o:ClearAllPoints()
          o:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * k, cy * k)
          o:SetSize(wheel.BTN + 8, wheel.BTN + 8)
          o:Show()
        end
      end
    end
  end
  for j, o in pairs(S.overlays) do
    if not want[j] and o:IsShown() then
      o:Hide()
      o.visual, o.set, o.slice, o.at = nil, nil, nil, nil
    end
  end
end

local origWheelStep = rp.wheelStep
rp.wheelStep = function(dt)
  if type(origWheelStep) == "function" then origWheelStep(dt) end
  S.syncOverlays()
end

-- --------------------------------------------------------------------- events --

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "TRANSMOG_DISPLAYED_OUTFIT_CHANGED",
    "TRANSMOG_OUTFITS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      pcall(S.hideOverlays)
    elseif G.header then
      if inCombat() or (wheel.isOpen and wheel.held) then
        G.dirty = true
      else
        pcall(G.arm)
      end
    end
  end)
end
