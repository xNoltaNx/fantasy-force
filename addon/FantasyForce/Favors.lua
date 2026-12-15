-- FantasyForce Favors: Force Favors ("Favors"), the guild's currency for deeds. Nothing spends it; it's for pride and
-- roleplay (docs/design/guild-currency.md).
--   Deeds the addon sees, each vouched for by someone other than the one it pays (a kill aside):
--     a tithe mail taken (the receiver's addon credits its sender), a kill-on-sight kill (the killer's own addon), a
--     craft request done (the asker's addon credits the crafter), and an officer's award (/ff favors give).
--   Every award is a record with a short deed line, shared with the guild like the tithes (F payloads, format and
--   rules in Sync.lua); a member's total is the sum of their records, a player's the total of their characters'.
--   Ranks by lifetime total; the Chronicle (your deed lines); the Guild tab's Favors columns; and once a week, one
--   online officer's addon heralds the week's top three in guild chat.
-- What you receive plays as one moment per batch through ns.favorsFx (FavorsFx.lua, the coin and the rank banner).
-- Loaded after Tithe.lua, which with FantasyForce.lua hands it its pieces (ns.ff, ns.ffx, ns.tithe). Plain Lua 5.1;
-- API calls are guarded; on Forever's controller interface (ui.padClient) nothing here touches the game's frames.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx or not ns.Sync then return end
local Sync, ff, x = ns.Sync, ns.ff, ns.ffx
local ui = ff.ui
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, readName, gameColor = x.num, x.initDB, x.readName, x.gameColor
local time, type, pcall, pairs, ipairs, tostring, tonumber = time, type, pcall, pairs, ipairs, tostring, tonumber
local floor = math.floor

local F = {
  ICON = "Interface\\AddOns\\FantasyForce\\Media\\Favor",
  DISC = { 0.156, 0.844, 0.102, 0.789 }, -- the coin's disc in its texture (the counter's icon)
  BATCH_QUIET = 1, BATCH_MAX = 5,  -- awards arriving within a second of each other play as one moment (5 s at most)
  HOLD_MIN = 3, HOLD_MAX = 120,    -- at login: held until the login sync settles (3 s at least, 2 minutes at most)
  pending = {}, holding = true, version = 0, seq = 0,
}
ns.favors = F

local function clock()
  local t = try(GetTime)
  if type(t) == "number" then return t end
  return time()
end

-- ------------------------------------------------------------------ store --

-- FantasyForceDB.favors: records and earlier (Sync.lua's store), heralds ([week] = claim), settings (the guild's),
-- shown ([id] = true: awards to this player already played), kills and mails (when each deed last paid, per player
-- or sender and item), ready (the first login's awards were taken in quietly).
function F.store()
  local db = initDB()
  if type(db.favors) ~= "table" then db.favors = {} end
  local st = Sync.favorStore(db.favors)
  for _, k in ipairs({ "heralds", "settings", "shown", "kills", "mails" }) do
    if type(st[k]) ~= "table" then st[k] = {} end
  end
  return st
end

-- The main of a character (its own name when nobody's addon says otherwise).
function F.mainOf(name)
  local e = x.mainIndex()[name]
  return e and e.main or name
end

function F.me() return F.mainOf(readName()) end

-- Whether two characters are the same player's: this account's, or one main.
function F.samePlayer(a, b)
  local own = initDB().characters
  if a == b or (own[a] and own[b]) then return true end
  return F.mainOf(a) == F.mainOf(b)
end

-- Totals, worked out again when the records or who's whose main change: byChar[name] and byPlayer[main] =
-- { all (lifetime), week (since this week's reset) }.
function F.totals()
  local st, index, week = F.store(), x.mainIndex(), Sync.weekStart(time())
  local c = F.cache
  if c and c.version == F.version and c.index == index and c.week == week and c.store == st then return c end
  c = { version = F.version, index = index, week = week, store = st, byChar = {}, byPlayer = {} }
  local function add(name, n, thisWeek)
    local t = c.byChar[name] or { all = 0, week = 0 }
    c.byChar[name] = t
    t.all = t.all + n
    if thisWeek then t.week = t.week + n end
  end
  for name, n in pairs(st.earlier.totals) do add(name, num(n, 0), false) end
  for _, r in pairs(st.records) do
    if type(r) == "table" then add(r.to, num(r.n, 0), num(r.at, 0) >= week) end
  end
  for name, t in pairs(c.byChar) do
    local main = F.mainOf(name)
    local p = c.byPlayer[main] or { all = 0, week = 0 }
    c.byPlayer[main] = p
    p.all, p.week = p.all + t.all, p.week + t.week
  end
  F.cache = c
  return c
end

-- A player's lifetime total (this one's when name is nil).
function F.total(name)
  local p = F.totals().byPlayer[F.mainOf(name or readName())]
  return p and p.all or 0
end

function F.rankOf(total) return Sync.favorRank(total) end

-- --------------------------------------------------------------- awards --

-- Something changed: totals again, the counter and the windows.
function F.changed()
  F.version = F.version + 1
  if F.refreshCounter then pcall(F.refreshCounter) end
  if F.chronicle and ui.visible(F.chronicle) then pcall(F.drawChronicle) end
  x.refresh("favors")
end

-- An award to this player: played once (F.arrive), unless it was already.
local function mine(id, r)
  if F.store().shown[id] or F.mainOf(r.to) ~= F.me() then return end
  F.arrive(id)
end

-- Makes an award this character vouches for (kind as in Sync.lua: "mail", "kill", "craft", "officer"), keeps it
-- and sends it to the guild. id: a deed's own (one award per deed), else a new one. Returns the record and its id,
-- or nil when it isn't one (an id already used, or what Sync.favorValid refuses).
function F.award(kind, to, n, line, id)
  if not (ff.names and ff.names.known and ff.names.known()) then return nil end -- our full name isn't known yet
  local at, by = time(), readName()
  if not id then
    F.seq = F.seq + 1
    id = kind:sub(1, 1) .. "/" .. by .. "/" .. Sync.b36(at) .. "/" .. Sync.b36(F.seq)
  end
  local r = { to = to, n = n, kind = kind, line = Sync.cleanFavorLine(line), by = by, at = at }
  if not Sync.storeFavor(F.store(), id, r) then return nil end
  r = F.store().records[id]
  x.enqueue("F", id, at, Sync.encodeFavor(id, r), 0, false)
  F.changed()
  mine(id, r)
  return r, id
end

-- An F payload from the guild: an award, the earlier totals, a herald's claim or the guild's settings.
function F.arrived(p, who)
  F.heardAt = time()
  local st = F.store()
  if p.subject == "@earlier" then
    if Sync.mergeEarlier(st, p.updated, Sync.decodeEarlier(p.body)) then F.changed() end
    return
  elseif p.subject == "@herald" then
    if F.heraldArrived then F.heraldArrived(p.updated, Sync.decodeHerald(p.body)) end
    return
  elseif p.subject == "@settings" then
    if F.settingsArrived then F.settingsArrived(p.updated, p.body) end
    return
  end
  local r = Sync.decodeFavor(p.subject, p.updated, p.body)
  if not r or not Sync.storeFavor(st, p.subject, r) then return end
  F.changed()
  mine(p.subject, st.records[p.subject])
end

-- --------------------------------------------------------------- moments --
-- Awards to this player play as one moment: those arriving within BATCH_QUIET of each other (BATCH_MAX at most),
-- and at login everything that came while you were away, once the login sync settles. The moment goes to
-- ns.favorsFx.play (when FavorsFx.lua is loaded); each deed line also goes in chat.

function F.arrive(id)
  F.pending[#F.pending + 1] = id
  if F.holding then return end
  local now = clock()
  F.batchStart = F.batchStart or now
  F.batchGen = (F.batchGen or 0) + 1
  local gen = F.batchGen
  after(math.max(0, math.min(F.BATCH_QUIET, F.batchStart + F.BATCH_MAX - now)), function()
    if gen == F.batchGen then F.flush() end
  end)
end

function F.flush()
  local ids = F.pending
  F.pending, F.batchStart = {}, nil
  local st, me = F.store(), F.me()
  local list, sum = {}, 0
  for _, id in ipairs(ids) do
    local r = st.records[id]
    if r and not st.shown[id] and F.mainOf(r.to) == me then
      st.shown[id] = true
      list[#list + 1] = r
      sum = sum + r.n
    end
  end
  if #list == 0 then return end
  table.sort(list, function(a, b) return a.at < b.at end)
  local total = F.total()
  local from = total - sum
  local was, now = Sync.favorRank(from), Sync.favorRank(total)
  local moment = { awards = {}, from = from, total = total, rank = now.index > was.index and now.title or nil }
  local gold = gameColor("NORMAL", true)
  for _, r in ipairs(list) do
    moment.awards[#moment.awards + 1] = { n = r.n, line = r.line }
    print_(gold .. "+" .. r.n .. (r.n == 1 and " Force Favor" or " Force Favors") .. ":|r " .. r.line)
  end
  if moment.rank then print_("new rank: " .. gold .. moment.rank .. "|r.") end
  if ns.favorsFx and type(ns.favorsFx.play) == "function" then pcall(ns.favorsFx.play, moment) end
end

-- The login hold ends once the guild has answered this login's request (and gone quiet), or at once when there's
-- no request to wait for (one went out within the hour before), or after HOLD_MAX. On the first login with Force
-- Favors, what arrives meanwhile is the guild's past, taken in without a moment.
function F.release()
  if not F.holding then return end
  local now, loginAt = time(), F.loginAt or time()
  local asked = num(type(initDB().sync) == "table" and initDB().sync.lastRequest, 0)
  local settled = (asked >= loginAt and now >= asked + 12 and now >= num(F.heardAt, 0) + 4)
    or (asked < loginAt and loginAt + 70 - asked < num(x.REQUEST_EVERY, 3600)) -- (the login request waits up to 70 s)
  if now < loginAt + F.HOLD_MAX and not (now >= loginAt + F.HOLD_MIN and settled) then
    after(2, F.release)
    return
  end
  F.holding = false
  local st, me = F.store(), F.me()
  local quiet = not st.ready
  st.ready = true
  F.pending = {}
  local ids = {}
  for id, r in pairs(st.records) do
    if type(r) == "table" and not st.shown[id] and F.mainOf(r.to) == me then ids[#ids + 1] = id end
  end
  for _, id in ipairs(ids) do
    if quiet then st.shown[id] = true else F.arrive(id) end
  end
end

-- ---------------------------------------------------------------- deeds --

-- An officer honours a member: n Favors (1 to FAVOR_GIVE_MAX) for reason. Returns the line to print.
function F.give(name, n, reason)
  if not x.isOfficer() then return "only officers award Force Favors." end
  name = ns.fullName and ns.fullName(str(name)) or str(name)
  n = tonumber(n)
  reason = Sync.cleanFavorLine(reason):gsub("^[Ff]or%s+", "")
  if name == "" or not n then return "who, and how many? /ff favors give <name> <n> - <reason>" end
  if n ~= floor(n) or n < 1 or n > Sync.FAVOR_GIVE_MAX then
    return "award 1 to " .. Sync.FAVOR_GIVE_MAX .. " Force Favors at a time."
  end
  if reason == "" then return "say what for: /ff favors give " .. name .. " " .. n .. " - <reason>" end
  if not F.isMember(name) then return name .. " isn't in the guild." end
  if F.samePlayer(name, readName()) then return "Force Favors are for someone else's deeds." end
  local r = F.award("officer", name, n, "Honoured by " .. readName() .. " for " .. reason .. ".")
  if not r then return "that award didn't go through." end
  return "you honoured " .. name .. " with " .. n .. (n == 1 and " Force Favor." or " Force Favors.")
end

-- Whether a name is a guild member's: on the roster, or a character a guildmate's addon shares.
function F.isMember(name)
  local g = initDB().guild
  for _, m in ipairs(type(g) == "table" and type(g.members) == "table" and g.members or {}) do
    if type(m) == "table" and m.name == name then return true end
  end
  return x.mainIndex()[name] ~= nil
end

-- --------------------------------------------------------------- command --

-- /ff favors ... (after "favors", as typed). Returns the line to print, or nil.
--   (nothing): the Chronicle   give <name> <n> - <reason>   top   test [rank|combat|many]
function F.command(rest)
  rest = str(rest):gsub("^%s+", ""):gsub("%s+$", "")
  local verb, args = rest:match("^(%S*)%s*(.*)$")
  verb = str(verb):lower()
  if verb == "give" then
    local body, reason = args:match("^(.-)%s+%-%s*(.*)$")
    body = body or args
    local name, n = body:match("^(.-)%s+(%-?%d+)$")
    return F.give(name or body, n, reason)
  end
  return nil
end

-- ------------------------------------------------------------------ sync --

-- Folds the awards from before this fold's reset (Sync.favorFold), and forgets what was shown of them.
function F.fold()
  local st = F.store()
  if not Sync.foldFavors(st, Sync.favorFold(time())) then return end
  for id in pairs(st.shown) do
    if st.records[id] == nil then st.shown[id] = nil end
  end
  F.changed()
end

-- What this client holds, for a request: Sync.favorDigest's days and earlier totals, h (the latest week's herald
-- it knows) and s (when the guild's settings last changed).
function F.digest()
  F.fold()
  local st = F.store()
  local d = Sync.favorDigest(st)
  local week = 0
  for w in pairs(st.heralds) do if num(w, 0) > week then week = num(w, 0) end end
  if week > 0 then d.h = week end
  if num(st.settings.updated, 0) > 0 then d.s = st.settings.updated end
  return d
end

-- A request's answer: every award of each day whose digest differs from the asker's (from its fold on), the earlier
-- totals when they differ, the latest herald's claim and the guild's settings when the asker's are older. Whoever
-- vouched for an award answers first.
function F.answer(have)
  local st, mine = F.store(), F.digest()
  local theirFold = 0
  for k in pairs(have) do
    if type(k) == "string" and k:sub(1, 1) == "e" then theirFold = math.max(theirFold, num(Sync.unb36(k:sub(2)), 0)) end
  end
  local own = initDB().characters
  for id, r in pairs(st.records) do
    local key = Sync.favorDay(r.at)
    if r.at >= theirFold and have[key] ~= mine[key] then
      x.enqueue("F", id, r.at, Sync.encodeFavor(id, r), own[r.by] and x.rand(1, 3) or x.rand(4, 12), true)
    end
  end
  local through = st.earlier.through
  local ekey = "e" .. Sync.b36(through)
  if through > 0 and through >= theirFold and have[ekey] ~= mine[ekey] then
    x.enqueue("F", "@earlier", through, Sync.encodeEarlier(st.earlier.totals), x.rand(4, 12), true)
  end
  local week = num(mine.h, 0)
  if week > num(have.h, 0) and st.heralds[week] then
    x.enqueue("F", "@herald", week, Sync.encodeHerald(st.heralds[week]), x.rand(4, 12), true)
  end
  if num(mine.s, 0) > num(have.s, 0) and F.encodeSettings then
    x.enqueue("F", "@settings", mine.s, F.encodeSettings(), x.rand(4, 12), true)
  end
end

-- ---------------------------------------------------------------- wiring --

x.share.lists.F = {
  field = "favors",
  stamps = F.digest,
  answer = function(have) F.answer(have) end,
  arrived = function(p, who) F.arrived(p, who) end,
  prune = F.fold,
}

local ev = CreateFrame and CreateFrame("Frame") or nil
if ev then
  pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" and not F.loginAt then
      F.loginAt = time()
      after(F.HOLD_MIN, F.release)
    end
  end)
end
