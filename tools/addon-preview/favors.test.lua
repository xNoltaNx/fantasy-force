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
    time = function() return now end, now = function() return now end,
    -- a client set offline (logged out) runs nothing more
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
  c.env.UnitGUID = function(u) if u == "player" then return guid end return nil end
  c.moments = {}
  if extra and extra.noFx then
    c.ns.favorsFx = nil -- as if FavorsFx.lua weren't loaded
  elseif extra and extra.realFx then
    -- FavorsFx.lua's own animation, with what reaches it written down
    local fx = c.ns.favorsFx
    local play, test = fx.play, fx.test
    fx.play = function(m) c.moments[#c.moments + 1] = m return play(m) end
    fx.test = function(kind) c.tested = kind or "award" return test(kind) end
  else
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
-- the mailbox closed before the bags caught up (the server's a moment behind): it counts once they do
L.mail.inbox = { { sender = "Mira Dawnfeather", subject = "Tithe: Major Healing Potion", items = { { id = 13446, count = 2 } } } }
L.openMail()
L.mail.inbox[1].items[1] = false
L.fire("MAIL_INBOX_UPDATE")
L.closeMail()
run(1)
table.insert(L.opts.bags[0], { id = 13446, count = 2 })
L.fire("BAG_UPDATE_DELAYED")
run(5)
local late
for _, rr in ipairs(mails(L)) do if rr.by == "Late Lurker" and rr.to == "Mira Dawnfeather" then late = rr end end
check(late and late.line == "Tithed 2 Major Healing Potion to the raid supplies.", "a mail taken just before closing counts")
run(10)

-- -------------------------------------------------------------------- folding --
-- Awards from before the fold (the reset nine weeks before this week's) become one earlier total per member, at the
-- same reset on every client; a client that missed an award takes the higher total from one that didn't.
do
  local st = {}
  S.storeFavor(st, "o/1", { to = "Ann A", n = 5, kind = "officer", by = "Bob B", at = 1000, line = "x" })
  S.storeFavor(st, "o/2", { to = "Ann A", n = 3, kind = "officer", by = "Bob B", at = 5000, line = "x" })
  S.storeFavor(st, "o/3", { to = "Cid C", n = 2, kind = "officer", by = "Bob B", at = 9000, line = "x" })
  check(S.foldFavors(st, 6000) and st.earlier.totals["Ann A"] == 8 and st.records["o/3"] and count(st.records) == 1,
    "folding moves what's before the reset into the earlier totals")
  check(not S.storeFavor(st, "o/4", { to = "Ann A", n = 1, kind = "officer", by = "Bob B", at = 4000, line = "x" }),
    "an award from before the fold isn't taken in again")
  check(not S.foldFavors(st, 6000), "folding twice at a reset changes nothing")
  check(not S.mergeEarlier(st, 6000, { ["Ann A"] = 7 }) and st.earlier.totals["Ann A"] == 8,
    "another client's lower earlier total changes nothing")
  check(S.mergeEarlier(st, 6000, { ["Ann A"] = 9 }) and st.earlier.totals["Ann A"] == 9, "a higher one is taken")
  check(S.mergeEarlier(st, 10000, { ["Dee D"] = 4 }) and st.earlier.totals["Cid C"] == 2 and count(st.records) == 0
    and st.earlier.through == 10000, "a later reset folds here first")
  check(not S.mergeEarlier(st, 6000, { ["Ann A"] = 50 }), "an older reset's totals are left")
  check(S.weekStart(now) == 1793113200 and S.weekStart(1793113200) == 1793113200 and S.weekStart(1793113199) == 1793113200 - S.WEEK,
    "the week starts at Tuesday's 15:00 UTC reset")
end
local grukka = A.ns.favors.total("Grukka Bonesaw")
check(C.ns.favors.total("Grukka Bonesaw") == grukka, "the late login agrees before the fold")
local missed, missedN
for id, rr in pairs(records(C)) do
  if rr.to == "Grukka Bonesaw" and rr.kind == "officer" then missed, missedN = id, rr.n break end
end
C.db().favors.records[missed] = nil -- a message it never got
C.ns.favors.changed()
now = now + 10 * S.WEEK
for _, c in ipairs({ A, C }) do c.ns.favors.fold() end
check(count(records(A)) == 0 and A.db().favors.earlier.through == S.favorFold(now), "ten weeks on, every award is folded")
check(A.ns.favors.total("Grukka Bonesaw") == grukka, "and the lifetime total stays: " .. A.ns.favors.total("Grukka Bonesaw"))
check(C.ns.favors.total("Grukka Bonesaw") == grukka - missedN, "the client that missed one folds less")
C.slash("guild") -- a window opens: it asks the guild
run(150)
C.slash("guild")
check(C.ns.favors.total("Grukka Bonesaw") == grukka, "and takes the guild's higher total: " .. C.ns.favors.total("Grukka Bonesaw"))
check(S.encodeEarlier(C.db().favors.earlier.totals) == S.encodeEarlier(A.db().favors.earlier.totals), "every client agrees")

-- ------------------------------------------------- several at once, and a rank --
local g0 = B.ns.favors.total()
local m0 = #B.moments
A.slash("favors give Grukka Bonesaw 10 - the first wave")
A.slash("favors give Grukka Bonesaw 10 - the second wave")
A.slash("favors give Grukka Bonesaw 10 - the third wave")
run(10)
check(#B.moments == m0 + 1, "three awards close together play as one moment: " .. (#B.moments - m0))
local mm = B.moments[#B.moments]
check(#mm.awards == 3 and mm.from == g0 and mm.total == g0 + 30 and mm.awards[1].line:find("first wave", 1, true),
  "carrying each award: " .. FakeGame.serialize(mm))
check(g0 < 40 and mm.total >= 40 and mm.rank == "Knight of the Force", "and the rank it crossed into")
check(said(B, "new rank") and said(B, "Knight of the Force"), "which chat says too")
check(B.ns.favors.rankOf(B.ns.favors.total()).title == "Knight of the Force" and S.favorRank(0).title == "Recruit"
  and S.favorRank(750).title == "Legend of the Force" and S.favorRank(299).title == "Champion of the Force", "the ranks")
-- behind a busy queue the awards go out a second apart (the server's pace): still one moment
local c0 = #C.moments
for i = 1, 12 do A.ns.ffx.enqueue("Z", "busy" .. i, now, "x", 0, false) end -- a kind nobody reads
A.slash("favors give Late Lurker 1 - the first watch")
A.slash("favors give Late Lurker 1 - the second watch")
A.slash("favors give Late Lurker 1 - the third watch")
run(40)
check(#C.moments == c0 + 1 and #C.moments[#C.moments].awards == 3,
  "awards a second apart through a busy queue are one moment: " .. (#C.moments - c0))
for _, kind in ipairs({ "rank", "combat", "many" }) do
  B.slash("favors test " .. kind)
  check(B.tested == kind, "/ff favors test " .. kind .. " plays the animation's own test")
end
B.slash("favors test")
check(B.tested == "award", "/ff favors test plays an award")
local Q = mk("Quiet Client", "MAGE", "Player-1-Q2", { noFx = true })
Q.slash("favors test")
check(said(Q, "isn't loaded"), "without the animation it says so")
Q.online = false

-- ----------------------------------------------------------------- the herald --
-- After the weekly reset one online officer's addon heralds last week's top three in guild chat; the claim on the
-- week is shared, so only one posts.
local function posts(c)
  local out = {}
  for _, s in ipairs(c.said or {}) do if s.chatType == "GUILD" then out[#out + 1] = s.msg end end
  return out
end
local M = mk("Mira Dawnfeather", "PRIEST", "Player-1-M", { rankIndex = 1 })
login(M)
run(150)
A.slash("favors give Mira Dawnfeather 6 - healing the bridge")
run(10)
B.slash("favors top")
check(said(B, "this week") and said(B, "Grukka Bonesaw") and #posts(B) == 0, "/ff favors top tells you alone")
now = S.weekStart(now) + S.WEEK + 30 -- just past the next reset
run(900)
local all = {}
for _, c in ipairs({ A, M, B, C }) do for _, p in ipairs(posts(c)) do all[#all + 1] = p end end
check(#all == 1, "one officer heralds the week: " .. table.concat(all, " | "))
check(all[1]:find("Grukka Bonesaw", 1, true) and all[1]:find("Mira Dawnfeather", 1, true) and all[1]:find("30", 1, true)
  and #all[1] <= 255, "naming the week's leaders: " .. all[1])
local herald = #posts(A) == 1 and A or M
local other = herald == A and M or A
run(3600)
check(#posts(A) + #posts(M) == 1, "and only once")
-- the other officer, away when it went out, comes back within the hour: the claim is passed on, no second herald
other.online = false
local O2 = mk(other.name, "PRIEST", "Player-1-X", { rankIndex = 1, db = other.db() })
other.db().favors.heralds = {} -- it never heard the claim
other.db().sync.lastRequest = now -- and asked the guild within the hour, so it won't at login
login(O2)
run(600)
check(#posts(O2) == 0, "an officer who missed the claim hears it and stands down")
-- off for the guild: an officer's switch, shared
B.slash("favors herald off")
check(said(B, "only officers"), "a member can't turn it off")
herald.slash("favors herald off")
run(10)
check(O2.db().favors.settings.herald == false, "an officer can, for every officer's addon")
herald.slash("favors give Grukka Bonesaw 2 - still busy") -- (Azujin's first client may have logged out)
run(10)
now = S.weekStart(now) + S.WEEK + 30
run(900)
check(#posts(herald) + #posts(O2) == 1, "switched off, nobody heralds: " .. table.concat(posts(herald), " | ") .. " / "
  .. table.concat(posts(O2), " | "))
herald.slash("favors herald on")
run(10)
check(O2.db().favors.settings.herald ~= false, "and back on")
-- nobody with the addon and an officer's rank is online after the reset: it waits for one
herald.slash("favors give Grukka Bonesaw 1 - one more")
run(10)
local backDb = herald.db()
for _, c in ipairs({ A, M, O2 }) do c.online = false end
now = S.weekStart(now) + S.WEEK + 30
run(900)
local back = mk(herald.name, "PRIEST", "Player-1-Y", { rankIndex = 1, db = backDb })
login(back)
run(900)
check(#posts(back) == 1 and posts(back)[1]:find("Grukka Bonesaw", 1, true), "the first officer back heralds the week: "
  .. table.concat(posts(back), " | "))
-- two officers look at once; the first's claim waits behind a long queue (about one message a second), so the
-- other's goes out first: that one stands, the first takes its own back, and one herald goes out
local O3 = mk(other.name, "PRIEST", "Player-1-Z", { rankIndex = 1, db = O2.db() })
login(O3)
run(150)
back.slash("favors give Late Lurker 2 - the night watch")
run(10)
back.ns.ffx.rand = function(lo) return lo end -- back claims 1 s after looking ...
O3.ns.ffx.rand = function(_, hi) return hi end -- ... the other 30 s after
now = S.weekStart(now) + S.WEEK + 30
for i = 1, 70 do back.ns.ffx.enqueue("Z", "busy" .. i, now, "x", 0, false) end -- a kind nobody reads
run(900)
check(#posts(back) == 1 and #posts(O3) == 1, "a claim that went out first stands, and one officer heralds: "
  .. table.concat(posts(back), " | ") .. " / " .. table.concat(posts(O3), " | "))
O3.online = false
-- the officer who claimed the week reloads before posting: back in, it posts its claim
back.slash("favors give Late Lurker 1 - the dawn watch")
run(10)
now = S.weekStart(now) + S.WEEK + 30
run(10)
back.online = false
check(#posts(back) == 1, "(it reloaded before its herald went out)")
back = mk(back.name, "PRIEST", "Player-1-W", { rankIndex = 1, db = back.db() })
login(back)
run(900)
check(#posts(back) == 1 and posts(back)[1]:find("Late Lurker", 1, true), "an officer's claim from before a reload is heralded")

-- ------------------------------------------------------------- where it shows --
-- Grukka: the counter on the window's header, the Chronicle behind it, the minimap button's tooltip. His 47: 13 from
-- officers and 1 for the potions he mailed the bank alt (folded), then 30 + 2 + 1 from officers.
local FG = B.ns.favors
local mine = FG.total()
check(mine == 47 and FG.rankOf(mine).title == "Knight of the Force", "Grukka's lifetime total: " .. mine)
B.slash("guild")
local counter = FG.counter
check(counter and counter:IsVisible(), "the window's header carries the Favors counter")
check(counter.text._text == "47" and counter.icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Favor",
  "the coin and the number: " .. tostring(counter.text._text))
FakeGame.click(B, counter)
local ch = FG.chronicle
check(ch and ch:IsVisible(), "clicking it opens the Chronicle")
check(ch.total._text:find("47", 1, true) and ch.title._text == "Knight of the Force", "with the total and the title")
check(ch.rows[1]:IsShown() and ch.rows[1].line._text == "Honoured by " .. herald.name .. " for one more."
  and ch.rows[1].n._text == "+1", "the deed lines, newest first: " .. tostring(ch.rows[1].line._text))
local earlier
for _, row in ipairs(ch.rows) do
  if row:IsShown() and tostring(row.line._text):find("Earlier deeds", 1, true) then earlier = row end
end
check(earlier and earlier.n._text == "+14", "the folded ones as one line, after the rest")
B.slash("favors")
check(not ch:IsShown(), "/ff favors closes it again")
B.slash("favors")
check(ch:IsShown(), "and opens it")
B.slash("favors")
local mb = B.env.FantasyForceMinimapButton
mb._scripts.OnEnter(mb)
check(table.concat(B.tooltip._lines, "\n"):find("Force Favors: 47 (Knight of the Force)", 1, true),
  "the minimap button's tooltip: " .. table.concat(B.tooltip._lines, "\n"))

-- the Guild tab: Favors (all time) and This week, sortable, most first
back.slash("favors give Late Lurker 3 - for this week")
run(10)
local gv = B.ns.ff.panel.views.Guild
local function rowOf(w, name)
  for _, row in ipairs(w.rows) do
    if row._shown and row.data and row.data.name == name then return row end
  end
end
check(gv.headers.favors and gv.headers.week and gv.headers.favors.text._text == "Favors"
  and gv.headers.week.text._text == "This week", "the Guild tab has Favors and This week columns")
check(rowOf(gv, "Grukka Bonesaw").favors._text == "47" and rowOf(gv, "Late Lurker").week._text == "3",
  "each player's totals: " .. tostring(rowOf(gv, "Grukka Bonesaw").favors._text))
FakeGame.click(B, gv.headers.favors)
check(gv.items[1].name == "Grukka Bonesaw", "sorted by Favors, most first: " .. gv.items[1].name)
FakeGame.click(B, gv.headers.week)
check(gv.items[1].name == "Late Lurker", "or by this week's: " .. gv.items[1].name)
FakeGame.click(B, gv.headers.week)
check(gv.items[1].name ~= "Late Lurker", "again reverses")
local grow = rowOf(gv, "Grukka Bonesaw")
grow._scripts.OnEnter(grow)
check(table.concat(B.tooltip._lines, "\n"):find("Force Favors: 47, Knight of the Force", 1, true),
  "a row's tooltip says the title: " .. table.concat(B.tooltip._lines, "\n"))
-- a member's right-click on someone else offers no award
FakeGame.click(B, rowOf(gv, "Mira Dawnfeather"), "RightButton")
check(not (B.ns.favors.awardForm and B.ns.favors.awardForm:IsShown()), "members can't award")
B.slash("guild")

-- an officer's Award form, from a right-click on a guildmate's row
back.slash("guild")
local bv = back.ns.ff.panel.views.Guild
FakeGame.click(back, rowOf(bv, "Grukka Bonesaw"), "RightButton")
local form = back.ns.favors.awardForm
check(form and form:IsShown() and form.title._text:find("Grukka Bonesaw", 1, true), "an officer's right-click opens the Award form")
local before2 = count(records(back))
form.amount:SetText("x")
form.reason:SetText("holding the line")
FakeGame.click(back, form.give)
check(count(records(back)) == before2 and form:IsShown() and form.status._text ~= "", "a wrong amount says why")
form.amount:SetText("5")
FakeGame.click(back, form.give)
local fr = find(back, "officer", "Grukka Bonesaw")
local got5
for _, rr in pairs(records(back)) do if rr.line == "Honoured by " .. back.name .. " for holding the line." then got5 = rr end end
check(got5 and got5.n == 5 and not form:IsShown(), "Give awards it and closes the form")
back.slash("guild")

-- Options: Force Favors, with the herald's switch for officers only
back.slash("options")
local o = back.ns.ff.panel.options
check(o.favors and "Force Favors: " .. o.favors._text == back.ns.favors.tipLine() and o.favors._text:find("^%d+ %("),
  "Options shows your Force Favors and title, under a heading that names them: " .. tostring(o.favors and o.favors._text))
check(o.herald and o.herald:IsShown() and o.herald:GetChecked(), "and, for an officer, the weekly herald's switch")
FakeGame.click(back, o.herald)
check(back.db().favors.settings.herald == false, "which switches it off for the guild")
FakeGame.click(back, o.herald)
check(back.db().favors.settings.herald == true, "and on")
back.slash("options")
B.slash("options")
check(not B.ns.ff.panel.options.herald:IsShown(), "a member doesn't see the switch")
B.slash("options")

-- the commands: behind the window's i, and /ff help
local cmds = table.concat(B.ns.ff.ui.commandLines("/ff favors"), "\n")
check(cmds:find("/ff favors", 1, true) and cmds:find("give", 1, true) and cmds:find("top", 1, true)
  and cmds:find("test", 1, true), "the commands list has Force Favors: " .. cmds)
B.chat = {}
B.slash("help")
check(said(B, "/ff favors give"), "and /ff help")

-- ------------------------------------------------ Forever's controller interface --
-- The game's controller code must never run from inside the addon's: Force Favors reads the inbox without hooking
-- the game's mail functions, puts nothing in the game's Escape list, writes nothing onto the game's frames.
local P = mk("Pad Player", "ROGUE", "Player-1-P", { gamepad = true, menus = true, realFx = true })
local blocked = {}
local watch = P.env.CreateFrame("Frame")
watch:RegisterEvent("ADDON_ACTION_BLOCKED")
watch:SetScript("OnEvent", function(_, _, _, what) blocked[#blocked + 1] = what end)
login(P)
run(150)
P.opts.bags = { [0] = { { id = 2447, count = 2 } } }
P.fire("BAG_UPDATE_DELAYED")
run(15)
P.slash("tithe ask 2447 10")
P.mail.inbox = { { sender = "Grukka Bonesaw", subject = "Tithe: Peacebloom", items = { { id = 2447, count = 5 } } } }
P.openMail()
P.takeMail(1, 1)
run(3)
P.closeMail()
check(find(P, "mail", "Grukka Bonesaw"), "a controller client credits a tithe mail too")
for _, h in ipairs(P.hooks) do
  check(not tostring(h):find("Mail") and not tostring(h):find("Inbox"), "no hook on the game's mail: " .. tostring(h))
end
P.slash("guild")
FakeGame.click(P, P.ns.favors.counter)
local pch = P.ns.favors.chronicle
check(pch and pch:IsShown(), "the Chronicle opens")
for _, n in ipairs(P.env.UISpecialFrames) do check(n ~= pch:GetName(), "it isn't in the game's Escape list") end
check(P.overrides[pch] and P.overrides[pch].ESCAPE == "CLICK " .. pch:GetName() .. "Escape:LeftButton",
  "Escape closes it by a binding of its own")
local pmb = P.env.FantasyForceMinimapButton
pmb._scripts.OnEnter(pmb)
P.slash("favors top")
P.slash("favors")
P.slash("guild")
-- with the animation itself (FavorsFx.lua, loaded before Favors.lua): an award plays one moment, and the test
-- commands reach the animation's own test
local fxFrame = P.env.FantasyForceFavorFX
local function frames(sec)
  for _ = 1, math.floor(sec * 30) do
    FakeGame.update(P, 1 / 30)
    run(1 / 30)
  end
  check(P.ns.favorsFx.lastError == nil, "the animation ran without an error: " .. tostring(P.ns.favorsFx.lastError))
end
back.slash("favors give Pad Player 3 - holding the bridge")
run(10)
local pm = P.moments[1]
check(#P.moments == 1 and pm.from + 3 == pm.total and #pm.awards == 1
  and pm.awards[1].line == "Honoured by " .. back.name .. " for holding the bridge.", "a real award plays one moment: "
  .. FakeGame.serialize(P.moments))
check(fxFrame and fxFrame:IsShown(), "which the animation draws")
frames(12)
check(not fxFrame:IsShown(), "and puts away when it's done")
for _, kind in ipairs({ "", "rank", "combat", "many" }) do
  P.slash("favors test " .. kind)
  check(P.tested == (kind == "" and "award" or kind) and fxFrame:IsShown(),
    "/ff favors test " .. kind .. " plays the animation's own test")
  frames(12)
end
check(#P.moments == 5 and P.ns.favors.total() == pm.total, "each test is one moment, and no Favors: " .. #P.moments)
local tainted = FakeGame.tainted(P)
check(#tainted == 0, "nothing tainting: " .. table.concat(tainted, ", "))
check(#blocked == 0, "and nothing blocked: " .. table.concat(blocked, ", "))

-- ------------------------------------------------------- thanking the crafter --
-- The crafter presses Made it, which closes the request: the asker gets a Thank button (the notice, the request's
-- detail) that pays the crafter what Done would have, once.
for _, c in ipairs(clients) do c.online = false end
now = math.ceil(now) -- the game's time() is whole seconds (the animation's frames left a fraction)
local Ask = mk("Grukka Bonesaw", "WARRIOR", "Player-2-B")
local Make = mk("Azujin Rimetusk", "SHAMAN", "Player-2-A", { rankIndex = 1 })
login(Ask)
login(Make)
run(150)

-- Ask's request for an item, taken by Make
local function claimed(asker, maker, item, qty)
  local _, id = asker.ns.ff.asks.create({ key = "Engineering#i" .. item, prof = "Engineering", item = item }, qty, false, "")
  run(10)
  check(maker.ns.ff.asks.set(id, "claimed"), "the crafter takes it")
  run(20) -- past the "will make" notice
  return id
end
local function made(maker, id)
  check(maker.ns.ff.asks.set(id, "done"), "the crafter marks it made")
  run(3)
end
local function toast(c, id)
  for i = 1, 3 do
    local f = c.env["FantasyForceToast" .. i]
    if f and f:IsShown() and f.alert and f.alert.id == id then return f end
  end
end
local function crafts(c)
  local n = 0
  for _, rr in pairs(records(c)) do if rr.kind == "craft" then n = n + 1 end end
  return n
end
local function thankShown(f) return (f and f.thank and f.thank:IsShown()) and true or false end
-- the Crafting tab's detail pane as it reads now: its lines' text, and the button labelled so (if shown)
local function detail(c, label)
  local w = c.ns.ff.panel.views.Crafts
  local text, button = {}, nil
  for _, l in ipairs(w and w.detail and w.detail.lines or {}) do
    if l.text and l.text._shown then text[#text + 1] = l.text._text end
    if l.button and l.button._shown and l.button.text._text == label then button = l.button end
  end
  return "\n" .. table.concat(text, "\n") .. "\n", button
end

-- the notice's button
local bombs = claimed(Ask, Make, 10514, 10)
made(Make, bombs)
local f = toast(Ask, bombs)
check(f and thankShown(f), "the asker's made-it notice has Thank")
do -- Thank sits clear of the pop-up's words and its X
  local function over(a, b)
    local al, ab, aw, ah = FakeGame.rect(Ask, a)
    local bl, bb, bw, bh = FakeGame.rect(Ask, b)
    return al < bl + bw and bl < al + aw and ab < bb + bh and bb < ab + ah
  end
  for _, part in ipairs({ f.headline, f.what, f.who, f.close }) do
    check(not over(f.thank, part), "Thank clear of " .. tostring(part:GetText() or "the X"))
  end
end
check(said(Ask, "Azujin Rimetusk made your Mithril Frag Bomb. Thank them: /ff crafts"), "and the chat line says so")
check(not said(Make, "Thank them") and not Make.ns.ff.asks.canThank(bombs), "the crafter never sees Thank")
check(not thankShown(toast(Make, bombs)), "not even on a notice")
check(crafts(Ask) == 0, "nothing paid yet")
FakeGame.click(Ask, f.thank)
local tr = find(Ask, "craft", "Azujin Rimetusk")
check(tr and tr.n == 2 and tr.by == "Grukka Bonesaw" and tr.line == "Made 10 Mithril Frag Bombs for Grukka Bonesaw.",
  "Made it, then Thank, pays the crafter 2: " .. FakeGame.serialize(tr))
check(said(Ask, "You thanked Azujin Rimetusk: +2 Force Favors for them."), "and says so to the asker")
for _ = 1, 10 do FakeGame.update(Ask, 0.1) end -- the pop-up fades away quickly
check(not f:IsShown(), "and closes the notice")
check(not Ask.ns.ff.asks.thank(bombs) and crafts(Ask) == 1, "Thank twice pays once")
run(10)
check(crafts(Make) == 1 and #Make.moments == 1, "the crafter is told once")

-- the request's detail, where /ff crafts takes the asker
local potion = claimed(Ask, Make, 13446, 1)
made(Make, potion)
Ask.slash("crafts")
local text, thank = detail(Ask, "Thank")
check(text:find("\nAzujin Rimetusk made it.\n", 1, true) and thank, "/ff crafts opens on it, with Thank: " .. text)
FakeGame.click(Ask, thank)
run(2) -- the window redraws a moment later
text, thank = detail(Ask, "Thank")
check(crafts(Ask) == 2 and text:find("\nThanked\n", 1, true) and not thank, "then it reads Thanked: " .. text)
check(not thankShown(toast(Ask, potion)), "and the notice still up loses its button")
Make.slash("crafts")
local _, theirs = detail(Make, "Thank")
check(not theirs, "no Thank in the crafter's Crafting tab")
Make.slash("crafts")
Ask.slash("crafts")

-- Done first (crossing the crafter's Made it on the way), then Thank: still once
local herb = claimed(Ask, Make, 785, 3)
Make.online = false
check(Ask.ns.ff.asks.set(herb, "done") and crafts(Ask) == 3, "the asker presses Done")
run(10)
Make.online = true
made(Make, herb)
check(not thankShown(toast(Ask, herb)) and not Ask.ns.ff.asks.thank(herb) and crafts(Ask) == 3, "Done, then Thank, pays once")

-- an asker away when it was made gets the button at their next login
local bloom = claimed(Ask, Make, 2447, 1)
Ask.online = false
made(Make, bloom)
run(2 * 3600)
Ask = mk("Grukka Bonesaw", "WARRIOR", "Player-2-B", { db = Ask.db() })
login(Ask)
run(150)
check(Ask.ns.ff.asks.canThank(bloom), "made while the asker was away: still to thank")

-- Forever's controller interface
local Pad = mk("Pad Player", "ROGUE", "Player-2-P", { gamepad = true, menus = true })
local padBlocked = {}
local padWatch = Pad.env.CreateFrame("Frame")
padWatch:RegisterEvent("ADDON_ACTION_BLOCKED")
padWatch:SetScript("OnEvent", function(_, _, _, what) padBlocked[#padBlocked + 1] = what end)
login(Pad)
run(150)
local one = claimed(Pad, Make, 10514, 1)
made(Make, one)
FakeGame.click(Pad, toast(Pad, one).thank)
local two = claimed(Pad, Make, 13446, 2)
made(Make, two)
Pad.slash("crafts")
local _, padThank = detail(Pad, "Thank")
FakeGame.click(Pad, padThank)
local paid = 0 -- (the guild's earlier thanks came to it at login too)
for _, rr in pairs(records(Pad)) do if rr.kind == "craft" and rr.by == "Pad Player" then paid = paid + 1 end end
check(paid == 2, "a controller client thanks from both: " .. paid)
local padTaint = FakeGame.tainted(Pad)
check(#padTaint == 0 and #padBlocked == 0, "with nothing tainting or blocked: " .. table.concat(padTaint, ", "))

-- RC25 Task 4: Thank button works on first click even within 5-second names.triedAt throttle window
do
  run(2)
  local req3 = claimed(Pad, Make, 785, 1)
  made(Make, req3)
  local nm = Pad.ns.ff.names
  nm.full = nil
  Pad.env.FantasyForceCharDB.fullName = nil
  nm.triedAt = now
  check(nm.known(true) == true, "Task 4: names.known(true) bypasses 5-second triedAt throttle")
  nm.full = nil
  Pad.env.FantasyForceCharDB.fullName = nil
  nm.triedAt = now
  local t3 = toast(Pad, req3)
  check(t3 and t3.thank and t3.thank:IsShown(), "Made toast shows Thank button")
  check(t3.thank:GetFrameLevel() > t3:GetFrameLevel(), "Task 4: toast Thank button raised above toast frame")
  FakeGame.click(Pad, t3.thank)
  check(not Pad.ns.ff.asks.canThank(req3), "Task 4: single click on Thank succeeds immediately even right after triedAt")
end
