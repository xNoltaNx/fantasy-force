-- Grats (the Director, 17 Dec: "we need a 'grats' or congrats on the rp wheel ... with lines for all rp like others"):
-- a shared situation every class has, next to Victory, with as many lines as Thanks wherever Thanks has some (each
-- voice, each race's flair, each class's own, each accent's words), and who it names: your friendly player target,
-- else whoever near you, in your group or in the guild most recently earned something (the last 2 minutes), else no
-- one. Run by kos.test.ts.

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

local function mk(name, race, extra)
  local opts = { name = name, class = "MAGE", race = race, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local Z = mk("Zuljin Ashtusk", { "Troll", "Troll" })
local V, R, RL, C, A = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpClasses, Z.ns.Accent

-- ------------------------------------------------------------ the situation --
do
  local at
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "grats" then at = i end
  end
  check(at, "Grats is a shared situation")
  check(V.SITUATIONS[at][2] == "Grats", "labelled Grats: " .. tostring(V.SITUATIONS[at][2]))
  check(V.SITUATIONS[at - 1][1] == "victory", "right after Victory")
  -- gold (the Director, 17 Dec, on its trophy: "make it an icon of gold or something"): a pile of gold coins, one of
  -- three the game ships (the Live's pick: coins, a gold chalice, a gold medal)
  check(R.ICONS.grats == "INV_Misc_Coin_02", "gold coins: " .. tostring(R.ICONS.grats))
  check(R.choice(R.ICONS.grats), "and one of the editor's pictures")
  check(R.choice("INV_Misc_Trophy_Argent"), "the trophy still a picture to pick")
  -- an edited set's own Grats, made while the trophy was its picture, wears the gold now; one picked since keeps it
  check(R.iconOf({ key = "grats", icon = "INV_Misc_Trophy_Argent" }) == R.ICON_DIR .. "INV_Misc_Coin_02",
    "an own copy's old trophy: the gold coins: " .. R.iconOf({ key = "grats", icon = "INV_Misc_Trophy_Argent" }))
  check(R.iconOf({ key = "grats", icon = "INV_Drink_04" }) == R.ICON_DIR .. "INV_Drink_04", "a picture picked since stays")
  check(R.iconOf({ key = "mine", icon = "INV_Misc_Trophy_Argent" }) == R.ICON_DIR .. "INV_Misc_Trophy_Argent",
    "the trophy on a situation of your own stays")
  for key, icon in pairs(R.ICONS) do
    check(key == "grats" or icon ~= R.ICONS.grats, "its picture is its own, not " .. key .. "'s")
  end
  -- the game's own congratulate emote (Forever: EMOTE26_TOKEN, Blizzard_ChatFrameBase's ChatEmoteConstants.lua)
  local ok = false
  for _, a in ipairs(R.ANIMS) do if a == "congratulate" then ok = true end end
  check(ok, "the editor takes the congratulate animation")
end

-- ------------------------------------------------ as many lines as Thanks --
-- A line list's counts: all, plain (no target, every class), named (%t) and mage-only.
local function counts(list)
  local n = { all = 0, plain = 0, named = 0, mage = 0, say = 0, emote = 0 }
  for _, e in ipairs(list or {}) do
    n.all = n.all + 1
    if e[4] then n.mage = n.mage + 1 elseif e[2]:find("%%t") then n.named = n.named + 1 else n.plain = n.plain + 1 end
    if e[1] == "say" then n.say = n.say + 1 else n.emote = n.emote + 1 end
  end
  return n
end

local GRATS_ANIMS = { CONGRATULATE = true, CHEER = true, APPLAUD = true, BOW = true, SALUTE = true, NOD = true,
  CHUCKLE = true, LAUGH = true, ROAR = true, FLEX = true, DANCE = true, KNEEL = true, TALKEX = true }

-- each voice: at least Thanks' plain, named and mage-only lines, at least six, speech and actions mixed, every line
-- with one of the game's animations that fits a grats
do
  for _, v in ipairs(V.VOICES) do
    local g, t = counts(V.LINES[v.key].grats), counts(V.LINES[v.key].thanks)
    local who = v.name .. " Grats"
    check(g.all >= 6, who .. ": at least six lines: " .. g.all)
    check(g.plain >= t.plain, who .. ": as many plain lines as Thanks: " .. g.plain .. " vs " .. t.plain)
    check(g.named >= t.named, who .. ": as many naming them as Thanks: " .. g.named .. " vs " .. t.named)
    check(g.mage >= t.mage, who .. ": as many for mages as Thanks: " .. g.mage .. " vs " .. t.mage)
    check(g.all >= t.all, who .. ": as many as Thanks: " .. g.all .. " vs " .. t.all)
    check(g.say >= 2 and g.emote >= 2, who .. ": speech and actions: " .. g.say .. " say, " .. g.emote .. " emote")
    local seen = {}
    for _, e in ipairs(V.LINES[v.key].grats) do
      check(e[3] and GRATS_ANIMS[e[3]], who .. ": an animation that fits a grats: " .. tostring(e[3]) .. " on " .. e[2])
      check(not seen[e[2]], who .. ": no line twice: " .. e[2])
      seen[e[2]] = true
      check(not e[2]:lower():find("achievement") and not e[2]:find("has earned"), who .. ": never a system message: " .. e[2])
    end
  end
end

-- each race's flair, each class's own, wherever Thanks has some: Grats has as many, voice by voice
do
  local where = 0
  for scope, byKey in pairs(RL.RACE_LINES) do
    for race, byVoice in pairs(byKey.thanks or {}) do
      for _, v in ipairs(V.VOICES) do
        local t = #((byVoice or {})[v.key] or {})
        local gr = byKey.grats and byKey.grats[race] and byKey.grats[race][v.key] or {}
        check(#gr >= t, "race " .. scope .. " " .. race .. " " .. v.key .. ": Grats has as many as Thanks: " .. #gr .. " vs " .. t)
        where = where + 1
      end
    end
  end
  check(where >= 35, "five races' flair in seven voices at least: " .. where)
  for class, byKey in pairs(C.LINES) do
    for _, v in ipairs(V.VOICES) do
      local t = #((byKey.thanks or {})[v.key] or {})
      local gr = #((byKey.grats or {})[v.key] or {})
      check(gr >= t, class .. " " .. v.key .. ": Grats has as many as Thanks: " .. gr .. " vs " .. t)
    end
  end
end

-- each accent: as many of its own words for a grats as it has for a thanks
do
  local function n(accent, test)
    local k = 0
    for _, lists in ipairs({ A.WORDS[accent] or {}, A.PHRASES[accent] or {} }) do
      for _, strength in ipairs({ "light", "thick" }) do
        for word in pairs(lists[strength] or {}) do if test(word) then k = k + 1 end end
      end
    end
    return k
  end
  local function thanks(w) return w:find("thank") ~= nil end
  local function grats(w) return w:find("grats") ~= nil or w:find("congrat") ~= nil or w == "well done" end
  for _, accent in ipairs(A.ACCENTS) do
    check(n(accent, grats) >= n(accent, thanks), accent .. ": as many words for a grats as for a thanks: "
      .. n(accent, grats) .. " vs " .. n(accent, thanks))
    check(n(accent, grats) >= 1, accent .. " has a word for a grats")
    check(A.convert("Grats, well done!", accent, "thick") ~= "Grats, well done!", accent .. " says a grats its own way")
  end
end

-- every character's set: Grats right after Victory, as many lines as Thanks, a few naming them, every line one chat
-- takes, in the race's words and accent. Every race at both strengths for a mage (shared lines marked mage-only come
-- to it) and a class with no set of its own; every other class in every voice (a class changes only where its own
-- situations sit).
do
  local races = { troll = "Troll", orc = "Orc", tauren = "Tauren", undead = "Scourge", skyborne = "Skyborne", plain = "Human" }
  local cases = {}
  for _, class in ipairs({ "MAGE", "NOBODY" }) do
    for race, raceName in pairs(races) do
      for _, strength in ipairs({ "light", "thick" }) do cases[#cases + 1] = { class, race, raceName, strength } end
    end
  end
  for class in pairs(C.CLASSES) do
    if class ~= "MAGE" then cases[#cases + 1] = { class, "troll", "Troll", "thick" } end
  end
  check(#cases >= 32, "every class: " .. #cases)
  for _, case in ipairs(cases) do
    local class, race, raceName, strength = case[1], case[2], case[3], case[4]
    for _, v in ipairs(V.VOICES) do
      do
        do
          local set = V.build({ voice = v.key, race = race, strength = strength, class = class, raceName = raceName })
          local where = class .. " " .. v.key .. " " .. race .. " " .. strength
          local gi, ti, vi
          for i, s in ipairs(set) do
            if s.key == "grats" then gi = i elseif s.key == "thanks" then ti = i elseif s.key == "victory" then vi = i end
          end
          check(gi and vi and gi == vi + 1, where .. ": Grats right after Victory")
          local g, t = set[gi], set[ti]
          check(g.label == "Grats" and g.icon == R.ICONS.grats, where .. ": its label and picture")
          check(#g.lines >= #t.lines, where .. ": as many lines as Thanks: " .. #g.lines .. " vs " .. #t.lines)
          local named = 0
          for _, l in ipairs(g.lines) do
            if R.named(l) then named = named + 1 end
            check(not l.text:find("[{}]") and #l.text:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. ": " .. l.text)
            check(R.problem(l) == nil, where .. ": a line the editor would keep: " .. l.text)
          end
          check(named >= 2, where .. ": a few name them: " .. named)
        end
      end
    end
  end
  -- a troll's are a troll's: its own flair, its words, its accent
  local troll = V.build({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE", raceName = "Troll", flair = true })
  local flair, accented = 0, 0
  for _, s in ipairs(troll) do
    if s.key == "grats" then
      for _, l in ipairs(s.lines) do
        if l.flair then flair = flair + 1 end
        if l.text:find("mon") or l.text:find("da ") or l.text:find("ya") then accented = accented + 1 end
      end
    end
  end
  check(flair >= 3, "a troll's Grats has its race lines: " .. flair)
  check(accented >= 6, "in the troll's words and accent: " .. accented)
end

-- every class's pie still opens as one ring in the middle of the screen, as it starts: Talk (Grats in it, with every
-- situation that only speaks), the spells and Sets (the Director, 17 Dec). With Talk off, every situation its own slice
-- (a mage's 20, a warlock's 21, since every class's spells, 18 Dec): two rings at most.
do
  local W = Z.ns.rpWheel
  local SW, SH = Z.env.UIParent:GetWidth(), Z.env.UIParent:GetHeight()
  local function rings(spots)
    local radii = {}
    for _, p in ipairs(spots) do
      local r, seen = math.sqrt(p.x ^ 2 + p.y ^ 2), false
      for _, q in ipairs(radii) do if math.abs(q - r) < 0.5 then seen = true end end
      if not seen then radii[#radii + 1] = r end
    end
    return #radii
  end
  local most, who = 0, ""
  for class in pairs(C.CLASSES) do
    local set = V.build({ voice = "jovial", race = "troll", strength = "light", class = class })
    local casts = 0
    for _, s in ipairs(set) do if s.action or s.flyout then casts = casts + 1 end end
    local n = casts + 2 -- Talk and Sets
    local spots = W.layout(n, SW / 2, SH / 2, SW, SH)
    local r1 = math.sqrt(spots[1].x ^ 2 + spots[1].y ^ 2)
    for i, p in ipairs(spots) do
      check(math.abs(math.sqrt(p.x ^ 2 + p.y ^ 2) - r1) < 0.5, class .. ": one ring, slice " .. i .. " of " .. n)
    end
    check(r1 <= W.R1_MAX, class .. ": a compact ring, radius " .. r1)
    local flat = #set + 1
    if flat > most then most, who = flat, class end
    check(rings(W.layout(flat, SW / 2, SH / 2, SW, SH)) <= 2, class .. ": Talk off, " .. flat .. " slices in two rings at most")
  end
  check(most >= 16, "(the most: " .. who .. "'s " .. most .. ")")
end

-- ---------------------------------------------------------- who it names --
local function said(c, from)
  local out = {}
  for i = from or 1, #(c.said or {}) do out[#out + 1] = c.said[i].msg end
  return table.concat(out, " | ")
end

local function grats(c)
  local n = #(c.said or {})
  local why = c.ns.rp.send("grats")
  check(why == nil, "Grats went: " .. tostring(why))
  run(1)
  return said(c, n + 1)
end

local LINK = "|cffffff00|Hachievement:6:Player-1-00000001:1:12:17:26:4294967295:4294967295:4294967295:4294967295|h[Level 10]|h|r"

do
  local G = mk("Gruk Stonejaw", { "Orc", "Orc" })
  -- a friendly player targeted: them, by name
  G.targetName = "Vexa"
  local out = grats(G)
  check(out:find("Vexa", 1, true), "a friendly target, by name: " .. out)
  -- no one targeted and nothing earned: a grats naming no one
  G.targetName = nil
  out = grats(G)
  check(not out:find("Vexa", 1, true) and out ~= "", "no one to name: a general grats: " .. out)
  -- an enemy player targeted: never them
  G.targetName, G.targetHostile = "Brightly", true
  out = grats(G)
  check(not out:find("Brightly", 1, true), "never an enemy: " .. out)
  G.targetName, G.targetHostile = nil, nil

  -- a guildmate's achievement: them, by their first name, for two minutes
  G.fire("CHAT_MSG_GUILD_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Vexa Dawnsong")
  run(30)
  out = grats(G)
  check(out:find("Vexa", 1, true) and not out:find("Dawnsong", 1, true), "the guildmate who just earned it, by first name: " .. out)
  -- named once: the next grats names no one
  out = grats(G)
  check(not out:find("Vexa", 1, true), "congratulated once, not twice: " .. out)

  -- two earned it: the latest first, then the other, then no one
  G.fire("CHAT_MSG_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Kettle Brewgut")
  run(20)
  G.fire("CHAT_MSG_GUILD_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Mira Dawnfeather-Forever")
  run(5)
  out = grats(G)
  check(out:find("Mira", 1, true) and not out:find("Forever", 1, true), "the latest first (a realm left off): " .. out)
  out = grats(G)
  check(out:find("Kettle", 1, true), "then the one before, someone near you: " .. out)
  out = grats(G)
  check(not out:find("Kettle", 1, true) and not out:find("Mira", 1, true), "then no one: " .. out)

  -- older than two minutes: no one
  G.fire("CHAT_MSG_GUILD_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Vexa Dawnsong")
  run(121)
  out = grats(G)
  check(not out:find("Vexa", 1, true), "two minutes on, no one: " .. out)

  -- your own: never yourself
  G.fire("CHAT_MSG_GUILD_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Gruk Stonejaw")
  out = grats(G)
  check(not out:find("Gruk", 1, true), "never yourself: " .. out)

  -- loot: rare or better counts, anything less doesn't, yours never
  local epic = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
  local common = "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r"
  G.fire("CHAT_MSG_LOOT", "Kettle Brewgut receives loot: " .. common .. ".", "Kettle Brewgut")
  out = grats(G)
  check(not out:find("Kettle", 1, true), "a common thing isn't news: " .. out)
  G.fire("CHAT_MSG_LOOT", "You receive loot: " .. epic .. ".", "Gruk Stonejaw")
  out = grats(G)
  check(not out:find("Gruk", 1, true), "your own loot isn't: " .. out)
  G.fire("CHAT_MSG_LOOT", "Kettle Brewgut receives loot: " .. epic .. ".", "Kettle Brewgut")
  out = grats(G)
  check(out:find("Kettle", 1, true), "an epic is: " .. out)
  G.fire("CHAT_MSG_GUILD_ITEM_LOOTED", "%s has looted " .. epic .. ".", "Mira Dawnfeather")
  out = grats(G)
  check(out:find("Mira", 1, true), "and the guild's own loot news: " .. out)

  -- a friendly target goes before anyone who earned something
  G.fire("CHAT_MSG_GUILD_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Vexa Dawnsong")
  G.targetName = "Brightly"
  out = grats(G)
  check(out:find("Brightly", 1, true) and not out:find("Vexa", 1, true), "your target first: " .. out)
  G.targetName = nil
  out = grats(G)
  check(out:find("Vexa", 1, true), "then the one who earned it: " .. out)

  -- only Grats: Hello with no one targeted names no one, whoever earned something
  G.fire("CHAT_MSG_GUILD_ACHIEVEMENT", "%s has earned the achievement " .. LINK .. "!", "Vexa Dawnsong")
  local n = #G.said
  G.ns.rp.send("hello")
  check(not said(G, n + 1):find("Vexa", 1, true), "Hello never names who earned something: " .. said(G, n + 1))

  -- the picker's named lines name them too
  local sit = R.find(G.ns.rp.list(), "grats")
  local line
  for _, l in ipairs(sit.lines) do if R.named(l) then line = l break end end
  n = #G.said
  check(G.ns.rp.say(line, "SAY", false, sit) == nil, "a picked line naming them goes")
  check(said(G, n + 1):find("Vexa", 1, true), "naming who earned it: " .. said(G, n + 1))

  -- read through the addon's own frame: nothing written onto the game's
  check(#FakeGame.tainted(G) == 0, "no taint: " .. table.concat(FakeGame.tainted(G), ", "))
end

-- ------------------------------------------------------- an edited set --
-- A character who edited their lines keeps their own copy (no new situation slips into it): Grats waits at the foot of
-- the editor's list, a click puts it in, after Victory.
do
  local E = mk("Vol Editor", { "Troll", "Troll" })
  local rp, ER = E.ns.rp, E.ns.RpLines
  local who = rp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do if own[i].key == "grats" then table.remove(own, i) end end -- as a copy saved before Grats
  check(not ER.find(rp.list(), "grats"), "an edited set keeps to itself")
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "grats" and missing[1].label == "Grats", "Grats is the built-in one it lacks")
  check(#ER.missing({}, who) == 0, "a set never edited lacks none")

  FakeGame.runSlash(E, "/rp show", E.chatBox)
  FakeGame.runSlash(E, "/rp edit", E.chatBox)
  local row
  for _, r in ipairs(rp.edit.sitRows) do
    if r._shown and r.text._text:find("Grats", 1, true) then row = r end
  end
  check(not row, "(off the first page)")
  rp.edit.sitOffset = 99
  rp.drawEditor()
  for _, r in ipairs(rp.edit.sitRows) do
    if r._shown and r.text._text:find("Grats", 1, true) then row = r end
  end
  check(row and row.text._text:find("+", 1, true), "at the foot of the list, to add: " .. tostring(row and row.text._text))
  FakeGame.click(E, row)
  local list = rp.list()
  local gi, vi
  for i, s in ipairs(list) do
    if s.key == "grats" then gi = i elseif s.key == "victory" then vi = i end
  end
  check(gi and gi == vi + 1, "added after Victory")
  check(#list[gi].lines >= 8 and list[gi].icon == ER.ICONS.grats, "with its lines and picture")
  check(rp.edit.key == "grats", "and picked in the editor")
  check(#ER.missing(E.db(), who) == 0, "nothing left to add")
end
