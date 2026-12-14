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
