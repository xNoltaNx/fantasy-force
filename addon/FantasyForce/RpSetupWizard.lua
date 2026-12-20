-- FantasyForce RP Keybind & Pie Setup Wizard (RpSetupWizard.lua).
-- Runs as the Setup step right after the Voice Wizard Result screen ("Keep & Setup"),
-- or opens standalone via /rp setup, /rp keys, Options -> Roleplay ("Setup Keys & Pie"),
-- and the RP Pie/Wheel right-click picker ("Setup Wizard...") without retaking the voice quiz.
--
-- Shares the Voice Wizard's exact 800x620 Blizzard stone-and-gold-dragon window chrome,
-- QuestBG parchment, UI-Quickslot2 framed slots, red Glue Hero Button, easing motion,
-- and RpWiz*.ogg + RpDrUi*.ogg SFX. Pure Lua 5.1, 7-bit ASCII, zero Blizzard frame or
-- global writes, zero taint, combat-safe, and zero idle CPU at rest.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWizard or not ns.RpVoices or not ns.RpLines
  or not ns.ff or not ns.ffx then return end

local rp, Wz, V, R, ff, x = ns.rp, ns.rpWizard, ns.RpVoices, ns.RpLines, ns.ff, ns.ffx
local ui = ff.ui
local try, str = ns.try, ns.str
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber
local min, max, floor, sin, cos, sqrt, pi = math.min, math.max, math.floor, math.sin, math.cos, math.sqrt, math.pi
local atan2 = math.atan2 or math.atan

local Sw = {
  COLS = 5,
  CELL_W = 74,
  CELL_H = 60,
  GAP_X = 4,
  GAP_Y = 4,
  SLOT_SIZE = 38,
  GRID_H = 362,
  SHOW_UNLEARNED = false,
  PRESET_MINIMAL_LIMIT = 4,
  HOVER_COOLDOWN = 0.065,
}
ns.rpSetupWizard = Sw

local GAME = Wz.GAME
local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
local CHECK_UP = "Interface\\Buttons\\UI-CheckBox-Up"
local CHECK_MARK = "Interface\\Buttons\\UI-CheckBox-Check"

local LONE_KEYS = {
  LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
  LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true,
}
local MOUSE_KEYS = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local lastHoverAt = nil
local clickTake = 0

local function inCombat() return try(InCombatLockdown) and true or false end
local function nowSec() return num(try(GetTime), 0) end

local function sfxOn()
  if ns.rpSound and type(ns.rpSound.on) == "function" then
    return ns.rpSound.on()
  end
  for _, name in ipairs({ "Sound_EnableAllSound", "Sound_EnableSFX" }) do
    local v = try(GetCVar, name)
    if v ~= nil and tostring(v) == "0" then return false end
  end
  return true
end

local function playWiz(cue)
  if ns.rpSound and type(ns.rpSound.play) == "function" then
    return ns.rpSound.play(cue)
  end
  return nil
end

local function playUi(kind)
  if not sfxOn() or type(PlaySoundFile) ~= "function" then return false end
  if kind == "hover" then
    local t = nowSec()
    if lastHoverAt ~= nil and t >= lastHoverAt and (t - lastHoverAt) < Sw.HOVER_COOLDOWN then
      return false
    end
    lastHoverAt = t
    return pcall(PlaySoundFile, MEDIA .. "RpDrUiHover.ogg", "SFX")
  end
  clickTake = (clickTake % 2) + 1
  return pcall(PlaySoundFile, MEDIA .. "RpDrUiClick" .. tostring(clickTake) .. ".ogg", "SFX")
end

local function isSecret(v)
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function plainText(s)
  return (str(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function shortName(s, maxChars)
  s = str(s)
  maxChars = maxChars or 12
  if #s <= maxChars then return s end
  return s:sub(1, maxChars - 2) .. ".."
end

local function keyLabel(key)
  if type(key) ~= "string" or key == "" then return nil end
  local t = try(GetBindingText, key)
  return (type(t) == "string" and t ~= "") and t or key
end

local function withMods(key)
  return (try(IsAltKeyDown) and "ALT-" or "")
    .. (try(IsControlKeyDown) and "CTRL-" or "")
    .. (try(IsShiftKeyDown) and "SHIFT-" or "")
    .. key
end

local function setBorderColor(edges, r, g, b, a)
  for _, t in ipairs(edges or {}) do
    t:SetVertexColor(r, g, b, a)
  end
end

local function addBorderEdges(parent, layer, sub, thickness)
  local th = thickness or 1
  local function mk(p1, p2, horiz)
    local t = Wz.tex(parent, layer or "BORDER", GAME.white, sub)
    t:SetPoint(p1, parent, p1, 0, 0)
    t:SetPoint(p2, parent, p2, 0, 0)
    if horiz then t:SetHeight(th) else t:SetWidth(th) end
    return t
  end
  return {
    mk("TOPLEFT", "TOPRIGHT", true),
    mk("BOTTOMLEFT", "BOTTOMRIGHT", true),
    mk("TOPLEFT", "BOTTOMLEFT", false),
    mk("TOPRIGHT", "BOTTOMRIGHT", false),
  }
end

-- Styled compact dark-stone / antique-gold button with visible ARTWORK/OVERLAY hover glow and press shift.
local function makeStoneButton(parent, w, h, label, onClick, fontSize)
  local b = newFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = Wz.tex(b, "BACKGROUND", GAME.white)
  b.bg:SetAllPoints()
  b.bg:SetVertexColor(0.16, 0.11, 0.07, 0.94)
  b.grad = Wz.fade(b, "BACKGROUND", { 0.34, 0.24, 0.13, 0.42 }, { 0.08, 0.05, 0.03, 0.25 })
  b.grad:SetAllPoints()
  b.edges = addBorderEdges(b, "BORDER", 1, 1)
  setBorderColor(b.edges, 0.72, 0.56, 0.26, 0.92)
  b.hoverBg = Wz.tex(b, "ARTWORK", GAME.white, 0)
  b.hoverBg:SetAllPoints()
  b.hoverBg:SetVertexColor(1, 0.80, 0.32, 0.20)
  b.hoverBg:SetAlpha(0)
  b.hoverGlow = Wz.tex(b, "OVERLAY", GAME.glow, 1)
  try(b.hoverGlow.SetBlendMode, b.hoverGlow, "ADD")
  b.hoverGlow:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
  b.hoverGlow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
  b.hoverGlow:SetAlpha(0)
  b.label = Wz.text(b, fontSize or 12, "OVERLAY")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetText(label)
  b.label:SetTextColor(1, 0.88, 0.52)
  try(b.label.SetShadowColor, b.label, 0, 0, 0, 1)
  try(b.label.SetShadowOffset, b.label, 1, -1)
  try(b.SetFontString, b, b.label)
  try(b.SetMotionScriptsWhileDisabled, b, true)
  b.isDisabled = false
  b.isActive = false
  b.isHover = false

  function b.paint()
    if b.isDisabled then
      b.bg:SetVertexColor(0.14, 0.12, 0.10, 0.72)
      setBorderColor(b.edges, 0.42, 0.36, 0.28, 0.65)
      b.label:SetTextColor(0.54, 0.50, 0.44)
      b.hoverBg:SetAlpha(0)
      b.hoverGlow:SetAlpha(0)
    elseif b.isActive then
      b.bg:SetVertexColor(0.36, 0.24, 0.08, 0.96)
      setBorderColor(b.edges, 1.0, 0.84, 0.34, 1.0)
      b.label:SetTextColor(1, 1, 1)
      b.hoverBg:SetAlpha(b.isHover and 0.32 or 0.16)
      b.hoverGlow:SetAlpha(b.isHover and 0.65 or 0.30)
    else
      b.bg:SetVertexColor(0.18, 0.12, 0.07, 0.94)
      setBorderColor(b.edges, b.isHover and 0.96 or 0.72, b.isHover and 0.80 or 0.56, b.isHover and 0.34 or 0.26, 0.96)
      b.label:SetTextColor(b.isHover and 1 or 1, b.isHover and 0.96 or 0.88, b.isHover and 0.76 or 0.52)
      b.hoverBg:SetAlpha(b.isHover and 1 or 0)
      b.hoverGlow:SetAlpha(b.isHover and 0.55 or 0)
    end
  end

  function b.setDisabledState(disabled)
    b.isDisabled = disabled and true or false
    if b.isDisabled then try(b.Disable, b) else try(b.Enable, b) end
    b.paint()
  end

  b:SetScript("OnMouseDown", function(self)
    if self.isDisabled then return end
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 1, -1)
  end)
  b:SetScript("OnMouseUp", function(self)
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 0, 0)
  end)
  b:SetScript("OnEnter", function(self)
    self.isHover = true
    self.paint()
    if not self.isDisabled then playUi("hover") end
    if self.onHoverTip then pcall(self.onHoverTip, self) end
  end)
  b:SetScript("OnLeave", function(self)
    self.isHover = false
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 0, 0)
    self.paint()
    hideTooltip()
  end)
  b:SetScript("OnClick", function(self, mouse)
    if self.isDisabled then return end
    pcall(onClick, self, mouse)
  end)
  b.paint()
  return b
end

-- Styled compact parchment checkbox with WoW UI-CheckBox-Up / UI-CheckBox-Check and hover highlight.
local function makeCheck(parent, w, label, onToggle, lightText, fontSize)
  local b = newFrame("Button", nil, parent)
  local h = (fontSize and fontSize <= 10) and 18 or 20
  b:SetSize(w, h)
  b.checked = false
  b.isHover = false
  b.isDisabled = false
  b.lightText = lightText and true or false
  b.hoverFill = Wz.tex(b, "ARTWORK", GAME.white)
  b.hoverFill:SetAllPoints()
  b.hoverFill:SetVertexColor(1, 0.82, 0.34, lightText and 0.12 or 0.16)
  b.hoverFill:SetAlpha(0)
  b.box = Wz.tex(b, "ARTWORK", CHECK_UP, 1)
  b.box:SetSize(h, h)
  b.box:SetPoint("LEFT", b, "LEFT", 0, 0)
  if lightText then b.box:SetVertexColor(1, 0.92, 0.72, 1) end
  b.mark = Wz.tex(b, "OVERLAY", CHECK_MARK, 1)
  b.mark:SetSize(h, h)
  b.mark:SetPoint("CENTER", b.box, "CENTER", 0, 0)
  b.mark:Hide()
  b.label = Wz.text(b, fontSize or 11, "OVERLAY")
  b.label:SetPoint("LEFT", b.box, "RIGHT", 2, 0)
  b.label:SetJustifyH("LEFT")
  b.label:SetText(label)
  if lightText then
    b.label:SetTextColor(0.92, 0.85, 0.68)
    try(b.label.SetShadowColor, b.label, 0, 0, 0, 1)
    try(b.label.SetShadowOffset, b.label, 1, -1)
  else
    b.label:SetTextColor(0.22, 0.12, 0.04)
    try(b.label.SetShadowOffset, b.label, 0, 0)
  end
  try(b.SetMotionScriptsWhileDisabled, b, true)

  function b.setChecked(on)
    b.checked = on and true or false
    if b.checked then b.mark:Show() else b.mark:Hide() end
  end
  function b.GetChecked() return b.checked end
  function b.setDisabledState(disabled)
    b.isDisabled = disabled and true or false
    if b.isDisabled then
      try(b.Disable, b)
      b.box:SetVertexColor(0.55, 0.50, 0.44, 0.65)
      b.label:SetTextColor(0.52, 0.45, 0.38)
    else
      try(b.Enable, b)
      if b.lightText then
        b.box:SetVertexColor(1, 0.92, 0.72, 1)
        b.label:SetTextColor(0.92, 0.85, 0.68)
      else
        b.box:SetVertexColor(1, 1, 1, 1)
        b.label:SetTextColor(0.22, 0.12, 0.04)
      end
    end
  end

  b:SetScript("OnEnter", function(self)
    self.isHover = true
    if not self.isDisabled then
      self.hoverFill:SetAlpha(1)
      playUi("hover")
    end
    if self.onHoverTip then pcall(self.onHoverTip, self) end
  end)
  b:SetScript("OnLeave", function(self)
    self.isHover = false
    self.hoverFill:SetAlpha(0)
    hideTooltip()
  end)
  b:SetScript("OnClick", function(self)
    if self.isDisabled then return end
    self.setChecked(not self.checked)
    playUi("click")
    pcall(onToggle, self.checked)
  end)
  return b
end

-- -------------------------------------------------------------- data model --

local function keptOff()
  local c = rp.charDB()
  if type(c.rpOff) ~= "table" then c.rpOff = {} end
  return c.rpOff
end

local function isRowLearned(row)
  if not row then return false end
  if row.spells then
    for _, ch in ipairs(row.spells) do
      if not ch.grey then return true end
    end
    return false
  end
  return not row.grey
end

local function isItemOnPie(item)
  if not item then return false end
  if item.isSets then
    local off = rp.offKept()
    return not (off and off.sets)
  end
  local S = ns.rpSpells
  if S and type(S.ticked) == "function" and item.row then
    return S.ticked(item.row)
  end
  local off = rp.offKept()
  return R.onWheelNow(off, item.key, item.extra)
end

-- Builds the two clean sections for the Left Parchment Grid:
--   classItems: top-level class spells & flyout rings (filtered to learned unless showUnlearned)
--   utilItems:  Hearthstone + character's known Professions + Gear Sets (when any exist)
function Sw.collectItems(showUnlearned)
  local S = ns.rpSpells
  local rows = S and type(S.rows) == "function" and S.rows() or {}
  local classItems, utilItems = {}, {}
  local includeUnlearned = showUnlearned ~= nil and showUnlearned or Sw.showUnlearned

  for _, r in ipairs(rows) do
    if r.depth == 0 then
      local key = r.key
      if key == "hearthstone" then
        utilItems[#utilItems + 1] = {
          key = r.key,
          label = r.label,
          texture = r.texture,
          row = r,
          sit = r.sit,
          extra = r.extra,
          learned = isRowLearned(r),
          section = "util",
          kind = "item",
        }
      elseif key == "professions" then
        for _, ch in ipairs(r.spells or {}) do
          utilItems[#utilItems + 1] = {
            key = ch.key,
            label = ch.label,
            texture = ch.texture,
            row = ch,
            opt = ch.opt,
            ring = r,
            extra = ch.extra,
            learned = not ch.grey,
            section = "util",
            kind = "profession",
          }
        end
      else
        local learned = isRowLearned(r)
        if includeUnlearned or learned then
          classItems[#classItems + 1] = {
            key = r.key,
            label = r.label,
            texture = r.texture,
            row = r,
            sit = r.sit,
            spells = r.spells,
            extra = r.extra,
            learned = learned,
            section = "class",
            kind = r.spells and "flyout" or "spell",
          }
        end
      end
    end
  end

  local PS = ns.rpPieSets
  local sets = PS and type(PS.list) == "function" and PS.list() or {}
  if #sets > 0 then
    local worn
    for _, st in ipairs(sets) do if st.worn then worn = worn or st end end
    utilItems[#utilItems + 1] = {
      key = "sets",
      label = "Gear Sets",
      texture = (worn and worn.icon) or sets[1].icon or (PS and PS.ICON) or (R.ICON_DIR .. R.ICON_NONE),
      isSets = true,
      sets = sets,
      learned = true,
      section = "util",
      kind = "sets",
    }
  end

  return classItems, utilItems
end

-- Exact live count of slices that will appear on the RP Pie right now.
function Sw.countPieSlices()
  local W = ns.rpWheel
  if W and type(W.items) == "function" then
    local ok, list = pcall(W.items, true)
    if ok and type(list) == "table" then return #list end
  end
  local ok, list = pcall(rp.list)
  return (ok and type(list) == "table") and #list or 0
end

-- Resolves the castable situation/option that the right-hand inspector builds a macro for.
function Sw.inspectTarget(item)
  if not item or item.isSets then return nil end
  if item.opt then return item.opt end
  if item.spells and #item.spells > 0 then
    local idx = Sw.flyoutChildIdx and Sw.flyoutChildIdx[item.key] or nil
    if idx and item.spells[idx] and item.spells[idx].opt then
      return item.spells[idx].opt
    end
    for i, ch in ipairs(item.spells) do
      if not ch.grey and ch.opt then
        Sw.flyoutChildIdx = Sw.flyoutChildIdx or {}
        Sw.flyoutChildIdx[item.key] = i
        return ch.opt
      end
    end
    return item.spells[1] and item.spells[1].opt or item.sit
  end
  return item.sit
end

-- Live sample RP line for item in the character's current Voice & Race.
function Sw.sampleFor(item)
  if not item then return nil end
  if item.isSets then
    local names = {}
    for _, st in ipairs(item.sets or {}) do names[#names + 1] = st.name end
    return "Flick to Gear Sets on your RP Pie to swap: " .. table.concat(names, ", ") .. "."
  end
  local target = Sw.inspectTarget(item) or item.sit
  local S = ns.rpSpells
  local sample = S and type(S.sampleLine) == "function" and S.sampleLine(target) or nil
  if not sample and item.sit and S and type(S.sampleLine) == "function" then
    sample = S.sampleLine(item.sit)
  end
  if sample and sample ~= "" then
    return plainText(sample)
  end
  if target and target.silent then
    return "(Casts quietly with no chat line.)"
  end
  return "(Ready to trigger from your RP Pie or action bar.)"
end

-- ----------------------------------------------------- macros & direct keys --

-- Macro name for castable target s (reusing RpActions' naming & charDB.rpMacros).
function Sw.macroNameFor(s)
  local A = ns.rpActions
  if not (A and type(s) == "table" and s.key) then return nil end
  local c = rp.charDB()
  if type(c.rpMacros) == "table" and type(c.rpMacros[s.key]) == "string" and c.rpMacros[s.key] ~= "" then
    return c.rpMacros[s.key]
  end
  return (A.MACRO_PREFIX .. s.key):sub(1, 16)
end

-- Current key directly bound to target s's RP macro ("SHIFT-F"), or nil.
function Sw.directKeyFor(s)
  local name = Sw.macroNameFor(s)
  if not name then return nil end
  local k = try(GetBindingKey, "MACRO " .. name)
  return (type(k) == "string" and k ~= "") and k or nil
end

-- Ensures character RP macro exists & is up to date out of combat (without picking up onto cursor).
-- Returns macroName, nil on success, or nil, errorMsg on failure.
function Sw.ensureMacro(s)
  local A = ns.rpActions
  if not (A and type(s) == "table" and s.key) then
    return nil, "Select a castable spell or profession first."
  end
  if inCombat() then
    return nil, "Out of combat only: macros cannot be edited in combat."
  end
  if type(CreateMacro) ~= "function" or type(EditMacro) ~= "function" then
    return nil, "This game client will not let addons create macros."
  end
  local body = A.macroBody(s)
  if #body > A.MACRO_LIMIT then
    return nil, "Macro exceeds " .. A.MACRO_LIMIT .. " bytes (" .. #body .. " / " .. A.MACRO_LIMIT .. ")."
  end
  local icon = A.macroIcon(s)
  local c = rp.charDB()
  if type(c.rpMacros) ~= "table" then c.rpMacros = {} end
  local name = (A.MACRO_PREFIX .. s.key):sub(1, 16)
  local idx = num(try(GetMacroIndexByName, name), 0)
  if idx > 0 and c.rpMacros[s.key] ~= name then
    local _, _, cur = try(GetMacroInfo, idx)
    if not isSecret(cur) and not A.macroHasRp(cur, s.key) and cur ~= body then
      name = name:sub(1, 15) .. "+"
      idx = num(try(GetMacroIndexByName, name), 0)
    end
  end
  if idx > 0 then
    local _, _, curBody = try(GetMacroInfo, idx)
    if not (not isSecret(curBody) and A.isManualEdit(s, curBody) and (s.silent or A.macroHasRp(curBody, s.key))) then
      local ok, err = pcall(EditMacro, idx, name, icon, body)
      if not ok then return nil, "Could not update macro: " .. str(err) end
      if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
      c.rpMacroGenerated[s.key] = body
    end
  else
    local most = num(MAX_CHARACTER_MACROS, 18)
    local _, mine = try(GetNumMacros)
    if num(mine, 0) >= most then
      return nil, "Character macros are full (" .. most .. " of " .. most .. "). Delete one in /macro first."
    end
    local ok, got = pcall(CreateMacro, name, icon, body, true)
    if not ok or not got then return nil, "Could not create macro: " .. str(got) end
    if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
    c.rpMacroGenerated[s.key] = body
  end
  c.rpMacros[s.key] = name
  return name, nil
end

-- Binds key directly to target s's RP macro via SetBindingMacro + SaveBindings (out of combat only).
function Sw.bindDirectKey(s, key)
  if inCombat() then return false, "Out of combat only: keybinds cannot change in combat." end
  if type(key) ~= "string" or key == "" then return false, "No key pressed." end
  local name, err = Sw.ensureMacro(s)
  if not name then return false, err end
  local cmd = "MACRO " .. name
  for _, oldK in ipairs({ try(GetBindingKey, cmd) }) do
    if type(oldK) == "string" and oldK ~= "" then try(SetBinding, oldK) end
  end
  local ok
  if type(SetBindingMacro) == "function" then
    ok = pcall(SetBindingMacro, key, name)
  elseif type(SetBinding) == "function" then
    ok = pcall(SetBinding, key, cmd)
  else
    return false, "Key binding API is unavailable."
  end
  if not ok then return false, "Could not bind " .. key .. "." end
  pcall(SaveBindings, num(try(GetCurrentBindingSet), 1))
  return true, "Bound " .. str(keyLabel(key)) .. " to " .. name .. "."
end

-- Clears any direct keybind on target s's RP macro (out of combat only).
function Sw.clearDirectKey(s)
  if inCombat() then return false, "Out of combat only: keybinds cannot change in combat." end
  local name = Sw.macroNameFor(s)
  if not name then return false, "No direct keybind to clear." end
  local cmd = "MACRO " .. name
  local keys = { try(GetBindingKey, cmd) }
  local cleared = 0
  for _, k in ipairs(keys) do
    if type(k) == "string" and k ~= "" then
      pcall(SetBinding, k)
      cleared = cleared + 1
    end
  end
  if cleared == 0 then return false, "No direct keybind set for " .. str(s.label) .. "." end
  pcall(SaveBindings, num(try(GetCurrentBindingSet), 1))
  return true, "Cleared keybind for " .. str(s.label) .. "."
end

-- Delegates to shared RpActions Focus Target hotkey helpers.
function Sw.focusKey()
  local A = ns.rpActions
  return A and type(A.focusKey) == "function" and A.focusKey() or nil
end

function Sw.bindFocusKey(key)
  local A = ns.rpActions
  if not (A and type(A.bindFocusKey) == "function") then return false, "Key binding API is unavailable." end
  return A.bindFocusKey(key)
end

function Sw.clearFocusKey()
  local A = ns.rpActions
  if not (A and type(A.clearFocusKey) == "function") then return false, "No Focus key to clear." end
  return A.clearFocusKey()
end

-- ---------------------------------------------------------- quick presets --

-- Applies one of the 3 quick starter presets ("minimal", "balanced", "full") cleanly to FantasyForceCharDB.rpOff.
function Sw.applyPreset(mode)
  local S = ns.rpSpells
  local rows = S and type(S.rows) == "function" and S.rows() or {}
  if inCombat() and S and not S.held then
    local copy = {}
    for k, v in pairs(rp.offKept() or {}) do copy[k] = v end
    S.held = copy
  end
  local off = keptOff()

  if mode == "balanced" then
    for _, r in ipairs(rows) do off[r.key] = nil end
    off.sets = nil
    if next(off) == nil then rp.charDB().rpOff = nil end
  elseif mode == "minimal" then
    local keptClass = 0
    for _, r in ipairs(rows) do
      if r.depth == 0 then
        if r.key == "hearthstone" then
          off[r.key] = nil
        elseif r.key == "professions" then
          off[r.key] = true
          for _, ch in ipairs(r.spells or {}) do off[ch.key] = true end
        else
          local learned = isRowLearned(r)
          if not r.extra and learned and keptClass < Sw.PRESET_MINIMAL_LIMIT then
            keptClass = keptClass + 1
            off[r.key] = nil
            for _, ch in ipairs(r.spells or {}) do
              off[ch.key] = ch.extra and nil or nil
            end
          else
            off[r.key] = r.extra and nil or true
          end
        end
      end
    end
    off.sets = true
  elseif mode == "full" then
    for _, r in ipairs(rows) do
      if r.depth == 0 then
        if r.key == "hearthstone" then
          off[r.key] = nil
        elseif r.key == "professions" then
          off[r.key] = nil
          for _, ch in ipairs(r.spells or {}) do
            if ch.extra then off[ch.key] = false else off[ch.key] = nil end
          end
        else
          local learned = isRowLearned(r)
          if learned then
            if r.extra then off[r.key] = false else off[r.key] = nil end
            for _, ch in ipairs(r.spells or {}) do
              if not ch.grey then
                if ch.extra then off[ch.key] = false else off[ch.key] = nil end
              end
            end
          elseif not r.extra then
            off[r.key] = nil
          end
        end
      end
    end
    off.sets = nil
    if next(off) == nil then rp.charDB().rpOff = nil end
  else
    return nil
  end

  Sw.activePreset = mode
  if S and type(S.changed) == "function" then S.changed() end
  Sw.flashAllSlots()
  playWiz("pick")
  Sw.refresh()
  local n = Sw.countPieSlices()
  local label = mode == "minimal" and "Minimal" or (mode == "full" and "Full Kit" or "Balanced")
  Sw.setStatus(label .. " preset applied (" .. tostring(n) .. (n == 1 and " slice" or " slices") .. " on Pie).")
  return n
end

-- Toggles one item On/Off the Pie.
function Sw.toggleItem(item, slotBtn)
  if not item then return end
  local S = ns.rpSpells
  local wasOn = isItemOnPie(item)
  local newOn = not wasOn
  local why
  if item.isSets then
    if inCombat() and S and not S.held then
      local copy = {}
      for k, v in pairs(rp.offKept() or {}) do copy[k] = v end
      S.held = copy
    end
    local off = keptOff()
    off.sets = newOn and nil or true
    if next(off) == nil then rp.charDB().rpOff = nil end
    if S and type(S.changed) == "function" then why = S.changed() end
  elseif S and type(S.set) == "function" then
    why = S.set(item.key, newOn)
  end
  Sw.activePreset = nil
  Sw.selectedKey = item.key
  if slotBtn then
    slotBtn.flashV = 1
    Wz.wake()
  end
  playWiz("pick")
  Sw.refresh()
  if why then
    Sw.setStatus(why)
  else
    Sw.setStatus(str(item.label) .. (newOn and " added to RP Pie." or " hidden from RP Pie."))
  end
end

-- ---------------------------------------------------------- key capture --

function Sw.stopDirectCapture()
  local btn = Sw.capturing
  if not btn then return end
  Sw.capturing = nil
  Sw.capturePulse = 0
  btn:SetScript("OnKeyDown", nil)
  try(btn.EnableKeyboard, btn, false)
  Sw.drawInspector()
end

function Sw.stopAllCaptures()
  Sw.stopDirectCapture()
  local uiw = Sw.ui
  if uiw and uiw.pieKeyBtn then
    rp.pieKeyStop(uiw.pieKeyBtn)
  end
end

local function directKeyDown(self, key)
  if Sw.capturing ~= self or LONE_KEYS[key] then return end
  if key == "ESCAPE" then
    Sw.stopDirectCapture()
    Sw.setStatus("Keybind capture cancelled.")
    playUi("click")
    return
  end
  local fullKey = withMods(key)
  local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
  Sw.stopDirectCapture()
  if target then
    local ok, msg = Sw.bindDirectKey(target, fullKey)
    Sw.setStatus(msg)
    if ok then playWiz("pick") else playUi("click") end
  end
  Sw.drawInspector()
end

local function directMouseDown(self, button)
  if Sw.capturing ~= self or not MOUSE_KEYS[button] then return end
  local fullKey = withMods(MOUSE_KEYS[button])
  local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
  Sw.stopDirectCapture()
  if target then
    local ok, msg = Sw.bindDirectKey(target, fullKey)
    Sw.setStatus(msg)
    if ok then playWiz("pick") else playUi("click") end
  end
  Sw.drawInspector()
end

function Sw.startDirectCapture()
  local uiw = Sw.ui
  if not (uiw and uiw.directKeyBtn) then return end
  if inCombat() then
    Sw.setStatus("Out of combat only: keybinds cannot change in combat.")
    return
  end
  local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
  if not target then
    Sw.setStatus("Select a castable spell or profession to bind a direct key.")
    return
  end
  if uiw.pieKeyBtn then rp.pieKeyStop(uiw.pieKeyBtn) end
  local btn = uiw.directKeyBtn
  if Sw.capturing == btn then
    Sw.stopDirectCapture()
    Sw.setStatus("Keybind capture cancelled.")
    return
  end
  if Sw.capturing then Sw.stopDirectCapture() end
  Sw.capturing = btn
  Sw.capturePulse = 0
  btn:SetScript("OnKeyDown", directKeyDown)
  try(btn.EnableKeyboard, btn, true)
  if not inCombat() then try(btn.SetPropagateKeyboardInput, btn, false) end
  Sw.setStatus("Press any key or mouse side button (Escape cancels).")
  Sw.drawInspector()
  Wz.wake()
end

local function focusKeyDown(self, key)
  if Sw.capturing ~= self or LONE_KEYS[key] then return end
  if key == "ESCAPE" then
    Sw.stopDirectCapture()
    Sw.setStatus("Focus keybind capture cancelled.")
    playUi("click")
    return
  end
  local fullKey = withMods(key)
  Sw.stopDirectCapture()
  local ok, msg = Sw.bindFocusKey(fullKey)
  Sw.setStatus(msg)
  if ok then playWiz("pick") else playUi("click") end
  Sw.drawInspector()
end

local function focusMouseDown(self, button)
  if Sw.capturing ~= self or not MOUSE_KEYS[button] then return end
  local fullKey = withMods(MOUSE_KEYS[button])
  Sw.stopDirectCapture()
  local ok, msg = Sw.bindFocusKey(fullKey)
  Sw.setStatus(msg)
  if ok then playWiz("pick") else playUi("click") end
  Sw.drawInspector()
end

function Sw.startFocusCapture()
  local uiw = Sw.ui
  if not (uiw and uiw.focusKeyBtn) then return end
  if inCombat() then
    Sw.setStatus("Out of combat only: keybinds cannot change in combat.")
    return
  end
  if uiw.pieKeyBtn then rp.pieKeyStop(uiw.pieKeyBtn) end
  local btn = uiw.focusKeyBtn
  if Sw.capturing == btn then
    Sw.stopDirectCapture()
    Sw.setStatus("Focus keybind capture cancelled.")
    return
  end
  if Sw.capturing then Sw.stopDirectCapture() end
  Sw.capturing = btn
  Sw.capturePulse = 0
  btn:SetScript("OnKeyDown", focusKeyDown)
  try(btn.EnableKeyboard, btn, true)
  if not inCombat() then try(btn.SetPropagateKeyboardInput, btn, false) end
  Sw.setStatus("Press any key or mouse button for Set Focus (Escape cancels).")
  Sw.drawInspector()
  Wz.wake()
end

-- ----------------------------------------------------------------- tooltips --

local function showSlotTooltip(owner, item)
  local tt = GameTooltip
  if not (tt and owner and item) then return end
  try(tt.SetOwner, tt, owner, "ANCHOR_RIGHT")
  try(tt.SetText, tt, item.label)
  local on = isItemOnPie(item)
  if item.isSets then
    try(tt.AddLine, tt, on and "On your RP Pie (Gear Sets)." or "Hidden from RP Pie.", 1, 1, 1, true)
  else
    try(tt.AddLine, tt, on and "On your RP Pie." or "Off your RP Pie (lines & /rp stay active).", 1, 1, 1, true)
  end
  if not item.learned then
    try(tt.AddLine, tt, "Not learned yet.", 1, 0.72, 0.35, true)
  end
  local sample = Sw.sampleFor(item)
  if sample and sample ~= "" then
    try(tt.AddLine, tt, sample, 1, 0.92, 0.68, true)
  end
  if item.isSets then
    try(tt.AddLine, tt, "Left-click: toggle on Pie  |  Right-click: inspect", 1, 0.82, 0, true)
  else
    try(tt.AddLine, tt, "Left-click: toggle on Pie  |  Right-click: inspect  |  Drag: Action Bar", 1, 0.82, 0, true)
  end
  try(tt.Show, tt)
end

-- ----------------------------------------------------------------- build UI --

local function paintPieKey(k)
  if k.waiting or k.hasKey or k.hover then
    k.text:SetTextColor(1, 1, 1)
  else
    k.text:SetTextColor(0.68, 0.60, 0.45)
  end
  k.glow:SetAlpha(k.waiting and 1 or (k.hover and 0.58 or 0))
  k.fill:SetAlpha(k.waiting and 1 or (k.hover and 0.35 or 0))
end

local function makeGridSlot(parent, idx)
  local cell = newFrame("Button", nil, parent)
  cell:SetSize(Sw.CELL_W, Sw.CELL_H)
  cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cell:RegisterForDrag("LeftButton")
  try(cell.EnableMouseWheel, cell, true)

  -- Subtle hover backing plate on parchment
  cell.hoverPlate = Wz.tex(cell, "BACKGROUND", GAME.white)
  cell.hoverPlate:SetPoint("TOPLEFT", cell, "TOPLEFT", 2, 0)
  cell.hoverPlate:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 0)
  cell.hoverPlate:SetVertexColor(0.82, 0.62, 0.18, 0.22)
  cell.hoverPlate:SetAlpha(0)

  -- Icon holder (lifted subtly on hover)
  local box = newFrame("Frame", nil, cell)
  box:SetSize(Sw.SLOT_SIZE, Sw.SLOT_SIZE)
  box:SetPoint("TOP", cell, "TOP", 0, -4)
  cell.box = box

  -- Warm gold active halo behind icon when On Pie, plus dark mat so pale icons stay crisp when Off Pie
  cell.activeRim = Wz.tex(box, "BACKGROUND", GAME.white)
  cell.activeRim:SetPoint("TOPLEFT", box, "TOPLEFT", -2, 2)
  cell.activeRim:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 2, -2)
  cell.activeRim:SetVertexColor(0.92, 0.72, 0.20, 0.85)

  cell.iconMat = Wz.tex(box, "BACKGROUND", GAME.white, 1)
  cell.iconMat:SetSize(Sw.SLOT_SIZE - 4, Sw.SLOT_SIZE - 4)
  cell.iconMat:SetPoint("CENTER", box, "CENTER", 0, 0)
  cell.iconMat:SetVertexColor(0.08, 0.06, 0.04, 0.88)

  cell.icon = Wz.tex(box, "ARTWORK")
  cell.icon:SetSize(Sw.SLOT_SIZE - 4, Sw.SLOT_SIZE - 4)
  cell.icon:SetPoint("CENTER", box, "CENTER", 0, 0)
  try(cell.icon.SetTexCoord, cell.icon, 0.07, 0.93, 0.07, 0.93)

  cell.slotFrame = Wz.tex(box, "OVERLAY", GAME.slot, 0)
  cell.slotFrame:SetSize(Sw.SLOT_SIZE * 64 / 36, Sw.SLOT_SIZE * 64 / 36)
  cell.slotFrame:SetPoint("CENTER", box, "CENTER", 0, 0)

  -- Luminous gold selection border (when inspected on right)
  cell.selEdges = addBorderEdges(box, "OVERLAY", 2, 2)
  setBorderColor(cell.selEdges, 1.0, 0.86, 0.24, 0)

  -- Hover glow (ARTWORK/OVERLAY ADD so it shows cleanly in WoW and preview clips)
  cell.hoverGlow = Wz.tex(box, "OVERLAY", GAME.glow, 3)
  try(cell.hoverGlow.SetBlendMode, cell.hoverGlow, "ADD")
  cell.hoverGlow:SetPoint("TOPLEFT", box, "TOPLEFT", -4, 4)
  cell.hoverGlow:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 4, -4)
  cell.hoverGlow:SetAlpha(0)

  -- Active check pip (top-right emerald-gold medallion)
  cell.pipBg = Wz.tex(box, "OVERLAY", GAME.white, 4)
  cell.pipBg:SetSize(13, 13)
  cell.pipBg:SetPoint("TOPRIGHT", box, "TOPRIGHT", 3, 3)
  cell.pipBg:SetVertexColor(0.08, 0.36, 0.14, 0.95)
  cell.pipCheck = Wz.tex(box, "OVERLAY", CHECK_MARK, 5)
  cell.pipCheck:SetSize(16, 16)
  cell.pipCheck:SetPoint("CENTER", cell.pipBg, "CENTER", 0, 0)

  -- star4 click flare
  cell.flash = Wz.tex(box, "OVERLAY", GAME.flare, 6)
  try(cell.flash.SetBlendMode, cell.flash, "ADD")
  cell.flash:SetSize(Sw.SLOT_SIZE * 2.1, Sw.SLOT_SIZE * 2.1)
  cell.flash:SetPoint("CENTER", box, "CENTER", 0, 0)
  cell.flash:SetAlpha(0)

  -- 1-line truncated dark-sepia label beneath slot
  cell.label = Wz.text(cell, 10, "OVERLAY")
  cell.label:SetPoint("TOP", cell, "TOP", 0, -45)
  cell.label:SetWidth(Sw.CELL_W - 2)
  cell.label:SetJustifyH("CENTER")
  try(cell.label.SetWordWrap, cell.label, false)
  try(cell.label.SetShadowOffset, cell.label, 0, 0)

  cell.lift, cell.liftTo, cell.flashV = 0, 0, 0
  cell.idx = idx

  cell:SetScript("OnEnter", function(self)
    if not self.item then return end
    self.hover = true
    self.liftTo = 1
    self.hoverPlate:SetAlpha(1)
    self.hoverGlow:SetAlpha(0.85)
    playUi("hover")
    showSlotTooltip(self, self.item)
    Wz.wake()
  end)
  cell:SetScript("OnLeave", function(self)
    self.hover = false
    self.liftTo = 0
    self.hoverPlate:SetAlpha(0)
    self.hoverGlow:SetAlpha(self.selected and 0.45 or 0)
    hideTooltip()
    Wz.wake()
  end)
  cell:SetScript("OnClick", function(self, mouse)
    if not self.item then return end
    if mouse == "RightButton" or (try(IsShiftKeyDown) and true or false) then
      Sw.selectedKey = self.item.key
      playUi("click")
      Sw.refresh()
      Sw.setStatus("Inspecting " .. str(self.item.label) .. ".")
    else
      Sw.toggleItem(self.item, self)
    end
  end)
  cell:SetScript("OnDragStart", function(self)
    if not self.item then return end
    local target = Sw.inspectTarget(self.item)
    if not (target and target.key) then
      Sw.setStatus(str(self.item.label) .. " is swapped directly from your RP Pie.")
      return
    end
    Sw.selectedKey = self.item.key
    local why = rp.toBar(target.key)
    Sw.refresh()
    if why then
      Sw.setStatus(why)
    else
      Sw.setStatus("Picked up RP macro for " .. str(target.label) .. " - drop it on any action bar.")
    end
  end)
  cell:SetScript("OnMouseWheel", function(_, delta)
    Sw.scrollGrid((Sw.gridOffset or 0) - delta)
  end)

  cell:Hide()
  return cell
end

function Sw.build(view)
  if Sw.ui then return Sw.ui end
  local page = view.page
  local lvl = num(try(page.GetFrameLevel, page), 1)
  local u = { all = {}, slots = {}, presetBtns = {}, secHeaders = {} }
  Sw.ui = u

  local function own(f, point, xo, yo, delay)
    f.page = page
    Wz.mover(f, point, xo, yo, delay or 0)
    u.all[#u.all + 1] = f
    view.moving[#view.moving + 1] = f
    return f
  end

  -- ===================================================== 1. TOP CONTROL STRIP ==
  local topBar = newFrame("Frame", nil, page, "BackdropTemplate")
  topBar:SetSize(748, 58)
  try(topBar.SetFrameLevel, topBar, lvl + 3)
  Wz.edge(topBar, GAME.goldEdge, 14, 4, { 0.09, 0.07, 0.05, 0.92 })
  own(topBar, "TOPLEFT", 26, -50, 0)
  u.topBar = topBar

  -- Left: Hero RP Pie Keybind spot
  local pieLbl = Wz.text(topBar, 12, "OVERLAY")
  pieLbl:SetPoint("TOPLEFT", topBar, "TOPLEFT", 14, -14)
  pieLbl:SetText("RP Pie Key")
  pieLbl:SetTextColor(1, 0.85, 0.36)
  try(pieLbl.SetShadowColor, pieLbl, 0, 0, 0, 1)
  try(pieLbl.SetShadowOffset, pieLbl, 1, -1)
  u.pieKeyLabel = pieLbl

  local pk = newFrame("Button", nil, topBar)
  pk:SetSize(124, 26)
  pk:SetPoint("TOPLEFT", topBar, "TOPLEFT", 90, -8)
  pk:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  pk.track = Wz.tex(pk, "BACKGROUND", GAME.plaque)
  pk.track:SetTexCoord(0.09375, 0.90625, 0.21875, 0.765625)
  pk.track:SetPoint("TOPLEFT", pk, "TOPLEFT", -4, 3)
  pk.track:SetPoint("BOTTOMRIGHT", pk, "BOTTOMRIGHT", 4, -3)
  pk.glow = Wz.tex(pk, "ARTWORK", GAME.glow)
  try(pk.glow.SetBlendMode, pk.glow, "ADD")
  pk.glow:SetPoint("TOPLEFT", pk, "TOPLEFT", 1, -1)
  pk.glow:SetPoint("BOTTOMRIGHT", pk, "BOTTOMRIGHT", -1, 1)
  pk.fill = Wz.tex(pk, "ARTWORK", GAME.white, -1)
  pk.fill:SetVertexColor(1, 0.75, 0.25, 0.24)
  pk.fill:SetAllPoints(pk.glow)
  pk.text = Wz.text(pk, 12, "OVERLAY")
  pk.text:SetPoint("CENTER", pk, "CENTER", 0, 0)
  try(pk.text.SetShadowColor, pk.text, 0, 0, 0, 1)
  try(pk.text.SetShadowOffset, pk.text, 1, -1)
  try(pk.SetFontString, pk, pk.text)
  pk:SetScript("OnEnter", function(self)
    self.hover = true
    paintPieKey(self)
    playUi("hover")
    local tt = GameTooltip
    if tt then
      try(tt.SetOwner, tt, self, "ANCHOR_BOTTOMRIGHT")
      try(tt.SetText, tt, "RP Pie Key")
      try(tt.AddLine, tt, "Click then press any key or mouse side button to bind your RP Pie. Right-click or Escape clears.", 1, 0.82, 0, true)
      try(tt.Show, tt)
    end
  end)
  pk:SetScript("OnLeave", function(self)
    self.hover = false
    paintPieKey(self)
    hideTooltip()
  end)

  u.pieKeyStatus = Wz.text(topBar, 10, "OVERLAY")
  u.pieKeyStatus:SetPoint("TOPLEFT", topBar, "TOPLEFT", 14, -38)
  u.pieKeyStatus:SetWidth(272)
  u.pieKeyStatus:SetJustifyH("LEFT")
  u.pieKeyStatus:SetTextColor(0.90, 0.83, 0.66)
  try(u.pieKeyStatus.SetShadowColor, u.pieKeyStatus, 0, 0, 0, 1)
  try(u.pieKeyStatus.SetShadowOffset, u.pieKeyStatus, 1, -1)
  u.pieKeyStatus:SetText("Click to bind, right-click to clear")

  u.pieKeyBtn = rp.pieKeyOn(pk, {
    draw = function(b, label, waiting, hasKey)
      b.text:SetText(label)
      b.waiting, b.hasKey = waiting, hasKey
      paintPieKey(b)
    end,
    status = function(line)
      u.pieKeyStatus:SetText(line or "Click to bind, right-click to clear")
      if line and line ~= "" then Sw.setStatus(line) end
    end,
  })
  -- Enhance OnClick so right-click clears cleanly and left-click stops direct capture + plays SFX.
  if u.pieKeyBtn then
    local origClick = u.pieKeyBtn:GetScript("OnClick")
    u.pieKeyBtn:SetScript("OnClick", function(self, mouse)
      Sw.stopDirectCapture()
      if mouse == "RightButton" then
        if inCombat() then
          u.pieKeyStatus:SetText("Out of combat only.")
          Sw.setStatus("Out of combat only: keybinds cannot change in combat.")
          return
        end
        rp.pieKeyStop(self)
        if ns.rpPie and type(ns.rpPie.setKey) == "function" then
          local msg = ns.rpPie.setKey(nil)
          ns.rpPie.drawSpots()
          u.pieKeyStatus:SetText(msg or "No wheel key now.")
          Sw.setStatus(msg or "No wheel key now.")
          playUi("click")
        end
        return
      end
      playUi("click")
      if origClick then origClick(self, mouse) end
    end)
  end

  -- Subtle vertical gold divider
  local vdiv = Wz.tex(topBar, "BORDER", GAME.white)
  vdiv:SetSize(1, 42)
  vdiv:SetPoint("TOPLEFT", topBar, "TOPLEFT", 294, -8)
  vdiv:SetVertexColor(0.72, 0.56, 0.26, 0.48)

  -- Right top row: Quick Presets + Live Slice Counter
  local preLbl = Wz.text(topBar, 11, "OVERLAY")
  preLbl:SetPoint("TOPLEFT", topBar, "TOPLEFT", 306, -15)
  preLbl:SetText("Presets:")
  preLbl:SetTextColor(0.90, 0.78, 0.48)
  try(preLbl.SetShadowColor, preLbl, 0, 0, 0, 1)
  try(preLbl.SetShadowOffset, preLbl, 1, -1)

  local presets = {
    { key = "minimal", label = "Minimal", w = 72, x = 358, tip = "Core Talk, top 4 signature class spells, and Hearthstone." },
    { key = "balanced", label = "Balanced", w = 78, x = 434, tip = "Curated class spells, known Professions, Hearthstone, and Gear Sets." },
    { key = "full", label = "Full Kit", w = 72, x = 516, tip = "All learned class spells (including Extras), Professions, and utility." },
  }
  for _, pr in ipairs(presets) do
    local pb = makeStoneButton(topBar, pr.w, 24, pr.label, function()
      Sw.applyPreset(pr.key)
    end, 11)
    pb:SetPoint("TOPLEFT", topBar, "TOPLEFT", pr.x, -9)
    pb.presetKey = pr.key
    pb.onHoverTip = function(self)
      local tt = GameTooltip
      if tt then
        try(tt.SetOwner, tt, self, "ANCHOR_BOTTOMLEFT")
        try(tt.SetText, tt, pr.label .. " Preset")
        try(tt.AddLine, tt, pr.tip, 1, 0.82, 0, true)
        try(tt.Show, tt)
      end
    end
    u.presetBtns[pr.key] = pb
  end

  -- Interactive Live Test Pie Preview toggle button (replaces static slice counter)
  local testBtn = makeStoneButton(topBar, 134, 24, "Test Pie (0)", function()
    Sw.toggleTestPie()
  end, 11)
  testBtn:SetPoint("TOPRIGHT", topBar, "TOPRIGHT", -12, -9)
  testBtn.star = Wz.tex(testBtn, "ARTWORK", GAME.star, 2)
  testBtn.star:SetSize(13, 13)
  testBtn.star:SetTexCoord(0, 0.5, 0, 0.5)
  testBtn.star:SetPoint("LEFT", testBtn, "LEFT", 7, 0)
  testBtn.label:ClearAllPoints()
  testBtn.label:SetPoint("CENTER", testBtn, "CENTER", 7, 0)
  testBtn:SetScript("OnMouseDown", function(self)
    if self.isDisabled then return end
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 8, -1)
  end)
  testBtn:SetScript("OnMouseUp", function(self)
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 7, 0)
  end)
  testBtn:SetScript("OnLeave", function(self)
    self.isHover = false
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 7, 0)
    self.paint()
    hideTooltip()
  end)
  testBtn.onHoverTip = function(self)
    local tt = GameTooltip
    if tt then
      try(tt.SetOwner, tt, self, "ANCHOR_LEFT")
      try(tt.SetText, tt, "Live Test Pie Preview")
      try(tt.AddLine, tt, "Preview how your RP Pie looks and feels in real time as you toggle spells and presets.", 1, 0.82, 0, true)
      try(tt.Show, tt)
    end
  end
  u.testPieBtn = testBtn
  u.sliceBadge = testBtn
  u.sliceCountText = testBtn.label

  -- Right bottom row: Show unlearned check + drag hint
  u.unlearnedCheck = makeCheck(topBar, 174, "Show unlearned spells", function(on)
    Sw.showUnlearned = on
    Sw.gridOffset = 0
    Sw.refresh()
  end, true)
  u.unlearnedCheck:SetPoint("TOPLEFT", topBar, "TOPLEFT", 304, -35)
  u.unlearnedCheck.onHoverTip = function(self)
    local tt = GameTooltip
    if tt then
      try(tt.SetOwner, tt, self, "ANCHOR_BOTTOMRIGHT")
      try(tt.SetText, tt, "Show unlearned spells")
      try(tt.AddLine, tt, "Include class spells you have not learned yet (shown dimmed).", 1, 0.82, 0, true)
      try(tt.Show, tt)
    end
  end

  local dragHint = Wz.text(topBar, 10, "OVERLAY")
  dragHint:SetPoint("TOPRIGHT", topBar, "TOPRIGHT", -14, -39)
  dragHint:SetText("Click: Toggle Pie  |  Drag: Action Bar")
  dragHint:SetTextColor(0.78, 0.70, 0.54)
  try(dragHint.SetShadowColor, dragHint, 0, 0, 0, 1)
  try(dragHint.SetShadowOffset, dragHint, 1, -1)

  -- ============================================== 2. LEFT PARCHMENT CARD (GRID) ==
  local leftCard = newFrame("Frame", nil, page, "BackdropTemplate")
  leftCard:SetSize(438, 422)
  try(leftCard.SetFrameLevel, leftCard, lvl + 3)
  Wz.edge(leftCard, GAME.goldEdge, 16, 4, { 0, 0, 0, 0.95 })
  own(leftCard, "TOPLEFT", 26, -116, Wz.EASE_SPREAD)
  u.leftCard = leftCard

  local leftPaper = Wz.tex(leftCard, "BACKGROUND", GAME.parchment)
  leftPaper:SetTexCoord(0, 0.5859, 0, 0.6562)
  leftPaper:SetPoint("TOPLEFT", leftCard, "TOPLEFT", 6, -6)
  leftPaper:SetPoint("BOTTOMRIGHT", leftCard, "BOTTOMRIGHT", -6, 6)

  local leftTitle = Wz.text(leftCard, 17, "OVERLAY", Wz.MORPHEUS)
  leftTitle:SetPoint("TOPLEFT", leftCard, "TOPLEFT", 18, -13)
  leftTitle:SetText("Your Pie Menu")
  leftTitle:SetTextColor(0.22, 0.10, 0.03)
  try(leftTitle.SetShadowOffset, leftTitle, 0, 0)
  u.leftTitle = leftTitle

  local leftSub = Wz.text(leftCard, 10, "OVERLAY")
  leftSub:SetPoint("TOPRIGHT", leftCard, "TOPRIGHT", -18, -18)
  leftSub:SetText("Right-Click: Inspect Only")
  leftSub:SetTextColor(0.42, 0.26, 0.12)
  try(leftSub.SetShadowOffset, leftSub, 0, 0)

  local leftRule = Wz.tex(leftCard, "BORDER", GAME.white)
  leftRule:SetPoint("TOPLEFT", leftCard, "TOPLEFT", 16, -37)
  leftRule:SetPoint("TOPRIGHT", leftCard, "TOPRIGHT", -16, -37)
  leftRule:SetHeight(1)
  leftRule:SetVertexColor(0.45, 0.28, 0.12, 0.45)

  local gridHost = newFrame("Frame", nil, leftCard)
  gridHost:SetPoint("TOPLEFT", leftCard, "TOPLEFT", 14, -42)
  gridHost:SetSize(410, Sw.GRID_H)
  try(gridHost.EnableMouseWheel, gridHost, true)
  gridHost:SetScript("OnMouseWheel", function(_, delta)
    Sw.scrollGrid((Sw.gridOffset or 0) - delta)
  end)
  u.gridHost = gridHost

  -- Section headers (up to 2: Class Abilities & Flyouts, Professions & Utility)
  for sIdx = 1, 2 do
    local sh = newFrame("Frame", nil, gridHost)
    sh:SetSize(386, 20)
    sh.text = Wz.text(sh, 11, "OVERLAY")
    sh.text:SetPoint("LEFT", sh, "LEFT", 2, 0)
    sh.text:SetTextColor(0.46, 0.11, 0.04)
    try(sh.text.SetShadowOffset, sh.text, 0, 0)
    sh.line = Wz.tex(sh, "BORDER", GAME.white)
    sh.line:SetPoint("BOTTOMLEFT", sh, "BOTTOMLEFT", 0, 1)
    sh.line:SetPoint("BOTTOMRIGHT", sh, "BOTTOMRIGHT", 0, 1)
    sh.line:SetHeight(1)
    sh.line:SetVertexColor(0.48, 0.30, 0.14, 0.32)
    sh:Hide()
    u.secHeaders[sIdx] = sh
  end

  -- Compact vertical scrollbar when grid exceeds visible rows
  local sb = ui.scrollBar(leftCard, function(o)
    if not Sw.drawingScroll and o ~= Sw.gridOffset then
      Sw.gridOffset = o
      Sw.drawGrid()
    end
  end)
  if sb then
    sb:SetPoint("TOPRIGHT", leftCard, "TOPRIGHT", -12, -46)
    sb:SetPoint("BOTTOMRIGHT", leftCard, "BOTTOMRIGHT", -12, 18)
    sb:Hide()
  end
  u.gridSlider = sb

  -- ========================================= 3. RIGHT PARCHMENT CARD (INSPECTOR) ==
  local rightCard = newFrame("Frame", nil, page, "BackdropTemplate")
  rightCard:SetSize(300, 422)
  try(rightCard.SetFrameLevel, rightCard, lvl + 3)
  Wz.edge(rightCard, GAME.goldEdge, 16, 4, { 0, 0, 0, 0.95 })
  own(rightCard, "TOPLEFT", 474, -116, Wz.EASE_SPREAD * 2)
  u.rightCard = rightCard

  local rightPaper = Wz.tex(rightCard, "BACKGROUND", GAME.parchment)
  rightPaper:SetTexCoord(0, 0.5859, 0, 0.6562)
  rightPaper:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 6, -6)
  rightPaper:SetPoint("BOTTOMRIGHT", rightCard, "BOTTOMRIGHT", -6, 6)

  -- Inspector header: framed 38x38 icon + Name + Subtitle + On/Off Pie pill
  local iBox = newFrame("Frame", nil, rightCard)
  iBox:SetSize(38, 38)
  iBox:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 16, -13)
  u.insIcon = Wz.tex(iBox, "ARTWORK")
  u.insIcon:SetSize(34, 34)
  u.insIcon:SetPoint("CENTER", iBox, "CENTER", 0, 0)
  try(u.insIcon.SetTexCoord, u.insIcon, 0.07, 0.93, 0.07, 0.93)
  u.insSlot = Wz.tex(iBox, "OVERLAY", GAME.slot)
  u.insSlot:SetSize(38 * 64 / 36, 38 * 64 / 36)
  u.insSlot:SetPoint("CENTER", iBox, "CENTER", 0, 0)

  u.insName = Wz.text(rightCard, 16, "OVERLAY", Wz.MORPHEUS)
  u.insName:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 62, -13)
  u.insName:SetWidth(146)
  u.insName:SetJustifyH("LEFT")
  try(u.insName.SetWordWrap, u.insName, false)
  u.insName:SetTextColor(0.20, 0.09, 0.02)
  try(u.insName.SetShadowOffset, u.insName, 0, 0)

  -- Subtitle (clickable when inspecting a flyout ring to cycle its child spells!)
  local subBtn = newFrame("Button", nil, rightCard)
  subBtn:SetSize(146, 18)
  subBtn:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 62, -33)
  u.insSub = Wz.text(subBtn, 10, "OVERLAY")
  u.insSub:SetPoint("LEFT", subBtn, "LEFT", 0, 0)
  u.insSub:SetWidth(146)
  u.insSub:SetJustifyH("LEFT")
  try(u.insSub.SetWordWrap, u.insSub, false)
  u.insSub:SetTextColor(0.42, 0.24, 0.10)
  try(u.insSub.SetShadowOffset, u.insSub, 0, 0)
  subBtn:SetScript("OnClick", function()
    local it = Sw.selectedItem
    if it and it.spells and #it.spells > 1 then
      Sw.flyoutChildIdx = Sw.flyoutChildIdx or {}
      local cur = Sw.flyoutChildIdx[it.key] or 1
      Sw.flyoutChildIdx[it.key] = (cur % #it.spells) + 1
      playUi("click")
      Sw.drawInspector()
    end
  end)
  u.insSubBtn = subBtn

  u.insPieToggle = makeStoneButton(rightCard, 72, 24, "On Pie", function()
    if Sw.selectedItem then
      local slotBtn
      for _, b in ipairs(u.slots) do
        if b:IsShown() and b.item and b.item.key == Sw.selectedItem.key then slotBtn = b break end
      end
      Sw.toggleItem(Sw.selectedItem, slotBtn)
    end
  end, 11)
  u.insPieToggle:SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, -16)

  -- Live Voice Sample Quote Box
  local quoteBox = newFrame("Frame", nil, rightCard)
  quoteBox:SetSize(272, 44)
  quoteBox:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -54)
  quoteBox.bg = Wz.tex(quoteBox, "BACKGROUND", GAME.white)
  quoteBox.bg:SetAllPoints()
  quoteBox.bg:SetVertexColor(0.20, 0.12, 0.04, 0.10)
  quoteBox.edges = addBorderEdges(quoteBox, "BORDER", 1, 1)
  setBorderColor(quoteBox.edges, 0.46, 0.30, 0.14, 0.40)

  u.sampleCap = Wz.text(quoteBox, 10, "OVERLAY")
  u.sampleCap:SetPoint("TOPLEFT", quoteBox, "TOPLEFT", 8, -3)
  u.sampleCap:SetTextColor(0.48, 0.14, 0.04)
  try(u.sampleCap.SetShadowOffset, u.sampleCap, 0, 0)

  u.sampleText = Wz.text(quoteBox, 10, "OVERLAY")
  u.sampleText:SetPoint("TOPLEFT", quoteBox, "TOPLEFT", 8, -14)
  u.sampleText:SetWidth(256)
  u.sampleText:SetHeight(28)
  u.sampleText:SetJustifyH("LEFT")
  try(u.sampleText.SetJustifyV, u.sampleText, "TOP")
  try(u.sampleText.SetWordWrap, u.sampleText, true)
  u.sampleText:SetTextColor(0.22, 0.12, 0.04)
  try(u.sampleText.SetShadowOffset, u.sampleText, 0, 0)
  u.quoteBox = quoteBox

  -- Section 1: Action Bar RP Macro
  local sec1 = Wz.text(rightCard, 12, "OVERLAY")
  sec1:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -102)
  sec1:SetText("Action Bar RP Macro")
  sec1:SetTextColor(0.44, 0.10, 0.03)
  try(sec1.SetShadowOffset, sec1, 0, 0)

  u.byteCounter = Wz.text(rightCard, 11, "OVERLAY")
  u.byteCounter:SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, -102)
  u.byteCounter:SetJustifyH("RIGHT")
  try(u.byteCounter.SetShadowOffset, u.byteCounter, 0, 0)

  local prevWell = newFrame("Frame", nil, rightCard)
  prevWell:SetSize(272, 94)
  prevWell:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -117)
  prevWell.bg = Wz.tex(prevWell, "BACKGROUND", GAME.white)
  prevWell.bg:SetAllPoints()
  prevWell.bg:SetVertexColor(0.09, 0.07, 0.06, 0.92)
  prevWell.edges = addBorderEdges(prevWell, "BORDER", 1, 1)
  setBorderColor(prevWell.edges, 0.60, 0.46, 0.22, 0.85)
  u.previewWell = prevWell

  u.previewText = Wz.text(prevWell, 8, "OVERLAY")
  u.previewText:SetPoint("TOPLEFT", prevWell, "TOPLEFT", 8, -5)
  u.previewText:SetPoint("BOTTOMRIGHT", prevWell, "BOTTOMRIGHT", -8, 5)
  u.previewText:SetWidth(256)
  u.previewText:SetHeight(84)
  u.previewText:SetJustifyH("LEFT")
  try(u.previewText.SetJustifyV, u.previewText, "TOP")
  try(u.previewText.SetWordWrap, u.previewText, true)
  try(u.previewText.SetNonSpaceWrap, u.previewText, true)
  u.previewText:SetTextColor(0.84, 0.93, 1.0)
  try(u.previewText.SetShadowColor, u.previewText, 0, 0, 0, 1)
  try(u.previewText.SetShadowOffset, u.previewText, 1, -1)

  -- Helper: right-column tooltips always open ANCHOR_LEFT so they never clip off the right viewport edge.
  local function bindLeftTip(widget, title, bodyFn)
    widget.onHoverTip = function(self)
      local tt = GameTooltip
      if not tt then return end
      try(tt.SetOwner, tt, self, "ANCHOR_LEFT")
      try(tt.SetText, tt, type(title) == "function" and title(self) or title)
      local body = type(bodyFn) == "function" and bodyFn(self) or bodyFn
      if body and body ~= "" then try(tt.AddLine, tt, body, 1, 0.82, 0, true) end
      try(tt.Show, tt)
    end
  end

  -- Inline Quick Macro Options checkboxes (compact 2-row x 3-col grid)
  local function onMacroOptChange()
    local A = ns.rpActions
    local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
    if not (A and target and target.key) then return end
    local cur = A.getMacroOpts(target.key)
    cur.nochannel = u.cbNoChannel:GetChecked()
    cur.stopcasting = u.cbStop:GetChecked()
    cur.altFocus = u.cbAltFocus:GetChecked()
    cur.trinket1 = u.cbTrinket1:GetChecked()
    cur.trinket2 = u.cbTrinket2:GetChecked()
    cur.racial = (not u.cbRacial.isDisabled) and u.cbRacial:GetChecked() or false
    A.setMacroOpts(target.key, cur)
    Sw.drawInspector()
  end

  u.cbNoChannel = makeCheck(rightCard, 90, "No Channel", onMacroOptChange, false, 10)
  u.cbNoChannel:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 12, -214)
  bindLeftTip(u.cbNoChannel, "No Channel",
    "Adds /stopmacro [channeling] first so pressing this macro never clips a channeled spell like Arcane Missiles or Evocation.")

  u.cbStop = makeCheck(rightCard, 94, "/stopcasting", onMacroOptChange, false, 10)
  u.cbStop:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 104, -214)
  bindLeftTip(u.cbStop, "/stopcasting",
    "Adds /stopcasting right after No Channel so this spell interrupts your current cast immediately.")

  u.cbAltFocus = makeCheck(rightCard, 86, "Alt=Focus", onMacroOptChange, false, 10)
  u.cbAltFocus:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 200, -214)
  bindLeftTip(u.cbAltFocus, "Alt=Focus",
    "Casts at your Focus target while holding Alt ([mod:alt,@focus,...]), otherwise your normal target.")

  u.cbTrinket1 = makeCheck(rightCard, 90, "Trinket 1", onMacroOptChange, false, 10)
  u.cbTrinket1:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 12, -233)
  bindLeftTip(u.cbTrinket1, "Trinket 1 (/use 13)",
    "Adds /use 13 to activate your top trinket slot alongside this spell.")

  u.cbTrinket2 = makeCheck(rightCard, 94, "Trinket 2", onMacroOptChange, false, 10)
  u.cbTrinket2:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 104, -233)
  bindLeftTip(u.cbTrinket2, "Trinket 2 (/use 14)",
    "Adds /use 14 to activate your bottom trinket slot alongside this spell.")

  u.cbRacial = makeCheck(rightCard, 88, "+ Racial", onMacroOptChange, false, 10)
  u.cbRacial:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 200, -233)
  bindLeftTip(u.cbRacial, function()
    local A = ns.rpActions
    local r = A and A.burstRacial and A.burstRacial() or nil
    return r and ("+ " .. r) or "+ Racial"
  end, function()
    local A = ns.rpActions
    local r = A and A.burstRacial and A.burstRacial() or nil
    if r then return "Adds /cast " .. r .. " after trinkets and before your main spell." end
    return "Available when your character knows a combat burst racial (Berserking or Blood Fury)."
  end)

  -- Contextual inline Set Focus Key strip (visible only when macro uses @focus)
  local focusRow = newFrame("Frame", nil, rightCard)
  focusRow:SetSize(272, 22)
  focusRow:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -254)
  focusRow.bg = Wz.tex(focusRow, "BACKGROUND", GAME.white)
  focusRow.bg:SetAllPoints()
  focusRow.bg:SetVertexColor(0.72, 0.44, 0.08, 0.18)
  focusRow.edges = addBorderEdges(focusRow, "BORDER", 1, 1)
  setBorderColor(focusRow.edges, 0.76, 0.48, 0.12, 0.85)
  focusRow:Hide()
  u.focusRow = focusRow

  u.focusLabel = Wz.text(focusRow, 10, "OVERLAY")
  u.focusLabel:SetPoint("LEFT", focusRow, "LEFT", 8, 0)
  u.focusLabel:SetWidth(160)
  u.focusLabel:SetJustifyH("LEFT")
  try(u.focusLabel.SetWordWrap, u.focusLabel, false)
  u.focusLabel:SetText("No Focus key set")
  u.focusLabel:SetTextColor(0.52, 0.20, 0.02)
  try(u.focusLabel.SetShadowOffset, u.focusLabel, 0, 0)

  local fkBtn = makeStoneButton(focusRow, 94, 18, "Set Focus", function() end, 10)
  fkBtn:SetPoint("RIGHT", focusRow, "RIGHT", -3, 0)
  fkBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  try(fkBtn.EnableKeyboard, fkBtn, false)
  fkBtn.pulseEdges = addBorderEdges(fkBtn, "OVERLAY", 2, 2)
  setBorderColor(fkBtn.pulseEdges, 1.0, 0.84, 0.24, 0)
  fkBtn.isPill = false

  function fkBtn.paint()
    if fkBtn.isDisabled then
      fkBtn.bg:SetVertexColor(0.14, 0.12, 0.10, 0.72)
      setBorderColor(fkBtn.edges, 0.42, 0.36, 0.28, 0.65)
      fkBtn.label:SetTextColor(0.54, 0.50, 0.44)
      fkBtn.hoverBg:SetAlpha(0)
      fkBtn.hoverGlow:SetAlpha(0)
    elseif fkBtn.isActive then
      fkBtn.bg:SetVertexColor(0.36, 0.24, 0.08, 0.96)
      setBorderColor(fkBtn.edges, 1.0, 0.84, 0.34, 1.0)
      fkBtn.label:SetTextColor(1, 0.96, 0.72)
      fkBtn.hoverBg:SetAlpha(fkBtn.isHover and 0.32 or 0.16)
      fkBtn.hoverGlow:SetAlpha(fkBtn.isHover and 0.65 or 0.35)
    elseif fkBtn.isPill then
      fkBtn.bg:SetVertexColor(0.10, 0.24, 0.12, 0.90)
      setBorderColor(fkBtn.edges, fkBtn.isHover and 0.66 or 0.44, fkBtn.isHover and 0.86 or 0.68, fkBtn.isHover and 0.44 or 0.32, 0.92)
      fkBtn.label:SetTextColor(fkBtn.isHover and 1 or 0.88, fkBtn.isHover and 1 or 0.96, fkBtn.isHover and 0.84 or 0.76)
      fkBtn.hoverBg:SetAlpha(fkBtn.isHover and 0.20 or 0)
      fkBtn.hoverGlow:SetAlpha(fkBtn.isHover and 0.38 or 0)
    else
      fkBtn.bg:SetVertexColor(0.18, 0.12, 0.07, 0.94)
      setBorderColor(fkBtn.edges, fkBtn.isHover and 0.96 or 0.72, fkBtn.isHover and 0.80 or 0.56, fkBtn.isHover and 0.34 or 0.26, 0.96)
      fkBtn.label:SetTextColor(1, fkBtn.isHover and 0.96 or 0.88, fkBtn.isHover and 0.76 or 0.52)
      fkBtn.hoverBg:SetAlpha(fkBtn.isHover and 1 or 0)
      fkBtn.hoverGlow:SetAlpha(fkBtn.isHover and 0.55 or 0)
    end
  end

  fkBtn:SetScript("OnMouseDown", function(self, button)
    if Sw.capturing == self and MOUSE_KEYS[button] then
      focusMouseDown(self, button)
      return
    end
    if self.isDisabled then return end
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self, "CENTER", 1, -1)
  end)
  fkBtn:SetScript("OnClick", function(self, mouse)
    if self.isDisabled or inCombat() then
      Sw.setStatus("Out of combat only: keybinds cannot change in combat.")
      return
    end
    if mouse == "RightButton" then
      Sw.stopDirectCapture()
      local ok, msg = Sw.clearFocusKey()
      Sw.setStatus(msg)
      playUi("click")
      Sw.drawInspector()
      return
    end
    playUi("click")
    Sw.startFocusCapture()
  end)
  bindLeftTip(fkBtn, function()
    local fk = Sw.focusKey()
    if fk and not inCombat() then
      return "Focus Key: " .. str(keyLabel(fk))
    end
    return "Set Focus Target Key"
  end, function()
    if inCombat() then return "Out of combat only." end
    local fk = Sw.focusKey()
    if fk then
      return "Bind WoW's Set Focus Target key (FOCUSTARGET) so Alt=Focus macros have a focus to cast on. Click to rebind, right-click to clear, Escape cancels."
    end
    return "Bind WoW's Set Focus Target key (FOCUSTARGET) so Alt=Focus macros have a focus to cast on. Escape cancels."
  end)
  fkBtn.paint()
  u.focusKeyBtn = fkBtn

  u.putOnBarBtn = makeStoneButton(rightCard, 134, 24, "Put on Action Bar", function()
    local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
    if not (target and target.key) then
      Sw.setStatus("Select a castable spell or profession first.")
      return
    end
    if inCombat() then
      Sw.setStatus("Out of combat only: macros cannot be built in combat.")
      return
    end
    local why = rp.toBar(target.key, true)
    playUi("click")
    if why then
      Sw.setStatus(why)
    else
      Sw.setStatus("Picked up RP macro for " .. str(target.label) .. " - drop on any action bar.")
    end
    Sw.drawInspector()
  end, 11)
  u.putOnBarBtn:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -270)
  bindLeftTip(u.putOnBarBtn, "Put on Action Bar",
    "Builds this RP macro with your selected options and picks it up onto your cursor.")

  u.attachBtn = makeStoneButton(rightCard, 130, 24, "Attach to Macro...", function()
    local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
    if not (target and target.key) then
      Sw.setStatus("Select a castable spell or profession first.")
      return
    end
    local M = ns.rpMacroUI
    if M and type(M.open) == "function" then
      playUi("click")
      local why = M.open(target.key, Wz.frame)
      if why then Sw.setStatus(why) end
    end
  end, 11)
  u.attachBtn:SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, -270)
  bindLeftTip(u.attachBtn, "Attach to Macro / More Options",
    "Opens full macro options (including custom extra lines like /cast Arcane Power) or attaches /rp to any existing macro.")

  -- Divider between Section 1 & Section 2
  local rRule = Wz.tex(rightCard, "BORDER", GAME.white)
  rRule:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -292)
  rRule:SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, -292)
  rRule:SetHeight(1)
  rRule:SetVertexColor(0.45, 0.28, 0.12, 0.45)
  u.rRule = rRule

  -- Section 2: Direct Keybind (Optional)
  local sec2 = Wz.text(rightCard, 12, "OVERLAY")
  sec2:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -300)
  sec2:SetText("Direct Keybind (Optional)")
  sec2:SetTextColor(0.44, 0.10, 0.03)
  try(sec2.SetShadowOffset, sec2, 0, 0)
  u.sec2 = sec2

  local sec2Help = Wz.text(rightCard, 10, "OVERLAY")
  sec2Help:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -316)
  sec2Help:SetWidth(272)
  sec2Help:SetJustifyH("LEFT")
  try(sec2Help.SetWordWrap, sec2Help, true)
  sec2Help:SetText("Bind a key straight to this RP macro without using an action bar slot.")
  sec2Help:SetTextColor(0.32, 0.19, 0.08)
  try(sec2Help.SetShadowOffset, sec2Help, 0, 0)
  u.sec2Help = sec2Help

  local dk = newFrame("Button", nil, rightCard)
  dk:SetSize(176, 28)
  dk:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -356)
  dk:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  try(dk.EnableKeyboard, dk, false)
  try(dk.SetMotionScriptsWhileDisabled, dk, true)
  dk.track = Wz.tex(dk, "BACKGROUND", GAME.plaque)
  dk.track:SetTexCoord(0.09375, 0.90625, 0.21875, 0.765625)
  dk.track:SetPoint("TOPLEFT", dk, "TOPLEFT", -4, 3)
  dk.track:SetPoint("BOTTOMRIGHT", dk, "BOTTOMRIGHT", 4, -3)
  dk.pulseEdges = addBorderEdges(dk, "OVERLAY", 2, 2)
  setBorderColor(dk.pulseEdges, 1.0, 0.84, 0.24, 0)
  dk.glow = Wz.tex(dk, "ARTWORK", GAME.glow)
  try(dk.glow.SetBlendMode, dk.glow, "ADD")
  dk.glow:SetPoint("TOPLEFT", dk, "TOPLEFT", 1, -1)
  dk.glow:SetPoint("BOTTOMRIGHT", dk, "BOTTOMRIGHT", -1, 1)
  dk.glow:SetAlpha(0)
  dk.fill = Wz.tex(dk, "ARTWORK", GAME.white, -1)
  dk.fill:SetVertexColor(1, 0.75, 0.25, 0.26)
  dk.fill:SetAllPoints(dk.glow)
  dk.fill:SetAlpha(0)
  dk.text = Wz.text(dk, 12, "OVERLAY")
  dk.text:SetPoint("CENTER", dk, "CENTER", 0, 0)
  try(dk.text.SetShadowColor, dk.text, 0, 0, 0, 1)
  try(dk.text.SetShadowOffset, dk.text, 1, -1)
  try(dk.SetFontString, dk, dk.text)
  dk:SetScript("OnEnter", function(self)
    self.hover = true
    if not self.disabled then
      playUi("hover")
      self.glow:SetAlpha(Sw.capturing == self and 1 or 0.55)
    end
    local tt = GameTooltip
    if tt then
      try(tt.SetOwner, tt, self, "ANCHOR_LEFT")
      try(tt.SetText, tt, "Direct Keybind")
      if inCombat() then
        try(tt.AddLine, tt, "Out of combat only.", 1, 0.45, 0.35, true)
      else
        try(tt.AddLine, tt, "Click then press any key (Shift/Ctrl/Alt or Mouse 4/5) to cast & speak from one key. Right-click to clear; Escape cancels.", 1, 0.82, 0, true)
      end
      try(tt.Show, tt)
    end
  end)
  dk:SetScript("OnLeave", function(self)
    self.hover = false
    self.glow:SetAlpha(Sw.capturing == self and 1 or 0)
    hideTooltip()
  end)
  dk:SetScript("OnMouseDown", directMouseDown)
  dk:SetScript("OnClick", function(self, mouse)
    if self.disabled or inCombat() then
      Sw.setStatus("Out of combat only: keybinds cannot change in combat.")
      return
    end
    if mouse == "RightButton" then
      Sw.stopDirectCapture()
      local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
      if target then
        local ok, msg = Sw.clearDirectKey(target)
        Sw.setStatus(msg)
        playUi("click")
        Sw.drawInspector()
      end
      return
    end
    playUi("click")
    Sw.startDirectCapture()
  end)
  u.directKeyBtn = dk

  u.clearKeyBtn = makeStoneButton(rightCard, 86, 28, "Clear", function()
    Sw.stopDirectCapture()
    local target = Sw.selectedItem and Sw.inspectTarget(Sw.selectedItem)
    if target then
      local ok, msg = Sw.clearDirectKey(target)
      Sw.setStatus(msg)
      playUi("click")
      Sw.drawInspector()
    end
  end, 11)
  u.clearKeyBtn:SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, -356)
  bindLeftTip(u.clearKeyBtn, "Clear Direct Keybind", "Removes the direct keybind on this RP macro.")

  u.combatHint = Wz.text(rightCard, 10, "OVERLAY")
  u.combatHint:SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, -390)
  u.combatHint:SetWidth(272)
  u.combatHint:SetJustifyH("LEFT")
  try(u.combatHint.SetShadowOffset, u.combatHint, 0, 0)

  -- ===================================================== 4. BOTTOM FOOTER BAR ==
  local backBtn = makeStoneButton(page, 126, 28, "< Back to Voice", function()
    Sw.stopAllCaptures()
    playUi("click")
    Wz.go("result")
  end, 12)
  own(backBtn, "TOPLEFT", 26, -558, Wz.EASE_SPREAD * 3)
  u.backBtn = backBtn

  local statusHost = newFrame("Frame", nil, page)
  statusHost:SetSize(380, 28)
  own(statusHost, "TOPLEFT", 164, -558, Wz.EASE_SPREAD * 3)
  u.statusHost = statusHost
  u.statusText = Wz.text(statusHost, 12, "OVERLAY")
  u.statusText:SetPoint("LEFT", statusHost, "LEFT", 0, 0)
  u.statusText:SetWidth(380)
  u.statusText:SetJustifyH("LEFT")
  try(u.statusText.SetWordWrap, u.statusText, false)
  u.statusText:SetTextColor(1.0, 0.90, 0.62)
  try(u.statusText.SetShadowColor, u.statusText, 0, 0, 0, 1)
  try(u.statusText.SetShadowOffset, u.statusText, 1, -1)

  -- Big glowing red Glue Hero Button "Done & Open Pie"
  local doneBtn = Wz.glueButton(page, 218, 44, "Done & Open Pie", function()
    Sw.doneAndOpenPie()
  end, true)
  doneBtn.liftBy = 3
  local origDoneEnter = doneBtn:GetScript("OnEnter")
  doneBtn:SetScript("OnEnter", function(self)
    playUi("hover")
    if origDoneEnter then origDoneEnter(self) end
  end)
  own(doneBtn, "TOPLEFT", 556, -550, Wz.EASE_SPREAD * 3)
  u.doneBtn = doneBtn

  return u
end

-- -------------------------------------------------------------- rendering --

function Sw.setStatus(msg)
  Sw.lastStatus = msg or ""
  if Sw.ui and Sw.ui.statusText then
    Sw.ui.statusText:SetText(Sw.lastStatus)
  end
end

function Sw.flashAllSlots()
  if not Sw.ui then return end
  for _, b in ipairs(Sw.ui.slots) do
    if b:IsShown() then b.flashV = 0.85 end
  end
  Wz.wake()
end

function Sw.scrollGrid(newOff)
  local maxOff = max(0, (Sw.totalGridRows or 0) - (Sw.visibleGridRows or 5))
  local clamped = max(0, min(maxOff, num(newOff, 0)))
  if clamped ~= (Sw.gridOffset or 0) then
    Sw.gridOffset = clamped
    Sw.drawGrid()
  end
end

function Sw.drawGrid()
  local u = Sw.ui
  if not u then return end
  local classItems, utilItems = Sw.collectItems()
  Sw.classItems, Sw.utilItems = classItems, utilItems

  -- Ensure a valid selection exists
  local foundSel
  for _, list in ipairs({ classItems, utilItems }) do
    for _, it in ipairs(list) do
      if it.key == Sw.selectedKey then foundSel = it break end
    end
    if foundSel then break end
  end
  if not foundSel then
    foundSel = classItems[1] or utilItems[1]
    Sw.selectedKey = foundSel and foundSel.key or nil
  end
  Sw.selectedItem = foundSel

  -- Build virtual row list (each entry is a header row or a row of up to COLS slot items)
  local vrows = {}
  local function pushSection(title, items)
    if #items == 0 then return end
    vrows[#vrows + 1] = { isHeader = true, title = title, h = 22 }
    local rowItems = {}
    for i, it in ipairs(items) do
      rowItems[#rowItems + 1] = it
      if #rowItems == Sw.COLS or i == #items then
        vrows[#vrows + 1] = { isHeader = false, items = rowItems, h = Sw.CELL_H + Sw.GAP_Y }
        rowItems = {}
      end
    end
  end
  pushSection("Class Abilities & Flyouts", classItems)
  pushSection("Professions & Utility", utilItems)

  -- Calculate how many virtual rows fit cleanly within GRID_H
  local maxOff = 0
  local totalH = 0
  for _, vr in ipairs(vrows) do totalH = totalH + vr.h end
  if totalH > Sw.GRID_H then
    local acc = 0
    for i = #vrows, 1, -1 do
      acc = acc + vrows[i].h
      if acc > Sw.GRID_H then
        maxOff = i
        break
      end
    end
  end
  Sw.totalGridRows = #vrows
  Sw.visibleGridRows = max(1, #vrows - maxOff)
  Sw.gridOffset = max(0, min(Sw.gridOffset or 0, maxOff))

  if u.gridSlider then
    Sw.drawingScroll = true
    if maxOff > 0 then
      u.gridSlider:SetMinMaxValues(0, maxOff)
      u.gridSlider:SetValue(Sw.gridOffset)
      u.gridSlider:Show()
    else
      u.gridSlider:SetMinMaxValues(0, 0)
      u.gridSlider:SetValue(0)
      u.gridSlider:Hide()
    end
    Sw.drawingScroll = false
  end

  for _, sh in ipairs(u.secHeaders) do sh:Hide() end
  for _, b in ipairs(u.slots) do b:Hide() b.item = nil end

  local y = 0
  local secUsed, slotUsed = 0, 0
  for ri = Sw.gridOffset + 1, #vrows do
    local vr = vrows[ri]
    if y + vr.h > Sw.GRID_H + 2 then break end
    if vr.isHeader then
      secUsed = secUsed + 1
      local sh = u.secHeaders[secUsed]
      if sh then
        sh:ClearAllPoints()
        sh:SetPoint("TOPLEFT", u.gridHost, "TOPLEFT", 2, -y)
        sh.text:SetText(vr.title)
        sh:Show()
      end
    else
      for ci, it in ipairs(vr.items) do
        slotUsed = slotUsed + 1
        local b = u.slots[slotUsed]
        if not b then
          b = makeGridSlot(u.gridHost, slotUsed)
          u.slots[slotUsed] = b
        end
        b.item = it
        local xPos = (ci - 1) * (Sw.CELL_W + Sw.GAP_X)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", u.gridHost, "TOPLEFT", xPos, -y)
        if b.icon:SetTexture(it.texture or (R.ICON_DIR .. R.ICON_NONE)) == false then
          b.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
        end
        local on = isItemOnPie(it)
        local sel = (it.key == Sw.selectedKey)
        b.onPie, b.selected = on, sel
        try(b.icon.SetDesaturated, b.icon, (not on) or (not it.learned))
        if not it.learned then
          b.icon:SetVertexColor(0.60, 0.60, 0.68, on and 0.82 or 0.56)
        elseif on then
          b.icon:SetVertexColor(1, 1, 1, 1)
        else
          b.icon:SetVertexColor(0.58, 0.54, 0.50, 0.72)
        end
        b.activeRim:SetAlpha(on and 0.90 or 0)
        if on then
          b.pipBg:Show()
          b.pipCheck:Show()
        else
          b.pipBg:Hide()
          b.pipCheck:Hide()
        end
        setBorderColor(b.selEdges, 1.0, 0.86, 0.24, sel and 1.0 or 0)
        if not b.hover then
          b.hoverGlow:SetAlpha(sel and 0.42 or 0)
          b.hoverPlate:SetAlpha(sel and 0.55 or 0)
        end
        b.label:SetText(shortName(it.label, 12))
        if sel then
          b.label:SetTextColor(0.54, 0.12, 0.03)
        elseif on then
          b.label:SetTextColor(0.18, 0.10, 0.03)
        else
          b.label:SetTextColor(0.46, 0.39, 0.31)
        end
        b:Show()
      end
    end
    y = y + vr.h
  end
end

function Sw.layoutInspector(showFocus)
  local u = Sw.ui
  if not u then return end
  local rc = u.rightCard
  local function placeBtn(f, pt, x, y)
    if not f then return end
    f:ClearAllPoints()
    f:SetPoint(pt, rc, pt, x, y)
  end
  if showFocus then
    if u.focusRow then u.focusRow:Show() end
    placeBtn(u.putOnBarBtn, "TOPLEFT", 14, -280)
    placeBtn(u.attachBtn, "TOPRIGHT", -14, -280)
    if u.rRule then
      u.rRule:ClearAllPoints()
      u.rRule:SetPoint("TOPLEFT", rc, "TOPLEFT", 14, -309)
      u.rRule:SetPoint("TOPRIGHT", rc, "TOPRIGHT", -14, -309)
    end
    placeBtn(u.sec2, "TOPLEFT", 14, -314)
    placeBtn(u.sec2Help, "TOPLEFT", 14, -329)
    placeBtn(u.directKeyBtn, "TOPLEFT", 14, -357)
    placeBtn(u.clearKeyBtn, "TOPRIGHT", -14, -357)
    placeBtn(u.combatHint, "TOPLEFT", 14, -390)
  else
    if u.focusRow then u.focusRow:Hide() end
    placeBtn(u.putOnBarBtn, "TOPLEFT", 14, -258)
    placeBtn(u.attachBtn, "TOPRIGHT", -14, -258)
    if u.rRule then
      u.rRule:ClearAllPoints()
      u.rRule:SetPoint("TOPLEFT", rc, "TOPLEFT", 14, -292)
      u.rRule:SetPoint("TOPRIGHT", rc, "TOPRIGHT", -14, -292)
    end
    placeBtn(u.sec2, "TOPLEFT", 14, -300)
    placeBtn(u.sec2Help, "TOPLEFT", 14, -316)
    placeBtn(u.directKeyBtn, "TOPLEFT", 14, -348)
    placeBtn(u.clearKeyBtn, "TOPRIGHT", -14, -348)
    placeBtn(u.combatHint, "TOPLEFT", 14, -384)
  end
end

function Sw.drawFocusRow(showFocus, combat)
  local u = Sw.ui
  if not (u and u.focusRow and u.focusKeyBtn) then return end
  local fkBtn = u.focusKeyBtn
  if not showFocus then
    if Sw.capturing == fkBtn then
      Sw.capturing = nil
      Sw.capturePulse = 0
      fkBtn:SetScript("OnKeyDown", nil)
      try(fkBtn.EnableKeyboard, fkBtn, false)
    end
    Sw.layoutInspector(false)
    return
  end
  Sw.layoutInspector(true)
  local fk = Sw.focusKey()
  local waiting = (Sw.capturing == fkBtn)
  local function setFkLabel(txt)
    fkBtn:SetText(txt)
    fkBtn.label:SetText(txt)
  end
  fkBtn.isDisabled = combat and true or false
  if combat then try(fkBtn.Disable, fkBtn) else try(fkBtn.Enable, fkBtn) end
  if waiting then
    fkBtn.isActive = true
    fkBtn.isPill = false
    setBorderColor(fkBtn.pulseEdges, 1.0, 0.84, 0.26, 0.95)
    if fk then
      u.focusLabel:Hide()
      u.focusRow.bg:SetVertexColor(0.36, 0.24, 0.08, 0.24)
      setBorderColor(u.focusRow.edges, 1.0, 0.84, 0.26, 0.95)
      fkBtn:ClearAllPoints()
      fkBtn:SetSize(272, 22)
      fkBtn:SetPoint("CENTER", u.focusRow, "CENTER", 0, 0)
    else
      u.focusLabel:Show()
      u.focusLabel:SetText("No Focus key set")
      u.focusRow.bg:SetVertexColor(0.72, 0.44, 0.08, 0.22)
      setBorderColor(u.focusRow.edges, 1.0, 0.84, 0.26, 0.95)
      fkBtn:ClearAllPoints()
      fkBtn:SetSize(94, 18)
      fkBtn:SetPoint("RIGHT", u.focusRow, "RIGHT", -3, 0)
    end
    setFkLabel("Press key...")
  elseif fk then
    u.focusLabel:Hide()
    u.focusRow.bg:SetVertexColor(0.08, 0.28, 0.12, 0)
    setBorderColor(u.focusRow.edges, 0.28, 0.56, 0.26, 0)
    fkBtn:ClearAllPoints()
    fkBtn:SetSize(272, 20)
    fkBtn:SetPoint("CENTER", u.focusRow, "CENTER", 0, 0)
    fkBtn.isActive = false
    fkBtn.isPill = not combat
    setBorderColor(fkBtn.pulseEdges, 1.0, 0.84, 0.26, 0)
    setFkLabel("Focus Key: " .. str(keyLabel(fk)))
  else
    u.focusLabel:Show()
    u.focusLabel:SetText("No Focus key set")
    u.focusLabel:SetTextColor(combat and 0.48 or 0.52, combat and 0.38 or 0.20, combat and 0.28 or 0.02)
    u.focusRow.bg:SetVertexColor(0.72, 0.44, 0.08, combat and 0.10 or 0.18)
    setBorderColor(u.focusRow.edges, 0.76, 0.48, 0.12, combat and 0.45 or 0.85)
    fkBtn:ClearAllPoints()
    fkBtn:SetSize(94, 18)
    fkBtn:SetPoint("RIGHT", u.focusRow, "RIGHT", -3, 0)
    fkBtn.isActive = false
    fkBtn.isPill = false
    setBorderColor(fkBtn.pulseEdges, 1.0, 0.84, 0.26, 0)
    setFkLabel(combat and "Out of combat" or "Set Focus")
  end
  fkBtn.paint()
end

function Sw.drawInspector(forceCombat)
  local u = Sw.ui
  if not u then return end
  local item = Sw.selectedItem
  local combat = forceCombat == true or (forceCombat ~= false and inCombat())
  local A = ns.rpActions

  if not item then
    u.insName:SetText("Select an ability")
    u.insSub:SetText("")
    u.sampleCap:SetText("Voice preview:")
    u.sampleText:SetText("Click any spell or profession on the left to configure it.")
    u.previewText:SetText("")
    u.byteCounter:SetText("0 / 255")
    Sw.drawFocusRow(false, combat)
    u.putOnBarBtn.setDisabledState(true)
    u.attachBtn.setDisabledState(true)
    u.clearKeyBtn.setDisabledState(true)
    return
  end

  if u.insIcon:SetTexture(item.texture or (R.ICON_DIR .. R.ICON_NONE)) == false then
    u.insIcon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
  end
  u.insName:SetText(item.label)

  local onPie = isItemOnPie(item)
  u.insPieToggle.isActive = onPie
  u.insPieToggle.label:SetText(onPie and "On Pie" or "Off Pie")
  u.insPieToggle.paint()

  local voiceObj = V.voice(Wz.voice or rp.who().voice) or V.voice(V.DEFAULT)
  u.sampleCap:SetText("In your voice (" .. str(voiceObj and voiceObj.name or "Voice") .. "):")
  u.sampleText:SetText(str(Sw.sampleFor(item)))

  local target = Sw.inspectTarget(item)
  if item.isSets then
    u.insSub:SetText("Gear Sets (" .. tostring(#(item.sets or {})) .. ")")
    local firstSet = item.sets and item.sets[1]
    local mbody = firstSet and ns.rpPieSets and ns.rpPieSets.macroFor(firstSet) or "/equipset ..."
    u.previewText:SetText(mbody)
    u.byteCounter:SetText(tostring(#mbody) .. " / 255")
    u.byteCounter:SetTextColor(0.12, 0.44, 0.14)
    u.cbNoChannel.setChecked(false)
    u.cbStop.setChecked(false)
    u.cbAltFocus.setChecked(false)
    u.cbTrinket1.setChecked(false)
    u.cbTrinket2.setChecked(false)
    u.cbRacial.setChecked(false)
    u.cbNoChannel:Hide()
    u.cbStop:Hide()
    u.cbAltFocus:Hide()
    u.cbTrinket1:Hide()
    u.cbTrinket2:Hide()
    u.cbRacial:Hide()
    Sw.drawFocusRow(false, combat)
    u.putOnBarBtn.setDisabledState(true)
    u.attachBtn.setDisabledState(true)
    u.directKeyBtn.disabled = true
    u.directKeyBtn.text:SetText("Pie Flick")
    u.directKeyBtn.text:SetTextColor(0.62, 0.56, 0.46)
    u.clearKeyBtn.setDisabledState(true)
    u.combatHint:SetText("Gear Sets swap right from your RP Pie.")
    u.combatHint:SetTextColor(0.36, 0.24, 0.10)
    return
  end

  u.cbNoChannel:Show()
  u.cbStop:Show()
  u.cbAltFocus:Show()
  u.cbTrinket1:Show()
  u.cbTrinket2:Show()

  local racial = A and A.burstRacial and A.burstRacial() or nil
  if racial then
    u.cbRacial.label:SetText("+ " .. racial)
    u.cbRacial.setDisabledState(false)
    u.cbRacial:Show()
  else
    u.cbRacial.label:SetText("+ Racial")
    u.cbRacial.setChecked(false)
    u.cbRacial.setDisabledState(true)
    u.cbRacial:Hide()
  end

  if item.spells and target then
    u.insSub:SetText("Macro: " .. str(target.label) .. " (click to cycle)")
  elseif target and target.key then
    u.insSub:SetText("/rp " .. str(target.key))
  else
    u.insSub:SetText("")
  end

  local opts = (A and target and target.key) and A.getMacroOpts(target.key) or {
    nochannel = false, stopcasting = false, altFocus = false,
    trinket1 = false, trinket2 = false, racial = false,
  }
  u.cbNoChannel.setChecked(opts.nochannel)
  u.cbStop.setChecked(opts.stopcasting)
  u.cbAltFocus.setChecked(opts.altFocus)
  u.cbTrinket1.setChecked(opts.trinket1)
  u.cbTrinket2.setChecked(opts.trinket2)
  u.cbRacial.setChecked(racial ~= nil and opts.racial or false)

  local stats = (A and target) and A.macroStats(target, opts) or { body = "", len = 0, over = false }
  u.previewText:SetText(stats.body ~= "" and stats.body or "(no macro lines)")
  u.byteCounter:SetText(tostring(stats.len) .. " / " .. tostring(A and A.MACRO_LIMIT or 255))
  if stats.over then
    u.byteCounter:SetTextColor(0.74, 0.10, 0.10)
  else
    u.byteCounter:SetTextColor(0.10, 0.44, 0.12)
  end

  local needsFocus = (A and type(A.usesFocus) == "function") and A.usesFocus(opts, stats.body)
    or (opts.altFocus == true)
    or (type(stats.body) == "string" and string.lower(stats.body):find("@focus", 1, true) ~= nil)
  Sw.drawFocusRow(needsFocus, combat)

  u.putOnBarBtn.setDisabledState(combat or stats.over or not target)
  u.attachBtn.setDisabledState(combat or not target)

  local dk = u.directKeyBtn
  local boundKey = target and Sw.directKeyFor(target) or nil
  local waiting = (Sw.capturing == dk)
  local function setDkLabel(txt)
    dk:SetText(txt)
    dk.text:SetText(txt)
  end
  dk.disabled = combat or not target
  if waiting then
    setDkLabel("Press a key...")
    dk.text:SetTextColor(1, 0.96, 0.72)
    dk.glow:SetAlpha(1)
    dk.fill:SetAlpha(1)
    setBorderColor(dk.pulseEdges, 1.0, 0.84, 0.26, 0.95)
  elseif combat then
    setDkLabel(boundKey and str(keyLabel(boundKey)) or "Out of combat")
    dk.text:SetTextColor(0.56, 0.50, 0.44)
    dk.glow:SetAlpha(0)
    dk.fill:SetAlpha(0)
    setBorderColor(dk.pulseEdges, 1.0, 0.84, 0.26, 0)
  elseif boundKey then
    setDkLabel(str(keyLabel(boundKey)))
    dk.text:SetTextColor(1, 1, 1)
    dk.glow:SetAlpha(dk.hover and 0.55 or 0)
    dk.fill:SetAlpha(0)
    setBorderColor(dk.pulseEdges, 1.0, 0.84, 0.26, 0)
  else
    setDkLabel("Not set")
    dk.text:SetTextColor(0.72, 0.64, 0.48)
    dk.glow:SetAlpha(dk.hover and 0.55 or 0)
    dk.fill:SetAlpha(0)
    setBorderColor(dk.pulseEdges, 1.0, 0.84, 0.26, 0)
  end

  u.clearKeyBtn.setDisabledState(combat or not boundKey)

  if combat then
    u.combatHint:SetText("Out of combat only: macro & keybind edits unlock after combat.")
    u.combatHint:SetTextColor(0.66, 0.12, 0.08)
  else
    u.combatHint:SetText("Right-click key to clear  |  Escape cancels capture")
    u.combatHint:SetTextColor(0.38, 0.24, 0.10)
  end
end

function Sw.refresh(forceCombat)
  local u = Sw.ui
  if not u then return end
  local n = Sw.countPieSlices()
  u.sliceCountText:SetText("Test Pie (" .. tostring(n) .. ")")
  if u.testPieBtn then
    u.testPieBtn.isActive = Sw.testPieOn and true or false
    u.testPieBtn.paint()
  end
  for k, pb in pairs(u.presetBtns) do
    pb.isActive = (Sw.activePreset == k)
    pb.paint()
  end
  if u.unlearnedCheck then u.unlearnedCheck.setChecked(Sw.showUnlearned) end
  if u.pieKeyBtn and ns.rpPie and type(ns.rpPie.drawSpot) == "function" then
    ns.rpPie.drawSpot(u.pieKeyBtn)
  end
  Sw.drawGrid()
  Sw.drawInspector(forceCombat)
  if Sw.testPieOn then
    Sw.refreshTestPie(true)
  end
end

-- ----------------------------------------------------- live test pie preview --

local function clamp01(u) return u < 0 and 0 or (u > 1 and 1 or u) end

local function testPieItemsFor(sit)
  if type(sit) ~= "table" then return nil end
  local G = ns.rpPieRing
  if G and type(G.kindOf) == "function" then
    local k = G.kindOf(sit)
    if k and type(k.items) == "function" then
      local ok, items = pcall(k.items, sit)
      if ok and type(items) == "table" and #items > 0 then return items end
    end
  end
  if type(sit.flyout) == "table" and #sit.flyout > 0 then
    local out = {}
    for _, opt in ipairs(sit.flyout) do
      out[#out + 1] = { label = opt.label, icon = opt.icon and (R.ICON_DIR .. opt.icon) or R.iconOf(opt), opt = opt }
    end
    return out
  end
  return nil
end

function Sw.makeTestPie()
  if Sw.testPie ~= nil then return Sw.testPie or nil end
  local W = ns.rpWheel
  if not W then return nil end
  local f = newFrame("Frame", "FantasyForceRpTestPie", UIParent)
  Sw.testPie = f or false
  if not f then return nil end
  try(f.SetFrameStrata, f, "HIGH")
  try(f.SetFrameLevel, f, 25)
  f:SetSize(240, 240)
  f.radius = 120
  f.slices = {}
  f.list = {}
  f.subButtons = {}

  f.backing = f:CreateTexture(nil, "BACKGROUND")
  f.backing:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.backing:SetTexture(W.DISC_TEX)
  try(f.backing.SetVertexColor, f.backing, 0, 0, 0, 1)
  f.backing:SetAlpha(0.62)

  f.hubDisc = f:CreateTexture(nil, "BORDER")
  f.hubDisc:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.hubDisc:SetTexture(W.DISC_TEX)
  try(f.hubDisc.SetVertexColor, f.hubDisc, 0, 0, 0, 1)
  f.hubDisc:SetSize(W.DEAD * 2, W.DEAD * 2)
  f.hubDisc:SetAlpha(W.HUB_DARK or 0.6)

  f.hub = f:CreateTexture(nil, "ARTWORK")
  f.hub:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.hub:SetTexture(W.RING_TEX)
  f.hub:SetSize(W.DEAD * 2, W.DEAD * 2)

  -- Top gold-rimmed dark obsidian header pill
  local titlePill = newFrame("Frame", nil, f)
  titlePill:SetSize(166, 22)
  titlePill:SetPoint("BOTTOM", f, "TOP", 0, 6)
  titlePill.bg = Wz.tex(titlePill, "BACKGROUND", GAME.white)
  titlePill.bg:SetAllPoints()
  titlePill.bg:SetVertexColor(0.08, 0.06, 0.04, 0.94)
  titlePill.edges = addBorderEdges(titlePill, "BORDER", 1, 1)
  setBorderColor(titlePill.edges, 0.86, 0.70, 0.30, 0.95)
  f.titleText = Wz.text(titlePill, 11, "OVERLAY")
  f.titleText:SetPoint("CENTER", titlePill, "CENTER", 0, 0)
  f.titleText:SetTextColor(1, 0.90, 0.56)
  try(f.titleText.SetShadowColor, f.titleText, 0, 0, 0, 1)
  try(f.titleText.SetShadowOffset, f.titleText, 1, -1)
  f.titleText:SetText("Live Pie Preview")
  f.titlePill = titlePill

  -- Bottom gold-rimmed hover readout pill
  local readoutPill = newFrame("Frame", nil, f)
  readoutPill:SetSize(176, 22)
  readoutPill:SetPoint("TOP", f, "BOTTOM", 0, -6)
  readoutPill.bg = Wz.tex(readoutPill, "BACKGROUND", GAME.white)
  readoutPill.bg:SetAllPoints()
  readoutPill.bg:SetVertexColor(0.08, 0.06, 0.04, 0.94)
  readoutPill.edges = addBorderEdges(readoutPill, "BORDER", 1, 1)
  setBorderColor(readoutPill.edges, 0.76, 0.60, 0.26, 0.90)
  f.readoutText = Wz.text(readoutPill, 11, "OVERLAY")
  f.readoutText:SetPoint("CENTER", readoutPill, "CENTER", 0, 0)
  f.readoutText:SetTextColor(0.95, 0.88, 0.68)
  try(f.readoutText.SetShadowColor, f.readoutText, 0, 0, 0, 1)
  try(f.readoutText.SetShadowOffset, f.readoutText, 1, -1)
  f.readoutText:SetText("Hover slices to test feel")
  f.readoutPill = readoutPill

  -- Sub-ring flyout preview bubble (non-interactive overlay shown when hovering a flyout slice)
  local sub = newFrame("Frame", nil, f)
  try(sub.SetFrameLevel, sub, 42)
  sub:EnableMouse(false)
  sub:SetSize(110, 110)
  sub.bg = sub:CreateTexture(nil, "BACKGROUND")
  sub.bg:SetAllPoints()
  sub.bg:SetTexture((ns.rpPieRing and ns.rpPieRing.B_TEX) or W.DISC_TEX)
  sub.bg:SetAlpha(0.94)
  sub.title = Wz.text(sub, 9, "OVERLAY")
  sub.title:SetPoint("CENTER", sub, "CENTER", 0, 0)
  sub.title:SetTextColor(1, 0.90, 0.56)
  try(sub.title.SetShadowColor, sub.title, 0, 0, 0, 1)
  try(sub.title.SetShadowOffset, sub.title, 1, -1)
  sub:Hide()
  f.subFrame = sub

  f:Hide()
  if Wz.frame and type(Wz.frame.HookScript) == "function" then
    pcall(Wz.frame.HookScript, Wz.frame, "OnDragStop", function()
      if Sw.testPieOn then Sw.placeTestPie() end
    end)
  end
  return f
end

function Sw.hideTestSub()
  local f = Sw.testPie
  if not f or not f.subFrame then return end
  f.subOwner = nil
  f.subFrame:Hide()
end

function Sw.showTestSub(b)
  local f = Sw.testPie
  local W = ns.rpWheel
  if not (f and f.subFrame and W and b and b.sit) then return end
  local items = testPieItemsFor(b.sit)
  if not items or #items == 0 then
    Sw.hideTestSub()
    return
  end
  local sub = f.subFrame
  f.subOwner = b
  local count = min(#items, 8)
  local btnSz = 26
  local ringR = max(30, floor(count * (btnSz + 5) / (2 * pi) + 0.5))
  local bubR = ringR + btnSz / 2 + 10
  sub:SetSize(bubR * 2, bubR * 2)
  sub.title:SetText(shortName(b.sit.label or "", 10))

  for i = 1, count do
    local sb = f.subButtons[i]
    if not sb then
      sb = newFrame("Frame", nil, sub)
      sb:EnableMouse(false)
      W.roundButton(sb, R.ICON_DIR .. R.ICON_NONE, W.ICON_FRAC, W.CROP)
      f.subButtons[i] = sb
    end
    local it = items[i]
    local tex = it.icon or it.texture or (it.opt and R.iconOf(it.opt)) or (it.sit and R.iconOf(it.sit)) or (R.ICON_DIR .. R.ICON_NONE)
    if sb.icon:SetTexture(tex) == false then sb.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
    local ang = (i - 1) * (2 * pi / count)
    sb:ClearAllPoints()
    sb:SetPoint("CENTER", sub, "CENTER", sin(ang) * ringR, cos(ang) * ringR)
    W.sizeRound(sb, btnSz, 0)
    sb:Show()
  end
  for i = count + 1, #f.subButtons do
    f.subButtons[i]:Hide()
  end

  -- Position sub-bubble cleanly clear of the Test Pie ring, Wz.frame, and UIParent edges
  local sw = num(try(UIParent.GetWidth, UIParent), 1440)
  local sh = num(try(UIParent.GetHeight, UIParent), 870)
  local fcx, fcy = f:GetCenter()
  fcx, fcy = num(fcx, sw / 2), num(fcy, sh / 2)
  local sx, sy = (b.curX or b.toX or 0), (b.curY or b.toY or 0)
  local sd = sqrt(sx * sx + sy * sy)
  local outAng = sd > 0.01 and atan2(sx, sy) or 0
  local clearDist = max(num(f.radius, 110) + bubR - 8, sd + W.BTN * 0.55 + bubR + 4)
  local wl, wb, ww, wh
  if Wz.frame and Wz.frame:IsShown() then wl, wb, ww, wh = Wz.frame:GetRect() end
  local function fits(gx, gy)
    if gx - bubR < 6 or gx + bubR > sw - 6 or gy - bubR < 6 or gy + bubR > sh - 6 then return false end
    if wl and ww and wb and wh then
      if gx + bubR > wl - 4 and gx - bubR < wl + ww + 4 and gy + bubR > wb - 4 and gy - bubR < wb + wh + 4 then
        return false
      end
    end
    return true
  end
  local bestGx, bestGy
  for step = 0, 12 do
    local signs = step == 0 and { 0 } or { step, -step }
    for _, sg in ipairs(signs) do
      local ang = outAng + sg * (pi / 12)
      local tx = fcx + sin(ang) * clearDist
      local ty = fcy + cos(ang) * clearDist
      if fits(tx, ty) then
        bestGx, bestGy = tx, ty
        break
      end
    end
    if bestGx then break end
  end
  if not bestGx then
    bestGx = max(bubR + 6, min(sw - bubR - 6, fcx + sin(outAng) * clearDist))
    bestGy = max(bubR + 6, min(sh - bubR - 6, fcy + cos(outAng) * clearDist))
  end
  sub:ClearAllPoints()
  sub:SetPoint("CENTER", f, "CENTER", floor(bestGx - fcx + 0.5), floor(bestGy - fcy + 0.5))
  sub:Show()
end

local function makeTestSlice(f, idx)
  local W = ns.rpWheel
  local b = f.slices[idx]
  if b then return b end
  b = newFrame("Button", nil, f)
  if not b then return nil end
  W.roundButton(b, R.ICON_DIR .. R.ICON_NONE, W.ICON_FRAC, W.CROP)
  W.addCount(b)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  try(b.SetHitRectInsets, b, -4, -4, -4, -4)
  b.p, b.h = 0, 0
  b.curX, b.curY, b.toX, b.toY = 0, 0, 0, 0
  b.hover = false
  b.pressed = false

  b:SetScript("OnEnter", function(self)
    if not self.sit then return end
    self.hover = true
    try(self.SetFrameLevel, self, num(try(f.GetFrameLevel, f), 25) + 10)
    playUi("hover")
    local items = testPieItemsFor(self.sit)
    if items and #items > 0 then
      f.readoutText:SetText(str(self.sit.label) .. " (" .. tostring(#items) .. ")")
      f.readoutText:SetTextColor(1, 0.94, 0.68)
      Sw.showTestSub(self)
    else
      f.readoutText:SetText(str(self.sit.label))
      f.readoutText:SetTextColor(1, 0.94, 0.68)
      Sw.hideTestSub()
    end
    Wz.wake()
  end)
  b:SetScript("OnLeave", function(self)
    self.hover = false
    try(self.SetFrameLevel, self, num(try(f.GetFrameLevel, f), 25) + 2)
    if f.subOwner == self then Sw.hideTestSub() end
    f.readoutText:SetText("Hover slices to test feel")
    f.readoutText:SetTextColor(0.95, 0.88, 0.68)
    Wz.wake()
  end)
  b:SetScript("OnMouseDown", function(self)
    self.pressed = true
    Wz.wake()
  end)
  b:SetScript("OnMouseUp", function(self)
    self.pressed = false
    Wz.wake()
  end)
  b:SetScript("OnClick", function(self)
    if not self.sit then return end
    playUi("click")
    local matchKey = self.sit.sets and "sets" or self.sit.key
    if matchKey then
      for _, list in ipairs({ Sw.classItems or {}, Sw.utilItems or {} }) do
        for _, it in ipairs(list) do
          if it.key == matchKey then
            Sw.selectedKey = it.key
            Sw.refresh()
            Sw.setStatus("Previewing " .. str(self.sit.label) .. " on Pie.")
            return
          end
        end
      end
    end
    Sw.setStatus("Previewing " .. str(self.sit.label) .. " on Pie (no chat sent in Test Pie).")
  end)

  b:Hide()
  f.slices[idx] = b
  return b
end

function Sw.placeTestPie()
  local f = Sw.testPie
  if not f then return end
  local sw = num(try(UIParent.GetWidth, UIParent), 1440)
  local sh = num(try(UIParent.GetHeight, UIParent), 870)
  local r = num(f.radius, 120)
  local marginX, marginY = 8, 36
  local cx, cy = sw / 2, sh / 2
  if Wz.frame and Wz.frame:IsShown() then
    local wl, wb, ww, wh = Wz.frame:GetRect()
    if wl and wb and ww and wh then
      cy = wb + wh / 2
      local rightCx = wl + ww + 16 + r
      local leftCx = wl - 16 - r
      if rightCx + r + marginX <= sw then
        cx = rightCx
      elseif leftCx - r - marginX >= 0 then
        cx = leftCx
      else
        cx = max(r + marginX, min(sw - r - marginX, rightCx))
      end
    end
  end
  cx = max(r + marginX, min(sw - r - marginX, cx))
  cy = max(r + marginY, min(sh - r - marginY, cy))
  f:ClearAllPoints()
  f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", floor(cx + 0.5), floor(cy + 0.5))
end

local function drawTestSlice(f, b)
  local W = ns.rpWheel
  if not W then return end
  local p = clamp01(b.p or 0)
  if p <= 0 then
    if b:IsShown() then b:Hide() end
    return
  end
  if not b:IsShown() then b:Show() end
  local d = W.outBack(p)
  local s = W.BTN * (0.35 + 0.65 * W.outCubic(p)) * (1 + (W.HOVER - 1) * W.smooth(b.h or 0))
  b:ClearAllPoints()
  b:SetPoint("CENTER", f, "CENTER", (b.curX or 0) * d, (b.curY or 0) * d)
  W.sizeRound(b, s, b.h or 0)
  b:SetAlpha(W.outCubic(clamp01(p * 1.6)))
end

function Sw.refreshTestPie(animate)
  local f = Sw.makeTestPie()
  local W = ns.rpWheel
  if not (f and W) then return end
  local prevByKey = {}
  for i = 1, #(f.list or {}) do
    local ob = f.slices[i]
    if ob and ob.sit and ob:IsShown() then
      local k = ob.sit.sets and "sets" or (ob.sit.talk and "talk" or ob.sit.key)
      if k then prevByKey[k] = { x = ob.curX, y = ob.curY, p = ob.p } end
    end
  end

  local list = W.items(true)
  f.list = list
  local spots = W.layout(#list, 1e4, 1e4, 2e4, 2e4)
  local far = 0
  Sw.hideTestSub()

  for i, s in ipairs(list) do
    local b = makeTestSlice(f, i)
    if not b then break end
    local sp = spots[i] or { x = 0, y = 0 }
    local k = s.sets and "sets" or (s.talk and "talk" or s.key)
    local prev = animate and k and prevByKey[k] or nil
    b.sit = s
    b.toX, b.toY = sp.x, sp.y
    if prev then
      b.curX, b.curY, b.p = prev.x, prev.y, prev.p
    else
      b.curX, b.curY = sp.x, sp.y
      b.p = animate and 0.01 or 1
    end
    b.hover, b.pressed = false, false
    if b.icon:SetTexture(s.texture or R.iconOf(s)) == false then
      b.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
    end
    local crop = s.crop or W.CROP
    if b.crop ~= crop then
      b.crop = crop
      try(b.icon.SetTexCoord, b.icon, crop, 1 - crop, crop, 1 - crop)
    end
    W.setCount(b, s)
    try(b.SetFrameLevel, b, num(try(f.GetFrameLevel, f), 25) + 2)
    drawTestSlice(f, b)
    far = max(far, sqrt(sp.x * sp.x + sp.y * sp.y))
  end

  for i = #list + 1, #f.slices do
    local b = f.slices[i]
    b.sit, b.p, b.h, b.hover = nil, 0, 0, false
    W.setCount(b, nil)
    b:Hide()
  end

  f.radius = max(92, floor(far + W.BTN * W.HOVER / 2 + 18 + 0.5))
  f:SetSize(f.radius * 2, f.radius * 2)
  f.backing:SetSize(f.radius * 2, f.radius * 2)
  f.titleText:SetText("Live Pie Preview (" .. tostring(#list) .. ")")
  f.readoutText:SetText("Hover slices to test feel")
  f.readoutText:SetTextColor(0.95, 0.88, 0.68)
  Sw.placeTestPie()
  Wz.wake()
end

function Sw.setTestPie(on)
  local want = on and true or false
  Sw.testPieOn = want
  local u = Sw.ui
  if u and u.testPieBtn then
    u.testPieBtn.isActive = want
    u.testPieBtn.paint()
  end
  if want then
    local f = Sw.makeTestPie()
    if f then
      Sw.refreshTestPie(true)
      f:Show()
      try(f.Raise, f)
      Wz.wake()
    end
  else
    Sw.hideTestSub()
    if Sw.testPie then Sw.testPie:Hide() end
  end
end

function Sw.toggleTestPie()
  local nextOn = not Sw.testPieOn
  Sw.testPiePref = nextOn
  Sw.setTestPie(nextOn)
  playUi("click")
  if Sw.testPieOn then
    local n = Sw.countPieSlices()
    Sw.setStatus("Live Test Pie open (" .. tostring(n) .. ") - click spells or presets to preview.")
  else
    Sw.setStatus("Live Test Pie closed.")
  end
end

function Sw.stepTestPie(dt)
  local f = Sw.testPie
  if not (Sw.testPieOn and f and f:IsShown()) then return false end
  local W = ns.rpWheel
  if not W then return false end
  local busy = false
  local posStep = min(1, dt * 14)
  for i = 1, #(f.list or {}) do
    local b = f.slices[i]
    if b and b.sit then
      local changed = false
      if (b.p or 0) < 1 then
        b.p = min(1, (b.p or 0) + dt / (W.OPEN_T or 0.18))
        changed = true
        busy = true
      end
      local dx = (b.toX or 0) - (b.curX or 0)
      local dy = (b.toY or 0) - (b.curY or 0)
      if dx * dx + dy * dy > 0.25 then
        b.curX = (b.curX or 0) + dx * posStep
        b.curY = (b.curY or 0) + dy * posStep
        changed = true
        busy = true
      elseif dx ~= 0 or dy ~= 0 then
        b.curX, b.curY = b.toX, b.toY
        changed = true
      end
      local hWant = b.hover and 1 or 0
      if (b.h or 0) < hWant then
        b.h = min(hWant, (b.h or 0) + dt / (W.HOVER_T or 0.08))
        changed = true
        busy = true
      elseif (b.h or 0) > hWant then
        b.h = max(hWant, (b.h or 0) - dt / (W.HOVER_T or 0.08))
        changed = true
        busy = true
      end
      if b.pressed ~= b._drawnPressed then
        b._drawnPressed = b.pressed
        changed = true
      end
      if changed then drawTestSlice(f, b) end
    end
  end
  return busy
end

-- Helper for tests and showcase scripts: find visible Test Pie slice button by key ("talk", "sets", or spell key).
function Sw.testSliceFor(key)
  local f = Sw.testPie
  if not (f and f:IsShown()) then return nil end
  for i = 1, #(f.list or {}) do
    local b = f.slices[i]
    if b and b:IsShown() and b.sit then
      if key == "sets" and b.sit.sets then return b end
      if key == "talk" and b.sit.talk then return b end
      if b.sit.key == key then return b end
    end
  end
  return nil
end

-- ---------------------------------------------------------- lifecycle & motion --

function Sw.show(view, fromVoice)
  local u = Sw.build(view)
  Sw.fromVoice = fromVoice and true or false
  Sw.stopAllCaptures()
  for _, f in ipairs(u.all) do f:Show() end
  if Sw.fromVoice then
    u.backBtn:Show()
    u.statusHost.easeX = 164
    u.statusText:SetWidth(380)
  else
    u.backBtn:Hide()
    u.statusHost.easeX = 28
    u.statusText:SetWidth(516)
  end
  Wz.restart(u.all)
  Sw.refresh()
  Sw.setTestPie(Sw.testPiePref ~= false)
  if not Sw.lastStatus or Sw.lastStatus == "" then
    Sw.setStatus("Click any icon to toggle your RP Pie, or bind a key on the right.")
  end
  Wz.wake()
end

function Sw.hide()
  Sw.stopAllCaptures()
  Sw.setTestPie(false)
  if not Sw.ui then return end
  for _, f in ipairs(Sw.ui.all) do f:Hide() end
end

function Sw.onClose()
  Sw.stopAllCaptures()
  Sw.setTestPie(false)
end

-- Per-frame animation while Setup screen is visible; returns false at rest (0 idle CPU!).
function Sw.step(dt)
  local u = Sw.ui
  if not u then return false end
  local busy = false
  for _, b in ipairs(u.slots) do
    if b:IsShown() then
      if b.flashV > 0 then
        b.flashV = max(0, b.flashV - dt / 0.38)
        b.flash:SetAlpha(b.flashV * 0.95)
        busy = true
      end
      if b.lift ~= b.liftTo then
        local step = dt / 0.14
        if b.lift < b.liftTo then b.lift = min(b.liftTo, b.lift + step)
        else b.lift = max(b.liftTo, b.lift - step) end
        b.box:ClearAllPoints()
        b.box:SetPoint("TOP", b, "TOP", 0, -4 + floor(b.lift * 3 + 0.5))
        busy = true
      end
    end
  end
  if Sw.capturing and Sw.capturing.pulseEdges then
    Sw.capturePulse = (Sw.capturePulse or 0) + dt * 5.2
    local a = 0.55 + 0.45 * sin(Sw.capturePulse)
    setBorderColor(Sw.capturing.pulseEdges, 1.0, 0.85, 0.25, a)
    busy = true
  end
  if Sw.stepTestPie(dt) then
    busy = true
  end
  return busy
end

-- Closes the Setup Wizard with Keep fanfare and opens the RP Pie right in view!
function Sw.doneAndOpenPie()
  Sw.stopAllCaptures()
  Sw.setTestPie(false)
  local thenDo = Wz.thenDo
  Wz.kept, Wz.thenDo = true, nil
  if type(rp.charDB().rpVoice) ~= "table" then
    rp.setVoice(Wz.voice or rp.who().voice)
  end
  playWiz("keep")
  local cx, cy
  if Wz.frame then
    cx, cy = Wz.frame:GetCenter()
    Wz.frame:Hide()
  end
  if thenDo then
    pcall(thenDo)
    return
  end
  local W = ns.rpWheel
  if W and type(W.open) == "function" then
    if not cx or not cy then
      cx = num(try(UIParent.GetWidth, UIParent), 1024) / 2
      cy = num(try(UIParent.GetHeight, UIParent), 768) / 2
    end
    pcall(W.open, { x = cx, y = cy }, false)
  end
end

-- Helper for tests and showcase scripts: find visible grid slot button by key.
function Sw.slotFor(key)
  if not Sw.ui then return nil end
  for _, b in ipairs(Sw.ui.slots) do
    if b:IsShown() and b.item and b.item.key == key then return b end
  end
  return nil
end

-- ------------------------------------------------------------------ events --

do
  local ev = newFrame("Frame")
  if ev then
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UPDATE_BINDINGS", "SPELLS_CHANGED" }) do
      pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
      if event == "PLAYER_REGEN_DISABLED" then
        Sw.stopAllCaptures()
      end
      if Wz.frame and Wz.frame:IsShown() and Wz.screen == "setup" then
        local fc
        if event == "PLAYER_REGEN_DISABLED" then fc = true
        elseif event == "PLAYER_REGEN_ENABLED" then fc = false end
        pcall(Sw.refresh, fc)
      end
    end)
  end
end
