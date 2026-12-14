-- The Guild tab (people playing an alt, search, remembered filters, wrapping ranks) and how little the addon does
-- in raids (counted: recipe index rebuilds, redraws, game calls). On pretend clients, run by kos.test.ts.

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

-- Morwen's account: a warrior main (offline) and a mage alt, Bob (online). Zed is someone without the addon.
local function roster(extra)
  local r = {
    { name = "Azujin Rimetusk", class = "SHAMAN", level = 60, online = true, rank = "Member", rankIndex = 3 },
    { name = "Morwen Ash", class = "WARRIOR", level = 60, online = false, rank = "Officer", rankIndex = 1, note = "tank main" },
    { name = "Bob Alt", class = "MAGE", level = 41, online = true, rank = "Alt", rankIndex = 5, zone = "Dustwallow",
      note = "fishing fan" },
    { name = "Zed Quill", class = "ROGUE", level = 30, online = false, rank = "Member", rankIndex = 3 },
  }
  for _, m in ipairs(extra or {}) do r[#r + 1] = m end
  return r
end

local function accounts()
  return { acc1 = { updated = now, main = "Morwen Ash", chars = {
    { name = "Morwen Ash", class = "WARRIOR", level = 60, profs = { { name = "Mining", skill = 300 } }, roles = { "tank" } },
    { name = "Bob Alt", class = "MAGE", level = 41, profs = { { name = "Alchemy", skill = 225 } }, roles = { "dps" } },
  } } }
end

-- A client with its window shut; members: the guild roster's rows.
local function mk(db, members, opts)
  local o = { name = "Azujin Rimetusk", class = "SHAMAN", sources = SOURCES, db = db or {}, charDB = {},
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return members or roster() end }
  for k, v in pairs(opts or {}) do o[k] = v end
  local c = FakeGame.newClient(o)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function guildTab(c)
  c.slash("guild")
  run(2)
  return c.ns.ff.panel.views.Guild
end

local function names(w)
  local out = {}
  for _, d in ipairs(w.items) do out[#out + 1] = d.name end
  return table.concat(out, ",")
end

local function rowOf(w, name)
  for _, row in ipairs(w.rows) do
    if row._shown and row.data and row.data.name == name then return row end
  end
end

-- ------------------------------------------------------- people playing an alt --
do
  local db = { shared = { accounts = accounts() } }
  local c = mk(db)
  local w = guildTab(c)
  FakeGame.click(c, w.altsBox)
  check(not w.showAlts, "Alts is off")
  check(names(w) == "Azujin Rimetusk,Morwen Ash,Zed Quill", "mains only: " .. names(w))
  check(rowOf(w, "Morwen Ash").label._text:find("on Bob", 1, true),
    "the main says which alt is online: " .. rowOf(w, "Morwen Ash").label._text)
  check(not rowOf(w, "Azujin Rimetusk").label._text:find("on ", 1, true), "someone on their main says nothing")
  FakeGame.click(c, w.onlineBox)
  check(names(w) == "Azujin Rimetusk,Morwen Ash", "Online lists the player on an alt under their main: " .. names(w))
  check(w.footer._text:find("2 of 3", 1, true), "and the footer agrees: " .. w.footer._text)
  -- clicking still whispers the alt
  local to
  c.ns.AccentChat.openLine = function(chatType, target) to = chatType .. " " .. target end
  FakeGame.click(c, rowOf(w, "Morwen Ash"))
  check(to == "WHISPER Bob Alt", "click whispers the alt: " .. tostring(to))
end

-- --------------------------------------------------------------------- search --
do
  local db = { shared = { accounts = accounts() } }
  local c = mk(db)
  local w = guildTab(c)
  local function search(text) w.search:SetText(text) return names(w) end
  check(search("morwen") == "Morwen Ash,Bob Alt", "a main's name finds the whole player: " .. search("morwen"))
  check(search("alchemy") == "Bob Alt", "professions: " .. search("alchemy"))
  check(search("dustwallow") == "Bob Alt", "zone: " .. search("dustwallow"))
  check(search("fishing") == "Bob Alt", "public note: " .. search("fishing"))
  check(search("tank main") == "Morwen Ash", "public note: " .. search("tank main"))
  check(search("bob") == "Bob Alt", "an alt's own name still finds just the alt: " .. search("bob"))
  search("")
  FakeGame.click(c, w.altsBox)
  check(search("alchemy") == "Morwen Ash", "with Alts off, the main stands for the player: " .. search("alchemy"))
  check(search("bob alt") == "Morwen Ash", "searching an alt then finds their main: " .. search("bob alt"))
end

-- --------------------------------------------------------- remembered filters --
do
  local db = { shared = { accounts = accounts() } }
  local c = mk(db)
  local w = guildTab(c)
  FakeGame.click(c, w.onlineBox)
  FakeGame.click(c, w.altsBox)
  FakeGame.click(c, w.classButtons.WARRIOR)
  FakeGame.click(c, w.roleButtons.tank)
  FakeGame.click(c, w.moreButton)
  local officer
  for _, b in ipairs(w.rankButtons) do if b.rankIndex == 1 then officer = b end end
  FakeGame.click(c, officer)
  c.slash("crafts")
  run(2)
  local cw = c.ns.ff.panel.views.Crafts
  FakeGame.click(c, cw.onlineBox)

  local c2 = mk(c.db()) -- /reload
  local w2 = guildTab(c2)
  check(w2.onlineOnly and not w2.showAlts and w2.classes.WARRIOR and w2.roles.tank and w2.ranks[1],
    "the Guild tab's filters are remembered")
  check(w2.onlineBox:GetChecked() and not w2.altsBox:GetChecked() and w2.moreOpen and w2.moreButton.open,
    "and shown as set, More open on the picked ranks")
  check(names(w2) == "Morwen Ash", "and applied: " .. names(w2))
  c2.slash("crafts")
  run(2)
  check(c2.ns.ff.panel.views.Crafts.onlineOnly and c2.ns.ff.panel.views.Crafts.onlineBox:GetChecked(),
    "the Crafting tab's Online is remembered")
  -- turning them off is remembered too
  c2.slash("guild")
  run(2)
  FakeGame.click(c2, w2.onlineBox)
  FakeGame.click(c2, w2.altsBox)
  FakeGame.click(c2, w2.moreButton)
  local c3 = mk(c2.db())
  local w3 = guildTab(c3)
  check(not w3.onlineOnly and w3.showAlts and not next(w3.ranks) and not w3.moreOpen, "off stays off")
end

-- ------------------------------------------------------------ lighter in raids --
-- A raider with 100 recipes of their own, and counters on what costs: recipes walked (asks.keyOf: the recipe index
-- and the request badges), badge recounts, redraws of a visible window, and the game calls behind each event.
local function raider(extra)
  local recipes = {}
  for i = 1, 100 do recipes[i] = { name = "Thing " .. i, id = 1000 + i, item = 2000 + i } end
  local db = { characters = { ["Azujin Rimetusk"] = { name = "Azujin Rimetusk", class = "SHAMAN", level = 60,
    guild = "Fantasy Force", professions = { { name = "Tailoring", skill = 300, max = 300 } },
    recipes = { Tailoring = recipes } } } }
  for k, v in pairs(extra or {}) do db[k] = v end
  local opts = { profs = { { name = "Tailoring", skill = 300, max = 300 } }, bags = { [0] = { { id = 2447, count = 20 } } } }
  local c = mk(db, roster(), opts)
  run(120)
  c.n = {}
  local function count(tbl, key, label)
    local real = tbl[key]
    tbl[key] = function(...) c.n[label] = (c.n[label] or 0) + 1 return real(...) end
  end
  c.count = count
  count(c.ns.ff.asks, "keyOf", "walked")
  count(c.ns.ff.asks, "badges", "badges")
  local ui = c.ns.ff.ui
  local render = ui.render
  ui.render = function(w)
    if w.frame and ui.visible(w.frame) then c.n.redraws = (c.n.redraws or 0) + 1 end
    return render(w)
  end
  return c
end
local function counted(c, label) return c.n[label] or 0 end

-- bag changes on a character that isn't the bank alt
do
  local c = raider()
  c.fire("BAG_UPDATE_DELAYED")
  run(30)
  check(counted(c, "walked") == 0 and counted(c, "badges") == 0,
    "your own bags rebuild no guild data: walked " .. counted(c, "walked") .. ", badges " .. counted(c, "badges"))
  c.slash("crafts")
  run(5)
  c.n = {}
  c.fire("BAG_UPDATE_DELAYED")
  run(30)
  check(counted(c, "walked") == 0 and counted(c, "redraws") == 0, "nor redraw a window that shows no bags: "
    .. counted(c, "walked") .. " walked, " .. counted(c, "redraws") .. " redraws")
  c.slash("bank")
  run(5)
  c.n = {}
  c.opts.bags = { [0] = { { id = 2447, count = 7 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(30)
  check(counted(c, "redraws") == 1 and counted(c, "walked") == 0, "the Bank tab, which counts yours, redraws: "
    .. counted(c, "redraws"))
  check(c.db().personal["Azujin Rimetusk"].bags[1].count == 7, "and the bags are still recorded")
end

-- the bank alt's bags are guild data: the Tithe's plan is worked out again, the recipes aren't
do
  local c = raider({ bankAlts = { ["Azujin Rimetusk"] = true } })
  c.ns.titheData.supplies = {}
  c.ns.tithe.goal(13446, 30)
  run(30)
  check(c.ns.tithe.plan().goals["g:13446"].left == 30, "nothing in the bank yet")
  c.slash("crafts") -- builds the recipe index
  run(5)
  c.slash("crafts")
  c.n = {}
  c.opts.bags = { [0] = { { id = 13446, count = 12 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(30)
  check(c.ns.tithe.plan().goals["g:13446"].left == 18, "the plan sees the bank alt's bags")
end

-- many guild messages at once
do
  local c = raider()
  local S = c.ns.Sync
  local stamp = 0
  local function arrive(n)
    for _ = 1, n do
      stamp = stamp + 1
      local who = "Crafter" .. stamp .. " Test"
      local crafter = S.crafterFromCharacter({ class = "MAGE", professions = { { name = "Tailoring", skill = 300 } },
        recipes = { Tailoring = { { name = "Thing " .. stamp, id = 5000 + stamp } } } })
      for _, m in ipairs(S.chunk("C", who, now + stamp, S.encodeCrafter(crafter))) do
        c.fire("CHAT_MSG_ADDON", "FantasyForce", m, "GUILD", who)
      end
      run(0.1)
    end
  end
  c.slash("crafts")
  run(5)
  c.n = {}
  arrive(40) -- over 4 seconds
  run(5)
  check(counted(c, "badges") <= 6 and counted(c, "redraws") <= 6, "40 messages make a few rebuilds, not 40: badges "
    .. counted(c, "badges") .. ", redraws " .. counted(c, "redraws"))
  local w = c.ns.ff.panel.views.Crafts
  check(#w.items_ == 140, "and nothing is lost: " .. #w.items_)
  c.slash("crafts") -- shut
  c.n = {}
  arrive(20)
  run(5)
  check(counted(c, "redraws") == 0 and counted(c, "walked") <= 500, "a shut window isn't rebuilt: walked "
    .. counted(c, "walked"))
  c.slash("crafts")
  run(5)
  check(#w.items_ == 160, "it catches up when it opens: " .. #w.items_)
end

-- skill-ups: a weapon skill changes nothing the addon shares, a profession's does
do
  local c = raider()
  c.count(c.env, "GetProfessions", "records")
  for _ = 1, 50 do c.fire("SKILL_LINES_CHANGED") run(0.2) end
  run(30)
  check(counted(c, "records") <= 4 and counted(c, "walked") == 0, "weapon skill-ups cost little: records "
    .. counted(c, "records") .. ", walked " .. counted(c, "walked"))
  c.opts.profs[1].skill = 301
  c.fire("SKILL_LINES_CHANGED")
  run(30)
  check(c.db().characters["Azujin Rimetusk"].professions[1].skill == 301 and counted(c, "badges") >= 1,
    "a profession skill-up is recorded and passed on")
  c.n = {}
  for _ = 1, 30 do c.fire("CHARACTER_POINTS_CHANGED") run(0.1) end
  run(10)
  check(counted(c, "records") <= 2, "talent events are throttled too: " .. counted(c, "records"))
end

-- the group changing in a raid
do
  local c = raider()
  c.env.IsInRaid = function() return true end
  c.env.GetNumGroupMembers = function() return 40 end
  c.count(c.env, "UnitExists", "exists")
  for _ = 1, 30 do c.fire("GROUP_ROSTER_UPDATE") run(0.3) end
  run(10)
  check(counted(c, "exists") == 0, "with nobody marked toxic the group isn't looked over: " .. counted(c, "exists"))
  c.ns.ff.toxic.mark({ name = "Rude Dude" }, "rude")
  run(10)
  c.n = {}
  for _ = 1, 30 do c.fire("GROUP_ROSTER_UPDATE") run(0.3) end
  run(10)
  check(counted(c, "exists") >= 40 and counted(c, "exists") <= 40 * 7,
    "with a mark it's looked over every few seconds, not on every change: " .. counted(c, "exists"))
end

-- the last change of a burst is still seen
do
  local c = raider()
  c.ns.ff.toxic.mark({ name = "Rude Dude" }, "rude")
  run(10)
  local joined = false
  c.env.UnitExists = function(u) return u == "party1" and joined end
  c.env.UnitIsPlayer = function() return true end
  c.env.UnitName = function(u) if u == "party1" then return "Rude Dude" end return "Azujin Rimetusk" end
  c.fire("GROUP_ROSTER_UPDATE")
  run(0.2)
  joined = true
  c.fire("GROUP_ROSTER_UPDATE")
  run(10)
  local warned = false
  for _, m in ipairs(c.chat) do if tostring(m):find("is in your group", 1, true) then warned = true end end
  check(warned, "someone toxic joining right after another change is still warned about")
end

-- being hit
do
  local c = raider()
  local hit = c.ns.ff.kos.events._scripts.OnEvent
  c.env.C_NamePlate = { GetNamePlates = function() c.n.plates = (c.n.plates or 0) + 1 return {} end,
    GetNamePlateForUnit = function() end }
  for _ = 1, 100 do hit(nil, "UNIT_COMBAT", "player", "WOUND") run(0.1) end
  check(counted(c, "plates") >= 5 and counted(c, "plates") <= 11, "attackers are looked for at most once a second: "
    .. counted(c, "plates"))
  c.n = {}
  c.env.IsInInstance = function() return true, "raid" end
  for _ = 1, 100 do hit(nil, "UNIT_COMBAT", "player", "WOUND") run(0.1) end
  check(counted(c, "plates") == 0, "and not at all inside a raid, where no enemy player is: " .. counted(c, "plates"))
end

-- the target badge watching the game's target frame
do
  local c = raider()
  c.env.TargetFrame = c.env.CreateFrame("Frame", "TargetFrame", c.env.UIParent)
  c.env.TargetFrame.portrait = c.env.TargetFrame:CreateTexture(nil, "ARTWORK")
  local kos = c.ns.ff.kos
  kos.updateUnit("target")
  local b = kos.frames.target
  b:Show()
  c.count(c.env.TargetFrame, "IsVisible", "looks")
  for _ = 1, 600 do FakeGame.update(c, 1 / 60) end -- 10 seconds of frames
  check(counted(c, "looks") >= 20 and counted(c, "looks") <= 110, "looked at ten times a second at most: "
    .. counted(c, "looks"))
  c.env.TargetFrame:Hide()
  for _ = 1, 30 do FakeGame.update(c, 1 / 60) end
  check(b:GetAlpha() == 0, "and still goes with the frame")
end

-- the guild roster coming in again and again
do
  local c = raider()
  local w = guildTab(c)
  run(5)
  c.n = {}
  for _ = 1, 30 do c.fire("GUILD_ROSTER_UPDATE") run(1) end
  run(10)
  check(counted(c, "redraws") >= 1 and counted(c, "redraws") <= 12, "the Guild tab redraws every few seconds at most: "
    .. counted(c, "redraws"))
end

-- the Tithe's "how many you have" timer
do
  local c = raider()
  local waiting = 0
  local realAfter = c.env.C_Timer.After
  c.env.C_Timer.After = function(sec, fn)
    if sec == 12 then waiting = waiting + 1 end
    return realAfter(sec, fn)
  end
  for _ = 1, 20 do c.fire("BAG_UPDATE_DELAYED") end
  check(waiting == 1, "a run of bag changes starts one timer: " .. waiting)
  run(60)
  -- and a change while it waits is still counted
  c.ns.tithe.ask(2447, 100)
  run(30)
  c.opts.bags = { [0] = { { id = 2447, count = 25 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(5)
  c.opts.bags = { [0] = { { id = 2447, count = 31 } } }
  c.fire("BAG_UPDATE_DELAYED")
  run(200)
  check(c.db().tithes["a:Azujin Rimetusk@2447"].have == 31, "the last count goes out: "
    .. tostring(c.db().tithes["a:Azujin Rimetusk@2447"].have))
end

-- ----------------------------------------------------------- rank filters wrap --
do
  local members = roster()
  for i = 1, 12 do
    members[#members + 1] = { name = "Ranker" .. i .. " Test", class = "DRUID", level = 10, online = false,
      rank = "A very long rank name " .. i, rankIndex = 6 + i }
  end
  local c = mk({}, members)
  local w = guildTab(c)
  local function headerTop() local _, _, _, _, y = w.headers.name:GetPoint(1) return y end
  local function listTop() local _, _, _, _, y = w.list:GetPoint(1) return y end
  local closedHeader, closedList = headerTop(), listTop()
  FakeGame.click(c, w.moreButton)
  local rows, lowest = {}, 0
  for i, b in ipairs(w.rankButtons) do
    if i <= #w.rankList then
      check(b._shown, "every rank button shows: " .. tostring(b.text._text))
      local _, _, _, x, y = b:GetPoint(1)
      check(x + b:GetWidth() <= w.width, "none runs past the window: " .. tostring(b.text._text))
      rows[y] = true
      lowest = math.min(lowest, y)
    end
  end
  local n = 0
  for _ in pairs(rows) do n = n + 1 end
  check(n >= 2, "they wrap onto more rows: " .. n)
  check(headerTop() <= lowest - 20, "the column headers sit below the last row of ranks")
  check(listTop() == closedList + (headerTop() - closedHeader), "and the list moves down with them")
  FakeGame.click(c, w.moreButton)
  check(headerTop() == closedHeader and listTop() == closedList, "closing More puts them back")
end
