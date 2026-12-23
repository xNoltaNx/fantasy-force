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
  [11175] = { name = "Greater Nether Essence", quality = 2, icon = 132869 },
  [11178] = { name = "Large Radiant Shard", quality = 3, icon = 132875 },
  [11176] = { name = "Dream Dust", quality = 1, icon = 132855 },
  [249409] = { name = "Runic Oil", quality = 1, icon = 134711 },
  [249430] = { name = "Arcane Essence", quality = 2, icon = 132868 },
  [15993] = { name = "Thorium Grenade", quality = 1, icon = 133715 },
  [18330] = { name = "Arcanum of Focus", quality = 3, icon = 134075 },
  [18333] = { name = "Libram of Focus", quality = 2, icon = 133738 },
  [18335] = { name = "Pristine Black Diamond", quality = 3, icon = 134112 },
  [16735] = { name = "Bracers of Valor", quality = 4 }, [12784] = { name = "Arcanite Reaper", quality = 3 } }
local CRUSADER, STAMINA, HEALTH = 20034, 7457, 20026
local NECK_SP, NECK_HEAL = 1249057, 1249058
local SPELLS = { [CRUSADER] = { name = "Enchant Weapon - Crusader", icon = 135913 },
  [STAMINA] = { name = "Enchant Bracer - Minor Stamina", icon = 135913 },
  [HEALTH] = { name = "Enchant Chest - Major Health", icon = 135913 },
  [NECK_HEAL] = { name = "Enchant Necklace - Healing Power", icon = 135913 } }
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
local M = mk("Mira Dawnfeather", "PRIEST", { profs = { { name = "Enchanting", skill = 300, max = 300 } },
  db = { characters = { ["Mira Dawnfeather"] = { name = "Mira Dawnfeather",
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
-- nobody in the guild has shared the recipe and it's not in the catalogue: false and why
local no1, why1 = ff.trackMats(99999, { prof = "Enchanting" })
check(no1 == false and why1 == "No guild enchanter has shared this recipe yet.", "an unknown enchant: " .. tostring(why1))
local no2, why2 = ff.trackMats("Imaginary Moon Wand")
check(no2 == false and why2 == "No guild crafter has shared this recipe yet.", "an unknown craft: " .. tostring(why2))
-- a crafter knows it but nobody knows what it takes: never a guess
local no3, why3 = ff.trackMats(HEALTH, { prof = "Enchanting" })
check(no3 == false and why3 == "Its reagents aren't known yet.", "reagents unknown: " .. tostring(why3))
check(ff.isMatsTracked(HEALTH) == false, "and it isn't tracked")
-- untracking
check(ff.untrackMats(CRUSADER) == true and ff.isMatsTracked(CRUSADER) == false, "untrackMats takes it off")
check(ff.untrackMats(CRUSADER) == false, "untracking what isn't tracked says so")

-- ------------------------------------------------------------- the tracker --
-- What the tracker shows, top to bottom: { text, fs (the font string), frame (the frame it's on) }, shown ones only.
local function tracker(c) return c.env.FantasyForceMatTracker end
local function shownLines(c)
  local out = {}
  local function visit(f)
    if not f:IsVisible() then return end
    for _, r in ipairs(f._regions) do
      if r._kind == "FontString" and r._shown and tostring(r._text or "") ~= "" then
        local l, b, _, h = FakeGame.rect(c, r)
        out[#out + 1] = { text = tostring(r._text), fs = r, frame = f, top = b and (b + h) or 0, left = l or 0 }
      end
    end
    for _, ch in ipairs(f._children) do visit(ch) end
  end
  if tracker(c) then visit(tracker(c)) end
  table.sort(out, function(a, b) if a.top ~= b.top then return a.top > b.top end return a.left < b.left end)
  return out
end
local function lineWith(c, text)
  for _, l in ipairs(shownLines(c)) do
    if l.text:find(text, 1, true) then return l end
  end
end
local function allText(c)
  local t = {}
  for _, l in ipairs(shownLines(c)) do t[#t + 1] = l.text end
  return table.concat(t, " | ")
end
local function bagsChanged(c)
  c.fire("BAG_UPDATE")
  c.fire("BAG_UPDATE_DELAYED")
  run(1)
end

check(not tracker(G) or not tracker(G):IsShown(), "with nothing tracked, no tracker")
-- Minor Stamina, three of them: 2 Strange Dust each, 6 in all; Grukka carries 1
check(ff.trackMats("Enchant Bracer - Minor Stamina", { qty = 3, on = 16735 }), "tracked by its name")
run(1)
check(tracker(G) and tracker(G):IsShown(), "the tracker shows")
check(lineWith(G, "Mats"), "headed Mats, like the game's Quests and Professions: " .. allText(G))
check(lineWith(G, "Enchant Bracer - Minor Stamina"), "the craft's name: " .. allText(G))
check(lineWith(G, "For ") and lineWith(G, "For ").text:find("Bracers of Valor", 1, true), "and the gear it's for: " .. allText(G))
local dust = lineWith(G, "Strange Dust")
check(dust and dust.text == "1/6 Strange Dust", "each reagent as have/need, the need for all three: " .. allText(G))
local normal = dust.fs._color
check(normal and math.abs(normal[1] - 0.8) < 0.01, "in the tracker's own grey: " .. FakeGame.serialize(normal))
-- its icon beside it
local icon
for _, r in ipairs(dust.frame._regions) do if r._kind == "Texture" and r._texture == 132858 and r._shown then icon = r end end
check(icon, "with the reagent's icon")
-- the bags change: the count follows
G.opts.bags[0][1].count = 4
bagsChanged(G)
check(lineWith(G, "Strange Dust").text == "4/6 Strange Dust", "looting some ticks it up: " .. allText(G))
-- the bank counts too, where the game gives it (GetItemCount's bank count)
G.opts.bank = { { id = 10940, count = 2 } }
bagsChanged(G)
dust = lineWith(G, "Strange Dust")
check(dust.text == "6/6 Strange Dust |cff8ecae6(2 in bank)|r", "and the bank's, tagged as in bank: " .. allText(G))
-- enough: done-coloured and ticked, as the game's tracker does it
local done = dust.fs._color
check(done and math.abs(done[1] - 0.6) < 0.01, "done-coloured once there's enough: " .. FakeGame.serialize(done))
local tick
for _, r in ipairs(dust.frame._regions) do if r._atlas == "ui-questtracker-tracker-check" and r._shown then tick = r end end
check(tick, "with the game's tracker tick")

-- ------------------------------------------------------- everything in hand --
-- Minor Stamina has all it takes (with 2 sitting in bank): says so plainly, and still offers Ask Mira
check(lineWith(G, "All mats ready (in bank)"), "everything ready with bank mats, said plainly: " .. allText(G))
local askBtn = lineWith(G, "Ask Mira")
check(askBtn and askBtn.frame:IsVisible(), "with Ask, for its crafter: " .. allText(G))
-- Crusader, asked for Mira by name, needs 4 Large Brilliant Shards and 2 Righteous Orbs: nothing yet, so no Ask for it
local ok2, crus = ff.trackMats(CRUSADER, { on = 12784, crafter = "Mira", prof = "Enchanting" })
check(ok2 and crus.crafter == "Mira Dawnfeather", "the crafter is kept by their full name: " .. FakeGame.serialize(crus))
run(1)
check(lineWith(G, "0/4 Large Brilliant Shard") and lineWith(G, "0/2 Righteous Orb"), "Crusader's lines: " .. allText(G))
local readies = 0
for _, l in ipairs(shownLines(G)) do if l.text == "All mats ready (in bank)" then readies = readies + 1 end end
check(readies == 1, "only Minor Stamina is ready: " .. allText(G))
-- Ask: a request to Mira for three, with the mats, saying what it's for
FakeGame.click(G, askBtn.frame)
run(10)
local id = G.ns.Sync.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. STAMINA)
local req = G.db().requests[id]
check(req and req.mats == true and req.to == "Mira Dawnfeather" and req.qty == 3 and req.note == "On Bracers of Valor",
  "Ask makes the request: mats ready, to Mira, three, for the bracers: " .. FakeGame.serialize(req))
check(M.db().requests[id] and M.db().requests[id].state == "open", "and it reaches Mira")
check(lineWith(G, "Asked Mira Dawnfeather") and not lineWith(G, "Ask Mira"), "the tracker says who was asked: " .. allText(G))
check(ff.isMatsTracked(STAMINA), "asked, it stays tracked")
-- Mira takes it, then makes it: once made it drops off
M.ns.ff.asks.set(id, "claimed")
run(10)
check(lineWith(G, "Mira Dawnfeather will make it"), "taken: " .. allText(G))
check(ff.isMatsTracked(STAMINA), "taken, it stays tracked")
M.ns.ff.asks.set(id, "done")
run(10)
check(not ff.isMatsTracked(STAMINA) and not lineWith(G, "Minor Stamina"), "made, it drops off: " .. allText(G))
check(lineWith(G, "Crusader"), "and the rest stay: " .. allText(G))

-- ------------------------------------------------------- where to get it --
-- The bank alt, Orla, holds 2 Large Brilliant Shards and 30 Strange Dust; Mira can disenchant (shards come from that)
G.db().bank = { source = "alt", by = "Orla Tidesong", updated = now, tabs = { { name = "Bags",
  items = { { id = 14344, count = 2 }, { id = 10940, count = 30 } } } } }
G.ns.tithe.changed()
run(2)
local tt = G.tooltip
local function tipText()
  local t = { tostring(tt._text) }
  for _, l in ipairs(tt._lines) do t[#t + 1] = tostring(l) end
  return table.concat(t, "\n")
end
local shard = lineWith(G, "Large Brilliant Shard")
shard.frame._scripts.OnEnter(shard.frame)
local tip = tipText()
check(tt:IsShown() and tt._text == "Large Brilliant Shard", "hovering a reagent shows it: " .. tip)
check(tip:find("Where to get it", 1, true), "and where to get it: " .. tip)
check(tip:find("Guild bank  2", 1, true), "how many the guild bank holds: " .. tip)
check(tip:find("Mira Dawnfeather", 1, true) and tip:find("Disenchant", 1, true), "who can disenchant for it: " .. tip)
check(tip:find("Click to ask the guild bank", 1, true), "and that a click asks the bank: " .. tip)
check(math.abs(shard.fs._color[1] - 1) < 0.01, "the line lights while hovered, as the game's do")
shard.frame._scripts.OnLeave(shard.frame)
check(not tt:IsShown(), "and the tooltip goes when the mouse does")
local orb = lineWith(G, "Righteous Orb")
orb.frame._scripts.OnEnter(orb.frame)
tip = tipText()
check(tip:find("Guild bank  none", 1, true) and not tip:find("Click to ask", 1, true),
  "the bank has none: it says so, and offers no ask: " .. tip)
orb.frame._scripts.OnLeave(orb.frame)
-- a click on a missing reagent the bank holds: ask it for what's missing, as far as it goes
FakeGame.click(G, shard.frame, "LeftButton")
local pop = G.ns.matTrack.pop
check(pop and pop:IsShown() and pop.title:GetText() == "Ask the guild bank" and pop.what:GetText() == "2 Large Brilliant Shard",
  "a click offers to ask the guild bank for the 2 it holds: " .. tostring(pop and pop.what:GetText()))
FakeGame.click(G, pop.ok)
run(2)
local ask = G.db().tithes[G.ns.Sync.titheId("ask", "Grukka Bonesaw", 14344)]
check(ask and ask.bank and ask.state == "open" and ask.qty == 2, "Ask is the Tithe's ask of the guild bank: "
  .. FakeGame.serialize(ask))
check(not pop:IsShown(), "and the offer closes")
check(lineWith(G, "Asked the guild bank for 2"), "the tracker says so: " .. allText(G))
-- shift-click links it, as the game does
G.shift = true
orb = lineWith(G, "Righteous Orb") -- (the result line above moved the lines down)
FakeGame.click(G, orb.frame, "LeftButton")
G.shift = false
local said = G.ns.AccentChat.describeLine()
check(tostring(said):find("Righteous Orb", 1, true), "shift-click links it (in the addon's chat line): " .. tostring(said))

-- --------------------------------------------------------- per character --
-- It collapses like the game's tracker: the header alone
FakeGame.click(G, tracker(G).header.button)
check(lineWith(G, "Mats") and not lineWith(G, "Crusader"), "collapsed, the header alone: " .. allText(G))
local function relogin(c, name, charDB, extra)
  for i, o in ipairs(clients) do if o == c then table.remove(clients, i) break end end
  local opts = { db = c.db(), charDB = charDB, bags = c.opts.bags, bank = c.opts.bank }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local n = mk(name, "WARRIOR", opts)
  n.fire("PLAYER_LOGIN")
  n.fire("PLAYER_ENTERING_WORLD")
  n.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return n
end
-- another character on the same account has its own (none)
local Alt = relogin(G, "Grukka Twohands", {})
check(Alt.ns.ff.isMatsTracked(CRUSADER) == false and not (tracker(Alt) and tracker(Alt):IsShown()),
  "another character on the account tracks nothing of Grukka's")
-- Grukka again, after a reload: still tracked, still collapsed; open it again
G = relogin(Alt, "Grukka Bonesaw", G.env.FantasyForceCharDB, { questTracker = 140 })
ff = G.ns.ff
check(ff.isMatsTracked(CRUSADER) and tracker(G):IsShown() and not lineWith(G, "Crusader"), "kept per character, collapsed: "
  .. allText(G))
FakeGame.click(G, tracker(G).header.button)
check(lineWith(G, "Crusader"), "and open again: " .. allText(G))

-- ----------------------------------------------------- by the quest tracker --
-- under the quest tracker's last line, at its left edge; never anchored to it or written on
local ot = G.env.ObjectiveTrackerFrame
local otL, otB, _, otH = FakeGame.rect(G, ot)
local nl, nb = FakeGame.rect(G, ot.NineSlice)
local tl, tb, _, th = FakeGame.rect(G, tracker(G))
check(math.abs(tl - otL) < 1 and math.abs((tb + th) - nb) < 1, "under the quest tracker's quests: "
  .. FakeGame.serialize({ tl, tb + th, otL, nb }))
for i = 1, tracker(G):GetNumPoints() do
  local _, rel = tracker(G):GetPoint(i)
  check(rel == G.env.UIParent, "placed on the screen, not anchored to the game's tracker")
end
G.questTracker(0) -- no quests: the game hides its tracker; ours moves up to where it starts
FakeGame.update(G, 1)
tl, tb, _, th = FakeGame.rect(G, tracker(G))
check(math.abs((tb + th) - (otB + otH)) < 1, "with no quests, at the quest tracker's top")

-- ------------------------------------------------------ the guild window --
local cw = ff.views.Crafts
ff.panel.open("Crafts")
run(1)
local function detailLine(e, label)
  for _, l in ipairs(cw.describe(cw, e).lines) do
    if l.button and l.button.label == label then return l end
  end
end
local byKey = G.ns.matTrack.crafts().byKey
local stam = byKey["Enchanting#s" .. STAMINA]
local trackLine = detailLine(stam, "Track mats")
check(trackLine and trackLine.text == "Need the mats?", "beside Request, Track mats: " .. FakeGame.serialize(trackLine))
trackLine.button.onClick()
run(1)
check(ff.isMatsTracked(STAMINA) and lineWith(G, "Minor Stamina"), "it tracks the recipe's mats: " .. allText(G))
local untrack = detailLine(stam, "Untrack")
check(untrack and untrack.text == "Tracking its mats", "and says so, with Untrack: " .. FakeGame.serialize(untrack))
untrack.button.onClick()
check(not ff.isMatsTracked(STAMINA), "Untrack stops it")
local unknown = detailLine(byKey["Enchanting#s" .. HEALTH], "Track mats")
check(unknown and unknown.button.enabled == false and unknown.text == "Its reagents aren't known yet.",
  "a recipe whose reagents nobody knows can't be tracked, and says why: " .. FakeGame.serialize(unknown))

-- ------------------------------------------------------------------- the X --
-- Each tracked craft's name has a small X on its right, in the tracker's look (the game's close atlas, gold as the
-- names), quiet until hovered: a click stops tracking that craft, and the rest move up at once. The name's own clicks
-- stay as they were.
check(ff.trackMats("Enchant Bracer - Minor Stamina", { qty = 1 }) and ff.trackMats(CRUSADER, { prof = "Enchanting" }),
  "two crafts tracked")
run(1)
local MT = G.ns.matTrack
local f = tracker(G)
local n = #MT.data().list
check(n >= 2, "two or more: " .. n)
local b1, b2 = f.blocks[1], f.blocks[2]
local x1 = b1.close
check(x1 and x1:IsVisible() and x1.icon._atlas == "uitools-icon-close", "the first craft's name has its X, the game's close: "
  .. tostring(x1 and x1.icon._atlas))
check(x1:GetLeft() >= b1.head:GetRight() and x1:GetRight() <= f:GetRight() and math.abs(x1:GetTop() - b1.head:GetTop()) <= 2,
  "on its right, level with it, inside the tracker")
check(x1:GetWidth() <= 16, "small: " .. x1:GetWidth())
check(x1:GetAlpha() <= 0.5, "quiet: " .. x1:GetAlpha())
x1._scripts.OnEnter(x1)
check(x1:GetAlpha() == 1, "lit under the mouse")
x1._scripts.OnLeave(x1)
b1.head._scripts.OnEnter(b1.head)
check(x1:GetAlpha() == 1, "and while its name is hovered")
b1.head._scripts.OnLeave(b1.head)
check(x1:GetAlpha() <= 0.5, "quiet again")
local firstKey, secondName, firstTop = MT.data().list[1].key, b2.head.text._text, b1.head:GetTop()
FakeGame.click(G, x1)
check(#MT.data().list == n - 1 and MT.byKey(firstKey) == nil, "its X stops tracking it")
check(f.blocks[1].head.text._text == secondName and f.blocks[1].head:GetTop() == firstTop,
  "the next moves up at once: " .. tostring(f.blocks[1].head.text._text))
-- the name's own click: still opens it in the guild window
FakeGame.click(G, f.blocks[1].head, "LeftButton")
check(G.ns.ff.panel.frame and G.ns.ff.panel.frame:IsShown() and G.ns.ff.panel.current == "Crafts", "the name still opens it")
G.slash("crafts")
for _, t in ipairs(MT.data().list) do ff.untrackMats(t.spell or t.item or t.name) end
for _, t in ipairs(MT.data().list) do ff.untrackMats(t.spell or t.item or t.name) end
run(1)

-- ---------------------------------------------------------------- /ff track --
local n0 = #G.chat
G.slash("track Enchant Bracer - Minor Stamina")
check(ff.isMatsTracked(STAMINA), "/ff track <name> tracks it")
check(tostring(G.chat[#G.chat]):find("Enchant Bracer - Minor Stamina", 1, true), "and says so: " .. tostring(G.chat[#G.chat]))
G.slash("track |cff71d5ff|Hspell:20026|h[Enchant Chest - Major Health]|h|r")
check(tostring(G.chat[#G.chat]):find("Its reagents aren't known yet.", 1, true), "a link it can't track says why: "
  .. tostring(G.chat[#G.chat]))
G.slash("untrack Enchant Bracer - Minor Stamina")
check(not ff.isMatsTracked(STAMINA) and #G.chat > n0, "/ff untrack stops it")

-- ------------------------------------------ unshared recipes (catalogue & explicit reagents) --
-- 1. Formula enchant from TitheData.lua with ZERO guild enchanters having it (Beneris Neck Spell Power)
local okNeck, neck = ff.trackMats(NECK_SP, { prof = "Enchanting", name = "Enchant Necklace - Spell Power" })
check(okNeck == true and type(neck) == "table", "unshared catalogue enchant tracks: " .. tostring(neck))
check(neck.name == "Enchant Necklace - Spell Power" and neck.prof == "Enchanting" and neck.spell == NECK_SP,
  "catalogue enchant fields: " .. FakeGame.serialize(neck))
check(#neck.reagents == 5, "all 5 reagents from TitheData.lua: " .. FakeGame.serialize(neck.reagents))
local wantNeck = { [11175] = 5, [11178] = 2, [11176] = 8, [249409] = 2, [249430] = 2 }
for _, r in ipairs(neck.reagents) do
  check(wantNeck[r.item] == r.count, "neck reagent " .. tostring(r.item) .. " x" .. tostring(r.count))
end
-- Put all 5 reagents in bags: shows "All mats in hand" with NO Ask button (no guild enchanter knows it yet)
local savedBags0 = G.opts.bags[0]
G.opts.bags[0] = {
  { id = 11175, count = 5 }, { id = 11178, count = 2 }, { id = 11176, count = 8 },
  { id = 249409, count = 2 }, { id = 249430, count = 2 },
}
bagsChanged(G)
check(lineWith(G, "All mats in hand"), "unshared enchant ready says All mats in hand: " .. allText(G))
check(not lineWith(G, "Ask "), "no Ask button when no guild enchanter knows it: " .. allText(G))
-- Once Mira (online) later shares Enchant Necklace - Spell Power, Ask Mira appears automatically!
G.db().shared.crafters["Mira Dawnfeather"].professions.Enchanting.recipes[#G.db().shared.crafters["Mira Dawnfeather"].professions.Enchanting.recipes + 1] = {
  id = NECK_SP, name = "Enchant Necklace - Spell Power"
}
G.ns.ff.ui.crafts = nil
G.ns.tithe.changed()
G.ns.matTrack.redraw()
check(lineWith(G, "Ask Mira"), "Ask Mira appears once a guild enchanter shares it: " .. allText(G))
-- Clean up Mira's added recipe and bags
table.remove(G.db().shared.crafters["Mira Dawnfeather"].professions.Enchanting.recipes)
G.ns.ff.ui.crafts = nil
G.ns.tithe.changed()
G.opts.bags[0] = savedBags0
check(ff.untrackMats(NECK_SP) == true and not ff.isMatsTracked(NECK_SP), "unshared enchant untracks cleanly")
run(1)

-- 2. Specific crafter requested who doesn't know an unshared catalogue recipe -> still returns crafter error
local noCrafter, whyCrafter = ff.trackMats(NECK_SP, { prof = "Enchanting", name = "Enchant Necklace - Spell Power", crafter = "Mira" })
check(noCrafter == false and whyCrafter == "Mira Dawnfeather can't make that, as far as the guild knows.",
  "specific crafter error preserved: " .. tostring(whyCrafter))

-- 3. Tracking by spell ID alone when C_Spell.GetSpellName resolves the name in TitheData.lua
local okHeal, heal = ff.trackMats(NECK_HEAL, { prof = "Enchanting" })
check(okHeal == true and type(heal) == "table" and heal.name == "Enchant Necklace - Healing Power" and #heal.reagents > 0,
  "tracked by spell ID alone via spell name lookup: " .. FakeGame.serialize(heal))
check(ff.untrackMats(NECK_HEAL) == true, "untracked spell-only catalogue enchant")

-- 4. /ff track on unshared catalogue recipes (Enchant Necklace - Spell Power & Thorium Grenade)
G.slash("track Enchant Necklace - Spell Power")
check(ff.isMatsTracked("Enchant Necklace - Spell Power"), "/ff track unshared enchant works")
-- Verify crafter discovery works even when tracked by name (key has #n... while guild entry has #s...)
G.db().shared.crafters["Mira Dawnfeather"].professions.Enchanting.recipes[#G.db().shared.crafters["Mira Dawnfeather"].professions.Enchanting.recipes + 1] = {
  id = NECK_SP, name = "Enchant Necklace - Spell Power"
}
G.ns.ff.ui.crafts = nil
G.ns.tithe.changed()
check(G.ns.matTrack.crafterFor(G.ns.matTrack.find("Enchant Necklace - Spell Power")) == "Mira Dawnfeather",
  "crafterFor discovers guild crafter by name even when tracked without spell id")
table.remove(G.db().shared.crafters["Mira Dawnfeather"].professions.Enchanting.recipes)
G.ns.ff.ui.crafts = nil
G.ns.tithe.changed()
G.slash("untrack Enchant Necklace - Spell Power")
check(not ff.isMatsTracked("Enchant Necklace - Spell Power"), "/ff untrack unshared enchant works")

G.slash("track Thorium Grenade")
check(ff.isMatsTracked("Thorium Grenade") and ff.isMatsTracked(15993), "/ff track Thorium Grenade works from catalogue")
G.slash("untrack Thorium Grenade")
check(not ff.isMatsTracked(15993), "/ff untrack Thorium Grenade works")

-- 5. CharPanel.trackEnchant end-to-end: unshared formula enchant (Beneris Neck SP) & unshared item enchant / libram
local CP = G.ns.char
local neckData
for _, e in ipairs(G.ns.charData.ENCHANTS.neck) do
  if e.spell == NECK_SP then neckData = e break end
end
check(neckData ~= nil, "Beneris Neck Spell Power exists in CharData")
CP.tipRow = nil
CP.trackEnchant({ data = neckData })
check(ff.isMatsTracked(NECK_SP) == true, "CharPanel.trackEnchant tracks unshared formula enchant")
CP.trackEnchant({ data = neckData })
check(ff.isMatsTracked(NECK_SP) == false, "CharPanel.trackEnchant untracks unshared formula enchant")

local arcanumData
for _, e in ipairs(G.ns.charData.ENCHANTS.head) do
  if e.item == 18330 then arcanumData = e break end
end
check(arcanumData ~= nil, "Arcanum of Focus exists in CharData")
CP.trackEnchant({ data = arcanumData })
check(ff.isMatsTracked(18330) == true, "CharPanel.trackEnchant tracks unshared item enchant / libram")
local arcTracked = G.ns.matTrack.find(18330)
check(arcTracked and arcTracked.name == "Arcanum of Focus" and #arcTracked.reagents >= 2,
  "arcanum tracked with its libram and reagents: " .. FakeGame.serialize(arcTracked))
CP.trackEnchant({ data = arcanumData })
check(ff.isMatsTracked(18330) == false, "CharPanel.trackEnchant untracks unshared item enchant / libram")
run(1)

-- 6. Self-crafted ProfStudio tracking: opts.reagents fallback on guild entry lacking cached reagents + opts.selfCraft
-- Major Health (HEALTH) is shared by Vexa with unknown reagents in guild DB; passing opts.reagents tracks it cleanly!
local okSelf, selfT = ff.trackMats(HEALTH, {
  prof = "Enchanting",
  name = "Enchant Chest - Major Health",
  selfCraft = true,
  reagents = { { id = 10940, count = 1 } },
})
check(okSelf == true and type(selfT) == "table" and selfT.selfCraft == true and selfT.crafter == nil,
  "opts.reagents fallback + selfCraft tracks guild recipe lacking cached reagents: " .. FakeGame.serialize(selfT))
run(1)
-- Grukka has Strange Dust (10940) in bags/bank -> selfCraft shows "All mats in hand: you can make it" and NO Ask button!
check(lineWith(G, "All mats in hand: you can make it"),
  "selfCraft ready status says 'All mats in hand: you can make it': " .. allText(G))
check(not lineWith(G, "Ask "), "selfCraft never offers an Ask button: " .. allText(G))
check(ff.untrackMats(HEALTH) == true and not ff.isMatsTracked(HEALTH), "selfCraft tracked recipe untracks cleanly")
run(1)

-- ------------------------------------------ shift-click: Auction House vs chat --
do
  local MT = G.ns.matTrack
  check(type(MT.plainName) == "function", "M.plainName exists")
  check(type(MT.auctionHouseOpen) == "function", "M.auctionHouseOpen exists")
  check(type(MT.searchAuctionHouse) == "function", "M.searchAuctionHouse exists")
  check(type(MT.shiftLink) == "function", "M.shiftLink exists")

  -- plainName extracts plain names from links and coloured strings, falling back cleanly
  check(MT.plainName("|cff1eff00|Hitem:12811::::::::60:::::|h[Righteous Orb]|h|r") == "Righteous Orb",
    "plainName strips item hyperlink")
  check(MT.plainName("|cffa335eeArcanite Reaper|r") == "Arcanite Reaper",
    "plainName strips color codes")
  check(MT.plainName(nil, "Strange Dust") == "Strange Dust",
    "plainName uses fallback when link is nil")
  check(MT.plainName("", "  Dream Dust  ") == "Dream Dust",
    "plainName trims fallback")

  -- Track Crusader on Arcanite Reaper (reagents: Large Brilliant Shard, Righteous Orb)
  check(ff.trackMats(CRUSADER, { on = 12784, prof = "Enchanting" }), "track Crusader for AH shift-click tests")
  run(1)
  if G.ns.AccentChat and G.ns.AccentChat.line and G.ns.AccentChat.line.close then
    G.ns.AccentChat.line.close()
  end

  -- 1. Modern / Forever AuctionHouseFrame open & visible, chat closed -> searches AH via SearchBar, does NOT open AccentChat
  local searchedText, started = nil, 0
  local modernAH = {
    _vis = true,
    IsVisible = function(self) return self._vis end,
    SearchBar = {
      SetSearchText = function(_, txt) searchedText = txt end,
      StartSearch = function() started = started + 1 end,
    },
  }
  G.env.AuctionHouseFrame = modernAH
  G.env.AuctionFrame = nil
  check(MT.auctionHouseOpen() == true, "auctionHouseOpen true when AuctionHouseFrame is visible")

  -- Reagent tooltip hints AH search while AH is open
  local function curTipText()
    local cur = G.tooltip
    local t = { tostring(cur._text) }
    for _, l in ipairs(cur._lines) do t[#t + 1] = tostring(l) end
    return table.concat(t, "\n")
  end
  local orbLine = lineWith(G, "Righteous Orb")
  check(orbLine ~= nil, "Righteous Orb reagent line shown")
  orbLine.frame._scripts.OnEnter(orbLine.frame)
  local ahTip = curTipText()
  check(ahTip:find("Shift-click to search the Auction House", 1, true),
    "reagent tooltip mentions AH search when AH is open: " .. ahTip)
  orbLine.frame._scripts.OnLeave(orbLine.frame)

  G.shift = true
  FakeGame.click(G, orbLine.frame, "LeftButton")
  G.shift = false
  check(searchedText == "Righteous Orb" and started == 1,
    "modern AH search receives plain reagent name and starts search: " .. tostring(searchedText) .. " #" .. tostring(started))
  check(G.ns.AccentChat.describeLine() == nil,
    "modern AH shift-click does NOT open AccentChat: " .. tostring(G.ns.AccentChat.describeLine()))

  -- SearchBar.SearchBox.SetText fallback when SearchBar.SetSearchText is absent
  local boxText, boxStarted = nil, 0
  modernAH.SearchBar = {
    SearchBox = { SetText = function(_, txt) boxText = txt end },
    StartSearch = function() boxStarted = boxStarted + 1 end,
  }
  local shardLine = lineWith(G, "Large Brilliant Shard")
  G.shift = true
  FakeGame.click(G, shardLine.frame, "LeftButton")
  G.shift = false
  check(boxText == "Large Brilliant Shard" and boxStarted == 1,
    "modern AH SearchBox fallback works: " .. tostring(boxText) .. " #" .. tostring(boxStarted))
  check(G.ns.AccentChat.describeLine() == nil, "SearchBox fallback does not open AccentChat")

  -- Craft header & "For" gear line shift-click into modern AH
  searchedText, started = nil, 0
  modernAH.SearchBar = {
    SetSearchText = function(_, txt) searchedText = txt end,
    StartSearch = function() started = started + 1 end,
  }
  local headLine = lineWith(G, "Enchant Weapon - Crusader")
  G.shift = true
  FakeGame.click(G, headLine.frame, "LeftButton")
  G.shift = false
  check(searchedText == "Enchant Weapon - Crusader" and started == 1,
    "craft header shift-click searches AH: " .. tostring(searchedText) .. " #" .. tostring(started))
  check(G.ns.AccentChat.describeLine() == nil, "craft header AH shift-click does not open AccentChat")

  local forLine = lineWith(G, "For ")
  G.shift = true
  FakeGame.click(G, forLine.frame, "LeftButton")
  G.shift = false
  check(searchedText == "Arcanite Reaper" and started == 2,
    "For gear line shift-click searches AH: " .. tostring(searchedText) .. " #" .. tostring(started))
  check(G.ns.AccentChat.describeLine() == nil, "For gear AH shift-click does not open AccentChat")

  -- Uncached reagent (itemLink returns nil) still searches AH using r.name
  check(ff.trackMats(HEALTH, { prof = "Enchanting", name = "Enchant Chest - Major Health", selfCraft = true,
    reagents = { { item = 999991, count = 1, name = "Uncached Widget" } } }), "track uncached reagent craft")
  run(1)
  local uncachedLine = lineWith(G, "Uncached Widget")
  check(uncachedLine ~= nil, "Uncached Widget line shown")
  searchedText, started = nil, 0
  G.shift = true
  FakeGame.click(G, uncachedLine.frame, "LeftButton")
  G.shift = false
  check(searchedText == "Uncached Widget" and started == 1,
    "uncached reagent falls back to r.name for AH search: " .. tostring(searchedText) .. " #" .. tostring(started))
  check(ff.untrackMats(HEALTH) == true, "untrack uncached reagent craft")
  run(1)
  orbLine = lineWith(G, "Righteous Orb")

  -- Direct AuctionHouseFrame.SetSearchText fallback
  local directText = nil
  G.env.AuctionHouseFrame = {
    IsShown = function() return true end,
    SetSearchText = function(_, txt) directText = txt end,
  }
  G.shift = true
  FakeGame.click(G, orbLine.frame, "LeftButton")
  G.shift = false
  check(directText == "Righteous Orb", "AuctionHouseFrame.SetSearchText fallback works: " .. tostring(directText))
  check(G.ns.AccentChat.describeLine() == nil, "direct AH SetSearchText does not open AccentChat")

  -- 2. Classic AuctionFrame + BrowseName open & visible -> sets BrowseName and triggers AuctionFrameBrowse_Search
  G.env.AuctionHouseFrame = nil
  local classicText, classicSearched = nil, 0
  G.env.AuctionFrame = {
    _vis = true,
    IsVisible = function(self) return self._vis end,
  }
  G.env.BrowseName = { SetText = function(_, txt) classicText = txt end }
  G.env.AuctionFrameBrowse_Search = function() classicSearched = classicSearched + 1 end
  check(MT.auctionHouseOpen() == true, "auctionHouseOpen true when Classic AuctionFrame is visible")
  G.shift = true
  FakeGame.click(G, orbLine.frame, "LeftButton")
  G.shift = false
  check(classicText == "Righteous Orb" and classicSearched == 1,
    "classic AH sets BrowseName and triggers AuctionFrameBrowse_Search: " .. tostring(classicText) .. " #" .. tostring(classicSearched))
  check(G.ns.AccentChat.describeLine() == nil, "classic AH shift-click does not open AccentChat")

  -- 3. AuctionHouseFrame open AND AccentChat already open/focused -> links into AccentChat instead of hijacking to AH
  G.env.AuctionFrame = nil
  G.env.BrowseName = nil
  G.env.AuctionFrameBrowse_Search = nil
  searchedText, started = nil, 0
  modernAH._vis = true
  G.env.AuctionHouseFrame = modernAH
  G.ns.AccentChat.openLine("GUILD", nil, "LF ")
  check(G.ns.AccentChat.describeLine() ~= nil, "AccentChat is open")
  G.shift = true
  FakeGame.click(G, orbLine.frame, "LeftButton")
  G.shift = false
  check(searchedText == nil and started == 0,
    "when AccentChat is open, AH is NOT hijacked: " .. tostring(searchedText) .. " #" .. tostring(started))
  check(tostring(G.ns.AccentChat.describeLine()):find("Righteous Orb", 1, true),
    "when AccentChat is open, shift-click links into AccentChat: " .. tostring(G.ns.AccentChat.describeLine()))
  G.ns.AccentChat.line.close()

  -- Also when Blizzard's ChatEdit_GetActiveWindow is active, AH is NOT hijacked (and zero chat taint)
  G.activeChatBox = { _fakeActive = true }
  G.shift = true
  FakeGame.click(G, orbLine.frame, "LeftButton")
  G.shift = false
  G.activeChatBox = nil
  check(searchedText == nil and started == 0,
    "when ChatEdit_GetActiveWindow is active, AH is NOT hijacked")
  check(tostring(G.ns.AccentChat.describeLine()):find("Righteous Orb", 1, true),
    "falls back cleanly to AccentChat without tainting Blizzard chat")
  G.ns.AccentChat.line.close()

  -- 4. AH closed -> shift-click links into AccentChat as before, and tooltip has no AH hint
  modernAH._vis = false
  check(MT.auctionHouseOpen() == false, "auctionHouseOpen false when AuctionHouseFrame is hidden")
  orbLine.frame._scripts.OnEnter(orbLine.frame)
  local closedTip = curTipText()
  check(not closedTip:find("Auction House", 1, true),
    "reagent tooltip omits AH hint when AH is closed: " .. closedTip)
  orbLine.frame._scripts.OnLeave(orbLine.frame)

  G.shift = true
  FakeGame.click(G, orbLine.frame, "LeftButton")
  G.shift = false
  check(searchedText == nil and started == 0, "hidden AH is not searched")
  check(tostring(G.ns.AccentChat.describeLine()):find("Righteous Orb", 1, true),
    "with AH closed, shift-click links into AccentChat as before: " .. tostring(G.ns.AccentChat.describeLine()))
  G.ns.AccentChat.line.close()

  -- Clean up AH mock and tracked Crusader
  G.env.AuctionHouseFrame = nil
  check(ff.untrackMats(CRUSADER) == true, "untrack Crusader after AH shift-click tests")
  run(1)
end

-- ------------------------------------------ bank indicators on tracked mats --
do
  local savedBags0 = G.opts.bags[0]
  local savedBank = G.opts.bank

  -- Track a selfCraft recipe needing 5 Greater Nether Essence (11175)
  check(ff.trackMats(HEALTH, {
    prof = "Enchanting",
    name = "Enchant Chest - Major Health",
    selfCraft = true,
    reagents = { { item = 11175, count = 5 } },
  }), "track selfCraft recipe for bank indicator tests")

  -- 1. All mats in bank (bags=0, bank=5, need=5) -> "(in bank)" + "All mats ready (in bank)"
  G.opts.bags[0] = {}
  G.opts.bank = { { id = 11175, count = 5 } }
  bagsChanged(G)
  local line = lineWith(G, "Greater Nether Essence")
  check(line and line.text == "5/5 Greater Nether Essence |cff8ecae6(in bank)|r",
    "all in bank shows (in bank): " .. tostring(line and line.text))
  check(lineWith(G, "All mats ready (in bank)") and not lineWith(G, "All mats in hand"),
    "selfCraft with mats in bank shows 'All mats ready (in bank)': " .. allText(G))

  -- 2. Split bags + bank (bags=2, bank=3, need=5) -> "(3 in bank)" + "All mats ready (in bank)"
  G.opts.bags[0] = { { id = 11175, count = 2 } }
  G.opts.bank = { { id = 11175, count = 3 } }
  bagsChanged(G)
  line = lineWith(G, "Greater Nether Essence")
  check(line and line.text == "5/5 Greater Nether Essence |cff8ecae6(3 in bank)|r",
    "split bags+bank shows (3 in bank): " .. tostring(line and line.text))
  check(lineWith(G, "All mats ready (in bank)"),
    "split bags+bank status shows 'All mats ready (in bank)': " .. allText(G))

  -- 3. Enough in bags (bags=5, bank=10, need=5) -> NO "(in bank)" tag + "All mats in hand: you can make it"
  G.opts.bags[0] = { { id = 11175, count = 5 } }
  G.opts.bank = { { id = 11175, count = 10 } }
  bagsChanged(G)
  line = lineWith(G, "Greater Nether Essence")
  check(line and line.text == "5/5 Greater Nether Essence" and not line.text:find("in bank", 1, true),
    "enough in bags omits bank tag even when extras are in bank: " .. tostring(line and line.text))
  check(lineWith(G, "All mats in hand: you can make it"),
    "enough in bags keeps 'All mats in hand: you can make it': " .. allText(G))

  -- 4. Partial missing with some in bank (bags=1, bank=2, need=5) -> "3/5 ... (2 in bank)"
  G.opts.bags[0] = { { id = 11175, count = 1 } }
  G.opts.bank = { { id = 11175, count = 2 } }
  bagsChanged(G)
  line = lineWith(G, "Greater Nether Essence")
  check(line and line.text == "3/5 Greater Nether Essence |cff8ecae6(2 in bank)|r",
    "partial missing with bank shows 3/5 ... (2 in bank): " .. tostring(line and line.text))
  check(not lineWith(G, "All mats"), "partial missing has no ready status: " .. allText(G))

  check(ff.untrackMats(HEALTH) == true, "untrack selfCraft bank test recipe")

  -- 5. Crafter recipe with all mats in bank keeps Ask button intact beside "All mats ready (in bank)"
  check(ff.trackMats(STAMINA, { qty = 1, prof = "Enchanting" }), "track Minor Stamina for crafter bank test")
  G.opts.bags[0] = {}
  G.opts.bank = { { id = 10940, count = 2 } }
  bagsChanged(G)
  local dustLine = lineWith(G, "Strange Dust")
  check(dustLine and dustLine.text == "2/2 Strange Dust |cff8ecae6(in bank)|r",
    "crafter recipe all in bank shows (in bank): " .. tostring(dustLine and dustLine.text))
  check(lineWith(G, "All mats ready (in bank)") and lineWith(G, "Ask Mira"),
    "crafter recipe with bank mats shows 'All mats ready (in bank)' with Ask Mira intact: " .. allText(G))

  -- And once all 2 are in bags (with extras in bank), status returns to "All mats in hand"
  G.opts.bags[0] = { { id = 10940, count = 2 } }
  G.opts.bank = { { id = 10940, count = 5 } }
  bagsChanged(G)
  dustLine = lineWith(G, "Strange Dust")
  check(dustLine and dustLine.text == "2/2 Strange Dust",
    "crafter recipe with enough in bags has no bank tag: " .. tostring(dustLine and dustLine.text))
  check(lineWith(G, "All mats in hand") and lineWith(G, "Ask Mira"),
    "crafter recipe with mats in bags shows 'All mats in hand' with Ask Mira: " .. allText(G))

  check(ff.untrackMats(STAMINA) == true, "untrack Minor Stamina after crafter bank test")
  G.opts.bags[0] = savedBags0
  G.opts.bank = savedBank
  run(1)
end

-- ------------------------------------------------------------ no taint --
for _, cl in ipairs(clients) do
  local t = FakeGame.tainted(cl)
  check(#t == 0, cl.name .. ": nothing tainting: " .. table.concat(t, ", "))
end
check(not pop:IsShown(), "and asks nothing")
