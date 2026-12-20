-- FantasyForce Race Homelands & Alien-Place Wonder Reactions (RpRaceWorldLore.lua):
-- Maps playable races (including WoW Forever's Skyborne) to their native homelands (familiar on visit #1)
-- and supplies 168 unique hand-crafted fish-out-of-water & wonder reactions across 12 iconic race-x-place
-- pairings x 7 RP voices x 2 lines. Plain English source strings so RpVoices applies race accents once.
-- Plain Lua 5.1, pure 7-bit ASCII, gender-neutral, indoor-safe, secret-value-safe, zero Blizzard writes.

local _, ns = ...
local RWL = (type(ns) == "table" and ns.RpRaceWorldLore) or {}
if type(ns) == "table" then ns.RpRaceWorldLore = RWL end

local type, pairs, ipairs, pcall, tostring = type, pairs, ipairs, pcall, tostring
local strlower, strupper = string.lower, string.upper

RWL.ALIEN_UNPROVEN_CHANCE = 0.65
RWL.ALIEN_EXPERIENCED_CHANCE = 0.25

-- ========================================================== SECRET & SAFE HELPERS ==

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  if v == "" then return nil end
  return v
end

-- ========================================================== RACE NORMALIZATION ==

local RACE_MAP = {
  troll = "troll",
  darkspear = "troll",
  orc = "orc",
  tauren = "tauren",
  undead = "undead",
  scourge = "undead",
  forsaken = "undead",
  human = "human",
  dwarf = "dwarf",
  gnome = "gnome",
  nightelf = "nightelf",
  kaldorei = "nightelf",
  skyborne = "skyborne",
  skyborn = "skyborne",
}

local function normRaceToken(s)
  local str = safeStr(s)
  if not str then return nil end
  local key = strlower(str):gsub("[^a-z]", "")
  return RACE_MAP[key]
end

-- Normalizes who (table with race/raceFile/raceName, string, or nil -> UnitRace("player")) to one of the 9
-- canonical race keys: troll, orc, tauren, undead, human, dwarf, gnome, nightelf, skyborne; or nil.
function RWL.raceKey(who)
  if isSecret(who) then return nil end
  if type(who) == "string" then
    return normRaceToken(who)
  end
  if type(who) == "table" then
    local r = safeStr(who.race)
    if r and strlower(r) ~= "plain" then
      local mapped = normRaceToken(r)
      if mapped then return mapped end
    end
    local rf = normRaceToken(who.raceFile)
    if rf then return rf end
    local rn = normRaceToken(who.raceName)
    if rn then return rn end
    return nil
  end
  if who == nil and type(UnitRace) == "function" then
    local rName, rFile = safeCall(UnitRace, "player")
    return normRaceToken(rFile) or normRaceToken(rName)
  end
  return nil
end

-- ========================================================== ZONE MATCHING HELPERS ==

local function zoneTermsOf(zoneInfo)
  local out = {}
  if isSecret(zoneInfo) then return out end
  if type(zoneInfo) == "string" then
    local s = safeStr(zoneInfo)
    if s then out[#out + 1] = strlower(s) end
    return out
  end
  if type(zoneInfo) ~= "table" then return out end
  for _, field in ipairs({ "zone", "subZone", "minimapZone", "key" }) do
    local s = safeStr(zoneInfo[field])
    if s then out[#out + 1] = strlower(s) end
  end
  return out
end

local function matchesTerms(zoneInfo, terms)
  if type(terms) ~= "table" then return false end
  local hay = zoneTermsOf(zoneInfo)
  if #hay == 0 then return false end
  for _, text in ipairs(hay) do
    for _, term in ipairs(terms) do
      if text:find(term, 1, true) then
        return true
      end
    end
  end
  return false
end

-- ========================================================== RACE HOMELANDS ==
-- Native lands each race knows even on visit #1 (counted as familiar/blooded, never unproven).

RWL.HOMELANDS = {
  troll = {
    "durotar", "orgrimmar", "barrens", "stranglethorn",
    "zul'gurub", "zulgurub", "zul'farrak", "zulfarrak",
    "sunken temple", "atal'hakkar", "atalhakkar", "troll temple", "trolltemple",
    "the drowned city", "drowned city", "echo isles", "sen'jin",
  },
  orc = {
    "durotar", "orgrimmar", "barrens", "blackrock",
    "blasted lands", "swamp of sorrows",
  },
  tauren = {
    "mulgore", "thunder bluff", "barrens", "thousand needles",
    "feralas", "stonetalon",
  },
  undead = {
    "tirisfal", "undercity", "silverpine", "ruins of lordaeron", "lordaeron",
    "hillsbrad", "western plaguelands", "eastern plaguelands", "plaguelands",
    "stratholme", "scholomance", "scarlet monastery", "scarlet",
  },
  human = {
    "elwynn", "stormwind", "westfall", "redridge", "duskwood",
    "deadmines", "hillsbrad", "alterac", "dalaran", "riverglades",
  },
  dwarf = {
    "dun morogh", "ironforge", "loch modan", "wetlands", "badlands",
    "searing gorge", "blackrock", "hall of thanes", "excavation site", "uldaman",
  },
  gnome = {
    "dun morogh", "ironforge", "gnomeregan",
    "shaper's terrace", "shapers terrace", "tanaris", "gadgetzan",
  },
  nightelf = {
    "teldrassil", "darnassus", "darkshore", "ashenvale", "felwood",
    "moonglade", "mount hyjal", "hyjal summit", "hyjal", "barrow deeps",
    "winterspring", "feralas", "shen'dralas", "shendralas", "dire maul",
  },
  skyborne = {
    "zephras isle", "zephras", "mount hyjal", "hyjal summit", "thunder bluff",
  },
}

function RWL.isHomeland(who, zoneInfo)
  local rk = RWL.raceKey(who)
  if not rk then return false end
  local terms = RWL.HOMELANDS[rk]
  if not terms then return false end
  return matchesTerms(zoneInfo, terms)
end

-- ========================================================== ALIEN / WONDER MATCHING ==

RWL.PAIRS = {
  "troll_hyjal",
  "troll_frozen",
  "troll_titan",
  "troll_sky",
  "undead_sacred_green",
  "tauren_underground",
  "orc_elven_arcane",
  "nightelf_scorch_forge",
  "dwarf_jungle_barrows",
  "gnome_titan_wonder",
  "human_kalimdor_wild",
  "skyborne_underground",
}

RWL.ALIEN_MATCH = {
  {
    key = "troll_hyjal",
    race = "troll",
    terms = { "mount hyjal", "hyjal summit", "barrow deeps", "darnassus", "teldrassil", "shen'dralas", "shendralas" },
  },
  {
    key = "troll_frozen",
    race = "troll",
    terms = { "winterspring", "dun morogh", "alterac", "ironforge" },
  },
  {
    key = "troll_titan",
    race = "troll",
    terms = { "shaper's terrace", "shapers terrace", "uldaman", "gnomeregan" },
  },
  {
    key = "troll_sky",
    race = "troll",
    terms = { "zephras isle", "zephras" },
  },
  {
    key = "undead_sacred_green",
    race = "undead",
    terms = { "mount hyjal", "hyjal summit", "thunder bluff", "mulgore", "darnassus", "teldrassil" },
  },
  {
    key = "tauren_underground",
    race = "tauren",
    terms = { "undercity", "scholomance", "stratholme", "blackrock", "barrow deeps", "gnomeregan", "ironforge" },
  },
  {
    key = "orc_elven_arcane",
    race = "orc",
    terms = { "mount hyjal", "hyjal summit", "barrow deeps", "darnassus", "city of dalaran", "dalaran", "shen'dralas", "shendralas", "zephras isle", "zephras" },
  },
  {
    key = "nightelf_scorch_forge",
    race = "nightelf",
    terms = { "orgrimmar", "durotar", "blackrock", "searing gorge", "burning steppes", "tanaris", "ironforge" },
  },
  {
    key = "dwarf_jungle_barrows",
    race = "dwarf",
    terms = { "stranglethorn", "un'goro", "ungoro", "swamp of sorrows", "barrow deeps", "mount hyjal", "hyjal summit", "the drowned city", "drowned city" },
  },
  {
    key = "gnome_titan_wonder",
    race = "gnome",
    terms = { "shaper's terrace", "shapers terrace", "uldaman", "blackrock", "zephras isle", "zephras" },
  },
  {
    key = "human_kalimdor_wild",
    race = "human",
    terms = { "mount hyjal", "hyjal summit", "barrow deeps", "blackmaw hold", "shaper's terrace", "shapers terrace", "zephras isle", "zephras", "orgrimmar", "thunder bluff" },
  },
  {
    key = "skyborne_underground",
    race = "skyborne",
    terms = { "barrow deeps", "blackrock", "scholomance", "stratholme", "undercity", "blackmaw hold", "ironforge" },
  },
}

function RWL.alienKey(who, zoneInfo)
  local rk = RWL.raceKey(who)
  if not rk then return nil end
  for _, entry in ipairs(RWL.ALIEN_MATCH) do
    if entry.race == rk and matchesTerms(zoneInfo, entry.terms) then
      return entry.key
    end
  end
  return nil
end

-- ========================================================== 168 WONDER LINES ==
-- 12 iconic race-x-place pairs x 7 RP voices x 2 lines = 168 unique hand-crafted lines.
-- Plain English source text, pure 7-bit ASCII, gender-neutral, indoor-safe, valid R.ANIMS only.

RWL.LINES = {
  -- 1. Troll in Mount Hyjal / Hyjal Summit / Barrow Deeps / Darnassus / Teldrassil / Shen'Dralas
  troll_hyjal = {
    honorable = {
      { "emote", "glances from bare feet to the ancient elven canopy of {zone}. \"Never pictured a warrior of {folk} walking the elves' sacred boughs, yet here I stand.\"", "NOD" },
      { "say", "Strange honor bringing {folk} steel into {zone}. These elven roots are older than our songs.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs loud beneath the towering elven arches of {zone}. \"Look at these bare toes on sacred elf stone! The elders back in {home} would never believe it!\"", "LAUGH" },
      { "say", "Tallest tree I have ever seen in {zone}, {pal}, and not a single palm leaf or tiki torch anywhere!", "CHEER" },
    },
    mystic = {
      { "emote", "listens closely to the silver hum woven through {zone}. \"Elven moon-magic feels nothing like {spirits}, yet both remember the dawn of this world.\"", "NOD" },
      { "say", "Ancient elf spirits watch every step we take in {zone}. Strange magic, deep roots, sharp eyes.", "POINT" },
    },
    cunning = {
      { "say", "A barefoot scout from {home} strolling through {zone} - tell me the elves are not glaring from every branch, {pal}.", "CHUCKLE" },
      { "emote", "checks the moss underfoot in {zone} with a wry grin. \"Fancy elf halls here, zero good jungle shade, and way too many owls watching.\"", "NOD" },
    },
    grim = {
      { "emote", "sizes up the pale elven stonework of {zone}. \"Far from {land}, deep in elven ground. Keep tusks sharp - we are guests nobody invited.\"", "NOD" },
      { "say", "Elven shrines in {zone} feel cold to {folk}. Respect the old power and keep moving.", "POINT" },
    },
    jovial = {
      { "emote", "wiggles bare toes across the glowing elven ground of {zone}. \"Well this beats any postcard from {home}, {pal}! Who knew elf woods sparkled so much?\"", "WAVE" },
      { "say", "Never guessed I would be sightseeing in {zone} with bare feet and a big grin, {pal}!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows with quiet awe beneath the ancient presence of {zone}. \"Even far from {home}, {spirits} recognize sacred ground when roots run this deep.\"", "BOW" },
      { "say", "The spirits of {zone} speak in silver whispers instead of jungle drums, yet {spirits} counsel reverence here.", "NOD" },
    },
  },

  -- 2. Troll in Winterspring / Dun Morogh / Alterac / Ironforge
  troll_frozen = {
    honorable = {
      { "emote", "braces bare feet against the biting frost of {zone}. \"A warrior of {folk} endures even winter stone, though my toes remember warm island sand.\"", "SALUTE" },
      { "say", "This mountain chill in {zone} tests island blood, {pal}. Keep moving so the frost does not win.", "NOD" },
    },
    boisterous = {
      { "emote", "hops from one bare foot to the other in {zone}. \"WHOA! Why does anybody live in {zone} when sand and palms exist?! My toes are turning bluer than my hide!\"", "LAUGH" },
      { "say", "Not a drop of jungle heat in {zone}, {pal}! We better start a big fight just to warm up!", "ROAR" },
    },
    mystic = {
      { "emote", "watches frost breath curl into the sharp air of {zone}. \"Island bones were never shaped for {zone}'s white silence, yet winter keeps strange secrets.\"", "NOD" },
      { "say", "The cold of {zone} bites deep into jungle blood. Even {spirits} seem wrapped in thick frost here.", "POINT" },
    },
    cunning = {
      { "say", "Note to self: whoever invented boots had definitely visited {zone} before. Bare toes and mountain frost are a bad bargain.", "CHUCKLE" },
      { "emote", "rubs both hands briskly in the cold of {zone}. \"Remind me why we left warm beaches for {zone} - the loot here better be blazing hot.\"", "NOD" },
    },
    grim = {
      { "emote", "plants frost-stung feet firmly in {zone}. \"Cold rock, freezing wind, zero jungle warmth. Endure it and finish the job.\"", "NOD" },
      { "say", "My toes went numb ten minutes into {zone}. Keep your pace brisk.", "POINT" },
    },
    jovial = {
      { "emote", "grins through chattering {feature} in {zone}. \"Island folk in a giant icebox, {pal}! If my toes freeze solid, somebody carry me back to {home}!\"", "CHUCKLE" },
      { "say", "Look at all this white frost in {zone}, {pal} - pretty to stare at, wild to walk on barefoot!", "WAVE" },
    },
    spiritual = {
      { "emote", "breathes steady warmth into cold palms in {zone}. \"Far from tropical waters, {spirits} still keep a spark alive inside chilled bones.\"", "BOW" },
      { "say", "Even in the deep frost of {zone}, {spirits} walk beside us and remind our hearts of warm island shores.", "NOD" },
    },
  },

  -- 3. Troll in Shaper's Terrace / Uldaman / Gnomeregan
  troll_titan = {
    honorable = {
      { "emote", "studies the glowing geometric consoles of {zone} in disciplined wonder. \"No bone totems here - only towering stone engines forged by ancient makers.\"", "POINT" },
      { "say", "The halls of {zone} hum with strange metal craft far beyond {home}. Tread with steady wits.", "SALUTE" },
    },
    boisterous = {
      { "emote", "squints at the flashing crystal dials inside {zone}. \"What kind of shiny voodoo is buzzing in {zone}?! Do not poke the blinking rock unless we mean it!\"", "LAUGH" },
      { "say", "Everything in {zone} ticks, hums, or glows like mad, {pal}! Way noisier than any totem back in {home}!", "CHEER" },
    },
    mystic = {
      { "emote", "holds an open palm near the humming crystal veins of {zone}. \"No wild spirit dwells in these polished vaults - only cold order from before the first tribes.\"", "NOD" },
      { "say", "The glowing stones of {zone} sing in sharp angles instead of drums. Fascinating, alien craft.", "POINT" },
    },
    cunning = {
      { "say", "Every glowing lever in {zone} looks like either priceless salvage or an instant trap. Let someone else press the shiny buttons, {pal}.", "CHUCKLE" },
      { "emote", "eyes the humming machinery of {zone} warily. \"Zero wood, zero moss, all gears and glowing crystal. Definitely not {home}.\"", "NOD" },
    },
    grim = {
      { "emote", "watches the cold metallic glow along {zone}'s walls. \"Ancient maker vaults do not care for flesh or spirits. Watch every rune and construct.\"", "NOD" },
      { "say", "Strange glowing vaults in {zone}. Keep weapons ready - metal guardians never tire.", "POINT" },
    },
    jovial = {
      { "emote", "peers fascinated at the humming stone consoles in {zone}. \"Whoa, look at all the glowing buttons in {zone}, {pal}! Beats carving driftwood back in {home}!\"", "POINT" },
      { "say", "Crystal vaults and whirring gears in {zone} - wait till the tribe hears I saw giant glowing stone engines!", "CHEER" },
    },
    spiritual = {
      { "emote", "inclines the head before the ancient halls of {zone}. \"These ordered halls feel strange to {folk}, yet {spirits} watch over us even among titan stone.\"", "BOW" },
      { "say", "No carved shrines stand in {zone}, only old maker relics. Keep {spirits} close in this humming silence.", "NOD" },
    },
  },

  -- 4. Troll in Zephras Isle
  troll_sky = {
    honorable = {
      { "emote", "gazes steadily past the floating rim of {zone}. \"Island blood knows deep sea, yet standing on earth adrift among clouds is a marvel.\"", "SALUTE" },
      { "say", "Never imagined standing on a sky-borne island in {zone}, {pal}. Watch your footing near the edge.", "POINT" },
    },
    boisterous = {
      { "emote", "laughs wide while peering over the cloud-ringed cliffs of {zone}. \"An island floating right in the clouds! No tides, no sharks, just a really long drop!\"", "LAUGH" },
      { "say", "Echo Isles never floated this high, {pal}! Look down - clouds right beneath our bare feet in {zone}!", "CHEER" },
    },
    mystic = {
      { "emote", "watches wind currents curl beneath the hovering stones of {zone}. \"Earth untethered from sea or soil - the wind magic holding {zone} aloft is breathtaking.\"", "NOD" },
      { "say", "Walking above the clouds on {zone} feels like stepping straight into a spirit vision.", "POINT" },
    },
    cunning = {
      { "say", "I grew up on islands surrounded by water, not thin air. Do not trip near the cliffs of {zone}, {pal} - that fall looks pricey.", "CHUCKLE" },
      { "emote", "tests a bare toe near the edge of {zone} and steps back grinning. \"Floating rocks, zero handrails. Bold architecture.\"", "NOD" },
    },
    grim = {
      { "emote", "checks the wind-scoured edge of {zone}. \"Nothing below {zone} except cloud and empty air. Watch every step and hold your ground.\"", "NOD" },
      { "say", "High above the sea on floating stone in {zone}. Do not let awe dull your footing.", "POINT" },
    },
    jovial = {
      { "emote", "spreads both arms with a huge grin in {zone}. \"Clouds under my bare feet, {pal}! {Zone} is the wildest island this wanderer has ever set foot on!\"", "CHEER" },
      { "say", "Trade ocean surf for floating clouds in {zone}! Nobody back in {home} is going to believe this view!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows gratefully toward the swirling clouds around {zone}. \"High above the sea on {zone}, wind and stone dance together like a gift from {spirits}.\"", "BOW" },
      { "say", "Even floating between earth and sky in {zone}, {spirits} steady our steps and bless this wonder.", "NOD" },
    },
  },

  -- 5. Undead in Mount Hyjal / Hyjal Summit / Thunder Bluff / Mulgore / Darnassus / Teldrassil
  undead_sacred_green = {
    honorable = {
      { "emote", "stands tall amid the vivid green radiance of {zone}. \"Strange to bear Forsaken steel through living sanctuary, yet duty carries us everywhere.\"", "SALUTE" },
      { "say", "The bright, living peace of {zone} contrasts sharply with {home}. Walk with quiet dignity.", "NOD" },
    },
    boisterous = {
      { "emote", "shields the eyes with a bony hand in {zone}. \"Whew! So much blinding green life in {zone}! Give a corpse some warning before bringing out the flowers!\"", "LAUGH" },
      { "say", "Fresh grass and sacred trees everywhere in {zone}, {pal} - pretty sure the local squirrels are staring at my ribs!", "CHUCKLE" },
    },
    mystic = {
      { "emote", "studies the pulsing life-weave saturating {zone}. \"Every leaf in {zone} hums with vibrant growth that chills the dark magic holding my frame together.\"", "NOD" },
      { "say", "Life burns fiercely in {zone}, almost blinding to eyes used to the dim halls of {home}.", "POINT" },
    },
    cunning = {
      { "say", "Nothing screams subtle like a walking relic from {home} strolling through {zone}'s brightest sacred grove, {pal}.", "CHUCKLE" },
      { "emote", "brushes a stray petal off a shoulder in {zone}. \"Too much fresh air, too many flowers, not nearly enough crypt shade in {zone}.\"", "NOD" },
    },
    grim = {
      { "emote", "glares past the lush living canopy of {zone}. \"Sacred green light stings dead eyes. Do our business in {zone} and leave the druids their blossoms.\"", "NOD" },
      { "say", "{Zone} smells aggressively alive. I miss the damp stone of {home} already.", "POINT" },
    },
    jovial = {
      { "emote", "waves cheerfully amid the blooming greenery of {zone}. \"Nothing like a field trip from {home} to {zone}, {pal}! Even my bones feel shiny out here!\"", "WAVE" },
      { "say", "Fresh leaves, bright sacred light, and one very out-of-place visitor from {home} right here in {zone}!", "CHEER" },
    },
    spiritual = {
      { "emote", "pauses with quiet reflection amidst the thriving vitality of {zone}. \"Even one bound to shadow can admire the deep, sacred life pulsing through {zone}.\"", "BOW" },
      { "say", "{Zone} reminds these hollow ribs of what warm life once felt like. Tread gently on sacred earth.", "NOD" },
    },
  },

  -- 6. Tauren in Undercity / Scholomance / Stratholme / Blackrock / Barrow Deeps / Gnomeregan / Ironforge
  tauren_underground = {
    honorable = {
      { "emote", "ducks the {feature} slightly beneath the low stone vault of {zone}. \"Stone roofs weigh heavy on plains-born shoulders, yet our duty holds firm.\"", "SALUTE" },
      { "say", "I miss wide winds above {home}, yet my hooves stand steady even deep beneath {zone}.", "NOD" },
    },
    boisterous = {
      { "emote", "carefully tilts massive {feature} past an archway in {zone}. \"Who built {zone} for gnomes?! One proud stretch and I am taking half the ceiling with me!\"", "LAUGH" },
      { "say", "Way too much rock overhead in {zone}, {pal}! Let us smash through fast and breathe clear air again!", "ROAR" },
    },
    mystic = {
      { "emote", "places a heavy hand against the damp stone wall of {zone}. \"So much carved rock presses down in {zone}, muffling the wide song of sky and grass.\"", "NOD" },
      { "say", "Deep beneath stone roofs in {zone}, the wind cannot reach us - listen instead to the heartbeat of earth.", "POINT" },
    },
    cunning = {
      { "say", "Tight corridors, low ceilings, and massive {feature} do not mix well in {zone}. Watch my blind spots, {pal}.", "CHUCKLE" },
      { "emote", "measures a narrow doorway in {zone} with a dry sigh. \"No sky, cramped stone, and echoey boots. Definitely not {home}.\"", "NOD" },
    },
    grim = {
      { "emote", "lowers the brow beneath the crushing stonework of {zone}. \"Buried under tons of stone with no sky above. Finish the fight and get back to clear air.\"", "NOD" },
      { "say", "These cramped vaults of {zone} feel like a stone cage. Keep shoulders square and push onward.", "POINT" },
    },
    jovial = {
      { "emote", "chuckles while ducking neatly under a stone beam in {zone}. \"Mind the {feature}, {pal}! {Zone} sure packs a lot of rock where the sky is supposed to be!\"", "CHUCKLE" },
      { "say", "Trading wide prairies of {home} for cozy tunnels in {zone} - at least nobody can lose track of us down here!", "WAVE" },
    },
    spiritual = {
      { "emote", "rests a calm palm over the chest inside the stone depths of {zone}. \"Though thick rock hides the sky in {zone}, {spirits} dwell in deep stone as well as plain.\"", "BOW" },
      { "say", "Far from the high bluffs of {home}, I breathe calm and trust {spirits} to guide our hooves through {zone}.", "NOD" },
    },
  },

  -- 7. Orc in Mount Hyjal / Hyjal Summit / Barrow Deeps / Darnassus / City of Dalaran / Shen'Dralas / Zephras Isle
  orc_elven_arcane = {
    honorable = {
      { "emote", "surveys the delicate spires and ancient runes of {zone}. \"Far removed from the iron walls of {home}, yet ancient craft deserves a warrior's respect.\"", "SALUTE" },
      { "say", "Strange magic and slender arches fill {zone}, {pal}. Hold honor high in this alien place.", "NOD" },
    },
    boisterous = {
      { "emote", "grins wide at the shimmering towers and runes of {zone}. \"Ha! Look at all this shiny violet magic and fancy carving - not a single good iron spike in {zone}!\"", "LAUGH" },
      { "say", "Delicate elven halls and floating wonders in {zone}, {pal} - feels like one loud warcry might rattle the glass!", "ROAR" },
    },
    mystic = {
      { "emote", "watches luminous arcane threads drift across {zone}. \"Such refined, ancient sorcery woven into every pillar of {zone} - wildly different from clan shamanism.\"", "NOD" },
      { "say", "The runes and ancient spires of {zone} hum with power older than our arrival on Azeroth.", "POINT" },
    },
    cunning = {
      { "say", "Glowing arches, floating stones, and fussy arcane wards in {zone} - keep both hands off the shiny relics until we check for traps, {pal}.", "CHUCKLE" },
      { "emote", "eyes the slender architecture of {zone} skeptically. \"Fancy mage towers and elf stone everywhere. Give me solid {home} iron any day.\"", "NOD" },
    },
    grim = {
      { "emote", "tightens the grip amid the shimmering spires of {zone}. \"Old elven and arcane power lingers thick in {zone}. Trust steel over pretty illusions.\"", "NOD" },
      { "say", "Too much glittering magic in {zone}. Watch for unseen wards and keep your guard tight.", "POINT" },
    },
    jovial = {
      { "emote", "whistles low while admiring the tall arches of {zone}. \"Well look at {zone}, {pal}! Pretty wild sight for someone raised on red dust and iron spikes!\"", "WAVE" },
      { "say", "From {home}'s red canyons to the shining wonders of {zone} - who says {folk} never see the fine sights?", "CHEER" },
    },
    spiritual = {
      { "emote", "inclines the head with quiet wonder in {zone}. \"Alien craft shapes {zone}, yet {spirits} whisper that every great people leaves deep memory behind.\"", "BOW" },
      { "say", "Walking through {zone}'s ancient radiance teaches humility. May {spirits} keep our hearts grounded.", "NOD" },
    },
  },

  -- 8. Night Elf in Orgrimmar / Durotar / Blackrock / Searing Gorge / Burning Steppes / Tanaris / Ironforge
  nightelf_scorch_forge = {
    honorable = {
      { "emote", "squares the shoulders amid the dry heat and soot of {zone}. \"No cool moonlit boughs shelter {zone}, yet a sentinel's resolve endures even furnace stone.\"", "SALUTE" },
      { "say", "Harsh glare and forge smoke fill {zone}, far from tranquil woods. Stay disciplined and vigilant.", "NOD" },
    },
    boisterous = {
      { "emote", "fans a hand against the scorching air of {zone} with a bold grin. \"By Elune, how do folks live in {zone} without a single shade tree?! Everything here sizzles!\"", "LAUGH" },
      { "say", "Red rock, roaring soot, and blinding glare in {zone}, {pal} - definitely not a stroll through Ashenvale!", "CHEER" },
    },
    mystic = {
      { "emote", "frown-lines faintly as dry embers drift through {zone}. \"Ash and iron drown out the whisper of leaves in {zone}; the land itself feels parched and fierce.\"", "NOD" },
      { "say", "How starkly {zone}'s scorched stone contrasts with silver forest mist. Read the heat carefully.", "POINT" },
    },
    cunning = {
      { "say", "Not one mossy branch to vanish behind in {zone} - just red dust, roaring furnaces, and glare. Stay sharp, {pal}.", "CHUCKLE" },
      { "emote", "brushes fine ash from a sleeve in {zone}. \"Forge smoke in the hair, grit in the boots - I am already dreaming of cool forest rivers.\"", "NOD" },
    },
    grim = {
      { "emote", "narrows silver-lit eyes against the harsh heat of {zone}. \"Scorched rock and bitter smoke. Do what must be done in {zone} and leave the cinders behind.\"", "NOD" },
      { "say", "Barren stone and choking soot in {zone}. Keep water close and blades ready.", "POINT" },
    },
    jovial = {
      { "emote", "shakes red dust from a boot in {zone} with an easy laugh. \"Well, {zone} certainly has a different decorating style from Darnassus, {pal}!\"", "CHUCKLE" },
      { "say", "Trading silver moonlight for roaring heat and red rock in {zone} - talk about broadening horizons!", "WAVE" },
    },
    spiritual = {
      { "emote", "closes the eyes briefly amid the dry warmth of {zone}. \"Even across scorched earth and iron halls in {zone}, ancient balance waits beneath the ash.\"", "BOW" },
      { "say", "Though {zone} feels stark to forest-born eyes, I carry quiet reverence into every harsh corner.", "NOD" },
    },
  },

  -- 9. Dwarf in Stranglethorn / Un'Goro / Swamp of Sorrows / Barrow Deeps / Mount Hyjal / The Drowned City
  dwarf_jungle_barrows = {
    honorable = {
      { "emote", "pats damp armor steady inside the humid wilds of {zone}. \"A far cry from clean mountain granite, yet sturdy dwarven boots hold true even in {zone}.\"", "SALUTE" },
      { "say", "Thick roots and heavy mist fill {zone}, {pal}. Keep steel oiled and your stance anchored.", "NOD" },
    },
    boisterous = {
      { "emote", "tugs a damp beard and laughs heartily in {zone}. \"Hah! My beard is curling twice over in {zone}'s steam! Give me crisp mountain stone over giant ferns any day!\"", "LAUGH" },
      { "say", "Vines, bog mist, and ancient roots everywhere in {zone}, {pal} - where is a solid stone floor when you want one?!", "ROAR" },
    },
    mystic = {
      { "emote", "studies the tangled ancient growth of {zone} with deep curiosity. \"Mountain folk know old stone, yet the living depths of {zone} keep mysteries just as old.\"", "NOD" },
      { "say", "Strange echoes cling to the damp roots and sunken halls of {zone}. Listen closely.", "POINT" },
    },
    cunning = {
      { "say", "Humidity this thick in {zone} could rust a keg tap overnight. Check your buckles and watch for ambushers in the tangle, {pal}.", "CHUCKLE" },
      { "emote", "squints at the lush vines and mist of {zone}. \"Give me solid Ironforge stone over slippery roots and steaming mud any week.\"", "NOD" },
    },
    grim = {
      { "emote", "checks dry steel against the clinging damp of {zone}. \"Steaming muck and twisted roots hide plenty of fangs. Keep your footing solid in {zone}.\"", "NOD" },
      { "say", "Wet air, soft ground, and ancient shadows in {zone}. Stay alert.", "POINT" },
    },
    jovial = {
      { "emote", "grins broadly while taking in the exotic sights of {zone}. \"Quite the vacation from snowy peaks, eh {pal}? Wait till Ironforge hears about {zone}!\"", "WAVE" },
      { "say", "No frostbite down here in {zone}, {pal} - just giant leaves, wild echoes, and plenty of stories to bring home!", "CHEER" },
    },
    spiritual = {
      { "emote", "nods respectfully toward the ancient wilds of {zone}. \"Far from carved mountain halls, {zone} hums with deep, timeless wonder worth honoring.\"", "BOW" },
      { "say", "Stone and root alike share the same deep earth. Walk respectfully through {zone}, {pal}.", "NOD" },
    },
  },

  -- 10. Gnome in Shaper's Terrace / Uldaman / Blackrock / Zephras Isle
  gnome_titan_wonder = {
    honorable = {
      { "emote", "inspects the precision stonework and energy conduits of {zone} with bright pride. \"Remarkable titan-grade engineering in {zone}! Every line shows genius design.\"", "POINT" },
      { "say", "The sheer craft sustaining {zone} is breathtaking, {pal}. Let us study and protect its secrets wisely.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bounces with sheer excitement staring around {zone}. \"OH! Look at the tolerances on {zone}'s masonry and energy relays! Somebody hand me calipers and a notebook!\"", "CHEER" },
      { "say", "Do you see the physics keeping {zone} ticking, {pal}?! This is a tinkerer's dream come true!", "LAUGH" },
    },
    mystic = {
      { "emote", "traces the glowing geometric harmonies across {zone}. \"Pure mathematics shaped into living stone and sky-force - {zone} hums like a grand cosmic timepiece.\"", "NOD" },
      { "say", "The arcane geometry inside {zone} predates every workshop in Tinkertown. Simply dazzling.", "POINT" },
    },
    cunning = {
      { "say", "If I could reverse-engineer just one power conduit in {zone}, I could retire before lunch, {pal}. Keep an eye out for loose titan gears!", "CHUCKLE" },
      { "emote", "peers eagerly at the glowing mechanisms of {zone}. \"Zero rust, flawless calibration, absurd power output - oh, I love {zone}.\"", "NOD" },
    },
    grim = {
      { "emote", "calculates the raw energy coursing through {zone}. \"Brilliant ancient machinery in {zone}, and lethal if misread. Respect the mechanisms and stay sharp.\"", "NOD" },
      { "say", "Titan-scale engineering in {zone} leaves zero margin for sloppy hands. Focus up.", "POINT" },
    },
    jovial = {
      { "emote", "beams ear to ear looking around {zone}. \"Best field trip ever, {pal}! Look at the glowing consoles and impossible mechanics in {zone}!\"", "CHEER" },
      { "say", "My goggles are practically fogging up from excitement in {zone}, {pal}! Can we take sketches after the fight?", "WAVE" },
    },
    spiritual = {
      { "emote", "gazes upward with genuine awe inside {zone}. \"What wondrous order shaped {zone} so long ago - proof that curiosity and craft reach the stars.\"", "BOW" },
      { "say", "Standing amid the ancient wonders of {zone} fills a small heart with giant gratitude, {pal}.", "NOD" },
    },
  },

  -- 11. Human in Mount Hyjal / Hyjal Summit / Barrow Deeps / Blackmaw Hold / Shaper's Terrace / Zephras Isle / Orgrimmar / Thunder Bluff
  human_kalimdor_wild = {
    honorable = {
      { "emote", "takes in the vast alien skyline of {zone} with steady admiration. \"A long voyage from Stormwind's cobbles to {zone} - Azeroth is far grander than our maps show.\"", "SALUTE" },
      { "say", "Ancient Kalimdor wonders stretch far beyond the Eastern Kingdoms here in {zone}. Walk with honor.", "NOD" },
    },
    boisterous = {
      { "emote", "whistles in wide-eyed amazement across {zone}. \"They never taught us about sights like {zone} back in Elwynn! What an adventure, {pal}!\"", "CHEER" },
      { "say", "Far from cobblestone streets and city gates in {zone}, {pal} - this is the stuff real legends are made of!", "LAUGH" },
    },
    mystic = {
      { "emote", "observes the ancient primordial currents of {zone}. \"Old histories of Stormwind barely hint at the deep, untamed antiquity breathing inside {zone}.\"", "NOD" },
      { "say", "Every stone in {zone} feels centuries older than the kingdoms across the sea. Fascinating.", "POINT" },
    },
    cunning = {
      { "say", "We are a very long boat ride from Stormwind's gates in {zone}, {pal}. Stay sharp - nothing out here plays by familiar rules.", "CHUCKLE" },
      { "emote", "scans the unfamiliar horizons of {zone} with keen interest. \"Wild territory, ancient legends, zero familiar street signs. Exciting times.\"", "NOD" },
    },
    grim = {
      { "emote", "grips steel tightly amid the strange grandeur of {zone}. \"Far from home stone in {zone}. Old Kalimdor ground eats the careless - keep your wits.\"", "NOD" },
      { "say", "Strange skies and older powers here in {zone}. Stay tight and watch every flank.", "POINT" },
    },
    jovial = {
      { "emote", "grins wide taking in the breathtaking scale of {zone}. \"Now THIS is why you leave the farm behind, {pal}! Look at {zone}!\"", "WAVE" },
      { "say", "Wait until folks back in Stormwind hear I actually set foot in {zone}!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows with quiet humility before the ancient majesty of {zone}. \"Crossing the great sea to witness {zone} reminds the heart how vast and sacred this world is.\"", "BOW" },
      { "say", "Far from familiar stone, {zone} humbles the spirit with timeless wonder. Walk gently, {pal}.", "NOD" },
    },
  },

  -- 12. Skyborne in Barrow Deeps / Blackrock / Scholomance / Stratholme / Undercity / Blackmaw Hold / Ironforge
  skyborne_underground = {
    honorable = {
      { "emote", "holds a calm stance beneath the heavy stone vault of {zone}. \"Even buried far from {home}'s high clouds, a Skyborne's resolve never falters.\"", "SALUTE" },
      { "say", "Stone roofs press close in {zone}, yet our duty stands tall until we see high air again.", "NOD" },
    },
    boisterous = {
      { "emote", "glances up at the thick rock ceiling of {zone} and laughs. \"How do ground-folk stand all this roof?! My {feature} are itching for high wind back over {home}!\"", "LAUGH" },
      { "say", "Zero clouds, zero updrafts, and a mountain sitting on our heads in {zone}, {pal}! Let us clear out fast!", "ROAR" },
    },
    mystic = {
      { "emote", "listens for moving air inside the sealed stone of {zone}. \"How still and heavy the deep air lies in {zone}, far below the soaring currents of {home}.\"", "NOD" },
      { "say", "Beneath so much rock in {zone}, {spirits} grow hushed - draw calm from within until we rise again.", "POINT" },
    },
    cunning = {
      { "say", "Not much room to glide down here in {zone}, {pal}. Watch the low arches and let us grab the loot before the ceiling gives me a headache.", "CHUCKLE" },
      { "emote", "ruffles {feature} uneasily under the dense stone of {zone}. \"Trapped under rock with no skyline - definitely a short stay for me.\"", "NOD" },
    },
    grim = {
      { "emote", "eyes the crushing stone corridors of {zone}. \"Deep beneath earth with no sky above. Keep moving, finish the strike, and climb back to the clouds.\"", "NOD" },
      { "say", "Heavy ceilings and stale air in {zone}. Do not linger down here longer than we must.", "POINT" },
    },
    jovial = {
      { "emote", "peers upward at the solid stone roof of {zone} with a wry grin. \"Bit short on cloud views down here in {zone}, {pal}! Still, makes for a grand story back on {home}!\"", "CHUCKLE" },
      { "say", "Sky-folk exploring deep stone tunnels in {zone} - who says we only like high altitudes?", "WAVE" },
    },
    spiritual = {
      { "emote", "breathes deep and steady beneath the heavy arches of {zone}. \"Though thick rock parts us from the high clouds in {zone}, {spirits} stay close within every breath.\"", "BOW" },
      { "say", "Even far beneath the sky in {zone}, memory of {home}'s high winds keeps my spirit light.", "NOD" },
    },
  },
}

-- ========================================================== LINE SHAPING ==

function RWL.linesFor(who, alienKey)
  local byVoice = alienKey and RWL.LINES[alienKey] or nil
  local V = type(ns) == "table" and ns.RpVoices
  if not (V and type(byVoice) == "table") then return {} end
  local w = type(who) == "table" and who or { voice = V.DEFAULT or "jovial", race = "plain", strength = "light" }
  local voice = w.voice or V.DEFAULT or "jovial"
  local vInfo = V.voice and V.voice(voice)
  local raw = byVoice[voice] or (vInfo and vInfo.near and byVoice[vInfo.near]) or byVoice[V.DEFAULT or "jovial"]
  if type(raw) ~= "table" or #raw == 0 then return {} end
  local out = {}
  for _, e in ipairs(raw) do
    local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
    out[#out + 1] = {
      kind = e[1],
      text = V.make(e[2], w.race, w.strength, w.raceName, w.spec, w.class),
      anim = anim,
    }
  end
  return out
end

return RWL
