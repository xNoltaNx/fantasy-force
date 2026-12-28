-- FantasyForce chat-send and plain-text whisper/link helper (AccentChat.lua):
-- The old manual chat accent line, chat-tab speech bubble, Shift+Enter override binding, /accent & /troll slash
-- commands, and Mail accent button have been retired; racial accents now live exclusively in RP Pie voices
-- (Accent.lua + RpVoices.lua + RpLines.lua + RpChat.lua).
--
-- What stays here:
-- - ns.AccentChat.send(text, chatType, target, quiet): lean SendChatMessage wrapper with inSend-scoped
--   ADDON_ACTION_BLOCKED capture for RpChat.lua and RpTradeAd.lua.
-- - ns.AccentChat.openLine / insertLink / describeLine / line.close: lightweight plain-text Whisper / Ask /
--   Item-Link edit box, opened only by explicit clicks in Guild / Bank / Tithe / CharPanel (never touching
--   the game's own chat box, never in UISpecialFrames, zero taint, zero override bindings).
-- - ns.AccentChat.charDB / setStrength: character strength setting ("light" / "thick") used by RP Pie voices.

local _, ns = ...
if type(ns) ~= "table" or not ns.try then return end
local try, str, print_ = ns.try, ns.str, ns.print
local type, pcall, ipairs = type, pcall, ipairs

local CHAT_LIMIT = 255

-- inSend: true only while sendRaw is calling SendChatMessage; blocked: always false (retained for callers/tests);
-- seen: recent blocked-action events this session (newest first, up to 5 kept).
local hooks = { inSend = false, blocked = false, seen = {} }
local line = {}

local function charDB()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  local c = FantasyForceCharDB
  if c.strength ~= "thick" then c.strength = "light" end
  return c
end

-- Manual chat accent is retired: always off, and outgoing chat is never rewritten.
local function current()
  return "off", "light"
end

local function convertOutgoing(text)
  return text
end

-- RP Pie voice strength ("light" or "thick"), switched in RpWizard.lua.
local function setStrength(s)
  local c = charDB()
  if s == "light" or s == "thick" then c.strength = s end
  if type(ns.onSettingChanged) == "function" then pcall(ns.onSettingChanged) end
  return c.strength
end

local function sendFn()
  return (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
end

-- In a fight (InCombatLockdown) or 12.0 chat messaging lockdown (PvP matches/BGs, encounters, M+ — even out of
-- combat), the game (12.0, Forever 1.60.1) takes no chat line from an addon, whatever its chat, and shows an error for
-- each one tried (ADDON_ACTION_BLOCKED, UNKNOWN()). So none is tried. The Director, 23 Dec, "Quiet, with one note": a
-- spell's line just isn't said; a social one pressed prints COMBAT_NOTE (or LOCKDOWN_NOTE outside combat).
local COMBAT_NOTE = "WoW blocks addon chat during combat"
local LOCKDOWN_NOTE = "WoW blocks addon chat in PvP matches and encounters"
local function isSecretVal(v)
  if type(ns.secret) == "function" and ns.secret(v) then return true end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end
local function chatLockNote()
  local v = try(InCombatLockdown)
  if not isSecretVal(v) and v == true then return COMBAT_NOTE end
  if type(C_ChatInfo) == "table" and type(C_ChatInfo.InChatMessagingLockdown) == "function" then
    local ml = try(C_ChatInfo.InChatMessagingLockdown)
    if not isSecretVal(ml) and ml == true then return LOCKDOWN_NOTE end
  end
  if type(C_RestrictedActions) == "table" and type(C_RestrictedActions.IsAddOnRestrictionActive) == "function"
    and type(Enum) == "table" and type(Enum.AddOnRestrictionType) == "table" then
    local rt = Enum.AddOnRestrictionType
    if rt.Combat ~= nil then
      local c = try(C_RestrictedActions.IsAddOnRestrictionActive, rt.Combat)
      if not isSecretVal(c) and c == true then return COMBAT_NOTE end
    end
    for _, k in ipairs({ "Chat", "PvPMatch", "Encounter", "ChallengeMode" }) do
      local id = rt[k]
      if id ~= nil then
        local a = try(C_RestrictedActions.IsAddOnRestrictionActive, id)
        if not isSecretVal(a) and a == true then return LOCKDOWN_NOTE end
      end
    end
  end
  if type(issecretvalue) == "function" and type(IsEncounterInProgress) == "function" then
    local enc = try(IsEncounterInProgress)
    if not isSecretVal(enc) and enc == true then return LOCKDOWN_NOTE end
  end
  return nil
end
local function chatLocked()
  return chatLockNote() ~= nil
end

-- One chat line out, exactly as given: the one call every send makes (RP lines, Trade Ads, plain-text whispers),
-- straight from the key press or click that asked for it. Returns true, or false and what stopped it (COMBAT_NOTE or
-- LOCKDOWN_NOTE when chat is locked, the game never asked; the action named by ADDON_ACTION_BLOCKED during this call;
-- else the Lua error).
local function sendRaw(text, chatType, target, quiet)
  local lockNote = chatLockNote()
  if lockNote then return false, lockNote end
  hooks.inSend, hooks.quietSend, hooks.sendBlocked = true, quiet and true or false, nil
  local ok, err = pcall(sendFn(), text, chatType, nil, target)
  local blocked = hooks.sendBlocked
  hooks.inSend, hooks.quietSend, hooks.sendBlocked = false, false, nil
  if blocked then return false, blocked end
  if not ok then return false, tostring(err) end
  return true
end

-- ----------------------------------------------------- plain-text chat line --

-- A chat switch typed at the start of the line, as in the game's box: "/g ", "/w Name ".
line.SWITCH = { ["/s"] = "SAY", ["/say"] = "SAY", ["/y"] = "YELL", ["/yell"] = "YELL", ["/g"] = "GUILD", ["/guild"] = "GUILD",
  ["/o"] = "OFFICER", ["/officer"] = "OFFICER", ["/p"] = "PARTY", ["/party"] = "PARTY", ["/ra"] = "RAID", ["/raid"] = "RAID",
  ["/rw"] = "RAID_WARNING", ["/i"] = "INSTANCE_CHAT", ["/w"] = "WHISPER", ["/whisper"] = "WHISPER", ["/t"] = "WHISPER",
  ["/tell"] = "WHISPER" }
line.LABELS = { SAY = "Say", YELL = "Yell", GUILD = "Guild", OFFICER = "Officer", PARTY = "Party", RAID = "Raid",
  RAID_WARNING = "Raid Warning", INSTANCE_CHAT = "Instance", CHANNEL = "Channel" }
line.chatType = "SAY"

-- The chat the game's chat box is on (read only), for the line to start on.
function line.gameChat()
  local box = _G and (_G.ChatFrame1EditBox or (_G.ChatFrame1 and _G.ChatFrame1.editBox)) or nil
  local chatType = box and try(box.GetAttribute, box, "chatType")
  chatType = type(chatType) == "string" and chatType or "SAY"
  if chatType == "WHISPER" then return chatType, try(box.GetAttribute, box, "tellTarget") end
  if chatType == "CHANNEL" then return chatType, try(box.GetAttribute, box, "channelTarget") end
  if not line.LABELS[chatType] then return "SAY" end
  return chatType
end

function line.make()
  if line.frame then return line.frame end
  if not CreateFrame then return nil end
  local ok, f = pcall(CreateFrame, "EditBox", "FantasyForceAccentLine", UIParent, "InputBoxTemplate")
  if not ok or not f then ok, f = pcall(CreateFrame, "EditBox", "FantasyForceAccentLine2", UIParent) end
  if not ok or not f then return nil end
  line.frame = f
  f:Hide()
  f:SetHeight(24)
  f:SetAutoFocus(false)
  try(f.SetFontObject, f, ChatFontNormal)
  try(f.SetMaxLetters, f, CHAT_LIMIT)
  try(f.SetHistoryLines, f, 30)
  try(f.SetAltArrowKeyMode, f, false)
  try(f.SetFrameStrata, f, "DIALOG")
  -- where the game's chat box sits, under the first chat window
  local cf = _G and _G.ChatFrame1
  if type(cf) == "table" then
    f:SetPoint("TOPLEFT", cf, "BOTTOMLEFT", 2, -6)
    f:SetPoint("TOPRIGHT", cf, "BOTTOMRIGHT", -2, -6)
  else
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 120)
    f:SetWidth(420)
  end
  f.label = f:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
  f.label:SetPoint("LEFT", f, "LEFT", 4, 0)
  f:SetScript("OnEnterPressed", function() pcall(line.send) end)
  f:SetScript("OnEscapePressed", function() pcall(line.close) end)
  f:SetScript("OnTextChanged", function(_, user) if user then pcall(line.switch) end end)
  f:SetScript("OnEditFocusLost", function(self) if str(try(self.GetText, self)) == "" then pcall(line.close) end end)
  return f
end

-- The label in front ("Say:", "Tell Grukka:") in the chat's colour, and the text after it.
function line.draw()
  local f = line.frame
  if not f then return end
  local t = line.chatType
  local label = t == "WHISPER" and ("Tell " .. str(line.target) .. ":") or ((line.LABELS[t] or t) .. ":")
  f.label:SetText(label)
  local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[t]
  if type(info) == "table" and info.r then f.label:SetTextColor(info.r, info.g, info.b) else f.label:SetTextColor(1, 1, 1) end
  try(f.SetTextInsets, f, (tonumber(try(f.label.GetStringWidth, f.label)) or 60) + 10, 6, 0, 0)
end

-- Opens the plain-text line on a chat (else the one the game's box is on) with text in it; true when it's open.
function line.open(chatType, target, text)
  local f = line.make()
  if not f then return false end
  if not chatType then chatType, target = line.gameChat() end
  line.chatType, line.target = chatType, target
  line.draw()
  f:Show()
  f:SetText(text or "")
  try(f.SetFocus, f)
  try(f.SetCursorPosition, f, #(text or ""))
  return true
end

function line.close()
  local f = line.frame
  if not f then return end
  f:SetText("")
  try(f.ClearFocus, f)
  f:Hide()
end

-- A link (shift-click in the addon's windows) goes at the cursor of the open line, else opens it.
function line.insertLink(link)
  local f = line.frame
  if f and f:IsShown() then
    if not try(f.Insert, f, link) then f:SetText(str(try(f.GetText, f)) .. link) end
    try(f.SetFocus, f)
    return true
  end
  return line.open(nil, nil, link)
end

-- "/g " or "/w Name " typed at the start switches the chat, as in the game's box.
function line.switch()
  local f = line.frame
  local text = str(try(f.GetText, f))
  local word, rest = text:match("^(/%S+)%s(.*)$")
  local kind = word and line.SWITCH[word:lower()]
  if not kind then return end
  if kind == "WHISPER" then
    local name, after_ = rest:match("^(%S+)%s(.*)$")
    if not name then return end
    -- a guild member's first name alone is their full name ("Azujin Rimetusk" on Forever, where names have two)
    if type(ns.fullName) == "function" then
      local ok, full = pcall(ns.fullName, name)
      if ok and type(full) == "string" and full ~= "" then name = full end
    end
    line.target, rest = name, after_
  end
  line.chatType = kind
  line.draw()
  f:SetText(rest)
end

-- Enter: the line goes out as typed (plain text, zero accent rewriting), then closes. In a fight it stays, as typed, to
-- send once it's over.
function line.send()
  local f = line.frame
  local text = str(try(f.GetText, f))
  if text:match("^%s*$") then return line.close() end
  if text:sub(1, 1) == "/" then
    print_("Commands: press / to type them in the game's chat box.")
    return
  end
  local lockNote = chatLockNote()
  if lockNote then return print_(lockNote) end
  try(f.AddHistoryLine, f, text)
  local target = (line.chatType == "WHISPER" or line.chatType == "CHANNEL") and line.target or nil
  sendRaw(text, line.chatType, target)
  line.close()
end

-- Key Bindings header (shared by Bindings.xml entries) and fallback entry for FANTASYFORCE_ACCENTLINE.
BINDING_HEADER_FANTASYFORCE = "Fantasy Force"
BINDING_NAME_FANTASYFORCE_ACCENTLINE = "Guild chat line"
function FantasyForce_OpenAccentLine()
  pcall(line.open)
end

-- Captures ADDON_ACTION_BLOCKED during an active sendRaw() call so callers (RpChat, RpTradeAd) know why a send failed.
function line.onBlocked(event, arg1, arg2)
  local who, what = str(arg1), str(arg2)
  if event == "MACRO_ACTION_BLOCKED" then who, what = "a macro", str(arg1) end
  if what == "" then what = event end
  table.insert(hooks.seen, 1, { who = who ~= "" and who or "?", what = what })
  hooks.seen[6] = nil
  local low = who:lower():gsub("%s", "")
  if hooks.inSend and low == "fantasyforce" then hooks.sendBlocked = what end
end

-- ----------------------------------------------------------------- events --

local frame = CreateFrame and CreateFrame("Frame") or nil
if frame then
  for _, ev in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "MACRO_ACTION_BLOCKED" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  frame:SetScript("OnEvent", function(_, event, arg1, arg2)
    pcall(line.onBlocked, event, arg1, arg2)
  end)
end

-- For the main file (Whisper, Ask and item-link buttons), RpChat/RpWizard/RpTradeAd, and the tests.
ns.AccentChat = { hooks = hooks, current = current, convertOutgoing = convertOutgoing,
  charDB = charDB, setStrength = setStrength,
  line = line, openLine = line.open, insertLink = line.insertLink, send = sendRaw,
  locked = chatLocked, lockNote = chatLockNote, COMBAT_NOTE = COMBAT_NOTE, LOCKDOWN_NOTE = LOCKDOWN_NOTE,
  -- what the line holds, as typed in chat: "/w Grukka Hi!" for a whisper, else the text
  describeLine = function()
    local f = line.frame
    if not (f and f:IsShown()) then return nil end
    local text = str(try(f.GetText, f))
    if line.chatType == "WHISPER" then return "/w " .. str(line.target) .. " " .. text end
    return text
  end }
