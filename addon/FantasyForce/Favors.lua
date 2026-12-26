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
  -- awards arriving within 2 s of each other play as one moment (8 s at most): a busy send queue sends about one
  -- message a second, so awards sent together can come that far apart
  BATCH_QUIET = 2, BATCH_MAX = 8,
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
  -- a fold from a clock weeks ahead (kept by Build 47 and before) refused every new award till that date
  if x.share.fromFuture(st.earlier.through) then st.earlier.through = floor(x.share.now()) end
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

-- "1 Force Favor", "47 Force Favors".
function F.count(n) return n .. (n == 1 and " Force Favor" or " Force Favors") end

-- A texture showing the coin's disc (the counter's icon).
function F.coinTexture(tex)
  tex:SetTexture(F.ICON)
  try(tex.SetTexCoord, tex, F.DISC[1], F.DISC[2], F.DISC[3], F.DISC[4])
end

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
  if not (ff.names and ff.names.known and ff.names.known(true)) then return nil end -- our full name isn't known yet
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
  if x.share.fromFuture(p.updated) then return end
  if p.subject == "@earlier" then
    -- a fold later than next week's comes from a clock that was ahead: it would fold awards still on the week's board
    if num(p.updated, 0) > Sync.favorFold(x.share.now() + Sync.WEEK) then return end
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
    print_(gold .. "+" .. F.count(r.n) .. ":|r " .. r.line)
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
  return "you honoured " .. name .. " with " .. F.count(n) .. "."
end

F.KILL_EVERY = 3600 -- a marked player pays once an hour

-- You killed a player (the combat log's PARTY_KILL, you its source): a kill-on-sight mark's player, by GUID or name,
-- pays 2, once an hour each. The one deed its earner vouches for (groupmates could co-sign it later).
function F.kosKill(guid, name)
  local k = ff.kos.find(x.stripRealm(name), nil, guid)
  if not k or k.state ~= "kos" then return end
  local st, key, now = F.store(), Sync.kosKey(k.name), time()
  if now - num(st.kills[key], 0) < F.KILL_EVERY then return end
  if F.award("kill", readName(), 2, "Struck down " .. k.name .. ", marked kill on sight.") then st.kills[key] = now end
end

-- "Mithril Frag Bombs", "Elixirs of the Mongoose": a thing's name for more than one.
function F.plural(name)
  local head, tail = name:match("^(.-)( of .+)$")
  head, tail = head or name, tail or ""
  if head:match("[^aeiou]y$") then head = head:sub(1, -2) .. "ies"
  elseif head:match("[sxz]$") or head:match("[cs]h$") then head = head .. "es"
  else head = head .. "s" end
  return head .. tail
end

-- A craft request's thing: its item's name, else its recipe's.
function F.requestName(r)
  local name = r.item and x.itemName(r.item) or r.name
  if not name and r.spell then
    name = try(C_Spell and C_Spell.GetSpellName, r.spell) or try(GetSpellInfo, r.spell)
  end
  return type(name) == "string" and name ~= "" and name or "a craft"
end

-- A request's award id: one per request (its id and when it was asked).
local function craftId(id, r) return "c/" .. id .. "/" .. Sync.b36(r.created) end

-- Whether someone other than the asker took it: a crafter there is to pay.
local function payable(r)
  local crafter = str(r.claimer)
  return crafter ~= "" and not initDB().characters[crafter] and not F.samePlayer(crafter, r.asker)
end

-- The asker vouches for a request someone made (Done, or Thank): their addon credits the crafter 2, once per
-- request. Returns the record when this paid it.
function F.craftDone(id, r)
  if not payable(r) then return end
  local qty, name = num(r.qty, 1), F.requestName(r)
  local what = qty > 1 and (qty .. " " .. F.plural(name)) or name
  return F.award("craft", r.claimer, 2, "Made " .. what .. " for " .. r.asker .. ".", craftId(id, r))
end

function F.thanked(id, r)
  return F.store().records[craftId(id, r)] ~= nil
end

-- Whether Thank is offered: the crafter marked this account's request made, and nothing has paid them for it yet.
function F.canThank(id)
  local r = initDB().requests[id]
  return type(r) == "table" and r.state == "done" and r.made == true and ff.asks.mine(r) and payable(r)
    and not F.thanked(id, r)
end

-- The asker's Thank button.
function F.thank(id)
  if ff.names and ff.names.known then ff.names.known(true) end
  if not F.canThank(id) then return false end
  local record = F.craftDone(id, initDB().requests[id])
  if not record then
    print_("your thanks didn't go through; try again in a moment.")
    return false
  end
  print_("You thanked " .. record.to .. ": +" .. F.count(record.n) .. " for them.")
  ff.asks.changed()
  return true
end

-- ------------------------------------------------------------ tithe mail --
-- At a mailbox the receiver's addon reads the inbox, and only reads it: the game's inbox calls, on its own events
-- (no hook on the game's mail functions, which on Forever's controller interface would run its code from ours). An
-- item that leaves a guildmate's mail and reaches the bags was taken: its sender is credited, 1 per item kind an open
-- ask of yours or a raid supply sent to you still wanted, 2 for the one that finishes an ask. The subject says nothing
-- of it: the Tithe writes it in the sender's RP voice (T.note), and "Tithe: ..." only without one. A mail sent back, or
-- an item gone some other way, never reaches the bags, so it pays nothing; nor does one paid for (cash on delivery).
-- Never your own characters' mail; once an hour per sender and item.

F.MAIL_EVERY, F.SETTLE = 3600, 2

-- What the mails in the inbox hold, but cash on delivery and your own sent back: [sender] = { [item] = count }.
function F.readInbox()
  local out, max = {}, num(ATTACHMENTS_MAX_RECEIVE, 16)
  for i = 1, num((try(GetInboxNumItems)), 0) do
    local _, _, sender, _, _, cod, _, held, _, returned = try(GetInboxHeaderInfo, i)
    sender = x.stripRealm(sender)
    if sender ~= "" and num(cod, 0) == 0 and num(held, max) > 0 and not returned then
      for j = 1, max do
        local name, item, _, count = try(GetInboxItem, i, j)
        if name then
          item = tonumber(item) or tonumber(str(try(GetInboxItemLink, i, j)):match("item:(%d+)"))
          if item then
            local s = out[sender] or {}
            out[sender] = s
            s[item] = (s[item] or 0) + floor(num(count, 1))
          end
        end
      end
    end
  end
  return out
end

-- How many of each item this character carries now.
function F.bagCounts()
  local out = {}
  for item, b in pairs(ns.tithe and ns.tithe.liveBags() or {}) do out[item] = b.count end
  return out
end

-- Why this character wants an item by mail, or nil: { ask (its open ask, not of the guild bank) } or { goal = true }
-- (a raid supply's reagent sent to you to make, or to the bank alt; and the bank alt, the goal's item itself).
function F.mailWant(item)
  local T = ns.tithe
  if not T then return nil end
  local me = readName()
  for _, a in ipairs(T.open("ask")) do
    local t = a.t
    if t.by == me and t.item == item and not t.bank then return { ask = t, id = a.id } end
  end
  local plan = T.plan()
  local f = plan.farm[item]
  if f and num(f.left, 0) > 0 then
    for _, to in ipairs(f.to) do
      if to.name == me and to.why ~= "ask" then return { goal = true } end
    end
  end
  if T.bankAlt() == me then
    for _, g in pairs(plan.goals) do
      if g.t.item == item and num(g.left, 0) > 0 then return { goal = true } end
    end
  end
  return nil
end

-- The mailbox opened: what its tithe mails and the bags hold now.
function F.mailOpened()
  if F.mail then F.settleMail() end -- the last visit's, still settling
  F.mail = { counts = F.readInbox(), bags = F.bagCounts(), base = {}, pending = {}, have = {}, got = {} }
end

-- The inbox changed: each item a tithe mail lost, from a guildmate (not one of yours) and wanted, waits to be seen
-- in the bags (F.settleMail, once the mailbox goes quiet).
function F.mailChanged()
  local m = F.mail
  if not m or m.closed then return end
  local counts, own = F.readInbox(), initDB().characters
  for sender, items in pairs(m.counts) do
    for item, n in pairs(items) do
      local drop = n - ((counts[sender] or {})[item] or 0)
      if drop > 0 and not own[sender] and not F.samePlayer(sender, readName()) and F.isMember(sender) then
        local want = F.mailWant(item)
        if want then
          if m.base[item] == nil then m.base[item] = m.bags[item] or 0 end
          if want.ask and m.have[want.id] == nil then m.have[want.id] = num(want.ask.have, 0) end
          m.pending[#m.pending + 1] = { sender = sender, item = item, n = drop, want = want }
        end
      end
    end
  end
  m.counts, m.bags = counts, F.bagCounts()
  F.settleSoon()
end

function F.settleSoon()
  F.settleGen = (F.settleGen or 0) + 1
  local gen = F.settleGen
  after(F.SETTLE, function() if gen == F.settleGen then F.settleMail() end end)
end

-- What was taken and reached the bags is credited, in the order it was taken.
function F.settleMail()
  local m = F.mail
  if not m then return end
  if #m.pending > 0 then
    local live = F.bagCounts()
    local room = {}
    for item, base in pairs(m.base) do room[item] = math.max(0, num(live[item], 0) - base) end
    for _, p in ipairs(m.pending) do
      local got = math.min(p.n, room[p.item] or 0)
      room[p.item] = (room[p.item] or 0) - got
      if got > 0 then F.creditMail(m, p, got) end
    end
    m.pending, m.base, m.bags = {}, {}, live
  end
  if m.closed then F.mail = nil end
end

function F.creditMail(m, p, got)
  local st, now = F.store(), time()
  local key = p.sender .. "|" .. p.item
  if now - num(st.mails[key], 0) < F.MAIL_EVERY then return end
  local n, line, what = 1, nil, got .. " " .. (x.itemName(p.item) or ("item " .. p.item))
  local t = p.want.ask
  if t then
    local qty = num(t.qty, 0)
    local left = qty > 0 and (qty - m.have[p.want.id] - num(m.got[p.item], 0)) or math.huge
    if left <= 0 then return end -- the ask had all it wanted
    if got >= left then n = 2 end
    m.got[p.item] = num(m.got[p.item], 0) + got
    line = "Tithed " .. what .. (t.prof and (" to the " .. t.prof .. " cause.") or (" to " .. readName() .. "."))
  else
    line = "Tithed " .. what .. " to the raid supplies."
  end
  if F.award("mail", p.sender, n, line) then st.mails[key] = now end
end

-- The mailbox closed: what was taken settles once the bags catch up (the server can be a moment behind).
function F.mailClosed()
  local m = F.mail
  if not m then return end
  m.closed = true
  if #m.pending == 0 then F.mail = nil else F.settleSoon() end
end

-- Whether a name is a guild member's: on the roster, or a character a guildmate's addon shares.
function F.isMember(name)
  local g = initDB().guild
  for _, m in ipairs(type(g) == "table" and type(g.members) == "table" and g.members or {}) do
    if type(m) == "table" and m.name == name then return true end
  end
  return x.mainIndex()[name] ~= nil
end

-- ---------------------------------------------------------------- herald --
-- Once a week, after the US weekly reset (Tuesday 15:00 UTC), one online officer's addon heralds last week's top
-- three in guild chat. Each officer's addon looks every few minutes (from 2 minutes after login, once the login sync
-- is in); the first to find the week unclaimed waits a random moment, claims it (shared: @herald), and posts only if
-- its claim still stands a little after it went out: the first claim wins (Sync.storeHerald), a claim heard while
-- ours still waits in the send queue wins over ours, and an addon holding the winning claim passes it on when it
-- hears a later one, so an officer who missed it stands down. A claim not yet heralded when its officer reloads is
-- heralded after. With no officer online it waits for one. An officer can switch it off (and on) for the whole guild
-- (shared: @settings).

F.HERALD_EVERY, F.HERALD_SETTLE, F.HERALD_KEEP = 300, 20, 12 -- look every 5 min; post 20 s after claiming; keep 12 weeks

-- The top n players by Favors earned in [from, to): { { name (the main), n } }, most first.
function F.top(from, to, n)
  local by = {}
  for _, r in pairs(F.store().records) do
    if type(r) == "table" and r.at >= from and r.at < to then
      local main = F.mainOf(r.to)
      by[main] = (by[main] or 0) + r.n
    end
  end
  local list = {}
  for name, sum in pairs(by) do list[#list + 1] = { name = name, n = sum } end
  table.sort(list, function(a, b)
    if a.n ~= b.n then return a.n > b.n end
    return a.name < b.name
  end)
  while #list > n do table.remove(list) end
  return list
end

-- The herald's words for a week's leaders (at most one chat message).
function F.heraldText(top)
  local parts = {}
  for i, t in ipairs(top) do
    parts[i] = t.name .. " with " .. t.n .. (i == 1 and (t.n == 1 and " Favor" or " Favors") or "")
  end
  local list = parts[1]
  if #parts == 2 then list = parts[1] .. " and " .. parts[2]
  elseif #parts >= 3 then list = parts[1] .. ", " .. parts[2] .. " and " .. parts[3] end
  local guild = x.myGuild()
  local text = "Hear ye, " .. (guild ~= "" and guild or "guildmates") .. "! The Force's most favoured of the week past: "
    .. list .. ". Honour to " .. (#top == 1 and "them" or "them all") .. "!"
  if #text > 255 then text = text:sub(1, 252) .. "..." end
  return text
end

function F.heraldOn() return F.store().settings.herald ~= false end

function F.encodeSettings()
  local s = F.store().settings
  return (s.herald == false and "0" or "1") .. "~" .. Sync.esc(str(s.by))
end

-- An officer switches the herald off (or on) for the guild. Returns the line to print.
function F.setHerald(on)
  if not x.isOfficer() then return "only officers switch the weekly herald." end
  local s = F.store().settings
  local stamp = math.max(time(), num(s.updated, 0) + 1)
  s.herald, s.by, s.updated = on and true or false, readName(), stamp
  x.enqueue("F", "@settings", stamp, F.encodeSettings(), 0, false)
  F.changed()
  return on and "the weekly herald is on for the guild." or "the weekly herald is off for the guild."
end

function F.settingsArrived(updated, body)
  local s = F.store().settings
  if num(updated, 0) <= num(s.updated, 0) then return end
  local f = Sync.split(str(body), "~")
  s.herald, s.by, s.updated = f[1] ~= "0", Sync.unesc(f[2]), num(updated, 0)
  F.changed()
end

-- A claim on a week arrived: kept when it's the first; when it isn't, ours (the first) is passed on. While our own
-- claim still waits in the send queue, theirs went out first: it stands, and ours is taken back.
function F.heraldArrived(week, c)
  local st = F.store()
  if not c or num(week, 0) <= 0 then return end
  local pend = F.heraldClaim
  if pend and pend.week == week and not pend.sent and x.unqueue("F", "@herald", week) then
    F.heraldClaim, F.heraldBusy = nil, nil
    st.heralds[week] = nil
    Sync.storeHerald(st.heralds, week, c)
    return
  end
  if not Sync.storeHerald(st.heralds, week, c) then
    local mineNow = st.heralds[week]
    if mineNow and (mineNow.by ~= c.by or mineNow.at ~= c.at) then
      x.enqueue("F", "@herald", week, Sync.encodeHerald(mineNow), x.rand(1, 4), true)
    end
  end
end

-- Every few minutes: is there a week to herald, and is this the officer's addon to do it? Its own claim from before a
-- reload, not yet heralded, goes out again.
function F.heraldTry()
  if (F.heraldBusy and time() - F.heraldBusy < 600) or not x.isOfficer() or not F.heraldOn() or x.myGuild() == "" then
    return
  end
  local now, st = time(), F.store()
  if now - num(F.loginAt, now) < 120 then return end
  local week = Sync.weekStart(now)
  local held = st.heralds[week]
  if held and (held.by ~= readName() or held.posted) then return end
  if #F.top(week - Sync.WEEK, week, 3) == 0 then return end
  F.heraldBusy = now
  after(held and 0 or x.rand(1, 30), function()
    if st.heralds[week] ~= held or not F.heraldOn() then
      F.heraldBusy = nil
      return
    end
    -- in whole seconds, as it travels: our own claim passed back to us is the same one, not an earlier one
    local claim = held or { by = readName(), at = floor(time()) }
    Sync.storeHerald(st.heralds, week, claim)
    F.heraldClaim = { week = week }
    x.enqueue("F", "@herald", week, Sync.encodeHerald(claim), 0, false, function() F.heraldSent(week, claim) end)
  end)
end

-- Our claim went out: the herald follows a little later, if the claim still stands (the wait starts now, not when
-- it was queued, so others have heard it). In a fight the game takes no chat from addons: it waits the fight out.
F.HERALD_FIGHT = 15
function F.heraldSent(week, claim)
  if F.heraldClaim and F.heraldClaim.week == week then F.heraldClaim.sent = true end
  local function post()
    local AC = ns.AccentChat
    if AC and AC.locked and AC.locked() then return after(F.HERALD_FIGHT, post) end
    F.heraldBusy, F.heraldClaim = nil, nil
    local c = F.store().heralds[week]
    if not c or c.by ~= claim.by or c.at ~= claim.at or c.posted or not F.heraldOn() then return end
    c.posted = true
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    try(send, F.heraldText(F.top(week - Sync.WEEK, week, 3)), "GUILD")
  end
  after(F.HERALD_SETTLE, post)
end

function F.heraldLoop()
  pcall(F.heraldTry)
  local st = F.store()
  local oldest = Sync.weekStart(time()) - F.HERALD_KEEP * Sync.WEEK
  for week in pairs(st.heralds) do
    if num(week, 0) < oldest then st.heralds[week] = nil end
  end
  after(F.HERALD_EVERY, F.heraldLoop)
end

-- --------------------------------------------------------------- showing --

-- "Force Favors: 46 (Knight of the Force)": the minimap button's tooltip line.
function F.tipLine()
  local total = F.total()
  return "Force Favors: " .. total .. " (" .. Sync.favorRank(total).title .. ")"
end

-- The counter on the /ff window's header: the coin and your total; click for the Chronicle. FavorsFx.lua flies its
-- coins here (and may roll .text; F.refreshCounter puts the true total back).
function F.makeCounter(f)
  if F.counter then return end
  local b = x.newFrame("Button", nil, f)
  if not b then return end
  b:SetSize(56, 20)
  b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -68, -29)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(18, 18)
  b.icon:SetPoint("LEFT", b, "LEFT", 0, 0)
  F.coinTexture(b.icon)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
  b.text:SetJustifyH("LEFT")
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(b.icon)
  F.coinTexture(hl)
  try(hl.SetBlendMode, hl, "ADD")
  b:SetScript("OnClick", function() pcall(F.toggleChronicle) end)
  ui.tip(b, "Force Favors", function()
    local total = F.total()
    local p = F.totals().byPlayer[F.me()]
    return total .. ", " .. Sync.favorRank(total).title .. ". This week: " .. (p and p.week or 0)
      .. ".\nClick: your Chronicle."
  end)
  F.counter = b
  F.refreshCounter()
end

-- (only while it shows: the window's own refresh redraws it as it opens)
function F.refreshCounter()
  local b = F.counter
  if not b or not ui.visible(b) then return end
  b.text:SetText(tostring(F.total()))
  b:SetWidth(22 + num(try(b.text.GetStringWidth, b.text), 20))
end

-- A unit tooltip's line for a guildmate with Favors: "Knight of the Force (47 Force Favors)", else nil.
function F.titleOf(name)
  local total = F.total(name)
  if total <= 0 then return nil end
  return Sync.favorRank(total).title .. " (" .. F.count(total) .. ")"
end

-- The Guild tab's totals for one player's rows (its characters): { all, week }.
function F.groupTotals(chars)
  local by, out = F.totals().byChar, { all = 0, week = 0 }
  for _, c in ipairs(chars or {}) do
    local t = by[c.name]
    if t then out.all, out.week = out.all + t.all, out.week + t.week end
  end
  return out
end

-- ------------------------------------------------------------ Award form --
-- Officers award Favors from the Guild tab: right-click a guildmate's row, an amount, a reason, Give.

function F.canAward(name)
  return x.isOfficer() and type(name) == "string" and name ~= "" and not F.samePlayer(name, readName())
end

function F.openAward(w, c)
  local p = F.awardForm
  if not p then
    p = ui.popup(w.frame, 260, 124)
    if not p then return end
    local function label(text, y)
      local l = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
      l:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y)
      l:SetText(text)
    end
    label("Favors", -36)
    p.amount = ui.inputBox(p, 70, -32, 40, 3, "1 to " .. Sync.FAVOR_GIVE_MAX .. ".", "How many")
    label("For", -60)
    p.reason = ui.inputBox(p, 70, -56, 176, 80, "Their deed line reads \"Honoured by you for ...\".", "What for")
    -- what was wrong with it
    p.status = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.status:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -86)
    p.status:SetWidth(150)
    p.status:SetJustifyH("LEFT")
    p.give = ui.button(p, 170, -90, 76, "Give", function()
      local n = tonumber(str(p.amount:GetText()))
      local line = F.give(p.name, n or str(p.amount:GetText()), p.reason:GetText())
      if line:find("^you honoured") then
        print_(line)
        p:Hide()
      else
        p.status:SetText(line)
      end
    end)
    p.reason:SetScript("OnEnterPressed", function() if p.give then p.give:Click() end end)
    F.awardForm = p
  end
  p.name = c.name
  p.title:SetText("Award Force Favors to " .. c.name)
  p.amount:SetText("")
  p.reason:SetText("")
  p.status:SetText("")
  p:ClearAllPoints()
  p:SetPoint("TOP", w.frame, "TOP", 0, -60)
  p:Show()
end

-- ------------------------------------------------------------- Chronicle --
-- Your deed lines, newest first, under your total and title; the awards folded long ago as one line at the end.

F.CHRON_W, F.CHRON_H, F.CHRON_ROW, F.CHRON_ROWS = 380, 420, 31, 10

function F.makeChronicle()
  local f = ui.makeChrome("Chronicle", "Chronicle", F.CHRON_W, F.CHRON_H)
  if not f then return nil end
  F.chronicle = f
  -- what's in it is on a page above the window's own frame, which the game draws its inset over: your total and title
  -- in a card's band, and under it the deeds, a dark list like the tabs'
  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -26)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  try(page.SetFrameLevel, page, num(try(f.GetFrameLevel, f), 1) + 2)
  local L, W, top = ui.LOOK, F.CHRON_W - 12, -68 -- the deeds start at top
  ui.area(page, { fill = L.detail.band, edge = L.detail.edge }, 0, 0, W, top + 4)
  ui.area(page, L.list, 0, top, W, -(F.CHRON_H - 32))
  f.coin = page:CreateTexture(nil, "ARTWORK")
  f.coin:SetSize(44, 44)
  f.coin:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)
  F.coinTexture(f.coin)
  local function text(font, x0, y, w)
    local fs = page:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x0, y)
    fs:SetWidth(w)
    fs:SetJustifyH("LEFT")
    try(fs.SetWordWrap, fs, false)
    return fs
  end
  f.total = text("GameFontNormalLarge", 64, -8, W - 74)
  f.title = text("GameFontHighlight", 64, -28, W - 74)
  f.next = text("GameFontHighlightSmall", 64, -45, W - 74)
  ui.textIn(f.next, L.subtitle)
  f.empty = ui.quietText(page:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
  f.empty:SetPoint("TOP", page, "TOP", 0, top - 50)
  f.empty:SetWidth(W - 48)
  f.empty:SetText("No deeds yet. Mail a guildmate what their tithe asks for, make what someone requested, or strike "
    .. "down a player marked kill on sight.")
  f.rows, f.offset = {}, 0
  for i = 1, F.CHRON_ROWS do
    local r = x.newFrame("Frame", nil, page)
    r:SetSize(W - 26, F.CHRON_ROW)
    r:SetPoint("TOPLEFT", page, "TOPLEFT", 2, top - 2 - (i - 1) * F.CHRON_ROW)
    try(r.EnableMouse, r, true)
    r.stripe = r:CreateTexture(nil, "BACKGROUND")
    r.stripe:SetAllPoints()
    ui.paint(r.stripe, L.stripe)
    r.n = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.n:SetPoint("TOPLEFT", r, "TOPLEFT", 4, -2)
    r.n:SetWidth(34)
    r.n:SetJustifyH("RIGHT")
    r.line = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.line:SetPoint("TOPLEFT", r, "TOPLEFT", 48, -3)
    r.line:SetWidth(W - 26 - 52)
    r.line:SetJustifyH("LEFT")
    try(r.line.SetWordWrap, r.line, false)
    r.when = ui.quietText(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    r.when:SetPoint("TOPLEFT", r.line, "BOTTOMLEFT", 0, -1)
    r.when:SetJustifyH("LEFT")
    -- the whole line, should it be cut
    r:SetScript("OnEnter", function(self)
      local tt = GameTooltip
      if not tt or not self.full then return end
      try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
      try(tt.SetText, tt, self.full, 1, 1, 1, 1, true)
      try(tt.Show, tt)
    end)
    r:SetScript("OnLeave", x.hideTooltip)
    r:Hide()
    f.rows[i] = r
  end
  f.slider = ui.scrollBar(page, function(o)
    if o ~= f.offset then
      f.offset = o
      F.drawChronicle()
    end
  end)
  if f.slider then
    f.slider:SetPoint("TOPRIGHT", page, "TOPRIGHT", -4, top - 2)
    f.slider:SetHeight(F.CHRON_ROWS * F.CHRON_ROW)
  end
  try(f.EnableMouseWheel, f, true)
  f:SetScript("OnMouseWheel", function(_, delta)
    f.offset = math.max(0, math.min(f.maxOffset or 0, f.offset - delta * 2))
    if f.slider then f.slider:SetValue(f.offset) end
    F.drawChronicle()
  end)
  f:HookScript("OnShow", function() pcall(F.drawChronicle) end)
  ui.closeOnEscape(f)
  return f
end

-- This player's deeds, newest first: { n, line, at }, and the folded ones as one entry at the end.
function F.myDeeds()
  local st, me = F.store(), F.me()
  local out, earlier = {}, 0
  for _, r in pairs(st.records) do
    if type(r) == "table" and F.mainOf(r.to) == me then out[#out + 1] = r end
  end
  table.sort(out, function(a, b) return a.at > b.at end)
  for name, n in pairs(st.earlier.totals) do
    if F.mainOf(name) == me then earlier = earlier + num(n, 0) end
  end
  if earlier > 0 then
    local before = str(try(date, "%d %b %Y", st.earlier.through))
    out[#out + 1] = { n = earlier, line = "Earlier deeds" .. (before ~= "" and (", from before " .. before) or "") .. ".",
      earlier = true }
  end
  return out
end

function F.drawChronicle()
  local f = F.chronicle
  if not f then return end
  local total = F.total()
  local rank = Sync.favorRank(total)
  local p = F.totals().byPlayer[F.me()]
  f.total:SetText(F.count(total))
  f.title:SetText(rank.title)
  f.next:SetText((rank.nextAt and ((rank.nextAt - total) .. " more to " .. rank.nextTitle .. ". ") or "The highest rank. ")
    .. "This week: " .. (p and p.week or 0) .. ".")
  local deeds = F.myDeeds()
  f.maxOffset = math.max(0, #deeds - F.CHRON_ROWS)
  f.offset = math.max(0, math.min(f.maxOffset, f.offset or 0))
  if f.slider then
    f.slider:SetMinMaxValues(0, f.maxOffset)
    if f.maxOffset > 0 then f.slider:Show() else f.slider:Hide() end
  end
  if #deeds == 0 then f.empty:Show() else f.empty:Hide() end
  for i, r in ipairs(f.rows) do
    local d = deeds[f.offset + i]
    if d then
      r.n:SetText("+" .. d.n)
      r.line:SetText(d.line)
      r.full = d.line
      r.when:SetText(d.earlier and "" or x.ago(d.at))
      if (f.offset + i) % 2 == 0 then r.stripe:Show() else r.stripe:Hide() end
      r:Show()
    else
      r:Hide()
    end
  end
end

function F.openChronicle()
  local f = F.chronicle or F.makeChronicle()
  if not f then return end
  f:Show()
  F.drawChronicle()
end

function F.toggleChronicle()
  if F.chronicle and F.chronicle:IsShown() then F.chronicle:Hide() else F.openChronicle() end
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
  elseif verb == "test" then
    if not (ns.favorsFx and type(ns.favorsFx.test) == "function") then return "the Favors animation isn't loaded." end
    local kind = args:lower()
    pcall(ns.favorsFx.test, kind ~= "" and kind or nil)
    return nil
  elseif verb == "top" then
    local week = Sync.weekStart(time())
    local top = F.top(week, week + Sync.WEEK, 5)
    if #top == 0 then return "no Force Favors earned this week yet." end
    print_("this week's Force Favors, since Tuesday's reset:")
    for i, t in ipairs(top) do print_("  " .. i .. ". " .. t.name .. ": " .. t.n) end
    return nil
  elseif verb == "herald" then
    local a = args:lower()
    if a ~= "on" and a ~= "off" then
      return "the weekly herald is " .. (F.heraldOn() and "on" or "off") .. ": /ff favors herald off | on (officers)."
    end
    return F.setHerald(a == "on")
  elseif verb == "" then
    F.toggleChronicle()
    return nil
  end
  ui.printHelp("/ff favors")
  return nil
end

-- ------------------------------------------------------------------ sync --

-- Folds the awards from before this fold's reset (Sync.favorFold), and forgets what was shown of them.
function F.fold()
  local st = F.store()
  if not Sync.foldFavors(st, Sync.favorFold(x.share.now())) then return end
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
  -- (a fold clamped by F.store isn't a week's reset: sent, it would fold everyone's awards up to now)
  if through > 0 and through == Sync.weekStart(through) and through >= theirFold and have[ekey] ~= mine[ekey] then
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

ff.kos.onKill = function(guid, name) pcall(F.kosKill, guid, name) end
ff.asks.onDone = F.craftDone
ff.asks.canThank, ff.asks.thanked, ff.asks.thank = F.canThank, F.thanked, F.thank

x.share.lists.F = {
  field = "favors",
  stamps = F.digest,
  answer = function(have) F.answer(have) end,
  arrived = function(p, who) F.arrived(p, who) end,
  prune = F.fold,
}

local ev = CreateFrame and CreateFrame("Frame") or nil
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "BAG_UPDATE_DELAYED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event)
    if event == "MAIL_INBOX_UPDATE" then
      if F.mail then pcall(F.mailChanged) end
    elseif event == "BAG_UPDATE_DELAYED" then
      if F.mail and #F.mail.pending > 0 then F.settleSoon() end
    elseif event == "MAIL_SHOW" then
      pcall(F.mailOpened)
    elseif event == "MAIL_CLOSED" then
      pcall(F.mailClosed)
    elseif event == "PLAYER_LOGIN" and not F.loginAt then
      F.loginAt = time()
      after(F.HOLD_MIN, F.release)
      after(F.HERALD_EVERY / 2, F.heraldLoop)
      -- what's no longer needed: kills and mails paid over an hour ago
      local st, now = F.store(), time()
      for _, list in ipairs({ st.kills, st.mails }) do
        for k, at in pairs(list) do
          if now - num(at, 0) >= math.max(F.KILL_EVERY, F.MAIL_EVERY) then list[k] = nil end
        end
      end
    end
  end)
end
