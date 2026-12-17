-- Mail in your RP voice (RpLines.mailNote, run by kos.test.ts): a mail's subject and body in the voice you kept in the
-- voice wizard, made for your race at your accent's strength, with the item, how many and who it's for put in. Nothing
-- (nil) until a voice is kept, so the Tithe's plain note goes instead. Each kind of mail (an ask answered, a gift, a
-- tithe for the guild) has its own lines in every voice, drawn from a bag: never the same line twice running to the
-- same person. The lines fit the game's mail (Subject 64 letters, Body 500) and read well in every accent.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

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

local function mk(name, race, charDB)
  local c = FakeGame.newClient({ name = name, class = "MAGE", race = race, faction = "Horde", sources = SOURCES, db = {},
    charDB = charDB or {}, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local GIFT = { kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", why = "Alchemist, uses it",
  toClass = "MAGE" }

-- ------------------------------------------------------------ no voice yet --
-- A character who hasn't kept a voice gets nothing: the Tithe's plain note goes.
do
  local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
  local R = Z.ns.RpLines
  check(type(R.mailNote) == "function", "RpLines has mailNote")
  local subject, body = R.mailNote(GIFT)
  check(subject == nil and body == nil, "nothing with no voice kept: " .. tostring(subject) .. " / " .. tostring(body))
end

-- ------------------------------------------------------------- a kept voice --
-- Kept in the wizard (Spiritual, a troll at the accent's Light): a subject and a body, the gift and who it's for put in
-- (their first name, as a letter says it), the item a name even when it comes as a link.
local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { rpVoice = { voice = "spiritual" } })
local R = Z.ns.RpLines
do
  local subject, body = R.mailNote(GIFT)
  check(type(subject) == "string" and subject ~= "", "a subject: " .. tostring(subject))
  check(type(body) == "string" and body ~= "", "a body: " .. tostring(body))
  check(not (subject .. body):find("[{}]"), "every token filled: " .. subject .. " / " .. body)
  check(body:find("Vexa", 1, true) and not body:find("Brewmoor", 1, true), "Vexa, by her first name: " .. body)
  -- the gift, how many and what, in every body (the subject may name it too); one of a thing is "a" or "an" one
  local link = "|cffffffff|Hitem:2447::::::::60:::::|h[Peacebloom]|h|r"
  for _ = 1, 12 do
    local s, b = R.mailNote({ kind = "gift", item = link, count = 5, to = "Mira Dawnfeather" })
    check(not (s .. b):find("|", 1, true) and not (s .. b):find("[", 1, true), "a link goes in as its name: " .. s .. " / " .. b)
    check(b:find("5 Peacebloom", 1, true), "the body says 5 Peacebloom: " .. b)
    local _, one = R.mailNote({ kind = "gift", item = "Arcanite Bar", count = 1, to = "Mira Dawnfeather" })
    check(one:find("an Arcanite Bar", 1, true) or one:find("An Arcanite Bar", 1, true), "one is an Arcanite Bar: " .. one)
  end
end
