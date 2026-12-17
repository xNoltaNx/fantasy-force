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
  f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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
  b = ui.stockButton(rp.bar, rp.BTN_H)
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
  ui.openMenu(rp.menu, entries, b, sit.key, rp.PICK_W, sit.label .. ": pick a line")
end

-- Something changed the situations (the editor, restore): the bar and the editor show it.
function rp.changed()
  if rp.menu then rp.menu:Hide() end
  if rp.barShown() then rp.drawBar() end
  if rp.edit and rp.edit:IsShown() and rp.drawEditor then pcall(rp.drawEditor) end
end

function rp.openEditor() end

-- ----------------------------------------------------------------- /rp --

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
      elseif p.verb == "help" then
        if type(ns.printHelp) == "function" then ns.printHelp("/rp") end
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
