-- Skyborne canon (WoW Forever 1.60.1): wind-touched elves, never bird-folk; two factions, so no Horde line on a High
-- Order (Alliance) Skyborne; their lines fit under a roof without letting real weather in; the lore places and home
-- zones that go with them; and a race the game hides never breaks the accent. Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793800000
local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local Z = FakeGame.newClient({
  name = "Aelwyn", class = "MAGE", race = { "Skyborne", "Skyborne" }, faction = "Alliance", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "light" },
  hardware = true, time = function() return now end, now = function() return now end,
  after = function() end, gameTime = { 14, 0 },
})
Z.fire("PLAYER_LOGIN")
local ns = Z.ns
local A, V, R, RL = ns.Accent, ns.RpVoices, ns.RpLines, ns.RpRaceLines
local RWL, CWL, VL, M = ns.RpRaceWorldLore, ns.RpClassWorldLore, ns.RpVistaLines, ns.RpMemory

local VOICES = CWL.VOICES
check(#VOICES == 13, "13 voices")

-- Every Skyborne line of the race tables: { where, scope, line, speaker (the race whose words it takes) }.
local rows, raceRows = {}, {}
local function add(where, scope, speaker, list, into)
  for i, e in ipairs(type(list) == "table" and list or {}) do
    local row = { where = where .. "[" .. i .. "]", scope = scope, speaker = speaker, line = e }
    rows[#rows + 1] = row
    if into then into[#into + 1] = row end
  end
end
for scope, byKey in pairs(RL.RACE_LINES) do
  for key, byRace in pairs(byKey) do
    for race, byVoice in pairs(byRace) do
      if A.forRace(race) == "skyborne" then
        for voice, list in pairs(byVoice) do add(scope .. "." .. key .. "." .. voice, scope, "skyborne", list, raceRows) end
      end
    end
  end
end
for target, byKind in pairs(RL.BANTER.skyborne) do
  for kind, list in pairs(byKind) do add("BANTER.skyborne." .. target .. "." .. kind, nil, "skyborne", list) end
end
for speaker, byTarget in pairs(RL.BANTER) do
  if speaker ~= "skyborne" then
    for kind, list in pairs(byTarget.skyborne or {}) do
      add("BANTER." .. speaker .. ".skyborne." .. kind, nil, V.WORDS[speaker] and speaker or "plain", list)
    end
  end
end
for kind, byVoice in pairs(RL.BANTER_VOICES.skyborne) do
  for voice, list in pairs(byVoice) do add("BANTER_VOICES.skyborne." .. kind .. "." .. voice, nil, "skyborne", list) end
end
check(#raceRows >= 2223, "all the Skyborne race lines are still there: " .. #raceRows)
check(#rows >= 2593, "and the banter: " .. #rows)

-- ================================================================ canon ==
-- Elves with feathers woven in their hair: no wings, plumage, nests or flocks of their own, raw or made.
local BIRD = { "%f[%a]wing", "%f[%a]plum[ea]", "%f[%a]pinion","%f[%a]nest", "%f[%a]flocks?%f[%A]", "hatchling", "fledgling",
  "%f[%a]preen", "%f[%a]molt", "tailfeather", "talon", "%f[%a]beaks?%f[%A]", "bird%-like", "feathered head", "feathered brow",
  "mouthful of feathers", "feathers gleaming", "ruffled your feathers", "feathers bristling", "feathers fluttering",
  "fluttering feathers" }
-- what an elf may say of wings: that they have none
local WINGLESS = { "no wings", "without wings", "not a wing on me" }
local function birdWord(text)
  local low = string.lower(text)
  low = low:gsub("hair%-feathers", "") -- woven in, so they may sway and flutter
  for _, w in ipairs(WINGLESS) do low = low:gsub(w, "") end
  for _, pat in ipairs(BIRD) do
    local hit = low:match(pat)
    if hit then return hit end
  end
  return nil
end
for _, probe in ipairs({ "Fold those wings!", "a fellow wingmate", "smooths a plume", "back to the high nest" }) do
  check(birdWord(probe), "the canon check catches: " .. probe)
end
for _, row in ipairs(rows) do
  local text = row.line[2]
  check(not birdWord(text), row.where .. ": a bird word (" .. tostring(birdWord(text)) .. "): " .. text)
  for b = 1, #text do
    local code = text:byte(b)
    check(code >= 32 and code <= 126, row.where .. ": ASCII only: " .. text)
  end
  for _, strength in ipairs({ "light", "thick" }) do
    local made = V.make(text, row.speaker, strength, "Skyborne", nil, row.scope)
    check(not birdWord(made), row.where .. " (" .. strength .. "): a bird word once made: " .. made)
    check(#made <= R.LIMIT, row.where .. " (" .. strength .. "): " .. #made .. " bytes: " .. made)
    check(not made:find("[{}]"), row.where .. " (" .. strength .. "): a token left: " .. made)
  end
end

-- Their words: {feature} shows in a grin, {land} is said indoors too.
check(V.WORDS.skyborne.feature == "teeth" and V.WORDS.skyborne.land == "the high spires", "Skyborne grin with teeth, roam the high spires")
check(V.fill("{spirits}|{home}|{folk}|{race}|{pal}|{warcry}|{farewell}|{tongue}", "skyborne")
  == "the winds|Zephras Isle|the Skyborne|Skyborne|friend|Ride the storm!|fair winds|Darnassian", "their other words are as they were")

-- Their accent, light and thick: no bird words, and nothing that keeps a line from being said indoors.
local function said(text, strength) return A.convert(text, "skyborne", strength, { noTags = true }) end
check(said("Hello friend, great pull. Let's go!", "light") == "Fair winds sky-kin, splendid pull. Step light, let's go!",
  said("Hello friend, great pull. Let's go!", "light"))
check(said("Well done, and good luck. Bye!", "light") == "Well met and well struck, and tailwinds to you. Walk light!",
  said("Well done, and good luck. Bye!", "light"))
check(said("Thank you. See you later, raid tonight!", "thick") == "You have my warm gratitude. Fair winds until we meet, vanguard this watch!",
  said("Thank you. See you later, raid tonight!", "thick"))
local function accentText(t, fn)
  if type(t) == "string" then fn(t)
  elseif type(t) == "table" then
    for _, v in pairs(t) do accentText(v, fn) end
  end
end
for _, part in ipairs({ "WORDS", "PHRASES", "TAGS" }) do
  accentText(A[part].skyborne, function(t) check(not birdWord(t), "accent: a bird word: " .. t) end)
end

-- No race's accent, light or thick, brings the sky into a line that had none: neither a swap, a phrase nor a closing
-- line, and an indoor line holding every word an accent swaps is still one once made.
for _, race in ipairs(A.ACCENTS) do
  for _, part in ipairs({ "WORDS", "PHRASES", "TAGS" }) do
    accentText(A[part][race], function(t)
      check(R.isIndoorSafe(t), race .. " accent: not said indoors: " .. t)
      for _, w in ipairs({ "moon", "stars", "sky", "sun", "rain" }) do
        local low = t:lower():gsub("sky%-kin", "")
        check(not low:find("%f[%a]" .. w .. "%f[%A]"), race .. " accent: brings in the " .. w .. ": " .. t)
      end
    end)
  end
  for _, part in ipairs({ "WORDS", "PHRASES" }) do
    for _, level in ipairs({ "light", "thick" }) do
      for from in pairs(A[part][race][level] or {}) do
        for _, strength in ipairs({ "light", "thick" }) do
          for seed = 0, 11 do
            local made = A.convert("Well, " .. from .. " in these halls.", race, strength, { seed = seed })
            check(R.isIndoorSafe(made), race .. " " .. strength .. ": not said indoors: " .. made)
          end
        end
      end
    end
  end
end
check(A.convert("We raid tonight", "undead", "thick", { noTags = true }) == "We raid this dark hour",
  A.convert("We raid tonight", "undead", "thick", { noTags = true }))

-- Whole made sets, as the pie has them: every class they may play, in every voice.
local CLASS_SIDE = { WARRIOR = "both", HUNTER = "both", ROGUE = "both", DRUID = "both", MAGE = "Alliance", SHAMAN = "Horde" }
local GRIN = { "wingmate", "high nest", "mouthful of feathers", "feathers gleaming", " pinions", "light wings" }
local HORDE = { "the horde", "for the horde", "windshaper", "orgrimmar", "durotar", "mulgore", "thunder bluff", "camp gev'rek",
  "earthen ring", "alliance" }
local function eachMade(who, fn)
  for _, sit in ipairs(V.build(who)) do
    for _, l in ipairs(sit.lines or {}) do fn(sit.key, l) end
    for _, f in ipairs(sit.flyout or {}) do
      for _, l in ipairs(f.lines or {}) do fn(sit.key .. "." .. f.key, l) end
    end
  end
end
local hordeKept, flairSeen = 0, 0
for class, side in pairs(CLASS_SIDE) do
  for _, voice in ipairs(VOICES) do
    for _, faction in ipairs({ "Alliance", "Horde" }) do
      if side == "both" or side == faction then
        local who = { voice = voice, race = "skyborne", raceName = "Skyborne", strength = "light", class = class, faction = faction, flair = true }
        eachMade(who, function(key, l)
          local low = l.text:lower()
          local at = faction .. " " .. class .. " " .. voice .. " " .. key .. ": " .. l.text
          for _, w in ipairs(GRIN) do check(not low:find(w, 1, true), at) end
          if l.flair then
            flairSeen = flairSeen + 1
            for _, w in ipairs(HORDE) do
              if low:find(w, 1, true) then
                -- the High Order's own lines name the Alliance as theirs and the Horde as the enemy
                if faction == "Horde" then hordeKept = hordeKept + 1
                else check(l.faction == "Alliance", "a Horde line on a High Order Skyborne: " .. at) end
              end
            end
          end
        end)
      end
    end
  end
end
check(flairSeen > 2000, "the race lines are in the sets: " .. flairSeen)
check(hordeKept >= 71, "a Windshaper keeps the Horde's lines: " .. hordeKept)

-- ============================================================= factions ==
-- Every line naming the Horde's people or places, or the Alliance as the enemy, is marked for the Horde.
local SIDED = { "Horde", "HORDE", "Windshaper", "Orgrimmar", "Durotar", "Mulgore", "Thunder Bluff", "Camp Gev'rek", "Earthen Ring" }
local tagged = 0
for _, row in ipairs(rows) do
  local own = row.where:find("^BANTER%.skyborne") or not row.where:find("^BANTER")
  if own then
    if row.line[4] == "Horde" then tagged = tagged + 1 end
    for _, w in ipairs(SIDED) do
      if row.line[2]:find(w, 1, true) then
        check(row.line[4] == "Horde" or row.line[4] == "Alliance", row.where .. ": names " .. w .. " with no side: " .. row.line[2])
      end
    end
  end
end
check(tagged >= 71, "lines marked for the Horde: " .. tagged)
for target in pairs(RL.BANTER.skyborne) do
  for _, kind in ipairs({ "hello", "bye", "thanks", "yw", "yes", "grats", "buff", "water" }) do
    for _, l in ipairs(V.banter({ race = "skyborne", voice = "none", strength = "light", faction = "Alliance" }, target, kind)) do
      check(l.faction ~= "Horde", "a High Order Skyborne's banter to a " .. target .. ": " .. l.text)
    end
  end
end

-- Priests, warlocks and paladins have no Skyborne lines: they can't be one.
for _, class in ipairs({ "PRIEST", "WARLOCK", "PALADIN" }) do
  for key, byRace in pairs(RL.RACE_LINES[class]) do
    check(byRace.Skyborne == nil, class .. "." .. key .. " has no Skyborne lines")
  end
end

-- ============================================================== indoors ==
-- Under 2% of their lines stay outside, and none that names real weather or sky gets in.
local WEATHER = { "sky", "skies", "skyline", "sun", "sunny", "sunlight", "sunshine", "moon", "moonlight", "stars", "starlight", "cloud",
  "clouds", "rain", "snow", "horizon", "fog", "mist", "breeze", "campfire", "tavern" }
local IDIOM = { "sky%-%a+", "skyborne", "green mist", "emerald mist", "shadowgale mist", "breeze of mana", "breeze of help",
  "like a storm cloud", "cloud%-water", "above the clouds", "temple of the moon", "red cloud mesa" }
local failed = 0
for _, row in ipairs(raceRows) do
  local made = V.make(row.line[2], "skyborne", "light", "Skyborne", nil, row.scope)
  if R.isIndoorSafe(made) then
    local low = made:lower()
    for _, idiom in ipairs(IDIOM) do low = low:gsub(idiom, "") end
    for _, w in ipairs(WEATHER) do
      check(not low:find("%f[%a]" .. w .. "%f[%A]"), row.where .. ": " .. w .. " gets indoors: " .. made)
    end
  else
    failed = failed + 1
  end
end
check(failed / #raceRows < 0.02, "Skyborne lines kept outside: " .. failed .. " of " .. #raceRows)

for _, t in ipairs({ "Fair winds, friend!", "Tailwinds to you.", "Walk on air.", "Ride the storm!", "The Windshapers taught me this.",
  "wind-touched hands glow with green mist.", "Emerald mist curls round the paws.", "brims like a storm cloud.", "Pure cloud-water!",
  "A soft breeze of mana for you.", "Anytime you need a breeze of help!", "A sky-blue bear, my sky-kin.", "Galestriders of Skywall, over the high spires." }) do
  check(R.isIndoorSafe(t) and not R.isOutdoorLine(t), "a saying, said indoors: " .. t)
end
for _, t in ipairs({ "Fair winds, and what a clear sky!", "Tailwinds and sunshine, friend.", "Walk on air beneath the open sky.",
  "Storm clouds gather over the valley.", "A storm cloud drifts past.", "The Windshapers sing to the rain.", "Snow falls on the high spires.",
  "scans the horizon from Skywall.", "A cool breeze blows.", "Mist hangs over the water.", "naps in the sun.", "blinks slowly at the moon.",
  "The stars are out over Shadowgale." }) do
  check(not R.isIndoorSafe(t), "real weather stays outside: " .. t)
end

-- ================================================================ places ==
local skyborne = { race = "skyborne", raceName = "Skyborne" }
for _, zone in ipairs({ "Zephras Isle", "Skywall", "Thendal Village", "Shen'dar Village", "Valanaar", "Gustberry Lowlands",
  "Shadowgale Forest", "Mount Hyjal", "Hyjal Summit", "Thunder Bluff", "City of Dalaran" }) do
  check(RWL.isHomeland(skyborne, { zone = zone }), "home to a Skyborne: " .. zone)
end
check(not RWL.isHomeland(skyborne, { zone = "Dire Maul" }), "Eldre'Thalas is lost, not home")
for _, zone in ipairs({ "Dire Maul", "Eldre'Thalas", "Shen'Dralas", "Feralas" }) do
  check(RWL.alienKey(skyborne, { zone = zone }) == "skyborne_eldrethalas", "a Skyborne in " .. zone)
end
check(RWL.alienKey({ race = "tauren" }, { zone = "Dire Maul" }) == nil, "only a Skyborne has it")
local function twoEach(key)
  for _, voice in ipairs(VOICES) do
    local list = RWL.LINES[key][voice]
    check(#list == 2, key .. "." .. voice .. ": two lines")
    for _, e in ipairs(list) do
      check(not birdWord(e[2]) and not e[2]:find("{feature}", 1, true), key .. "." .. voice .. ": " .. e[2])
    end
  end
end
twoEach("skyborne_underground")
twoEach("skyborne_eldrethalas")
for _, voice in ipairs(VOICES) do
  for _, e in ipairs(RWL.LINES.skyborne_eldrethalas[voice]) do
    for _, strength in ipairs({ "light", "thick" }) do
      local made = R.withTarget(V.make(e[2], "skyborne", strength, "Skyborne"), nil, nil, { zone = "Dire Maul", inInstance = true })
      check(R.isIndoorSafe(made) and #made <= R.LIMIT, "said in Dire Maul: " .. made)
    end
  end
end

local function place(class, race, zone, subZone)
  return CWL.match({ class = class, race = race, raceName = race }, { zone = zone, subZone = subZone })
end
check(CWL.PLACE_RACES.priest_hyjal.skyborne == nil and place("PRIEST", "skyborne", "Mount Hyjal", "Hyjal Summit") == nil,
  "a Skyborne is never a priest at Hyjal")
check(place("PRIEST", "tauren", "Mount Hyjal") == "priest_hyjal", "a tauren priest is")
check(place("PRIEST", "gnome", "Stormwind City", "Cathedral Square") == "priest_cathedral", "gnome priests know the cathedral")
check(place("MAGE", "skyborne", "Zephras Isle", "Thendal Village") == "mage_zephras", "a High Order mage at home")
check(place("MAGE", "gnome", "Zephras Isle") == nil, "a gnome mage isn't")
check(place("MAGE", "skyborne", "Shen'Dralas") == "mage_eldrethalas" and place("MAGE", "skyborne", "Dire Maul") == "mage_eldrethalas",
  "a Skyborne mage knows Eldre'Thalas")
check(place("SHAMAN", "skyborne", "Zephras Isle", "Shadowgale Forest") == "shaman_zephras", "a Windshaper at home")
check(place("SHAMAN", "orc", "Zephras Isle") == nil, "an orc shaman isn't")
check(place("PALADIN", "undead", "Tirisfal Glades", "Bandarion Keep") == "paladin_bandarion", "Forsaken paladins at Bandarion Keep")
check(place("PALADIN", "human", "Tirisfal Glades", "Bandarion Keep") == "paladin_lordaeron", "a human paladin there thinks of Lordaeron")
check(place("PALADIN", "undead", "Stratholme") == "paladin_stratholme" and place("PALADIN", "undead", "Ruins of Lordaeron") == "paladin_lordaeron"
  and place("PALADIN", "undead", "Western Plaguelands") == "paladin_plaguelands", "Forsaken paladins know the fallen north")
for _, key in ipairs({ "mage_zephras", "shaman_zephras", "paladin_bandarion" }) do
  check(CWL.isInherentHeritage(key), key .. " is known from the first visit")
  for _, voice in ipairs(VOICES) do
    local list = CWL.PLACES[key].lines[voice]
    check(#list == 1 and not birdWord(list[1][2]) and R.isIndoorSafe(list[1][2]), key .. "." .. voice)
  end
end

local function vista(zone, subZone) return VL.match({ zone = zone, subZone = subZone or "", inInstance = false }) end
check(vista("Shaper's Terrace") ~= "vista_zephras", "Shaper's Terrace is Un'Goro's, not Zephras Isle's")
check(vista("Un'Goro Crater", "Shaper's Terrace") == "vista_feralas_ungoro", "in Un'Goro: " .. tostring(vista("Un'Goro Crater", "Shaper's Terrace")))
for _, sub in ipairs({ "Windshaper's Terrace", "Thendal Village", "Shen'dar Village", "Valanaar", "Gustberry Lowlands", "Shadowgale Forest" }) do
  check(vista("", sub) == "vista_zephras", "on Zephras Isle: " .. sub)
end
for _, sub in ipairs({ "Rog'mar", "Rogmar", "Sunnyglade", "Bolder'ok", "Bolderok" }) do
  check(vista("", sub) == "vista_riverglades", "in the Riverglades: " .. sub)
end

local folk = {}
for _, z in ipairs(M.FOLK_LORE_ZONES_BY_RACE.skyborne) do folk[z] = true end
for _, z in ipairs({ "zephras isle", "zephras", "hyjal summit", "mount hyjal", "thendal", "shen'dar", "valanaar", "gustberry", "shadowgale",
  "skywall", "dalaran" }) do check(folk[z], "their folk's tales reach " .. z) end

-- ================================================================ races ==
-- Every name for them, and a race the game hides: unknown, never read, never an error.
for _, name in ipairs({ "Skyborne", "Skyborn", "Shen'dorei", "SHENDOREI" }) do
  check(A.forRace(name) == "skyborne" and V.targetRaceKey(name) == "skyborne" and RWL.raceKey(name) == "skyborne", name .. " is a Skyborne")
end
check(A.forRace("Troll") == "troll", "a plain race is read")
local env = Z.env
local before = env.issecretvalue
env.issecretvalue = function(v) return v == "Troll" or v == "Hidden" end
check(A.forRace("Troll", "Troll") == "off", "a hidden race has no accent")
check(A.forRace("Troll", "Skyborne") == "skyborne", "its open name still counts")
check(A.resolve("auto", "Hidden", "Hidden") == "off", "auto with a hidden race")
check(V.raceOf("Troll", "Hidden") == "plain", "a hidden race is plain")
check(V.targetRaceKey("Troll", "Troll") == nil and V.targetRaceKey("Troll", "Orc") == "orc", "a target's hidden race")
check(V.fill("a {race}", "plain", "Hidden") == "a adventurer", "a hidden name is never put in a line")
check(#V.build({ voice = "grim", race = "plain", raceName = "Hidden", strength = "light", class = "MAGE" }) > 0, "and the lines still build")
env.issecretvalue = before

check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
