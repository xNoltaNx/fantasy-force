-- FantasyForce RP lines, game side: /rp <situation> says a line, the bar has a button for each situation (click: a
-- random line; right-click: pick one; shift-click: to your group), and the editor changes the lines. The lines and
-- their rules are in RpLines.lua.
--
-- A line goes out exactly as written, through AccentChat's one send (never through the accent: the lines are already
-- in voice), straight from the click, key press or macro that asked for it: outside instances the game lets an addon
-- /say only from one. Every press says something: the line, or one short line on why not.
-- Commands are registered as /accent's are: our own SLASH_ names and new keys in the game's SlashCmdList, never the
-- SlashCmdList global itself.

local _, ns = ...
if type(ns) ~= "table" or not ns.RpLines or not ns.ff or not ns.ffx or not ns.AccentChat or not ns.try then return end
local R, ff, x, chat = ns.RpLines, ns.ff, ns.ffx, ns.AccentChat
local ui = ff.ui
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, pcall, pairs, ipairs, tostring, tonumber = type, pcall, pairs, ipairs, tostring, tonumber

-- ANIM_DELAY: an animation plays this long after its line (the game slows emotes sent together; DoEmote needs no
-- click, so it can wait).
local rp = { ANIM_DELAY = 0.3 }
ns.rp = rp

-- --------------------------------------------------------------- sending --

-- Your voice (your race, as /accent auto picks the accent): "troll", or "off" for a race without one.
function rp.voice()
  local name, file = try(UnitRace, "player")
  return R.voiceOf(file, name)
end

function rp.list()
  return R.situations(initDB(), rp.voice())
end

-- Why a send didn't go, in one line.
function rp.whyNot(why)
  why = str(why)
  if why:find("nil value") then return "this game won't let addons send chat, so RP lines can't go." end
  if why:find("%(%)") or why:find("SendChatMessage") then
    return "the game blocked that line (" .. why .. "): it goes from a click, a key or a macro."
  end
  return "that line didn't go: " .. why
end

-- Your group's chat: "RAID", "PARTY", or nil when you're not in one.
function rp.groupChat()
  if try(IsInRaid) then return "RAID" end
  if try(IsInGroup) then return "PARTY" end
  if num(try(GetNumRaidMembers), 0) > 0 then return "RAID" end
  if num(try(GetNumPartyMembers), 0) > 0 then return "PARTY" end
  return nil
end

-- Where a line goes: nil (where you stand), your group's chat when toGroup, or nil and why not.
function rp.where(toGroup)
  if not toGroup then return nil end
  local group = rp.groupChat()
  if not group then return nil, "shift sends to your group's chat, and you're not in a group." end
  return group
end

-- Says a line, exactly as written (never through the accent), to group (a group's chat) or where you stand, and
-- plays its animation a moment after. Nil when it went, else the line to print.
function rp.say(line, group)
  local out = R.outgoing(line, group)
  local ok, why = chat.send(out.text, out.chatType, nil, true)
  if not ok then return rp.whyNot(why) end
  if line.anim then
    local anim = line.anim
    after(rp.ANIM_DELAY, function() try(DoEmote, anim) end)
  end
  return nil
end

-- /rp <key> [n]: a random line of a situation (its shuffle bag), or its nth; toGroup: to your group's chat (shift).
-- Nil when it went, else the line to print.
function rp.send(key, n, toGroup)
  local voice = rp.voice()
  if voice == "off" then return "RP lines speak in a Horde race's voice, and your race has none." end
  local list = rp.list()
  if #list == 0 then return "no RP lines for your race yet: /rp edit to write your own." end
  local sit = R.find(list, key)
  if not sit then return "there's no /rp " .. str(key) .. ": /rp list shows them." end
  if #sit.lines == 0 then return sit.label .. " has no lines yet: /rp edit to write some." end
  if n and not sit.lines[n] then
    return sit.label .. " has " .. #sit.lines .. " lines: /rp " .. sit.key .. " 1 to " .. #sit.lines .. "."
  end
  local group, why = rp.where(toGroup)
  if why then return why end
  return rp.say(sit.lines[n] or R.next(initDB(), voice, sit), group)
end

function rp.shift() return try(IsShiftKeyDown) and true or false end

-- ---------------------------------------------------------------- the bar --
-- A small window of buttons, one per situation, in two columns: click says a random line, right-click lists them to
-- pick one, shift-click sends to your group. Off until /rp (the whole guild runs this addon); shown or not is kept per
-- character (FantasyForceCharDB.rpBar), where it sits for the account (FantasyForceDB.windows.RpBar).

rp.COLS, rp.BTN_W, rp.BTN_H, rp.GAP, rp.TOP, rp.PAD = 2, 86, 20, 2, 28, 8
rp.EDIT_ICON = "Interface\\Buttons\\UI-GuildButton-PublicNote-Up"
rp.PICK_W = 400

function rp.charDB() return chat.charDB() end

function rp.makeBar()
  if rp.bar ~= nil then return rp.bar or nil end
  local placed = type(initDB().windows) == "table" and type(initDB().windows.RpBar) == "table"
  local f = ui.makeChrome("RpBar", "RP lines", 190, 100)
  rp.bar = f or false
  if not f then return nil end
  try(f.SetFrameStrata, f, "MEDIUM") -- a bar you keep up: under windows you open
  if not placed then
    f:ClearAllPoints()
    f:SetPoint("LEFT", UIParent, "LEFT", 24, 60)
  end
  -- the X hides it for good (until /rp); the header's other button is the editor's, an icon with a tooltip
  if f.CloseButton then f.CloseButton:HookScript("OnClick", function() rp.charDB().rpBar = false end) end
  rp.editButton = ui.iconButton(f, rp.EDIT_ICON, 16, "Edit lines", "Add, change or delete lines and situations.",
    function() rp.openEditor() end)
  if rp.editButton then rp.editButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -26, -4) end
  f.page = rp.page(f)
  f.empty = f.page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", rp.PAD + 2, -rp.TOP - 2)
  f.empty:SetWidth(170)
  f.empty:SetJustifyH("LEFT")
  f.empty:SetText("No lines yet: the note at the top writes some.")
  rp.buttons = {}
  return f
end

function rp.button(i)
  local b = rp.buttons[i]
  if b then return b end
  b = ui.stockButton(rp.bar.page, rp.BTN_H)
  if not b then return nil end
  b:SetWidth(rp.BTN_W)
  try(b.RegisterForClicks, b, "LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", function(self, mouse) pcall(rp.click, self, mouse) end)
  ui.tip(b, function() return b.sit and b.sit.label end, function()
    local s = b.sit
    if not s then return nil end
    return "Click: a random line (" .. #s.lines .. "). Right-click: pick one. Shift-click: to your group.\nIn a macro: /rp "
      .. s.key
  end)
  rp.buttons[i] = b
  return b
end

-- The buttons for the situations now, the window sized round them.
function rp.drawBar()
  local f = rp.bar
  if not f then return end
  local list = rp.list()
  for i, s in ipairs(list) do
    local b = rp.button(i)
    if b then
      b.sit = s
      b.text:SetText(s.label)
      local col, row = (i - 1) % rp.COLS, math.floor((i - 1) / rp.COLS)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", f, "TOPLEFT", rp.PAD + col * (rp.BTN_W + rp.GAP), -rp.TOP - row * (rp.BTN_H + rp.GAP))
      b:Show()
    end
  end
  for i = #list + 1, #rp.buttons do rp.buttons[i]:Hide() end
  local rows = math.max(1, math.ceil(#list / rp.COLS))
  f:SetSize(rp.PAD * 2 + rp.COLS * rp.BTN_W + (rp.COLS - 1) * rp.GAP, rp.TOP + rows * (rp.BTN_H + rp.GAP) - rp.GAP + rp.PAD)
  if #list == 0 then f.empty:Show() else f.empty:Hide() end
end

-- Shows or hides the bar (and keeps the choice). Nil, or the line to print when it can't show.
function rp.showBar(on)
  if on and rp.voice() == "off" then return "RP lines speak in a Horde race's voice, and your race has none." end
  rp.charDB().rpBar = on and true or false
  local f = on and rp.makeBar() or rp.bar
  if not f then return on and "the RP lines bar can't be made here." or nil end
  if on then
    rp.drawBar()
    f:Show()
  else
    f:Hide()
    if rp.menu then rp.menu:Hide() end
  end
  return nil
end

function rp.barShown() return rp.bar and rp.bar:IsShown() and true or false end

function rp.click(b, mouse)
  if not b.sit then return end
  if mouse == "RightButton" then return rp.togglePicker(b) end
  local said = rp.send(b.sit.key, nil, rp.shift())
  if said then print_(said) end
end

-- ---------------------------------------------------------------- the picker --
-- Right-click: the situation's lines in our own menu (the tag menu's part), each as it reads in chat; a click says it.

-- A line as the list shows it: "said" in white, an emote after your name in the emote colour, its animation after.
function rp.lineLabel(line)
  local text
  if line.kind == "emote" then
    local c = type(ChatTypeInfo) == "table" and ChatTypeInfo.EMOTE
    local hex = type(c) == "table" and c.r and ui.colorCode(c.r, c.g, c.b) or "|cffff8040"
    local me = str(try(UnitName, "player"))
    text = hex .. (me ~= "" and (me .. " ") or "") .. line.text .. "|r"
  else
    text = "|cffffffff\"" .. line.text .. "\"|r"
  end
  if line.anim then text = text .. "  " .. ui.quiet(true) .. "(" .. line.anim:lower() .. ")|r" end
  return text
end

function rp.togglePicker(b)
  local sit = b.sit
  if not rp.menu then rp.menu = ui.menuFrame("FantasyForceRpMenu", "RP lines") or false end
  if not rp.menu then return end
  if ui.menuOpenFor(rp.menu, sit.key) then
    rp.menu:Hide()
    return
  end
  if #sit.lines == 0 then
    print_(sit.label .. " has no lines yet: the note at the top of the bar writes some.")
    return
  end
  local entries = {}
  for _, line in ipairs(sit.lines) do
    entries[#entries + 1] = { label = rp.lineLabel(line), wrap = true, run = function()
      local group, why = rp.where(rp.shift())
      local said = why or rp.say(line, group)
      if said then print_(said) end
    end }
  end
  if ui.openMenu(rp.menu, entries, b, sit.key, rp.PICK_W, sit.label .. ": pick a line") then
    -- beside the bar, not over its other buttons
    rp.menu:ClearAllPoints()
    rp.menu:SetPoint("TOPLEFT", rp.bar, "TOPRIGHT", 2, 0)
  end
end

-- Something changed the situations (the editor, restore): the bar and the editor show it.
function rp.changed()
  if rp.menu then rp.menu:Hide() end
  if rp.barShown() then rp.drawBar() end
  if rp.edit and rp.edit.frame:IsShown() then pcall(rp.drawEditor) end
end

-- -------------------------------------------------------------- the editor --
-- Situations on the left (New situation, Restore built-in under them); the picked one's name, its command and its
-- lines on the right, and a form under them for one line: Say or Emote, an animation, the text; Save, Delete, New line.
-- Every change is saved at once (RpLines' edits) and the bar follows.

rp.ED_W, rp.ED_H, rp.ED_ROW, rp.ED_SITS, rp.ED_LINES = 640, 432, 20, 15, 11
rp.DELETE_ICON = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

local function edRow(parent, width, onClick)
  local row = newFrame("Button", nil, parent)
  if not row then return nil end
  row:SetSize(width, rp.ED_ROW)
  ui.lookRow(row)
  row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.label:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.label:SetJustifyH("LEFT")
  try(row.label.SetWordWrap, row.label, false)
  row.text = row.label
  row.right = ui.quietText(row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  row.right:SetPoint("RIGHT", row, "RIGHT", -6, 0)
  row.right:SetJustifyH("RIGHT")
  row:SetScript("OnClick", function(self) pcall(onClick, self) end)
  try(row.EnableMouseWheel, row, true)
  return row
end

local function label(p, text, x, y)
  local l = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  l:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
  l:SetText(text)
  return l
end

-- What's in a window made by ui.makeChrome goes on a page above it, which the game draws the template's inset under
-- (as the Chronicle's): the window's own textures would lie under the inset's.
function rp.page(win)
  local pg = newFrame("Frame", nil, win)
  if not pg then return win end
  pg:SetAllPoints(win)
  try(pg.SetFrameLevel, pg, num(try(win.GetFrameLevel, win), 1) + 2)
  return pg
end

function rp.makeEditor()
  if rp.edit ~= nil then return rp.edit or nil end
  local win = ui.makeChrome("RpEdit", "RP lines", rp.ED_W, rp.ED_H)
  rp.edit = win and { frame = win, sitRows = {}, lineRows = {}, sitOffset = 0, lineOffset = 0 } or false
  if not win then return nil end
  local p = rp.edit
  local L = ui.LOOK
  ui.closeOnEscape(win)
  local f = rp.page(win)
  -- the situations
  local listH = rp.ED_SITS * rp.ED_ROW
  ui.area(f, L.side, 8, -28, 164, -30 - listH)
  for i = 1, rp.ED_SITS do
    local r = edRow(f, 152, function(self)
      if not self.sit then return end
      p.key, p.lineOffset = self.sit.key, 0
      rp.formFor(nil)
      rp.drawEditor()
    end)
    if r then
      r:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -29 - (i - 1) * rp.ED_ROW)
      r:SetScript("OnMouseWheel", function(_, d) p.sitOffset = math.max(0, p.sitOffset - d) rp.drawEditor() end)
      p.sitRows[i] = r
    end
  end
  p.newSit = ui.button(f, 8, -36 - listH, 156, "New situation", function()
    local sit, why = R.addSituation(initDB(), rp.voice(), "New")
    if not sit then return rp.status(why) end
    p.key, p.lineOffset = sit.key, 0
    rp.formFor(nil)
    rp.changed()
    try(p.name.SetFocus, p.name)
    try(p.name.HighlightText, p.name)
  end, "A situation of your own, with a button on the bar and its own /rp command.")
  p.restore = ui.button(f, 8, -62 - listH, 156, "Restore built-in", function()
    ui.confirm("Put back the built-in lines? Your own lines and situations go.", function()
      R.restore(initDB(), rp.voice())
      p.key = nil
      rp.formFor(nil)
      rp.changed()
    end)
  end, "Back to the lines the addon came with.")

  -- the picked situation
  local X = 176
  ui.area(f, L.detail, X - 2, -28, rp.ED_W - 8, -54) -- the answer's warm card: the name row, and the form below
  label(f, "Name", X + 4, -34)
  p.name = ui.inputBox(f, X + 40, -30, 150, 24, "The button's word on the bar.", "Name")
  local function rename()
    if not p.key then return end
    local ok, why = R.renameSituation(initDB(), rp.voice(), p.key, str(p.name:GetText()))
    if not ok then rp.status(why) end
    rp.changed()
  end
  p.name:SetScript("OnEnterPressed", function(self) self:ClearFocus() pcall(rename) end)
  p.command = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.command:SetPoint("TOPLEFT", f, "TOPLEFT", X + 202, -34)
  p.deleteSit = ui.iconButton(f, rp.DELETE_ICON, 18, "Delete this situation", "Its button and all its lines go (it asks first).",
    function()
      local sit = p.key and R.find(rp.list(), p.key)
      if not sit then return end
      ui.confirm("Delete " .. sit.label .. " and its " .. #sit.lines .. " lines?", function()
        R.removeSituation(initDB(), rp.voice(), sit.key)
        p.key = nil
        rp.formFor(nil)
        rp.changed()
      end)
    end)
  if p.deleteSit then p.deleteSit:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -32) end

  -- its lines
  local top, linesH = -56, rp.ED_LINES * rp.ED_ROW
  ui.area(f, L.list, X - 2, top, rp.ED_W - 8, top - 2 - linesH)
  for i = 1, rp.ED_LINES do
    local r = edRow(f, rp.ED_W - X - 12, function(self)
      if self.index then
        rp.formFor(self.index)
        rp.drawEditor()
      end
    end)
    if r then
      r:SetPoint("TOPLEFT", f, "TOPLEFT", X, top - 1 - (i - 1) * rp.ED_ROW)
      r.label:SetWidth(rp.ED_W - X - 70)
      r:SetScript("OnMouseWheel", function(_, d) p.lineOffset = math.max(0, p.lineOffset - d * 3) rp.drawEditor() end)
      p.lineRows[i] = r
    end
  end

  -- the form: one line
  local y = top - 12 - linesH
  ui.area(f, L.detail, X - 2, y + 6, rp.ED_W - 8, -(rp.ED_H - 10))
  p.formTitle = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.formTitle:SetPoint("TOPLEFT", f, "TOPLEFT", X, y)
  p.kind = ui.choiceRow(f, X, y - 16, { { "say", "Say", "Spoken aloud (/say)." },
    { "emote", "Emote", "After your name, in the third person (/e): \"grins, tusks gleaming.\"" } },
    function(v) p.kind.value = v end)
  label(f, "Animation", X + 150, y - 20)
  p.anim = ui.inputBox(f, X + 210, y - 16, 80, 12, "One of the game's animated emotes, played a moment after the line: "
    .. table.concat(R.ANIMS, ", ") .. ". Empty: none.", "Animation")
  p.text = ui.inputBox(f, X, y - 42, rp.ED_W - X - 12, R.LIMIT, "The line, exactly as it goes out.", "Line")
  p.text:SetScript("OnEnterPressed", function() if p.save then p.save:Click() end end)
  p.status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.status:SetPoint("TOPLEFT", f, "TOPLEFT", X, y - 72)
  p.status:SetWidth(230)
  p.status:SetJustifyH("LEFT")
  p.save = ui.button(f, rp.ED_W - 220, y - 68, 64, "Save", function() rp.saveForm() end, "Keep this line.")
  p.delete = ui.button(f, rp.ED_W - 152, y - 68, 64, "Delete", function()
    if not (p.key and p.index) then return end
    R.removeLine(initDB(), rp.voice(), p.key, p.index)
    rp.formFor(nil)
    rp.changed()
  end, "Delete this line.")
  p.newLine = ui.button(f, rp.ED_W - 84, y - 68, 72, "New line", function()
    rp.formFor(nil)
    rp.drawEditor()
    try(p.text.SetFocus, p.text)
  end, "Write a new line for this situation.")
  rp.formFor(nil)
  return p
end

-- One short line under the form on why something wasn't kept (nil: clear).
function rp.status(why)
  local p = rp.edit
  if p and p.status then p.status:SetText(why or "") end
end

-- The form on line i of the picked situation, or empty for a new line.
function rp.formFor(i)
  local p = rp.edit
  if not p then return end
  local sit = p.key and R.find(rp.list(), p.key)
  local line = sit and i and sit.lines[i]
  p.index = line and i or nil
  p.kind.set(line and line.kind or "say")
  p.kind.value = line and line.kind or "say"
  p.anim:SetText(line and line.anim and line.anim:lower() or "")
  p.text:SetText(line and line.text or "")
  p.formTitle:SetText(line and ("Line " .. i) or "New line")
  if p.delete then if line then p.delete:Enable() else p.delete:Disable() end end
  rp.status(nil)
end

function rp.saveForm()
  local p = rp.edit
  if not p or not p.key then return end
  local line = { kind = p.kind.value or "say", text = str(p.text:GetText()), anim = str(p.anim:GetText()) }
  local ok, why
  if p.index then
    ok, why = R.setLine(initDB(), rp.voice(), p.key, p.index, line)
  else
    ok, why = R.addLine(initDB(), rp.voice(), p.key, line)
  end
  if not ok then return rp.status(why) end
  local sit = R.find(rp.list(), p.key)
  local at = p.index or (sit and #sit.lines)
  rp.changed()
  if p.index then rp.formFor(at) else rp.formFor(nil) end
  rp.status(p.index and "Saved." or "Added.")
  rp.drawEditor()
end

function rp.drawEditor()
  local p = rp.edit
  if not p then return end
  local list = rp.list()
  local sit = p.key and R.find(list, p.key)
  if not sit then
    sit = list[1]
    p.key = sit and sit.key or nil
  end
  p.sitOffset = math.max(0, math.min(p.sitOffset, #list - rp.ED_SITS))
  for i, r in ipairs(p.sitRows) do
    local s = list[p.sitOffset + i]
    r.sit = s
    if s then
      r.label:SetText(s.label)
      r.right:SetText(tostring(#s.lines))
      r.picked = s.key == p.key
      ui.textIn(r.right, ui.LOOK.footer) -- a count on a charcoal list: lighter than the quiet grey
      r.label:SetTextColor(1, 1, 1)
      ui.markRow(r, i % 2 == 0)
      r:Show()
    else
      r:Hide()
    end
  end
  local voice = rp.voice()
  if sit then
    if not try(p.name.HasFocus, p.name) then p.name:SetText(sit.label) end
    p.command:SetText("/rp " .. sit.key)
  else
    p.name:SetText("")
    p.command:SetText(voice == "off" and "Your race has no voice." or "No situations: New situation starts one.")
  end
  local lines = sit and sit.lines or {}
  p.lineOffset = math.max(0, math.min(p.lineOffset, #lines - rp.ED_LINES))
  for i, r in ipairs(p.lineRows) do
    local idx = p.lineOffset + i
    local l = lines[idx]
    r.index = l and idx or nil
    if l then
      local tag = l.kind == "emote" and "|cffff8040[emote]|r " or "|cffffffff[say]|r "
      r.label:SetText(tag .. l.text)
      r.label:SetTextColor(0.9, 0.9, 0.9)
      r.right:SetText(l.anim and l.anim:lower() or "")
      ui.quietText(r.right)
      r.picked = p.index == idx
      ui.markRow(r, i % 2 == 0)
      r:Show()
    else
      r:Hide()
    end
  end
end

-- /rp edit, and the bar's note. Nil, or the line to print when it can't open.
function rp.openEditor()
  if rp.voice() == "off" then return "RP lines speak in a Horde race's voice, and your race has none." end
  local p = rp.makeEditor()
  if not p then return "the RP lines editor can't be made here." end
  p.frame:Show()
  rp.drawEditor()
  return nil
end

-- ----------------------------------------------------------------- /rp --

-- /rp help (the window's command list has /rp alone: it's full).
rp.COMMANDS = {
  { "/rp", "The RP lines bar on or off (also /rp show, /rp hide)" },
  { "/rp <situation>", "A random line: /rp mage, /rp water ... (with Shift held: to your group)" },
  { "/rp <situation> <n>", "That situation's nth line" },
  { "/rp list", "Your situations' commands, in chat" },
  { "/rp edit", "Add, change or delete lines and situations" },
  { "/rp restore", "Back to the built-in lines (it asks first)" },
}

-- "mage, hello, bye ...": the situations' commands, for /rp list.
function rp.listLine()
  local voice = rp.voice()
  if voice == "off" then return "RP lines speak in a Horde race's voice, and your race has none." end
  local keys = {}
  for _, s in ipairs(rp.list()) do keys[#keys + 1] = s.key end
  if #keys == 0 then return "no RP lines for your race yet: /rp edit to write your own." end
  return "RP lines: " .. table.concat(keys, ", ") .. ". /rp <one> says a random line, /rp <one> <n> its nth."
end

SLASH_FANTASYFORCERP1 = "/rp"
SLASH_FANTASYFORCERP2 = "/rplines"
if type(SlashCmdList) == "table" then
  SlashCmdList["FANTASYFORCERP"] = function(msg)
    local ok = pcall(function()
      local p = R.parse(msg)
      local said
      if p.verb == "send" then
        said = rp.send(p.key, p.n, rp.shift()) -- a macro run with shift held goes to your group
      elseif p.verb == "toggle" then
        said = rp.showBar(not rp.barShown())
      elseif p.verb == "show" or p.verb == "hide" then
        said = rp.showBar(p.verb == "show")
      elseif p.verb == "list" then
        said = rp.listLine()
      elseif p.verb == "edit" then
        said = rp.openEditor()
      elseif p.verb == "restore" then
        if rp.voice() == "off" then
          said = "RP lines speak in a Horde race's voice, and your race has none."
        elseif ui.confirmTyped("rprestore", "Put back the built-in lines? Your own lines and situations go.", function()
          R.restore(initDB(), rp.voice())
          rp.changed()
        end) then
          said = "the built-in lines are back."
        else
          said = "this puts back the built-in lines: press Confirm, or type /rp restore again within a minute."
        end
      elseif p.verb == "help" then
        for _, c in ipairs(rp.COMMANDS) do print_(ui.commandLine(c)) end
      end
      if said then print_(said) end
    end)
    if not ok then print_("something went wrong.") end
  end
end

-- ----------------------------------------------------------------- events --

local frame = CreateFrame and CreateFrame("Frame") or nil
if frame then
  pcall(frame.RegisterEvent, frame, "PLAYER_LOGIN")
  frame:SetScript("OnEvent", function()
    pcall(function()
      if rp.charDB().rpBar then rp.showBar(true) end
    end)
  end)
end
