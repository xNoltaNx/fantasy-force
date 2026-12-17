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

-- Says a line, exactly as written (never through the accent), and plays its animation a moment after. Nil when it
-- went, else the line to print.
function rp.say(line)
  local out = R.outgoing(line)
  local ok, why = chat.send(out.text, out.chatType, nil, true)
  if not ok then return rp.whyNot(why) end
  if line.anim then
    local anim = line.anim
    after(rp.ANIM_DELAY, function() try(DoEmote, anim) end)
  end
  return nil
end

-- /rp <key> [n]: a random line of a situation (its shuffle bag), or its nth. Nil when it went, else the line to print.
function rp.send(key, n)
  local voice = rp.voice()
  if voice == "off" then return "RP lines speak in a Horde race's voice, and your race has none." end
  local list = rp.list()
  if #list == 0 then return "no RP lines for your race yet: /rp edit to write your own." end
  local sit = R.find(list, key)
  if not sit then return "there's no /rp " .. str(key) .. ": /rp list shows them." end
  if #sit.lines == 0 then return sit.label .. " has no lines yet: /rp edit to write some." end
  local line
  if n then
    line = sit.lines[n]
    if not line then return sit.label .. " has " .. #sit.lines .. " lines: /rp " .. sit.key .. " 1 to " .. #sit.lines .. "." end
  else
    line = R.next(initDB(), voice, sit)
  end
  return rp.say(line)
end

-- ----------------------------------------------------------------- /rp --

SLASH_FANTASYFORCERP1 = "/rp"
SLASH_FANTASYFORCERP2 = "/rplines"
if type(SlashCmdList) == "table" then
  SlashCmdList["FANTASYFORCERP"] = function(msg)
    local ok = pcall(function()
      local p = R.parse(msg)
      local said
      if p.verb == "send" then said = rp.send(p.key, p.n) end
      if said then print_(said) end
    end)
    if not ok then print_("something went wrong.") end
  end
end
