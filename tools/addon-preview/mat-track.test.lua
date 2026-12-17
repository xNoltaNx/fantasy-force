-- Mats tracking on pretend clients (run by kos.test.ts): ns.ff.trackMats puts a guild craft's reagents on a tracker of
-- our own by the game's quest tracker, in its look ("3/5 Strange Dust", ticked when you have enough), counted from your
-- bags and bank as they change; hovering a reagent says where to get it, clicking a missing one offers to ask the guild
-- bank, and once everything's in hand the craft offers Ask (a request to its crafter, mats ready), staying tracked
-- until it's made. Saved per character. Also the guild window's Track mats and /ff track.
-- Grukka asks; Mira enchants (online, knows Crusader and Minor Stamina); Vexa enchants (offline, knows Major Health,
-- whose reagents nobody knows); Orla is the bank alt (not a client here).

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
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Mira Dawnfeather", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = false, rank = "Member", rankIndex = 3, lastOnline = 3 },
  { name = "Orla Tidesong", class = "SHAMAN", level = 20, online = false, rank = "Bank", rankIndex = 4 },
}
local ITEMS = { [10940] = { name = "Strange Dust", quality = 1, icon = 132858 },
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = 132873 },
  [12811] = { name = "Righteous Orb", quality = 2, icon = 134122 },
  [16735] = { name = "Bracers of Valor", quality = 4 }, [12784] = { name = "Arcanite Reaper", quality = 3 } }
local CRUSADER, STAMINA, HEALTH = 20034, 7457, 20026
local SPELLS = { [CRUSADER] = { name = "Enchant Weapon - Crusader", icon = 135913 },
  [STAMINA] = { name = "Enchant Bracer - Minor Stamina", icon = 135913 },
  [HEALTH] = { name = "Enchant Chest - Major Health", icon = 135913 } }
-- (what Crusader and Minor Stamina take is in Forever's recipe catalogue, TitheData.lua: 4 Large Brilliant Shards and
-- 2 Righteous Orbs; 2 Strange Dust. Major Health isn't, and nobody on Grukka's account knows it.)

local clients = {}
local function mk(name, class, opts2)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS, spells = SPELLS,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(opts2 or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local G = mk("Grukka Bonesaw", "WARRIOR", { bags = { [0] = { { id = 10940, count = 1 } } } })
local M = mk("Mira Dawnfeather", "PRIEST", { db = { characters = { ["Mira Dawnfeather"] = { name = "Mira Dawnfeather",
  class = "PRIEST", level = 60, guild = "Fantasy Force",
  professions = { { name = "Enchanting", skill = 300, max = 300 } },
  recipes = { Enchanting = { { id = CRUSADER, name = "Enchant Weapon - Crusader" },
    { id = STAMINA, name = "Enchant Bracer - Minor Stamina" } } } } } } })
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(240)
-- Vexa (offline, never a client here) shared that she knows Major Health
G.db().shared.crafters["Vexa Brewmoor"] = { class = "MAGE", updated = now, professions = { Enchanting = { skill = 300,
  recipes = { { id = HEALTH, name = "Enchant Chest - Major Health" } } } } }
G.ns.ff.ui.crafts = nil

local ff = G.ns.ff

-- ------------------------------------------------------------------ the API --
check(type(ff.trackMats) == "function" and type(ff.untrackMats) == "function" and type(ff.isMatsTracked) == "function",
  "ns.ff.trackMats, untrackMats and isMatsTracked are there")
check(ff.isMatsTracked(CRUSADER) == false, "nothing is tracked to start")
local ok, entry = ff.trackMats(CRUSADER, { on = "|cffa335ee|Hitem:12784::::::::60:::::|h[Arcanite Reaper]|h|r",
  prof = "Enchanting" })
check(ok == true and type(entry) == "table", "an enchant by its spell id is tracked: " .. tostring(entry))
check(entry.name == "Enchant Weapon - Crusader" and #entry.reagents == 2, "with its name and what it takes: "
  .. FakeGame.serialize(entry))
check(ff.isMatsTracked(CRUSADER) == true and ff.isMatsTracked("Enchant Weapon - Crusader") == true
  and ff.isMatsTracked("|cff71d5ff|Hspell:20034|h[Enchant Weapon - Crusader]|h|r") == true,
  "isMatsTracked knows it by its spell id, its name and its link")
check(ff.isMatsTracked(STAMINA) == false, "and only it")
-- nobody in the guild has shared the recipe: false and why
local no1, why1 = ff.trackMats(99999, { prof = "Enchanting" })
check(no1 == false and why1 == "No guild enchanter has shared this recipe yet.", "an unknown enchant: " .. tostring(why1))
local no2, why2 = ff.trackMats("Thorium Grenade")
check(no2 == false and why2 == "No guild crafter has shared this recipe yet.", "an unknown craft: " .. tostring(why2))
-- a crafter knows it but nobody knows what it takes: never a guess
local no3, why3 = ff.trackMats(HEALTH, { prof = "Enchanting" })
check(no3 == false and why3 == "Its reagents aren't known yet.", "reagents unknown: " .. tostring(why3))
check(ff.isMatsTracked(HEALTH) == false, "and it isn't tracked")
-- untracking
check(ff.untrackMats(CRUSADER) == true and ff.isMatsTracked(CRUSADER) == false, "untrackMats takes it off")
check(ff.untrackMats(CRUSADER) == false, "untracking what isn't tracked says so")
