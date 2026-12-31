-- FantasyForce Smart Buffs Preferences Menu (RpBuffMenu.lua):
-- Lets each character toggle known class/racial buffs & conjured items on/off and reorder their Smart Buff cast
-- priority live with zero /reload. Persists per character in FantasyForceCharDB.rpBuffPrefs (RpBuffs.lua).
--
-- Entry points:
--   1. RP Hub (RpChat.lua): "Smart Buffs" button in Wheel & Keybinds card (cascade-closes with RpEdit)
--   2. /ff Options -> Roleplay (FantasyForce.lua): "Smart Buffs..." button
--   3. Smart Buff Corner Badge (RpBuffBadge.lua): right-click out of combat
--   4. Slash command: /rp buffs
--
-- 100% combat-safe: plain Frame/Button chrome (zero SecureActionButtonTemplate, zero UISpecialFrames,
-- ui.closeOnEscape(win, true), issecretvalue-safe). Plain Lua 5.1, 7-bit ASCII.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpBuffs or not ns.ff or not ns.ffx then return end

local rp, B, x = ns.rp, ns.rpBuffs, ns.ffx
local ui = ns.ff.ui
local R = ns.RpLines
local try, str = ns.try, ns.str
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pcall, tostring = type, ipairs, pcall, tostring
local max, min, floor = math.max, math.min, math.floor

local BM = {
  W = 408,
  PAD = 10,
  TOP = 54,
  FOOT = 68,
  ROW = 28,
  MAX_ROWS = 10,
  MIN_LIST_H = 112,
  ICON = 18,
  SCROLL_W = 14,
  POP_W = 260,
  PIN_ROWS = 4,
  ROSTER_ROWS = 6,
  widgets = {},
  rows = {},
  offset = 0,
  drawing = false,
}
ns.rpBuffMenu = BM

local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local HOVER_BAR = { 0.95, 0.78, 0.30, 0.95 }
local RIM_ON = { 0.72, 0.56, 0.28, 0.92 }
local RIM_OFF = { 0.38, 0.36, 0.34, 0.85 }

local function playSound(name, id)
  local pnl = ns.ff and ns.ff.panel
  if pnl and type(pnl.sound) == "function" then
    pnl.sound(name, id)
  else
    local kit = type(SOUNDKIT) == "table" and SOUNDKIT[name] or id
    try(PlaySound, kit, "SFX")
  end
end

local function entryIcon(entry)
  local BB = ns.rpBuffBadge
  if BB and type(BB.spellIcon) == "function" then
    return BB.spellIcon(entry.spell, entry.label)
  end
  if R and type(R.iconPath) == "function" then
    return R.iconPath(R.ICON_NONE)
  end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function entryColor(entry)
  local BB = ns.rpBuffBadge
  if BB and type(BB.spellColor) == "function" then
    return BB.spellColor(entry.spell, entry.label, { r = 1.00, g = 0.82, b = 0.00 })
  end
  return { r = 1.00, g = 0.82, b = 0.00 }
end

local function entryTag(entry)
  if type(entry) ~= "table" then return "" end
  if entry.kind == "conjure" then return "Conjure" end
  if entry.kind == "self" or entry.selfOnly then return "Self" end
  if type(entry.groupSpell) == "string" and entry.groupSpell ~= "" then
    if entry.groupBy == "class" then return "Raid -> Greater" end
    if entry.groupSpell:find("^Prayer") then return "Group -> Prayer" end
    if entry.groupSpell:find("Brilliance", 1, true) then return "Group -> Brilliance" end
    if entry.groupSpell:find("^Gift") then return "Group -> Gift" end
    return "Group"
  end
  return "Group"
end

function BM.setStatus(msg)
  BM._statusText = str(msg)
  if BM.status then
    BM.status:SetText(BM._statusText)
  end
end

function BM.showTip(owner, entry)
  local tt = GameTooltip
  if not (tt and owner and type(entry) == "table") then return end
  try(tt.SetOwner, tt, owner, "ANCHOR_RIGHT")
  local c = entryColor(entry)
  try(tt.SetText, tt, entry.label or entry.spell or "Buff", c.r, c.g, c.b)
  if entry.enabled then
    try(tt.AddLine, tt, "Status: Enabled (Priority #" .. tostring(entry.index or 1) .. ")", 0.35, 0.92, 0.45, true)
  else
    try(tt.AddLine, tt, "Status: Disabled (tick to include in Smart Buff)", 0.72, 0.70, 0.66, true)
  end
  if type(entry.desc) == "string" and entry.desc ~= "" then
    try(tt.AddLine, tt, entry.desc, 0.94, 0.94, 0.94, true)
  end
  if type(entry.groupSpell) == "string" and entry.groupSpell ~= "" then
    try(tt.AddLine, tt, "Group upgrade: auto-casts " .. entry.groupSpell .. " when party/raid allies need it.",
      0.72, 0.86, 1.00, true)
  end
  if entry.soulstone and type(B.soulstoneStatus) == "function" then
    local okSs, st = pcall(B.soulstoneStatus)
    if okSs and type(st) == "table" then
      local function fmtTime(sec)
        if type(sec) ~= "number" or sec <= 0 then return "0s" end
        if R and type(R.restClock) == "function" then return R.restClock(sec) end
        return tostring(floor(sec / 60)) .. "m"
      end
      if st.state == "active" then
        local leftTxt = (st.left and st.left < 1e9) and (" (" .. fmtTime(st.left) .. " left)") or ""
        try(tt.AddLine, tt, "Active on " .. tostring(st.holder or "ally") .. leftTxt .. ".", 0.78, 0.56, 1.00, true)
      elseif st.state == "cooldown" then
        try(tt.AddLine, tt, "On cooldown (" .. fmtTime(st.cd) .. " left).", 0.95, 0.74, 0.42, true)
      elseif st.state == "ready" then
        try(tt.AddLine, tt, "Ready to cast (" .. tostring(st.stone and st.stone.name or "Soulstone") .. " in bags).", 0.35, 0.92, 0.45, true)
      else
        try(tt.AddLine, tt, "No Soulstone in bags (create one first).", 0.80, 0.76, 0.70, true)
      end
    end
    try(tt.AddLine, tt, "Healers mode falls back to yourself when solo. (/rp ss)", 0.76, 0.82, 0.96, true)
  end
  if entry.kind ~= "conjure" then
    local winSec = B.refreshWindow(entry)
    try(tt.AddLine, tt, "Refreshes when under " .. B.refreshLabel(winSec) .. " left.", 0.80, 0.80, 0.80, true)
  end
  if entry.exclusiveGroup then
    try(tt.AddLine, tt, "One choice active at a time in this buff slot.", 0.96, 0.82, 0.42, true)
  end
  try(tt.Show, tt)
end

function BM.scroll(newOffset)
  local maxOff = max(0, #(BM.rows or {}) - BM.MAX_ROWS)
  local clamped = max(0, min(maxOff, floor(num(newOffset, 0) + 0.5)))
  if clamped ~= BM.offset then
    BM.offset = clamped
    BM.draw()
  end
end

function BM.refreshFooter()
  if BM.refreshBtn and type(B.refreshLabel) == "function" then
    local lbl = "Refresh early: " .. B.refreshLabel()
    if BM.refreshBtn.text then BM.refreshBtn.text:SetText(lbl) else BM.refreshBtn:SetText(lbl) end
  end
end

function BM.widget(i)
  local w = BM.widgets[i]
  if w then return w end
  w = newFrame("Button", nil, BM.list)
  if not w then return nil end
  w:SetSize(BM.W - 2 * BM.PAD - 4, BM.ROW)
  ui.lookRow(w)
  w:EnableMouse(true)
  try(w.EnableMouseWheel, w, true)

  w.hoverFill = w:CreateTexture(nil, "BACKGROUND", nil, -5)
  w.hoverFill:SetAllPoints()
  ui.paint(w.hoverFill, HOVER_FILL)
  w.hoverFill:Hide()

  w.hoverBar = w:CreateTexture(nil, "BORDER", nil, 1)
  w.hoverBar:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
  w.hoverBar:SetPoint("BOTTOMRIGHT", w, "BOTTOMLEFT", 2, 0)
  ui.paint(w.hoverBar, HOVER_BAR)
  w.hoverBar:Hide()

  local function enterRow(owner)
    w.hoverFill:Show()
    w.hoverBar:Show()
    BM.showTip(owner or w, w.entry)
  end
  local function leaveRow()
    w.hoverFill:Hide()
    w.hoverBar:Hide()
    if type(hideTooltip) == "function" then pcall(hideTooltip) elseif GameTooltip then try(GameTooltip.Hide, GameTooltip) end
  end

  local cb = ui.check(w, 0, 0, "", function(on)
    local entry = w.entry
    if entry then
      B.setBuffEnabled(entry.id, on)
      BM.setStatus((entry.label or entry.spell) .. (on and " enabled." or " disabled."))
    end
  end)
  if cb then
    cb:SetSize(18, 18)
    cb:ClearAllPoints()
    cb:SetPoint("LEFT", w, "LEFT", 6, 0)
    try(cb.SetHitRectInsets, cb, 0, 0, 0, 0)
    cb:SetScript("OnEnter", function(self) enterRow(self) end)
    cb:SetScript("OnLeave", leaveRow)
  end
  w.check = cb

  local iconFrame = newFrame("Frame", nil, w)
  if iconFrame then
    iconFrame:SetSize(BM.ICON + 2, BM.ICON + 2)
    iconFrame:SetPoint("LEFT", cb or w, cb and "RIGHT" or "LEFT", 6, 0)
    iconFrame.border = iconFrame:CreateTexture(nil, "BORDER", nil, 0)
    iconFrame.border:SetAllPoints(iconFrame)
    iconFrame.border:SetColorTexture(RIM_ON[1], RIM_ON[2], RIM_ON[3], RIM_ON[4])
    iconFrame.icon = iconFrame:CreateTexture(nil, "ARTWORK", nil, 0)
    iconFrame.icon:SetSize(BM.ICON, BM.ICON)
    iconFrame.icon:SetPoint("CENTER", iconFrame, "CENTER", 0, 0)
    try(iconFrame.icon.SetTexCoord, iconFrame.icon, 0.08, 0.92, 0.08, 0.92)
    w.iconFrame = iconFrame
    w.iconBorder = iconFrame.border
    w.icon = iconFrame.icon
  end

  local downBtn = ui.button(w, 0, 0, 22, "v", function()
    local entry = w.entry
    if entry and B.moveBuff(entry.id, 1) then
      BM.setStatus((entry.label or entry.spell) .. " moved down.")
    end
  end, "Move down in Smart Buff priority.")
  if downBtn then
    downBtn:SetSize(22, 20)
    downBtn:ClearAllPoints()
    downBtn:SetPoint("RIGHT", w, "RIGHT", -4, 0)
    if downBtn.HookScript then
      downBtn:HookScript("OnEnter", function() w.hoverFill:Show() w.hoverBar:Show() end)
      downBtn:HookScript("OnLeave", function() w.hoverFill:Hide() w.hoverBar:Hide() end)
    end
  end
  w.downBtn = downBtn

  local upBtn = ui.button(w, 0, 0, 22, "^", function()
    local entry = w.entry
    if entry and B.moveBuff(entry.id, -1) then
      BM.setStatus((entry.label or entry.spell) .. " moved up.")
    end
  end, "Move up in Smart Buff priority.")
  if upBtn then
    upBtn:SetSize(22, 20)
    upBtn:ClearAllPoints()
    upBtn:SetPoint("RIGHT", downBtn or w, downBtn and "LEFT" or "RIGHT", -4, 0)
    if upBtn.HookScript then
      upBtn:HookScript("OnEnter", function() w.hoverFill:Show() w.hoverBar:Show() end)
      upBtn:HookScript("OnLeave", function() w.hoverFill:Hide() w.hoverBar:Hide() end)
    end
  end
  w.upBtn = upBtn

  local tag = ui.quietText(w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  tag:SetPoint("RIGHT", upBtn or w, upBtn and "LEFT" or "RIGHT", -6, 0)
  tag:SetWidth(96)
  tag:SetJustifyH("RIGHT")
  try(tag.SetWordWrap, tag, false)
  w.tag = tag

  -- a buff you can assign (Fear Ward, Thorns): who it goes on, in the tag's place; a click opens the popover
  local pill = ui.choiceButton(w, 20)
  if pill then
    pill:SetPoint("RIGHT", upBtn or w, upBtn and "LEFT" or "RIGHT", -6, 0)
    pill:SetWidth(96)
    pill.text:SetWidth(90)
    try(pill.text.SetWordWrap, pill.text, false)
    pill:SetScript("OnClick", function() if w.entry then BM.toggleTargets(w.entry.id) end end)
    ui.tip(pill, function()
      return w.entry and (w.entry.label .. ": " .. B.TARGET_MODE_LABELS[B.getBuffTarget(w.entry.id, w.entry).mode])
    end, function()
      local lines = {}
      for i, name in ipairs(B.getBuffTarget(w.entry.id, w.entry).pinned) do lines[i] = "#" .. i .. " " .. name end
      lines[#lines + 1] = "Click to assign targets."
      return table.concat(lines, "\n")
    end)
    pill:HookScript("OnEnter", function() w.hoverFill:Show() w.hoverBar:Show() end)
    pill:HookScript("OnLeave", function() w.hoverFill:Hide() w.hoverBar:Hide() end)
    pill:Hide()
  end
  w.target = pill

  local label = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  label:SetPoint("LEFT", iconFrame or w, iconFrame and "RIGHT" or "LEFT", 6, 0)
  label:SetJustifyH("LEFT")
  try(label.SetWordWrap, label, false)
  w.label = label

  w:SetScript("OnEnter", function(self) enterRow(self) end)
  w:SetScript("OnLeave", leaveRow)
  w:SetScript("OnClick", function()
    local entry = w.entry
    if entry then
      local nextOn = not entry.enabled
      B.setBuffEnabled(entry.id, nextOn)
      BM.setStatus((entry.label or entry.spell) .. (nextOn and " enabled." or " disabled."))
    end
  end)
  w:SetScript("OnMouseWheel", function(_, delta) BM.scroll((BM.offset or 0) - delta) end)

  BM.widgets[i] = w
  return w
end

function BM.make()
  if BM.frame ~= nil then return BM.frame or nil end
  local win = ui.makeChrome("RpBuffMenu", "Smart Buffs", BM.W, 300)
  BM.frame = win or false
  if not win then return nil end
  if ui and ui.addDropShadow then ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 }) end
  ui.closeOnEscape(win, true)
  win:HookScript("OnShow", function() playSound("IG_MAINMENU_OPEN", 850) end)
  win:HookScript("OnHide", function()
    playSound("IG_MAINMENU_CLOSE", 851)
    BM.closeTargets()
  end)

  local pg = rp.page(win)
  BM.page = pg

  local sub = ui.quietText(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  sub:SetPoint("TOPLEFT", pg, "TOPLEFT", BM.PAD + 2, -32)
  sub:SetWidth(BM.W - 2 * BM.PAD - 4)
  sub:SetJustifyH("LEFT")
  try(sub.SetWordWrap, sub, false)
  sub:SetText("Choose which buffs Smart Buff keeps up and reorder their cast priority.")
  BM.subtitle = sub

  local list = newFrame("Frame", nil, pg)
  if list then
    list:SetPoint("TOPLEFT", pg, "TOPLEFT", BM.PAD, -BM.TOP)
    list:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -BM.PAD, BM.FOOT)
    ui.panel(list, ui.LOOK.list, 0)
    try(list.EnableMouseWheel, list, true)
    list:SetScript("OnMouseWheel", function(_, delta) BM.scroll((BM.offset or 0) - delta) end)
  end
  BM.list = list or pg

  local sl = ui.scrollBar(pg, function(o)
    if not BM.drawing and o ~= BM.offset then
      BM.offset = o
      BM.draw()
    end
  end)
  if sl then
    sl:SetPoint("TOPRIGHT", BM.list, "TOPRIGHT", -3, -4)
    sl:SetPoint("BOTTOMRIGHT", BM.list, "BOTTOMRIGHT", -3, 4)
    sl:Hide()
  end
  BM.slider = sl

  local empty = ui.textIn(BM.list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  empty:SetPoint("TOPLEFT", BM.list, "TOPLEFT", 12, -16)
  empty:SetWidth(BM.W - 2 * BM.PAD - 24)
  empty:SetJustifyH("LEFT")
  try(empty.SetWordWrap, empty, true)
  empty:SetText("No Smart Buffs learned for this character yet.")
  empty:Hide()
  BM.empty = empty

  local status = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  status:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", BM.PAD + 2, 42)
  status:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -BM.PAD - 2, 42)
  status:SetJustifyH("LEFT")
  try(status.SetWordWrap, status, false)
  status:SetText("Changes apply live to double-tap, Smart Buff key, and badge.")
  BM.status = status

  local refreshBtn = ui.button(pg, 0, 0, 156, "Refresh early: " .. B.refreshLabel(), function() end)
  if refreshBtn then
    refreshBtn:ClearAllPoints()
    refreshBtn:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", BM.PAD, 10)
    refreshBtn:SetHeight(24)
    try(refreshBtn.RegisterForClicks, refreshBtn, "LeftButtonUp", "RightButtonUp")
    refreshBtn:SetScript("OnClick", function(_, btn)
      if btn == "RightButton" then
        B.setRefreshSeconds(B.REFRESH)
      else
        B.cycleRefresh()
      end
      BM.refreshFooter()
      BM.setStatus("Refresh early set to " .. B.refreshLabel() .. ".")
    end)
    ui.tip(refreshBtn, "Refresh early",
      "Re-cast buffs when under this much time left (default 3m). Left-click to cycle; right-click to reset.")
  end
  BM.refreshBtn = refreshBtn

  local resetBtn = ui.button(pg, 0, 0, 116, "Reset defaults", function()
    B.resetBuffPrefs()
    BM.offset = 0
    BM.draw()
    BM.setStatus("Smart Buffs reset to defaults.")
  end, "Restore default Smart Buff order and enabled buffs for your class.")
  if resetBtn then
    resetBtn:ClearAllPoints()
    resetBtn:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -BM.PAD, 10)
    resetBtn:SetHeight(24)
  end
  BM.resetBtn = resetBtn

  return win
end

function BM.draw()
  if not BM.frame then return end
  BM.drawing = true
  local entries = B.menuEntries()
  BM.rows = entries
  local n = #entries
  local visible = min(n, BM.MAX_ROWS)
  local scrollable = n > BM.MAX_ROWS
  local maxOff = max(0, n - BM.MAX_ROWS)
  if BM.offset > maxOff then BM.offset = maxOff end
  if BM.offset < 0 then BM.offset = 0 end

  local listH = max(BM.MIN_LIST_H, visible * BM.ROW + 8)
  local winH = BM.TOP + listH + BM.FOOT
  BM.frame:SetSize(BM.W, winH)

  local rowW = BM.W - 2 * BM.PAD - 4 - (scrollable and BM.SCROLL_W or 0)
  if BM.slider then
    if scrollable then
      BM.slider:SetMinMaxValues(0, maxOff)
      BM.slider:SetValue(BM.offset)
      BM.slider:Show()
    else
      BM.slider:Hide()
    end
  end

  if BM.empty then
    if n == 0 then BM.empty:Show() else BM.empty:Hide() end
  end

  for k = 1, n do
    local entry = entries[k]
    local w = BM.widget(k)
    if w then
      w.entry = entry
      entry.widget = w
      w:SetWidth(rowW)
      w.hoverFill:Hide()
      w.hoverBar:Hide()

      if w.check then
        w.check:SetChecked(entry.enabled and true or false)
      end
      if w.icon then
        local tex = entryIcon(entry)
        if w.icon:SetTexture(tex) == false then
          w.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        end
        try(w.icon.SetDesaturated, w.icon, not entry.enabled)
      end
      if w.iconBorder then
        local rim = entry.enabled and RIM_ON or RIM_OFF
        w.iconBorder:SetColorTexture(rim[1], rim[2], rim[3], rim[4])
      end
      if w.label then
        w.label:SetText(entry.label or entry.spell or "")
        w.label:SetWidth(max(60, rowW - 56 - 160))
        if entry.enabled then
          w.label:SetTextColor(1.00, 1.00, 1.00)
        else
          w.label:SetTextColor(0.62, 0.60, 0.56)
        end
      end
      if w.tag then
        w.tag:SetText(entryTag(entry))
      end
      if w.target then
        if entry.targetable then
          w.target.text:SetText(B.targetSummary(entry.id, entry))
          ui.styleChoice(w.target, B.getBuffTarget(entry.id, entry).mode ~= entry.defaultTargetMode)
          w.target:Show()
          w.tag:Hide()
        else
          w.target:Hide()
          w.tag:Show()
        end
      end
      if w.upBtn then
        if k <= 1 then try(w.upBtn.Disable, w.upBtn) else try(w.upBtn.Enable, w.upBtn) end
      end
      if w.downBtn then
        if k >= n then try(w.downBtn.Disable, w.downBtn) else try(w.downBtn.Enable, w.downBtn) end
      end

      local slot = k - BM.offset
      if slot >= 1 and slot <= BM.MAX_ROWS then
        w:ClearAllPoints()
        w:SetPoint("TOPLEFT", BM.list, "TOPLEFT", 2, -4 - (slot - 1) * BM.ROW)
        ui.markRow(w, slot % 2 == 0, false)
        w:Show()
      else
        w:Hide()
      end
    end
  end

  for i = n + 1, #BM.widgets do
    if BM.widgets[i] then
      BM.widgets[i].entry = nil
      BM.widgets[i]:Hide()
    end
  end

  BM.refreshFooter()
  BM.drawing = false
  BM.drawTargets()
end

local function placeWindow(win, beside, width)
  win:ClearAllPoints()
  if beside and beside.IsShown and beside:IsShown() then
    local sw = num(try(UIParent.GetWidth, UIParent), 1024)
    local br = num(try(beside.GetRight, beside), 0)
    if br > 0 and br + (width or BM.W) + 12 <= sw then
      win:SetPoint("TOPLEFT", beside, "TOPRIGHT", 8, 0)
    else
      win:SetPoint("TOPRIGHT", beside, "TOPLEFT", -8, 0)
    end
  else
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
  end
end

-- ----------------------------------------------------------------- targets --
-- The popover beside the menu, opened by a row's pill: who that buff goes on (RpBuffs' targets). Each change is live.

-- A short list in the popover at y: count rows of rowH, made by makeRow(host) and filled by fillRow(row, item, place,
-- of), scrolling by the wheel and a bar. list.draw(items) shows them.
local function popList(pop, y, count, rowH, makeRow, fillRow)
  local wide = BM.POP_W - 2 * BM.PAD
  local list = { rows = {}, items = {}, offset = 0 }
  local host = newFrame("Frame", nil, pop)
  list.host = host
  host:SetPoint("TOPLEFT", pop, "TOPLEFT", BM.PAD, y)
  host:SetSize(wide, count * rowH)
  ui.panel(host, ui.LOOK.list, 0)
  local function scroll(o)
    if list.drawing or o == list.offset then return end
    list.offset = o
    list.draw(list.items)
  end
  try(host.EnableMouseWheel, host, true)
  host:SetScript("OnMouseWheel", function(_, delta) scroll(list.offset - delta) end)
  local sl = ui.scrollBar(host, scroll)
  sl:SetPoint("TOPRIGHT", host, "TOPRIGHT", -1, -2)
  sl:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -1, 2)
  list.slider = sl
  for i = 1, count do
    local r = makeRow(host)
    r:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(i - 1) * rowH)
    r:SetHeight(rowH)
    list.rows[i] = r
  end
  function list.draw(items)
    list.items = items
    local over = max(0, #items - count)
    list.offset = max(0, min(over, list.offset))
    list.drawing = true
    sl:SetMinMaxValues(0, over)
    sl:SetValue(list.offset)
    list.drawing = false
    if over > 0 then sl:Show() else sl:Hide() end
    for i, r in ipairs(list.rows) do
      local item = items[list.offset + i]
      r.item = item
      if item then
        r:SetWidth(wide - (over > 0 and BM.SCROLL_W or 0))
        fillRow(r, item, list.offset + i, #items)
        r:Show()
      else
        r:Hide()
      end
    end
  end
  return list
end

local function smallText(parent, left, right)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", parent, "LEFT", left, 0)
  fs:SetPoint("RIGHT", parent, "RIGHT", -right, 0)
  fs:SetJustifyH("LEFT")
  try(fs.SetWordWrap, fs, false)
  return fs
end

local function makePinRow(host)
  local r = newFrame("Frame", nil, host)
  local function button(right, text, tip, act)
    local b = ui.button(r, 0, 0, 20, text, function() if r.item then act(BM.targetId, r.item) end end, tip)
    b:SetSize(20, 18)
    b:ClearAllPoints()
    b:SetPoint("RIGHT", r, "RIGHT", -right, 0)
    return b
  end
  r.xBtn = button(2, "x", "Unpin.", B.removePinnedTarget)
  r.downBtn = button(24, "v", "Later in the order.", function(id, name) B.movePinnedTarget(id, name, 1) end)
  r.upBtn = button(46, "^", "Sooner in the order.", function(id, name) B.movePinnedTarget(id, name, -1) end)
  r.label = smallText(r, 6, 70)
  return r
end

local function fillPinRow(r, name, place, of)
  r.label:SetText("#" .. place .. " " .. name)
  if place > 1 then r.upBtn:Enable() else r.upBtn:Disable() end
  if place < of then r.downBtn:Enable() else r.downBtn:Disable() end
end

local function makeRosterRow(host)
  local r = newFrame("Button", nil, host)
  local hover = r:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  ui.paint(hover, HOVER_FILL)
  r.label = smallText(r, 6, 34)
  r.mark = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.mark:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r:SetScript("OnClick", function()
    if not r.item then return end
    local name = r.item.name
    if B.removePinnedTarget(BM.targetId, name) then
      BM.setStatus(name .. " unpinned.")
    elseif B.addPinnedTarget(BM.targetId, name) then
      BM.setStatus(name .. " pinned.")
    end
  end)
  return r
end

local function fillRosterRow(r, who)
  local role = who.tank and " [T]" or (who.healer and " [H]" or "")
  r.label:SetText(ui.nameHex(who.class) .. who.name .. "|r" .. role)
  local place = B.pinIndex(BM.target, who.name)
  r.mark:SetText(place and "#" .. place or "")
end

local function makeTargetPop()
  -- on UIParent, closed by the menu's OnHide: a child hidden with its parent would keep its hold on Escape
  local pop = newFrame("Frame", "RpBuffTargetPop", UIParent)
  if not pop then return nil end
  BM.targetPop = pop
  pop:Hide()
  pop:SetFrameStrata("DIALOG")
  pop:EnableMouse(true)
  try(pop.SetClampedToScreen, pop, true)
  ui.panel(pop, ui.LOOK.detail, 0)
  ui.addDropShadow(pop, { pad = 18, oy = -4, alpha = 0.6 })

  local function heading(y, text)
    local fs = pop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", pop, "TOPLEFT", BM.PAD, y)
    fs:SetText(text)
    return fs
  end
  pop.title = heading(-11, "")
  pop.close = newFrame("Button", nil, pop, "UIPanelCloseButton")
  pop.close:SetSize(20, 20)
  pop.close:ClearAllPoints()
  pop.close:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -5, -5)
  pop.close:SetScript("OnClick", BM.closeTargets)

  local half = (BM.POP_W - 2 * BM.PAD - 4) / 2
  local y = -32
  pop.presets = {}
  for i, mode in ipairs(B.TARGET_MODES) do
    local b = ui.choiceButton(pop, 22)
    b.mode = mode
    b:SetWidth(half)
    b:SetPoint("TOPLEFT", pop, "TOPLEFT", BM.PAD + (1 - i % 2) * (half + 4), y - floor((i - 1) / 2) * 24)
    b.text:SetText(B.TARGET_MODE_LABELS[mode])
    b:SetScript("OnClick", function()
      B.setBuffTargetMode(BM.targetId, mode)
      BM.setStatus(mode == "pinned" and #BM.target.pinned == 0 and "Pin who gets it, first to last."
        or BM.targetLabel .. " goes on: " .. B.TARGET_MODE_LABELS[mode] .. ".")
    end)
    pop.presets[i] = b
  end

  y = y - 3 * 24 - 8
  pop.pinHead = heading(y, "Pinned, first to last")
  y = y - 16
  pop.pins = popList(pop, y, BM.PIN_ROWS, 20, makePinRow, fillPinRow)
  pop.pins.empty = ui.quietText(smallText(pop.pins.host, 6, 6))
  pop.pins.empty:SetText("Nobody pinned.")
  y = y - BM.PIN_ROWS * 20 - 4
  pop.pinBtn = ui.button(pop, BM.PAD, y, half, "Pin Target", function()
    local _, msg = B.pinCurrentTarget(BM.targetId)
    BM.setStatus(msg)
  end, "Pin the friendly player you target.")
  pop.clearBtn = ui.button(pop, BM.PAD + half + 4, y, half, "Clear", function()
    B.clearPinnedTargets(BM.targetId)
    BM.setStatus(BM.targetLabel .. " goes on: " .. B.targetSummary(BM.targetId) .. ".")
  end, "Unpin everyone, back to its default.")
  y = y - 22 - 10
  pop.rosterHead = heading(y, "Your group: click to pin")
  y = y - 16
  pop.roster = popList(pop, y, BM.ROSTER_ROWS, 18, makeRosterRow, fillRosterRow)
  pop:SetSize(BM.POP_W, -y + BM.ROSTER_ROWS * 18 + BM.PAD)
  ui.closeOnEscape(pop, true)
  return pop
end

function BM.drawTargets()
  local pop = BM.targetPop
  if not (pop and pop:IsShown()) then return end
  local entry
  for _, e in ipairs(BM.rows) do if e.id == BM.targetId then entry = e end end
  if not entry then return BM.closeTargets() end
  BM.target, BM.targetLabel = B.getBuffTarget(entry.id, entry), entry.label
  pop.title:SetText("Assign: " .. entry.label)
  for _, b in ipairs(pop.presets) do ui.styleChoice(b, b.mode == BM.target.mode) end
  pop.pins.draw(BM.target.pinned)
  if #BM.target.pinned == 0 then pop.pins.empty:Show() else pop.pins.empty:Hide() end
  local named = {}
  for _, who in ipairs((B.groupRoles())) do if who.name ~= "" then named[#named + 1] = who end end
  pop.roster.draw(named)
end

function BM.closeTargets()
  if BM.targetPop then BM.targetPop:Hide() end
end

function BM.toggleTargets(id)
  local pop = BM.targetPop or makeTargetPop()
  if not pop then return end
  if pop:IsShown() and BM.targetId == id then return BM.closeTargets() end
  BM.targetId = id
  pop.pins.offset, pop.roster.offset = 0, 0
  placeWindow(pop, BM.frame, BM.POP_W)
  pop:Show()
  try(pop.Raise, pop)
  BM.drawTargets()
end

function BM.open(beside)
  local win = BM.make()
  if not win then return "Smart Buffs menu can't be made here." end
  BM.beside = beside or nil
  BM.draw()
  placeWindow(win, beside)
  win:Show()
  try(win.Raise, win)
  return nil
end

function BM.close()
  if BM.frame and BM.frame:IsShown() then
    BM.frame:Hide()
  end
  BM.beside = nil
end

function BM.toggle(beside)
  if BM.frame and BM.frame:IsShown() then
    BM.close()
    return nil
  end
  return BM.open(beside)
end

rp.openBuffMenu = BM.open
rp.closeBuffMenu = BM.close
rp.toggleBuffMenu = BM.toggle

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_SPECIALIZATION_CHANGED", "GROUP_ROSTER_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event)
    if event == "GROUP_ROSTER_UPDATE" then
      pcall(BM.drawTargets)
      return
    end
    if BM.frame and BM.frame:IsShown() then
      pcall(BM.draw)
    end
  end)
end
