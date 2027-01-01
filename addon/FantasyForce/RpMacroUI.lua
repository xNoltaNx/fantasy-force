-- FantasyForce Action Bar RP Macro Options popover: configure /stopcasting, the worn items to use (trinkets, chest,
-- hands ... as checkboxes; the other slots and the bags' usable items in the "+ More / Bags" list) and custom extra
-- macro lines with a live preview & 255-byte counter, copy /rp <key>, or attach/detach /rp <key> directly on any
-- existing character or account macro without clobbering existing lines.
--
-- Combat-safe (never calls CreateMacro/EditMacro/PickupMacro in combat), zero Blizzard frame or global writes,
-- Escape-closable via ui.closeOnEscape(win, true) (zero UISpecialFrames writes).

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpActions or not ns.RpLines or not ns.ff or not ns.ffx then return end
local rp, A, R, x = ns.rp, ns.rpActions, ns.RpLines, ns.ffx
local ui = ns.ff.ui
local try, str = ns.try, ns.str
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local max, min, floor = math.max, math.min, math.floor

local M = {
  W = 408,
  H = 760,
  PAD = 8,
  MACRO_ROWS = 5,
  MACRO_ROW_H = 26,
  SCROLL_W = 14,
  PREVIEW_H = 84, -- the preview's well: six lines whole, more scroll
  PICK_W = 256,
  PICK_ROWS = 14,
  PICK_ROW_H = 20,
  macroRows = {},
  macros = {},
  macroOffset = 0,
  previewOffset = 0,
  slotChecks = {}, -- the primary slots' checkboxes, by slot number
  extraSlots = {}, -- the other slots picked in the list: { [slot number] = true }
  useItems = {}, -- the bag items picked, by name, in the order picked
  randomWith = {}, -- extra RP spell keys to randomly rotate with this macro
  chips = {},
  pickRows = {},
  picks = {},
  pickOffset = 0,
  randomPickRows = {},
  randomPicks = {},
  randomPickOffset = 0,
  targetMode = "",
  targetBtns = {},
  targetBtnsByMode = {},
}
ns.rpMacroUI = M
ns.RpMacroUI = M

local RIM_GOLD = { 0.84, 0.68, 0.28, 0.95 }
local RIM_BRONZE = { 0.56, 0.44, 0.24, 0.90 }
local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local ON_USE = { 1, 0.80, 0.30 } -- the name of something worn or carried that has a use
local PET_CLASSES = { HUNTER = true, WARLOCK = true, MAGE = true }
local FORM_CLASSES = { DRUID = true, SHAMAN = true, PRIEST = true }
local TARGET_SPECS = {
  ground = {
    { mode = "",       label = "Aim",     w = 46, tip = "Show the normal ground aiming circle (/cast)." },
    { mode = "cursor", label = "@cursor", w = 66, tip = "Cast immediately at your mouse cursor (/cast [@cursor])." },
    { mode = "self",   label = "@player", w = 66, tip = "Drop immediately at your feet (/cast [@player])." },
  },
  friend = {
    { mode = "",             label = "Target",       w = 48, tip = "Cast on your friendly target, or yourself (/cast [@target,help,nodead][@player])." },
    { mode = "mouseover",    label = "@mouseover",   w = 80, tip = "Cast on your mouseover ally first, then target, then yourself." },
    { mode = "focus",        label = "Shift @focus", w = 84, tip = "Hold Shift to cast on your focus ally, else target or yourself." },
    { mode = "self",         label = "Self",         w = 40, tip = "Always cast on yourself without dropping your target (/cast [@player])." },
    { mode = "targettarget", label = "Assist",       w = 54, tip = "Cast on your target's target if friendly (/cast [@targettarget,help,nodead][@target,help,nodead][@player])." },
  },
  enemy = {
    { mode = "",             label = "Target",       w = 52, tip = "Cast on your current hostile target (/cast [@target,harm,nodead])." },
    { mode = "mouseover",    label = "@mouseover",   w = 80, tip = "Cast on your mouseover enemy first, else your current target." },
    { mode = "focus",        label = "Shift @focus", w = 84, tip = "Hold Shift to cast on your focus enemy, else your current target." },
    { mode = "targettarget", label = "Assist",       w = 60, tip = "Cast on your target's target if hostile (/cast [@targettarget,harm,nodead][@target,harm,nodead])." },
  },
  dead = {
    { mode = "",          label = "Target",       w = 52, tip = "Resurrect your dead friendly target (/cast [@target,help,dead])." },
    { mode = "mouseover", label = "@mouseover",   w = 80, tip = "Resurrect your dead mouseover ally first, else your current target." },
    { mode = "focus",     label = "Shift @focus", w = 84, tip = "Hold Shift to resurrect your dead focus ally, else your current target." },
  },
  general = {
    { mode = "",          label = "Default",      w = 52, tip = "Cast normally with WoW's default targeting (/cast)." },
    { mode = "mouseover", label = "@mouseover",   w = 80, tip = "Cast on your mouseover unit first, else default target (/cast [@mouseover,exists,nodead][])." },
    { mode = "focus",     label = "Shift @focus", w = 84, tip = "Hold Shift to cast on your focus target, else default (/cast [mod:shift,@focus,exists,nodead][])." },
    { mode = "self",      label = "Self",         w = 40, tip = "Always cast on yourself without dropping your target (/cast [@player])." },
    { mode = "cursor",    label = "@cursor",      w = 58, tip = "Cast immediately at your mouse cursor (/cast [@cursor]). Great for ground spells." },
  },
}

local function playerHasPetClass()
  local _, cls = try(UnitClass, "player")
  return type(cls) == "string" and PET_CLASSES[cls] == true
end

local function playerHasFormClass()
  local _, cls = try(UnitClass, "player")
  return type(cls) == "string" and FORM_CLASSES[cls] == true
end

local function targetKindOf(s)
  local e = A.entry(s)
  if not e or e.item then return nil end
  if A.isGroundTarget and A.isGroundTarget(s) then return "ground" end
  if A.isResurrect and A.isResurrect(s) then return "dead" end
  if e.on == "friend" then return "friend" end
  if e.on == "enemy" then return "enemy" end
  if A.isToggleAura and A.isToggleAura(s) then return nil end
  return "general"
end

function M.syncTargetBtns()
  for _, b in ipairs(M.targetBtns or {}) do
    if b:IsShown() then
      local on = (b.mode or "") == (M.targetMode or "")
      b.active = on
      if b.activeFill then if on then b.activeFill:Show() else b.activeFill:Hide() end end
      if b.text then
        if on then b.text:SetTextColor(1, 0.90, 0.42) else b.text:SetTextColor(0.84, 0.80, 0.72) end
      end
    end
  end
end

function M.setupTargetRow(s, savedTarget)
  local row = M.targetRow
  if not row then return end
  local kind = targetKindOf(s)
  M.targetBtnsByMode = {}
  local specs = kind and TARGET_SPECS[kind] or nil
  if not specs then
    M.targetMode = ""
    row:Hide()
    for _, b in ipairs(M.targetBtns) do b:Hide() end
    return
  end
  local valid = false
  for _, sp in ipairs(specs) do
    if sp.mode == (savedTarget or "") then valid = true break end
  end
  M.targetMode = valid and (savedTarget or "") or ""
  local xPos = 44
  for i, b in ipairs(M.targetBtns) do
    local sp = specs[i]
    if sp then
      b.mode, b.tipTitle, b.tipBody = sp.mode, sp.label, sp.tip
      b:SetSize(sp.w, 20)
      b:ClearAllPoints()
      b:SetPoint("LEFT", row, "LEFT", xPos, 0)
      if b.text then b.text:SetText(sp.label) end
      b:Show()
      M.targetBtnsByMode[sp.mode] = b
      xPos = xPos + sp.w + 3
    else
      b.mode = nil
      b:Hide()
    end
  end
  row:Show()
  M.syncTargetBtns()
end

function M.resetDefaults()
  M.loading = true
  for _, cb in ipairs({ M.cbStop, M.cbNoChannel, M.cbDismount, M.cbCancelForm, M.cbStartAttack, M.cbPetAttack, M.cbNoCancel, M.cbAltSelf, M.cbCombatOnly, M.cbQuietItems }) do
    if cb then cb:SetChecked(false) end
  end
  for _, cb in pairs(M.slotChecks) do cb:SetChecked(false) end
  M.extraSlots = {}
  M.useItems = {}
  M.randomWith = {}
  M.targetMode = ""
  if M.extraBox then M.extraBox:SetText("") end
  M.loading = false
  M.syncTargetBtns()
  M.syncRandomBtn()
  M.drawRandomPicker()
  M.usesChanged()
  M.setStatus("Reset options to defaults - click Save & Put on Bar to apply.", false)
end

local function inCombat() return try(InCombatLockdown) and true or false end

local function macroIconPath(icon)
  if type(icon) == "number" and icon > 0 then return icon end
  if type(icon) == "string" and icon ~= "" then
    if icon:find("\\", 1, true) or icon:find("/", 1, true) then return icon end
    return R.ICON_DIR .. icon
  end
  return R.ICON_DIR .. R.ICON_NONE
end

local function sitIconPath(s)
  if type(s) ~= "table" then return R.ICON_DIR .. R.ICON_NONE end
  if s.liveIcon or ((s.spell or (type(s.action) == "table" and s.action.spell)) and not s.icon) then
    return A.spellIcon(s)
  end
  return R.iconOf(s)
end

-- Reads current option values from the UI controls (A.macroBody sorts the slots).
function M.currentOpts()
  local slots, items, rand = {}, {}, {}
  for id, cb in pairs(M.slotChecks) do
    if cb:GetChecked() then slots[#slots + 1] = id end
  end
  for id in pairs(M.extraSlots) do slots[#slots + 1] = id end
  for i, name in ipairs(M.useItems) do items[i] = name end
  for i, k in ipairs(M.randomWith or {}) do rand[i] = k end
  return {
    stopcasting = M.cbStop and M.cbStop:GetChecked() and true or false,
    nochanneling = (M.cbNoChannel and M.cbNoChannel:IsShown() and M.cbNoChannel:GetChecked()) and true or false,
    dismount = M.cbDismount and M.cbDismount:GetChecked() and true or false,
    cancelform = (M.cbCancelForm and M.cbCancelForm:IsShown() and M.cbCancelForm:GetChecked()) and true or false,
    startattack = (M.cbStartAttack and M.cbStartAttack:IsShown() and M.cbStartAttack:GetChecked()) and true or false,
    petattack = (M.cbPetAttack and M.cbPetAttack:IsShown() and M.cbPetAttack:GetChecked()) and true or false,
    noCancel = (M.cbNoCancel and M.cbNoCancel:IsShown() and M.cbNoCancel:GetChecked()) and true or false,
    altSelf = (M.cbAltSelf and M.cbAltSelf:IsShown() and M.cbAltSelf:GetChecked()) and true or false,
    combatOnly = (M.cbCombatOnly and M.cbCombatOnly:IsShown() and M.cbCombatOnly:GetChecked()) and true or false,
    quietItems = M.cbQuietItems and M.cbQuietItems:GetChecked() and true or false,
    target = (M.targetRow and M.targetRow:IsShown() and type(M.targetMode) == "string") and M.targetMode or "",
    atCursor = (M.targetRow and M.targetRow:IsShown() and M.targetMode == "cursor") and true or false,
    trinket1 = M.cbTrinket1 and M.cbTrinket1:GetChecked() and true or false,
    trinket2 = M.cbTrinket2 and M.cbTrinket2:GetChecked() and true or false,
    useSlots = slots,
    useItems = items,
    randomWith = rand,
    extra = M.extraBox and str(try(M.extraBox.GetText, M.extraBox)) or "",
  }
end

-- ---------------------------------------------------------- what to use --

-- A slot's tooltip text: what's worn there and what it does, and the line the slot adds.
local function slotTipText(id, removing)
  local info = A.equippedSlotInfo(id) or {}
  local out = {}
  if info.itemName then
    out[1] = "Worn: " .. info.itemName
    out[2] = info.useSpell and ("On use: " .. info.useSpell) or "It has no on-use effect."
  else
    out[1] = "No worn item seen in this slot."
  end
  out[#out + 1] = removing and ("Click to remove /use " .. id .. ".") or ("Adds /use " .. id .. " before this ability.")
  return table.concat(out, "\n")
end

local function itemIndex(name)
  local low = string.lower(name)
  for i, n in ipairs(M.useItems) do
    if string.lower(n) == low then return i end
  end
  return nil
end

function M.toggleSlot(id)
  M.extraSlots[id] = not M.extraSlots[id] and true or nil
  M.usesChanged()
end

function M.toggleItem(name)
  local i = itemIndex(name)
  if i then table.remove(M.useItems, i) else M.useItems[#M.useItems + 1] = name end
  M.usesChanged()
end

function M.usesChanged()
  M.drawChips()
  M.drawPicker()
  M.updatePreview()
end

-- What the list has picked: { { slot, text } or { item, text } }, in their macro lines' order.
local function pickedUses()
  local out = {}
  for _, slot in ipairs(A.EQUIP_USE_SLOTS) do
    if M.extraSlots[slot.id] then out[#out + 1] = { slot = slot.id, text = slot.label } end
  end
  for _, name in ipairs(M.useItems) do out[#out + 1] = { item = name, text = name } end
  return out
end

local function makeChip(i)
  local b = newFrame("Button", nil, M.chipRow)
  b:SetHeight(18)
  ui.panel(b, ui.LOOK.list, 0)
  b.hoverFill = b:CreateTexture(nil, "HIGHLIGHT")
  b.hoverFill:SetAllPoints()
  ui.paint(b.hoverFill, HOVER_FILL)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.text:SetPoint("LEFT", b, "LEFT", 6, 0)
  b.text:SetJustifyH("LEFT")
  try(b.text.SetWordWrap, b.text, false)
  b.cross = ui.quietText(b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  b.cross:SetPoint("RIGHT", b, "RIGHT", -6, 0)
  b.cross:SetText("x")
  b:SetScript("OnClick", function(self)
    local use = self.use
    hideTooltip()
    if not use then M.openPicker()
    elseif use.slot then M.toggleSlot(use.slot)
    else M.toggleItem(use.item) end
  end)
  ui.tip(b, function()
    if not b.use then return "More picked" end
    return b.use.slot and (b.use.text .. " (/use " .. b.use.slot .. ")") or b.use.text
  end, function()
    if not b.use then return "Click to see them all in the list." end
    return b.use.slot and slotTipText(b.use.slot, true) or "Click to remove /use " .. b.use.item .. "."
  end)
  M.chips[i] = b
  return b
end

-- The picks the checkboxes don't show, as chips on one line (a click removes one); those that don't fit are counted
-- in a last chip that opens the list.
function M.drawChips()
  if not M.chipRow then return end
  local GAP, MORE_W, MOST = 4, 34, 150
  local uses, room = pickedUses(), M.W - 2 * M.PAD - 16
  local x, used = 0, 0
  for i, use in ipairs(uses) do
    local b = M.chips[i] or makeChip(i)
    b.use = use
    b.text:SetText(use.text)
    b.cross:Show()
    local textW = min(MOST, ui.fullWidth(b.text, 0) + 1)
    b.text:SetWidth(textW)
    local w = textW + 24
    if x + w + (i < #uses and GAP + MORE_W or 0) > room then break end
    b:SetWidth(w)
    b:ClearAllPoints()
    b:SetPoint("LEFT", M.chipRow, "LEFT", x, 0)
    b:Show()
    x, used = x + w + GAP, i
  end
  local shown = used
  if used < #uses then
    shown = used + 1
    local b = M.chips[shown] or makeChip(shown)
    b.use = nil
    b.text:SetWidth(MORE_W - 12)
    b.text:SetText("+" .. (#uses - used))
    b.cross:Hide()
    b:SetWidth(MORE_W)
    b:ClearAllPoints()
    b:SetPoint("LEFT", M.chipRow, "LEFT", x, 0)
    b:Show()
  end
  for i = shown + 1, #M.chips do M.chips[i]:Hide() end
  if #uses == 0 then M.chipHint:Show() else M.chipHint:Hide() end
end

-- The checkboxes of slots whose worn item has a use: their labels in gold, the others' in white.
function M.refreshGear()
  for _, slot in ipairs(A.EQUIP_USE_SLOTS) do
    local cb = M.slotChecks[slot.id]
    if cb and cb.label then
      local info = A.equippedSlotInfo(slot.id)
      cb.onUse = info and info.useSpell and true or false
      if cb.onUse then cb.label:SetTextColor(ON_USE[1], ON_USE[2], ON_USE[3]) else cb.label:SetTextColor(1, 1, 1) end
    end
  end
  M.drawPicker()
end

-- The list's rows: the slots without a checkbox, then the bags' usable items, then picked ones no longer carried.
local function pickEntries()
  local out = { { head = "Equipped" } }
  for _, slot in ipairs(A.EQUIP_USE_SLOTS) do
    if not slot.primary then
      out[#out + 1] = { slot = slot.id, label = slot.label, info = A.equippedSlotInfo(slot.id) or {} }
    end
  end
  out[#out + 1] = { head = "Bags" }
  local carried = {}
  for _, it in ipairs(A.bagUseItems()) do
    carried[string.lower(it.name)] = true
    out[#out + 1] = { item = it.name, icon = it.icon, useSpell = it.useSpell }
  end
  for _, name in ipairs(M.useItems) do
    if not carried[string.lower(name)] then out[#out + 1] = { item = name, gone = true } end
  end
  if out[#out].head then out[#out + 1] = { note = "No usable items in your bags." } end
  return out
end

local function fillPickRow(r, e)
  r.entry = e
  local on = e.slot and M.extraSlots[e.slot] or e.item and itemIndex(e.item) and true or false
  r.on = on and true or false
  local pickable = (e.slot or e.item) and true or false
  local info = e.info or e
  if pickable then r.box:Show() else r.box:Hide() end
  if info.itemName or e.item then r.icon:Show() else r.icon:Hide() end
  if r.on then r.mark:Show() else r.mark:Hide() end
  r:EnableMouse(pickable)
  r.head:SetText(e.head or "")
  r.label:SetText(e.label or "")
  r.text:ClearAllPoints()
  r.text:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r.text:SetPoint("LEFT", r, "LEFT", e.slot and 106 or e.item and 44 or 6, 0)
  if not pickable then
    r.text:SetText(e.note or "")
    ui.quietText(r.text)
    return
  end
  r.text:SetText(e.item and (e.item .. (e.gone and " (not carried)" or "")) or info.itemName or "Empty")
  if info.useSpell then r.text:SetTextColor(ON_USE[1], ON_USE[2], ON_USE[3]) else ui.quietText(r.text) end
  if r.icon:SetTexture(macroIconPath(info.icon)) == false then r.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
end

-- Fills the open list and sizes it to its rows; past PICK_ROWS of them it scrolls.
function M.drawPicker()
  local p = M.picker
  if not (p and p:IsShown()) then return end
  M.picks = pickEntries()
  local rows = min(#M.picks, M.PICK_ROWS)
  local maxOff = #M.picks - rows
  M.pickOffset = max(0, min(M.pickOffset, maxOff))
  p:SetHeight(30 + rows * M.PICK_ROW_H + 6)
  M.syncSlider(M.pickSlider, M.pickOffset, maxOff)
  for i, r in ipairs(M.pickRows) do
    local e = i <= rows and M.picks[M.pickOffset + i] or nil
    if e then
      r:SetWidth(M.PICK_W - 8 - (maxOff > 0 and M.SCROLL_W + 2 or 0))
      fillPickRow(r, e)
      r:Show()
    else
      r.entry = nil
      r:Hide()
    end
  end
end

function M.scrollPicker(offset)
  M.pickOffset = num(offset, 0)
  M.drawPicker()
end

local function makePicker()
  local win = M.frame
  local p = newFrame("Frame", "FantasyForceRpMacroPick", win)
  p:Hide()
  p:SetFrameStrata("DIALOG")
  p:SetSize(M.PICK_W, 100)
  p:EnableMouse(true)
  try(p.SetClampedToScreen, p, true)
  try(p.EnableMouseWheel, p, true)
  p:SetScript("OnMouseWheel", function(_, delta) M.scrollPicker(M.pickOffset - delta) end)
  ui.panel(p, ui.LOOK.detail, 0)
  if ui.addDropShadow then ui.addDropShadow(p, { pad = 18, oy = -4, alpha = 0.6 }) end
  M.picker = p

  local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  title:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -9)
  title:SetText("More Items to Use")
  local close = newFrame("Button", nil, p, "UIPanelCloseButton")
  if close then
    close:SetSize(20, 20)
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", M.closePicker)
  end
  M.pickClose = close

  local sl = ui.scrollBar(p, function(o)
    if not M.drawingSlider and o ~= M.pickOffset then M.scrollPicker(o) end
  end)
  if sl then
    sl:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -30)
    sl:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -5, 6)
    sl:Hide()
  end
  M.pickSlider = sl

  for i = 1, M.PICK_ROWS do
    local r = newFrame("Button", nil, p)
    r:SetSize(M.PICK_W - 8, M.PICK_ROW_H)
    r:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -30 - (i - 1) * M.PICK_ROW_H)
    local hover = r:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    ui.paint(hover, HOVER_FILL)
    r.box = r:CreateTexture(nil, "ARTWORK", nil, 0)
    r.box:SetSize(18, 18)
    r.box:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
    r.mark = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.mark:SetAllPoints(r.box)
    r.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.icon = r:CreateTexture(nil, "ARTWORK", nil, 0)
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("LEFT", r, "LEFT", 24, 0)
    try(r.icon.SetTexCoord, r.icon, 0.08, 0.92, 0.08, 0.92)
    r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.head:SetPoint("LEFT", r, "LEFT", 6, 0)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.label:SetPoint("LEFT", r, "LEFT", 44, 0)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetJustifyH("LEFT")
    try(r.text.SetWordWrap, r.text, false)
    r:SetScript("OnClick", function(self)
      local e = self.entry
      if not e then return end
      if e.slot then M.toggleSlot(e.slot) elseif e.item then M.toggleItem(e.item) end
    end)
    ui.tip(r, function()
      local e = r.entry
      if not e then return nil end
      return e.slot and (e.label .. " (/use " .. e.slot .. ")") or e.item
    end, function()
      local e = r.entry
      if e.slot then return slotTipText(e.slot, r.on) end
      local does = e.gone and "You aren't carrying it now.\n" or e.useSpell and ("On use: " .. e.useSpell .. "\n") or ""
      return does .. (r.on and "Click to remove /use " or "Adds /use ") .. e.item .. (r.on and "." or " before this ability.")
    end)
    r:Hide()
    M.pickRows[i] = r
  end
  ui.closeOnEscape(p, true)
  return p
end

-- Opens the list beside the window (right where it fits, else left, else over it), so the preview stays in sight.
function M.openPicker()
  local win = M.frame
  if not win then return end
  M.closeRandomPicker()
  local p = M.picker or makePicker()
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local fs = num(try(win.GetEffectiveScale, win), us) / us
  local sw = num(try(UIParent.GetWidth, UIParent), 1024)
  local need = (M.PICK_W + 4) * fs
  p:ClearAllPoints()
  if num(try(win.GetRight, win), 0) * fs + need <= sw then
    p:SetPoint("TOPLEFT", win, "TOPRIGHT", 4, -68)
  elseif num(try(win.GetLeft, win), 0) * fs - need >= 0 then
    p:SetPoint("TOPRIGHT", win, "TOPLEFT", -4, -68)
  else
    p:SetPoint("TOPRIGHT", M.moreBtn, "BOTTOMRIGHT", 0, -2)
  end
  M.pickOffset = 0
  p:Show()
  M.drawPicker()
end

function M.closePicker()
  if M.picker then M.picker:Hide() end
end

function M.togglePicker()
  if M.picker and M.picker:IsShown() then M.closePicker() else M.openPicker() end
end

-- --------------------------------------------------- random spell pool picker --

local function randomKeyIndex(key)
  local low = string.lower(tostring(key or ""))
  for i, k in ipairs(M.randomWith or {}) do
    if string.lower(k) == low then return i end
  end
  return nil
end

local function isBaseRandomKey(s, key)
  if type(s) ~= "table" or type(s.randomKeys) ~= "table" then return false end
  local low = string.lower(tostring(key or ""))
  for _, k in ipairs(s.randomKeys) do
    if string.lower(tostring(k)) == low then return true end
  end
  return false
end

local function randomEntries()
  local cur = M.key and rp.find(M.key) or nil
  local out = {}
  if not cur then return out end
  local selfKey = string.lower(str(cur.key))
  local seen = { [selfKey] = true }
  local baseKeys = {}
  if type(cur.randomKeys) == "table" then
    for _, k in ipairs(cur.randomKeys) do baseKeys[string.lower(str(k))] = true end
  end
  local siblings, others = {}, {}
  local function canAdd(entry)
    if type(entry) ~= "table" or not entry.key then return false end
    if A.isRandomEntry and A.isRandomEntry(entry) then return false end
    local k = string.lower(str(entry.key))
    if seen[k] then return false end
    return A.castLine(entry) ~= nil or randomKeyIndex(k) ~= nil or baseKeys[k] == true
  end
  local function push(dst, entry, isBase)
    local k = string.lower(str(entry.key))
    seen[k] = true
    dst[#dst + 1] = {
      key = entry.key,
      label = str(entry.label or entry.key),
      icon = sitIconPath(entry),
      base = isBase and true or false,
    }
  end
  -- 1. Sibling spells from the same flyout ring (e.g. Incubus beside Succubus, sibling Portals)
  for _, s in ipairs(rp.all()) do
    if type(s.flyout) == "table" then
      local inRing = false
      for _, f in ipairs(s.flyout) do
        if f and f.key and (string.lower(str(f.key)) == selfKey or baseKeys[string.lower(str(f.key))]) then
          inRing = true
          break
        end
      end
      if inRing then
        for _, f in ipairs(s.flyout) do
          if canAdd(f) then push(siblings, f, baseKeys[string.lower(str(f.key))]) end
        end
      end
    end
  end
  -- 2. Other learned castable spells
  for _, s in ipairs(rp.all()) do
    if type(s.flyout) == "table" then
      for _, f in ipairs(s.flyout) do
        if canAdd(f) then push(others, f, baseKeys[string.lower(str(f.key))]) end
      end
    elseif canAdd(s) then
      push(others, s, baseKeys[string.lower(str(s.key))])
    end
  end
  table.sort(others, function(a, b) return a.label < b.label end)
  if #siblings > 0 then
    out[#out + 1] = { head = "Same Group" }
    for _, e in ipairs(siblings) do out[#out + 1] = e end
  end
  if #others > 0 then
    out[#out + 1] = { head = "Other Learned Spells" }
    for _, e in ipairs(others) do out[#out + 1] = e end
  end
  if #out == 0 then
    out[1] = { note = "No other learned spells available." }
  end
  return out
end

function M.syncRandomBtn()
  local s = M.key and rp.find(M.key) or nil
  local opts = M.currentOpts()
  local isRand = s and A.isRandomMacro and A.isRandomMacro(s, opts) or false
  local pool = isRand and A.randomPool(s, opts, false) or {}
  local n = #pool
  if M.randomBtn then
    local label = n >= 2 and ("Random (" .. n .. ")") or "Randomize..."
    M.randomBtn:SetText(label)
    local fs = M.randomBtn.Text or M.randomBtn.text or try(M.randomBtn.GetFontString, M.randomBtn)
    if fs and fs.SetTextColor then
      if n >= 2 then fs:SetTextColor(1, 0.86, 0.34) else fs:SetTextColor(1, 0.82, 0) end
    end
  end
  if M.prevHeading then
    if n >= 2 then
      M.prevHeading:SetText("Macro Preview (rotates " .. n .. " spells)")
    else
      M.prevHeading:SetText("Macro Preview")
    end
  end
end

function M.toggleRandomKey(key)
  local s = M.key and rp.find(M.key) or nil
  if not key or (s and isBaseRandomKey(s, key)) then return end
  local i = randomKeyIndex(key)
  if i then table.remove(M.randomWith, i) else M.randomWith[#M.randomWith + 1] = string.lower(str(key)) end
  M.syncRandomBtn()
  M.drawRandomPicker()
  M.updatePreview()
end

local function fillRandomPickRow(r, e)
  r.entry = e
  local pickable = e.key ~= nil
  local on = pickable and (e.base or randomKeyIndex(e.key) ~= nil)
  r.on = on and true or false
  if pickable then r.box:Show() else r.box:Hide() end
  if pickable and e.icon then r.icon:Show() else r.icon:Hide() end
  if r.on then r.mark:Show() else r.mark:Hide() end
  r:EnableMouse(pickable)
  r.head:SetText(e.head or "")
  r.text:ClearAllPoints()
  r.text:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r.text:SetPoint("LEFT", r, "LEFT", pickable and 44 or 6, 0)
  if not pickable then
    r.text:SetText(e.note or "")
    ui.quietText(r.text)
    return
  end
  r.text:SetText(e.base and (e.label .. " (included)") or e.label)
  if e.base then
    r.text:SetTextColor(0.84, 0.78, 0.56)
  elseif r.on then
    r.text:SetTextColor(ON_USE[1], ON_USE[2], ON_USE[3])
  else
    r.text:SetTextColor(1, 1, 1)
  end
  if r.icon:SetTexture(macroIconPath(e.icon)) == false then r.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
end

function M.drawRandomPicker()
  local p = M.randomPicker
  if not (p and p:IsShown()) then return end
  M.randomPicks = randomEntries()
  local rows = min(#M.randomPicks, M.PICK_ROWS)
  local maxOff = #M.randomPicks - rows
  M.randomPickOffset = max(0, min(M.randomPickOffset, maxOff))
  p:SetHeight(30 + rows * M.PICK_ROW_H + 6)
  M.syncSlider(M.randomPickSlider, M.randomPickOffset, maxOff)
  for i, r in ipairs(M.randomPickRows) do
    local e = i <= rows and M.randomPicks[M.randomPickOffset + i] or nil
    if e then
      r:SetWidth(M.PICK_W - 8 - (maxOff > 0 and M.SCROLL_W + 2 or 0))
      fillRandomPickRow(r, e)
      r:Show()
    else
      r.entry = nil
      r:Hide()
    end
  end
end

function M.scrollRandomPicker(offset)
  M.randomPickOffset = num(offset, 0)
  M.drawRandomPicker()
end

local function makeRandomPicker()
  local win = M.frame
  local p = newFrame("Frame", "FantasyForceRpMacroRandomPick", win)
  p:Hide()
  p:SetFrameStrata("DIALOG")
  p:SetSize(M.PICK_W, 100)
  p:EnableMouse(true)
  try(p.SetClampedToScreen, p, true)
  try(p.EnableMouseWheel, p, true)
  p:SetScript("OnMouseWheel", function(_, delta) M.scrollRandomPicker(M.randomPickOffset - delta) end)
  ui.panel(p, ui.LOOK.detail, 0)
  if ui.addDropShadow then ui.addDropShadow(p, { pad = 18, oy = -4, alpha = 0.6 }) end
  M.randomPicker = p

  local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  title:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -9)
  title:SetText("Randomize Macro Spells")
  local close = newFrame("Button", nil, p, "UIPanelCloseButton")
  if close then
    close:SetSize(20, 20)
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", M.closeRandomPicker)
  end
  M.randomPickClose = close

  local sl = ui.scrollBar(p, function(o)
    if not M.drawingSlider and o ~= M.randomPickOffset then M.scrollRandomPicker(o) end
  end)
  if sl then
    sl:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -30)
    sl:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -5, 6)
    sl:Hide()
  end
  M.randomPickSlider = sl

  for i = 1, M.PICK_ROWS do
    local r = newFrame("Button", nil, p)
    r:SetSize(M.PICK_W - 8, M.PICK_ROW_H)
    r:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -30 - (i - 1) * M.PICK_ROW_H)
    local hover = r:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    ui.paint(hover, HOVER_FILL)
    r.box = r:CreateTexture(nil, "ARTWORK", nil, 0)
    r.box:SetSize(18, 18)
    r.box:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
    r.mark = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.mark:SetAllPoints(r.box)
    r.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.icon = r:CreateTexture(nil, "ARTWORK", nil, 0)
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("LEFT", r, "LEFT", 24, 0)
    try(r.icon.SetTexCoord, r.icon, 0.08, 0.92, 0.08, 0.92)
    r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.head:SetPoint("LEFT", r, "LEFT", 6, 0)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetJustifyH("LEFT")
    try(r.text.SetWordWrap, r.text, false)
    r:SetScript("OnClick", function(self)
      local e = self.entry
      if e and e.key and not e.base then M.toggleRandomKey(e.key) end
    end)
    ui.tip(r, function()
      local e = r.entry
      return e and e.label or nil
    end, function()
      local e = r.entry
      if not e then return nil end
      if e.base then return "Included automatically in this random macro." end
      return r.on and "Click to remove from this random macro pool."
        or "Click to randomly rotate with this spell and speak its matching RP line."
    end)
    r:Hide()
    M.randomPickRows[i] = r
  end
  ui.closeOnEscape(p, true)
  return p
end

function M.openRandomPicker()
  local win = M.frame
  if not win then return end
  M.closePicker()
  local p = M.randomPicker or makeRandomPicker()
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local fs = num(try(win.GetEffectiveScale, win), us) / us
  local sw = num(try(UIParent.GetWidth, UIParent), 1024)
  local need = (M.PICK_W + 4) * fs
  p:ClearAllPoints()
  if num(try(win.GetRight, win), 0) * fs + need <= sw then
    p:SetPoint("TOPLEFT", win, "TOPRIGHT", 4, -68)
  elseif num(try(win.GetLeft, win), 0) * fs - need >= 0 then
    p:SetPoint("TOPRIGHT", win, "TOPLEFT", -4, -68)
  else
    p:SetPoint("TOPRIGHT", M.randomBtn, "BOTTOMRIGHT", 0, -2)
  end
  M.randomPickOffset = 0
  p:Show()
  M.drawRandomPicker()
end

function M.closeRandomPicker()
  if M.randomPicker then M.randomPicker:Hide() end
end

function M.toggleRandomPicker()
  if M.randomPicker and M.randomPicker:IsShown() then M.closeRandomPicker() else M.openRandomPicker() end
end

function M.setStatus(msg, isError)
  M.lastStatus = msg
  if not M.statusText then return end
  M.statusText:SetText(msg or "")
  if isError then
    M.statusText:SetTextColor(1, 0.36, 0.36)
  else
    ui.textIn(M.statusText, ui.LOOK.footer)
  end
end

-- Sets a scroll bar to its list's place without its own callback answering; hidden when there's nothing to scroll.
function M.syncSlider(sl, offset, maxOff)
  if not sl then return end
  M.drawingSlider = true
  sl:SetMinMaxValues(0, maxOff)
  sl:SetValue(offset)
  if maxOff > 0 then sl:Show() else sl:Hide() end
  M.drawingSlider = false
end

-- Puts the macro's lines in the preview's well: only the whole lines that fit it, from the one scrolled to, so none is
-- ever cut in half or drawn over the buttons below. (The well clips too, for one line taller than all of it.)
function M.layoutPreview()
  local fs, view = M.previewText, M.previewView
  if not (fs and view) then return end
  local body = M.lastStats and M.lastStats.body or ""
  local lines = {}
  for line in ((body ~= "" and body or "(no macro lines)") .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
  local room, wide = M.PREVIEW_H - 6, M.W - 2 * M.PAD - 16 - 12
  local function fits(from, to)
    fs:SetText(table.concat(lines, "\n", from, to))
    return num(try(fs.GetStringHeight, fs), 0) <= room
  end
  fs:SetWidth(wide)
  local over = 0
  if not fits(1, #lines) then
    fs:SetWidth(wide - M.SCROLL_W)
    over = #lines - 1
    while over > 1 and fits(over, #lines) do over = over - 1 end
  end
  M.previewOver = over
  M.previewOffset = max(0, min(M.previewOffset, over))
  local from = M.previewOffset + 1
  local to = over > 0 and from or #lines
  while to < #lines and fits(from, to + 1) do to = to + 1 end
  fs:SetText(table.concat(lines, "\n", from, to))
  M.syncSlider(M.previewSlider, M.previewOffset, over)
end

function M.scrollPreview(offset)
  M.previewOffset = num(offset, 0)
  M.layoutPreview()
end

-- Updates live macro preview, byte counter, and Save & Put on Bar enabled state.
function M.updatePreview(forceCombat)
  local s = M.key and rp.find(M.key) or nil
  local opts = M.currentOpts()
  local stats = s and A.macroStats(s, opts) or { body = "", len = 0, over = false }
  M.lastStats = stats
  M.syncRandomBtn()
  M.layoutPreview()
  if M.counterText then
    M.counterText:SetText(tostring(stats.len) .. " / " .. tostring(A.MACRO_LIMIT))
    if stats.over then
      M.counterText:SetTextColor(1, 0.30, 0.30)
    else
      M.counterText:SetTextColor(0.76, 0.90, 0.72)
    end
  end
  local combat = forceCombat or inCombat()
  if M.saveBtn then
    if combat or stats.over or not s then
      M.saveBtn:Disable()
    else
      M.saveBtn:Enable()
    end
  end
end

-- Refreshes the existing character & account macros list and its scrollbar.
function M.refreshMacros(forceCombat)
  local cur = M.key and rp.find(M.key) or nil
  if cur and cur.silent then
    M.macros = {}
    M.macroOffset = 0
    M.syncSlider(M.macroSlider, 0, 0)
    for i = 1, M.MACRO_ROWS do
      local r = M.macroRows[i]
      if r then r.macro = nil; r:Hide() end
    end
    if M.emptyMacros then
      M.emptyMacros:SetText("Silent ability - no /rp chat line to attach.")
      M.emptyMacros:Show()
    end
    return
  end
  if M.emptyMacros then
    M.emptyMacros:SetText("No other character or account macros found. Create one in /macro first.")
  end
  local combat = forceCombat or inCombat()
  M.macros = A.listPlayerMacros(M.key)
  local total = #M.macros
  local maxOff = max(0, total - M.MACRO_ROWS)
  M.macroOffset = max(0, min(M.macroOffset or 0, maxOff))
  local needScroll = maxOff > 0

  M.syncSlider(M.macroSlider, M.macroOffset, maxOff)

  local rowW = (M.W - 2 * M.PAD - 8) - (needScroll and (M.SCROLL_W + 4) or 0)
  for i = 1, M.MACRO_ROWS do
    local r = M.macroRows[i]
    local m = M.macros[M.macroOffset + i]
    if r then
      r.macro = m
      if m then
        r:SetWidth(rowW)
        if r.icon then
          if r.icon:SetTexture(macroIconPath(m.icon)) == false then
            r.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
          end
        end
        if r.badge then
          if m.scope == "character" then
            r.badge:SetText("[Char]")
            r.badge:SetTextColor(0.95, 0.80, 0.35)
          else
            r.badge:SetText("[Acct]")
            r.badge:SetTextColor(0.55, 0.82, 1.0)
          end
        end
        if r.nameText then
          r.nameText:SetText(m.name)
          r.nameText:SetWidth(max(40, rowW - 154))
        end
        if r.actionBtn then
          r.actionBtn:SetText(m.hasRp and "Remove /rp" or "Add /rp")
          if combat then r.actionBtn:Disable() else r.actionBtn:Enable() end
        end
        ui.markRow(r, i % 2 == 0, false)
        if r.hoverFill then r.hoverFill:Hide() end
        r:Show()
      else
        r:Hide()
      end
    end
  end

  if M.emptyMacros then
    if total == 0 then M.emptyMacros:Show() else M.emptyMacros:Hide() end
  end
end

function M.scrollMacros(newOffset)
  local maxOff = max(0, #(M.macros or {}) - M.MACRO_ROWS)
  local clamped = max(0, min(maxOff, num(newOffset, 0)))
  if clamped ~= M.macroOffset then
    M.macroOffset = clamped
    M.refreshMacros()
  end
end

function M.saveAndPutOnBar()
  if not M.key then return end
  if inCombat() then
    M.setStatus("Cannot build or edit macros in combat.", true)
    return
  end
  local s = rp.find(M.key)
  if not s then
    M.setStatus("RP ability not found.", true)
    return
  end
  local opts = M.currentOpts()
  local stats = A.macroStats(s, opts)
  if stats.over then
    M.setStatus("Macro exceeds " .. A.MACRO_LIMIT .. " characters (" .. stats.len .. " / " .. A.MACRO_LIMIT .. ").", true)
    return
  end
  A.setMacroOpts(s.key, opts)
  local why = rp.toBar(s.key, true)
  if why then
    M.setStatus(why, true)
  else
    if stats.pool and #stats.pool >= 2 then
      M.setStatus("Saved and picked up RP " .. s.key .. " (rotates " .. #stats.pool .. " spells) - drop it on any action bar.", false)
    else
      M.setStatus("Saved and picked up RP " .. s.key .. " - drop it on any action bar.", false)
    end
  end
  M.updatePreview()
  M.refreshMacros()
  if ns.rpSpells and ns.rpSpells.frame and ns.rpSpells.frame:IsShown() then
    pcall(ns.rpSpells.draw)
  end
end

function M.copyCommand()
  if not M.key then return end
  local s = rp.find(M.key)
  if s and s.silent then return end
  local cmd = "/rp " .. M.key
  if M.copyBox then
    if M.copyBox.setValue then M.copyBox.setValue(cmd) else M.copyBox:SetText(cmd) end
    try(M.copyBox.SetFocus, M.copyBox)
    try(M.copyBox.HighlightText, M.copyBox)
  end
  M.setStatus("Press Ctrl+C to copy " .. cmd .. ".", false)
end

local function showMacroRowTip(owner, m)
  local tt = GameTooltip
  if not (tt and owner and m) then return end
  try(tt.SetOwner, tt, owner, "ANCHOR_RIGHT")
  try(tt.SetText, tt, m.name)
  try(tt.AddLine, tt, m.scope == "character" and "Character macro" or "Account macro", 0.82, 0.82, 0.82, true)
  if m.body and m.body ~= "" then
    try(tt.AddLine, tt, m.body, 0.55, 0.85, 1, true)
  end
  if inCombat() then
    try(tt.AddLine, tt, "Macros can only be edited out of combat.", 1, 0.72, 0.35, true)
  elseif m.hasRp then
    try(tt.AddLine, tt, "Click Remove /rp to remove /rp " .. str(M.key) .. " from this macro.", 1, 0.82, 0, true)
  else
    try(tt.AddLine, tt, "Click Add /rp to append /rp " .. str(M.key) .. " without changing existing lines.", 1, 0.82, 0, true)
  end
  try(tt.Show, tt)
end

function M.make()
  if M.frame ~= nil then return M.frame or nil end
  local win = ui.makeChrome("RpMacroUI", "Action Bar Macro", M.W, M.H)
  M.frame = win or false
  if not win then return nil end
  if ui and ui.addDropShadow then ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 }) end
  win:HookScript("OnHide", function()
    M.closePicker()
    M.closeRandomPicker()
    local p = ns.ff and ns.ff.panel
    if p and type(p.sound) == "function" then
      p.sound("IG_MAINMENU_CLOSE", 851)
    else
      local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_CLOSE or 851
      try(PlaySound, kit, "SFX")
    end
  end)
  ui.closeOnEscape(win, true)
  M.baseScale = num(try(win.GetScale, win), 1)
  local pg = rp.page(win)
  M.page = pg
  local innerW = M.W - 2 * M.PAD

  -- 1. Header bar: ability icon + "<Label> - Action Bar Macro"
  local head = newFrame("Frame", nil, pg)
  head:SetPoint("TOPLEFT", pg, "TOPLEFT", M.PAD, -28)
  head:SetSize(innerW, 34)
  ui.panel(head, ui.LOOK.detail, 0)
  M.header = head

  local iconRim = newFrame("Frame", nil, head)
  iconRim:SetSize(24, 24)
  iconRim:SetPoint("LEFT", head, "LEFT", 6, 0)
  local rimTex = iconRim:CreateTexture(nil, "BORDER")
  rimTex:SetAllPoints()
  rimTex:SetColorTexture(RIM_GOLD[1], RIM_GOLD[2], RIM_GOLD[3], RIM_GOLD[4])
  M.headerIcon = iconRim:CreateTexture(nil, "ARTWORK")
  M.headerIcon:SetSize(22, 22)
  M.headerIcon:SetPoint("CENTER", iconRim, "CENTER", 0, 0)
  try(M.headerIcon.SetTexCoord, M.headerIcon, 0.08, 0.92, 0.08, 0.92)

  M.titleText = head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  M.titleText:SetPoint("TOPLEFT", iconRim, "TOPRIGHT", 8, 2)
  M.titleText:SetWidth(innerW - 124)
  M.titleText:SetJustifyH("LEFT")
  try(M.titleText.SetWordWrap, M.titleText, false)

  M.subText = ui.textIn(head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  M.subText:SetPoint("BOTTOMLEFT", iconRim, "BOTTOMRIGHT", 8, -2)
  M.subText:SetWidth(innerW - 124)
  M.subText:SetJustifyH("LEFT")

  M.spellbookBtn = ui.button(head, 0, 0, 78, "Spellbook...", function() M.openSpellbook() end,
    "Pick any learned spell from your Spellbook to build an RP macro or add to Wheel Spells.")
  if M.spellbookBtn then
    M.spellbookBtn:ClearAllPoints()
    M.spellbookBtn:SetSize(78, 20)
    M.spellbookBtn:SetPoint("RIGHT", head, "RIGHT", -6, 0)
    local sfs = M.spellbookBtn.Text or M.spellbookBtn.text or try(M.spellbookBtn.GetFontString, M.spellbookBtn)
    if sfs and sfs.SetFontObject then try(sfs.SetFontObject, sfs, GameFontNormalSmall) end
  end

  -- 2. Quick Macro Options section
  local optCard = newFrame("Frame", nil, pg)
  optCard:SetPoint("TOPLEFT", pg, "TOPLEFT", M.PAD, -68)
  optCard:SetSize(innerW, 496)
  ui.panel(optCard, ui.LOOK.detail, 0)
  M.optCard = optCard

  local optHeading = optCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  optHeading:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -7)
  optHeading:SetText("Quick Macro Options")

  M.resetBtn = ui.button(optCard, innerW - 60, -4, 52, "Reset", function() M.resetDefaults() end,
    "Clear all options, equipped/bag items, and extra lines back to the clean default macro.")
  if M.resetBtn then
    M.resetBtn:SetHeight(18)
    local rfs = M.resetBtn.Text or M.resetBtn.text or try(M.resetBtn.GetFontString, M.resetBtn)
    if rfs and rfs.SetFontObject then try(rfs.SetFontObject, rfs, GameFontNormalSmall) end
  end

  M.cbStop = ui.check(optCard, 8, -24, "Stop casting (/stopcasting)", function()
    M.updatePreview()
  end, "Prepends /stopcasting so this ability interrupts your current cast or channel immediately.")

  M.cbDismount = ui.check(optCard, 200, -24, "Dismount (/dismount)", function()
    M.updatePreview()
  end, "Adds /dismount [mounted] so you dismount cleanly before casting.")

  M.cbStartAttack = ui.check(optCard, 8, -48, "Start attack (/startattack)", function()
    M.updatePreview()
  end, "Adds /startattack so auto-attack begins immediately even while waiting on energy or rage.")

  M.cbNoCancel = ui.check(optCard, 8, -48, "Keep stealth (!Stealth)", function()
    M.updatePreview()
  end, "Uses !Stealth / !Prowl so pressing the macro again never accidentally breaks stealth.")
  if M.cbNoCancel then M.cbNoCancel:Hide() end

  M.cbPetAttack = ui.check(optCard, 200, -48, "Pet attack (/petattack)", function()
    M.updatePreview()
  end, "Adds /petattack to send your pet at your current target.")
  if M.cbPetAttack then M.cbPetAttack:Hide() end

  M.cbCancelForm = ui.check(optCard, 200, -48, "Cancel form (/cancelform)", function()
    M.updatePreview()
  end, "Adds /cancelform before casting (leaves Druid forms, Ghost Wolf, or Shadowform cleanly).")
  if M.cbCancelForm then M.cbCancelForm:Hide() end

  M.cbCombatOnly = ui.check(optCard, 8, -72, "Combat only ([combat])", function()
    M.updatePreview()
  end, "Adds [combat] so this macro only fires while you are in combat (great for trinket and burst macros).")

  M.cbAltSelf = ui.check(optCard, 192, -72, "Alt self-cast (Alt @player)", function()
    M.updatePreview()
  end, "Prepends [mod:alt,@player] so holding Alt always casts on yourself without losing your target.")
  if M.cbAltSelf then M.cbAltSelf:Hide() end

  M.cbNoChannel = ui.check(optCard, 8, -96, "Don't clip channel ([nochanneling])", function()
    M.updatePreview()
  end, "Protects active channeled spells from being clipped. With Stop casting, prepends /stopmacro [channeling].")

  M.randomBtn = ui.button(optCard, innerW - 112, -97, 104, "Randomize...", function() M.toggleRandomPicker() end)
  if M.randomBtn then
    M.randomBtn:SetHeight(20)
    local rfs = M.randomBtn.Text or M.randomBtn.text or try(M.randomBtn.GetFontString, M.randomBtn)
    if rfs and rfs.SetFontObject then try(rfs.SetFontObject, rfs, GameFontNormalSmall) end
    ui.tip(M.randomBtn, "Randomize Macro Spells", function()
      local s = M.key and rp.find(M.key) or nil
      local pool = s and A.isRandomMacro(s, M.currentOpts()) and A.randomPool(s, M.currentOpts(), false) or nil
      if pool and #pool >= 2 then
        local names = {}
        for _, p in ipairs(pool) do names[#names + 1] = str(p.label or p.key) end
        return "Rotates randomly between: " .. table.concat(names, ", ")
          .. ".\nSpeaks the rolled spell's RP line and keeps the icon and tooltip steady as a surprise."
      end
      return "Pick other learned spells to randomly rotate with this macro, speaking the matching RP line for whichever spell is rolled."
    end)
  end

  M.targetRow = newFrame("Frame", nil, optCard)
  M.targetRow:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -122)
  M.targetRow:SetSize(innerW - 16, 22)
  local tgtLabel = M.targetRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  tgtLabel:SetPoint("LEFT", M.targetRow, "LEFT", 2, 0)
  tgtLabel:SetText("Target:")
  M.targetLabel = tgtLabel
  for i = 1, 5 do
    local tb = newFrame("Button", nil, M.targetRow)
    tb:SetSize(64, 20)
    ui.panel(tb, ui.LOOK.list, 0)
    tb.activeFill = tb:CreateTexture(nil, "BACKGROUND", nil, -4)
    tb.activeFill:SetAllPoints()
    ui.paint(tb.activeFill, { 0.42, 0.30, 0.08, 0.65, to = { 0.24, 0.16, 0.04, 0.45 }, across = true })
    tb.activeFill:Hide()
    local hl = tb:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    ui.paint(hl, HOVER_FILL)
    tb.text = tb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tb.text:SetPoint("CENTER", tb, "CENTER", 0, 0)
    try(tb.text.SetWordWrap, tb.text, false)
    tb:SetScript("OnClick", function(self)
      if self.mode == nil then return end
      M.targetMode = self.mode
      M.syncTargetBtns()
      M.updatePreview()
    end)
    ui.tip(tb, function() return tb.tipTitle end, function() return tb.tipBody end)
    tb:Hide()
    M.targetBtns[i] = tb
  end
  M.targetRow:Hide()

  -- the worn items to use: a checkbox for each primary slot, two to a line; the rest are in the list
  local useHeading = optCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  useHeading:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -151)
  useHeading:SetText("Use Equipped Items")
  M.useHeading = useHeading

  M.moreBtn = ui.button(optCard, innerW - 112, -146, 104, "+ More / Bags", function() M.togglePicker() end,
    "Rings, weapons, the other worn slots, and usable items in your bags.")
  if M.moreBtn then
    M.moreBtn:SetHeight(20)
    local fs = M.moreBtn.Text or M.moreBtn.text or try(M.moreBtn.GetFontString, M.moreBtn)
    if fs and fs.SetFontObject then try(fs.SetFontObject, fs, GameFontNormalSmall) end
  end

  local n = 0
  for _, slot in ipairs(A.EQUIP_USE_SLOTS) do
    if slot.primary then
      local label = slot.label .. " (/use " .. slot.id .. ")"
      local cb = ui.check(optCard, 8 + (n % 2) * 188, -168 - floor(n / 2) * 20, label, function() M.updatePreview() end)
      if cb then
        ui.tip(cb, label, function() return slotTipText(slot.id) end)
        M.slotChecks[slot.id] = cb
      end
      n = n + 1
    end
  end
  M.cbTrinket1, M.cbTrinket2 = M.slotChecks[13], M.slotChecks[14]

  M.chipRow = newFrame("Frame", nil, optCard)
  M.chipRow:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -255)
  M.chipRow:SetSize(innerW - 16, 18)
  M.chipHint = ui.quietText(M.chipRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  M.chipHint:SetPoint("LEFT", M.chipRow, "LEFT", 2, 0)
  M.chipHint:SetText("Rings, weapons and potions are in More / Bags.")

  M.cbQuietItems = ui.check(optCard, 8, -276, "Hide 'not ready' errors for /use items", function()
    M.updatePreview()
  end, "Adds /run UIErrorsFrame:Clear() after /use lines so items on cooldown don't spam red error text.")

  local extraLabel = ui.textIn(optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  extraLabel:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -302)
  extraLabel:SetWidth(innerW - 20)
  extraLabel:SetJustifyH("LEFT")
  extraLabel:SetText("Extra macro lines (e.g. /dismount, /petattack, /use [combat] ...)")

  local extraWell = newFrame("Button", nil, optCard)
  extraWell:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -317)
  extraWell:SetSize(innerW - 16, 34)
  ui.panel(extraWell, ui.LOOK.list, 0)
  M.extraWell = extraWell

  local extraBox = newFrame("EditBox", "FantasyForceRpMacroExtra", extraWell)
  extraBox:SetPoint("TOPLEFT", extraWell, "TOPLEFT", 6, -4)
  extraBox:SetPoint("BOTTOMRIGHT", extraWell, "BOTTOMRIGHT", -6, 4)
  extraBox:SetAutoFocus(false)
  try(extraBox.SetMultiLine, extraBox, true)
  try(extraBox.SetMaxLetters, extraBox, 255)
  try(extraBox.SetFontObject, extraBox, GameFontHighlightSmall)
  extraBox:SetScript("OnTextChanged", function()
    if not M.loading then M.updatePreview() end
  end)
  extraBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  extraWell:SetScript("OnClick", function() try(extraBox.SetFocus, extraBox) end)
  M.extraBox = extraBox

  local prevHeading = optCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  prevHeading:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -357)
  prevHeading:SetText("Macro Preview")
  M.prevHeading = prevHeading

  M.counterText = optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  M.counterText:SetPoint("TOPRIGHT", optCard, "TOPRIGHT", -10, -357)
  M.counterText:SetJustifyH("RIGHT")

  local prevWell = newFrame("Frame", nil, optCard)
  prevWell:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -371)
  prevWell:SetSize(innerW - 16, M.PREVIEW_H)
  ui.panel(prevWell, ui.LOOK.list, 0)
  try(prevWell.SetClipsChildren, prevWell, true)
  try(prevWell.EnableMouseWheel, prevWell, true)
  prevWell:SetScript("OnMouseWheel", function(_, delta) M.scrollPreview(M.previewOffset - delta) end)
  M.previewWell = prevWell

  -- the well inside its margins, where the text goes (M.layoutPreview)
  local view = newFrame("Frame", nil, prevWell)
  view:SetPoint("TOPLEFT", prevWell, "TOPLEFT", 6, -3)
  view:SetSize(innerW - 28, M.PREVIEW_H - 6)
  try(view.SetClipsChildren, view, true)
  M.previewView = view

  M.previewText = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  M.previewText:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
  M.previewText:SetWidth(innerW - 28)
  M.previewText:SetJustifyH("LEFT")
  M.previewText:SetJustifyV("TOP")
  try(M.previewText.SetWordWrap, M.previewText, true)

  local psl = ui.scrollBar(prevWell, function(o)
    if not M.drawingSlider and o ~= M.previewOffset then M.scrollPreview(o) end
  end)
  if psl then
    psl:SetPoint("TOPRIGHT", prevWell, "TOPRIGHT", -3, -3)
    psl:SetPoint("BOTTOMRIGHT", prevWell, "BOTTOMRIGHT", -3, 3)
    psl:Hide()
  end
  M.previewSlider = psl

  M.saveBtn = ui.button(optCard, 8, -463, 140, "Save & Put on Bar", function()
    M.saveAndPutOnBar()
  end)
  if M.saveBtn then
    try(M.saveBtn.SetMotionScriptsWhileDisabled, M.saveBtn, true)
    ui.tip(M.saveBtn, "Save & Put on Bar", function()
      if inCombat() then return "Macros can only be created or updated out of combat." end
      if M.lastStats and M.lastStats.over then
        return "Shorten your extra lines so the macro fits within 255 characters."
      end
      return "Saves these options, rebuilds your RP macro, and picks it up onto your cursor."
    end)
  end

  M.copyBtn = ui.button(optCard, 154, -463, 80, "Copy /rp", function()
    M.copyCommand()
  end, "Selects the /rp command so you can press Ctrl+C and paste it into any macro.")

  M.copyBox = ui.copyBox(optCard, 246, -464, innerW - 254,
    "Press Ctrl+C to copy this /rp slash command into any custom macro.")

  -- 3. Attach /rp <key> to an Existing Macro section
  local listCard = newFrame("Frame", nil, pg)
  listCard:SetPoint("TOPLEFT", pg, "TOPLEFT", M.PAD, -570)
  listCard:SetSize(innerW, 162)
  ui.panel(listCard, ui.LOOK.list, 0)
  try(listCard.EnableMouseWheel, listCard, true)
  listCard:SetScript("OnMouseWheel", function(_, delta) M.scrollMacros((M.macroOffset or 0) - delta) end)
  M.macroList = listCard

  M.attachHeader = listCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  M.attachHeader:SetPoint("TOPLEFT", listCard, "TOPLEFT", 10, -8)
  M.attachHeader:SetWidth(innerW - 20)
  M.attachHeader:SetJustifyH("LEFT")
  M.attachHeader:SetText("Or Attach /rp to an Existing Macro")

  local sl = ui.scrollBar(listCard, function(o)
    if not M.drawingSlider and o ~= M.macroOffset then
      M.macroOffset = o
      M.refreshMacros()
    end
  end)
  if sl then
    sl:SetPoint("TOPRIGHT", listCard, "TOPRIGHT", -3, -26)
    sl:SetPoint("BOTTOMRIGHT", listCard, "BOTTOMRIGHT", -3, 6)
    sl:Hide()
  end
  M.macroSlider = sl

  for i = 1, M.MACRO_ROWS do
    local r = newFrame("Button", nil, listCard)
    r:SetSize(innerW - 8, M.MACRO_ROW_H)
    r:SetPoint("TOPLEFT", listCard, "TOPLEFT", 4, -28 - (i - 1) * M.MACRO_ROW_H)
    ui.lookRow(r)
    r:EnableMouse(true)
    try(r.EnableMouseWheel, r, true)
    r:SetScript("OnMouseWheel", function(_, delta) M.scrollMacros((M.macroOffset or 0) - delta) end)

    r.hoverFill = r:CreateTexture(nil, "BACKGROUND", nil, -5)
    r.hoverFill:SetAllPoints()
    ui.paint(r.hoverFill, HOVER_FILL)
    r.hoverFill:Hide()

    local mRim = newFrame("Frame", nil, r)
    mRim:SetSize(20, 20)
    mRim:SetPoint("LEFT", r, "LEFT", 4, 0)
    local mRimTex = mRim:CreateTexture(nil, "BORDER")
    mRimTex:SetAllPoints()
    mRimTex:SetColorTexture(RIM_BRONZE[1], RIM_BRONZE[2], RIM_BRONZE[3], RIM_BRONZE[4])
    r.icon = mRim:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(18, 18)
    r.icon:SetPoint("CENTER", mRim, "CENTER", 0, 0)
    try(r.icon.SetTexCoord, r.icon, 0.08, 0.92, 0.08, 0.92)

    r.badge = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.badge:SetPoint("LEFT", mRim, "RIGHT", 6, 0)
    r.badge:SetWidth(38)
    r.badge:SetJustifyH("LEFT")

    r.nameText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.nameText:SetPoint("LEFT", r.badge, "RIGHT", 4, 0)
    r.nameText:SetJustifyH("LEFT")
    try(r.nameText.SetWordWrap, r.nameText, false)

    local btn = ui.button(r, 0, 0, 78, "Add /rp", function()
      local m = r.macro
      if not (m and M.key) then return end
      local ok, msg
      if m.hasRp then
        ok, msg = A.detachRpFromMacro(m.idx, M.key)
      else
        ok, msg = A.attachRpToMacro(m.idx, M.key)
      end
      M.setStatus(msg, not ok)
      M.refreshMacros()
    end)
    if btn then
      btn:ClearAllPoints()
      btn:SetSize(78, 20)
      btn:SetPoint("RIGHT", r, "RIGHT", -4, 0)
      local bfs = btn.Text or btn.text or try(btn.GetFontString, btn)
      if bfs and bfs.SetFontObject then try(bfs.SetFontObject, bfs, GameFontNormalSmall) end
      try(btn.SetMotionScriptsWhileDisabled, btn, true)
      btn:SetScript("OnEnter", function(self)
        if r.hoverFill then r.hoverFill:Show() end
        showMacroRowTip(self, r.macro)
      end)
      btn:SetScript("OnLeave", function()
        if r.hoverFill then r.hoverFill:Hide() end
        hideTooltip()
      end)
    end
    r.actionBtn = btn

    r:SetScript("OnEnter", function(self)
      if r.hoverFill then r.hoverFill:Show() end
      showMacroRowTip(self, r.macro)
    end)
    r:SetScript("OnLeave", function()
      if r.hoverFill then r.hoverFill:Hide() end
      hideTooltip()
    end)
    r:Hide()
    M.macroRows[i] = r
  end

  M.emptyMacros = ui.textIn(listCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  M.emptyMacros:SetPoint("TOPLEFT", listCard, "TOPLEFT", 10, -34)
  M.emptyMacros:SetWidth(innerW - 20)
  M.emptyMacros:SetJustifyH("LEFT")
  try(M.emptyMacros.SetWordWrap, M.emptyMacros, true)
  M.emptyMacros:SetText("No other character or account macros found. Create one in /macro first.")
  M.emptyMacros:Hide()

  -- 4. Footer status line
  M.statusText = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  M.statusText:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", M.PAD + 2, 7)
  M.statusText:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -M.PAD - 2, 7)
  M.statusText:SetJustifyH("LEFT")
  try(M.statusText.SetWordWrap, M.statusText, true)
  M.statusText:SetText("Configure options above or attach /rp to any existing macro.")

  return win
end

-- Places the popover beside anchor (right where it fits, else left, always clamped whole on UIParent), or centered.
-- On a screen shorter than it, it's scaled down to fit.
function M.place(anchor)
  local f = M.frame
  if not f then return end
  f:ClearAllPoints()
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  try(f.SetScale, f, min(M.baseScale or 1, sh / M.H))
  local fs = num(try(f.GetEffectiveScale, f), us) / us
  local w, h = num(try(f.GetWidth, f), M.W) * fs, num(try(f.GetHeight, f), M.H) * fs
  local l = anchor and try(anchor.GetLeft, anchor)
  if not l then
    local px = max(0, min((sw - w) / 2, sw - w))
    local py = max(h, min((sh + h) / 2 + 20, sh))
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", px / fs, py / fs)
    return
  end
  local as = num(try(anchor.GetEffectiveScale, anchor), us) / us
  local left, right = num(l, 0) * as, num(try(anchor.GetRight, anchor), 0) * as
  local top = num(try(anchor.GetTop, anchor), sh) * as
  local px
  if right + 4 + w <= sw then px = right + 4
  elseif left - 4 - w >= 0 then px = left - 4 - w
  elseif sw - right >= left then px = sw - w
  else px = 0 end
  px = max(0, min(px, sw - w))
  local py = max(h, min(top, sh))
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", px / fs, py / fs)
end

-- Opens the Action Bar Macro Options popover for spellKey beside anchor (optional).
function M.open(spellKey, anchor)
  local s = rp.find(spellKey)
  if not s then return "there's no /rp " .. str(spellKey) .. "." end
  local f = M.make()
  if not f then return "the macro options window can't be shown here." end

  M.key = s.key
  M.anchor = anchor
  M.macroOffset = 0
  M.previewOffset = 0
  M.closePicker()
  M.closeRandomPicker()

  if M.headerIcon then
    if M.headerIcon:SetTexture(sitIconPath(s)) == false then
      M.headerIcon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
    end
  end
  if M.titleText then
    M.titleText:SetText(str(s.label) .. " - Action Bar Macro")
  end
  if M.subText then
    if A.isRandomEntry and A.isRandomEntry(s) then
      local names = {}
      for _, p in ipairs(A.randomPool(s, nil, true)) do names[#names + 1] = str(p.label or p.key) end
      M.subText:SetText("Rotates " .. table.concat(names, ", ") .. " (/rp " .. s.key .. ")")
    else
      M.subText:SetText(s.silent and "Silent cast macro" or ("/rp " .. s.key))
    end
  end
  if M.attachHeader then
    M.attachHeader:SetText(s.silent and "Silent ability - no /rp line" or ("Or Attach /rp " .. s.key .. " to an Existing Macro"))
  end

  local opts = A.getMacroOpts(s.key)
  M.loading = true
  local e = A.entry(s)
  local isToggle = A.isToggleAura and A.isToggleAura(s) and true or false
  local showAttack = e ~= nil and not e.item and not isToggle
  local showPet = e ~= nil and not e.item and playerHasPetClass()
  local showForm = e ~= nil and not e.item and playerHasFormClass()
  local kind = targetKindOf(s)
  local showAltSelf = kind == "friend" or kind == "general"
  local showCombat = e ~= nil
  if M.cbStop then M.cbStop:SetChecked(opts.stopcasting) end
  if M.cbNoChannel then M.cbNoChannel:SetChecked(opts.nochanneling) end
  if M.cbDismount then M.cbDismount:SetChecked(opts.dismount) end
  if M.cbNoCancel then
    if isToggle then
      local spName = A.known(e and e.spell) or A.spellName(e) or "Stealth"
      if M.cbNoCancel.label then M.cbNoCancel.label:SetText("Keep stealth (!" .. spName .. ")") end
      M.cbNoCancel:SetChecked(opts.noCancel)
      M.cbNoCancel:Show()
    else
      M.cbNoCancel:SetChecked(false)
      M.cbNoCancel:Hide()
    end
  end
  if M.cbStartAttack then
    if showAttack then
      M.cbStartAttack:SetChecked(opts.startattack)
      M.cbStartAttack:Show()
    else
      M.cbStartAttack:SetChecked(false)
      M.cbStartAttack:Hide()
    end
  end
  if M.cbPetAttack then
    if showPet then
      M.cbPetAttack:SetChecked(opts.petattack)
      M.cbPetAttack:Show()
    else
      M.cbPetAttack:SetChecked(false)
      M.cbPetAttack:Hide()
    end
  end
  if M.cbCancelForm then
    if showForm then
      M.cbCancelForm:SetChecked(opts.cancelform)
      M.cbCancelForm:Show()
    else
      M.cbCancelForm:SetChecked(false)
      M.cbCancelForm:Hide()
    end
  end
  if M.cbCombatOnly then
    if showCombat then
      M.cbCombatOnly:SetChecked(opts.combatOnly)
      M.cbCombatOnly:Show()
    else
      M.cbCombatOnly:SetChecked(false)
      M.cbCombatOnly:Hide()
    end
  end
  if M.cbAltSelf then
    if showAltSelf then
      M.cbAltSelf:SetChecked(opts.altSelf)
      M.cbAltSelf:Show()
    else
      M.cbAltSelf:SetChecked(false)
      M.cbAltSelf:Hide()
    end
  end
  if M.cbQuietItems then M.cbQuietItems:SetChecked(opts.quietItems) end
  M.setupTargetRow(s, opts.target)
  local use = { [13] = opts.trinket1, [14] = opts.trinket2 }
  for _, id in ipairs(opts.useSlots) do use[id] = true end
  M.extraSlots, M.useItems = {}, opts.useItems
  M.randomWith = {}
  for i, k in ipairs(opts.randomWith or {}) do M.randomWith[i] = k end
  if M.randomBtn then
    if e ~= nil or (A.isRandomEntry and A.isRandomEntry(s)) then M.randomBtn:Show() else M.randomBtn:Hide() end
  end
  for _, slot in ipairs(A.EQUIP_USE_SLOTS) do
    local cb = M.slotChecks[slot.id]
    if cb then cb:SetChecked(use[slot.id] and true or false)
    elseif use[slot.id] then M.extraSlots[slot.id] = true end
  end
  if M.extraBox then M.extraBox:SetText(opts.extra or "") end
  if M.copyBtn then
    if s.silent then M.copyBtn:Hide() else M.copyBtn:Show() end
  end
  if M.copyBox then
    if s.silent then
      if M.copyBox.setValue then M.copyBox.setValue("") else M.copyBox:SetText("") end
      M.copyBox:Hide()
    else
      local cmd = "/rp " .. s.key
      if M.copyBox.setValue then M.copyBox.setValue(cmd) else M.copyBox:SetText(cmd) end
      M.copyBox:Show()
    end
  end
  M.loading = false

  local idleStatus = (s.customSpell and type(s.lines) == "table" and #s.lines == 0)
    and "Custom spell ready - add RP lines in /rp edit anytime."
    or "Configure options above or attach /rp to any existing macro."
  M.setStatus(inCombat() and "In combat: macro edits will unlock once the fight ends." or idleStatus, false)
  M.refreshGear()
  M.drawChips()
  M.updatePreview()
  M.refreshMacros()
  M.place(anchor)
  f:Show()
  M.layoutPreview() -- the game measures text for sure only once it's shown
  try(f.Raise, f)
  return nil
end

-- Opens Wheel Spells directly on the Spellbook tab beside Macro Builder so any learned spell can be picked.
function M.openSpellbook()
  if ns.rpSpells and type(ns.rpSpells.show) == "function" then
    local why = ns.rpSpells.show(M.frame, "spellbook")
    if why then M.setStatus(why, true) end
    return why
  end
  return nil
end

-- Registers any learned Spellbook spell as a saved custom RP situation and opens Macro Builder for it.
function M.openForSpell(spellName, anchor, opts)
  local S = ns.rpSpells
  local sit, why
  if S and type(S.ensureBookSpell) == "function" then
    sit, why = S.ensureBookSpell(spellName, opts)
  else
    sit, why = R.addSpellSituation(x.initDB(), rp.who(), spellName, opts)
  end
  if not sit then return why or ("could not add " .. str(spellName) .. ".") end
  return M.open(sit.key, anchor)
end

function M.close()
  M.closePicker()
  M.closeRandomPicker()
  if M.frame and M.frame:IsShown() then M.frame:Hide() end
end

rp.openMacroUI = M.open

-- ------------------------------------------------------------------ events --

function M.event(event)
  if not (M.frame and M.frame:IsShown()) then return end
  if event == "PLAYER_REGEN_DISABLED" then
    M.updatePreview(true)
    M.refreshMacros(true)
    M.setStatus("In combat: macro edits will unlock once the fight ends.", false)
  elseif event == "PLAYER_REGEN_ENABLED" then
    M.updatePreview(false)
    M.refreshMacros(false)
    M.setStatus("Out of combat: ready to save or attach macros.", false)
  elseif event == "UPDATE_MACROS" then
    M.refreshMacros()
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    M.refreshGear()
  elseif event == "BAG_UPDATE_DELAYED" then
    M.drawPicker()
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UPDATE_MACROS", "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE_DELAYED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event) pcall(M.event, event) end)
end
