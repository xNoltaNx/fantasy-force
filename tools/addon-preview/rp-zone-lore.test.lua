-- FantasyForce Location-Aware RP Flair & Smart Dungeon/Instance Campfire Filter (Build 44).
-- Covers RpZoneLines.lua (ZL.classify + 17 zones x 4 groups x 7 voices = 644 hand-crafted lines),
-- RpVoices.lua (V.zoneLines), RpLines.lua (R.ZONE_CHANCE, R.ZONE_KIND, R.isOutdoorLine, {zone} in R.withTarget,
-- R.next priority & instance filter), and RpChat.lua (secret-safe rp.locationInfo + end-to-end Stratholme flow).
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1796000000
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
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL, EL, ZL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines, Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, constants, and TOC wiring
do
  check(type(ZL) == "table", "RpZoneLines.lua loads and exports ns.RpZoneLines")
  check(type(ZL.LINES) == "table", "ZL.LINES exported")
  check(type(ZL.classify) == "function", "ZL.classify exported")
  check(type(V.zoneLines) == "function", "V.zoneLines exported")
  check(type(R.isOutdoorLine) == "function", "R.isOutdoorLine exported")
  check(type(rp.locationInfo) == "function", "rp.locationInfo exported")
  check(R.ZONE_CHANCE == 0.35, "R.ZONE_CHANCE == 0.35, got " .. tostring(R.ZONE_CHANCE))
  check(type(R.ZONE_KIND) == "table", "R.ZONE_KIND exported")

  local wantKinds = {
    hello = "social", welcome = "social",
    -- laugh removed: Laugh reacts to something funny, never zone-clear cheers
    allgood = "ease", rest = "ease",
    onward = "battle", fight = "battle", taunt = "battle",
  }
  check(R.ZONE_KIND.joke == nil, "a Joke press takes no zone line: those answer a joke and tell none")
  check(R.ZONE_KIND.laugh == nil, "a Laugh press takes no zone line: Laugh reacts to something funny, never zone-clear cheers")
  for sitKey, wantGroup in pairs(wantKinds) do
    check(R.ZONE_KIND[sitKey] == wantGroup,
      "R.ZONE_KIND." .. sitKey .. " == " .. wantGroup .. ", got " .. tostring(R.ZONE_KIND[sitKey]))
  end
end

-- ================================================================ PART 2 ==
-- ZL.classify across all 17 atmospheric keys + unknown fallback
do
  local cases = {
    { { zone = "Stratholme", inInstance = true, instType = "party" }, "stratholme" },
    { { zone = "Scholomance", inInstance = true, instType = "party" }, "scholomance" },
    { { zone = "Blackrock Depths", inInstance = true, instType = "party" }, "blackrock" },
    { { zone = "Blackrock Spire", inInstance = true, instType = "party" }, "blackrock" },
    { { zone = "Lower Blackrock Spire", inInstance = true, instType = "party" }, "blackrock" },
    { { zone = "Upper Blackrock Spire", inInstance = true, instType = "raid" }, "blackrock" },
    { { zone = "Blackrock Mountain", inInstance = false, instType = "none" }, "blackrock" },
    { { zone = "Molten Core", inInstance = true, instType = "raid" }, "moltencore" },
    { { zone = "Blackwing Lair", inInstance = true, instType = "raid" }, "dragonlair" },
    { { zone = "Onyxia's Lair", inInstance = true, instType = "raid" }, "dragonlair" },
    { { zone = "Zul'Gurub", inInstance = true, instType = "raid" }, "trolltemple" },
    { { zone = "Zul'Farrak", inInstance = true, instType = "party" }, "zulfarrak" },
    { { zone = "The Temple of Atal'Hakkar", inInstance = true, instType = "party" }, "sunkentemple" },
    { { zone = "Sunken Temple", inInstance = true, instType = "party" }, "sunkentemple" },
    { { zone = "Scarlet Monastery", inInstance = true, instType = "party" }, "scarlet" },
    { { zone = "Ahn'Qiraj", inInstance = true, instType = "raid" }, "ahnqiraj" },
    { { zone = "Ruins of Ahn'Qiraj", inInstance = true, instType = "raid" }, "ahnqiraj" },
    { { zone = "Temple of Ahn'Qiraj", inInstance = true, instType = "raid" }, "ahnqiraj" },
    { { zone = "Naxxramas", inInstance = true, instType = "raid" }, "naxxramas" },
    -- Generic Classic + custom WoW Forever dungeons/raids
    { { zone = "Dire Maul", inInstance = true, instType = "party" }, "diremaul" },
    { { zone = "Maraudon", inInstance = true, instType = "party" }, "maraudon" },
    { { zone = "Shadowfang Keep", inInstance = true, instType = "party" }, "shadowfang" },
    { { zone = "The Deadmines", inInstance = true, instType = "party" }, "deadmines" },
    { { zone = "Wailing Caverns", inInstance = true, instType = "party" }, "wailing" },
    { { zone = "Ragefire Chasm", inInstance = true, instType = "party" }, "ragefire" },
    { { zone = "Blackfathom Deeps", inInstance = true, instType = "party" }, "blackfathom" },
    { { zone = "The Stockade", inInstance = true, instType = "party" }, "stockade" },
    { { zone = "Gnomeregan", inInstance = true, instType = "party" }, "gnomeregan" },
    { { zone = "Razorfen Kraul", inInstance = true, instType = "party" }, "razorfenkraul" },
    { { zone = "Razorfen Downs", inInstance = true, instType = "party" }, "razorfendowns" },
    { { zone = "Uldaman", inInstance = true, instType = "party" }, "uldaman" },
    -- Outdoor subzone names that match an instance must not misfire
    { { zone = "Dun Morogh", subZone = "Gnomeregan", inInstance = false, resting = false }, "snow" },
    { { zone = "Swamp of Sorrows", subZone = "The Temple of Atal'Hakkar", inInstance = false, resting = false }, "swampofsorrows" },
    -- Formerly unclassified outdoor zones now have their own keys
    { { zone = "Mulgore", inInstance = false, resting = false }, "mulgore" },
    { { zone = "Teldrassil", inInstance = false, resting = false }, "teldrassil" },
    { { zone = "Westfall", inInstance = false, resting = false }, "westfall" },
    { { zone = "Loch Modan", inInstance = false, resting = false }, "lochmodan" },
    { { zone = "Darkshore", inInstance = false, resting = false }, "darkshore" },
    { { zone = "Redridge Mountains", inInstance = false, resting = false }, "redridge" },
    { { zone = "Stonetalon Mountains", inInstance = false, resting = false }, "stonetalon" },
    { { zone = "Wetlands", inInstance = false, resting = false }, "wetlands" },
    { { zone = "Hillsbrad Foothills", inInstance = false, resting = false }, "hillsbrad" },
    { { zone = "Arathi Highlands", inInstance = false, resting = false }, "arathi" },
    { { zone = "The Hinterlands", inInstance = false, resting = false }, "hinterlands" },
    { { zone = "Azshara", inInstance = false, resting = false }, "azshara" },
    { { zone = "Moonglade", inInstance = false, resting = false }, "moonglade" },
    { { zone = "Mount Hyjal", inInstance = false, resting = false }, "hyjal" },
    { { zone = "Zephras Isle", inInstance = false, resting = false }, "zephras" },
    { { zone = "Deeprun Tram", inInstance = false, resting = false }, "deeprun" },
    { { zone = "Stormwind City", subZone = "Deeprun Tram", inInstance = false, resting = false }, "deeprun" },
    { { zone = "Vault of Eternity", inInstance = true, instType = "raid" }, "dungeon" },
    { { zone = "Vault of Eternity", inInstance = true, instType = "party" }, "dungeon" },
    -- Battlegrounds & arenas
    { { zone = "Warsong Gulch", inInstance = true, instType = "pvp" }, "bg_wsg" },
    { { zone = "Arathi Basin", inInstance = true, instType = "pvp" }, "bg_ab" },
    { { zone = "Alterac Valley", inInstance = true, instType = "pvp" }, "bg_av" },
    { { zone = "Nagrand Arena", inInstance = true, instType = "arena" }, "bg" },
    -- Cities & resting
    { { zone = "Orgrimmar", inInstance = false, resting = true }, "city" },
    { { zone = "Orgrimmar", inInstance = false, resting = false }, "city" },
    { { zone = "Thunder Bluff", inInstance = false, resting = false }, "city" },
    { { zone = "Undercity", inInstance = false, resting = false }, "city" },
    { { zone = "Stormwind City", inInstance = false, resting = false }, "city" },
    { { zone = "Ironforge", inInstance = false, resting = false }, "city" },
    { { zone = "Darnassus", inInstance = false, resting = false }, "city" },
    { { zone = "Stranglethorn Vale", subZone = "Booty Bay", inInstance = false, resting = false }, "city" },
    { { zone = "Tanaris", subZone = "Gadgetzan", inInstance = false, resting = false }, "city" },
    { { zone = "Winterspring", subZone = "Everlook", inInstance = false, resting = false }, "city" },
    { { zone = "The Barrens", subZone = "Ratchet", inInstance = false, resting = false }, "city" },
    { { zone = "Silvermoon City", inInstance = false, resting = false }, "city" },
    { { zone = "The Exodar", inInstance = false, resting = false }, "city" },
    { { zone = "Elwynn Forest", subZone = "Goldshire", inInstance = false, resting = true }, "city" },
    -- Haunted
    { { zone = "Eastern Plaguelands", inInstance = false, resting = false }, "haunted" },
    { { zone = "Western Plaguelands", inInstance = false, resting = false }, "haunted" },
    { { zone = "Duskwood", inInstance = false, resting = false }, "haunted" },
    { { zone = "Tirisfal Glades", inInstance = false, resting = false }, "haunted" },
    { { zone = "Silverpine Forest", inInstance = false, resting = false }, "haunted" },
    { { zone = "Deadwind Pass", inInstance = false, resting = false }, "haunted" },
    -- Snow
    { { zone = "Winterspring", inInstance = false, resting = false }, "snow" },
    { { zone = "Alterac Mountains", inInstance = false, resting = false }, "snow" },
    { { zone = "Dun Morogh", inInstance = false, resting = false }, "snow" },
    -- Desert
    { { zone = "Tanaris", inInstance = false, resting = false }, "desert" },
    { { zone = "Silithus", inInstance = false, resting = false }, "desert" },
    { { zone = "Blasted Lands", inInstance = false, resting = false }, "desert" },
    { { zone = "Badlands", inInstance = false, resting = false }, "desert" },
    { { zone = "Thousand Needles", inInstance = false, resting = false }, "desert" },
    { { zone = "The Barrens", inInstance = false, resting = false }, "desert" },
    { { zone = "Desolace", inInstance = false, resting = false }, "desert" },
    { { zone = "Durotar", inInstance = false, resting = false }, "desert" },
    -- Jungle
    { { zone = "Stranglethorn Vale", inInstance = false, resting = false }, "jungle" },
    { { zone = "Un'Goro Crater", inInstance = false, resting = false }, "jungle" },
    { { zone = "Swamp of Sorrows", inInstance = false, resting = false }, "swampofsorrows" },
    { { zone = "Dustwallow Marsh", inInstance = false, resting = false }, "dustwallow" },
    { { zone = "Feralas", inInstance = false, resting = false }, "feralas" },
    { { zone = "Felwood", inInstance = false, resting = false }, "felwood" },
    { { zone = "Ashenvale", inInstance = false, resting = false }, "ashenvale" },
    -- Volcanic
    { { zone = "Searing Gorge", inInstance = false, resting = false }, "volcanic" },
    { { zone = "Burning Steppes", inInstance = false, resting = false }, "volcanic" },
    -- Unknown open-world zone -> nil
    { { zone = "Elwynn Forest", inInstance = false, resting = false }, "elwynn" },
    { { zone = "Eversong Woods", inInstance = false, resting = false }, nil },
    { { zone = "", inInstance = false, resting = false }, nil },
    { nil, nil },
  }
  for i, tc in ipairs(cases) do
    local got = ZL.classify(tc[1])
    check(got == tc[2], "ZL.classify case #" .. i .. " (" .. tostring(tc[1] and tc[1].zone) .. "): expected " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end
end

-- ================================================================ PART 3 ==
-- R.isOutdoorLine word-boundary audit (catches outdoor words, zero false positives)
do
  local positives = {
    "pats the bench beside the campfire with warm, easy cheer.",
    "Two campfires burn bright in the clearing.",
    "yours just gave the whole camp a laugh!",
    "Make camp before nightfall.",
    "Back at the campsite, the stew is still warm.",
    "Why did the kobold bring a spare lantern into the tavern?",
    "Half the taverns in Kalimdor know that song.",
    "Meet me at the inn after the hunt.",
    "The inns are packed tonight.",
    "did you hear the innkeeper is naming a drink after you?",
    "Warm your hands by the hearth.",
    "The hearthfire crackles warmly.",
    "Round for the whole alehouse!",
    "Nothing beats the morning sunshine.",
    "A sunlit meadow lies ahead.",
    "Good cheer on the open road.",
    "Fly free under the open sky!",
    "A cool breeze rolls over the hills.",
  }
  for _, text in ipairs(positives) do
    check(R.isOutdoorLine(text) == true, "R.isOutdoorLine(string) should catch: " .. text)
    check(R.isOutdoorLine({ kind = "say", text = text }) == true, "R.isOutdoorLine(table) should catch: " .. text)
  end

  local negatives = {
    "Our campaign against the Scourge continues!",
    "Stand tall, champion of the Horde!",
    "Winning is thirsty work!",
    "We shall have dinner after Baron Rivendare falls.",
    "Find your inner calm before the pull.",
    "This is only the beginning of the raid.",
    "The mage is spinning up a blizzard.",
    "Places a hand over the heart and nods.",
    "Grinning wide, tusks gleaming.",
    "A sinner walks the cathedral halls.",
    "Keep your hearthstone ready just in case.",
    "Even the burning streets of Stratholme cannot keep a good laugh down!",
    "",
  }
  for _, text in ipairs(negatives) do
    check(R.isOutdoorLine(text) == false, "R.isOutdoorLine must NOT false-positive on: " .. text)
    check(R.isOutdoorLine({ kind = "say", text = text }) == false, "R.isOutdoorLine(table) must NOT false-positive on: " .. text)
  end
  check(R.isOutdoorLine(nil) == false, "R.isOutdoorLine(nil) is false")
  check(R.isOutdoorLine({}) == false, "R.isOutdoorLine({}) is false")
end

-- ================================================================ PART 4 ==
-- {zone} token expansion & fallback in R.withTarget (zero raw {zone} leaks)
do
  check(R.withTarget("Deep in {zone}, we laugh!", "Vexa", nil, "Vault of Eternity") == "Deep in Vault of Eternity, we laugh!",
    "R.withTarget expands string zoneName")
  check(R.withTarget("Deep in {zone}, we laugh!", "Vexa", nil, { zone = "Stratholme", inInstance = true }) == "Deep in Stratholme, we laugh!",
    "R.withTarget expands zoneInfo table")
  local emptyInst = R.withTarget("Deep in {zone}, we laugh!", "Vexa", nil, { zone = "", inInstance = true })
  check(not emptyInst:find("[{}]"), "empty instance zone falls back without raw braces: " .. emptyInst)
  check(emptyInst:find("these halls", 1, true), "empty instance zone falls back to 'these halls': " .. emptyInst)
  local emptyOut = R.withTarget("Out in {zone}, we laugh!", "Vexa", nil, { zone = "", inInstance = false })
  check(not emptyOut:find("[{}]"), "empty outdoor zone falls back without raw braces: " .. emptyOut)
  check(emptyOut:find("this land", 1, true), "empty outdoor zone falls back to 'this land': " .. emptyOut)
  local nilZone = R.withTarget("Here in {zone}, %t!", "Vexa", nil, nil)
  check(not nilZone:find("[{}]") and nilZone:find("Vexa", 1, true), "nil zoneName falls back cleanly without raw braces: " .. nilZone)
  local capZone = R.withTarget("{Zone} cannot break us!", nil, nil, { zone = "", inInstance = true })
  check(not capZone:find("[{}]") and capZone:sub(1, 1) == "T", "{Zone} capitalizes fallback: " .. capZone)
end

-- ================================================================ PART 5 ==
-- Exhaustive audit of ALL ZL.LINES entries (17 zones x 4 groups x 7 voices)
do
  local ZONES = {
    "stratholme", "scholomance", "blackrock", "moltencore", "dragonlair",
    "trolltemple", "scarlet", "ahnqiraj", "naxxramas", "dungeon",
    "bg", "city", "haunted", "snow", "desert", "jungle", "volcanic",
  }
  local TOP6 = {
    stratholme = true, dungeon = true, moltencore = true,
    naxxramas = true, city = true, bg = true,
  }
  local INSTANCE_KEYS = {
    stratholme = true, scholomance = true, blackrock = true, moltencore = true,
    dragonlair = true, trolltemple = true, scarlet = true, ahnqiraj = true,
    naxxramas = true, dungeon = true, bg = true,
  }
  local GROUPS = { "social", "cheer", "ease", "battle" }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local ALLOWED_ZONE_ANIMS = {
    NOD = true, LAUGH = true, CHUCKLE = true, CHEER = true,
    ROAR = true, SALUTE = true, WAVE = true, BOW = true,
  }
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local TARGET12 = "Kargathblade" -- exact 12-char %t
  local ZONE28 = "The Temple of Atal'Hakkar Jr" -- exact 28-char {zone}
  check(#TARGET12 == 12, "12-char %t test string")
  check(#ZONE28 == 28, "28-char {zone} test string")

  -- Collect all existing lines across V.LINES, RL, CL, EL for global uniqueness
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
    for sKey, races in pairs(sits) do
      if type(races) == "table" then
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
  if CL then
    for tier, byKind in pairs(CL.LEVEL_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice end
        end
      end
    end
    for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.VENDOR." .. kind .. "." .. voice end
      end
    end
    for bucket, byKind in pairs(CL.TITLE_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice end
        end
      end
    end
  end
  if EL then
    for bKey, byVoice in pairs(EL.BOSSES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "EL.BOSS." .. bKey .. "." .. voice end
      end
    end
  end

  local seenZone = {}
  local totalLines = 0
  local dungeonZoneTokenCount = 0

  for _, zKey in ipairs(ZONES) do
    local byGroup = ZL.LINES[zKey]
    check(type(byGroup) == "table", "ZL.LINES." .. zKey .. " exists")
    local minPerVoice = TOP6[zKey] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "ZL.LINES." .. zKey .. "." .. grp .. " exists")
      for _, vKey in ipairs(VOICES) do
        local list = byVoice[vKey]
        local where = "ZL." .. zKey .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list >= minPerVoice,
          where .. ": need >= " .. minPerVoice .. " lines, got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          totalLines = totalLines + 1
          local loc = where .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
          check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
          check(not seenZone[text], loc .. ": duplicate line (also in " .. tostring(seenZone[text]) .. "): " .. text)
          check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
          seenZone[text] = loc

          if zKey == "dungeon" then
            check(text:find("{zone}", 1, true) ~= nil or text:find("{Zone}", 1, true) ~= nil,
              loc .. ": generic dungeon line must include {zone} so it names the dungeon: " .. text)
            dungeonZoneTokenCount = dungeonZoneTokenCount + 1
          end

          if INSTANCE_KEYS[zKey] then
            check(R.isOutdoorLine(text) == false, loc .. ": dungeon/raid/bg line must not contain outdoor/camp/tavern words: " .. text)
          end

          for b = 1, #text do
            local code = string.byte(text, b)
            check(code >= 32 and code <= 126, loc .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
          end
          for tok in text:gmatch("{(%a+)}") do
            check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
          end
          local padded = " " .. text .. " "
          for _, pat in ipairs(GENDERED) do
            check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. text)
          end
          if kind == "emote" then
            check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
            local q = select(2, text:gsub(QUOTE, ""))
            check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
          end
          if anim ~= nil then
            check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
            check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS token: " .. tostring(anim))
            check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
            check(ALLOWED_ZONE_ANIMS[anim], loc .. ": contextual zone anim only: " .. tostring(anim))
          end

          for _, race in ipairs(RACES) do
            for _, strength in ipairs({ "light", "thick" }) do
              local shaped = V.make(text, race, strength, "Human")
              local expanded = R.withTarget(shaped, TARGET12, nil, ZONE28)
              check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
              for b = 1, #expanded do
                local code = string.byte(expanded, b)
                check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
              end
              check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B with 28-char {zone} & 12-char %t (" .. #expanded .. "): " .. expanded)
              local lineObj = { kind = kind, text = expanded, anim = anim }
              check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
              for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
                local out = R.outgoing(lineObj, chatType)
                check(#out == 1, loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): outgoing 1")
                for _, m in ipairs(out) do
                  check(#m.text <= R.CHAT_LIMIT, loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): <= 255B (" .. #m.text .. "): " .. m.text)
                end
                local outOne = R.outgoing(lineObj, chatType, false, true)
                check(#outOne == 1 and #outOne[1].text <= R.CHAT_LIMIT,
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): single <= 255B (" .. tostring(outOne[1] and #outOne[1].text) .. ")")
              end
            end
          end
        end
      end
    end
  end

  check(totalLines >= 644, "at least 644 unique location-aware lines (6 top zones x2 + 11 zones x1), got " .. totalLines)
  check(dungeonZoneTokenCount >= 56, "all 56 dungeon lines use {zone}, got " .. dungeonZoneTokenCount)
end

-- ================================================================ PART 6 ==
-- V.zoneLines voice fallback, race words, and accents
do
  local who = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  local strathCheer = V.zoneLines(who, "stratholme", "cheer")
  check(#strathCheer >= 2, "V.zoneLines returns >= 2 lines for stratholme cheer")
  local sawAccent = false
  for _, l in ipairs(strathCheer) do
    if l.text:find("da ", 1, true) or l.text:find("mon", 1, true) or l.text:find("Stratholme", 1, true) then
      sawAccent = true
    end
  end
  check(sawAccent, "V.zoneLines shapes lines through V.make (race words & accent)")

  -- Voice fallback: unknown voice falls back cleanly to default voice (jovial)
  local fallbackLines = V.zoneLines({ voice = "nonexistent", race = "plain", strength = "light" }, "stratholme", "cheer")
  check(#fallbackLines >= 2, "V.zoneLines falls back to default voice on unknown voice")
  check(#V.zoneLines(who, "unknown_zone_xyz", "cheer") == 0, "V.zoneLines returns {} for unknown zone")
  check(#V.zoneLines(who, "stratholme", "unknown_group") == 0, "V.zoneLines returns {} for unknown group")
end

-- ================================================================ PART 7 ==
-- End-to-end Stratholme run: 100 consecutive laugh/allgood sends, then 30 jokes
-- Zero camp/campfire/tavern leaks, ~35% Stratholme flair via @zone:stratholme:cheer/ease, none of it on a joke
do
  local origRealZone = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSubZone = Z.env.GetSubZoneText

  Z.env.GetRealZoneText = function() return "Stratholme" end
  Z.env.GetZoneText = function() return "Stratholme" end
  Z.env.GetSubZoneText = function() return "Festival Lane" end
  Z.inInstance, Z.instanceType, Z.resting = true, "party", false

  local info = rp.locationInfo()
  check(info.zone == "Stratholme" and info.subZone == "Festival Lane", "rp.locationInfo reads zone & subZone")
  check(info.inInstance == true and info.instType == "party" and info.resting == false, "rp.locationInfo reads instance & resting")
  check(info.key == "stratholme", "rp.locationInfo classifies Stratholme -> stratholme")

  -- Test across both spiritual and jovial
  for _, voiceKey in ipairs({ "jovial", "spiritual" }) do
    rp.setVoice(voiceKey)
    local who = rp.who()
    local battleLookup, easeLookup = {}, {}
    for _, l in ipairs(V.zoneLines(who, "stratholme", "battle")) do
      battleLookup[l.text] = true
      local _, speech = R.split(l)
      if speech then battleLookup[speech] = true end
    end
    for _, l in ipairs(V.zoneLines(who, "stratholme", "ease")) do
      easeLookup[l.text] = true
      local _, speech = R.split(l)
      if speech then easeLookup[speech] = true end
    end

    -- Target a friendly party player on half the calls
    local zoneHits = 0
    local sits = { "onward", "onward", "allgood", "allgood" }
    for i = 1, 130 do
      local isJoke = i > 100
      if i % 2 == 0 then
        Z.target = { name = "Vexa", player = true, hostile = false }
      else
        Z.target = nil
      end
      local cmd = isJoke and "joke" or sits[((i - 1) % #sits) + 1]
      local before = #(Z.said or {})
      check(slash(Z, "/rp " .. cmd), voiceKey .. " /rp " .. cmd .. " #" .. i .. " succeeds")
      local out = sent(Z, before)
      check(#out >= 1, voiceKey .. " /rp " .. cmd .. " #" .. i .. " emitted chat")
      local joined = table.concat(out, " ")
      check(not R.isOutdoorLine(joined), voiceKey .. " in Stratholme emitted outdoor/camp/tavern line on #" .. i .. " (" .. cmd .. "): " .. joined)
      check(not joined:find("[{}]"), voiceKey .. " raw brace leak on #" .. i .. ": " .. joined)
      for _, lineOut in ipairs(out) do
        local body = lineOut:gsub("^%u+:%s*", "")
        if battleLookup[body] or easeLookup[body] then
          check(not isJoke, voiceKey .. " /rp joke said a zone line instead of a joke: " .. body)
          zoneHits = zoneHits + 1
          break
        end
      end
    end
    Z.target = nil
    -- Expected ~35 hits out of 100 (wide non-flaky band: 15..60)
    check(zoneHits >= 15 and zoneHits <= 60,
      voiceKey .. " Stratholme flair rate out of expected ~35% band: got " .. zoneHits .. "/100")

    local db = Z.env.FantasyForceDB
    local bags = db and db.rpLines and db.rpLines.bags and db.rpLines.bags[R.setKey(who)]
    check(type(bags) == "table" and type(bags["@zone:stratholme:battle"]) == "table",
      voiceKey .. " uses @zone:stratholme:battle shuffle bag")
    check(type(bags["@zone:stratholme:ease"]) == "table",
      voiceKey .. " uses @zone:stratholme:ease shuffle bag")
  end

  -- Shuffle-bag cycling on @zone:stratholme:ease: visits both lines, never repeats back-to-back
  do
    local dbBag = {}
    local whoJ = rp.who()
    local easeSit = R.find(rp.all(), "allgood")
    local sInfo = rp.locationInfo()
    local seenS, lastS = {}, nil
    local lowRng = function() return 0.1 end
    for i = 1, 4 do
      local l = R.next(dbBag, whoJ, easeSit, lowRng, nil, nil, nil, nil, nil, nil, nil, sInfo)
      check(l ~= nil, "stratholme cheer draw " .. i .. " non-nil")
      check(l.text ~= lastS, "stratholme cheer draw " .. i .. " no back-to-back repeat")
      lastS = l.text
      seenS[l.text] = true
    end
    local uniqS = 0
    for _ in pairs(seenS) do uniqS = uniqS + 1 end
    check(uniqS == 2, "stratholme cheer shuffle bag visits both lines, got " .. uniqS)
  end

  -- Custom WoW Forever dungeon ("Vault of Eternity") expands {zone} dynamically end-to-end!
  rp.setVoice("honorable")
  Z.env.GetRealZoneText = function() return "Vault of Eternity" end
  Z.env.GetZoneText = function() return "Vault of Eternity" end
  Z.env.GetSubZoneText = function() return "Hall of Echoes" end
  Z.inInstance, Z.instanceType, Z.resting = true, "raid", false
  local vInfo = rp.locationInfo()
  check(vInfo.key == "dungeon" and vInfo.zone == "Vault of Eternity", "custom WoW Forever dungeon classifies to dungeon")
  local dbCust = {}
  local whoH = rp.who()
  local easeSit = R.find(rp.all(), "allgood")
  local lowRng = function() return 0.1 end
  local zPick = R.next(dbCust, whoH, easeSit, lowRng, nil, nil, nil, nil, nil, nil, nil, vInfo)
  check(zPick ~= nil and (zPick.text:find("{zone}", 1, true) or zPick.text:find("{Zone}", 1, true)),
    "R.next picks {zone} dungeon flair line on low roll")
  local expandedCust = R.withTarget(zPick.text, nil, nil, vInfo)
  check(expandedCust:find("Vault of Eternity", 1, true), "expanded custom dungeon line names Vault of Eternity: " .. expandedCust)
  check(not expandedCust:find("[{}]"), "no raw braces after expansion: " .. expandedCust)
  -- End-to-end /rp laugh expands {zone} cleanly into sent chat under hardware event
  local sawVault = false
  for i = 1, 30 do
    local beforeSay = #(Z.said or {})
    check(slash(Z, "/rp allgood"), "Vault of Eternity /rp allgood #" .. i .. " succeeds")
    local sayOut = table.concat(sent(Z, beforeSay), " ")
    check(not sayOut:find("[{}]"), "end-to-end /rp laugh leaks zero braces: " .. sayOut)
    check(not R.isOutdoorLine(sayOut), "Vault of Eternity emits zero outdoor lines: " .. sayOut)
    if sayOut:find("Vault of Eternity", 1, true) then sawVault = true end
  end
  check(sawVault, "end-to-end /rp laugh inside Vault of Eternity emitted Vault of Eternity flair line")

  -- Custom 1-line outdoor-only situation inside an instance still falls back safely (never returns nil!)
  local customSit = { key = "customcamp", label = "Camp", lines = { { kind = "say", text = "Gather round the campfire!" } } }
  local fallbackPick = R.next({}, whoH, customSit, function() return 0.9 end, nil, nil, nil, nil, nil, nil, nil, vInfo)
  check(fallbackPick and fallbackPick.text == "Gather round the campfire!",
    "instance filter falls back to unfiltered pool when filtering would leave 0 lines")

  -- Priority check: cross-race banter / title-respect / level-tier take priority over location flair
  local helloSit = R.find(rp.all(), "hello")
  local dbPrio = {}
  local bPick = R.next(dbPrio, whoH, helloSit, lowRng, "Grom", "orc", nil, nil, nil, nil, nil, vInfo)
  check(bPick ~= nil and type(dbPrio.rpLines.bags[R.setKey(whoH)]["hello@banter:orc"]) == "table",
    "cross-race banter takes priority over location flair")
  check(dbPrio.rpLines.bags[R.setKey(whoH)]["@zone:dungeon:social"] == nil,
    "location flair bag untouched when banter won")

  -- Restore zone mocks
  Z.env.GetRealZoneText = origRealZone
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSubZone
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
end

-- ================================================================ PART 8 ==
-- Secret-value resilience on GetRealZoneText, GetZoneText, GetSubZoneText, IsInInstance, IsResting
do
  local sec = { __secret = true }
  local prevSecret = Z.env.issecretvalue
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText
  local origInst = Z.env.IsInInstance
  local origRest = Z.env.IsResting

  Z.env.issecretvalue = function(v) return v == sec end

  -- All secret -> degrades cleanly to nil zone, false inInstance, "none", false resting, nil key
  Z.env.GetRealZoneText = function() return sec end
  Z.env.GetZoneText = function() return sec end
  Z.env.GetSubZoneText = function() return sec end
  Z.env.IsInInstance = function() return sec, sec end
  Z.env.IsResting = function() return sec end
  local sInfo = rp.locationInfo()
  check(sInfo.zone == nil and sInfo.subZone == nil and sInfo.inInstance == false and sInfo.instType == "none" and sInfo.resting == false and sInfo.key == nil,
    "all secret location APIs degrade safely without error")

  -- Secret GetRealZoneText falls back to clean GetZoneText
  Z.env.GetRealZoneText = function() return sec end
  Z.env.GetZoneText = function() return "Stratholme" end
  Z.env.IsInInstance = function() return true, "party" end
  local fbInfo = rp.locationInfo()
  check(fbInfo.zone == "Stratholme" and fbInfo.key == "stratholme" and fbInfo.inInstance == true,
    "secret GetRealZoneText falls back to GetZoneText safely")

  -- Throwing APIs guarded by pcall
  Z.env.GetRealZoneText = function() error("boom") end
  Z.env.GetZoneText = function() error("boom") end
  Z.env.GetSubZoneText = function() error("boom") end
  Z.env.IsInInstance = function() error("boom") end
  Z.env.IsResting = function() error("boom") end
  local errInfo = rp.locationInfo()
  check(type(errInfo) == "table" and errInfo.zone == nil and errInfo.key == nil and errInfo.inInstance == false,
    "throwing location APIs guarded safely by pcall")

  Z.env.issecretvalue = prevSecret
  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.env.IsInInstance = origInst
  Z.env.IsResting = origRest
end

-- ================================================================ PART 9 ==
-- Zero taint, zero blocked actions, zero UISpecialFrames
check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
