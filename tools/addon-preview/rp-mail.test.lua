-- Mail in your RP voice (RpLines.mailNote, run by kos.test.ts): a mail's subject and its letter in the voice you kept in
-- the voice wizard, made for your race at your accent's strength, with the item, how many and who it's for put in.
-- Nothing (nil) until a voice is kept, so the Tithe's plain note goes instead. The letter reads as one in the game's
-- open mail (a line break each "\n", a blank line each "\n\n"): a greeting by their first name, a blank line, the
-- body, a blank line, a farewell, and your character's name under it (the game's, never accented). Each kind of mail
-- (an ask answered, a gift, a tithe for the guild) has its own lines in every voice, and every voice its greetings and
-- farewells, drawn from bags: never the same twice running to the same person. The letter fits the game's mail
-- (Subject 64 letters, Body 500) and reads well in every accent.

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

-- A letter's lines (blank ones kept).
local function linesOf(s)
  local out = {}
  for line in (s .. "\n"):gmatch("(.-)\n") do out[#out + 1] = line end
  return out
end
-- How many times plain text comes in s.
local function count(s, text)
  local n, at = 0, 1
  while true do
    local i = s:find(text, at, true)
    if not i then return n end
    n, at = n + 1, i + #text
  end
end
-- A letter's parts, by its blank lines: { greeting, body (its lines), farewell, signature }; nil when it isn't one.
local function parts(letter)
  local greeting, rest = letter:match("^([^\n]+)\n\n(.+)$")
  if not greeting then return nil end
  local body, farewell, signature = rest:match("^(.-)\n\n([^\n]+)\n([^\n]+)$")
  if not body or body == "" or body:find("\n\n", 1, true) then return nil end
  return { greeting = greeting, body = body, farewell = farewell, signature = signature }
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
-- Kept in the wizard (Spiritual, a troll at the accent's Light): a subject and a letter, the gift and who it's for put
-- in (their first name, as a letter says it), the item a name even when it comes as a link.
local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { rpVoice = { voice = "spiritual" } })
local R = Z.ns.RpLines
local V = Z.ns.RpVoices
do
  local subject, body = R.mailNote(GIFT)
  check(type(subject) == "string" and subject ~= "", "a subject: " .. tostring(subject))
  check(type(body) == "string" and body ~= "", "a letter: " .. tostring(body))
  check(not (subject .. body):find("[{}]"), "every token filled: " .. subject .. " / " .. body)
  check(not (subject .. body):find("Brewmoor", 1, true), "never her whole name: " .. subject .. " / " .. body)
  local s2, b2 = R.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor",
    pick = { voice = "spiritual", kind = "gift", subject = "s2", body = "b1", greeting = "g2", farewell = "f1" } })
  check(s2 == "A gift, Vexa" and b2:find("^Dear Vexa,\n\n"), "Vexa, by her first name: " .. s2 .. " / " .. b2)
  -- the gift, how many and what, in every body (the subject may name it too); one of a thing is "a" or "an" one
  local link = "|cffffffff|Hitem:2447::::::::60:::::|h[Peacebloom]|h|r"
  for _ = 1, 12 do
    local s, b = R.mailNote({ kind = "gift", item = link, count = 5, to = "Mira Dawnfeather" })
    check(not (s .. b):find("|", 1, true) and not (s .. b):find("[", 1, true), "a link goes in as its name: " .. s .. " / " .. b)
    check(b:find("5 Peacebloom", 1, true), "the letter says 5 Peacebloom: " .. b)
    local _, one = R.mailNote({ kind = "gift", item = "Arcanite Bar", count = 1, to = "Mira Dawnfeather" })
    check(one:find("an Arcanite Bar", 1, true) or one:find("An Arcanite Bar", 1, true), "one is an Arcanite Bar: " .. one)
  end
end

-- ------------------------------------------------------------- the letter --
-- Laid out as a letter: the greeting with her first name, a blank line, the body, a blank line, the farewell, and your
-- character's name (the game's own, never asked for) on the line under it. The same lines again from its pick.
do
  local _, letter, pick = R.mailNote(GIFT)
  local p = parts(letter)
  check(p, "a greeting, a blank line, the body, a blank line, the farewell and the signature: " .. letter)
  check(p.greeting:find("Vexa", 1, true) and p.greeting:find("[,!.]$"), "the greeting, by her first name: " .. p.greeting)
  check(p.body:find("5 Peacebloom", 1, true), "the body says what's in it: " .. p.body)
  check(p.farewell:find("[,!]$"), "the farewell ends as one: " .. p.farewell)
  check(p.signature == "Zuljin Ashtusk", "signed with your character's own name, from the game: " .. p.signature)
  check(type(pick) == "table" and pick.greeting and pick.farewell and pick.body and pick.subject,
    "its pick names every part: " .. FakeGame.serialize(pick))
  local _, again = R.mailNote({ kind = "gift", item = "Peacebloom", count = 7, to = "Vexa Brewmoor", why = "Alchemist, uses it",
    toClass = "MAGE", pick = pick })
  check(again == (letter:gsub("5 Peacebloom", "7 Peacebloom")), "its pick: the same letter, 7 in it: " .. again)
  -- a farewell of each voice's, from that voice's own handful
  for _, voice in ipairs(V.VOICES) do
    local m = V.MAIL[voice.key]
    check(type(m.greetings) == "table" and #m.greetings >= 1, voice.name .. ": its greetings")
    check(type(m.farewells) == "table" and #m.farewells >= 5, voice.name .. ": a handful of farewells")
  end
end

-- ------------------------------------------------------ greeted once, by name --
-- The greeting says her name; no body says it again (nor greets her by it), so every letter names her once.
do
  for _, voice in ipairs(V.VOICES) do
    for _, kind in ipairs(R.MAIL_KINDS) do
      for i, text in ipairs(V.MAIL[voice.key][kind].bodies) do
        check(not text:lower():find("{to}", 1, true), voice.name .. " " .. kind .. " body " .. i .. ": greeted already: " .. text)
      end
    end
    for i, text in ipairs(V.MAIL[voice.key].greetings) do
      check(text:lower():find("{to}", 1, true), voice.name .. " greeting " .. i .. ": by name: " .. text)
    end
    for i, text in ipairs(V.MAIL[voice.key].farewells) do
      check(not text:lower():find("{to}", 1, true), voice.name .. " farewell " .. i .. ": no name: " .. text)
    end
  end
end

-- ---------------------------------------------------------------- the accent --
-- Your race's accent at your strength (the accent's own Light or Thick), as you kept it: the same letter, a troll at
-- Light, at Thick, and a human (no accent). The item, the names and your signature are never accented. pick (the third
-- value) makes the same lines again.
do
  local first = { voice = "spiritual", kind = "gift", subject = "s3", body = "b1", greeting = "g1", farewell = "f1" }
  local _, light = R.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", pick = first })
  check(light == "Blessings, Vexa,\n\nDa loa put 5 Peacebloom in my path today, and my heart said it was meant for ya.\n"
    .. "Receive it with a blessing.\n\nWalk with da loa,\nZuljin Ashtusk", "a troll at Light: " .. light)
  local T = mk("Tazji Ashtusk", { "Troll", "Troll" }, { rpVoice = { voice = "spiritual" }, strength = "thick" })
  local s, thick = T.ns.RpLines.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", pick = first })
  check(thick == "Blessings, Vexa,\n\nDa loa put 5 Peacebloom in my path today, an' my heart said it was meant for ya.\n"
    .. "Receive it wit a blessin'.\n\nWalk wit da loa,\nTazji Ashtusk", "a troll at Thick: " .. thick)
  check(s == "Peacebloom, wit a blessin'", "the subject too: " .. s)
  -- (R2 E-1: humans now have their own words, "the Light"; a race with none of its own still writes plain)
  local H = mk("Hollis Reed", { "Draenei", "Draenei" }, { rpVoice = { voice = "spiritual" }, strength = "thick" })
  local _, plain = H.ns.RpLines.mailNote({ kind = "gift", item = "Peacebloom", count = 5, to = "Vexa Brewmoor", pick = first })
  check(plain == "Blessings, Vexa,\n\nThe spirits put 5 Peacebloom in my path today, and my heart said it was meant for you.\n"
    .. "Receive it with a blessing.\n\nWalk with the spirits,\nHollis Reed", "a human: plain words, no accent: " .. plain)
  -- an item or a name the accent would change, put in after it; and a signature it would change, left alone
  local _, odd = T.ns.RpLines.mailNote({ kind = "gift", item = "Elixir of the Mongoose", count = 2, to = "Them Andthat",
    from = "Them Andthe", pick = first })
  check(odd:find("2 Elixir of the Mongoose", 1, true) and odd:find("^Blessings, Them,\n"), "never accented: " .. odd)
  check(linesOf(odd)[#linesOf(odd)] == "Them Andthe", "the signature, exactly the name: " .. odd)
end

-- ------------------------------------------------------ fits, and reads well --
-- Every line of every voice, made for every race at both strengths (with all it can name known: their craft, class
-- and race), and every greeting and farewell with them: inside the mail's limits even with long names and items, a
-- subject of a few words, a letter in its shape with a body of one to three lines, nothing left unfilled, and nothing
-- an accent leaves reading wrong (a dropped word's double space, "my the Undercity" from a swapped word). The lines are
-- written in plain words: the accent adds the dialect.
do
  local RACES = { { "troll", "Troll" }, { "orc", "Orc" }, { "tauren", "Tauren" }, { "undead", "Undead" },
    { "skyborne", "Skyborne" }, { "plain", "Human" } }
  local BAD = { "  ", " [,.!?:;]", "[,.!?:;][%a]", "%f[%a]my the%f[%A]", "%f[%a]a the%f[%A]", "%f[%a][Tt]he the%f[%A]",
    "%f[%a]your the%f[%A]", "%f[%a]ya da%f[%A]", "%f[%a]an an%f[%A]", "%%t", "|" }
  local function words(s) return select(2, s:gsub("%S+", "")) end
  local made, lineCount = {}, 0
  local farewellsMade = {}
  for _, voice in ipairs(V.VOICES) do
    local m = V.MAIL[voice.key]
    for _, list in ipairs({ m.greetings, m.farewells }) do
      for _, text in ipairs(list) do
        for _, dialect in ipairs({ "ya", "da", "mon", "wit", "dis", "dat", "dey", "dem" }) do
          check(not text:find("%f[%a]" .. dialect .. "%f[%A]"), "plain words, no dialect written in: " .. text)
        end
      end
    end
    for _, kind in ipairs(R.MAIL_KINDS) do
      local lines = m[kind]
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
              from = long and "Grommashhellscream Doomhammer" or "Zuljin", item = long and "Elixir of the Sages of the Lost Mongoose"
              or "Peacebloom", count = long and 20 or 5, more = long and 2 or 0, prof = "Alchemy", toClass = "MAGE",
              toRace = race[2] }
            local first = long and "Bartholomew" or "Vexa"
            for i = 1, math.max(#lines.subjects, #lines.bodies, #m.farewells) do
              ctx.pick = { voice = voice.key, kind = kind, subject = "s" .. math.min(i, #lines.subjects),
                body = "b" .. math.min(i, #lines.bodies), greeting = "g" .. ((i - 1) % #m.greetings + 1),
                farewell = "f" .. ((i - 1) % #m.farewells + 1) }
              local s, b = R.mailNote(ctx)
              local where = voice.name .. " " .. kind .. " " .. race[1] .. " " .. strength .. ": " .. tostring(s) .. " / "
                .. tostring(b)
              check(s and b, "a mail: " .. where)
              check(#s <= R.MAIL_SUBJECT and #b <= R.MAIL_BODY, "inside the mail's limits: " .. where)
              if not long then check(words(s) <= 6, "a subject of a few words: " .. where) end
              local p = parts(b)
              check(p, "a letter in its shape: " .. where)
              check(p.greeting:find("^%u") and p.greeting:find("[,!.]$"), "the greeting reads as one: " .. where)
              check(p.farewell:find("^%u") and p.farewell:find("[,!]$"), "the farewell reads as one: " .. where)
              check(p.signature == ctx.from, "signed, exactly: " .. where)
              check(count(b, first) == 1, "her name once, in the greeting: " .. where)
              check(p.greeting:find(first, 1, true), "in the greeting: " .. where)
              local n = 0
              for line in (p.body .. "\n"):gmatch("(.-)\n") do
                n = n + 1
                check(line:find("^[%u%d]"), "each line starts as a sentence: " .. where)
                check(line:find("[%.!?,:]$") or line:find("[%.!?]'$") or line:find("'$"), "each line ends one: " .. where)
              end
              check(n >= 1 and n <= 3, "one to three lines: " .. where)
              check(not (s .. "\n" .. b):find("[{}]"), "nothing left unfilled: " .. where)
              for _, bad in ipairs(BAD) do
                check(not (s .. "\n" .. b):find(bad), "reads well (" .. bad .. "): " .. where)
              end
              -- the farewell says something the body doesn't
              local fw = p.farewell:gsub("[,!]$", ""):lower()
              check(not p.body:lower():find(fw, 1, true), "the farewell isn't in the body: " .. where)
              made[s] = true
              made[p.body] = true
              farewellsMade[p.farewell] = true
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
  local farewells = 0
  for _ in pairs(farewellsMade) do farewells = farewells + 1 end
  check(farewells >= 7 * 5, "every farewell made: " .. farewells)
  -- the farewell is never the body's own words, for any body of its voice (plain words, a human's)
  for _, voice in ipairs(V.VOICES) do
    local m = V.MAIL[voice.key]
    for _, kind in ipairs(R.MAIL_KINDS) do
      for _, body in ipairs(m[kind].bodies) do
        for _, f in ipairs(m.farewells) do
          local fw = V.fill(f, "plain", "Human"):gsub("[,!]$", ""):lower()
          check(not V.fill(body, "plain", "Human"):lower():find(fw, 1, true), voice.name .. ": \"" .. f
            .. "\" says what a body says: " .. body)
        end
      end
    end
  end
end

-- ----------------------------------------------------------- the 500 letters --
-- Long names, a long item and "and 2 more" (or 11) still fit Send Mail's Body box: the body is one that fits with the
-- greeting, farewell and signature round it, else there's no letter (the Tithe's plain note goes).
do
  local LONG = "Elixir of the Sages of the Lost Mongoose of the Deepest Darkest Jungle"
  for _, voice in ipairs(V.VOICES) do
    for _, kind in ipairs(R.MAIL_KINDS) do
      local who = { voice = voice.key, race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" }
      for _, more in ipairs({ 2, 11 }) do
        for _ = 1, 12 do
          local s, b = R.mailNote({ who = who, kind = kind, to = "Bartholomewwwww-Stormrage", from = "Bartholomewwwww",
            item = LONG, count = 200, more = more, prof = "Alchemy", toClass = "MAGE", toRace = "Troll" })
          if b then
            check(#b <= R.MAIL_BODY and #s <= R.MAIL_SUBJECT, voice.name .. " " .. kind .. ": fits: " .. #b .. " " .. b)
            check(parts(b) and b:find("and " .. more .. " more", 1, true), voice.name .. " " .. kind .. ": a letter: " .. b)
          end
        end
      end
    end
  end
  -- however long the signature, never past 500: a body that fits, or none
  local who = { voice = "spiritual", race = "troll", strength = "light", class = "MAGE", raceName = "Troll" }
  local huge = string.rep("Zuljin", 70)
  local s, b = R.mailNote({ who = who, kind = "gift", to = "Vexa", from = huge, item = "Peacebloom", count = 5 })
  check(s == nil and b == nil, "no letter past 500: " .. tostring(b and #b))
  local _, fits = R.mailNote({ who = who, kind = "gift", to = "Vexa", from = string.rep("Zuljin", 52), item = "Peacebloom",
    count = 5 })
  check(fits == nil or #fits <= R.MAIL_BODY, "a long one, inside 500 or nothing: " .. tostring(fits and #fits))
end

-- ----------------------------------------------------------- never twice running --
-- From a bag for each kind and person: to Vexa, never the same body, subject, greeting or farewell twice in a row, with
-- mails to Mira in between or not, and every line once before any comes again; nor after a reload (the bags are in the
-- saved table).
do
  local function mail(c, to, kind)
    local s, b = c.ns.RpLines.mailNote({ kind = kind, item = "Peacebloom", count = 5, to = to, prof = "Alchemy" })
    return s, b, parts(b)
  end
  local FW = #V.MAIL.spiritual.farewells
  for _, kind in ipairs(R.MAIL_KINDS) do
    -- the lines that can come with her craft known (not her class or race)
    local can = 0
    for _, t in ipairs(V.MAIL.spiritual[kind].bodies) do
      if not t:find("{class}", 1, true) and not t:find("{kin}", 1, true) then can = can + 1 end
    end
    local lastS, lastB, lastF, lastG = nil, nil, nil, nil
    for k = 1, 30 do
      local s, _, p = mail(Z, "Vexa Brewmoor", kind)
      check(p.body ~= lastB, kind .. ": never the same body twice running to Vexa: " .. p.body)
      check(s ~= lastS, kind .. ": nor the same subject: " .. s)
      check(p.farewell ~= lastF, kind .. ": nor the same farewell: " .. p.farewell)
      check(p.greeting ~= lastG, kind .. ": nor the same greeting: " .. p.greeting)
      if k % 3 == 0 then mail(Z, "Mira Dawnfeather", kind) end -- Mira's bag is her own
      lastS, lastB, lastF, lastG = s, p.body, p.farewell, p.greeting
    end
    -- someone not written to before: a whole round of different lines first, and of farewells
    local round, farewells = {}, {}
    for i = 1, can do
      local _, _, p = mail(Z, "Orla Tidesong " .. kind, kind)
      check(not round[p.body], kind .. ": every line once before any comes again: " .. p.body)
      round[p.body] = true
      if i <= FW then
        check(not farewells[p.farewell], kind .. ": every farewell once before any comes again: " .. p.farewell)
        farewells[p.farewell] = true
      end
    end
  end
  -- a reload: the same saved table, a new session; the next mail to Vexa still isn't the last
  local _, _, last = mail(Z, "Vexa Brewmoor", "gift")
  local Z2 = mk("Zuljin Ashtusk", { "Troll", "Troll" }, { rpVoice = { voice = "spiritual" } }, Z.db())
  for _ = 1, 5 do
    local _, _, p = mail(Z2, "Vexa Brewmoor", "gift")
    check(p.body ~= last.body and p.farewell ~= last.farewell, "not after a reload either: " .. p.body .. " / " .. p.farewell)
    last = p
  end
end
