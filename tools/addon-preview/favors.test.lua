-- Force Favors on pretend clients (run by kos.test.ts): the awards for deeds the addon sees, vouched for by someone
-- other than the one they pay; their sync to the guild and to a late login; folding old ones; ranks; one receive
-- moment per batch (ns.favorsFx stubbed); officers' awards; the weekly herald; and no taint on a controller client.
-- Every addon message one client sends reaches the others, as the guild channel does.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end -- an older engine's combat log (each test sets what it says)

-- Wednesday 2026-10-28 20:00 UTC: a day after a weekly reset
local now = 1793217600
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
  { name = "Mira Dawnfeather", class = "PRIEST", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Late Lurker", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Pad Player", class = "ROGUE", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Sprout Bonesaw", class = "MAGE", level = 10, online = false, rank = "Alt", rankIndex = 4 },
}
local ITEMS = { [2447] = { name = "Peacebloom", quality = 1, sub = "Herb" }, [785] = { name = "Mageroyal", quality = 1 },
  [13464] = { name = "Golden Sansam", quality = 1, sub = "Herb" },
  [13446] = { name = "Major Healing Potion", quality = 1, sub = "Potion" }, [10514] = { name = "Mithril Frag Bomb" } }

local clients = {}
-- A client of the guild, with ns.favorsFx stubbed to keep each moment it's handed (c.moments). extra: more
-- FakeGame options; noFx: no animation file; sources: other addon files (an older addon).
local function mk(name, class, guid, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c and o.online then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  c.env.UnitGUID = function(u) if u == "player" then return guid end return nil end
  c.moments = {}
  if not (extra and extra.noFx) then
    c.ns.favorsFx = { play = function(m) c.moments[#c.moments + 1] = m end, test = function(kind) c.tested = kind or "award" end }
  end
  clients[#clients + 1] = c
  return c
end

local function login(c)
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  c.fire("GUILD_ROSTER_UPDATE")
end

local function said(c, text)
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then return true end
  end
  return false
end

local function records(c)
  local db = c.db().favors
  return db and db.records or {}
end

local function count(t)
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n
end

-- The one record in c's store matching kind and to, or nil.
local function find(c, kind, to)
  for id, r in pairs(records(c)) do
    if r.kind == kind and (to == nil or r.to == to) then return r, id end
  end
end

local A = mk("Azujin Rimetusk", "SHAMAN", "Player-1-A", { rankIndex = 1 })
local B = mk("Grukka Bonesaw", "WARRIOR", "Player-1-B")
for _, c in ipairs(clients) do login(c) end
run(150) -- past the login sync
local S = A.ns.Sync
local FA, FB = A.ns.favors, B.ns.favors
check(FA and FB, "Favors.lua is loaded")

-- ------------------------------------------------------------- officers' awards --
A.slash("favors give Grukka Bonesaw 5 - leading the Onyxia run")
local r = find(A, "officer", "Grukka Bonesaw")
check(r and r.n == 5 and r.by == "Azujin Rimetusk" and r.line == "Honoured by Azujin Rimetusk for leading the Onyxia run.",
  "an officer's award is kept: " .. FakeGame.serialize(r))
run(10)
local rb = find(B, "officer", "Grukka Bonesaw")
check(rb and rb.n == 5 and rb.line == r.line, "and reaches the guildmate")
check(FB.total() == 5, "whose total is the sum of their records: " .. FB.total())
run(10)
check(#B.moments == 1 and B.moments[1].total == 5 and B.moments[1].from == 0 and #B.moments[1].awards == 1
  and B.moments[1].awards[1].n == 5 and B.moments[1].awards[1].line == r.line and B.moments[1].rank == nil,
  "it plays as one moment: " .. FakeGame.serialize(B.moments))
check(said(B, "Honoured by Azujin Rimetusk"), "and the deed line goes in chat")
check(#A.moments == 0, "the giver gets no moment")

-- refusals: officers only, someone else, a guildmate, 1 to 100, and a reason
local before = count(records(A))
B.slash("favors give Azujin Rimetusk 5 - nice")
check(said(B, "only officers") and count(records(B)) == before, "a member can't award")
A.slash("favors give Azujin Rimetusk 5 - me")
check(said(A, "someone else's deeds"), "nor an officer themself")
A.slash("favors give Nobody Here 5 - who")
check(said(A, "isn't in the guild"), "nor someone outside the guild")
A.slash("favors give Grukka Bonesaw 0 - nothing")
A.slash("favors give Grukka Bonesaw 101 - too much")
check(said(A, "1 to 100"), "1 to 100 at a time")
A.slash("favors give Grukka Bonesaw 3")
check(said(A, "say what for"), "with a reason")
check(count(records(A)) == before, "none of those made an award")
A.slash("favors give Grukka 3 - for the potions")
check(find(A, "officer", "Grukka Bonesaw") and said(A, "you honoured Grukka Bonesaw with 3"), "a first name finds the member")
local potions
for _, rr in pairs(records(A)) do if rr.n == 3 then potions = rr end end
check(potions and potions.line == "Honoured by Azujin Rimetusk for the potions.", "the line reads well: " .. tostring(potions and potions.line))
run(10)
check(#B.moments == 2 and B.moments[2].from == 5 and B.moments[2].total == 8, "each award its moment")

-- -------------------------------------------------------- the format and old clients --
do
  local id = "o/Azujin Rimetusk/" .. S.b36(now) .. "/1"
  local rec = { to = "Grukka Bonesaw", n = 7, kind = "officer", by = "Azujin Rimetusk", at = now,
    line = string.rep("for holding the bridge; ", 10) }
  local body = S.encodeFavor(id, rec)
  local msgs = S.chunk("F", id, now, body)
  check(#msgs == 1 and #msgs[1] <= 255, "an award is one message")
  local d = S.decodeFavor(id, now, body)
  check(d and d.to == "Grukka Bonesaw" and d.n == 7 and d.kind == "officer" and d.by == "Azujin Rimetusk" and d.at == now
    and #d.line > 20, "an award comes back whole")
  check(S.decodeFavor(id, now, S.encodeFavor(id, { to = "Grukka Bonesaw", n = 500, kind = "officer", by = "X Y", at = now,
    line = "x" })) == nil, "an award past what its deed pays is refused")
  check(S.decodeFavor(id, now, S.encodeFavor(id, { to = "X Y", n = 2, kind = "craft", by = "X Y", at = now,
    line = "x" })) == nil, "an award its earner vouched for is refused (a kill aside)")
  check(S.decodeFavor(id, now, S.encodeFavor(id, { to = "X Y", n = 2, kind = "kill", by = "X Y", at = now, line = "x" })),
    "a kill is vouched for by its killer")
  check(S.decodeRequest("0~~~~~~~").favors == nil, "an addon from before Force Favors asks for none")
  check(S.decodeRequest(S.encodeRequest(0, {}, {}, {}, {}, {}, {}, {}, { d1 = 3 })).favors.d1 == 3, "R carries the digest")
  check(#S.split(S.encodeRequest(0, {}, {}, {}, {}, {}, {}, {}), "~") == 8, "and without it, R is as before")
end

-- --------------------------------------------------------------- a late login --
local C = mk("Late Lurker", "MAGE", "Player-1-C")
login(C)
run(150)
check(find(C, "officer", "Grukka Bonesaw") and count(records(C)) == count(records(A)),
  "a late login is sent every award: " .. count(records(C)) .. " of " .. count(records(A)))
check(C.ns.favors.total("Grukka Bonesaw") == 8, "and counts the same totals")
check(#C.moments == 0, "the guild's past isn't played to a first login")

-- Grukka logs out; an award comes while he's away; he logs back in and it plays, once the login sync settles
B.online = false
A.slash("favors give Grukka Bonesaw 4 - minding the bank while I was out")
run(2 * 3600) -- away an evening: past the hour the addon waits between its requests
local B2 = mk("Grukka Bonesaw", "WARRIOR", "Player-1-B", { db = B.db() })
login(B2)
run(20)
check(#B2.moments == 0, "held while the login sync settles")
run(130)
check(#B2.moments == 1 and B2.moments[1].awards[1].n == 4 and B2.moments[1].from == 8 and B2.moments[1].total == 12
  and B2.moments[1].rank == "Squire", "then the award from while he was away plays, crossing into Squire: "
  .. FakeGame.serialize(B2.moments))
B = B2
FB = B.ns.favors

-- an addon from before Force Favors: it ignores the awards, and its request gets none back
local OLD = {}
for _, s in ipairs(SOURCES) do if s.name ~= "Favors.lua" and s.name ~= "FavorsFx.lua" then OLD[#OLD + 1] = s end end
local O = mk("Old Timer", "DRUID", "Player-1-O", { sources = OLD, noFx = true })
local heard = {}
local realFire = O.fire
O.fire = function(event, prefix, msg, ...)
  if event == "CHAT_MSG_ADDON" then heard[#heard + 1] = msg end
  return realFire(event, prefix, msg, ...)
end
login(O)
run(150)
local fs = 0
for _, m in ipairs(heard) do if tostring(m):sub(1, 2) == "1F" then fs = fs + 1 end end
check(fs == 0, "an old addon's request is sent no awards: " .. fs)
A.slash("favors give Grukka Bonesaw 1 - the old way")
run(10)
check(O.db().favors == nil and not said(O, "went wrong"), "and one sent to the guild passes it by")
O.online = false

-- ------------------------------------------------------------ a kill-on-sight kill --
-- The killer's own addon: PARTY_KILL with them the source, the victim a mark (by GUID or name); 2, once an hour each.
A.slash("kos Itz Shifty - ganks the flight master")
run(10)
local function partyKill(c, srcGuid, dstGuid, dstName)
  c.env.CombatLogGetCurrentEventInfo = function()
    return 0, "PARTY_KILL", false, srcGuid, "Someone", 0x511, 0, dstGuid, dstName, 0x548
  end
  c.fire("COMBAT_LOG_EVENT_UNFILTERED")
end
local kills0 = #A.moments
partyKill(A, "Player-1-A", "Player-1-S", "Itz Shifty")
local kr = find(A, "kill", "Azujin Rimetusk")
check(kr and kr.n == 2 and kr.by == "Azujin Rimetusk" and kr.line == "Struck down Itz Shifty, marked kill on sight.",
  "killing a marked player pays 2: " .. FakeGame.serialize(kr))
run(5)
check(#A.moments == kills0 + 1 and A.moments[#A.moments].awards[1].line == kr.line, "and plays at once")
partyKill(A, "Player-1-A", "Player-1-S", "Itz Shifty")
local function kills(c)
  local n = 0
  for _, rr in pairs(records(c)) do if rr.kind == "kill" then n = n + 1 end end
  return n
end
check(kills(A) == 1, "once an hour per marked player")
partyKill(A, "Player-1-A", "Player-1-Q", "Random Passerby")
partyKill(A, "Player-1-B", "Player-1-S", "Itz Shifty")
check(kills(A) == 1, "an unmarked player, or another's kill, pays nothing")
run(10)
check(kills(B) == 1, "the kill reaches the guild")
run(3600)
partyKill(A, "Player-1-A", "Player-1-S", "Itz Shifty-Realm")
check(kills(A) == 2, "an hour on, he pays again (the realm aside)")
-- the newer engine forbids addons the combat log: no kills seen there
issecretvalue = function() return false end
local N = mk("Newer Engine", "MAGE", "Player-1-N")
issecretvalue = nil
login(N)
N.env.CombatLogGetCurrentEventInfo = function() return 0, "PARTY_KILL", false, "Player-1-N", "x", 0, 0, "Player-1-S", "Itz Shifty" end
N.fire("COMBAT_LOG_EVENT_UNFILTERED")
check(kills(N) == 0, "the newer engine's log is never read")
N.online = false

-- ------------------------------------------------------------ a craft request done --
-- Grukka asks for bombs; Azujin takes it; Grukka presses Done: his addon credits Azujin 2, once per request.
local BOMB = { key = "Engineering#i10514", prof = "Engineering", item = 10514 }
local _, reqId = B.ns.ff.asks.create(BOMB, 10, false, "for Thursday")
run(10)
check(A.db().requests[reqId], "the request reaches the crafter")
check(A.ns.ff.asks.set(reqId, "claimed"), "who takes it")
run(10)
check(B.db().requests[reqId].claimer == "Azujin Rimetusk", "and the asker hears")
local crafts0 = count(records(B))
check(B.ns.ff.asks.set(reqId, "done"), "the asker presses Done")
local cr = find(B, "craft", "Azujin Rimetusk")
check(cr and cr.n == 2 and cr.by == "Grukka Bonesaw" and cr.line == "Made 10 Mithril Frag Bombs for Grukka Bonesaw.",
  "the crafter is credited 2: " .. FakeGame.serialize(cr))
check(not B.ns.ff.asks.set(reqId, "done") and count(records(B)) == crafts0 + 1, "once per request")
run(10)
check(find(A, "craft", "Azujin Rimetusk"), "the crafter's addon hears it")
-- the crafter marking it made himself vouches for nothing
local _, req2 = B.ns.ff.asks.create({ key = "Engineering#i13446", prof = "Engineering", item = 13446 }, 1, false, "")
run(10)
A.ns.ff.asks.set(req2, "claimed")
run(10)
A.ns.ff.asks.set(req2, "done")
run(10)
local crafts = 0
for _, rr in pairs(records(A)) do if rr.kind == "craft" then crafts = crafts + 1 end end
check(crafts == 1, "Made it by the crafter pays nothing")
-- an unclaimed request done pays nobody
local _, req3 = B.ns.ff.asks.create({ key = "Engineering#i785", prof = "Engineering", item = 785 }, 1, false, "")
B.ns.ff.asks.set(req3, "done")
check(count(records(B)) == crafts0 + 1, "nor one nobody took")

-- ------------------------------------------------------------------ tithe mail --
-- Grukka carries 12 Peacebloom and asks for 40 for his Alchemy. At his mailbox the addon only reads the inbox: what
-- left a tithe mail and reached his bags is credited to its sender, 1 per item kind the ask still wanted, 2 for the
-- one that finishes it.
local function mails(c)
  local out = {}
  for _, rr in pairs(records(c)) do if rr.kind == "mail" then out[#out + 1] = rr end end
  table.sort(out, function(a, b) return a.line < b.line end)
  return out
end
B.opts.bags = { [0] = { { id = 2447, count = 12 } } }
B.fire("BAG_UPDATE_DELAYED")
run(15)
B.db().characters["Grukka Bonesaw"].professions = { { name = "Alchemy", skill = 100, max = 150 } }
B.db().characters["Sprout Bonesaw"] = { name = "Sprout Bonesaw", guild = "Fantasy Force", class = "MAGE", level = 10 }
B.slash("tithe ask 2447 40 - leveling Alchemy")
local askId = S.titheId("ask", "Grukka Bonesaw", 2447)
check(B.db().tithes[askId] and B.db().tithes[askId].have == 12 and B.db().tithes[askId].prof == "Alchemy", "the ask is open")
B.mail.inbox = {
  { sender = "Azujin Rimetusk", subject = "Tithe: Peacebloom", items = { { id = 2447, count = 10 } } },
  { sender = "Mira Dawnfeather", subject = "Tithe: Peacebloom and 1 more", items = { { id = 2447, count = 20 }, { id = 785, count = 5 } } },
  { sender = "Auction House", subject = "Auction won: Peacebloom", items = { { id = 2447, count = 5 } } },
  { sender = "Late Lurker", subject = "Tithe: Peacebloom", items = { { id = 2447, count = 30 } } },
  { sender = "Sprout Bonesaw", subject = "Tithe: Peacebloom", items = { { id = 2447, count = 3 } } },
  { sender = "Pad Player", subject = "Tithe: Peacebloom", items = { { id = 2447, count = 4 } } },
}
B.openMail()
run(1)
check(#mails(B) == 0, "opening the mailbox pays nothing")
B.mail.inbox[6].items[1] = false -- gone from the inbox, never reaching the bags
B.fire("MAIL_INBOX_UPDATE")
run(3)
check(#mails(B) == 0, "only what reaches the bags counts")
B.returnMail(4)
run(3)
check(#mails(B) == 0, "a mail sent back pays nothing")
B.takeMail(4, 1) -- Grukka's own alt's
run(3)
check(#mails(B) == 0, "nor one from your own alt")
B.takeMail(1, 1)
run(3)
local m1 = mails(B)
check(#m1 == 1 and m1[1].to == "Azujin Rimetusk" and m1[1].by == "Grukka Bonesaw" and m1[1].n == 1
  and m1[1].line == "Tithed 10 Peacebloom to the Alchemy cause.", "taking a tithe mail credits its sender 1: "
  .. FakeGame.serialize(m1))
B.takeMail(2, 2) -- the Mageroyal: nobody asked for it
run(3)
check(#mails(B) == 1, "an item nobody asked for pays nothing")
B.takeMail(2, 1) -- 20 more: 12 + 10 + 20 is all 40
run(3)
local m2 = mails(B)
check(#m2 == 2 and m2[2].to == "Mira Dawnfeather" and m2[2].n == 2, "the mail that finishes the ask pays 2: "
  .. FakeGame.serialize(m2))
B.takeMail(3, 1)
run(3)
check(#mails(B) == 2, "an auction's mail pays nothing")
B.closeMail()
run(10)
check(#mails(A) == 2, "the tithe awards reach the guild")
check(A.moments[#A.moments].awards[1].line == "Tithed 10 Peacebloom to the Alchemy cause.", "and play for their senders")

-- the bank alt credits what's sent for the raid supplies: reagents for a goal nobody is named to make, and the
-- finished goal itself
local L = C -- Late Lurker keeps the guild bank's bags
L.db().bank = { source = "alt", by = "Late Lurker", updated = now, tabs = { { name = "Bags", items = {} } } }
A.slash("tithe goal 13446 10 - Thursday raid")
run(10)
L.ns.tithe.changed()
L.opts.bags = { [0] = {} }
L.mail.inbox = {
  { sender = "Azujin Rimetusk", subject = "Tithe: Golden Sansam", items = { { id = 13464, count = 10 } } },
  { sender = "Grukka Bonesaw", subject = "Tithe: Major Healing Potion", items = { { id = 13446, count = 3 } } },
}
L.openMail()
L.takeMail(1, 1)
L.takeMail(2, 1)
run(3)
L.closeMail()
local lm = {}
for _, rr in ipairs(mails(L)) do if rr.by == "Late Lurker" then lm[#lm + 1] = rr end end
check(#lm == 2 and lm[1].line == "Tithed 10 Golden Sansam to the raid supplies." and lm[1].to == "Azujin Rimetusk"
  and lm[2].line == "Tithed 3 Major Healing Potion to the raid supplies." and lm[2].to == "Grukka Bonesaw",
  "the bank alt credits both: " .. FakeGame.serialize(lm))
