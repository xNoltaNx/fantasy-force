-- Comfort (comfort) and Joke (joke) RP lines across all 7 RP voices & all 5 Horde races (322 hand-crafted lines:
-- 161 comfort + 161 joke) plus their two bespoke 128x128 32-bit RGBA circular-masked Warcraft medallions
-- (RpComfort.tga, RpJoke.tga). Every joke fits any place, and a Joke press only ever tells one. Run by kos.test.ts.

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

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines

-- ---------------------------------------------------- bespoke TGA medallions --
do
  for _, file in ipairs({ "RpComfort.tga", "RpJoke.tga" }) do
    local tga = MEDIA_TGA_INFO and MEDIA_TGA_INFO[file]
    check(tga, file .. " exists in addon/FantasyForce/Media")
    check(tga.idLen == 0 and tga.colorMap == 0 and tga.imgType == 2,
      file .. " uncompressed true-color TGA (imgType=" .. tostring(tga.imgType) .. ")")
    check(tga.width == 128 and tga.height == 128 and tga.bpp == 32,
      file .. " is 128x128 32-bit RGBA (" .. tostring(tga.width) .. "x" .. tostring(tga.height) .. " " .. tostring(tga.bpp) .. "bpp)")
    check(tga.desc == 8, file .. " has bottom-left origin & 8-bit alpha (desc=" .. tostring(tga.desc) .. ")")
    check(tga.size == 18 + 128 * 128 * 4, file .. " exact byte size 65554, got " .. tostring(tga.size))

    local raw = HOST_readMedia and HOST_readMedia(file)
    check(type(raw) == "string" and #raw == 18 + 128 * 128 * 4, "HOST_readMedia reads " .. file .. " bytes")
    local function alphaAt(x, y)
      local idx = 18 + (y * 128 + x) * 4 + 4
      return raw:byte(idx)
    end
    check(alphaAt(0, 0) == 0 and alphaAt(127, 0) == 0 and alphaAt(0, 127) == 0 and alphaAt(127, 127) == 0,
      file .. " corners are transparent (circular alpha mask)")
    check(alphaAt(64, 64) == 255 and alphaAt(63, 63) == 255, file .. " center is fully opaque")
    local aaCount = 0
    for y = 0, 127 do
      for x = 0, 127 do
        local a = alphaAt(x, y)
        if a > 0 and a < 255 then aaCount = aaCount + 1 end
      end
    end
    check(aaCount >= 200, file .. " has smooth anti-aliased circular edge (partial-alpha pixels=" .. aaCount .. ")")
  end
end

-- ---------------------------- 322 lines across all 7 voices & 5 Horde races --
do
  local ALLOWED_ANIM = {
    comfort = { COMFORT = true, HUG = true, PAT = true, NOD = true, SMILE = true, BOW = true, THANK = true, KNEEL = true,
      SALUTE = true, SHY = true }, -- E-6: comfort anims spread by tone
    joke = { LAUGH = true, CHUCKLE = true, GIGGLE = true, GRIN = true },
  }
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local QUOTE = '"'

  -- Collect all existing non-comfort/non-joke lines across RpVoiceLines & RpRaceLines for zero global duplicates
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES) do
    for sKey, list in pairs(sits) do
      if sKey ~= "comfort" and sKey ~= "joke" and type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  for scope, sits in pairs(RL.RACE_LINES) do
    for sKey, races in pairs(sits) do
      if not (scope == "SHARED" and (sKey == "comfort" or sKey == "joke")) and type(races) == "table" then
        for rKey, voices in pairs(races) do
          if type(voices) == "table" then
            for vKey, list in pairs(voices) do
              if type(list) == "table" then
                for _, e in ipairs(list) do
                  if type(e) == "table" and type(e[2]) == "string" then
                    existingGlobal[e[2]] = "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey
                  end
                end
              end
            end
          end
        end
      end
    end
  end

  local GENDER_WORDS = {
    "[Hh]e", "[Ss]he", "[Hh]im", "[Hh]er", "[Hh]is", "[Hh]imself", "[Hh]erself",
    "[Mm]an", "[Ww]oman", "[Mm]en", "[Ww]omen", "[Ll]ad", "[Ll]ass", "[Ll]ads", "[Ll]asses",
    "[Bb]rother", "[Ss]ister", "[Bb]rothers", "[Ss]isters", "[Bb]oy", "[Gg]irl", "[Gg]uy", "[Gg]al",
  }

  local seenNew = {}
  local function auditLine(sitKey, who, i, e)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
    check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: non-empty text")
    check(not seenNew[text], who .. ": duplicate line (also in " .. tostring(seenNew[text]) .. "): " .. text)
    check(not existingGlobal[text], who .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
    seenNew[text] = who .. "[" .. i .. "]"
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, who .. "[" .. i .. "]: plain ASCII only (byte " .. code .. "): " .. text)
    end
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], who .. "[" .. i .. "]: unknown token {" .. tok .. "}: " .. text)
    end
    local padded = " " .. text .. " "
    for _, bad in ipairs(GENDER_WORDS) do
      check(not padded:find("[^%a']" .. bad .. "[^%a']"), who .. "[" .. i .. "]: gender-neutral violation (" .. bad .. "): " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(anim == anim:upper(), who .. "[" .. i .. "]: anim uppercase: " .. tostring(anim))
      check(not R.TALK_ANIMS[anim], who .. "[" .. i .. "]: banned TALK_ANIMS token: " .. tostring(anim))
      check(ALLOWED_ANIM[sitKey][anim], who .. "[" .. i .. "]: contextual " .. sitKey .. " anim only: " .. tostring(anim))
      check(VALID_ANIM[anim], who .. "[" .. i .. "]: anim in R.ANIMS: " .. tostring(anim))
    end
  end

  local SPECS = {
    { key = "comfort", wantPlain = 8, wantNamed = 8 },
    { key = "joke", wantPlain = 12, wantNamed = 4 },
  }
  local grandTotal = 0

  for _, spec in ipairs(SPECS) do
    local key = spec.key
    local voiceTotal = 0
    for _, v in ipairs(V.VOICES) do
      local list = V.LINES[v.key] and V.LINES[v.key][key]
      local who = v.name .. " " .. key
      check(type(list) == "table" and #list == 16, who .. ": 16 lines, got " .. tostring(list and #list))
      local plain, named, says, emotes = 0, 0, 0, 0
      for i, e in ipairs(list) do
        auditLine(key, who, i, e)
        voiceTotal = voiceTotal + 1
        if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
      end
      check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
      check(plain == spec.wantPlain and named == spec.wantNamed,
        who .. ": " .. spec.wantPlain .. " untargeted + " .. spec.wantNamed .. " %t lines (got " .. plain .. " / " .. named .. ")")
    end
    check(voiceTotal == #V.VOICES * 16, (#V.VOICES * 16) .. " voice " .. key .. " lines total, got " .. voiceTotal)

    local shared = RL.RACE_LINES.SHARED and RL.RACE_LINES.SHARED[key]
    check(type(shared) == "table", "RL.RACE_LINES.SHARED." .. key .. " exists")
    local raceTotal = 0
    for _, raceKey in ipairs({ "Troll", "Orc", "Tauren", "Scourge", "Skyborne" }) do
      local byVoice = shared[raceKey]
      check(type(byVoice) == "table", "RL.RACE_LINES.SHARED." .. key .. "." .. raceKey .. " exists")
      for _, v in ipairs(V.VOICES) do
        local list = byVoice[v.key]
        local who = "SHARED." .. key .. "." .. raceKey .. "." .. v.key
        check(type(list) == "table" and #list == 3, who .. ": 3 race flair lines, got " .. tostring(list and #list))
        local plain, named = 0, 0
        for i, e in ipairs(list) do
          auditLine(key, who, i, e)
          raceTotal = raceTotal + 1
          if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
        end
        check(plain >= 1 and named >= 1, who .. ": mixes untargeted and %t lines (" .. plain .. " / " .. named .. ")")
      end
    end
    check(raceTotal == 5 * #V.VOICES * 3, (5 * #V.VOICES * 3) .. " race " .. key .. " lines total, got " .. raceTotal)
    check(voiceTotal + raceTotal == #V.VOICES * 31, (#V.VOICES * 31) .. " total " .. key .. " lines, got " .. (voiceTotal + raceTotal))
    grandTotal = grandTotal + voiceTotal + raceTotal
  end
  check(grandTotal == #V.VOICES * 62, (#V.VOICES * 62) .. " total comfort + joke lines, got " .. grandTotal)

  -- Thick & light racial accent expansion <= 253B & R.outgoing <= 255B on SAY/PARTY/GUILD (default & single=true)
  local TARGET12 = "ZuljinTusked"
  for _, key in ipairs({ "comfort", "joke" }) do
    for _, v in ipairs(V.VOICES) do
      for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
        for _, strength in ipairs({ "light", "thick" }) do
          local who = R.who({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
          local lines = V.lines(key, who)
          local where = v.name .. " " .. race .. " " .. strength .. " " .. key
          local minLines = race == "plain" and 16 or 19
          check(type(lines) == "table" and #lines >= minLines,
            where .. ": V.lines builds " .. minLines .. "+ lines, got " .. tostring(lines and #lines))
          for _, l in ipairs(lines) do
            check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
            for b = 1, #l.text do
              local code = string.byte(l.text, b)
              check(code >= 32 and code <= 126, where .. ": plain ASCII only: " .. l.text)
            end
            local expanded12 = l.text:gsub("%%t", TARGET12)
            check(#expanded12 <= R.LIMIT, where .. ": <= 253B with 12-char %t (" .. #expanded12 .. "): " .. expanded12)
            local expanded14 = l.text:gsub("%%t", "Zuljin Ashtusk")
            check(#expanded14 <= R.LIMIT, where .. ": <= 253B with 14-char %t (" .. #expanded14 .. "): " .. expanded14)
            check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
            for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
              local out = R.outgoing(l, chat)
              check(#out == 1, where .. " " .. chat .. ": outgoing count 1: " .. l.text)
              for _, m in ipairs(out) do
                local tx = R.withTarget(m.text, TARGET12)
                check(#tx <= R.CHAT_LIMIT, where .. " " .. chat .. ": <= 255B (" .. #tx .. "): " .. tx)
              end
              local outOne = R.outgoing(l, chat, false, true)
              check(#outOne == 1, where .. " " .. chat .. " single: 1 message: " .. l.text)
              local tx1 = R.withTarget(outOne[1].text, TARGET12)
              check(#tx1 <= R.CHAT_LIMIT, where .. " " .. chat .. " single: <= 255B (" .. #tx1 .. "): " .. tx1)
            end
          end
        end
      end
    end
  end

  -- Shuffle-bag untargeted vs targeted %t picking for both comfort & joke
  local who = R.who({ voice = "jovial", race = "troll", strength = "light", class = "MAGE" })
  for _, key in ipairs({ "comfort", "joke" }) do
    local sit = { key = key, label = key, lines = V.lines(key, who) }
    local plainCount, namedCount = 0, 0
    for _, l in ipairs(sit.lines) do
      if R.named(l) then namedCount = namedCount + 1 else plainCount = plainCount + 1 end
    end
    check(plainCount >= 4 and namedCount >= 2, key .. " has both untargeted and %t pools")

    local db = {}
    local seenPlain, lastPlain = {}, nil
    for i = 1, plainCount * 2 do
      local l = R.next(db, who, sit, nil, nil)
      check(l and not R.named(l), key .. " untargeted draw " .. i .. " never picks %t line")
      check(l.text ~= lastPlain, key .. " untargeted draw " .. i .. " never repeats back-to-back")
      lastPlain = l.text
      seenPlain[l.text] = true
    end
    local uniquePlain = 0
    for _ in pairs(seenPlain) do uniquePlain = uniquePlain + 1 end
    check(uniquePlain == plainCount, key .. " untargeted bag visits every line (" .. uniquePlain .. "/" .. plainCount .. ")")

    local seenNamed, lastNamed = {}, nil
    for i = 1, namedCount * 2 do
      local l = R.next(db, who, sit, nil, "Vexa")
      check(l and R.named(l), key .. " targeted draw " .. i .. " picks %t line")
      check(l.text ~= lastNamed, key .. " targeted draw " .. i .. " never repeats back-to-back")
      lastNamed = l.text
      seenNamed[l.text] = true
    end
    local uniqueNamed = 0
    for _ in pairs(seenNamed) do uniqueNamed = uniqueNamed + 1 end
    check(uniqueNamed == namedCount, key .. " targeted bag visits every %t line (" .. uniqueNamed .. "/" .. namedCount .. ")")
  end
end

-- ------------------------------------------- every joke fits anywhere it's told --
-- Each race's whole joke pool, in every voice and strength, as it goes out: under a roof, in a town, alone, in the rain
-- and from a Forsaken, so no filter thins it; the action never says its animation's verb; and none answers a joke.
do
  local bad = {}
  local function want(cond, msg) if not cond then bad[#bad + 1] = msg end end
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome" }
  local HORDE = { troll = true, orc = true, tauren = true, undead = true }
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs(RACES) do
      local sides = race == "skyborne" and { "Horde", "Alliance" } or { HORDE[race] and "Horde" or "Alliance" }
      for _, side in ipairs(sides) do
        for _, strength in ipairs({ "light", "thick" }) do
          local lines = V.lines("joke", R.who({ voice = v.key, race = race, strength = strength, class = "WARRIOR", faction = side }))
          local at = v.key .. " " .. race .. " " .. side .. " " .. strength .. ": "
          local named = 0
          for _, l in ipairs(lines) do
            if R.named(l) then named = named + 1 end
            want(l.anim == "LAUGH" or l.anim == "CHUCKLE", at .. "a laugh goes with it: " .. l.text)
            want(l.kind == "say" or select(2, R.split(l)) ~= nil, at .. "an act comes with speech: " .. l.text)
            want(not R.animEchoes(l), at .. "the act says its animation's verb: " .. l.text)
            want(R.isIndoorSafe(l), at .. "fits under a roof: " .. l.text)
            want(not R.isDungeonTalkLine(l), at .. "fits a town: " .. l.text)
            want(not R.isGroupOnlyLine(l), at .. "fits someone alone: " .. l.text)
            want(not R.weatherClashes(l, "rain"), at .. "fits any weather: " .. l.text)
            want(race ~= "undead" or not R.isLivingOnlyLine(l), at .. "fits the Forsaken: " .. l.text)
            want(not l.text:lower():find("that joke", 1, true), at .. "answers a joke, tells none: " .. l.text)
            want(#(l.text:gsub("%%t", "AlexanderTheVeryLongNamedPal")) <= R.LIMIT, at .. "too long: " .. l.text)
          end
          want(#lines >= 16 and named >= 4, at .. #lines .. " jokes, " .. named .. " about a target")
        end
      end
    end
  end
  check(#bad == 0, #bad .. " broken:\n" .. table.concat(bad, "\n", 1, math.min(#bad, 40)))
end

-- ------------------------------------------ a Joke press tells a joke, wherever you are --
-- With every chance roll won, in every zone and sub-zone there are lines for, at every kind of target and in a guild
-- group, the line is one of the joke pool's own: no place, race, form, title, level or guild chatter takes the press.
do
  local ZL, SZ = Z.ns.RpZoneLines, Z.ns.RpSubZoneLines
  local always = function(n) return n and 1 or 0 end
  local places = { { zone = "Some New Place", subZone = "Its Back Room" } }
  for key in pairs(ZL.LINES) do places[#places + 1] = { zone = "Zone", subZone = "", key = key } end
  local zones = #places - 1
  for key in pairs(SZ.LINES) do places[#places + 1] = { zone = "Zone", subZone = "Place", key = "stratholme", subKey = key } end
  check(zones >= 17 and #places - zones >= 40, "every place was found: " .. #places)
  local guild = { isGuildMajority = true, isGuildWingman = true, hasRapport = true, allGuild = true, inInstance = true, guild = "Fantasy Force",
    guildMates = { "Throk" }, altMates = { { mate = "Throk", main = "Morwen" } }, oldFriends = { "Throk" } }
  local signals = { justResurrected = true, healerMana = true, wiped = true, clutch = true, durability = true, repPride = true,
    groupBond = { kind = "guild" }, timeClimate = "night" }
  local targets = { {} }
  for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome" }) do
    targets[#targets + 1] = { name = "Vexa", race = race }
  end
  for _, form in ipairs({ "bear", "cat", "travel", "aquatic", "moonkin", "tree", "wolf", "shadow" }) do
    targets[#targets + 1] = { name = "Vexa", form = form }
  end
  for _, tier in ipairs({ "rookie", "veteran", "hero" }) do targets[#targets + 1] = { name = "Vexa", tier = tier } end
  targets[#targets + 1] = { name = "Vexa", title = { bucket = "warlord", title = "Warlord" } }
  for _, kind in ipairs({ "ally_guild", "same_guild" }) do targets[#targets + 1] = { name = "Vexa", guild = { guild = "Dawnbreakers", kind = kind } } end

  local presses = 0
  for _, v in ipairs(V.VOICES) do
    local whoV = R.who({ voice = v.key, race = "orc", strength = "light", class = "MAGE", faction = "Horde" })
    local sit = { key = "joke", label = "Joke", lines = V.lines("joke", whoV) }
    local own = {}
    for _, l in ipairs(sit.lines) do own[l.text] = true end
    local function press(place, t, inInstance)
      local where = { zone = place.zone, subZone = place.subZone, key = place.key, subKey = place.subKey, inInstance = inInstance, indoors = inInstance,
        resting = false }
      Z.ns.RpGuildRun.resetCooldown()
      local l = R.next({}, whoV, sit, always, t.name, t.race, t.form, t.tier, nil, t.title, nil, where, signals, t.guild, guild)
      presses = presses + 1
      check(l and own[l.text], v.key .. " in " .. tostring(place.subKey or place.key or place.zone) .. ": not a joke: " .. tostring(l and l.text))
      check((t.name ~= nil) == R.named(l), v.key .. ": a joke about the target, when there is one: " .. l.text)
    end
    for i, place in ipairs(places) do
      press(place, targets[1], i % 2 == 0)
      press(place, targets[2 + i % (#targets - 1)], i % 2 == 1)
    end
    for _, t in ipairs(targets) do press(places[2], t, true) end
  end
  check(presses > 1500, "enough presses: " .. presses)
end
