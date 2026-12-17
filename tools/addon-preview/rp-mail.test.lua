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

local function mk(name, race, charDB, db)
  local c = FakeGame.newClient({ name = name, class = "MAGE", race = race, faction = "Horde", sources = SOURCES, db = db or {},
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
  check(not (subject .. body):find("Brewmoor", 1, true), "never her whole name: " .. subject .. " / " .. body)
  local s2, b2 = R.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor",
    pick = { voice = "spiritual", kind = "gift", subject = "s2", body = "b1" } })
  check(s2 == "A gift, Vexa" and b2:find("^Vexa,\n"), "Vexa, by her first name: " .. s2 .. " / " .. b2)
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

-- --------------------------------------------------- every voice, every kind --
-- A handful of lines each (subjects and bodies), and every voice's mail for each kind has the gift and the name in.
local V = Z.ns.RpVoices
do
  for _, voice in ipairs(V.VOICES) do
    for _, kind in ipairs(R.MAIL_KINDS) do
      local lines = V.MAIL[voice.key] and V.MAIL[voice.key][kind]
      local where = voice.name .. " " .. kind
      check(lines and #lines.subjects >= 4 and #lines.bodies >= 5, where .. ": a handful of subjects and bodies")
      local who = { voice = voice.key, race = "troll", strength = "light", class = "MAGE" }
      for _ = 1, 6 do
        local s, b = R.mailNote({ who = who, kind = kind, item = "Peacebloom", count = 5, to = "Vexa Brewmoor" })
        check(s and b, where .. ": a mail")
        check(not (s .. b):find("[{}]"), where .. ": every token filled: " .. s .. " / " .. b)
        check(b:find("5 Peacebloom", 1, true), where .. ": the gift in the body: " .. b)
      end
    end
  end
end

-- ---------------------------------------------------------------- the accent --
-- Your race's accent at your strength (the accent's own Light or Thick), as you kept it: the same line, a troll at
-- Light, at Thick, and a human (no accent). The item and the name are never accented. pick (the third value) makes
-- the same lines again.
do
  local first = { voice = "spiritual", kind = "gift", subject = "s3", body = "b1" }
  local _, light = R.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", pick = first })
  check(light == "Vexa,\nDa loa put 5 Peacebloom in my path today, and my heart said it was meant for ya.\n"
    .. "Receive it with a blessing.", "a troll at Light: " .. light)
  local T = mk("Tazji Ashtusk", { "Troll", "Troll" }, { rpVoice = { voice = "spiritual" }, strength = "thick" })
  local s, thick = T.ns.RpLines.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", pick = first })
  check(thick == "Vexa,\nDa loa put 5 Peacebloom in my path today, an' my heart said it was meant for ya.\n"
    .. "Receive it wit a blessin'.", "a troll at Thick: " .. thick)
  check(s == "Peacebloom, wit a blessin'", "the subject too: " .. s)
  local H = mk("Hollis Reed", { "Human", "Human" }, { rpVoice = { voice = "spiritual" }, strength = "thick" })
  local _, plain = H.ns.RpLines.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", pick = first })
  check(plain == "Vexa,\nThe spirits put 5 Peacebloom in my path today, and my heart said it was meant for you.\n"
    .. "Receive it with a blessing.", "a human: plain words, no accent: " .. plain)
  -- an item or a name the accent would change, put in after it
  local _, odd = T.ns.RpLines.mailNote({ kind = "gift", item = "Elixir of the Mongoose", count = 2, to = "Them Andthat",
    pick = first })
  check(odd:find("2 Elixir of the Mongoose", 1, true) and odd:find("^Them,"), "never accented: " .. odd)
end

-- ------------------------------------------------------ fits, and reads well --
-- Every line of every voice, made for every race at both strengths (with all it can name known: their craft, class
-- and race): inside the mail's limits even with a long item and name, a subject of a few words, a body of one to
-- three lines, nothing left unfilled, and nothing an accent leaves reading wrong (a dropped word's double space, "my
-- the Undercity" from a swapped word). The lines are written in plain words: the accent adds the dialect.
do
  local RACES = { { "troll", "Troll" }, { "orc", "Orc" }, { "tauren", "Tauren" }, { "undead", "Undead" },
    { "skyborne", "Skyborne" }, { "plain", "Human" } }
  local BAD = { "%s%s", "%s[,.!?:;]", "[,.!?:;][%a]", "%f[%a]my the%f[%A]", "%f[%a]a the%f[%A]", "%f[%a][Tt]he the%f[%A]",
    "%f[%a]your the%f[%A]", "%f[%a]ya da%f[%A]", "%f[%a]an an%f[%A]", "%%t", "|" }
  local function words(s) return select(2, s:gsub("%S+", "")) end
  local made, lineCount = {}, 0
  for _, voice in ipairs(V.VOICES) do
    for _, kind in ipairs(R.MAIL_KINDS) do
      local lines = V.MAIL[voice.key][kind]
      for _, list in ipairs({ lines.subjects, lines.bodies }) do
        for _, text in ipairs(list) do
          for _, dialect in ipairs({ "ya", "da", "mon", "wit", "dis", "dat", "dey", "dem" }) do
            check(not text:find("%f[%a]" .. dialect .. "%f[%A]"), "plain words, no dialect written in: " .. text)
          end
        end
      end
      for _, race in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local who = { voice = voice.key, race = race[1], strength = strength, class = "MAGE", raceName = race[2] }
          for _, long in ipairs({ false, true }) do
            local ctx = { who = who, kind = kind, to = long and "Bartholomew-Stormrage" or "Vexa Brewmoor",
              item = long and "Elixir of the Sages of the Lost Mongoose" or "Peacebloom", count = long and 20 or 5,
              more = long and 11 or 0, prof = "Alchemy", toClass = "MAGE", toRace = race[2] }
            for i = 1, math.max(#lines.subjects, #lines.bodies) do
              ctx.pick = { voice = voice.key, kind = kind, subject = "s" .. math.min(i, #lines.subjects),
                body = "b" .. math.min(i, #lines.bodies) }
              local s, b = R.mailNote(ctx)
              local where = voice.name .. " " .. kind .. " " .. race[1] .. " " .. strength .. ": " .. tostring(s) .. " / "
                .. tostring(b)
              check(s and b, "a mail: " .. where)
              check(#s <= R.MAIL_SUBJECT and #b <= R.MAIL_BODY, "inside the mail's limits: " .. where)
              if not long then check(words(s) <= 6, "a subject of a few words: " .. where) end
              local n = 0
              for line in (b .. "\n"):gmatch("(.-)\n") do
                n = n + 1
                check(line:find("^[%u%d]"), "each line starts as a sentence: " .. where)
                check(line:find("[%.!?,:]$") or line:find("[%.!?]'$") or line:find("'$"), "each line ends one: " .. where)
              end
              check(n >= 1 and n <= 3, "one to three lines: " .. where)
              check(not (s .. "\n" .. b):find("[{}]"), "nothing left unfilled: " .. where)
              for _, bad in ipairs(BAD) do
                check(not (s .. "\n" .. b):find(bad), "reads well (" .. bad .. "): " .. where)
              end
              made[s] = true
              made[b] = true
            end
          end
        end
      end
      lineCount = lineCount + #lines.subjects + #lines.bodies
    end
  end
  local distinct = 0
  for _ in pairs(made) do distinct = distinct + 1 end
  -- every line made, in every race's words and both strengths (a short one reads the same in all: "Supplies")
  check(lineCount >= 7 * 3 * 9 and distinct >= lineCount * 5, "every line made: " .. distinct .. " of " .. lineCount)
end

-- ----------------------------------------------------------- never twice running --
-- From a bag for each kind and person: to Vexa, never the same body or subject twice in a row, with mails to Mira in
-- between or not, and every line once before any comes again; nor after a reload (the bag is in the saved table).
do
  local function mail(c, to, kind)
    return c.ns.RpLines.mailNote({ kind = kind, item = "Peacebloom", count = 5, to = to, prof = "Alchemy" })
  end
  for _, kind in ipairs(R.MAIL_KINDS) do
    -- the lines that can come with her craft known (not her class or race)
    local can = 0
    for _, t in ipairs(V.MAIL.spiritual[kind].bodies) do
      if not t:find("{class}", 1, true) and not t:find("{kin}", 1, true) then can = can + 1 end
    end
    local lastS, lastB = nil, nil
    for k = 1, 30 do
      local s, b = mail(Z, "Vexa Brewmoor", kind)
      check(b ~= lastB, kind .. ": never the same body twice running to Vexa: " .. b)
      check(s ~= lastS, kind .. ": nor the same subject: " .. s)
      if k % 3 == 0 then mail(Z, "Mira Dawnfeather", kind) end -- Mira's bag is her own
      lastS, lastB = s, b
    end
    -- someone not written to before: a whole round of different lines first
    local round = {}
    for _ = 1, can do
      local _, b = mail(Z, "Orla Tidesong", kind)
      check(not round[b], kind .. ": every line once before any comes again: " .. b)
      round[b] = true
    end
  end
  -- a reload: the same saved table, a new session; the next mail to Vexa still isn't the last
  local _, last = mail(Z, "Vexa Brewmoor", "gift")
  local Z2 = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { rpVoice = { voice = "spiritual" } }, Z.db())
  for _ = 1, 5 do
    local _, b = mail(Z2, "Vexa Brewmoor", "gift")
    check(b ~= last, "not after a reload either: " .. b)
    last = b
  end
end
