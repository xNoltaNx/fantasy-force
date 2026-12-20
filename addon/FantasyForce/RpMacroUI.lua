-- FantasyForce Action Bar RP Macro Options popover: configure /stopcasting, Trinket 1 (/use 13), Trinket 2 (/use 14),
-- and custom extra macro lines with a live preview & 255-byte counter, copy /rp <key>, or attach/detach /rp <key>
-- directly on any existing character or account macro without clobbering existing lines.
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
local max, min = math.max, math.min

local M = {
  W = 368,
  H = 538,
  PAD = 8,
  MACRO_ROWS = 5,
  MACRO_ROW_H = 26,
  SCROLL_W = 14,
  macroRows = {},
  macros = {},
  macroOffset = 0,
}
ns.rpMacroUI = M

local RIM_GOLD = { 0.84, 0.68, 0.28, 0.95 }
local RIM_BRONZE = { 0.56, 0.44, 0.24, 0.90 }
local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local LONE_KEYS = {
  LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
  LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true,
}
local MOUSE_KEYS = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function inCombat() return try(InCombatLockdown) and true or false end

local function withMods(key)
  return (try(IsAltKeyDown) and "ALT-" or "")
    .. (try(IsControlKeyDown) and "CTRL-" or "")
    .. (try(IsShiftKeyDown) and "SHIFT-" or "")
    .. key
end

local function syncSetupWizard()
  if ns.rpSetupWizard and ns.rpWizard and ns.rpWizard.frame and ns.rpWizard.frame:IsShown()
    and ns.rpWizard.screen == "setup" then
    pcall(ns.rpSetupWizard.drawInspector)
  end
end

function M.stopFocusCapture()
  local btn = M.capturingFocus
  if not btn then return end
  M.capturingFocus = nil
  btn:SetScript("OnKeyDown", nil)
  try(btn.EnableKeyboard, btn, false)
end

local function focusKeyDown(self, key)
  if M.capturingFocus ~= self or LONE_KEYS[key] then return end
  if key == "ESCAPE" then
    M.stopFocusCapture()
    M.setStatus("Focus keybind capture cancelled.", false)
    M.updatePreview()
    return
  end
  local fullKey = withMods(key)
  M.stopFocusCapture()
  local ok, msg = A.bindFocusKey(fullKey)
  M.setStatus(msg, not ok)
  M.updatePreview()
  syncSetupWizard()
end

local function focusMouseDown(self, button)
  if M.capturingFocus ~= self or not MOUSE_KEYS[button] then return end
  local fullKey = withMods(MOUSE_KEYS[button])
  M.stopFocusCapture()
  local ok, msg = A.bindFocusKey(fullKey)
  M.setStatus(msg, not ok)
  M.updatePreview()
  syncSetupWizard()
end

function M.startFocusCapture()
  local btn = M.focusKeyBtn
  if not btn then return end
  if inCombat() then
    M.setStatus("Out of combat only: keybinds cannot change in combat.", true)
    return
  end
  if M.capturingFocus == btn then
    M.stopFocusCapture()
    M.setStatus("Focus keybind capture cancelled.", false)
    M.updatePreview()
    return
  end
  M.capturingFocus = btn
  btn:SetScript("OnKeyDown", focusKeyDown)
  try(btn.EnableKeyboard, btn, true)
  if not inCombat() then try(btn.SetPropagateKeyboardInput, btn, false) end
  M.setStatus("Press any key or mouse side button for Set Focus Target (Escape cancels).", false)
  M.updatePreview()
end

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
  if s.liveIcon or (s.spell and not s.icon) then
    return A.spellIcon(s)
  end
  return R.iconOf(s)
end

-- Reads current option values from the UI controls.
function M.currentOpts()
  return {
    nochannel = M.cbNoChannel and M.cbNoChannel:GetChecked() and true or false,
    stopcasting = M.cbStop and M.cbStop:GetChecked() and true or false,
    trinket1 = M.cbTrinket1 and M.cbTrinket1:GetChecked() and true or false,
    trinket2 = M.cbTrinket2 and M.cbTrinket2:GetChecked() and true or false,
    altFocus = M.cbAltFocus and M.cbAltFocus:GetChecked() and true or false,
    racial = M.cbRacial and M.cbRacial:GetChecked() and true or false,
    extra = M.extraBox and str(try(M.extraBox.GetText, M.extraBox)) or "",
  }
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

function M.layoutFocusRow(showFocus)
  if not (M.optCard and M.frame) then return end
  local dy = showFocus and 26 or 0
  if M.focusRow then
    if showFocus then M.focusRow:Show() else M.focusRow:Hide() end
  end
  M.optCard:SetHeight(260 + dy)
  if M.extraLabel then
    M.extraLabel:ClearAllPoints()
    M.extraLabel:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 10, -90 - dy)
  end
  if M.extraWell then
    M.extraWell:ClearAllPoints()
    M.extraWell:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 8, -106 - dy)
  end
  if M.prevHeading then
    M.prevHeading:ClearAllPoints()
    M.prevHeading:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 10, -156 - dy)
  end
  if M.counterText then
    M.counterText:ClearAllPoints()
    M.counterText:SetPoint("TOPRIGHT", M.optCard, "TOPRIGHT", -10, -156 - dy)
  end
  if M.previewWell then
    M.previewWell:ClearAllPoints()
    M.previewWell:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 8, -172 - dy)
  end
  if M.saveBtn then
    M.saveBtn:ClearAllPoints()
    M.saveBtn:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 8, -234 - dy)
  end
  if M.copyBtn then
    M.copyBtn:ClearAllPoints()
    M.copyBtn:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 154, -234 - dy)
  end
  if M.copyBox then
    M.copyBox:ClearAllPoints()
    M.copyBox:SetPoint("TOPLEFT", M.optCard, "TOPLEFT", 240, -235 - dy)
  end
  if M.macroList and M.page then
    M.macroList:ClearAllPoints()
    M.macroList:SetPoint("TOPLEFT", M.page, "TOPLEFT", M.PAD, -334 - dy)
  end
  M.frame:SetHeight(M.H + dy)
end

function M.updateFocusRow(showFocus, combat)
  if not (M.focusRow and M.focusKeyBtn) then return end
  local btn = M.focusKeyBtn
  if not showFocus then
    M.stopFocusCapture()
    M.layoutFocusRow(false)
    return
  end
  M.layoutFocusRow(true)
  local fk = A.focusKey()
  local waiting = (M.capturingFocus == btn)
  if combat then try(btn.Disable, btn) else try(btn.Enable, btn) end
  if waiting then
    if M.focusLabel then M.focusLabel:SetText(fk and ("Focus Key: " .. str(A.focusKeyLabel(fk))) or "No Focus key set") end
    if M.focusRowBg then M.focusRowBg:SetColorTexture(0.36, 0.24, 0.06, 0.45) end
    btn:SetText("Press key...")
  elseif fk then
    if M.focusLabel then
      M.focusLabel:SetText("Focus Key: " .. str(A.focusKeyLabel(fk)))
      M.focusLabel:SetTextColor(0.68, 0.94, 0.64)
    end
    if M.focusRowBg then M.focusRowBg:SetColorTexture(0.10, 0.26, 0.12, 0.36) end
    btn:SetText(combat and "Out of combat" or "Rebind")
  else
    if M.focusLabel then
      M.focusLabel:SetText("No Focus key set")
      M.focusLabel:SetTextColor(1.0, 0.80, 0.34)
    end
    if M.focusRowBg then M.focusRowBg:SetColorTexture(0.42, 0.24, 0.05, 0.36) end
    btn:SetText(combat and "Out of combat" or "Set Focus")
  end
end

-- Updates live macro preview, byte counter, and Save & Put on Bar enabled state.
function M.updatePreview(forceCombat)
  local s = M.key and rp.find(M.key) or nil
  local opts = M.currentOpts()
  local stats = s and A.macroStats(s, opts) or { body = "", len = 0, over = false }
  M.lastStats = stats
  if M.previewText then
    M.previewText:SetText(stats.body ~= "" and stats.body or "(no macro lines)")
  end
  if M.counterText then
    M.counterText:SetText(tostring(stats.len) .. " / " .. tostring(A.MACRO_LIMIT))
    if stats.over then
      M.counterText:SetTextColor(1, 0.30, 0.30)
    else
      M.counterText:SetTextColor(0.76, 0.90, 0.72)
    end
  end
  local combat = forceCombat or inCombat()
  M.updateFocusRow(A.usesFocus(opts, stats.body), combat)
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
  local combat = forceCombat or inCombat()
  M.macros = A.listPlayerMacros(M.key)
  local total = #M.macros
  local maxOff = max(0, total - M.MACRO_ROWS)
  M.macroOffset = max(0, min(M.macroOffset or 0, maxOff))
  local needScroll = maxOff > 0

  if M.macroSlider then
    M.drawingSlider = true
    if needScroll then
      M.macroSlider:SetMinMaxValues(0, maxOff)
      M.macroSlider:SetValue(M.macroOffset)
      M.macroSlider:Show()
    else
      M.macroSlider:SetMinMaxValues(0, 0)
      M.macroSlider:SetValue(0)
      M.macroSlider:Hide()
    end
    M.drawingSlider = false
  end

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
    M.setStatus("Saved and picked up RP " .. s.key .. " - drop it on any action bar.", false)
  end
  M.updatePreview()
  M.refreshMacros()
  if ns.rpSpells and ns.rpSpells.frame and ns.rpSpells.frame:IsShown() then
    pcall(ns.rpSpells.draw)
  end
  if ns.rpSetupWizard and ns.rpWizard and ns.rpWizard.frame and ns.rpWizard.frame:IsShown()
    and ns.rpWizard.screen == "setup" then
    pcall(ns.rpSetupWizard.drawInspector)
  end
end

function M.copyCommand()
  if not M.key then return end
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
  ui.closeOnEscape(win, true)
  if type(win.HookScript) == "function" then
    pcall(win.HookScript, win, "OnHide", function() M.stopFocusCapture() end)
  end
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
  M.titleText:SetPoint("TOPLEFT", iconRim, "TOPRIGHT", 8, -1)
  M.titleText:SetWidth(innerW - 44)
  M.titleText:SetJustifyH("LEFT")
  try(M.titleText.SetWordWrap, M.titleText, false)

  M.subText = ui.textIn(head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  M.subText:SetPoint("BOTTOMLEFT", iconRim, "BOTTOMRIGHT", 8, 0)
  M.subText:SetWidth(innerW - 44)
  M.subText:SetJustifyH("LEFT")

  -- 2. Quick Macro Options section
  local optCard = newFrame("Frame", nil, pg)
  optCard:SetPoint("TOPLEFT", pg, "TOPLEFT", M.PAD, -68)
  optCard:SetSize(innerW, 260)
  ui.panel(optCard, ui.LOOK.detail, 0)
  M.optCard = optCard

  local optHeading = optCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  optHeading:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -8)
  optHeading:SetText("Quick Macro Options")

  M.cbNoChannel = ui.check(optCard, 8, -24, "No Channel", function()
    M.updatePreview()
  end, "Prepends /stopmacro [channeling] first so pressing this macro never clips a channeled spell.")

  M.cbStop = ui.check(optCard, 178, -24, "/stopcasting", function()
    M.updatePreview()
  end, "Prepends /stopcasting so this ability interrupts your current cast immediately.")

  M.cbTrinket1 = ui.check(optCard, 8, -44, "Trinket 1 (/use 13)", function()
    M.updatePreview()
  end, "Prepends /use 13 to fire your top trinket slot alongside this ability.")

  M.cbTrinket2 = ui.check(optCard, 178, -44, "Trinket 2 (/use 14)", function()
    M.updatePreview()
  end, "Prepends /use 14 to fire your bottom trinket slot alongside this ability.")

  M.cbAltFocus = ui.check(optCard, 8, -64, "Alt=Focus (@focus)", function()
    M.updatePreview()
  end, "Casts at your Focus target when holding Alt ([mod:alt,@focus,...]), otherwise your normal target.")

  M.cbRacial = ui.check(optCard, 178, -64, "+ Racial", function()
    M.updatePreview()
  end, "Prepends /cast Berserking (Troll) or /cast Blood Fury (Orc) right before your main cast.")

  local focusRow = newFrame("Frame", nil, optCard)
  focusRow:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -88)
  focusRow:SetSize(innerW - 16, 22)
  M.focusRowBg = focusRow:CreateTexture(nil, "BACKGROUND")
  M.focusRowBg:SetAllPoints()
  M.focusRowBg:SetColorTexture(0.42, 0.24, 0.05, 0.36)
  focusRow:Hide()
  M.focusRow = focusRow

  M.focusLabel = focusRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  M.focusLabel:SetPoint("LEFT", focusRow, "LEFT", 8, 0)
  M.focusLabel:SetWidth(innerW - 134)
  M.focusLabel:SetJustifyH("LEFT")
  M.focusLabel:SetText("No Focus key set")
  M.focusLabel:SetTextColor(1.0, 0.80, 0.34)

  local fkBtn = ui.button(focusRow, 0, 0, 96, "Set Focus", function() end)
  if fkBtn then
    fkBtn:ClearAllPoints()
    fkBtn:SetSize(96, 18)
    fkBtn:SetPoint("RIGHT", focusRow, "RIGHT", -3, 0)
    fkBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    try(fkBtn.EnableKeyboard, fkBtn, false)
    try(fkBtn.SetMotionScriptsWhileDisabled, fkBtn, true)
    fkBtn:SetScript("OnMouseDown", focusMouseDown)
    fkBtn:SetScript("OnClick", function(self, mouse)
      if inCombat() then
        M.setStatus("Out of combat only: keybinds cannot change in combat.", true)
        return
      end
      if mouse == "RightButton" then
        M.stopFocusCapture()
        local ok, msg = A.clearFocusKey()
        M.setStatus(msg, not ok)
        M.updatePreview()
        syncSetupWizard()
        return
      end
      M.startFocusCapture()
    end)
    fkBtn:SetScript("OnEnter", function(self)
      local tt = GameTooltip
      if not tt then return end
      try(tt.SetOwner, tt, self, "ANCHOR_LEFT")
      local fk = A.focusKey()
      if inCombat() then
        try(tt.SetText, tt, "Set Focus Target Key")
        try(tt.AddLine, tt, "Out of combat only.", 1, 0.45, 0.35, true)
      elseif fk then
        try(tt.SetText, tt, "Focus Key: " .. str(A.focusKeyLabel(fk)))
        try(tt.AddLine, tt, "Bind WoW's Set Focus Target key (FOCUSTARGET) so Alt=Focus macros have a focus to cast on. Click to rebind, right-click to clear, Escape cancels.", 1, 0.82, 0, true)
      else
        try(tt.SetText, tt, "Set Focus Target Key")
        try(tt.AddLine, tt, "Bind WoW's Set Focus Target key (FOCUSTARGET) so Alt=Focus macros have a focus to cast on. Escape cancels.", 1, 0.82, 0, true)
      end
      try(tt.Show, tt)
    end)
    fkBtn:SetScript("OnLeave", function() hideTooltip() end)
  end
  M.focusKeyBtn = fkBtn

  local extraLabel = ui.textIn(optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  M.extraLabel = extraLabel
  extraLabel:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -90)
  extraLabel:SetWidth(innerW - 20)
  extraLabel:SetJustifyH("LEFT")
  extraLabel:SetText("Extra macro lines (e.g. /cast Arcane Power, /dismount, /petattack)")

  local extraWell = newFrame("Button", nil, optCard)
  M.extraWell = extraWell
  extraWell:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -106)
  extraWell:SetSize(innerW - 16, 44)
  ui.panel(extraWell, ui.LOOK.list, 0)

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
  M.prevHeading = prevHeading
  prevHeading:SetPoint("TOPLEFT", optCard, "TOPLEFT", 10, -156)
  prevHeading:SetText("Macro Preview")

  M.counterText = optCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  M.counterText:SetPoint("TOPRIGHT", optCard, "TOPRIGHT", -10, -156)
  M.counterText:SetJustifyH("RIGHT")

  local prevWell = newFrame("Frame", nil, optCard)
  prevWell:SetPoint("TOPLEFT", optCard, "TOPLEFT", 8, -172)
  prevWell:SetSize(innerW - 16, 58)
  ui.panel(prevWell, ui.LOOK.list, 0)
  M.previewWell = prevWell

  M.previewText = prevWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  M.previewText:SetPoint("TOPLEFT", prevWell, "TOPLEFT", 8, -4)
  M.previewText:SetPoint("BOTTOMRIGHT", prevWell, "BOTTOMRIGHT", -8, 4)
  M.previewText:SetWidth(innerW - 32)
  M.previewText:SetJustifyH("LEFT")
  M.previewText:SetJustifyV("TOP")
  try(M.previewText.SetWordWrap, M.previewText, true)
  try(M.previewText.SetNonSpaceWrap, M.previewText, true)

  M.saveBtn = ui.button(optCard, 8, -234, 140, "Save & Put on Bar", function()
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

  M.copyBtn = ui.button(optCard, 154, -234, 80, "Copy /rp", function()
    M.copyCommand()
  end, "Selects the /rp command so you can press Ctrl+C and paste it into any macro.")

  M.copyBox = ui.copyBox(optCard, 240, -235, innerW - 248,
    "Press Ctrl+C to copy this /rp slash command into any custom macro.")

  -- 3. Attach /rp <key> to an Existing Macro section
  local listCard = newFrame("Frame", nil, pg)
  listCard:SetPoint("TOPLEFT", pg, "TOPLEFT", M.PAD, -334)
  listCard:SetSize(innerW, 168)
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
  M.statusText:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", M.PAD + 2, 10)
  M.statusText:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -M.PAD - 2, 10)
  M.statusText:SetJustifyH("LEFT")
  try(M.statusText.SetWordWrap, M.statusText, true)
  M.statusText:SetText("Configure options above or attach /rp to any existing macro.")

  return win
end

-- Places the popover beside anchor (right where it fits, else left, always clamped whole on UIParent), or centered.
function M.place(anchor)
  local f = M.frame
  if not f then return end
  f:ClearAllPoints()
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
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

  if M.headerIcon then
    if M.headerIcon:SetTexture(sitIconPath(s)) == false then
      M.headerIcon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
    end
  end
  if M.titleText then
    M.titleText:SetText(str(s.label) .. " - Action Bar Macro")
  end
  if M.subText then
    M.subText:SetText(s.silent and "Silent cast macro" or ("/rp " .. s.key))
  end
  if M.attachHeader then
    M.attachHeader:SetText("Or Attach /rp " .. s.key .. " to an Existing Macro")
  end

  local opts = A.getMacroOpts(s.key)
  local racial = A.burstRacial()
  M.loading = true
  if M.cbNoChannel then M.cbNoChannel:SetChecked(opts.nochannel) end
  if M.cbStop then M.cbStop:SetChecked(opts.stopcasting) end
  if M.cbTrinket1 then M.cbTrinket1:SetChecked(opts.trinket1) end
  if M.cbTrinket2 then M.cbTrinket2:SetChecked(opts.trinket2) end
  if M.cbAltFocus then M.cbAltFocus:SetChecked(opts.altFocus) end
  if M.cbRacial then
    if racial then
      if M.cbRacial.label then
        M.cbRacial.label:SetText("+ " .. racial)
        M.cbRacial.label:SetTextColor(1, 1, 1)
      end
      try(M.cbRacial.Enable, M.cbRacial)
      M.cbRacial:SetChecked(opts.racial)
      M.cbRacial:Show()
    else
      if M.cbRacial.label then
        M.cbRacial.label:SetText("+ Racial (none)")
        M.cbRacial.label:SetTextColor(0.55, 0.52, 0.48)
      end
      M.cbRacial:SetChecked(false)
      try(M.cbRacial.Disable, M.cbRacial)
      M.cbRacial:Show()
    end
  end
  if M.extraBox then M.extraBox:SetText(opts.extra or "") end
  if M.copyBox then
    local cmd = "/rp " .. s.key
    if M.copyBox.setValue then M.copyBox.setValue(cmd) else M.copyBox:SetText(cmd) end
  end
  M.loading = false

  M.setStatus(inCombat() and "In combat: macro edits will unlock once the fight ends." or "Configure options above or attach /rp to any existing macro.", false)
  M.updatePreview()
  M.refreshMacros()
  M.place(anchor)
  f:Show()
  try(f.Raise, f)
  return nil
end

function M.close()
  M.stopFocusCapture()
  if M.frame then M.frame:Hide() end
end

rp.openMacroUI = M.open

-- ------------------------------------------------------------------ events --

function M.event(event)
  if event == "PLAYER_REGEN_DISABLED" then M.stopFocusCapture() end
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
  elseif event == "UPDATE_BINDINGS" then
    M.updatePreview()
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UPDATE_MACROS", "UPDATE_BINDINGS" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event) pcall(M.event, event) end)
end
