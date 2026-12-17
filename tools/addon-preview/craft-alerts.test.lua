-- Craft request alerts on pretend clients (run by kos.test.ts): a request reaching a crafter (and the claim and made
-- notices reaching the asker) pops up the game's own recipe toast near the top of the screen, stacks, waits out a
-- fight, opens the request when clicked, fades into a badge on the minimap button, and can be turned off (the chat
-- line stays). And ns.ff.requestFrom, a request addressed to one crafter, which reaches only them.
-- Grukka asks; Azujin and Mira both enchant (Azujin also on an alt, Kettle); Vexa is offline.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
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

local ROSTER = {
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Mira Dawnfeather", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = false, rank = "Member", rankIndex = 3, lastOnline = 3 },
  { name = "Kettle Rimetusk", class = "DRUID", level = 30, online = false, rank = "Alt", rankIndex = 4 },
}
local ITEMS = { [10514] = { name = "Mithril Frag Bomb", quality = 1 }, [13446] = { name = "Major Healing Potion", quality = 1 },
  [16207] = { name = "Runed Arcanite Rod", quality = 2 } }
local SPELLS = { [20026] = { name = "Enchant Chest - Major Health", icon = 135913 },
  [20023] = { name = "Enchant Boots - Greater Agility", icon = 135913 } }
local HEALTH, AGILITY = 20026, 20023

local ENCHANTS = { { id = HEALTH, name = "Enchant Chest - Major Health" }, { id = AGILITY, name = "Enchant Boots - Greater Agility" },
  { id = 20051, item = 16207, name = "Runed Arcanite Rod" } }
local function crafter(name, class, recipes, prof)
  return { name = name, class = class, level = 60, guild = "Fantasy Force",
    professions = { { name = prof or "Enchanting", skill = 300, max = 300 } }, recipes = { [prof or "Enchanting"] = recipes } }
end

local clients = {}
local function mk(name, class, db, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = db or {}, charDB = {}, items = ITEMS, spells = SPELLS,
    time = function() return now end, now = function() return now end,
    after = function(sec, fn) after(sec, function() if c.online then fn() end end) end,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c and o.online then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local function said(c, text)
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then return true end
  end
  return false
end
local function chatCount(c) return #c.chat end

-- Runs the game's frames (OnUpdate) and its timers together for sec seconds.
local function frames(sec)
  for _ = 1, math.floor(sec * 30 + 0.5) do
    for _, c in ipairs(clients) do if c.online then FakeGame.update(c, 1 / 30) end end
    run(1 / 30)
  end
end

local Ask = mk("Grukka Bonesaw", "WARRIOR")
local Make = mk("Azujin Rimetusk", "SHAMAN", { characters = {
  ["Azujin Rimetusk"] = crafter("Azujin Rimetusk", "SHAMAN", ENCHANTS),
  ["Kettle Rimetusk"] = crafter("Kettle Rimetusk", "DRUID", { { id = 3946, name = "Basic Campfire" } }, "Cooking") } },
  { rankIndex = 1 })
local Mira = mk("Mira Dawnfeather", "PRIEST", { characters = { ["Mira Dawnfeather"] = crafter("Mira Dawnfeather", "PRIEST", ENCHANTS) } })
for _, c in ipairs(clients) do
  c.online = true
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(240) -- past the login minutes (new requests then make one login line)
local S = Ask.ns.Sync

-- The alert (toast) frame showing a request, or nil.
local function toast(c, id)
  for i = 1, 3 do
    local f = c.env["FantasyForceToast" .. i]
    if f and f:IsShown() and f.alert and (id == nil or f.alert.id == id) then return f end
  end
end
local function toasts(c)
  local out = {}
  for i = 1, 3 do
    local f = c.env["FantasyForceToast" .. i]
    if f and f:IsShown() and f.alert then out[#out + 1] = f end
  end
  return out
end
local function ask(c, spell, qty, to)
  local e = { key = "Enchanting#s" .. spell, prof = "Enchanting", id = spell }
  local ok, id = c.ns.ff.asks.create(e, qty or 1, false, "", to)
  check(ok, "the request is made")
  return id
end

-- -------------------------------------------------------------- the pop-up --
-- A request reaching a crafter: the game's recipe toast (its plate, a big round icon, a few words), a clear sound and
-- a glow that flashes in and settles soft; the chat line as ever. The one who asked gets none.
local sounds0 = #Make.sounds
local health = ask(Ask, HEALTH, 2)
frames(2)
local f = toast(Make, health)
check(f, "the crafter's alert pops up")
check(f.bg and f.bg._atlas == "recipetoast-bg", "on the game's recipe toast: " .. tostring(f.bg and f.bg._atlas))
check(f.headline:GetText() == "Craft request", "headed in a few words: " .. tostring(f.headline:GetText()))
check(tostring(f.what:GetText()):find("Enchant Chest - Major Health", 1, true), "naming what: " .. tostring(f.what:GetText()))
check(tostring(f.who:GetText()):find("Grukka Bonesaw", 1, true), "and who asks: " .. tostring(f.who:GetText()))
check(f.icon:GetTexture() == 135913 and f.icon:GetWidth() >= 56, "the recipe's icon, big: " .. tostring(f.icon:GetTexture()) .. " "
  .. f.icon:GetWidth())
check(f.count:GetText() == "2", "how many, as a number on the icon: " .. tostring(f.count:GetText()))
do
  local l, b, w, h = FakeGame.rect(Make, f)
  check(math.abs((l + w / 2) - Make.screenW / 2) < 2 and b + h > Make.screenH - 260,
    "near the top of the screen, in the middle: " .. l .. "," .. b .. " " .. w .. "x" .. h)
end
check(#Make.sounds == sounds0 + 1 and Make.sounds[#Make.sounds] == Make.env.SOUNDKIT.UI_PROFESSIONS_NEW_RECIPE_LEARNED_TOAST,
  "with the game's recipe toast sound, once: " .. table.concat(Make.sounds, ","))
check(f.glow:IsShown() and f.glow:GetAlpha() > 0.1 and f.glow:GetAlpha() < 0.6, "and a soft glow once it settles: "
  .. tostring(f.glow:GetAlpha()))
check(said(Make, "Craft request: "), "the chat line still says it")
check(not toast(Ask), "the one who asked gets no alert for their own request")
