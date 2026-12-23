-- FantasyForce Race Homelands & Alien-Place Wonder Reactions (RpRaceWorldLore.lua):
-- Maps playable races (including WoW Forever's Skyborne) to their native homelands (familiar on visit #1)
-- and supplies 338 unique hand-crafted fish-out-of-water & wonder reactions across 13 iconic race-x-place
-- pairings x 13 RP voices x 2 lines. Plain English source strings so RpVoices applies race accents once.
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
  shendorei = "skyborne",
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
    "zephras isle", "zephras", "skywall", "thendal", "shen'dar", "shendar",
    "valanaar", "gustberry", "shadowgale", "mount hyjal", "hyjal summit",
    "thunder bluff", "dalaran",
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
  "human_zephras",
  "skyborne_underground",
  "skyborne_eldrethalas",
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
    terms = { "mount hyjal", "hyjal summit", "barrow deeps", "blackmaw hold", "shaper's terrace", "shapers terrace", "orgrimmar", "thunder bluff" },
  },
  {
    key = "human_zephras",
    race = "human",
    terms = { "zephras isle", "zephras" },
  },
  {
    key = "skyborne_underground",
    race = "skyborne",
    terms = { "barrow deeps", "blackrock", "scholomance", "stratholme", "undercity", "blackmaw hold", "ironforge" },
  },
  {
    key = "skyborne_eldrethalas",
    race = "skyborne",
    terms = { "dire maul", "eldre'thalas", "eldrethalas", "shen'dralas", "shendralas", "feralas" },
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

-- ========================================================== 338 WONDER LINES ==
-- 13 iconic race-x-place pairs x 13 RP voices x 2 lines = 338 unique hand-crafted lines.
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
    explorer = {
      { "emote", "sketches the ancient elven arches of {zone} while wiggling bare toes. \"Wait till the trail maps back in {home} show these giant moonlit boughs!\"", "POINT" },
      { "say", "Never guessed a trailblazer of {folk} would chart the sacred elven canopies of {zone}, {pal}!", "CHEER" },
    },
    refined = {
      { "say", "Rather ornate elven craftsmanship throughout {zone}, {pal} - quite tasteful, even if {home} prefers warmer timber.", "NOD" },
      { "emote", "steps gracefully barefoot across {zone}'s luminous stone. \"One conducts oneself with poise even inside an ancient elven sanctuary.\"", "BOW" },
    },
    eccentric = {
      { "emote", "taps an elven pillar in {zone} with wide eyes. \"Everything in {zone} glows silver and hums! Wonder what happens if you drum on these roots?\"", "LAUGH" },
      { "say", "Elven moon-craft in {zone} tingles right through bare toes, {pal} - utterly fascinating acoustics!", "POINT" },
    },
    zealous = {
      { "say", "Even beneath the ancient elven boughs of {zone}, the fierce spirit of {folk} stands proud and unbowed, {pal}!", "SALUTE" },
      { "emote", "lifts a fervent gaze through {zone}'s glowing canopy. \"No alien shrine can outshine the devotion we carry from {home}!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "checks footing barefoot along {zone}'s pale stonework. \"Long way from {home}. Keep your eyes sharp - old elf ground watches back.\"", "NOD" },
      { "say", "Fancy elven pillars in {zone} will not cover your flank, {pal}. Stay close and stay alert.", "POINT" },
    },
    humble = {
      { "say", "I feel truly fortunate to walk beneath the ancient elven trees of {zone} so far from {home}, {pal}.", "BOW" },
      { "emote", "looks softly across the luminous roots of {zone}. \"These old groves feel so different from {land}, yet so full of quiet grace.\"", "WAVE" },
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
    explorer = {
      { "emote", "hops briskly on bare feet across the frozen stone of {zone}. \"Frosty expedition today! My toes miss {home}, yet what a wild frontier!\"", "CHEER" },
      { "say", "Charting the icy passes of {zone} barefoot makes for an unforgettable journal entry, {pal}!", "POINT" },
    },
    refined = {
      { "say", "I must say, {zone}'s relentless frost is terribly impolite to bare island feet, {pal}.", "NO" },
      { "emote", "maintains impeccable posture despite the biting chill of {zone}. \"One endures alpine discomfort with quiet dignity, naturally.\"", "NOD" },
    },
    eccentric = {
      { "emote", "watches frost crystals form near bare toes in {zone} with glee. \"Fascinating! Island hide turns twice as bright blue in {zone}'s chill!\"", "LAUGH" },
      { "say", "Why is the air in {zone} crunchy when you breathe it, {pal}?! Nothing back in {home} does this!", "POINT" },
    },
    zealous = {
      { "say", "Let the bitter frost of {zone} bite bare island feet, {pal} - our blazing purpose warms every stride!", "ROAR" },
      { "emote", "plants frost-rimmed toes squarely upon {zone}'s cold rock. \"No frozen mountain breaks the fiery resolve of {folk}!\"", "SALUTE" },
    },
    grizzled = {
      { "emote", "stomps cold feet once against the icy stone of {zone}. \"Seen colder marches than {zone}, barely. Keep moving before your toes lock up.\"", "NOD" },
      { "say", "Island blood hates {zone}'s chill, {pal}. Keep your pace brisk and stay close.", "POINT" },
    },
    humble = {
      { "say", "My bare feet certainly miss the warm sands of {home}, yet sharing {zone}'s crisp frost with friends makes it easier, {pal}.", "WAVE" },
      { "emote", "rubs chilly palms together with a gentle smile in {zone}. \"Such stark winter beauty up here - I am glad we are walking together.\"", "BOW" },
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
    explorer = {
      { "emote", "points excitedly at the glowing geometric stonework of {zone}. \"Look at these ancient maker consoles! Nothing like this exists back in {home}!\"", "POINT" },
      { "say", "Whirring stone gears and glowing titan relays inside {zone}, {pal} - wait till I map every vault in here!", "CHEER" },
    },
    refined = {
      { "say", "Impressively precise stonework inside {zone}, {pal} - remarkably symmetrical, though rather short on cozy island charm.", "NOD" },
      { "emote", "inspects a humming crystal console in {zone} with composed curiosity. \"Ancient makers certainly favored polished bronze and sharp angles.\"", "BOW" },
    },
    eccentric = {
      { "emote", "leans close to a blinking titan panel in {zone} with wide eyes. \"Ooh! Does this glowing stone in {zone} hum in Zandali if I tap it twice?!\"", "LAUGH" },
      { "say", "So many blinking crystals and clicking gears in {zone}, {pal}! My brain is buzzing louder than these vaults!", "CHEER" },
    },
    zealous = {
      { "say", "No cold metal vault in {zone} can awe the faithful heart of {folk}, {pal} - stand firm amid ancient stone!", "SALUTE" },
      { "emote", "glares fiercely at the humming maker machinery of {zone}. \"Titan craft endures long, yet righteous resolve endures longer!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "eyes the glowing conduits along {zone}'s walls with veteran caution. \"Fancy glowing stone means hidden traps. Keep hands off the shiny dials.\"", "NOD" },
      { "say", "Strange maker halls in {zone}, {pal}. Watch the constructs and keep your guard tight.", "POINT" },
    },
    humble = {
      { "say", "It is humbling to walk among ancient maker craft this old inside {zone}, so far from {home}, {pal}.", "BOW" },
      { "emote", "gazes warmly at the glowing crystal patterns of {zone}. \"Such astonishing craftsmanship - I am glad to explore it beside good friends.\"", "WAVE" },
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
    explorer = {
      { "emote", "leans out eagerly near the cloud-ringed cliffs of {zone}. \"An island floating right above the clouds! Wait till {home} sees my sketch of {zone}!\"", "POINT" },
      { "say", "I know ocean islands well, yet charting floating stone in {zone} tops every adventure yet, {pal}!", "CHEER" },
    },
    refined = {
      { "say", "A floating island suspended above the clouds at {zone}, {pal} - breathtaking elevation, though handrails would be a civilized touch.", "NOD" },
      { "emote", "glances serenely past the hovering stone rim of {zone}. \"Quite the lofty change of scenery from coastal beaches.\"", "BOW" },
    },
    eccentric = {
      { "emote", "bounces lightly on bare feet to test the hovering rock of {zone}. \"Wait - if {zone} floats in thin air, does jumping make it wobble?!\"", "LAUGH" },
      { "say", "No waves, no tide, just clouds swirling under our toes in {zone}, {pal} - glorious!", "CHEER" },
    },
    zealous = {
      { "say", "Even suspended high above the world on {zone}, the courage of {folk} never wavers, {pal}!", "SALUTE" },
      { "emote", "stands bold upon the floating cliffs of {zone}. \"Walking among the clouds only lifts our righteous spirit higher!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "tests a bare foot back from the sheer drop of {zone}. \"No ocean down there to break a fall. Watch the rim and stay close.\"", "NOD" },
      { "say", "Floating rock in {zone} is wild to look at, {pal}, just keep your footing steady.", "POINT" },
    },
    humble = {
      { "say", "Coming from ocean shores to walk among floating clouds on {zone} feels like a quiet miracle, {pal}.", "BOW" },
      { "emote", "smiles gently at the swirling cloud banks around {zone}. \"What a wondrous island to witness together.\"", "WAVE" },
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
    explorer = {
      { "emote", "jots excited notes amid the lush living greens of {zone}. \"Talk about contrast from {home}! Every leaf in {zone} practically glows!\"", "POINT" },
      { "say", "A Forsaken trailblazer charting the vibrant sacred wilds of {zone}, {pal} - now that is range!", "CHEER" },
    },
    refined = {
      { "say", "My word, {zone} is aggressively verdant, {pal} - charmingly picturesque, if terribly harsh on a pale complexion.", "NOD" },
      { "emote", "brushes stray pollen from a dark sleeve in {zone} with crisp poise. \"One tolerates bright floral sanctuaries with aristocratic restraint.\"", "BOW" },
    },
    eccentric = {
      { "emote", "sniffs a vivid blossom in {zone} and chuckles brightly. \"Fascinating! All this radiant life in {zone} makes my knuckles tingle like static!\"", "LAUGH" },
      { "say", "A skeleton sightseeing in the greenest sanctuary in Azeroth right here in {zone}, {pal} - marvelous irony!", "CHEER" },
    },
    zealous = {
      { "say", "Even amid the blinding green vitality of {zone}, Forsaken will stands unyielding and sharp, {pal}!", "SALUTE" },
      { "emote", "holds a proud posture beneath the radiant canopy of {zone}. \"No sacred grove intimidates those forged in unbroken conviction!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "squints against the bright green radiance of {zone}. \"Too bright, too lively, not enough shadow. Keep moving and watch your flank.\"", "NOD" },
      { "say", "Long way from the cold stone of {home} out here in {zone}, {pal}. Stay sharp.", "POINT" },
    },
    humble = {
      { "say", "Standing amid the gentle, thriving green of {zone} feels strangely comforting to these old bones, {pal}.", "BOW" },
      { "emote", "gazes softly across the vibrant greenery of {zone}. \"It is a quiet grace to remember how bright the living world can be.\"", "WAVE" },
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
    explorer = {
      { "emote", "ducks {feature} neatly beneath a stone vault in {zone} with a grin. \"Cramped ceilings compared to {home}, yet these deep halls make a grand map!\"", "POINT" },
      { "say", "Quite a change from wide plains to the echoing stone depths of {zone}, {pal} - let us chart every tunnel!", "CHEER" },
    },
    refined = {
      { "say", "Whoever designed the doorways in {zone} clearly never hosted tall guests from {home}, {pal}.", "CHUCKLE" },
      { "emote", "tilts stately {feature} carefully beneath a low stone arch in {zone}. \"One navigates cramped subterranean architecture with serene grace.\"", "BOW" },
    },
    eccentric = {
      { "emote", "clops a hoof to test the cavern echoes of {zone} with delight. \"Ooh! Hear how loud hooves boom beneath all this solid stone in {zone}?!\"", "LAUGH" },
      { "say", "Tons of rock where the horizon should be in {zone}, {pal} - my {feature} practically scrape the ceiling!", "POINT" },
    },
    zealous = {
      { "say", "Not even mountains of heavy stone overhead in {zone} can bow the steadfast heart of {folk}, {pal}!", "ROAR" },
      { "emote", "stands tall despite the low vaults of {zone}. \"Though rock hides the plains of {home}, our righteous resolve never shrinks!\"", "SALUTE" },
    },
    grizzled = {
      { "emote", "ducks broad shoulders under a low stone lintel in {zone}. \"Hate low roofs and tight halls. Keep your eyes front so we finish fast.\"", "NOD" },
      { "say", "Cramped stone and stale air in {zone}, {pal}. Watch my {feature} and keep formation tight.", "POINT" },
    },
    humble = {
      { "say", "The stone ceilings of {zone} sit much closer than the wide vistas of {home}, yet good friends make any hall feel welcoming, {pal}.", "BOW" },
      { "emote", "bends {feature} gently under a carved arch in {zone}. \"Even deep beneath the rock, quiet patience steadies our steps.\"", "WAVE" },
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
    explorer = {
      { "emote", "sketches the slender spires and glowing runes of {zone} with bright curiosity. \"Nothing back in {home} looks like this - what an architectural find!\"", "POINT" },
      { "say", "Delicate elven stonework and floating arcane lamps in {zone}, {pal} - wait till the scouts hear what I saw!", "CHEER" },
    },
    refined = {
      { "say", "Surprisingly refined spires and crystalline accents throughout {zone}, {pal} - quite a departure from {home}'s brutalist ironwork.", "NOD" },
      { "emote", "appraises a luminous arcane arch in {zone} with poised approval. \"Even a warrior of {folk} can appreciate exquisite symmetry.\"", "BOW" },
    },
    eccentric = {
      { "emote", "waves a gauntlet near a shimmering rune in {zone} with a grin. \"Whoa! Every wall in {zone} sparkles and buzzes like a jar of angry fireflies!\"", "LAUGH" },
      { "say", "Slender glowing towers everywhere in {zone}, {pal} - how do they keep all that shimmer from floating away?!", "POINT" },
    },
    zealous = {
      { "say", "Let these glittering spires of {zone} shine as bright as they please - true strength lives in the steadfast heart of {folk}, {pal}!", "SALUTE" },
      { "emote", "stands unflinching amid the ancient arcane splendor of {zone}. \"Pretty sorcery fades; righteous honor endures forever!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "sizes up the delicate stone arches of {zone} with a dry grunt. \"Too much glowing glass, not enough iron. Watch for wards and stay close.\"", "NOD" },
      { "say", "Fancy arcane halls in {zone} hide sharp traps, {pal}. Trust your steel.", "POINT" },
    },
    humble = {
      { "say", "Standing amid the ancient spires of {zone} so far from {home} fills me with quiet wonder, {pal}.", "BOW" },
      { "emote", "looks gently along the luminous pillars of {zone}. \"Such old, patient craftsmanship - it is a privilege to witness it.\"", "WAVE" },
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
    explorer = {
      { "emote", "jots brisk notes amid the glowing soot and crimson rock of {zone}. \"Zero moss, endless forge heat - {zone} is wildly different from Ashenvale!\"", "POINT" },
      { "say", "Charting scorched iron halls and red stone across {zone}, {pal} - talk about stepping outside forest comfort!", "CHEER" },
    },
    refined = {
      { "say", "My goodness, {zone}'s relentless soot and furnace glare are positively barbaric compared to silver forest glades, {pal}.", "NO" },
      { "emote", "brushes a fleck of dark ash off a sleeve in {zone} with composed poise. \"One maintains elegance even amid roaring ironworks.\"", "NOD" },
    },
    eccentric = {
      { "emote", "sniffs the dry cinder-warm air of {zone} with wide eyes. \"Not a single fern in {zone}, just roaring heat and red stone - fascinating chemistry!\"", "LAUGH" },
      { "say", "Everything in {zone} clangs, glows orange, or smells like charcoal, {pal} - what a wonderfully bizarre contrast to Darnassus!", "POINT" },
    },
    zealous = {
      { "say", "Even without cool forest shade in {zone}, our ancient sentinel conviction burns unbroken through soot and glare, {pal}!", "SALUTE" },
      { "emote", "stands resolute amid the harsh furnace glow of {zone}. \"No blistered stone or iron hall can shake our sacred resolve!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "squints through the dry heat and forge smoke of {zone}. \"No shade, sharp rock, heavy soot. Drink water, stay close, and finish the job.\"", "NOD" },
      { "say", "Harsh red stone and biting smoke in {zone}, {pal}. Keep your blades clear of grit.", "POINT" },
    },
    humble = {
      { "say", "{Zone}'s roaring heat feels worlds away from cool forest glades, yet kind company makes even scorched stone bearable, {pal}.", "BOW" },
      { "emote", "smiles gently amid the stark stone and dust of {zone}. \"There is an honest strength in every land, even one this fierce.\"", "WAVE" },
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
    explorer = {
      { "emote", "peers excitedly through the giant ferns and ancient roots of {zone}. \"Miles away from Ironforge granite - wait till the Explorers' League sees my sketches of {zone}!\"", "POINT" },
      { "say", "Damp roots, ancient stonework, and wild steam in {zone}, {pal} - finest expedition off the mountain yet!", "CHEER" },
    },
    refined = {
      { "say", "Quite exotic foliage throughout {zone}, {pal}, though this relentless humidity is an absolute menace to a well-braided beard.", "CHUCKLE" },
      { "emote", "steps fastidiously over a tangled mossy root in {zone}. \"One prefers dry dwarven flagstones, yet we shall persevere with poise.\"", "NOD" },
    },
    eccentric = {
      { "emote", "pokes a gigantic damp fern inside {zone} with glee. \"Why are the leaves in {zone} bigger than an Ironforge shield?! Marvelous botanical madness!\"", "LAUGH" },
      { "say", "My beard curled into three tight spirals the second we stepped into {zone}, {pal} - prime moisture gauge!", "POINT" },
    },
    zealous = {
      { "say", "Damp roots and clinging mist in {zone} will never soften sturdy dwarven resolve, {pal}! March forward!", "ROAR" },
      { "emote", "plants iron-shod boots firmly upon the mossy floor of {zone}. \"Mountain heart stands unyielding even in the deepest wilds!\"", "SALUTE" },
    },
    grizzled = {
      { "emote", "checks dry steel against the clinging humidity of {zone}. \"Wet air rusts blades and slick roots twist ankles. Watch your footing.\"", "NOD" },
      { "say", "Give me solid mountain rock over {zone}'s damp tangle, {pal}. Stay close and keep blades oiled.", "POINT" },
    },
    humble = {
      { "say", "It is such a wonder seeing the lush ancient roots of {zone} so far from snowy mountain stone, {pal}.", "BOW" },
      { "emote", "smiles warmly amid the humid greenery of {zone}. \"Every corner of Azeroth holds quiet marvels worth sharing with friends.\"", "WAVE" },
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
      { "emote", "traces the glowing geometric harmonies across {zone}. \"Pure mathematics shaped into living stone and hidden force - {zone} hums like a grand cosmic timepiece.\"", "NOD" },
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
    explorer = {
      { "emote", "adjusts brass goggles while sketching the glowing consoles of {zone}. \"Titan-grade precision in {zone}! Best field discovery of my entire career!\"", "POINT" },
      { "say", "Look at the ancient masonry and energy relays inside {zone}, {pal} - every corner begs to be cataloged!", "CHEER" },
    },
    refined = {
      { "say", "Exquisite geometric tolerances throughout {zone}, {pal} - truly refined ancient craftsmanship, far superior to clunky goblin rivets.", "NOD" },
      { "emote", "inspects a gleaming titan pillar in {zone} with aristocratic approval. \"Flawless proportion and timeless elegance - bravo to the original makers.\"", "BOW" },
    },
    eccentric = {
      { "emote", "bounces on tiptoes waving calipers toward {zone}'s humming conduits. \"OH! A harmonic power lattice right here in {zone}! Quick, nobody sneeze near the crystal!\"", "LAUGH" },
      { "say", "Do you hear the mathematical hum vibrating inside {zone}, {pal}?! My goggles are practically sparkling with ideas!", "CHEER" },
    },
    zealous = {
      { "say", "Behold the titanic brilliance forged into {zone}, {pal} - proof that disciplined genius can shape worlds!", "SALUTE" },
      { "emote", "stands proud beneath the towering stone mechanisms of {zone}. \"We shall guard these ancient wonders with fearless purpose!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "eyes the humming ancient conduits of {zone} with cautious respect. \"Impressive machinery, lethal voltage. Keep your fingers out of the gears.\"", "NOD" },
      { "say", "Old titan tech in {zone} hits hard when tripped, {pal}. Stay sharp and watch the constructs.", "POINT" },
    },
    humble = {
      { "say", "Walking through ancient craft this grand inside {zone} makes me feel wonderfully small and deeply grateful, {pal}.", "BOW" },
      { "emote", "looks softly up at the glowing stonework of {zone}. \"What a gift it is to share such timeless marvels beside dear friends.\"", "WAVE" },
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
    explorer = {
      { "emote", "unrolls a well-thumbed Eastern Kingdoms map inside {zone} and laughs. \"We sailed clear off the edge of Stormwind's old charts to reach {zone}!\"", "POINT" },
      { "say", "Nothing back in Elwynn prepared me for the sheer ancient scale of {zone}, {pal} - what an expedition!", "CHEER" },
    },
    refined = {
      { "say", "A remarkably exotic departure from Stormwind's manicured avenues here in {zone}, {pal} - quite awe-inspiring, if wonderfully untamed.", "NOD" },
      { "emote", "surveys the primordial grandeur of {zone} with composed poise. \"One travels across great oceans precisely for sights as storied as {zone}.\"", "BOW" },
    },
    eccentric = {
      { "emote", "spins slowly taking in every strange angle of {zone}. \"Wait - Stormwind textbooks skipped half of {zone}! Everything out here is ten times taller and wilder!\"", "LAUGH" },
      { "say", "Crossing an ocean just to marvel at {zone}, {pal} - my travel journal is going to explode with notes!", "CHEER" },
    },
    zealous = {
      { "say", "Far from familiar cobbles in {zone}, our righteous purpose shines just as steadfast across every distant shore, {pal}!", "SALUTE" },
      { "emote", "stands tall amid the alien antiquity of {zone}. \"No vast sea or ancient frontier can diminish our unyielding resolve!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "checks gear straps amid the strange horizons of {zone}. \"Long voyage from Stormwind's walls. Stay close - old Kalimdor ground punishes daydreams.\"", "NOD" },
      { "say", "Different rules and older threats out here in {zone}, {pal}. Keep your guard up.", "POINT" },
    },
    humble = {
      { "say", "I never imagined my simple boots would carry me all the way across the sea to {zone}, {pal}. What a blessing.", "BOW" },
      { "emote", "looks softly across the ancient majesty of {zone}. \"Seeing how vast Azeroth truly is fills my heart with quiet gratitude.\"", "WAVE" },
    },
  },

  -- 12. Human in Zephras Isle (High Order Kirin Tor allies visiting floating Shen'dorei spires)
  human_zephras = {
    honorable = {
      { "emote", "gathers a crisp stance beside the floating spires of {zone}. \"Dalaran's Kirin Tor spoke with deep respect of the Shen'dorei, yet seeing these soaring arches in person humbles even Stormwind's finest.\"", "SALUTE" },
      { "say", "High Order allies built wonders on {zone} that rival any stone citadel back in the Eastern Kingdoms, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "whistles wide-eyed up at the suspended marble towers of {zone}. \"The mages of Dalaran would lose their hats trying to float an entire isle like {zone}, {pal}!\"", "CHEER" },
      { "say", "Wait till Stormwind's masons hear the Shen'dorei balanced whole spires aloft on {zone} without a single timber scaffold!", "LAUGH" },
    },
    mystic = {
      { "emote", "studies the luminous runic currents anchoring the arches of {zone}. \"Even Kirin Tor archmages marvel at how cleanly Shen'dorei craft weaves high air and stone together.\"", "NOD" },
      { "say", "Every gleaming pillar across {zone} hums with ancient High Order harmony older than our kingdoms.", "POINT" },
    },
    cunning = {
      { "say", "Long leap from Stormwind's masonry up onto {zone}, {pal}. Watch the sheer parapets - falling off a floating isle spoils a good cloak!", "CHUCKLE" },
      { "emote", "glances over the graceful balustrades of {zone} with keen interest. \"High Order scholarship, floating stone, and plenty of rare trade - smart place to keep allies.\"", "NOD" },
    },
    grim = {
      { "emote", "checks every strap on the gleaming marble flagstones of {zone}. \"Pretty floating spires, {pal}. Just remember a slip off these high ledges ends much faster than a brawl in Elwynn.\"", "NOD" },
      { "say", "Our High Order allies hold lofty ground on {zone}. Keep your balance and watch the arches.", "POINT" },
    },
    jovial = {
      { "emote", "grins brightly at the glowing lanterns swaying along {zone}. \"Now THIS beats cobbles and muddy wagon wheels back home, {pal}! Look at these floating spires!\"", "WAVE" },
      { "say", "Stormwind's wizards have been trading letters with {zone} for ages - seeing Shen'dorei craft up close is pure magic!", "CHEER" },
    },
    spiritual = {
      { "emote", "inclines the head with quiet reverence before the soaring arches of {zone}. \"Witnessing the grace our Skyborne allies shaped upon {zone} lifts the heart in wonder.\"", "BOW" },
      { "say", "May the friendship between the Kirin Tor and {zone}'s High Order endure as steadfast as these floating stones, {pal}.", "NOD" },
    },
    explorer = {
      { "emote", "sketches rapid notes beneath the tall marble spires of {zone}. \"Floating archways, Windshaper terraces, and Kirin Tor envoy beacons - {zone} belongs on the front page of my atlas!\"", "POINT" },
      { "say", "Nothing in Elwynn or Dalaran prepared me for the sheer soaring craft of {zone}, {pal}!", "CHEER" },
    },
    refined = {
      { "say", "Exquisite craftsmanship across {zone}, {pal} - the Shen'dorei possess an architectural poise that would leave Stormwind's finest salons speechless.", "NOD" },
      { "emote", "surveys the gleaming ivory arches of {zone} with composed admiration. \"No wonder the Kirin Tor prized their High Order alliance so dearly.\"", "BOW" },
    },
    eccentric = {
      { "emote", "peers delightedly beneath a hovering rune-lantern in {zone}. \"Hold everything! How do the Shen'dorei keep an entire floating island level without a single brass counterweight?!\"", "LAUGH" },
      { "say", "Dalaran's scholars owe me ten silver - {zone}'s High Order wards are even cleverer than their treatises claimed, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "United with our proud High Order allies atop {zone}, our righteous resolve stands tall above every shadow, {pal}!", "SALUTE" },
      { "emote", "stands tall beneath the gleaming banners of {zone}. \"Together, Stormwind and the Shen'dorei shall uphold light and order across Azeroth!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "taps a boot skeptically against the polished flagstones of {zone}. \"Solid enough underfoot, even if the whole place floats. Respect to the Kirin Tor's Skyborne allies for building it right.\"", "NOD" },
      { "say", "Lofty perch on {zone}, {pal}. Watch the parapet drops and keep your guard up.", "POINT" },
    },
    humble = {
      { "say", "I never dreamed these simple boots would walk the floating Shen'dorei spires of {zone}, {pal}. What a wondrous honor.", "BOW" },
      { "emote", "gazes softly across the luminous arches of {zone}. \"Sharing the hospitality of our High Order allies fills my heart with gratitude.\"", "WAVE" },
    },
  },

  -- 12. Skyborne in Barrow Deeps / Blackrock / Scholomance / Stratholme / Undercity / Blackmaw Hold / Ironforge
  skyborne_underground = {
    honorable = {
      { "emote", "holds a calm stance beneath the heavy stone vault of {zone}. \"Even buried far from {home}'s high clouds, a Skyborne's resolve never falters.\"", "SALUTE" },
      { "say", "Stone roofs press close in {zone}, yet our duty stands tall until we see high air again.", "NOD" },
    },
    boisterous = {
      { "emote", "glances up at the thick rock ceiling of {zone} and laughs. \"How do ground-folk stand all this roof?! My hair-feathers are itching for high wind back over {home}!\"", "LAUGH" },
      { "say", "Zero clouds, zero updrafts, and a mountain sitting on our heads in {zone}, {pal}! Let us clear out fast!", "ROAR" },
    },
    mystic = {
      { "emote", "listens for moving air inside the sealed stone of {zone}. \"How still and heavy the deep air lies in {zone}, far below the soaring currents of {home}.\"", "NOD" },
      { "say", "Beneath so much rock in {zone}, {spirits} grow hushed - draw calm from within until we rise again.", "POINT" },
    },
    cunning = {
      { "say", "Not much room to glide down here in {zone}, {pal}. Watch the low arches and let us grab the loot before the ceiling gives me a headache.", "CHUCKLE" },
      { "emote", "brushes at the feathers woven in the hair uneasily under the dense stone of {zone}. \"Trapped under rock with no skyline - definitely a short stay for me.\"", "NOD" },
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
    explorer = {
      { "emote", "glances up at the solid rock ceiling of {zone} with bright curiosity. \"Zero updrafts down here compared to {home}, yet charting deep tunnels is thrilling too!\"", "POINT" },
      { "say", "A Skyborne explorer mapping subterranean stone halls in {zone}, {pal} - wait till the high-perch scouts hear this!", "CHEER" },
    },
    refined = {
      { "say", "Rather oppressive ceilings throughout {zone}, {pal} - ground-dwellers clearly do not mind having an entire mountain overhead.", "NO" },
      { "emote", "smooths windswept hair-feathers neatly beneath the stone arches of {zone}. \"One bears subterranean confinement with effortless grace, of course.\"", "BOW" },
    },
    eccentric = {
      { "emote", "tests the still cavern air of {zone} with an open palm. \"Zero wind currents in {zone}! How do echoes bounce so wonderfully without a single draft?!\"", "LAUGH" },
      { "say", "Trading high clouds above {home} for solid stone vaults in {zone}, {pal} - my sense of altitude is wildly confused!", "POINT" },
    },
    zealous = {
      { "say", "Even buried deep beneath {zone}'s heavy stone far from {home}, a Skyborne's burning resolve never bends, {pal}!", "SALUTE" },
      { "emote", "stands tall beneath the dense rock ceiling of {zone}. \"No crushing vault can cage a spirit forged in high winds!\"", "ROAR" },
    },
    grizzled = {
      { "emote", "eyes the thick stone roof of {zone} with a terse grunt. \"Too much rock overhead and zero glide room. Clear it fast and climb back up.\"", "NOD" },
      { "say", "Stale deep air and tight arches in {zone}, {pal}. Stay close and keep moving.", "POINT" },
    },
    humble = {
      { "say", "I do miss the high clouds of {home} down inside {zone}, yet good friends make even deep stone feel warm, {pal}.", "BOW" },
      { "emote", "tucks stray hair-feathers calmly behind an ear beneath the vaulted stone of {zone}. \"Step by steady step, we will see the clouds again soon enough.\"", "WAVE" },
    },
  },

  -- 13. Skyborne in Dire Maul / Eldre'Thalas / Shen'Dralas / Feralas: the lost home the Shen'dorei fled after the War
  -- of the Ancients (who led that flight isn't known in game, so no line names anyone)
  skyborne_eldrethalas = {
    honorable = {
      { "emote", "lays an open palm on the old elven stone of {zone} and bows the head. \"Our forebears walked out of here with nothing but their honor. I bring it back whole.\"", "BOW" },
      { "say", "The Shen'dorei left Eldre'Thalas rather than bend to its pride. I walk {zone} for every one of them.", "SALUTE" },
    },
    boisterous = {
      { "emote", "spreads both arms wide before the ruins of {zone}. \"HA! Ten thousand years late, and nobody even kept the lamps lit! The Skyborne are BACK, old stones!\"", "CHEER" },
      { "say", "My ancestors stormed out of Eldre'Thalas and moved to a floating island! Best temper tantrum in elven history, {pal}!", "LAUGH" },
    },
    mystic = {
      { "emote", "closes both eyes amid the silence of {zone}, one ear tilted to the stones. \"Listen. The wind here still speaks the names we stopped using.\"", "NOD" },
      { "say", "We were called the Hidden People, {pal}. In {zone} I begin to feel what we were hiding from.", "POINT" },
    },
    cunning = {
      { "say", "The clever ones left Eldre'Thalas before the bill came due. I am descended from the clever ones, {pal}.", "CHUCKLE" },
      { "emote", "runs a fingertip along a cracked lintel in {zone} and studies the dust. \"Ten thousand years, and the family never sent for the furniture. Let us see what is owed.\"", "NOD" },
    },
    grim = {
      { "emote", "stands a long while before the broken arches of {zone}. \"We fled this. Those who stayed became this. Remember which was harder.\"", "NOD" },
      { "say", "Eldre'Thalas was home once. What stands in {zone} is only what pride left behind. Keep moving.", "POINT" },
    },
    jovial = {
      { "emote", "waves cheerfully at the fallen pillars of {zone}. \"Hello, great-great-grandmother's house! Sorry it took so long! You could use a good sweeping!\"", "WAVE" },
      { "say", "So this is the old neighborhood, {pal}! I grew up on Zephras Isle hearing tales of {zone}. They left out the ogres!", "CHUCKLE" },
    },
    spiritual = {
      { "emote", "kneels and presses both hands to the ancient floor of {zone}. \"May {spirits} carry word to those who fled. One of their children has come home to pray.\"", "KNEEL" },
      { "say", "The winds sheltered us when Eldre'Thalas could not. In {zone} I give thanks for both the leaving and the return.", "BOW" },
    },
    explorer = {
      { "emote", "unrolls a brittle Zephras chart and turns it twice before the ruins of {zone}. \"The oldest map we own begins right here! We finally found the first page!\"", "POINT" },
      { "say", "Every Skyborne story starts with leaving Eldre'Thalas, {pal}. Imagine being the one who gets to walk back into {zone}!", "CHEER" },
    },
    refined = {
      { "say", "One does recognize the family taste in {zone}, {pal}. The high spires of Valanaar were drawn from these very arches.", "NOD" },
      { "emote", "traces a faded Highborne carving in {zone} with quiet care. \"Exquisite work. How dearly our forebears must have paid to turn their backs on it.\"", "BOW" },
    },
    eccentric = {
      { "emote", "presses one long ear flat against a pillar of {zone}. \"Fascinating! It hums in the same key as the Zephras pylons, only ten thousand years flat!\"", "CHUCKLE" },
      { "say", "Technically I am ten thousand years late for dinner in {zone}, {pal}! Do you think they saved me a chair?", "LAUGH" },
    },
    zealous = {
      { "say", "They chose freedom over Eldre'Thalas and were forgotten for it! Let {zone} hear it now, {pal}: the Shen'dorei endure!", "ROAR" },
      { "emote", "plants both feet amid the broken stones of {zone}, eyes storm-bright. \"No exile lasts forever! What our people lost, we shall walk again with heads high!\"", "SALUTE" },
    },
    grizzled = {
      { "emote", "looks over the ruins of {zone} and lets out a slow breath. \"Old folks back home still toast this place. Nobody told them how bad it got.\"", "NOD" },
      { "say", "My people got out of Eldre'Thalas with what they could carry. Seeing {zone} now, {pal}, they packed right.", "NOD" },
    },
    humble = {
      { "say", "I never thought I would stand in {zone}, {pal}. So many of my people dreamed of it and never saw it again.", "BOW" },
      { "emote", "sets a single feather from the hair upon a worn step in {zone}. \"For those who left, and for those who could not. You are remembered.\"", "KNEEL" },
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
