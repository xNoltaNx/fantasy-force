-- Retirement of old manual AccentChat UI, Shift+Enter override, /accent & /troll commands, and Mail converter,
-- while preserving AccentChat's lean send + plain-text whisper/link helper and 100% of RP Pie racial voice accents.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end
local function check(cond, msg)
  if not cond then error(msg, 2) end
end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

-- Start a Troll mage who previously had the old manual accent saved on ("troll", "thick", enterOpens = true).
local overrideCalls = {}
local Z = FakeGame.newClient({
  name = "Zulretire Rimetusk",
  class = "MAGE",
  race = { "Troll", "Troll" },
  faction = "Horde",
  sources = SOURCES,
  db = {},
  charDB = { accent = "troll", strength = "thick", enterOpens = true, rpVoice = { voice = "jovial" } },
  hardware = true,
  bindingsXml = BINDINGS_XML,
  level = 60,
  rankName = "Member",
  rankIndex = 3,
  time = function() return now end,
  now = function() return now end,
  after = after,
  roster = function()
    return {
      { name = "Zulretire Rimetusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
      { name = "Grukka Ironhide", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
    }
  end,
  sendAddon = function() return 0 end,
})

-- Spy on override binding APIs before login, UPDATE_BINDINGS, and PLAYER_REGEN_ENABLED.
local origSetOverride = Z.env.SetOverrideBinding
local origSetOverrideClick = Z.env.SetOverrideBindingClick
local origClearOverride = Z.env.ClearOverrideBindings
Z.env.SetOverrideBinding = function(owner, prio, key, cmd)
  overrideCalls[#overrideCalls + 1] = { fn = "SetOverrideBinding", key = key, cmd = cmd }
  return origSetOverride(owner, prio, key, cmd)
end
Z.env.SetOverrideBindingClick = function(owner, prio, key, btn, mouse)
  overrideCalls[#overrideCalls + 1] = { fn = "SetOverrideBindingClick", key = key, cmd = btn }
  return origSetOverrideClick(owner, prio, key, btn, mouse)
end
Z.env.ClearOverrideBindings = function(owner)
  overrideCalls[#overrideCalls + 1] = { fn = "ClearOverrideBindings" }
  return origClearOverride(owner)
end

Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
Z.fire("UPDATE_BINDINGS")
Z.fire("PLAYER_REGEN_ENABLED")
run(30)

-- 1. Zero speech bubble by the chat tab.
check(Z.env.FantasyForceAccentBubble == nil, "no FantasyForceAccentBubble global frame created")
check(Z.ns.AccentChat.line.bubble == nil, "no AccentChat.line.bubble created")

-- 2. Zero Shift+Enter override binding calls.
for _, call in ipairs(overrideCalls) do
  check(call.key ~= "SHIFT-ENTER" and call.cmd ~= "FANTASYFORCE_ACCENTLINE",
    "AccentChat must never call " .. tostring(call.fn) .. " for SHIFT-ENTER / FANTASYFORCE_ACCENTLINE")
end
check(Z.keyCommand("SHIFT-ENTER") == nil, "SHIFT-ENTER is never overridden by AccentChat")

-- 3. Zero Mail accent converter button on MAIL_SHOW.
Z.fire("MAIL_SHOW")
run(1)
check(Z.env.FantasyForceMailAccentButton == nil, "no FantasyForceMailAccentButton created on MAIL_SHOW")

-- 4. Zero /accent, /troll, /orc, /tauren, /undead slash commands registered.
check(Z.env.SLASH_FANTASYFORCEACCENT1 == nil, "no SLASH_FANTASYFORCEACCENT1")
check(Z.env.SLASH_FANTASYFORCETROLL1 == nil, "no SLASH_FANTASYFORCETROLL1")
check(Z.env.SLASH_FANTASYFORCE_ACCENT1 == nil, "no SLASH_FANTASYFORCE_ACCENT1")
check(Z.env.SlashCmdList["FANTASYFORCEACCENT"] == nil, "no SlashCmdList.FANTASYFORCEACCENT")
check(Z.env.SlashCmdList["FANTASYFORCETROLL"] == nil, "no SlashCmdList.FANTASYFORCETROLL")
local retiredSlashes = { ["/accent"] = true, ["/troll"] = true, ["/orc"] = true, ["/tauren"] = true, ["/undead"] = true }
for k, v in pairs(Z.env) do
  if type(k) == "string" and k:sub(1, 6) == "SLASH_" and type(v) == "string" then
    check(not retiredSlashes[v:lower()], "retired slash command still registered: " .. k .. " = " .. v)
  end
end

-- 5. No panel.accentButton on /ff and no old Accent section in /ff Options; Roleplay & Favors stay intact.
Z.slash("options")
local panel = Z.ns.ff.panel
local o = panel.options
check(panel.accentButton == nil, "no panel.accentButton on /ff")
check(o.accentSection == nil and o.accent == nil and o.moreAccent == nil and o.enterOpens == nil and o.chats == nil,
  "no old Accent settings section or controls in /ff Options")
check(o.roleplaySection ~= nil and o.changeVoice ~= nil and o.wheelKey ~= nil,
  "RP Voice / Roleplay section in /ff Options stays 100% intact")

-- 6. No /accent, /troll, or Shift+Enter in /ff commands list or /ff help.
for _, c in ipairs(Z.ns.ff.ui.COMMANDS) do
  check(not c[1]:find("^/accent") and not c[1]:find("^/troll") and c[1] ~= "Shift+Enter",
    "retired command still in ui.COMMANDS: " .. tostring(c[1]))
end
local chatBeforeHelp = #Z.chat
Z.slash("help")
check(not printed(Z, "/accent", chatBeforeHelp + 1), "/ff help does not list /accent")
check(not printed(Z, "/troll", chatBeforeHelp + 1), "/ff help does not list /troll")
check(not printed(Z, "Shift+Enter", chatBeforeHelp + 1), "/ff help does not list Shift+Enter")
check(printed(Z, "/rp", chatBeforeHelp + 1), "/ff help still lists /rp")

-- 7. current() is always ("off", "light") and convertOutgoing() returns text untouched.
local curAcc, curStr = Z.ns.AccentChat.current()
check(curAcc == "off" and curStr == "light",
  "AccentChat.current() always returns 'off', 'light', got: " .. tostring(curAcc) .. ", " .. tostring(curStr))
local sample = "Hello friend, thank you! I am going to the bank with you."
check(Z.ns.AccentChat.convertOutgoing(sample, "SAY") == sample,
  "AccentChat.convertOutgoing returns text untouched")

-- 8. ADDON_ACTION_BLOCKED never prints "so the accent line is off" or disables anything, while send() captures blocks cleanly.
local chatBeforeBlock = #Z.chat
Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
check(not Z.ns.AccentChat.hooks.blocked, "unrelated ADDON_ACTION_BLOCKED never sets hooks.blocked")
check(not printed(Z, "accent line is off", chatBeforeBlock + 1), "no 'accent line is off' print on unrelated block")

local origSend = Z.env.C_ChatInfo.SendChatMessage
FakeGame.hardwareBegin(Z)
local okSent, errSent = Z.ns.AccentChat.send("Ready for raid!", "SAY", nil, true)
FakeGame.hardwareEnd(Z)
check(okSent == true and errSent == nil, "AccentChat.send succeeds cleanly: " .. tostring(okSent) .. ", " .. tostring(errSent))
check(Z.said[#Z.said].msg == "Ready for raid!" and Z.said[#Z.said].chatType == "SAY",
  "AccentChat.send delivers plain message cleanly")

Z.env.C_ChatInfo.SendChatMessage = function()
  Z.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SendChatMessage()")
end
chatBeforeBlock = #Z.chat
FakeGame.hardwareBegin(Z)
local okBlk, whyBlk = Z.ns.AccentChat.send("Blocked test", "SAY", nil, false)
FakeGame.hardwareEnd(Z)
Z.env.C_ChatInfo.SendChatMessage = origSend
check(okBlk == false and whyBlk == "SendChatMessage()",
  "AccentChat.send returns false + blocked action when SendChatMessage is blocked: " .. tostring(okBlk) .. ", " .. tostring(whyBlk))
check(not Z.ns.AccentChat.hooks.blocked, "blocked send never latches hooks.blocked")
check(not printed(Z, "accent line is off", chatBeforeBlock + 1), "blocked send never prints 'accent line is off'")

-- 9. Plain-text Whisper / Ask / Item-Link box (openLine / insertLink / describeLine / line.close) stays 100% solid with zero accent mangling.
check(Z.ns.AccentChat.openLine("WHISPER", "Grukka Ironhide", "Hello friend, thank you!"), "openLine opens whisper box")
check(Z.ns.AccentChat.describeLine() == "/w Grukka Ironhide Hello friend, thank you!",
  "describeLine reports whisper text: " .. tostring(Z.ns.AccentChat.describeLine()))
local labelText = Z.ns.AccentChat.line.frame.label:GetText()
check(labelText == "Tell Grukka Ironhide:" and not labelText:find("troll", 1, true),
  "plain-text whisper label has no accent tag: " .. tostring(labelText))
local saidBefore = #Z.said
Z.ns.AccentChat.line.frame._scripts.OnEnterPressed(Z.ns.AccentChat.line.frame)
check(#Z.said == saidBefore + 1, "Enter on whisper box sends once")
check(Z.said[#Z.said].chatType == "WHISPER" and Z.said[#Z.said].target == "Grukka Ironhide"
  and Z.said[#Z.said].msg == "Hello friend, thank you!",
  "whisper box sends plain text with zero accent rewriting: " .. tostring(Z.said[#Z.said].msg))
check(Z.ns.AccentChat.describeLine() == nil, "whisper box closes after send")

-- Item link insertion opens plain-text box and appends at cursor when already open.
local itemLink = "|cff1eff00|Hitem:14047::::::::60:::::::|h[Runecloth]|h|r"
check(Z.ns.AccentChat.insertLink(itemLink), "insertLink opens plain-text box with item link")
check(tostring(Z.ns.AccentChat.describeLine()):find("Runecloth", 1, true), "describeLine holds inserted link")
Z.ns.AccentChat.line.close()
check(Z.ns.AccentChat.describeLine() == nil, "line.close() closes the plain-text box")

-- 10. RP Pie Voice Accents (Accent.lua + RpVoices.lua + RpLines.lua + RpChat.lua + RpTradeAd.lua) STILL work 100%!
check(Z.ns.Accent and Z.ns.Accent.valid("troll") and Z.ns.Accent.valid("orc")
  and Z.ns.Accent.valid("tauren") and Z.ns.Accent.valid("undead"),
  "Accent.lua remains intact for all racial RP voices")
local trollSample = Z.ns.Accent.convert("Thanks, friend, Kaelor!", "troll", "thick", { seed = 1 })
check(trollSample ~= "Thanks, friend, Kaelor!" and trollSample:lower():find("mon", 1, true),
  "Accent.lua still produces Troll accent: " .. tostring(trollSample))

-- Strength setting still works for RP Voice Wizard / Editor (Light vs Thick).
Z.ns.AccentChat.setStrength("light")
check(Z.ns.rp.who().strength == "light", "setStrength('light') updates RP voice strength")
Z.ns.AccentChat.setStrength("thick")
check(Z.ns.rp.who().strength == "thick", "setStrength('thick') updates RP voice strength")

-- RP Pie send("hello") on our Troll mage still speaks Troll-accented lines!
local rpBefore = #Z.said
FakeGame.hardwareBegin(Z)
Z.ns.rp.send("hello")
FakeGame.hardwareEnd(Z)
check(#Z.said > rpBefore, "Z.ns.rp.send('hello') sends RP line")
local helloList = Z.ns.RpLines.find(Z.ns.rp.list(), "hello")
local hasTrollFlavor = false
for _, ln in ipairs(helloList.lines) do
  local low = ln.text:lower()
  if low:find("mon", 1, true) or low:find("da ", 1, true) or low:find("ya", 1, true) or low:find("tanks", 1, true) then
    hasTrollFlavor = true
    break
  end
end
check(hasTrollFlavor, "Troll RP Pie hello lines still carry full Troll racial accent")

-- Trade Ad accent wrapper still uses who.race + who.strength (Troll thick) cleanly!
if Z.ns.rpTradeAd and Z.ns.rpTradeAd.accentWrapper then
  local wrapped = Z.ns.rpTradeAd.accentWrapper("Thanks, friend! Come to the bank for water!", Z.ns.rp.who())
  check(wrapped ~= "Thanks, friend! Come to the bank for water!",
    "RpTradeAd.accentWrapper still applies RP race accent cleanly: " .. tostring(wrapped))
end

-- 11. Zero taint, AccentChat never writes to UISpecialFrames, zero idle OnUpdate on AccentChat frames.
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
for _, name in ipairs(Z.env.UISpecialFrames) do
  check(not tostring(name):find("Accent", 1, true), "AccentChat must never add to UISpecialFrames: " .. tostring(name))
end
if Z.ns.AccentChat.line.frame then
  check(Z.ns.AccentChat.line.frame._scripts.OnUpdate == nil, "no idle OnUpdate on plain-text line frame")
end

print("retire-accentchat: all checks passed")
