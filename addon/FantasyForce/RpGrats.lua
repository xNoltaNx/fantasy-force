-- FantasyForce RP lines, Grats: who a grats names (the Director, 17 Dec: "we need a 'grats' or congrats on the rp
-- wheel"). Your friendly player target; else whoever in your guild, your group or near you most recently earned
-- something in the last two minutes, once each; else no one, and a grats names no one. Its lines' %t is that name
-- (RpChat's rp.targetFor).
--
--   What counts as earning something, as the game tells chat (Forever, 1.60.1: Blizzard_ChatFrameBase's ChatTypeGroup
--   and ChatFrameMixin:MessageEventHandler): an achievement near you or in your group (CHAT_MSG_ACHIEVEMENT) or in the
--   guild (CHAT_MSG_GUILD_ACHIEVEMENT: a guildmate's level achievements too), the guild's loot news
--   (CHAT_MSG_GUILD_ITEM_LOOTED), and loot of rare or better that you see someone take (CHAT_MSG_LOOT). Each gives
--   the player's name as its second value. Forever has no chat line for someone else's level-up of its own.
--   Read through our own frame only: nothing of the game's is hooked or written to.

local _, ns = ...
if type(ns) ~= "table" then return end
local G = { WINDOW = 120, RARE = 3, KEEP = 20 }
ns.RpGrats = G
G.heard = {} -- { name, at }, the latest last

local type, tostring, tonumber, ipairs, pairs, pcall = type, tostring, tonumber, ipairs, pairs, pcall

-- A name as a grats says it: its first word, any realm left off ("Mira Dawnfeather-Forever": Mira). Nil when empty.
function G.short(name)
  local s = tostring(name or ""):gsub("%-.*$", ""):gsub("^%s+", "")
  return s:match("^(%S+)")
end

-- Off the list: someone a grats has named, or who earned something too long ago.
function G.done(name)
  local who = G.short(name)
  for i = #G.heard, 1, -1 do
    if G.heard[i].name == who then table.remove(G.heard, i) end
  end
end

-- Someone earned something at time at (GetTime's): the latest on the list, once.
function G.note(name, at, scope)
  local who = G.short(name)
  if not who then return end
  G.done(who)
  G.heard[#G.heard + 1] = { name = who, at = tonumber(at) or 0, scope = scope or "guild" }
  while #G.heard > G.KEEP do table.remove(G.heard, 1) end
end

-- Whoever most recently earned something within WINDOW of now, else nil.
-- When preferLocal is true, prefers a local/party event within 10s of the newest event (or any local if localOnly).
function G.latest(now, preferLocal)
  now = tonumber(now) or 0
  for i = #G.heard, 1, -1 do
    if now - G.heard[i].at > G.WINDOW then table.remove(G.heard, i) end
  end
  local h = G.heard[#G.heard]
  if not h then return nil end
  if preferLocal == "local_only" then
    for i = #G.heard, 1, -1 do
      if G.heard[i].scope == "local" then return G.heard[i].name end
    end
    return nil
  end
  if preferLocal == true and h.scope ~= "local" then
    for i = #G.heard, 1, -1 do
      local e = G.heard[i]
      if e.scope == "local" and (h.at - e.at) <= 10 then
        return e.name
      end
    end
  end
  return h.name
end

-- ------------------------------------------------------------- game side --

local try, str, num = ns.try, ns.str, ns.ffx and ns.ffx.num
if not (try and str and num) then return G end

-- An item link's quality (0 poor ... 3 rare, 4 epic): the game's for its id, else the nearest of the quality colours
-- to the link's own colour; nil when it's no item.
function G.quality(text)
  local s = tostring(text or "")
  local id = tonumber(s:match("|Hitem:(%d+)"))
  if not id then return nil end
  local q = type(C_Item) == "table" and try(C_Item.GetItemQualityByID, id)
  if type(q) == "number" then return q end
  local hex = s:match("|c%x%x(%x%x%x%x%x%x)|Hitem:")
  local colors = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS
  if not (hex and colors) then return nil end
  local r, g, b = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
  local best, bestD
  for k, c in pairs(colors) do
    if type(k) == "number" and type(c) == "table" and c.r then
      local d = (c.r - r) ^ 2 + (c.g - g) ^ 2 + (c.b - b) ^ 2
      if not bestD or d < bestD then best, bestD = k, d end
    end
  end
  return best
end

-- Who took the loot, from the game's own line for it (LOOT_ITEM, "%s receives loot: %s."), when chat didn't say.
local function looter(text)
  for _, fmt in ipairs({ LOOT_ITEM, LOOT_ITEM_MULTIPLE }) do
    if type(fmt) == "string" then
      local pat = "^" .. fmt:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.-)", 1):gsub("%%s", ".-")
        :gsub("%%d", "%%d+")
      local name = tostring(text or ""):match(pat)
      if name and name ~= "" then return name end
    end
  end
  return nil
end

G.EVENTS = { "CHAT_MSG_GUILD_ACHIEVEMENT", "CHAT_MSG_ACHIEVEMENT", "CHAT_MSG_GUILD_ITEM_LOOTED", "CHAT_MSG_LOOT" }

-- One of G.EVENTS: who earned something, noted (never you; loot only rare or better).
function G.event(event, text, author)
  local name = str(author)
  if event == "CHAT_MSG_LOOT" then
    if (G.quality(text) or 0) < G.RARE then return end
    if name == "" then name = looter(text) or "" end
  end
  local who = G.short(name)
  if not who or who == G.short(str(try(UnitName, "player"))) then return end
  local scope = (event == "CHAT_MSG_ACHIEVEMENT" or event == "CHAT_MSG_LOOT") and "local" or "guild"
  G.note(who, num(try(GetTime), 0), scope)
end

local newFrame = ns.ffx.newFrame
local ev = newFrame and newFrame("Frame")
if ev then
  for _, e in ipairs(G.EVENTS) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event, ...) pcall(G.event, event, ...) end)
end

return G
