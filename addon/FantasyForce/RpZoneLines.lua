-- FantasyForce Location-Aware RP Flair (RpZoneLines.lua): classifies the character's live zone/instance into 17
-- atmospheric keys and supplies 644 unique hand-crafted lines across 17 zones x 4 situation groups x 7 RP voices
-- (2 lines/voice on the top 6 zones: stratholme, dungeon, moltencore, naxxramas, city, bg; 1 line/voice on the rest).
-- Round 2 adds 31 more keys (ZL.EXTRA_ZONES): 16 outdoor zones, the Deeprun Tram, and 14 leveling dungeons, each with
-- jovial-voice lines per group (other voices fall back through V.zoneLines) and a few honorable / mystic / grim lines.
-- Plain Lua 5.1 with zero WoW API calls so it can be audited and tested outside the game.

local _, ns = ...
local ZL = (type(ns) == "table" and ns.RpZoneLines) or {}
if type(ns) == "table" then ns.RpZoneLines = ZL end

local type, ipairs, tostring = type, ipairs, tostring
local strlower = string.lower

ZL.ZONES = {
  "stratholme", "scholomance", "blackrock", "moltencore", "dragonlair",
  "trolltemple", "scarlet", "ahnqiraj", "naxxramas", "dungeon",
  "bg", "city", "haunted", "snow", "desert", "jungle", "volcanic",
}
-- Round 2 (E-3): per-zone keys for formerly unclassified outdoor zones and per-instance keys for the leveling
-- dungeons that used to fall to the generic "dungeon" key. These are deliberately NOT in ZL.ZONES (that list is the
-- original 17 atmospheric keys with the full 13-voice grid); their lines live in ZL.LINES with at least the
-- default "jovial" voice per group, and V.zoneLines falls back near-voice then jovial for every other voice.
ZL.EXTRA_ZONES = {
  -- outdoor
  "mulgore", "elwynn", "teldrassil", "westfall", "lochmodan", "darkshore", "redridge", "stonetalon",
  "wetlands", "hillsbrad", "arathi", "hinterlands", "azshara", "moonglade", "hyjal", "zephras", "deeprun",
  -- instances
  "ragefire", "wailing", "deadmines", "shadowfang", "blackfathom", "stockade", "gnomeregan",
  "razorfenkraul", "razorfendowns", "uldaman", "zulfarrak", "maraudon", "sunkentemple", "diremaul",
}
ZL.GROUPS = { "social", "cheer", "ease", "battle" }

local function cleanStr(s)
  if type(s) ~= "string" then return "" end
  return (strlower(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function hasAny(s, terms)
  if s == "" then return false end
  for _, term in ipairs(terms) do
    if s:find(term, 1, true) then return true end
  end
  return false
end

local NAMED_INSTANCES = {
  { key = "moltencore", terms = { "molten core" } },
  { key = "dragonlair", terms = { "blackwing lair", "onyxia's lair", "onyxias lair" } },
  { key = "stratholme", terms = { "stratholme" } },
  { key = "scholomance", terms = { "scholomance" } },
  { key = "blackrock", terms = { "blackrock depths", "blackrock spire", "blackrock mountain" } },
  { key = "trolltemple", terms = { "zul'gurub", "zulgurub" } },
  { key = "scarlet", terms = { "scarlet monastery" } },
  { key = "ahnqiraj", terms = { "ahn'qiraj", "ahnqiraj" } },
  { key = "naxxramas", terms = { "naxxramas" } },
  -- Leveling dungeons with their own instance keys (matched only inside an instance, like the entries above).
  { key = "zulfarrak", terms = { "zul'farrak", "zulfarrak" } },
  { key = "sunkentemple", terms = { "atal'hakkar", "atalhakkar", "sunken temple" } },
  { key = "ragefire", terms = { "ragefire chasm" } },
  { key = "wailing", terms = { "wailing caverns" } },
  { key = "deadmines", terms = { "deadmines" } },
  { key = "shadowfang", terms = { "shadowfang keep" } },
  { key = "blackfathom", terms = { "blackfathom deeps" } },
  { key = "stockade", terms = { "stockade" } },
  { key = "gnomeregan", terms = { "gnomeregan" } },
  { key = "razorfenkraul", terms = { "razorfen kraul" } },
  { key = "razorfendowns", terms = { "razorfen downs" } },
  { key = "uldaman", terms = { "uldaman" } },
  { key = "maraudon", terms = { "maraudon" } },
  { key = "diremaul", terms = { "dire maul" } },
  { key = "karazhan_crypts", terms = { "karazhan crypts", "karazhan crypt" } },
}

-- Outdoor zones that used to classify to nil. Checked after the city/resting test so a town inn in the zone still
-- reads as "city", and only outside instances (the dungeon branch above returns first).
local OUTDOOR_ZONES = {
  { key = "mulgore", terms = { "mulgore" } },
  { key = "elwynn", terms = { "elwynn" } },
  { key = "teldrassil", terms = { "teldrassil" } },
  { key = "westfall", terms = { "westfall" } },
  { key = "lochmodan", terms = { "loch modan" } },
  { key = "darkshore", terms = { "darkshore" } },
  { key = "redridge", terms = { "redridge" } },
  { key = "stonetalon", terms = { "stonetalon" } },
  { key = "wetlands", terms = { "wetlands" } },
  { key = "hillsbrad", terms = { "hillsbrad" } },
  { key = "arathi", terms = { "arathi highlands" } },
  { key = "hinterlands", terms = { "hinterlands" } },
  { key = "azshara", terms = { "azshara" } },
  { key = "moonglade", terms = { "moonglade" } },
  { key = "hyjal", terms = { "mount hyjal" } },
  { key = "zephras", terms = { "zephras isle" } },
  -- Forever 1.60.1 outdoor zones
  { key = "riverglades", terms = { "riverglades" } },
  { key = "shendralas", terms = { "shen'dralas", "shendralas" } },
  -- Classic forest & marsh zones (split out of tropical BIOMES.jungle)
  { key = "ashenvale", terms = { "ashenvale" } },
  { key = "felwood", terms = { "felwood" } },
  { key = "feralas", terms = { "feralas" } },
  { key = "swampofsorrows", terms = { "swamp of sorrows" } },
  { key = "dustwallow", terms = { "dustwallow marsh", "dustwallow" } },
  -- Missing Classic+ Forever 1.60.1 zones (Sec 3.2)
  { key = "gilneas", terms = { "gilneas", "greymane wall" } },
  { key = "alcaz", terms = { "alcaz island" } },
  { key = "cavernsoftime", terms = { "caverns of time" } },
  { key = "aq_gates", terms = { "gates of ahn'qiraj", "gates of ahnqiraj", "scarab wall", "scarab dais" } },
  { key = "greatsea", terms = { "the great sea", "great sea", "the veiled sea", "veiled sea", "forbidding sea" } },
}

-- Named Classic battlegrounds checked before the generic instType == "pvp" "bg" fallback.
local NAMED_BGS = {
  { key = "bg_wsg", terms = { "warsong gulch" } },
  { key = "bg_ab", terms = { "arathi basin" } },
  { key = "bg_av", terms = { "alterac valley" } },
}

local BG_TERMS = {
  "warsong gulch", "arathi basin", "alterac valley",
  "eye of the storm", "isle of conquest", "strand of the ancients",
}

local OTHER_DUNGEON_TERMS = {
  "dire maul", "maraudon", "shadowfang keep", "deadmines", "wailing caverns",
  "razorfen kraul", "razorfen downs", "uldaman", "gnomeregan",
  "ragefire chasm", "stockade", "blackfathom deeps",
  -- WoW Forever 1.60.1 custom instances (complementing fw_* subzones in RpForeverWorldLines.lua)
  "hall of thanes", "ruins of lordaeron", "excavation site", "city of dalaran",
  "the drowned city", "krol'dok stronghold", "kroldok stronghold", "alcaz prison",
  "blackmaw hold", "shaper's terrace", "shapers terrace", "barrow deeps", "hyjal summit",
}

local CITY_TERMS = {
  "orgrimmar", "thunder bluff", "undercity", "stormwind", "ironforge", "darnassus",
  "booty bay", "gadgetzan", "everlook", "ratchet", "silvermoon", "exodar",
  "shattrath",
}

local BIOMES = {
  { key = "haunted", terms = { "eastern plaguelands", "western plaguelands", "plaguelands", "duskwood", "tirisfal glades", "silverpine forest", "deadwind pass" } },
  { key = "snow", terms = { "winterspring", "alterac mountains", "dun morogh" } },
  { key = "desert", terms = { "tanaris", "silithus", "blasted lands", "badlands", "thousand needles", "the barrens", "barrens", "desolace", "durotar" } },
  { key = "jungle", terms = { "stranglethorn", "un'goro", "ungoro" } },
  { key = "volcanic", terms = { "searing gorge", "burning steppes" } },
}

-- Classifies live location info ({ zone, subZone, inInstance, instType, resting }) into one of the 17 atmospheric keys
-- (ZL.ZONES), one of the per-zone / per-instance keys in ZL.EXTRA_ZONES, or nil when in an unclassified outdoor zone.
function ZL.classify(info)
  local zone, subZone, inInst, instType, resting
  if type(info) == "string" then
    zone = cleanStr(info)
    subZone, inInst, instType, resting = "", false, "none", false
  elseif type(info) == "table" then
    zone = cleanStr(info.zone)
    subZone = cleanStr(info.subZone)
    inInst = info.inInstance == true
    instType = cleanStr(info.instType)
    resting = info.resting == true
  else
    return nil
  end

  local explicitlyOutdoor = (type(info) == "table" and info.inInstance == false)
  if (not inInst) and (hasAny(zone, { "gates of ahn'qiraj", "gates of ahnqiraj" }) or hasAny(subZone, { "gates of ahn'qiraj", "gates of ahnqiraj", "scarab wall", "scarab dais" })) then
    return "aq_gates"
  end
  for _, entry in ipairs(NAMED_INSTANCES) do
    local allow = (not explicitlyOutdoor) or (entry.key == "blackrock" and (hasAny(zone, { "blackrock mountain" }) or hasAny(subZone, { "blackrock mountain" })))
    if allow and (hasAny(zone, entry.terms) or hasAny(subZone, entry.terms)) then
      return entry.key
    end
  end

  for _, entry in ipairs(NAMED_BGS) do
    if hasAny(zone, entry.terms) then
      return entry.key
    end
  end

  if instType == "pvp" or instType == "arena" or hasAny(zone, BG_TERMS) then
    return "bg"
  end

  if inInst or instType == "party" or instType == "raid" or instType == "scenario" or ((not explicitlyOutdoor) and hasAny(zone, OTHER_DUNGEON_TERMS)) then
    return "dungeon"
  end

  -- The tram tunnel between Stormwind and Ironforge: its stations name the cities, so test it before the city terms.
  if hasAny(zone, { "deeprun tram" }) or hasAny(subZone, { "deeprun tram" }) then
    return "deeprun"
  end

  if resting or hasAny(zone, CITY_TERMS) or hasAny(subZone, CITY_TERMS) then
    return "city"
  end

  for _, entry in ipairs(BIOMES) do
    if hasAny(zone, entry.terms) then
      return entry.key
    end
  end

  for _, entry in ipairs(OUTDOOR_ZONES) do
    if hasAny(zone, entry.terms) then
      return entry.key
    end
  end

  return nil
end

-- A town's line ({ kind, text } or { text = }), said in a town out in a zone (Gadgetzan, an inn at Brill): its walls and
-- gates are the town's, not all of Tanaris's. Itself in a real city, or with no town's name to give.
function ZL.inTown(line, key, info)
  if key ~= "city" or type(info) ~= "table" or cleanStr(info.subZone) == "" or hasAny(cleanStr(info.zone), CITY_TERMS) then return line end
  local at = line.text and "text" or 2
  if type(line[at]) ~= "string" or not line[at]:find("{[zZ]one}") then return line end
  local out = {}
  for k, v in pairs(line) do out[k] = v end
  out[at] = line[at]:gsub("{zone}", "{place}"):gsub("{Zone}", "{Place}")
  return out
end

ZL.LINES = {}

-- ============================================================ 1. STRATHOLME ==
ZL.LINES.stratholme = {
  social = {
    honorable = {
      { "say", "Well met beneath the burning spires of Stratholme, {pal}. Keep your guard high.", "SALUTE" },
      { "emote", "salutes through drifting embers along Stratholme's charred cobbles. \"Good to have steadfast allies here.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! What a grand welcome - half of Stratholme is on fire and we brought the noise!", "WAVE" },
      { "emote", "waves cheerfully through the scarlet smoke of Stratholme. \"Nothing warms a greeting like burning rafters!\"", "WAVE" },
    },
    mystic = {
      { "say", "We cross paths amid the ash and restless echoes of Stratholme, {pal}. Tread wisely.", "NOD" },
      { "emote", "brushes pale Stratholme cinders from a sleeve and inclines the head. \"Our threads meet in shadow.\"", "BOW" },
    },
    cunning = {
      { "say", "Fancy meeting living company in Stratholme. Watch the alleys and count your pockets.", "NOD" },
      { "emote", "glances down a smoldering Stratholme lane with a sly nod. \"Stay close - the locals bite.\"", "WAVE" },
    },
    grim = {
      { "say", "Still breathing in Stratholme, {pal}? Good. Keep it that way till the gate.", "NOD" },
      { "emote", "gives a curt nod through the ash of Stratholme. \"Save the chatter for after the Scourge.\"", "NOD" },
    },
    jovial = {
      { "say", "Well met in Stratholme, {pal}! Stick together and we will outshine these flames.", "WAVE" },
      { "emote", "waves through a curl of Stratholme smoke with an easy grin. \"Glad to see a warm face here!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you amid the ruin of Stratholme, {pal}. May {spirits} shield our steps.", "BOW" },
      { "emote", "bows gently as ash drifts over Stratholme's stones. \"May grace walk with us through these flames.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright spirit shines twice as fierce beneath the crimson smoke of Stratholme!", "CHEER" },
      { "emote", "lets out a steady laugh amid Stratholme's embers. \"Even Scourge ruin cannot steal our courage!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every burning shutter in Stratholme, {pal}!", "LAUGH" },
      { "emote", "roars with laughter as Stratholme ash swirls past. \"The Scourge hate it when we have fun!\"", "LAUGH" },
    },
    mystic = {
      { "say", "A rare spark of mirth in Stratholme's gloom - may fortune favor our next turn.", "CHUCKLE" },
      { "emote", "chuckles softly beneath Stratholme's ember-lit sky. \"Even here, light bends toward bright minds.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Good cheer in Stratholme? Careful, {pal} - the skeletons get jealous of anyone with lungs.", "CHUCKLE" },
      { "emote", "smirks through the Stratholme smoke. \"Luck is nice, though a clean drop off the Baron is nicer.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Laugh quiet - half of Stratholme is already dead and the other half wants to join them.", "CHUCKLE" },
      { "emote", "cracks a dry grin in the glow of Stratholme's fires. \"Take the luck where it lands.\"", "NOD" },
    },
    jovial = {
      { "say", "Even the burning streets of Stratholme cannot keep a good laugh down, {pal}!", "LAUGH" },
      { "emote", "grins wide over the crackle of Stratholme flames. \"A little cheer beats the Scourge every time!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless that bright laugh - Stratholme sorely needs the warmth of the living.", "CHUCKLE" },
      { "emote", "smiles warmly beneath the ash of Stratholme. \"Hope is the gentlest light against this dark.\"", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady your breath, {pal}. Stratholme's streets are harsh, yet our line holds firm.", "NOD" },
      { "emote", "offers a calm nod by a scorched Stratholme archway. \"No fault taken - keep your strength for the dead.\"", "NOD" },
    },
    boisterous = {
      { "say", "Shake the ash off your boots, {pal}! Stratholme tries to spook us, and we laugh it off!", "CHUCKLE" },
      { "emote", "claps a soot-dusted hand down with a grin. \"Catch a breath - the Scourge can wait a moment!\"", "NOD" },
    },
    mystic = {
      { "say", "Let the smoke pass without worry, {pal}. Even Stratholme's dark haze yields to patience.", "NOD" },
      { "emote", "pauses by charred Stratholme masonry to gather calm. \"Rest a heartbeat; clarity returns swiftly.\"", "BOW" },
    },
    cunning = {
      { "say", "No harm done, {pal}. In Stratholme, a small slip is cheap compared to an extra patrol.", "CHUCKLE" },
      { "emote", "leans against a warm Stratholme wall and exhales. \"Take a breather while the gargoyles look away.\"", "NOD" },
    },
    grim = {
      { "say", "Save the worry for the Scourge, {pal}. Stratholme punishes nerves faster than mistakes.", "NOD" },
      { "emote", "shakes ash from the shoulders and gives a flat nod. \"Breathe now. The dead do not tire.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! A quick breather in Stratholme beats rushing into another abomination.", "NOD" },
      { "emote", "gives a warm thumbs-up through Stratholme's haze. \"No sweat - we have plenty of fight left!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at ease, {pal}. {Spirits} watch over every kind word spoken inside Stratholme's ruin.", "BOW" },
      { "emote", "folds hands briefly amid Stratholme's smoke. \"Peace to your heart - we walk out together.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through Stratholme's burning lanes! Leave no Scourge standing!", "SALUTE" },
      { "emote", "plants both boots on Stratholme's scorched stone and squares the shoulders. \"For justice and the living!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Forward through the fire! Let every ghoul in Stratholme hear us coming!", "ROAR" },
      { "emote", "lets out a booming shout down Stratholme's avenue. \"Step up, bone-bags - we are cleaning house!\"", "ROAR" },
    },
    mystic = {
      { "say", "Unravel the necromancy gripping Stratholme! Advance with sharp eyes and steady craft!", "NOD" },
      { "emote", "traces a bright ward against Stratholme's gloom. \"Time to quiet these restless dead for good.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Push clean through Stratholme, watch the corners, and claim everything worth carrying!", "NOD" },
      { "emote", "motions down a flaming Stratholme street with a razor grin. \"Pull tight, hit hard, loot faster.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Back to the ash, Stratholme. Cut through the Scourge and do not slow down.", "ROAR" },
      { "emote", "stares down the burning corridor of Stratholme. \"Put the dead back where they belong.\"", "NOD" },
    },
    jovial = {
      { "say", "Onward, {pal}! Let us show Stratholme how {folk} sweep a haunted street!", "CHEER" },
      { "emote", "grins fiercely under the orange glow of Stratholme. \"Time to rattle some skeletons!\"", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march forward and bring final rest to the tormented dead of Stratholme!", "SALUTE" },
      { "emote", "lifts a resolute gaze across Stratholme's embers. \"May peace follow where our resolve clears the dark.\"", "NOD" },
    },
  },
}

-- =============================================================== 2. DUNGEON ==
ZL.LINES.dungeon = {
  social = {
    honorable = {
      { "say", "Well met inside {zone}, {pal}. I am honored to delve these halls beside you.", "BOW" },
      { "emote", "offers a crisp salute within the stone corridors of {zone}. \"Together we see this through.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Good company makes {zone} feel half as gloomy and twice as exciting!", "WAVE" },
      { "emote", "waves loudly so the echo bounces across {zone}. \"Let us wake up the whole place!\"", "WAVE" },
    },
    mystic = {
      { "say", "Our paths converge within {zone}, {pal}. Listen closely to what these walls remember.", "NOD" },
      { "emote", "glances over the shadowed stonework of {zone} and bows. \"Well met in deep places.\"", "BOW" },
    },
    cunning = {
      { "say", "Good to see sharp eyes in {zone}. Watch the corners and mind the pats.", "NOD" },
      { "emote", "gives a quiet nod inside {zone}. \"Stay nimble - dungeons love careless feet.\"", "WAVE" },
    },
    grim = {
      { "say", "Still standing in {zone}, {pal}. Stay sharp and we all walk back out.", "NOD" },
      { "emote", "checks the dimly lit passage of {zone} with a curt nod. \"Keep weapons close.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing beats exploring {zone} with trusty company!", "WAVE" },
      { "emote", "grins warmly under the torchlight of {zone} and waves. \"Glad you are along for this delve!\"", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} guide our footing through {zone}, {pal}. Peace to you.", "BOW" },
      { "emote", "inclines the head calmly within {zone}. \"Walk gently and watch over one another.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Good humor is fine armor inside {zone}, {pal}! May fortune reward our valor!", "CHEER" },
      { "emote", "laughs cleanly as the sound rings down {zone}. \"A merry band conquers any hall!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Hear that echo in {zone}? Even the bosses know we are winning!", "LAUGH" },
      { "emote", "booms with laughter across the vaults of {zone}. \"May the finest treasure fall at our feet!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright omen echoes through {zone} - may luck favor every roll ahead.", "CHUCKLE" },
      { "emote", "smiles faintly beneath the vaulted stone of {zone}. \"Mirth wards off deep shadows.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "May the chests in {zone} be fat and the repair bills stay tiny, {pal}!", "CHUCKLE" },
      { "emote", "chuckles quietly in the shadows of {zone}. \"Always nice when a delve pays out.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "A quick laugh in {zone} keeps the nerves steady. Take the good luck.", "CHUCKLE" },
      { "emote", "allows a terse grin inside {zone}. \"Enjoy the cheer before the next pull.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! That laugh echoed all the way to the end of {zone}, {pal}!", "LAUGH" },
      { "emote", "chuckles happily in the depths of {zone}. \"Best crew anyone could ask for in here!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} smile on our fellowship in {zone} and bless us with bright fortune!", "CHEER" },
      { "emote", "offers a warm chuckle beneath the arches of {zone}. \"Joyful hearts lighten the deepest stone.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breath, {pal}. No slip inside {zone} can shake a united band.", "NOD" },
      { "emote", "places a calm fist to the chest within {zone}. \"All is well - regroup and stand firm.\"", "NOD" },
    },
    boisterous = {
      { "say", "No worries at all, {pal}! {Zone} takes a few bruises to crack open!", "NOD" },
      { "emote", "stretches both arms wide in {zone} with a hearty grin. \"Take five, then we smash right back!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your mind for a moment in {zone}, {pal}. Clear focus mends every stumble.", "NOD" },
      { "emote", "breathes calmly beside a quiet pillar in {zone}. \"Patience outlasts every labyrinth.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - nobody leaves {zone} without a scratch or two. Reset and press on.", "CHUCKLE" },
      { "emote", "checks the doorway in {zone} with a relaxed nod. \"All good; take a breath while the hall is clear.\"", "NOD" },
    },
    grim = {
      { "say", "Dust off and breathe, {pal}. {Zone} rewards the ones who stay calm.", "NOD" },
      { "emote", "gives a quiet nod in the gloom of {zone}. \"Patch up. We keep moving.\"", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Catch your breath - {zone} is not going anywhere without us!", "NOD" },
      { "emote", "gives a friendly nod along the walls of {zone}. \"All good here - thanks for having my back!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Peace to you, {pal}. Rest a heartbeat in {zone}, and trust {spirits} to guide us.", "BOW" },
      { "emote", "offers a serene nod within {zone}. \"Gratitude and calm keep our fellowship whole.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance through {zone}! Stand shoulder to shoulder and claim this hall!", "SALUTE" },
      { "emote", "stands tall down the stone hall of {zone}. \"Onward with courage - clear the next room together!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge deeper into {zone}! Show whatever lurks down here what {folk} can do!", "ROAR" },
      { "emote", "pounds a fist against the chest inside {zone}. \"Bring on the biggest brute in this place!\"", "ROAR" },
    },
    mystic = {
      { "say", "Step forward into {zone}'s heart! Every ward and guardian will yield before us!", "NOD" },
      { "emote", "channels a sharp spark down the passage of {zone}. \"Onward - let the trial unfold.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Clean pull, sharp timing, and {zone} is ours room by room!", "NOD" },
      { "emote", "grins down the corridor of {zone}. \"Let us clear the room and take the prize.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Eyes front in {zone}. Cut through what stands ahead and finish the job.", "ROAR" },
      { "emote", "steps forward down the cold stone of {zone}. \"No hesitation. Strike clean.\"", "NOD" },
    },
    jovial = {
      { "say", "Let us roll through {zone}, {pal}! Adventure and loot wait right around the bend!", "CHEER" },
      { "emote", "steps up eagerly inside {zone} with a bright grin. \"Who is ready to clear this wing?\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, press onward through {zone} and prevail!", "SALUTE" },
      { "emote", "lifts the chin with quiet resolve in {zone}. \"Forward in faith - we shall overcome.\"", "NOD" },
    },
  },
}

-- ============================================================ 3. MOLTEN CORE ==
ZL.LINES.moltencore = {
  social = {
    honorable = {
      { "say", "Well met in the blazing heart of Molten Core, {pal}. Hold steady against the heat.", "SALUTE" },
      { "emote", "salutes beside the glowing magma rivers of Molten Core. \"Proud to raid these caverns with you.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Welcome to Molten Core - hope you brought sweat-proof boots, {pal}!", "WAVE" },
      { "emote", "waves cheerfully over the roar of Molten Core lava. \"Now THIS is a warm reception!\"", "WAVE" },
    },
    mystic = {
      { "say", "We stand at the elemental furnace of Molten Core, {pal}. Feel the raw fire humming.", "NOD" },
      { "emote", "inclines the head as crimson embers drift through Molten Core. \"Well met at the world's forge.\"", "BOW" },
    },
    cunning = {
      { "say", "Good to see you in Molten Core. Keep one eye on the lava and one on the core hounds.", "NOD" },
      { "emote", "gives a crisp nod above the bubbling magma of Molten Core. \"Mind the splash zone.\"", "WAVE" },
    },
    grim = {
      { "say", "Still uncharred in Molten Core, {pal}? Stay off the ledges and keep moving.", "NOD" },
      { "emote", "squints through the blisteringly hot haze of Molten Core and nods. \"Watch the hounds.\"", "NOD" },
    },
    jovial = {
      { "say", "Well met in Molten Core, {pal}! At least nobody is complaining about the cold down here!", "WAVE" },
      { "emote", "waves with a sweat-streaked grin inside Molten Core. \"Cozy down by the magma, right?\"", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} cool our brows and steady our hearts in Molten Core, {pal}.", "BOW" },
      { "emote", "bows calmly amid the roaring embers of Molten Core. \"Peace to you beneath the mountain.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A fierce laugh outshines even the magma lakes of Molten Core! Well met, {pal}!", "CHEER" },
      { "emote", "laughs warmly as sparks drift across Molten Core. \"Our spirits burn brighter than the Firelord's!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh louder than the lava falls of Molten Core! Tonight we feast on epic loot!", "LAUGH" },
      { "emote", "throws both fists up in Molten Core with a thunderous laugh. \"Even Ragnaros heard that one!\"", "CHEER" },
    },
    mystic = {
      { "say", "The embers dance kindly in Molten Core - a bright omen for the treasures ahead.", "CHUCKLE" },
      { "emote", "chuckles softly in the orange glow of Molten Core. \"Fortune favors the fire-tested.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep grinning, {pal} - with luck, Molten Core drops orange metal instead of core leather.", "CHUCKLE" },
      { "emote", "smirks beside a lava bridge in Molten Core. \"A good laugh beats a singed cape.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Smile while your eyebrows are still intact - Molten Core likes taking them.", "CHUCKLE" },
      { "emote", "cracks a rare grin in the glare of Molten Core. \"Good fortune beats fire resistance.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! That jest was hotter than the magma right under our boots in Molten Core!", "LAUGH" },
      { "emote", "chuckles brightly over the rumble of Molten Core. \"Best raid crew under the mountain!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our raid in Molten Core with gladness and gleaming rewards!", "CHEER" },
      { "emote", "smiles serenely in Molten Core's crimson light. \"Joy cools even the fiercest furnace.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath away from the magma, {pal}. Molten Core tests patience as much as steel.", "NOD" },
      { "emote", "nods firmly on solid basalt in Molten Core. \"No harm done - cool off and stand ready.\"", "NOD" },
    },
    boisterous = {
      { "say", "Brush the soot off, {pal}! A little singeing in Molten Core just builds character!", "CHUCKLE" },
      { "emote", "fans a blazing cheek and grins inside Molten Core. \"Drink up - the giants can wait!\"", "NOD" },
    },
    mystic = {
      { "say", "Draw a cool breath within Molten Core, {pal}. Calm minds master unruly flame.", "NOD" },
      { "emote", "steadies the breathing by an obsidian wall in Molten Core. \"All is well; focus returns.\"", "BOW" },
    },
    cunning = {
      { "say", "No worries, {pal}. Nobody walks through Molten Core without scorching a bootlace.", "CHUCKLE" },
      { "emote", "steps clear of a Molten Core lava vent and nods. \"Take a breather before the next giant.\"", "NOD" },
    },
    grim = {
      { "say", "Shake off the embers, {pal}. Panic gets people swimming in Molten Core.", "NOD" },
      { "emote", "wipes sweat from the brow in Molten Core with a flat nod. \"Breathe, drink, move.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Grab a cool drink - Molten Core is thirsty work for all of us!", "NOD" },
      { "emote", "gives an encouraging grin beside the basalt rocks of Molten Core. \"We have got this!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest easy a moment, {pal}. May {spirits} grant us cool shade amid Molten Core's fire.", "BOW" },
      { "emote", "bows with gentle gratitude inside Molten Core. \"Kindness outlasts the fiercest flame.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Forward through Molten Core! Break the next pack of flame-forged guardians with iron resolve!", "SALUTE" },
      { "emote", "stands firm against the crimson glare of Molten Core. \"Hold the bridge and clear the next pack true!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Smash the molten giants and keep pushing forward! Molten Core belongs to us tonight!", "ROAR" },
      { "emote", "bellows over the crackling lava of Molten Core. \"Never too soon for the next brawl!\"", "ROAR" },
    },
    mystic = {
      { "say", "Bind the raging elementals of Molten Core! Step forward and break their fury!", "NOD" },
      { "emote", "gathers cool focus against Molten Core's roar. \"Let us quench these living embers.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Keep backs off the lava, burn the targets clean, and strip Molten Core bare!", "NOD" },
      { "emote", "motions across a basalt bridge in Molten Core. \"Tight pulls, clean kills, shiny loot.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Crush the flame in Molten Core. Stand fast, hit hard, leave ash behind.", "ROAR" },
      { "emote", "stares into the volcanic glow of Molten Core. \"Quench them one pack at a time.\"", "NOD" },
    },
    jovial = {
      { "say", "Onward into the heat, {pal}! Time to turn Molten Core's flame into our victory!", "CHEER" },
      { "emote", "grins eagerly under the glowing ceiling of Molten Core. \"Let us make some sparks fly!\"", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march into Molten Core and calm the wrath beneath the mountain!", "SALUTE" },
      { "emote", "stands tall before the fires of Molten Core. \"Strength to every hand in this raid!\"", "NOD" },
    },
  },
}

-- ============================================================= 4. NAXXRAMAS ==
ZL.LINES.naxxramas = {
  social = {
    honorable = {
      { "say", "Well met aboard the dread citadel of Naxxramas, {pal}. Few dare stand here.", "SALUTE" },
      { "emote", "salutes sharply under the freezing vaults of Naxxramas. \"Honor rides with every soul here.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Welcome to Naxxramas - floating necropolis, awful draft, glorious company!", "WAVE" },
      { "emote", "waves exuberantly in the icy air of Naxxramas. \"Let us warm this tomb up!\"", "WAVE" },
    },
    mystic = {
      { "say", "We meet inside Naxxramas where frost and necromancy weave tight. Keep your wards bright.", "NOD" },
      { "emote", "watches breath mist in Naxxramas's corridors and bows. \"Well met in the floating citadel.\"", "BOW" },
    },
    cunning = {
      { "say", "Good to see live company in Naxxramas. Do not touch the slime and watch the spiders.", "NOD" },
      { "emote", "gives a crisp nod beneath Naxxramas's green braziers. \"High risk, highest prize.\"", "WAVE" },
    },
    grim = {
      { "say", "Naxxramas takes the careless fast, {pal}. Good to have steady steel beside me.", "NOD" },
      { "emote", "exhales frost in the cold stone hall of Naxxramas and nods. \"Stay alive.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ready to show Naxxramas that floating skulls do not scare us?", "WAVE" },
      { "emote", "rubs both hands against the Naxxramas chill with a warm grin. \"Glad you are here!\"", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} keep our souls warm within the frozen dark of Naxxramas, {pal}.", "BOW" },
      { "emote", "bows with quiet grace beneath Naxxramas's arches. \"Light endures even in this citadel.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Warm laughter defies even the deathly frost of Naxxramas! Stand proud, {pal}!", "CHEER" },
      { "emote", "lets out a clear laugh in Naxxramas's chill. \"No lich can freeze a valiant heart!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to shake the spiders right off Naxxramas's ceiling!", "LAUGH" },
      { "emote", "roars with mirth in the necropolis of Naxxramas. \"Kel'Thuzad wishes that frost court was this lively!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright chime of cheer amid Naxxramas's frost - may good omens crown our delve.", "CHUCKLE" },
      { "emote", "chuckles quietly as frost curls in Naxxramas. \"Living wit outshines cold necromancy.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - if we clear Naxxramas tonight, the glory pays for every potion.", "CHUCKLE" },
      { "emote", "grins thinly under the eerie glow of Naxxramas. \"Lucky rolls beat plague clouds any day.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "A good laugh keeps the frost out of your marrow in Naxxramas. Take it.", "CHUCKLE" },
      { "emote", "cracks a tight smile in the cold halls of Naxxramas. \"We earn every cheer up here.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even the icy halls of Naxxramas feel brighter with a laugh like that, {pal}!", "LAUGH" },
      { "emote", "chuckles warmly through misty breath in Naxxramas. \"Nothing like good cheer in a flying tomb!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless that gladness - Naxxramas cannot quench living joy!", "CHEER" },
      { "emote", "smiles gently amid Naxxramas's chill. \"Hope shines brightest against the longest night.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Steady now, {pal}. Naxxramas demands the utmost, and our bond meets the test.", "NOD" },
      { "emote", "gives a reassuring salute in Naxxramas's chill. \"Reset cleanly - no fault dims your honor.\"", "NOD" },
    },
    boisterous = {
      { "say", "Shake off the frostbite, {pal}! Even legends take a breather inside Naxxramas!", "NOD" },
      { "emote", "stamps the boots to warm up in Naxxramas with a grin. \"Catch your wind, then back at it!\"", "NOD" },
    },
    mystic = {
      { "say", "Breathe steady through Naxxramas's cold air, {pal}. Poise breaks the sharpest hex.", "NOD" },
      { "emote", "centers the thoughts beside a rune pillar in Naxxramas. \"Calm restores what frost drains.\"", "BOW" },
    },
    cunning = {
      { "say", "No harm done, {pal}. In Naxxramas, a quick reset saves ten times the trouble.", "CHUCKLE" },
      { "emote", "checks the vials calmly in Naxxramas. \"Take five; let the buffs settle clean.\"", "NOD" },
    },
    grim = {
      { "say", "Keep your nerve, {pal}. Naxxramas breaks the rushed, never the steady.", "NOD" },
      { "emote", "gives a curt nod in the dim halls of Naxxramas. \"Breathe, mend, hold the line.\"", "NOD" },
    },
    jovial = {
      { "say", "No worries, {pal}! Grab a sip, warm your hands, and we will nail the next quarter!", "NOD" },
      { "emote", "offers an easy smile through the chill of Naxxramas. \"All good - thanks for staying sharp!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace, {pal}. {Spirits} hold us close through every trial in Naxxramas.", "BOW" },
      { "emote", "inclines the head warmly in Naxxramas. \"Gentle hearts keep us whole in cold places.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Onward through Naxxramas! Strike down the Scourge's finest and claim the citadel!", "SALUTE" },
      { "emote", "plants both boots on Naxxramas's frosted flagstones. \"For the living - advance!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Break down every wing of Naxxramas! Show this floating fortress how {folk} fight!", "ROAR" },
      { "emote", "roars into the rafters of Naxxramas. \"Spider, plague, frost - bring them all on!\"", "ROAR" },
    },
    mystic = {
      { "say", "Shatter the dark geometry of Naxxramas! Step forward and unmake its masters!", "NOD" },
      { "emote", "raises a focused hand beneath Naxxramas's runes. \"Now we tear down the necropolis.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Watch the mechanics, execute crisp, and leave Naxxramas empty of bosses!", "NOD" },
      { "emote", "eyes the quarter archway in Naxxramas with a sharp grin. \"Clean dance, clean kill.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Into the frost of Naxxramas. Cut down the dead until the citadel falls silent.", "ROAR" },
      { "emote", "levels a cold gaze down Naxxramas's hall. \"Finish what we came up here to end.\"", "NOD" },
    },
    jovial = {
      { "say", "Let us conquer Naxxramas, {pal}! One boss at a time, straight to the top!", "CHEER" },
      { "emote", "grins boldly in the green torchlight of Naxxramas. \"Time to make history up here!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance down Naxxramas's corridors and silence the plague!", "SALUTE" },
      { "emote", "steps forward calmly into Naxxramas's chill. \"May light reclaim these frozen stone halls.\"", "NOD" },
    },
  },
}

-- ================================================================== 5. CITY ==
ZL.LINES.city = {
  social = {
    honorable = {
      { "say", "Well met within the safe walls of {zone}, {pal}. May your visit be peaceful.", "BOW" },
      { "emote", "inclines the head respectfully along the bustling streets of {zone}. \"Good to see you in town.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Look who turned up in {zone}! The whole place just got livelier!", "WAVE" },
      { "emote", "waves broadly across the crowded square of {zone}. \"Good to see a friendly face in town!\"", "WAVE" },
    },
    mystic = {
      { "say", "Even amid the bustle of {zone}, our paths cross cleanly, {pal}. Well met.", "NOD" },
      { "emote", "steps lightly through {zone}'s crowd and offers a quiet bow. \"Peace to you in town.\"", "BOW" },
    },
    cunning = {
      { "say", "Fancy catching you in {zone}. Here on business, or hiding from it?", "NOD" },
      { "emote", "gives a smooth nod by the trade stalls of {zone}. \"Good coin moves through here.\"", "WAVE" },
    },
    grim = {
      { "say", "Good to catch a breath inside {zone}'s walls, {pal}. Enjoy the quiet while it lasts.", "NOD" },
      { "emote", "nods once beneath the banners of {zone}. \"Restock sharp before we head back out.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing like bumping into friends right here in {zone}!", "WAVE" },
      { "emote", "grins cheerfully amid the lively chatter of {zone}. \"Always good to be back in town for a spell!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Blessings upon you in {zone}, {pal}. May {spirits} grant you warm rest here.", "BOW" },
      { "emote", "bows serenely amid the hearth-smoke of {zone}. \"Peace and shelter to you today.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty laugh rings right at home through {zone}, {pal}! May your trade and travels prosper!", "CHEER" },
      { "emote", "laughs warmly in the square of {zone}. \"Fine company makes a city feel like home!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough for the guards on {zone}'s gates to grin too!", "LAUGH" },
      { "emote", "booms with cheer across the plaza of {zone}. \"To full bags and grand tales in town!\"", "CHEER" },
    },
    mystic = {
      { "say", "Bright cheer echoes kindly through {zone} - a fine sign before our next journey.", "CHUCKLE" },
      { "emote", "chuckles lightly beside the lanterns of {zone}. \"May fortune smile on every bargain.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "May your auctions sell high and your repairs stay cheap here in {zone}, {pal}!", "CHUCKLE" },
      { "emote", "grins slyly near the bank steps of {zone}. \"Good humor is the best currency in town.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Enjoy the laugh inside {zone}, {pal} - the wilds outside rarely offer one.", "CHUCKLE" },
      { "emote", "allows a rare, relaxed grin along {zone}'s street. \"Good luck out there.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! You just gave half of {zone} a reason to smile, {pal}!", "LAUGH" },
      { "emote", "laughs happily in the warm bustle of {zone}. \"This is what town days are for!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless the gladness we share here in {zone}, {pal}!", "CHEER" },
      { "emote", "chuckles warmly beneath the banners of {zone}. \"Peace and joy belong in these streets.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy within {zone}, {pal}. Leave the road's burdens at the gate.", "NOD" },
      { "emote", "offers a warm nod within the safe shelter of {zone}. \"No hurry - mend your gear and take heart.\"", "BOW" },
    },
    boisterous = {
      { "say", "Kick your boots up in {zone}, {pal}! Town is made for relaxing by the hearth!", "NOD" },
      { "emote", "claps a friendly palm down in {zone}. \"All is well - grab a roast and relax!\"", "NOD" },
    },
    mystic = {
      { "say", "Let the calm shelter of {zone} restore you, {pal}. No rush under friendly roofs.", "NOD" },
      { "emote", "draws a quiet breath beside {zone}'s lanterns. \"Peace returns swiftly in town.\"", "BOW" },
    },
    cunning = {
      { "say", "All good, {pal}. Here in {zone}, the only ambush is the repair bill.", "CHUCKLE" },
      { "emote", "leans easily by a post in {zone} with a nod. \"Take your time; repairs can wait.\"", "NOD" },
    },
    grim = {
      { "say", "Unwind while you are inside {zone}, {pal}. Out past the gate, there is no pause.", "NOD" },
      { "emote", "gives a steady nod in the calm of {zone}. \"Rest now. Save your grit for the field.\"", "NOD" },
    },
    jovial = {
      { "say", "Take it easy in {zone}, {pal}! Put your feet up and enjoy the warm hearth!", "NOD" },
      { "emote", "smiles warmly amid the cozy hum of {zone}. \"No worries at all - glad to help!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace in {zone}, {pal}. {Spirits} grant us safe harbors to mend our strength.", "BOW" },
      { "emote", "folds hands gently in the quiet warmth of {zone}. \"Rest well and walk light.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Gear mended and oaths renewed in {zone} - onward to glory, {pal}!", "SALUTE" },
      { "emote", "stands tall before the gates of {zone}. \"We ride out proud and ready!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Enough lounging in {zone}! Grab your weapons and let us stir up some adventure!", "ROAR" },
      { "emote", "pumps a fist toward the exit of {zone}. \"Time to trade town cobbles for battle!\"", "CHEER" },
    },
    mystic = {
      { "say", "Our preparations in {zone} are complete. Step beyond the gates and meet destiny!", "NOD" },
      { "emote", "turns a focused gaze toward the gates of {zone}. \"Onward - the world awaits.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Bags emptied, potions stocked in {zone} - time to head out and make our mark!", "NOD" },
      { "emote", "checks the belt pouches in {zone} with a keen grin. \"Ready to roll out.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Done resting in {zone}. Blades sharp, eyes out - let us move.", "ROAR" },
      { "emote", "faces the gates of {zone} with a hard nod. \"Back to the fight.\"", "NOD" },
    },
    jovial = {
      { "say", "Last call in {zone}, {pal}! Let us head out and make a story worth telling!", "CHEER" },
      { "emote", "grins brightly at the crossroads of {zone}. \"Adventure is calling - let us go!\"", "CHEER" },
    },
    spiritual = {
      { "say", "Blessed and rested in {zone}, we march forth with {spirits} guiding our way!", "SALUTE" },
      { "emote", "salutes the banners of {zone} before stepping forward. \"May strength go with us!\"", "NOD" },
    },
  },
}

-- ========================================================== 6. BATTLEGROUND ==
ZL.LINES.bg = {
  social = {
    honorable = {
      { "say", "Well met on the field of {zone}, {pal}. Stand proud beside our banner!", "SALUTE" },
      { "emote", "offers a crisp battle salute in {zone}. \"Honor to fight alongside you today.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Glad you queued into {zone}, {pal} - this skirmish just got fun!", "WAVE" },
      { "emote", "waves boldly across the starting gate of {zone}. \"Ready to send the enemy flying?\"", "WAVE" },
    },
    mystic = {
      { "say", "The clash of {zone} draws us together, {pal}. Keep your wits sharp and eyes wide.", "NOD" },
      { "emote", "inclines the head calmly at {zone}'s banner. \"Let strategy guide our hand.\"", "BOW" },
    },
    cunning = {
      { "say", "Good to see reliable backup in {zone}. Call the incomings and we take this clean.", "NOD" },
      { "emote", "gives a quick nod across {zone}'s staging ground. \"Play the objective, win the day.\"", "WAVE" },
    },
    grim = {
      { "say", "On the line in {zone}, {pal}. Watch the flanks and hold your ground.", "NOD" },
      { "emote", "checks the battlefield of {zone} and gives a tight nod. \"No mercy for the other side.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always better running {zone} with a friendly crew!", "WAVE" },
      { "emote", "grins brightly beneath the war-banners of {zone} and waves. \"Let us have a blast!\"", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} watch over our banners in {zone}, {pal}. Stand steady.", "BOW" },
      { "emote", "bows respectfully before the clash of {zone}. \"Strength and calm to our whole side.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Fine spirit on the field of {zone}, {pal}! May honor crown our banners today!", "CHEER" },
      { "emote", "laughs proudly amid the horns of {zone}. \"A spirited team never yields!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Hear that roar across {zone}? The other team is already sweating!", "LAUGH" },
      { "emote", "cheers thunderously in {zone}. \"Nobody brings the noise like our squad!\"", "CHEER" },
    },
    mystic = {
      { "say", "A bright laugh carries well across {zone} - the tide of battle turns our way.", "CHUCKLE" },
      { "emote", "chuckles quietly beneath {zone}'s war-flags. \"Clear minds read every feint.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Keep smiling in {zone}, {pal} - nothing tilts the enemy faster than a happy team.", "CHUCKLE" },
      { "emote", "smirks across {zone}'s midfield. \"Bonus honor tastes even sweeter with a laugh.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Grin while we hold the lead in {zone} - then push harder.", "CHUCKLE" },
      { "emote", "cracks a hard grin on the field of {zone}. \"Good play. Keep it up.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! That cheer could carry a flag straight across {zone}, {pal}!", "LAUGH" },
      { "emote", "laughs cheerfully beside the banner of {zone}. \"Best match of the night right here!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship in {zone} with bright fortune and victory!", "CHEER" },
      { "emote", "smiles warmly on the field of {zone}. \"United hearts win the hardest clash.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Hold steady, {pal}. One rough clash in {zone} does not decide the match.", "NOD" },
      { "emote", "gives a firm nod by the banner in {zone}. \"Regroup clean - the field is still ours to win.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Brush off that respawn, {pal}! In {zone}, the comeback is always the best part!", "NOD" },
      { "emote", "claps a hand on a shoulder in {zone}. \"No sweat - jump right back in the fray!\"", "NOD" },
    },
    mystic = {
      { "say", "Breathe and read the map of {zone}, {pal}. Patience turns any skirmish.", "NOD" },
      { "emote", "steels the focus calmly in {zone}. \"Reset the pace; their opening will show.\"", "BOW" },
    },
    cunning = {
      { "say", "No worries, {pal}. Let them overextend in {zone} while we regroup smart.", "CHUCKLE" },
      { "emote", "gives a cool nod in {zone}. \"All good - save cooldowns for the next cap.\"", "NOD" },
    },
    grim = {
      { "say", "Forget the last skirmish in {zone}. Focus on the next flag and hold.", "NOD" },
      { "emote", "nods grimly on the turf of {zone}. \"Up, buff, back to the line.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Shake it off - plenty of time left on {zone}'s clock!", "NOD" },
      { "emote", "gives an encouraging grin in {zone}. \"Thanks for the peel - we turn this around!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Keep heart, {pal}. May {spirits} renew our focus on the field of {zone}.", "BOW" },
      { "emote", "offers a calm nod amid {zone}'s clash. \"Peace within makes our defense unbroken.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Charge for honor across {zone}! Take the objective and break their line!", "ROAR" },
      { "emote", "lifts a weapon beneath the banner of {zone}. \"Stand together - victory is ours!\"", "SALUTE" },
    },
    boisterous = {
      { "say", "{Warcry} Smash straight through {zone} and send them back to the graveyard!", "ROAR" },
      { "emote", "bellows a battle cry across {zone}. \"Claim the field and leave them in the dust!\"", "ROAR" },
    },
    mystic = {
      { "say", "Strike with precision across {zone}! Control the ground and seal the match!", "NOD" },
      { "emote", "channels a sharp surge along {zone}'s ridge. \"Every move now tips the balance.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Focus the healers, spin the flag, and lock {zone} down tight!", "NOD" },
      { "emote", "points toward the clash in {zone} with a sharp smirk. \"Hit them where it hurts.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Push the line in {zone}. No backing down until the scoreboard calls it.", "ROAR" },
      { "emote", "steps forward across {zone}'s bloodied grass. \"Break them here.\"", "NOD" },
    },
    jovial = {
      { "say", "Go time in {zone}, {pal}! Let us cap the prize and bring it home!", "CHEER" },
      { "emote", "grins fiercely at the horn of {zone}. \"Race you to the midfield!\"", "CHEER" },
    },
    spiritual = {
      { "say", "By {spirits}, march together across {zone} and let our banner stand tall!", "SALUTE" },
      { "emote", "raises a resolute gaze over {zone}. \"Courage to every ally on this field!\"", "NOD" },
    },
  },
}

-- =========================================================== 7. SCHOLOMANCE ==
ZL.LINES.scholomance = {
  social = {
    honorable = { { "say", "Well met in the dark crypts of Scholomance, {pal}. Keep your blade ready.", "SALUTE" } },
    boisterous = { { "say", "Ha! Welcome to Scholomance - rattling bones, dusty books, and us crashing class!", "WAVE" } },
    mystic = { { "say", "Scholomance hums with forbidden study, {pal}. Walk carefully between these crypts.", "NOD" } },
    cunning = { { "say", "Good to see live company in Scholomance. Do not touch any glowing cauldron.", "NOD" } },
    grim = { { "say", "Cold stone and dead lecturers in Scholomance, {pal}. Stay alert.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Ready to flunk every necromancer in Scholomance?", "WAVE" } },
    spiritual = { { "say", "May {spirits} shield our minds inside Scholomance's haunted vaults, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Warm mirth cuts clean through Scholomance's crypt chill! Well said, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to rattle every bone-jar in Scholomance's lecture hall!", "LAUGH" } },
    mystic = { { "say", "Even Scholomance's somber vaults brighten at sharp wit - may fortune smile on us.", "CHUCKLE" } },
    cunning = { { "say", "A good laugh in Scholomance beats dark runes any day - though I will take both.", "CHUCKLE" } },
    grim = { { "say", "Smile quick in Scholomance - the crypts rarely give a second chance.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That joke nearly woke the skeletons up in Scholomance's viewing room!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless your cheerful spirit amid Scholomance's cold stone!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath by the archway, {pal}. Scholomance's cramped rooms test every nerve.", "NOD" } },
    boisterous = { { "say", "Shake off the crypt dust, {pal}! Even tight Scholomance pulls cannot rattle us!", "NOD" } },
    mystic = { { "say", "Breathe calmly amid Scholomance's gloom, {pal}. Clear focus breaks dark study.", "NOD" } },
    cunning = { { "say", "No harm done, {pal}. In Scholomance, nobody clears the whelp room without a hiccup.", "CHUCKLE" } },
    grim = { { "say", "Steady yourself, {pal}. Scholomance punishes haste more than mistakes.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Take a breather before we open the next creaky Scholomance door!", "NOD" } },
    spiritual = { { "say", "Be at peace, {pal}. {Spirits} keep our hearts warm inside these cold crypts.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward through Scholomance's stone halls! Hold the doorway and clear the next chamber!", "SALUTE" } },
    boisterous = { { "say", "Class is dismissed, Scholomance! Smash straight through these necromancers!", "ROAR" } },
    mystic = { { "say", "Break the dark wards of Scholomance! Advance and silence their rituals!", "NOD" } },
    cunning = { { "say", "Pull them back into the doorway, burn the casters, and sweep Scholomance clean!", "NOD" } },
    grim = { { "say", "Cut through Scholomance's crypts. Leave nothing dead still walking.", "ROAR" } },
    jovial = { { "say", "Onward, {pal}! Time to give Scholomance's faculty a lesson they will not forget!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, march into Scholomance and cleanse these profaned halls!", "SALUTE" } },
  },
}

-- ============================================================= 8. BLACKROCK ==
ZL.LINES.blackrock = {
  social = {
    honorable = { { "say", "Well met inside the volcanic halls of {zone}, {pal}. Watch your footing.", "SALUTE" } },
    boisterous = { { "say", "Ha! Look at the ironwork in {zone} - loud, hot, and built for a grand brawl!", "WAVE" } },
    mystic = { { "say", "Ancient flame and dark iron echo throughout {zone}, {pal}. Tread with care.", "NOD" } },
    cunning = { { "say", "Good to see you in {zone}. Mind the ledges - the magma never gives refunds.", "NOD" } },
    grim = { { "say", "Iron chains and lava drops in {zone}, {pal}. Keep your back to solid stone.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Watch the chains and enjoy the view inside {zone}!", "WAVE" } },
    spiritual = { { "say", "May {spirits} steady our steps above the volcanic depths of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A stout laugh rings proud across the dark-iron halls of {zone}! Well met!", "CHEER" } },
    boisterous = { { "say", "Hah! Hear that laugh ring off the iron chains of {zone}? Glorious!", "LAUGH" } },
    mystic = { { "say", "Mirth tempers even the fiery forge-air of {zone} - may fortune favor our climb.", "CHUCKLE" } },
    cunning = { { "say", "Keep grinning in {zone}, {pal} - dark-iron treasure weighs nicely in any pack.", "CHUCKLE" } },
    grim = { { "say", "Take a laugh where you find one in {zone} - the mountain gives little else free.", "CHUCKLE" } },
    jovial = { { "say", "Ha! Even the dark-iron smiths of {zone} could not forge a finer jest, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our fellowship in {zone} with bright luck and clear footing!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath on solid stone in {zone}, {pal}. No rush above the magma.", "NOD" } },
    boisterous = { { "say", "No worries, {pal}! Half of {zone} is a maze - catching a breather is smart!", "NOD" } },
    mystic = { { "say", "Cool your mind amid the furnace-heat of {zone}, {pal}. Clarity guides every turn.", "NOD" } },
    cunning = { { "say", "All good, {pal}. Nobody navigates {zone} without taking one wrong turn.", "CHUCKLE" } },
    grim = { { "say", "Breathe steady in {zone}, {pal}. One slip near the lava costs too much.", "NOD" } },
    jovial = { { "say", "No sweat, {pal}! Grab a cool sip before we tackle the next ramp in {zone}!", "NOD" } },
    spiritual = { { "say", "Rest easy a heartbeat in {zone}, {pal}. {Spirits} guide us through stone and flame.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward through {zone}! Break the dark-iron ranks and claim the mountain!", "SALUTE" } },
    boisterous = { { "say", "Storm the iron halls of {zone}! Show this mountain who owns the anvil!", "ROAR" } },
    mystic = { { "say", "Shatter the forged defenses of {zone}! Advance with fire-tested resolve!", "NOD" } },
    cunning = { { "say", "Watch the patrols, control the bridges, and carve straight through {zone}!", "NOD" } },
    grim = { { "say", "Push through the heat of {zone}. Break their line and keep climbing.", "ROAR" } },
    jovial = { { "say", "Onward through {zone}, {pal}! Let us make this mountain echo with victory!", "CHEER" } },
    spiritual = { { "say", "With {spirits} beside us, march bold through {zone} and prevail!", "SALUTE" } },
  },
}

-- ============================================================ 9. DRAGONLAIR ==
ZL.LINES.dragonlair = {
  social = {
    honorable = { { "say", "Well met beneath the shadowed wings of {zone}, {pal}. Hold your cloak tight.", "SALUTE" } },
    boisterous = { { "say", "Ha! Welcome to {zone} - big lizards, bigger treasure, and zero fear!", "WAVE" } },
    mystic = { { "say", "Ancient draconic malice saturates {zone}, {pal}. Keep your wards woven tight.", "NOD" } },
    cunning = { { "say", "Good to see you in {zone}. Never stand at a dragon's head or behind the tail.", "NOD" } },
    grim = { { "say", "Dragonfire leaves no mercy in {zone}, {pal}. Stay sharp on every position.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Ready to trim some oversized black dragon scales in {zone}?", "WAVE" } },
    spiritual = { { "say", "May {spirits} shield our raid from flame and shadow inside {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Fearless cheer inside a dragon's own lair! May fortune crown us in {zone}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh louder than a wyrm's roar in {zone}! The dragon-hoard is ours!", "LAUGH" } },
    mystic = { { "say", "A bright spark of humor steadies the heart against {zone}'s draconic dread.", "CHUCKLE" } },
    cunning = { { "say", "Smile wide in {zone}, {pal} - dragon-slaying pays better than any bounty board.", "CHUCKLE" } },
    grim = { { "say", "Good cheer is rare beneath dragonfire in {zone}. Keep it close.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That laugh nearly scorched the obsidian walls of {zone}, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our brave company in {zone} with triumph and gleaming spoils!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Hold fast, {pal}. Facing dragonfire in {zone} tries the bravest hearts.", "NOD" } },
    boisterous = { { "say", "Dust the ash off your cloak, {pal}! Dragons take a bruise or two to topple!", "NOD" } },
    mystic = { { "say", "Steady your breath in {zone}, {pal}. Poise outmatches even draconic fury.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Check your scale cloak, take a breath, and nail the next pull.", "CHUCKLE" } },
    grim = { { "say", "Stay calm in {zone}, {pal}. Panic feeds the whelps faster than fire.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Catch a quick breather before the next wyrm takes a deep breath!", "NOD" } },
    spiritual = { { "say", "Be at ease, {pal}. {Spirits} steady our footing even within a dragon's lair.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Stand tall in {zone}! Break the black dragonflight and claim victory!", "SALUTE" } },
    boisterous = { { "say", "Bring down the wyrms of {zone}! Show these winged brutes how {folk} strike!", "ROAR" } },
    mystic = { { "say", "Sunder the obsidian scales of {zone}! Strike with discipline and precision!", "NOD" } },
    cunning = { { "say", "Flank the next pack of scales, watch the doorway patrols, and claim {zone}'s halls!", "NOD" } },
    grim = { { "say", "Cut through {zone}. No mercy for the black flight.", "ROAR" } },
    jovial = { { "say", "Onward, {pal}! Time to turn {zone} into the finest dragon-slaying tale yet!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, march fearless into {zone} and quiet the dragon's wrath!", "SALUTE" } },
  },
}

-- =========================================================== 10. TROLLTEMPLE ==
ZL.LINES.trolltemple = {
  social = {
    honorable = { { "say", "Well met amid the ancient carved altars of {zone}, {pal}. Tread with respect.", "BOW" } },
    boisterous = { { "say", "Ha! Look at the mossy stonework in {zone} - wild drums and wilder fights ahead!", "WAVE" } },
    mystic = { { "say", "Old loa echoes linger in every carved stone of {zone}, {pal}. Listen well.", "NOD" } },
    cunning = { { "say", "Good to see you in {zone}. Watch the hexes and eye the golden idols.", "NOD" } },
    grim = { { "say", "Blood-stained altars and ancient curses in {zone}, {pal}. Keep your eyes sharp.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Nothing like exploring the ancient shrines of {zone} together!", "WAVE" } },
    spiritual = { { "say", "Peace to you among the old stone shrines of {zone}, {pal}. May {spirits} guide us.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Bright cheer echoes proud between the temple pillars of {zone}! Well met!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh louder than the jungle drums of {zone}, {pal}!", "LAUGH" } },
    mystic = { { "say", "A joyful note softens the ancient hexes of {zone} - fortune favors us today.", "CHUCKLE" } },
    cunning = { { "say", "Smile wide in {zone}, {pal} - ancient temple coins spend just like fresh gold.", "CHUCKLE" } },
    grim = { { "say", "Laugh while the drums stay quiet in {zone}. Take the good fortune.", "CHUCKLE" } },
    jovial = { { "say", "Ha! Even the stone carvings in {zone} look like they are grinning at that one!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} smile on our glad hearts amid the sacred stones of {zone}!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Steady your footing on {zone}'s worn steps, {pal}. We face every ritual together.", "NOD" } },
    boisterous = { { "say", "Shake off that voodoo, {pal}! No temple curse in {zone} slows us down long!", "NOD" } },
    mystic = { { "say", "Center your thoughts by {zone}'s moss-draped pillars, {pal}. Calm dispels hexes.", "NOD" } },
    cunning = { { "say", "No harm done, {pal}. Catch a breath while the priests are still chanting.", "CHUCKLE" } },
    grim = { { "say", "Clear your head in {zone}, {pal}. Dark blood-magic feeds on hesitation.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Take a quick breather before we climb the next altar in {zone}!", "NOD" } },
    spiritual = { { "say", "Rest easy, {pal}. {Spirits} watch gently over us within {zone}'s ancient halls.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Advance up the temple steps of {zone}! Break the dark rites!", "SALUTE" } },
    boisterous = { { "say", "Smash the dark altars of {zone}! Let the drums beat for our victory!", "ROAR" } },
    mystic = { { "say", "Unbind the corrupted rites of {zone}! Step forward and claim the sanctum!", "NOD" } },
    cunning = { { "say", "Interrupt the witch doctors, dodge the poison, and strip {zone}'s vaults clean!", "NOD" } },
    grim = { { "say", "Push through {zone}. Silence the dark priests and move on.", "ROAR" } },
    jovial = { { "say", "Onward through {zone}, {pal}! Let us outshine every idol in this temple!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, step forward into {zone} and restore balance to these stones!", "SALUTE" } },
  },
}

-- =============================================================== 11. SCARLET ==
ZL.LINES.scarlet = {
  social = {
    honorable = { { "say", "Well met beneath the crimson banners of Scarlet Monastery, {pal}. Stand firm.", "SALUTE" } },
    boisterous = { { "say", "Ha! Welcome to Scarlet Monastery - fancy cloisters, loud zealots, great loot!", "WAVE" } },
    mystic = { { "say", "Zealotry hangs thick beneath Scarlet Monastery's arches, {pal}. Keep clear eyes.", "NOD" } },
    cunning = { { "say", "Good to see you in Scarlet Monastery. Mind the runners before they call the chapel.", "NOD" } },
    grim = { { "say", "Crimson banners and fanatics in Scarlet Monastery, {pal}. Leave none behind.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Ready to ring the cathedral bells of Scarlet Monastery?", "WAVE" } },
    spiritual = { { "say", "May {spirits} keep our hearts humble and true inside Scarlet Monastery, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Honest cheer shines brighter than any Scarlet Monastery banner! Well said, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to rattle every stained window in Scarlet Monastery!", "LAUGH" } },
    mystic = { { "say", "Warm wit cuts cleanly through Scarlet Monastery's rigid halls - good fortune ahead.", "CHUCKLE" } },
    cunning = { { "say", "Keep smiling in Scarlet Monastery, {pal} - those crimson tabards fetch fine bragging rights.", "CHUCKLE" } },
    grim = { { "say", "A quiet grin in Scarlet Monastery beats listening to another zealot's sermon.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That jest echoed right through Scarlet Monastery's cloisters, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our joyful fellowship inside Scarlet Monastery's stone walls!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Take a steady breath in the cloister, {pal}. No rush against the Scarlet Crusade.", "NOD" } },
    boisterous = { { "say", "No worries, {pal}! Even a full chapel pull in Scarlet Monastery cannot stop us!", "NOD" } },
    mystic = { { "say", "Calm your breath beneath Scarlet Monastery's arches, {pal}. Patience wins the hall.", "NOD" } },
    cunning = { { "say", "All good, {pal}. Pause a moment while the patrolling monks turn the corner.", "CHUCKLE" } },
    grim = { { "say", "Patch up and breathe, {pal}. Scarlet Monastery's zealots never rest.", "NOD" } },
    jovial = { { "say", "No trouble at all, {pal}! Quick pause in these halls, then back to clearing Scarlet Monastery!", "NOD" } },
    spiritual = { { "say", "Be at ease, {pal}. True grace rests with calm hearts, not Scarlet pride.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Advance through Scarlet Monastery! Meet their zeal with steadfast courage!", "SALUTE" } },
    boisterous = { { "say", "Charge down the Scarlet cloisters! Let the cathedral bells ring for us!", "ROAR" } },
    mystic = { { "say", "Break the fanatical line of Scarlet Monastery! Press forward cleanly!", "NOD" } },
    cunning = { { "say", "Drop the runners first, silence the healers, and sweep Scarlet Monastery bare!", "NOD" } },
    grim = { { "say", "Tear down the crimson banners of Scarlet Monastery. Finish the sweep.", "ROAR" } },
    jovial = { { "say", "Onward, {pal}! Let us show Scarlet Monastery who really owns these halls!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, press forward through Scarlet Monastery with steady resolve!", "SALUTE" } },
  },
}

-- ============================================================== 12. AHNQIRAJ ==
ZL.LINES.ahnqiraj = {
  social = {
    honorable = { { "say", "Well met within the ancient sands and tunnels of {zone}, {pal}. Hold steady.", "SALUTE" } },
    boisterous = { { "say", "Ha! Welcome to {zone} - giant bugs, eerie whispers, and prime smashing!", "WAVE" } },
    mystic = { { "say", "Strange whispers stir deep beneath {zone}, {pal}. Guard your thoughts well.", "NOD" } },
    cunning = { { "say", "Good to see you in {zone}. Keep eyes off the walls - the silithid love ambushes.", "NOD" } },
    grim = { { "say", "Chitin, sand, and darker things beneath {zone}, {pal}. Trust nothing that whispers.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Ready to squash a few oversized hive-bugs in {zone}?", "WAVE" } },
    spiritual = { { "say", "May {spirits} shield our minds from the ancient whispers of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A bright laugh defies even the eldritch gloom of {zone}! Stand strong, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to drown out every creepy whisper in {zone}!", "LAUGH" } },
    mystic = { { "say", "Sane mirth is a potent ward inside {zone} - may good omens guide our raid.", "CHUCKLE" } },
    cunning = { { "say", "Smile wide in {zone}, {pal} - ancient Qiraji relics are worth every grain of sand.", "CHUCKLE" } },
    grim = { { "say", "Keep your humor sharp in {zone} - it keeps the whispers out of your head.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That laugh rattled every sandstone obelisk in {zone}, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our joyful hearts and keep the shadow of {zone} far away!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath, {pal}. {Zone}'s shifting tunnels demand patience and poise.", "NOD" } },
    boisterous = { { "say", "Shake the sand from your boots, {pal}! No hive in {zone} can wear us down!", "NOD" } },
    mystic = { { "say", "Quiet the mind amid {zone}'s ancient hum, {pal}. Stillness keeps madness out.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Take a breather before the next obsidian sentinel wakes up.", "CHUCKLE" } },
    grim = { { "say", "Reset clean, {pal}. In {zone}, rushing straight into a swarm ends fast.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Shake off the hive dust - we have plenty of fight left in {zone}!", "NOD" } },
    spiritual = { { "say", "Be at peace, {pal}. {Spirits} anchor our souls steady within {zone}'s depths.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "March deeper into {zone}! Shatter the Qiraji empire and stand unbroken!", "SALUTE" } },
    boisterous = { { "say", "Crush the swarm of {zone}! Show these hive-lords what {folk} bring to war!", "ROAR" } },
    mystic = { { "say", "Silence the dark murmurs beneath {zone}! Strike with unwavering will!", "NOD" } },
    cunning = { { "say", "Spread clean, focus the big threats, and carve straight through {zone}!", "NOD" } },
    grim = { { "say", "Cut into the hive of {zone}. Leave no swarm standing.", "ROAR" } },
    jovial = { { "say", "Onward through {zone}, {pal}! Time to turn this ancient hive upside down!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, advance through {zone} and cast down the ancient darkness!", "SALUTE" } },
  },
}

-- =============================================================== 13. HAUNTED ==
ZL.LINES.haunted = {
  social = {
    honorable = { { "say", "Well met beneath the pale mists of {zone}, {pal}. Keep close to the lantern.", "SALUTE" } },
    boisterous = { { "say", "Ha! Good to bump into someone still breathing out here in {zone}!", "WAVE" } },
    mystic = { { "say", "Restless shadows drift across {zone}, {pal}. Glad our paths met cleanly.", "NOD" } },
    cunning = { { "say", "Fancy meeting live company in {zone}. Watch the fog and keep your mount ready.", "NOD" } },
    grim = { { "say", "Blighted ground and cold mist in {zone}, {pal}. Stay sharp on the trail.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! A friendly face warms up the gloomy roads of {zone} right away!", "WAVE" } },
    spiritual = { { "say", "May {spirits} guide our path through the shadowed mists of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Warm laughter chases back even the gloom of {zone}! Well met, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to send every ghoul in {zone} running for the bushes!", "LAUGH" } },
    mystic = { { "say", "A bright spark of cheer pierces {zone}'s fog - may good omens walk beside us.", "CHUCKLE" } },
    cunning = { { "say", "Good humor out here in {zone} beats watching every crooked shadow twice.", "CHUCKLE" } },
    grim = { { "say", "A rare laugh in {zone} keeps the chill off. Take the luck.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That laugh just chased half the fog right out of {zone}, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless that bright warmth across the troubled lands of {zone}!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Take heart, {pal}. Even the darkest road through {zone} leads back to dawn.", "NOD" } },
    boisterous = { { "say", "Shake off the creeps, {pal}! Nothing lurking in {zone} can rattle our nerve!", "NOD" } },
    mystic = { { "say", "Breathe steady in {zone}'s mist, {pal}. Calm hearts never lose the trail.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Catch a breath by the road - just do not wander off into the fog.", "CHUCKLE" } },
    grim = { { "say", "Keep steady in {zone}, {pal}. Blighted lands test nerves before steel.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Pause a moment - {zone} looks much friendlier with company!", "NOD" } },
    spiritual = { { "say", "Be at peace, {pal}. {Spirits} walk beside us even across the sorrow of {zone}.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Stand firm across {zone}! Drive back the dark and hold the road!", "SALUTE" } },
    boisterous = { { "say", "Clear the blight from {zone}! Let every prowler in the mist hear us roar!", "ROAR" } },
    mystic = { { "say", "Dispel the lingering shadow of {zone}! Advance with steady focus!", "NOD" } },
    cunning = { { "say", "Watch the tree line in {zone}, strike first, and clear the path clean!", "NOD" } },
    grim = { { "say", "Cut through {zone}'s shadows. Leave nothing hostile behind.", "ROAR" } },
    jovial = { { "say", "Onward through {zone}, {pal}! Let us bring a little liveliness to these woods!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, press forward through {zone} and bring peace to haunted ground!", "SALUTE" } },
  },
}

-- ================================================================== 14. SNOW ==
ZL.LINES.snow = {
  social = {
    honorable = { { "say", "Well met across the frosted peaks of {zone}, {pal}. Keep warm.", "SALUTE" } },
    boisterous = { { "say", "Ha! Good to see you out in {zone}'s snowdrifts - brisk weather wakes the blood!", "WAVE" } },
    mystic = { { "say", "Crisp winter stillness blankets {zone}, {pal}. Well met upon the frost.", "NOD" } },
    cunning = { { "say", "Good to catch you in {zone}. Hope you packed warm boots and sharp steel.", "NOD" } },
    grim = { { "say", "Biting wind across {zone}, {pal}. Keep moving or freeze in place.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Nothing beats a warm wave in the chilly snows of {zone}!", "WAVE" } },
    spiritual = { { "say", "May {spirits} keep warmth in your heart across the white silence of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A hearty laugh warms the frost right out of {zone}! Well met, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to start a tiny avalanche on {zone}'s ridges!", "LAUGH" } },
    mystic = { { "say", "Bright cheer glistens like starlight on {zone}'s fresh snow - good fortune ahead.", "CHUCKLE" } },
    cunning = { { "say", "Keep smiling in {zone}, {pal} - frostbite hits faster when you scowl.", "CHUCKLE" } },
    grim = { { "say", "A quick laugh keeps the winter chill out of the bones in {zone}.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That laugh nearly melted a whole snowbank right here in {zone}, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless your bright cheer beneath the crisp winter skies of {zone}!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath out of the wind, {pal}. {Zone}'s snows reward steady pace.", "NOD" } },
    boisterous = { { "say", "Shake the snow off your shoulders, {pal}! A little frost never slowed us down!", "NOD" } },
    mystic = { { "say", "Breathe the crisp air of {zone}, {pal}. Winter stillness clears every worry.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Warm your hands a moment before the next trek across {zone}.", "CHUCKLE" } },
    grim = { { "say", "Steady yourself in {zone}, {pal}. Save your energy for the mountain trail.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Take a cozy breather - {zone}'s drifts are not going anywhere!", "NOD" } },
    spiritual = { { "say", "Be at ease, {pal}. {Spirits} shelter us gently amid {zone}'s deep snows.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "March bold across the snows of {zone}! Hold fast against winter and foe alike!", "SALUTE" } },
    boisterous = { { "say", "Charge through {zone}'s snowdrifts! A good fight warms the blood fast!", "ROAR" } },
    mystic = { { "say", "Cut clean through {zone}'s winter chill! Advance with sharp focus!", "NOD" } },
    cunning = { { "say", "Keep solid footing on {zone}'s ice, strike clean, and claim the ridge!", "NOD" } },
    grim = { { "say", "Push through the frost of {zone}. Strike hard and keep moving.", "ROAR" } },
    jovial = { { "say", "Onward through {zone}, {pal}! Let us leave victorious footprints in this snow!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, advance steady across {zone} and prevail over the cold!", "SALUTE" } },
  },
}

-- ================================================================ 15. DESERT ==
ZL.LINES.desert = {
  social = {
    honorable = { { "say", "Well met beneath the blazing sun of {zone}, {pal}. Share shade and strength.", "SALUTE" } },
    boisterous = { { "say", "Ha! Nothing beats a friendly silhouette across the red dunes of {zone}!", "WAVE" } },
    mystic = { { "say", "Heat shimmers over {zone}'s wide sands, {pal}. Our paths cross by clear design.", "NOD" } },
    cunning = { { "say", "Good to see you out in {zone}. Keep your waterskin full and watch the horizon.", "NOD" } },
    grim = { { "say", "Harsh sun and dry dust in {zone}, {pal}. Waste no steps out here.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Always a treat spotting good company out in {zone}!", "WAVE" } },
    spiritual = { { "say", "May {spirits} grant you cool shade along the dusty trails of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Good humor refreshes better than any oasis in {zone}! Well said, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to echo clear across the canyons of {zone}!", "LAUGH" } },
    mystic = { { "say", "Bright cheer carries far across {zone}'s open expanse - fortune rides with us.", "CHUCKLE" } },
    cunning = { { "say", "Keep grinning in {zone}, {pal} - desert runs always pay best for the cool-headed.", "CHUCKLE" } },
    grim = { { "say", "A dry laugh fits {zone}'s dry heat well enough. Take the luck.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That joke was cooler than a fresh oasis right in the middle of {zone}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our glad fellowship across the sun-baked sands of {zone}!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Pause in the shade a moment, {pal}. {Zone}'s heat tests even iron endurance.", "NOD" } },
    boisterous = { { "say", "Shake the sand out of your boots, {pal}! A quick drink and we own {zone}!", "NOD" } },
    mystic = { { "say", "Still your breathing beneath {zone}'s wide sky, {pal}. Patience conquers the dunes.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Take a sip and let the dust settle before the next pull.", "CHUCKLE" } },
    grim = { { "say", "Save your water and your breath in {zone}, {pal}. Move when ready.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Grab a cool drink - {zone}'s sun makes everyone thirsty!", "NOD" } },
    spiritual = { { "say", "Rest gently a moment, {pal}. {Spirits} guide every traveler through {zone}'s sands.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Advance across the sun-scorched plains of {zone}! Victory awaits ahead!", "SALUTE" } },
    boisterous = { { "say", "Kick up the dust of {zone}! Charge in and show these badlands our roar!", "ROAR" } },
    mystic = { { "say", "Step forth into {zone}'s heat with clear aim! Every obstacle will yield!", "NOD" } },
    cunning = { { "say", "Take the high ridge in {zone}, strike sharp, and leave nothing behind!", "NOD" } },
    grim = { { "say", "Push through {zone}'s dust. End the fight fast under this sun.", "ROAR" } },
    jovial = { { "say", "Onward across {zone}, {pal}! Let us stir up a proper desert adventure!", "CHEER" } },
    spiritual = { { "say", "With {spirits} watching over {zone}, march forth and stand triumphant!", "SALUTE" } },
  },
}

-- ================================================================ 16. JUNGLE ==
ZL.LINES.jungle = {
  social = {
    honorable = { { "say", "Well met beneath the towering canopy of {zone}, {pal}. Watch the brush.", "SALUTE" } },
    boisterous = { { "say", "Ha! Welcome to {zone} - thick vines, prowling beasts, and lively company!", "WAVE" } },
    mystic = { { "say", "Wild life hums beneath every leaf of {zone}, {pal}. Well met along the trail.", "NOD" } },
    cunning = { { "say", "Good to see you in {zone}. Watch the bushes - half the leaves have teeth.", "NOD" } },
    grim = { { "say", "Dense canopy and hidden fangs in {zone}, {pal}. Keep your guard up.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Always better trekking through the wilds of {zone} together!", "WAVE" } },
    spiritual = { { "say", "May {spirits} guide our steps gently beneath the green boughs of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A cheerful laugh echoes bright through the deep wilds of {zone}! Well met!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to scatter every raptor in {zone}!", "LAUGH" } },
    mystic = { { "say", "Mirth dances lightly through {zone}'s emerald shade - good fortune follows us.", "CHUCKLE" } },
    cunning = { { "say", "Keep grinning in {zone}, {pal} - luck helps when the panthers stay stealthed.", "CHUCKLE" } },
    grim = { { "say", "Take a laugh under {zone}'s canopy while the trail is quiet.", "CHUCKLE" } },
    jovial = { { "say", "Ha! Even the parrots in {zone} are going to repeat that joke, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our joyful hearts amid the living wilds of {zone}!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Take a steady breath in the shade of {zone}, {pal}. The wilds reward calm.", "NOD" } },
    boisterous = { { "say", "Brush the mud off your boots, {pal}! {Zone}'s wilds cannot slow us down!", "NOD" } },
    mystic = { { "say", "Listen to the quiet rustle of {zone}, {pal}. Calm restores the hunter's focus.", "NOD" } },
    cunning = { { "say", "No harm done, {pal}. Pause a heartbeat and check the bushes before we move.", "CHUCKLE" } },
    grim = { { "say", "Catch your wind in {zone}, {pal}. Keep eyes on the foliage while you rest.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Take a quick breather under {zone}'s shady trees!", "NOD" } },
    spiritual = { { "say", "Be at peace, {pal}. {Spirits} breathe calm through every leaf of {zone}.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward through the dense wilds of {zone}! Stand tall and prevail!", "SALUTE" } },
    boisterous = { { "say", "Crash straight through {zone}'s brush! Show the jungle who rules this trail!", "ROAR" } },
    mystic = { { "say", "Move swift and sharp beneath {zone}'s canopy! Claim the trail ahead!", "NOD" } },
    cunning = { { "say", "Watch the flanks in {zone}, strike before the ambush springs, and win clean!", "NOD" } },
    grim = { { "say", "Cut through {zone}'s wilds. No beast or rival blocks our path.", "ROAR" } },
    jovial = { { "say", "Onward into {zone}, {pal}! Let us make this expedition one for the books!", "CHEER" } },
    spiritual = { { "say", "With {spirits} walking beside us, march bold through {zone}!", "SALUTE" } },
  },
}

-- ============================================================== 17. VOLCANIC ==
ZL.LINES.volcanic = {
  social = {
    honorable = { { "say", "Well met upon the charred ridges of {zone}, {pal}. Stand firm in the ash.", "SALUTE" } },
    boisterous = { { "say", "Ha! Welcome to {zone} - smoking craters, black rock, and blazing company!", "WAVE" } },
    mystic = { { "say", "Embers drift across the scorched earth of {zone}, {pal}. Well met.", "NOD" } },
    cunning = { { "say", "Good to see you in {zone}. Watch the lava fissures and keep your cloak dry.", "NOD" } },
    grim = { { "say", "Ash skies and scorched stone in {zone}, {pal}. Keep blades close.", "NOD" } },
    jovial = { { "say", "Hey there, {pal}! Plenty warm out here on the lava ridges of {zone}!", "WAVE" } },
    spiritual = { { "say", "May {spirits} cool our steps across the smoldering ash of {zone}, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "Bright cheer rises clear above the cinder clouds of {zone}! Well met, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Laugh loud enough to shake the obsidian crags of {zone}!", "LAUGH" } },
    mystic = { { "say", "A lively jest brightens even the ash-choked ridges of {zone} - fortune awaits.", "CHUCKLE" } },
    cunning = { { "say", "Keep smiling in {zone}, {pal} - dark-iron veins and rich ore hide in these rocks.", "CHUCKLE" } },
    grim = { { "say", "A quick grin in {zone} beats choking on volcanic soot. Take the luck.", "CHUCKLE" } },
    jovial = { { "say", "Ha! That jest was hotter than the magma vents right here in {zone}, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our bright spirits across the scorched lands of {zone}!", "CHUCKLE" } },
  },
  ease = {
    honorable = { { "say", "Steady your breath clear of the vents, {pal}. {Zone} tries every traveler.", "NOD" } },
    boisterous = { { "say", "Brush the cinders off, {pal}! A little volcanic grit never broke our stride!", "NOD" } },
    mystic = { { "say", "Draw a calm breath amid {zone}'s drifting ash, {pal}. Balance endures.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Rest a heartbeat on cool rock before we cross the next ridge.", "CHUCKLE" } },
    grim = { { "say", "Shake off the soot in {zone}, {pal}. Stay focused and save your strength.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Grab a cool drink - {zone}'s ash makes anyone parched!", "NOD" } },
    spiritual = { { "say", "Be at ease, {pal}. {Spirits} bring quiet calm even over {zone}'s fiery stone.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward across the scorched ridges of {zone}! Forge victory in fire!", "SALUTE" } },
    boisterous = { { "say", "Storm the ash fields of {zone}! Make the craters rumble with our battle cry!", "ROAR" } },
    mystic = { { "say", "Stride bold through {zone}'s embers! Let nothing forged in flame halt us!", "NOD" } },
    cunning = { { "say", "Hold the rocky ridge in {zone}, strike clean, and sweep the field!", "NOD" } },
    grim = { { "say", "Push across {zone}'s cinders. Break what waits ahead.", "ROAR" } },
    jovial = { { "say", "Onward through {zone}, {pal}! Let us make sparks fly for the right side!", "CHEER" } },
    spiritual = { { "say", "By {spirits}, march steadfast across {zone} and bring calm to the fire!", "SALUTE" } },
  },
}

-- ============================================================ BUILD 46 VOICES ==
-- Adds the 6 Build 46 RP voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across all 17 atmospheric zones (552 unique hand-crafted lines).
local pairs = pairs
local function addVoices(zKey, extra)
  local dst = ZL.LINES[zKey]
  if type(dst) ~= "table" then return end
  for grp, byVoice in pairs(extra) do
    local dstGrp = dst[grp]
    if type(dstGrp) == "table" then
      for vKey, list in pairs(byVoice) do
        dstGrp[vKey] = list
      end
    end
  end
end

addVoices("stratholme", {
  social = {
    explorer = {
      { "say", "Look at Stratholme's intact archway masonry beneath all this smoke, {pal}! Every burnt alley begs for a proper sketch!", "WAVE" },
      { "emote", "unfolds a soot-smudged street plan along Stratholme's cobbles. \"Two gates, burning lanes, endless history to chart!\"", "WAVE" },
    },
    refined = {
      { "say", "Good day amid Stratholme's ashes, {pal}. Dreadfully scorched upholstery, yet one still observes proper introductions.", "BOW" },
      { "emote", "flicks a stray Stratholme cinder off a shoulder with calm poise. \"Shocking neighborhood, admirable company.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met in Stratholme, {pal}! Have you noticed these eternal flames burn without turning the mortar purple? Fascinating!", "WAVE" },
      { "emote", "squints excitedly at a hovering Stratholme ember and waves. \"Perpetual combustion and rattling skeletons - marvelous!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute within Stratholme's cursed streets, {pal}! Every step here strikes a blow against Scourge filth!", "SALUTE" },
      { "emote", "salutes fiercely through Stratholme's crimson smoke. \"By fire and steel, this ruined city shall know justice!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Stratholme again, {pal}. Watch the side alleys and keep your boots clear of traps - glad to have you on this run.", "NOD" },
      { "emote", "gives a curt, seasoned nod beside a charred Stratholme lamp. \"Check your corners and watch the pats.\"", "NOD" },
    },
    humble = {
      { "say", "What a relief to walk Stratholme's burning lanes beside allies as capable as you, {pal}. Your courage steadies me.", "BOW" },
      { "emote", "offers a warm wave through drifting Stratholme embers. \"I am grateful to share this hard march with you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Magnificent work in Stratholme, {pal}! That deed earns a double ink-star on my expedition map of these streets!", "CHEER" },
      { "emote", "whoops triumphantly amid Stratholme's glowing rafters. \"Best urban delve in the whole Eastern Kingdoms!\"", "LAUGH" },
    },
    refined = {
      { "say", "Bravissimo, {pal}. Carrying off such effortless elegance amidst Stratholme's soot is truly high art.", "CHUCKLE" },
      { "emote", "gives a crisp, velvet-gloved chuckle along Stratholme's cobbles. \"Impeccable poise, even in burning ruins.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That laugh just rattled three loose shingles off a Stratholme gable in a perfect chord!", "LAUGH" },
      { "emote", "giggles with wild delight as Stratholme sparks whirl past. \"Even the restless gargoyles blinked at that one!\"", "CHEER" },
    },
    zealous = {
      { "say", "Rejoice amidst Stratholme's flames, {pal}! Every bold victory burns away another layer of Scourge despair!", "CHEER" },
      { "emote", "raises a triumphant fist beneath Stratholme's blazing arches. \"Let our righteous cheer shake every crypt!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - sharp work in Stratholme, {pal}. Seen a dozen crews wipe on these cobbles, and you make it look tidy.", "CHUCKLE" },
      { "emote", "cracks a rare, weathered grin beside a scorched Stratholme wall. \"Solid play. Keep that grit up.\"", "NOD" },
    },
    humble = {
      { "say", "How bright your cheer makes even Stratholme's smoke feel, {pal}! Truly proud to stand beside such talent.", "CHEER" },
      { "emote", "smiles warmly through Stratholme's floating ash. \"Every small victory here feels like a gift with you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause in this Stratholme alcove, {pal}! Catch your wind while I mark the dead-end grates on my city chart.", "NOD" },
      { "emote", "jots swift notes beside a cool Stratholme doorway. \"Every tough delve needs a calm breather between blocks.\"", "NOD" },
    },
    refined = {
      { "say", "Do take a composed breath here in Stratholme, {pal}. Rushing headlong into burning rubble is terribly uncivilized.", "NOD" },
      { "emote", "straightens a collar cleanly behind a Stratholme pillar. \"A civilized pause restores both manners and focus.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Stratholme, {pal}! I am inspecting whether Scourge soot tastes metallic - wait, strictly by sniffing!", "CHUCKLE" },
      { "emote", "balances a chipped Stratholme cobblestone on one thumb. \"Rest easy - the undead can wait for my notes!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your breath in Stratholme's shelter, {pal}. Even fierce crusaders pause to mend steel before the next purge.", "NOD" },
      { "emote", "stands upright beside a blackened Stratholme arch. \"Drink deep and rise with double fire in your veins.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Drink up and check your bandages in Stratholme, {pal}. I will watch the corner for wandering eyes.", "NOD" },
      { "emote", "leans a shoulder against solid Stratholme stone with a grunt. \"Take your breather. Dead heroes clear nothing.\"", "NOD" },
    },
    humble = {
      { "say", "Please take all the time you need to recover here in Stratholme, {pal}. You have carried us so steadily.", "BOW" },
      { "emote", "offers a gentle nod behind a sheltered Stratholme wall. \"No hurry at all - we are safe together.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Bearings set straight down Stratholme's burning avenues! Follow my lead and chart every stronghold to the gate!", "CHEER" },
      { "emote", "taps a compass needle aimed down Stratholme's smoky street. \"Eyes sharp, stride bold, push forward!\"", "SALUTE" },
    },
    refined = {
      { "say", "Shall we sweep these dreadfully ill-mannered Scourge rabble off Stratholme's avenues with crisp precision?", "SALUTE" },
      { "emote", "adopts an immaculate stance beneath Stratholme's arches. \"Clean engagements, swift finishes, spare the cuffs.\"", "NOD" },
    },
    eccentric = {
      { "say", "Charge down Stratholme's cobbles! Let us discover how fast these necromancers scatter before one clean volley!", "CHEER" },
      { "emote", "darts eagerly toward Stratholme's flaming square. \"Glowing runes, rattling bones, thrilling field tests!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Purge every shadow from Stratholme's burning halls! Strike without hesitation until this cursed city falls silent!", "ROAR" },
      { "emote", "steps forward boldly against Stratholme's embers. \"Righteous fury sweeps these streets clean!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Move out through Stratholme - watch the corners, pull back from grates, and drop the casters first.", "ROAR" },
      { "emote", "checks the straps and nods down Stratholme's charred lane. \"Keep tight. Leave nothing standing.\"", "NOD" },
    },
    humble = {
      { "say", "I will gladly guard your flank through Stratholme's fire, {pal} - together we will bring peace to these ruined stones!", "SALUTE" },
      { "emote", "steps forward quietly amid Stratholme's drifting ash. \"Lead on; I am right behind you every pull.\"", "NOD" },
    },
  },
})

addVoices("dungeon", {
  social = {
    explorer = {
      { "say", "What a thrilling delve into {zone}, {pal}! Look at that carved stone - I am mapping every secret alcove we pass!", "WAVE" },
      { "emote", "holds a lantern high inside {zone} with bright eyes. \"Uncharted halls, ancient clues, and prime adventure!\"", "WAVE" },
    },
    refined = {
      { "say", "Charmed to share this excursion through {zone}, {pal}. Adequate masonry, though dreadfully drafty down here.", "BOW" },
      { "emote", "inclines the head with crisp dignity inside {zone}. \"Even damp corridors deserve proper introductions.\"", "BOW" },
    },
    eccentric = {
      { "say", "Aha, welcome to {zone}, {pal}! Did you hear that three-second echo off the ceiling? Brilliant subterranean acoustics!", "WAVE" },
      { "emote", "taps a curious wall brick inside {zone} and beams. \"I bet three copper this stone hides a marvelous draft!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand firm inside {zone}, {pal}! Every darkened chamber before us demands fearless conviction and steel!", "SALUTE" },
      { "emote", "salutes fiercely beneath the stone vaults of {zone}. \"No foul threat lurking in these depths shall endure!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Welcome to {zone}, {pal}. Check your corners, watch the floor, and keep tight - glad to have you in the group.", "NOD" },
      { "emote", "gives a weathered nod along the damp stone of {zone}. \"Keep your pack strapped and eyes on the patrols.\"", "NOD" },
    },
    humble = {
      { "say", "What a privilege to delve {zone} beside companions as capable as you, {pal}. I will do my very best for us.", "BOW" },
      { "emote", "waves warmly under the torchlight of {zone}. \"Thank you for letting me walk these halls alongside you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Outstanding milestone in {zone}, {pal}! That moment goes straight to the front page of my delve journal!", "CHEER" },
      { "emote", "whoops happily down the echoing hall of {zone}. \"Every expedition dreams of a crew like ours!\"", "LAUGH" },
    },
    refined = {
      { "say", "Splendidly played within {zone}, {pal}. Such effortless grace almost makes one overlook the mossy flagstones.", "CHUCKLE" },
      { "emote", "offers an approving, aristocratic chuckle inside {zone}. \"Immaculate execution from start to finish.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That laugh bounced off four corners of {zone} and made a perfectly dignified stalactite wiggle!", "LAUGH" },
      { "emote", "claps joyfully inside the vaulted chambers of {zone}. \"Glorious echoes and shiny discoveries all around!\"", "CHEER" },
    },
    zealous = {
      { "say", "Triumph rings loud through {zone}, {pal}! Let every lurking enemy hear the roar of unbroken conviction!", "CHEER" },
      { "emote", "lifts a victorious fist beneath the arches of {zone}. \"Thus do resolute hearts conquer every hall!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean work inside {zone}, {pal}. Makes an old veteran proud watching a squad handle business like that.", "CHUCKLE" },
      { "emote", "cracks a rare, approving grin inside {zone}. \"Not half bad. Keep that rhythm rolling.\"", "NOD" },
    },
    humble = {
      { "say", "How joyful it feels to celebrate together inside {zone}, {pal}! All credit goes to your wonderful skill.", "CHEER" },
      { "emote", "smiles warmly beneath the lantern glow of {zone}. \"Moments like this make every hard corridor worthwhile.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Wise breather inside {zone}, {pal}! Catch your wind while I sketch the side passages we just passed.", "NOD" },
      { "emote", "flips open a dog-eared field map inside {zone}. \"Calm pauses keep every deep delve right on course.\"", "NOD" },
    },
    refined = {
      { "say", "Do take a composed interlude here in {zone}, {pal}. Only the uncultured charge onward with rumpled nerves.", "NOD" },
      { "emote", "brushes stone dust neatly from a sleeve in {zone}. \"A brief pause keeps standards admirably high.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in {zone}, {pal}! I am inspecting a suspiciously glittery pebble by this wall - completely safe, probably!", "CHUCKLE" },
      { "emote", "peers fascinated at a glowing crack in {zone}'s masonry. \"Rest easy - genius loves a snack break!\"", "NOD" },
    },
    zealous = {
      { "say", "Catch your breath within {zone}, {pal}. Disciplined rest tempers our resolve for the battles still ahead.", "NOD" },
      { "emote", "stands steadfast against a stone pillar in {zone}. \"Mend, drink, and rise ready for the next clash.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Sit, drink, and patch up here in {zone}, {pal}. I have eyes on the doorway until everyone is topped off.", "NOD" },
      { "emote", "leans coolly by an archway in {zone} with a low grunt. \"Take your breather. Smart crews pace themselves.\"", "NOD" },
    },
    humble = {
      { "say", "Please take all the rest you need here in {zone}, {pal}. You have been working so hard for all of us.", "BOW" },
      { "emote", "offers a gentle, reassuring nod inside {zone}. \"No rush at all - we move only when you are ready.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Trail leads deeper into {zone}! Follow my lantern, chart the chambers, and claim whatever guards the final vault!", "CHEER" },
      { "emote", "checks a brass compass down the passage of {zone}. \"Bearings true - onward into the unknown!\"", "SALUTE" },
    },
    refined = {
      { "say", "Let us briskly bring order to the remaining occupants of {zone}, {pal}. Neat engagements and spotless timing.", "SALUTE" },
      { "emote", "squares the shoulders crisply down the hall of {zone}. \"Forward, and do try to keep the splashes tidy.\"", "NOD" },
    },
    eccentric = {
      { "say", "Onward through {zone}! Let us test my favorite hypothesis on whoever is hoarding the shiniest chests ahead!", "CHEER" },
      { "emote", "springs eagerly down the corridor of {zone} with wide glee. \"Thrilling perils and curious specimens await!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Purge every shadow hiding within {zone}! Press onward with blazing fervor until the last guardian falls!", "ROAR" },
      { "emote", "strides boldly down the echoing hall of {zone}. \"Forward! Leave zero darkness unbroken!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Eyes up in {zone} - watch the corners, focus the casters, and sweep this hall clean.", "ROAR" },
      { "emote", "gives a brisk nod down the stone corridor of {zone}. \"Stay tight. Move out.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand right beside you deeper into {zone}, {pal} - together we can overcome anything waiting ahead!", "SALUTE" },
      { "emote", "steps forward quietly along the stone floor of {zone}. \"Lead the way; I have your back every pull.\"", "NOD" },
    },
  },
})

addVoices("moltencore", {
  social = {
    explorer = {
      { "say", "What geological splendor inside Molten Core, {pal}! Magma cascades, basalt bridges, and elemental strata everywhere!", "WAVE" },
      { "emote", "sketches a glowing lava channel across Molten Core with wide eyes. \"Every cartographer dreams of seeing this!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening in Molten Core, {pal}. Decidedly overheated salon, yet the volcanic ambiance is undeniably dramatic.", "BOW" },
      { "emote", "fans a gloved hand gracefully above Molten Core's basalt. \"Warm enough to wilt fine silk, yet we endure with poise.\"", "BOW" },
    },
    eccentric = {
      { "say", "Greetings in Molten Core, {pal}! Did you know molten giants chime like giant brass bells if you toss a pebble at them?", "WAVE" },
      { "emote", "beams delightedly at a bubbling Molten Core magma pool. \"Liquid stone glowing like liquid embers - extraordinary!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand fearless in Molten Core's inferno, {pal}! Neither Firelord nor elemental wrath can melt righteous conviction!", "SALUTE" },
      { "emote", "salutes proudly beneath Molten Core's crimson glare. \"We march into the furnace to shatter Ragnaros' dominion!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Molten Core, {pal}. Watch the lava ledges, check your fire gear, and skin the core hounds - good having you here.", "NOD" },
      { "emote", "gives a steady nod above a magma river in Molten Core. \"Keep your backs off the edge and watch pats.\"", "NOD" },
    },
    humble = {
      { "say", "I feel so fortunate to walk Molten Core's fiery caverns beside raid allies as steady as you, {pal}.", "BOW" },
      { "emote", "offers a warm, grateful wave amid Molten Core's embers. \"Thank you for braving this deep heat together.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Blazing triumph in Molten Core, {pal}! That victory earns bold red ink across my whole subterranean cavern chart!", "CHEER" },
      { "emote", "cheers brightly across Molten Core's basalt ridges. \"Wait till the explorers back home hear how we cleared this!\"", "LAUGH" },
    },
    refined = {
      { "say", "Exquisitely handled in Molten Core, {pal}. Not a single hair singed and utterly effortless panache throughout.", "CHUCKLE" },
      { "emote", "offers a poised, dry chuckle beside Molten Core's glowing rock. \"Simply dazzling - even beside living lava.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Haha, {pal}! That cheer just made three floating Molten Core sparks twirl into a neat spiral above our heads!", "LAUGH" },
      { "emote", "claps wildly over Molten Core's rumbling magma. \"Incandescent brilliance - both ours and the ceiling's!\"", "CHEER" },
    },
    zealous = {
      { "say", "Glory blazes brighter than Molten Core's lava, {pal}! Let Ragnaros tremble down upon the Firelord's throne!", "CHEER" },
      { "emote", "raises a victorious fist against Molten Core's crimson haze. \"No flame withstands the fire of our resolve!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid raid work in Molten Core, {pal}. Kept your feet dry and your steel hot; cannot ask for more.", "CHUCKLE" },
      { "emote", "cracks a gruff, proud grin beside a basalt boulder in Molten Core. \"Good pull. Even the lava stayed polite.\"", "NOD" },
    },
    humble = {
      { "say", "How wonderful to cheer together beneath Molten Core's glowing roof, {pal}! Your calm skill carries us through the heat.", "CHEER" },
      { "emote", "smiles warmly amid drifting Molten Core embers. \"Every drop and triumph feels earned beside friends like you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart cooling pause on Molten Core's basalt, {pal}! Hydrate while I chart the safe bridge crossings ahead.", "NOD" },
      { "emote", "tucks a warm journal inside a satchel in Molten Core. \"Steady pacing conquers every volcanic labyrinth.\"", "NOD" },
    },
    refined = {
      { "say", "Do pause gracefully clear of Molten Core's steam vents, {pal}. Sweating frantically is beneath a proper raider.", "NOD" },
      { "emote", "dabs a brow with immaculate composure in Molten Core. \"A calm restorative sip before the next giant, please.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take a breather in Molten Core, {pal}! I am timing how fast obsidian cools when I blow on it - riveting stuff!", "CHUCKLE" },
      { "emote", "admires a shiny black pebble from Molten Core's floor. \"Drink up - the rock giants are remarkably patient!\"", "NOD" },
    },
    zealous = {
      { "say", "Regain your focus upon Molten Core's stone, {pal}. Cool discipline keeps our righteous flame burning longest.", "NOD" },
      { "emote", "stands firm beside a towering basalt arch in Molten Core. \"Drink deep and ready yourself for the Firelord.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Step back from the lava, drink water, and patch up in Molten Core, {pal}. I am watching the hound patrols.", "NOD" },
      { "emote", "checks the lava bridge ahead in Molten Core with a flat grunt. \"Take five. Cool heads survive this cavern.\"", "NOD" },
    },
    humble = {
      { "say", "Please catch your breath away from Molten Core's heat, {pal}. You have been working tirelessly for the whole raid.", "BOW" },
      { "emote", "offers a gentle nod on cool basalt in Molten Core. \"Take all the time you need; we stand together.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Across the basalt bridge deeper into Molten Core! Follow my lead and clear the next cavern bend!", "CHEER" },
      { "emote", "salutes boldly above Molten Core's magma falls. \"New passages ahead, giant foes waiting - onward!\"", "SALUTE" },
    },
    refined = {
      { "say", "Let us briskly extinguish these terribly boisterous flame elementals across Molten Core, {pal}. Tidy spacing, please.", "SALUTE" },
      { "emote", "takes a poised stance on Molten Core's obsidian bridge. \"Clean work, crisp discipline, minimal charring.\"", "NOD" },
    },
    eccentric = {
      { "say", "Charge into Molten Core's heat! Time to test whether living lava giants shatter faster when surprised loudly!", "CHEER" },
      { "emote", "bounds eagerly along a Molten Core basalt ledge. \"Elemental fire, roaring vents, glorious sparks everywhere!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Quench the roaring magma of Molten Core! Advance with blazing courage and smash every molten pack ahead!", "ROAR" },
      { "emote", "steps forward fiercely beside Molten Core's magma. \"Judgment sweeps every glowing tunnel ahead!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push into Molten Core - keep backs off the lava, burn the adds fast, and hold your ground.", "ROAR" },
      { "emote", "checks the fire gear and nods down Molten Core's slope. \"Eyes sharp. Quench them clean.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand faithfully beside you through Molten Core's fire, {pal} - together we will calm this mountain!", "SALUTE" },
      { "emote", "steps forward steadily beside Molten Core's magma glow. \"Lead on; I will give every ounce I have.\"", "NOD" },
    },
  },
})

addVoices("naxxramas", {
  social = {
    explorer = {
      { "say", "A floating necropolis! Look at Naxxramas' four radiating wings, {pal} - I am charting every frost-rimmed vault!", "WAVE" },
      { "emote", "sketches Naxxramas' soaring obsidian arches with shining eyes. \"What an astonishing structure to explore!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening aboard Naxxramas, {pal}. Dreadfully frigid decor and appalling slime-work, yet here we stand in fine style.", "BOW" },
      { "emote", "adjusts a cuff calmly beneath Naxxramas' green braziers. \"One refuses to let Kel'Thuzad ruin proper etiquette.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met in Naxxramas, {pal}! Have you wondered what keeps an entire stone citadel hovering above the Plaguelands? Buoyant runes!", "WAVE" },
      { "emote", "peers fascinated at a drifting Naxxramas frost mote and waves. \"Floating masonry and glowing ooze - wild engineering!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand unbroken within Naxxramas' dread halls, {pal}! Every step we take here strikes straight at the Scourge's heart!", "SALUTE" },
      { "emote", "salutes with blazing conviction beneath Naxxramas' frozen vaults. \"We bring righteous reckoning to Kel'Thuzad!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Naxxramas, {pal}. Check your flasks, watch every floor tile, and stay sharp - proud to walk these halls with you.", "NOD" },
      { "emote", "gives a terse, veteran nod inside Naxxramas' central hub. \"No sloppy pulls up here. Keep your head cool.\"", "NOD" },
    },
    humble = {
      { "say", "Standing inside Naxxramas beside champions as steady as you fills me with quiet gratitude, {pal}.", "BOW" },
      { "emote", "offers a warm wave under Naxxramas' chill vaults. \"Thank you for letting me share this towering challenge.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Monumental triumph aboard Naxxramas, {pal}! That feat crowns the highest page of our whole expedition ledger!", "CHEER" },
      { "emote", "cheers brightly inside Naxxramas' echoing hub. \"Conquering a floating fortress - what a tale to record!\"", "LAUGH" },
    },
    refined = {
      { "say", "Utterly magnificent, {pal}. Even Kel'Thuzad's icy gallery must concede our manners - and timing - are peerless.", "CHUCKLE" },
      { "emote", "offers a crisp, velvet-gloved chuckle beneath Naxxramas' runes. \"Sterling form, frostbite notwithstanding.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That victory cheer just made four icicles in Naxxramas chime in eerie four-part harmony!", "LAUGH" },
      { "emote", "claps eagerly under Naxxramas' glowing green lanterns. \"Astonishing acoustics in a flying bone-palace!\"", "CHEER" },
    },
    zealous = {
      { "say", "Victory thunders through Naxxramas' frozen halls, {pal}! The Scourge's proudest bastion cracks before our zeal!", "CHEER" },
      { "emote", "lifts a triumphant fist beneath Naxxramas' obsidian ceiling. \"Let every undead overlord hear our roar!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook execution in Naxxramas, {pal}. Tougher fights do not exist, and you lot handled it like pros.", "CHUCKLE" },
      { "emote", "cracks a rare, proud grin beside a Naxxramas pillar. \"Solid work. Earn your rest after this wing.\"", "NOD" },
    },
    humble = {
      { "say", "How heartwarming to celebrate together inside Naxxramas' cold halls, {pal}! Your brilliance inspires every one of us.", "CHEER" },
      { "emote", "smiles warmly beneath Naxxramas' emerald torches. \"Walking alongside you turns dread into pure hope.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart regroup inside Naxxramas, {pal}! Catch your wind while I verify our route through the next wing.", "NOD" },
      { "emote", "checks a frost-dusted map in Naxxramas' outer ring. \"Even summit expeditions pause to check bearings.\"", "NOD" },
    },
    refined = {
      { "say", "Do take a composed pause here in Naxxramas, {pal}. Maintaining impeccable poise matters doubly in freezing quarters.", "NOD" },
      { "emote", "smooths frost from a sleeve with serene grace inside Naxxramas. \"Refresh your elixirs and breathe evenly.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Naxxramas, {pal}! I am examining why this necropolis air smells faintly of ozone and peppermint!", "CHUCKLE" },
      { "emote", "inspects a shimmering Naxxramas frost crystal up close. \"Rest easy - even liches respect a sharp pause!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your resolve inside Naxxramas, {pal}. Calm hearts endure the deepest chill and strike hardest on the pull.", "NOD" },
      { "emote", "stands tall beside an obsidian arch in Naxxramas. \"Drink, focus, and rise twice as fierce for the next boss.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Check flasks, repair if needed, and breathe easy in Naxxramas, {pal}. Rush in here and you kiss the floor.", "NOD" },
      { "emote", "gives a steady nod beside Naxxramas' cold masonry. \"Take your pause. Next room hits hard.\"", "NOD" },
    },
    humble = {
      { "say", "Please rest a quiet moment here in Naxxramas, {pal}. Everyone appreciates how steadfastly you have fought tonight.", "BOW" },
      { "emote", "offers a gentle, supportive nod inside Naxxramas. \"Take all the time you need; we have each other.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Into the next wing of Naxxramas! Follow my bearings through the frost and conquer this sky-citadel!", "CHEER" },
      { "emote", "salutes boldly down Naxxramas' chilled corridor. \"Every wing charted, every guardian facing our stride!\"", "SALUTE" },
    },
    refined = {
      { "say", "Let us briskly tidy up the next frozen corridor in Naxxramas, {pal}. Precision above all.", "SALUTE" },
      { "emote", "squares the shoulders crisply before Naxxramas' wing gate. \"Swift, spotless execution, if you please.\"", "NOD" },
    },
    eccentric = {
      { "say", "Charge deeper into Naxxramas! Time to see what marvelous chaos unfolds when we rattle the next hall's constructs!", "CHEER" },
      { "emote", "steps eagerly toward Naxxramas' glowing portal. \"Frozen horrors, wild runes, peak scientific drama!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Purge every abomination and lich from Naxxramas! Tear down the Scourge's crown citadel with blazing fury!", "ROAR" },
      { "emote", "strides fiercely into Naxxramas's gloom. \"Righteous fire breaks every frozen corridor ahead!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Move in through Naxxramas - watch every floor mark, hit your assignments, and bring this wing down.", "ROAR" },
      { "emote", "checks the kit and nods toward Naxxramas' inner chamber. \"Stay sharp. Clean kill.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand right by your side against Naxxramas' terrors, {pal} - together our courage outshines the frost!", "SALUTE" },
      { "emote", "steps forward quietly beneath Naxxramas' towering arches. \"Lead on; I am proud to fight beside you.\"", "NOD" },
    },
  },
})

addVoices("city", {
  social = {
    explorer = {
      { "say", "Always a thrill rolling back into {zone}, {pal}! Fresh ink, dry maps, and travelers swapping wild frontier rumors!", "WAVE" },
      { "emote", "glances around {zone} with bright energy. \"Checking my notes before the next big expedition!\"", "WAVE" },
    },
    refined = {
      { "say", "How delightful to cross paths in {zone}, {pal}. Civilization at last - proper paving, fine tailoring, and decent tea.", "BOW" },
      { "emote", "inclines the head gracefully in the plaza of {zone}. \"One always appreciates seeing refined company in town.\"", "BOW" },
    },
    eccentric = {
      { "say", "Hello in {zone}, {pal}! I just traded three glowing beetles for an unusually humming brass gear at the market!", "WAVE" },
      { "emote", "peers excitedly around a corner in {zone}. \"Cities have the strangest curiosities tucked in corners!\"", "WAVE" },
    },
    zealous = {
      { "say", "Well met within the proud walls of {zone}, {pal}! Here our banners fly high and our oaths burn bright!", "SALUTE" },
      { "emote", "salutes crisply beneath the grand standards of {zone}. \"May honor guard every gate of this bastion!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Good catching you inside {zone}, {pal}. Repair your plate, top off your packs, and enjoy solid walls while you can.", "NOD" },
      { "emote", "gives a weathered nod along the market street of {zone}. \"Quiet town beats a muddy foxhole any day.\"", "NOD" },
    },
    humble = {
      { "say", "What a warm comfort to pause right here in {zone}, {pal}! Town always feels welcoming.", "BOW" },
      { "emote", "offers a gentle smile within the quiet shelter of {zone}. \"Always lovely being safe within these walls.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Huzzah right in the heart of {zone}, {pal}! That story is going to make every scout in town jealous!", "CHEER" },
      { "emote", "laughs brightly beneath the banners of {zone}. \"To grand discoveries and safe returns to port!\"", "LAUGH" },
    },
    refined = {
      { "say", "Splendid news in {zone}, {pal}! Truly worthy of the finest vintage stocked along the upper boulevard.", "CHUCKLE" },
      { "emote", "gives a poised, delighted chuckle in {zone}'s plaza. \"Good fortune wears exceedingly well on you.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hahaha, {pal}! Even the bank pigeons in {zone} just fluttered into a congratulatory spiral overhead!", "LAUGH" },
      { "emote", "claps gleefully along the bustling avenue of {zone}. \"Marvelous luck and delightful market bustle!\"", "CHEER" },
    },
    zealous = {
      { "say", "Let glad triumph ring across every square of {zone}, {pal}! Our proud banners shine twice as bright today!", "CHEER" },
      { "emote", "lifts a fist toward the tall towers of {zone}. \"May glorious fortune bless every steadfast defender!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - good cheer inside {zone}, {pal}. Earned yourself a hot meal and a soft bench after all that fieldwork.", "CHUCKLE" },
      { "emote", "cracks an easy, weathered grin along {zone}'s cobbles. \"Not bad at all. Enjoy town while it lasts.\"", "NOD" },
    },
    humble = {
      { "say", "How lovely to share a happy laugh here in {zone}, {pal}! Seeing you smile makes the whole city glow.", "CHEER" },
      { "emote", "smiles warmly beside the lanterns of {zone}. \"Good friends turn any city square into home.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Perfect supply pause in {zone}, {pal}! Unlace those travel boots while I ink our fresh route notes.", "NOD" },
      { "emote", "spreads a neat parchment on a quiet bench in {zone}. \"Every great expedition starts with a calm stop in town.\"", "NOD" },
    },
    refined = {
      { "say", "Do unwind gracefully here in {zone}, {pal}. Civilization exists precisely so one may savor a calm interlude.", "NOD" },
      { "emote", "sips calmly in a quiet corner of {zone}. \"Unrushed, composed, and thoroughly civilized.\"", "BOW" },
    },
    eccentric = {
      { "say", "Rest easy in {zone}, {pal}! I am sorting my pockets - found two shiny pebbles, one bent spoon, and a mystery key!", "CHUCKLE" },
      { "emote", "hums happily while organizing odd trinkets in {zone}. \"Take your time - town naps fuel brilliant ideas!\"", "NOD" },
    },
    zealous = {
      { "say", "Restore your strength behind {zone}'s sturdy walls, {pal}. Calm preparation sharpens the sword for tomorrow's crusade.", "NOD" },
      { "emote", "nods firmly beneath the sheltering towers of {zone}. \"Mend your kit and guard your fire well.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Kick back and repair your gear in {zone}, {pal}. Only rookies turn down a quiet bench inside safe walls.", "NOD" },
      { "emote", "leans comfortably beside a stone wall in {zone}. \"Take five. Plenty of fighting waiting outside the gate.\"", "NOD" },
    },
    humble = {
      { "say", "Please enjoy a peaceful rest here in {zone}, {pal}. You have earned every quiet breath after your hard travels.", "BOW" },
      { "emote", "offers a gentle, warm nod along {zone}'s lane. \"No hurry whatsoever - enjoy the calm of town.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Packs stocked and compass checked in {zone}! Out the gates, {pal} - uncharted horizons are calling our names!", "CHEER" },
      { "emote", "salutes briskly toward the main gates of {zone}. \"Maps rolled, boots laced, expedition rolling out!\"", "SALUTE" },
    },
    refined = {
      { "say", "Provisions secured and attire spotless in {zone}. Shall we step beyond the gates and show the wilds proper form?", "SALUTE" },
      { "emote", "squares the shoulders crisply at the gates of {zone}. \"Time to depart civilization with impeccable flair.\"", "NOD" },
    },
    eccentric = {
      { "say", "Out the gates of {zone} we go! I have six wild new theories itching for proper field testing beyond these walls!", "CHEER" },
      { "emote", "bounces eagerly toward the exit arch of {zone}. \"Fresh supplies, fresh curiosities, glorious adventure!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Steel honed and conviction blazing in {zone}! March past the gates and carry righteous victory into the world!", "ROAR" },
      { "emote", "raises a weapon high beneath {zone}'s grand gatehouse. \"Forward! Our crusade waits beyond these walls!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Done lounging in {zone}. Gear repaired, potions packed - move out through the gate and stay sharp.", "ROAR" },
      { "emote", "checks the belt straps at {zone}'s exit with a curt nod. \"Break time is over. Back to work.\"", "NOD" },
    },
    humble = {
      { "say", "Rested and grateful here in {zone}, {pal} - I am ready to walk out the gates and stand beside you anywhere!", "SALUTE" },
      { "emote", "steps forward quietly toward the gates of {zone}. \"Lead on; it is an honor to journey with you.\"", "NOD" },
    },
  },
})

addVoices("bg", {
  social = {
    explorer = {
      { "say", "What tactical terrain across {zone}, {pal}! High ridges, choke points, flank paths - I already spotted three shortcuts!", "WAVE" },
      { "emote", "scans the horizon of {zone} with bright eyes and waves. \"Prime ground for a bold flank maneuver!\"", "WAVE" },
    },
    refined = {
      { "say", "A pleasure to share the field of {zone}, {pal}. Let us school the opposition in superior grace and strategy.", "BOW" },
      { "emote", "inclines the head cleanly by the starting gate of {zone}. \"Even martial contests deserve impeccable manners.\"", "BOW" },
    },
    eccentric = {
      { "say", "Greetings on the field of {zone}, {pal}! Have you noticed how fast rivals scatter if you zig when they expect a zag?", "WAVE" },
      { "emote", "grins wildly behind the starting line of {zone}. \"Glorious skirmish geometry - watch my weird flank!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand shoulder to shoulder in {zone}, {pal}! Our banner shall never bow before the foes across this field!", "SALUTE" },
      { "emote", "salutes fiercely beneath the war-standards of {zone}. \"Fight with burning heart until victory is ours!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Line up in {zone}, {pal}. Call incomings early, guard the nodes, and do not fight on the road - glad you are here.", "NOD" },
      { "emote", "gives a crisp, veteran nod beside {zone}'s starting banner. \"Stick to objectives and watch your healers.\"", "NOD" },
    },
    humble = {
      { "say", "I am so glad to stand beside teammates as skilled as you in {zone}, {pal}! I will do everything I can to help us win.", "BOW" },
      { "emote", "waves warmly by the starting banner of {zone}. \"Thank you for fighting alongside me today.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Brilliant maneuver across {zone}, {pal}! That flank play deserves a diagram in every scout's handbook!", "CHEER" },
      { "emote", "cheers brightly across the contested turf of {zone}. \"Now that is how you read a battlefield!\"", "LAUGH" },
    },
    refined = {
      { "say", "Masterfully played in {zone}, {pal}. One almost pities the opposition - almost - after such effortless finesse.", "CHUCKLE" },
      { "emote", "gives a poised, dry chuckle beside {zone}'s banner. \"Utterly decisive, and barely a scuff on the boots.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! Did you see their faces in {zone}? Completely bamboozled by sheer dazzling unpredictability!", "LAUGH" },
      { "emote", "claps gleefully across the midfield of {zone}. \"Chaotic brilliance wins the scoreboard every single time!\"", "CHEER" },
    },
    zealous = {
      { "say", "Glory thunders across {zone}, {pal}! Watch their broken ranks flee before the fire of our righteous banner!", "CHEER" },
      { "emote", "raises a triumphant fist over the field of {zone}. \"Victory belongs to the bold and unyielding!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook play in {zone}, {pal}. Clean caps, crisp peels, zero wasted motion - that is how matches are won.", "CHUCKLE" },
      { "emote", "cracks a rare, proud grin on the line in {zone}. \"Solid work, soldier. Keep pressing the lead.\"", "NOD" },
    },
    humble = {
      { "say", "What a joy to celebrate that big play in {zone}, {pal}! Everyone out here is giving their heart and it shows!", "CHEER" },
      { "emote", "smiles warmly beneath the fluttering banners of {zone}. \"Proud to cheer for such wonderful teammates!\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Regroup clean in {zone}, {pal}! One setback just shows us which ridge route to take on the counter-push!", "NOD" },
      { "emote", "scans the lanes of {zone} calmly. \"Recalculate the trail, catch your wind, and retake the high ground!\"", "NOD" },
    },
    refined = {
      { "say", "Keep your composure in {zone}, {pal}. Flustered opponents lose matches; poised strategists simply reclaim the lead.", "NOD" },
      { "emote", "straightens a mantle calmly behind {zone}'s line. \"A momentary hiccup - let us reset with dignity.\"", "BOW" },
    },
    eccentric = {
      { "say", "No sweat in {zone}, {pal}! That rough clash just gave me an even weirder, better plan for the next flag run!", "CHUCKLE" },
      { "emote", "taps a temple cheerfully beside {zone}'s graveyard. \"Pause, buff, and prepare a delightfully odd comeback!\"", "NOD" },
    },
    zealous = {
      { "say", "Never falter in {zone}, {pal}! Steel your heart, rally at the banner, and strike back with double fire!", "NOD" },
      { "emote", "stands unwavering on the turf of {zone}. \"Setbacks only sharpen the zeal of true champions.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Shake off that clash in {zone}, {pal}. Group up, buff up, and hit the objective together instead of trickle-feeding.", "NOD" },
      { "emote", "gives a steady nod near {zone}'s rally point. \"Breathe. Wait for the squad. Then push.\"", "NOD" },
    },
    humble = {
      { "say", "Do not worry at all about that skirmish in {zone}, {pal} - you tried hard, and we can still turn this around together!", "BOW" },
      { "emote", "offers an encouraging nod beside {zone}'s banner. \"We have plenty of fight left; thank you for sticking with us.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Take the flank routes across {zone}! Outpace their scouts, seize the high ground, and capture the prize!", "CHEER" },
      { "emote", "salutes sharply toward the center of {zone}. \"Bearings set - swift feet claim this battlefield!\"", "SALUTE" },
    },
    refined = {
      { "say", "Advance across {zone} with crisp discipline, {pal}. Let us claim every objective with effortless superiority.", "SALUTE" },
      { "emote", "takes a poised martial stance on {zone}'s turf. \"Precision strikes, clean captures, total victory.\"", "NOD" },
    },
    eccentric = {
      { "say", "Charge across {zone}! Flank left, feint right, and leave their whole defense scratching their helmets!", "CHEER" },
      { "emote", "darts eagerly toward midfield in {zone} with wild energy. \"Unpredictable tactics engaged - watch us fly!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Sweep across {zone} with unstoppable fervor! Break their front line and raise our glorious banner in triumph!", "ROAR" },
      { "emote", "raises steel high beneath the war-horns of {zone}. \"No mercy, no retreat - claim the field!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push into {zone} - lock down the healers, hold the node, and do not give them an inch.", "ROAR" },
      { "emote", "checks the weapons and nods down {zone}'s lane. \"Eyes front. Take the objective.\"", "NOD" },
    },
    humble = {
      { "say", "Let us push forward together across {zone}, {pal}! I will guard our banner and back you up every step!", "SALUTE" },
      { "emote", "steps forward steadily onto the field of {zone}. \"Right beside you - let us give it our all!\"", "NOD" },
    },
  },
})

addVoices("scholomance", {
  social = {
    explorer = { { "say", "Look at Scholomance's hidden lecture galleries and bone vaults, {pal}! Wait till I chart every secret crypt staircase!", "WAVE" } },
    refined = { { "say", "Good evening in Scholomance, {pal}. Fascinating old Barov architecture, though the current faculty lacks basic manners.", "BOW" } },
    eccentric = { { "say", "Aha, Scholomance, {pal}! Did you see that bubbling green cauldron wink at us? Remarkable necromantic alchemy!", "WAVE" } },
    zealous = { { "say", "Stand resolute within Scholomance's profane vaults, {pal}! Every dark lesson taught here ends by our hand!", "SALUTE" } },
    grizzled = { { "say", "Scholomance crypts, {pal}. Tight doorways, patrolling skeletons, zero room for sloppy feet - glad you are with us.", "NOD" } },
    humble = { { "say", "Walking Scholomance's chilling halls beside allies as steady as you gives me real courage, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate work in Scholomance, {pal}! Even the dusty Barov tapestries nearly fluttered for that triumph!", "CHEER" } },
    refined = { { "say", "Impeccably handled in Scholomance, {pal}. That is how civilized scholars correct unruly necromancers.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-hoo, {pal}! That laugh just made three bone-jars in Scholomance clink out a cheerful melody!", "LAUGH" } },
    zealous = { { "say", "Righteous triumph rings through Scholomance's dark halls, {pal}! Let every shadow student despair!", "CHEER" } },
    grizzled = { { "say", "Hah - clean room clear in Scholomance, {pal}. Kept the pulls neat and nobody pulled the balcony.", "CHUCKLE" } },
    humble = { { "say", "How warm your cheer makes Scholomance's cold stone feel, {pal}! Truly grateful to share this victory.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause in this Scholomance archway, {pal}! Catch your breath while I sketch the next crypt junction.", "NOD" } },
    refined = { { "say", "Do pause calmly here in Scholomance, {pal}. Cramped lecture halls reward unhurried poise above frantic rushing.", "NOD" } },
    eccentric = { { "say", "Take five in Scholomance, {pal}! I am inspecting a suspiciously dusty Barov inkwell - purely academic interest!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within Scholomance's gloom, {pal}. Calm focus sharpens every strike against dark magic.", "NOD" } },
    grizzled = { { "say", "Back off the doorway, drink up, and patch your kit in Scholomance, {pal}. I will watch the stairs.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here in Scholomance, {pal}. You have guided us so thoughtfully through these crypts.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Down the crypt stairs into Scholomance's heart! Follow my lantern and chart every Barov chamber!", "CHEER" } },
    refined = { { "say", "Let us briskly dismiss Scholomance's dreadfully tedious necromancers with spotless precision, {pal}.", "SALUTE" } },
    eccentric = { { "say", "Charge down Scholomance's vaulted halls! Time to test whether dark necromancers enjoy surprise pop quizzes!", "CHEER" } },
    zealous = { { "say", "Purge Scholomance's unholy corridors! Smash every dark altar ahead and keep pushing room by room!", "ROAR" } },
    grizzled = { { "say", "Pull into the archway, interrupt the dark casters, and clear Scholomance's rooms clean.", "ROAR" } },
    humble = { { "say", "I will guard your flank through Scholomance's crypts, {pal} - together we will quiet these haunted halls!", "SALUTE" } },
  },
})

addVoices("blackrock", {
  social = {
    explorer = { { "say", "Look at those colossal dwarven chains spanning {zone}, {pal}! What a dizzying subterranean marvel to map!", "WAVE" } },
    refined = { { "say", "Good day inside {zone}, {pal}. Dramatic volcanic ironwork, certainly, though terribly unkind to polished boots.", "BOW" } },
    eccentric = { { "say", "Well met in {zone}, {pal}! Notice how the lava drafts make every iron chain hum in low bass? Thrilling!", "WAVE" } },
    zealous = { { "say", "Stand fearless within the fiery depths of {zone}, {pal}! Neither dark iron nor flame can shake true resolve!", "SALUTE" } },
    grizzled = { { "say", "Inside {zone}, {pal}. Watch the narrow bridges, check the ledges, and keep your footing - glad you are here.", "NOD" } },
    humble = { { "say", "Walking the soaring bridges of {zone} beside friends as steady as you keeps my nerves calm, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand work inside {zone}, {pal}! That milestone rings clear across every suspended chain in the mountain!", "CHEER" } },
    refined = { { "say", "Splendidly managed in {zone}, {pal}. Sheer aristocratic composure, even suspended above glowing magma.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheer echoed down three levels of {zone} and woke up a very confused rock elemental!", "LAUGH" } },
    zealous = { { "say", "Victory roars louder than the forges of {zone}, {pal}! Nothing forged in shadow can withstand us!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job inside {zone}, {pal}. Nobody took a lava swim and every pack dropped clean.", "CHUCKLE" } },
    humble = { { "say", "What a joyful moment inside {zone}'s blazing halls, {pal}! Your skill makes every hard climb feel light.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Wise breather off the ledges of {zone}, {pal}! Catch your wind while I verify which forge corridor branches next.", "NOD" } },
    refined = { { "say", "Do pause calmly on solid stone in {zone}, {pal}. Scrambling breathlessly along molten catwalks is poor form.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am admiring a wonderfully warm basalt pebble - makes a splendid pocket heater!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve amid {zone}'s soot and heat, {pal}. Tempered steel holds firm when the clash resumes.", "NOD" } },
    grizzled = { { "say", "Step clear of the drop in {zone}, drink up, and check your armor, {pal}. I have eyes on the bridge.", "NOD" } },
    humble = { { "say", "Please take a well-earned breather here in {zone}, {pal}. You have carried us across these fiery ledges.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Across the stone spans deeper into {zone}! Follow my lead and uncover every chamber in the mountain!", "CHEER" } },
    refined = { { "say", "Let us briskly bring refined order to the unruly residents of {zone}, {pal}. Mind the magma drops.", "SALUTE" } },
    eccentric = { { "say", "Onward through {zone}! Time to test how loudly dark-iron armor clangs when we sweep this hall!", "CHEER" } },
    zealous = { { "say", "Storm the fiery bastions of {zone}! Shatter every forge-guard and claim these blazing depths!", "ROAR" } },
    grizzled = { { "say", "Move across {zone} - backs off the lava, interrupt the fire-casters, and hold the bridge tight.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through {zone}'s fires, {pal} - together we will overcome every guardian!", "SALUTE" } },
  },
})

addVoices("dragonlair", {
  social = {
    explorer = { { "say", "Standing inside a true dragon stronghold in {zone}, {pal}! Look at those colossal arches - pure legend come alive!", "WAVE" } },
    refined = { { "say", "Good evening in {zone}, {pal}. Imposing obsidian halls, though dragons have terribly garish taste in scorching ceilings.", "BOW" } },
    eccentric = { { "say", "Aha, {zone}, {pal}! Have you ever examined a shed black dragon scale up close? Refracts lantern light into seven hues!", "WAVE" } },
    zealous = { { "say", "Hold unwavering inside {zone}, {pal}! The wicked black dragonflight's tyranny meets its reckoning before our raid!", "SALUTE" } },
    grizzled = { { "say", "Dragon country in {zone}, {pal}. Stay clear of the snout, dodge the tail, and check your cloak - glad you are here.", "NOD" } },
    humble = { { "say", "Facing the dread wyrms of {zone} beside champions as steady as you fills me with quiet pride, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Legendary triumph in {zone}, {pal}! Every chronicler in Azeroth will beg to copy my notes on this fight!", "CHEER" } },
    refined = { { "say", "Bravo inside {zone}, {pal}. Facing dragonfire with such unruffled elegance is truly remarkable.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory roar made even the black dragon banners in {zone} shiver from the sheer brilliance!", "LAUGH" } },
    zealous = { { "say", "Glory triumphs over draconic malice in {zone}, {pal}! No winged tyrant can endure our burning courage!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp positioning in {zone}, {pal}. Nobody ate a tail swipe and the scales hit the floor.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to celebrate a dragon-slaying triumph in {zone} with you, {pal}! Truly honored to be on your side.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause behind the pillars of {zone}, {pal}! Catch your breath while I note the wyrm flight angles.", "NOD" } },
    refined = { { "say", "Do catch a composed breath in {zone}, {pal}. Checking one's scale cloak is simply sensible high-altitude etiquette.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am sketching the scorch-marks on this pillar to calculate exact breath-cone geometry!", "CHUCKLE" } },
    zealous = { { "say", "Steel your spirit within {zone}, {pal}. Calm hearts never flinch when a great wyrm draws breath.", "NOD" } },
    grizzled = { { "say", "Check your cloak, drink up, and reset clean in {zone}, {pal}. Next breath will not wait for stragglers.", "NOD" } },
    humble = { { "say", "Please take a quiet moment to mend up here in {zone}, {pal}. Your steady poise protects the whole raid.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into the heart of {zone}! Chart the flanks, dodge the flame, and claim the dragon hoard!", "CHEER" } },
    refined = { { "say", "Let us briskly remind the black flight in {zone} of their manners, {pal}. Crisp flanks, spotless timing.", "SALUTE" } },
    eccentric = { { "say", "Charge the wyrms of {zone}! Time to test my daring theory on cracking obsidian scales with loud teamwork!", "CHEER" } },
    zealous = { { "say", "Cast down the wicked dragons of {zone}! Advance with blazing fire and break their tyrannical wings!", "ROAR" } },
    grizzled = { { "say", "Move in through {zone} - watch the tail, stay on flanks, and bring the lizard down clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you beneath {zone}'s shadows, {pal} - together we will bring these wyrms down!", "SALUTE" } },
  },
})

addVoices("trolltemple", {
  social = {
    explorer = { { "say", "Look at those ancient stepped stonework carvings in {zone}, {pal}! Every mossy glyph tells a thousand-year story!", "WAVE" } },
    refined = { { "say", "Good day among the ruins of {zone}, {pal}. Fascinating ancient relief-work, though the blood-altars are rather gaudy.", "BOW" } },
    eccentric = { { "say", "Well met in {zone}, {pal}! Did you hear those carved stone masks whisper back when I tapped my boot? Delightful!", "WAVE" } },
    zealous = { { "say", "Hold unshaken amidst the pagan altars of {zone}, {pal}! Every dark blood-rite here shall be shattered!", "SALUTE" } },
    grizzled = { { "say", "Temple stone in {zone}, {pal}. Watch for hex-totems, mind the poison clouds, and keep tight - glad you are here.", "NOD" } },
    humble = { { "say", "Walking the ancient stone shrines of {zone} beside friends as capable as you makes me deeply grateful, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Marvelous triumph inside {zone}, {pal}! That victory belongs right beside my finest temple glyph rubbings!", "CHEER" } },
    refined = { { "say", "Splendidly carried off in {zone}, {pal}. Immaculate poise, even surrounded by ancient voodoo drums.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer just sent three glowing spirit-sparks spiraling up the carved pillars of {zone}!", "LAUGH" } },
    zealous = { { "say", "Victory rings louder than every war-drum in {zone}, {pal}! Dark curses crumble before righteous courage!", "CHEER" } },
    grizzled = { { "say", "Hah - sharp job in {zone}, {pal}. Dropped the hex-casters before anyone turned into a frog.", "CHUCKLE" } },
    humble = { { "say", "How bright your joy makes the ancient stones of {zone} feel, {pal}! Proud to cheer beside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Good breather by this carved archway in {zone}, {pal}! Rest up while I sketch the temple's upper stairways.", "NOD" } },
    refined = { { "say", "Do pause calmly beside {zone}'s weathered steps, {pal}. Composure is the finest ward against frantic curses.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am deciphering whether this moss-covered frog statue is smiling or plotting!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart amid {zone}'s shadowed shrines, {pal}. Disciplined breath keeps dark whispers far away.", "NOD" } },
    grizzled = { { "say", "Shake off the hex dust and drink up in {zone}, {pal}. I will watch the stairs for wandering priests.", "NOD" } },
    humble = { { "say", "Please take all the pause you need on {zone}'s worn steps, {pal}. You have guided us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Up the carved steps into {zone}'s sanctum! Follow my lantern and unlock every ancient vault!", "CHEER" } },
    refined = { { "say", "Let us briskly conclude these dreadfully noisy blood-rites across {zone}, {pal}. Precision and grace.", "SALUTE" } },
    eccentric = { { "say", "Onward up {zone}'s altars! Let us see what glowing relics tumble loose when we topple these hex-priests!", "CHEER" } },
    zealous = { { "say", "Shatter the dark idols of {zone}! March up these cursed steps with blazing zeal and cleanse the temple!", "ROAR" } },
    grizzled = { { "say", "Push through {zone} - kick the witch-doctor casts, burn the totems, and clear the altar.", "ROAR" } },
    humble = { { "say", "I will walk right beside you up {zone}'s ancient stairs, {pal} - together we will bring peace to these stones!", "SALUTE" } },
  },
})

addVoices("scarlet", {
  social = {
    explorer = { { "say", "Look at Scarlet Monastery's vaulted cloisters and stained glass, {pal}! What a grand fortress wing to explore!", "WAVE" } },
    refined = { { "say", "Good day in Scarlet Monastery, {pal}. Crisp crimson tailoring on their banners, yet their hospitality is appalling.", "BOW" } },
    eccentric = { { "say", "Well met in Scarlet Monastery, {pal}! Have you noticed how dramatically every bell echoes down these tiled galleries?", "WAVE" } },
    zealous = { { "say", "Stand firm beneath Scarlet Monastery's crimson arches, {pal}! Blind fanaticism shall break against true conviction!", "SALUTE" } },
    grizzled = { { "say", "Scarlet Monastery halls, {pal}. Watch for runners sprinting to the next room - glad to have sharp eyes beside me.", "NOD" } },
    humble = { { "say", "Walking Scarlet Monastery's stern corridors beside companions as steady as you gives me real comfort, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate work in Scarlet Monastery, {pal}! That deed belongs straight in the grand monastery expedition log!", "CHEER" } },
    refined = { { "say", "Immaculately done in Scarlet Monastery, {pal}. Truly a masterclass in etiquette for these overwrought zealots.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheer just rattled every candle sconce down Scarlet Monastery's cloister in neat rhythm!", "LAUGH" } },
    zealous = { { "say", "True victory echoes through Scarlet Monastery's stone halls, {pal}! False pride falls before righteous might!", "CHEER" } },
    grizzled = { { "say", "Hah - clean clear in Scarlet Monastery, {pal}. Caught every runner before they could ring for backup.", "CHUCKLE" } },
    humble = { { "say", "How warm your cheer sounds beneath Scarlet Monastery's vaulted arches, {pal}! So glad to share this win.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause in this Scarlet Monastery alcove, {pal}! Take a moment while I note the patrol routes.", "NOD" } },
    refined = { { "say", "Do pause calmly along Scarlet Monastery's cloister, {pal}. Unhurried elegance always outclasses loud bluster.", "NOD" } },
    eccentric = { { "say", "Take five in Scarlet Monastery, {pal}! I am examining why their flagstones shine so brightly - fascinating polish!", "CHUCKLE" } },
    zealous = { { "say", "Regain your calm beneath Scarlet Monastery's arches, {pal}. Focused resolve cuts cleaner than wild haste.", "NOD" } },
    grizzled = { { "say", "Bandage up and drink inside Scarlet Monastery's corner, {pal}. Keep clear of the hall while patrols pass.", "NOD" } },
    humble = { { "say", "Please rest a quiet moment in Scarlet Monastery's shade, {pal}. You have handled every room with such grace.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Through the crimson arches of Scarlet Monastery! Follow my lead and uncover every chamber to the sanctum!", "CHEER" } },
    refined = { { "say", "Let us briskly show Scarlet Monastery's shrill crusaders the meaning of true discipline, {pal}.", "SALUTE" } },
    eccentric = { { "say", "Charge down Scarlet Monastery's tiled galleries! Time to see how loudly their armored champions clatter!", "CHEER" } },
    zealous = { { "say", "Strike down the blinded pride of Scarlet Monastery! March forward with blazing truth and claim these halls!", "ROAR" } },
    grizzled = { { "say", "Push into Scarlet Monastery - snare the runners, drop the monks, and sweep the cloister clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you down Scarlet Monastery's corridors, {pal} - together we will see this through!", "SALUTE" } },
  },
})

addVoices("ahnqiraj", {
  social = {
    explorer = { { "say", "Colossal sandstone obelisks and ancient tunnels in {zone}, {pal}! What a staggering forgotten empire to chart!", "WAVE" } },
    refined = { { "say", "Good evening within {zone}, {pal}. Monumental stonework, certainly, though giant buzzing insects ruin the ambiance.", "BOW" } },
    eccentric = { { "say", "Well met in {zone}, {pal}! Did you feel the obsidian statues hum right under our soles? Wild acoustic resonance!", "WAVE" } },
    zealous = { { "say", "Stand unyielding inside {zone}'s cursed vaults, {pal}! No eldritch swarm or ancient whisper shall sway our oath!", "SALUTE" } },
    grizzled = { { "say", "Hive country in {zone}, {pal}. Watch the tunnels, clear your poisons, and ignore the whispers - glad you are here.", "NOD" } },
    humble = { { "say", "Braving the eerie depths of {zone} beside companions as steadfast as you keeps my heart strong, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Monumental milestone in {zone}, {pal}! Wait till the archaeologists hear how cleanly we mapped this hive!", "CHEER" } },
    refined = { { "say", "Admirably executed within {zone}, {pal}. Poise and precision triumph even over ancient subterranean horrors.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That laugh echoed right down {zone}'s sandstone tunnels and totally baffled the hive mind!", "LAUGH" } },
    zealous = { { "say", "Righteous victory thunders through {zone}'s ancient vaults, {pal}! Let every lurking horror tremble!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook pull in {zone}, {pal}. Squashed the swarm clean and kept everyone upright.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer shines inside {zone}'s eerie halls, {pal}! Truly grateful to celebrate alongside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside these carved obelisks in {zone}, {pal}! Rest up while I sketch the winding hive tunnels ahead.", "NOD" } },
    refined = { { "say", "Do take a composed breather inside {zone}, {pal}. Shaking sand from one's boots requires unhurried dignity.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am inspecting a suspiciously iridescent scarab shell - strictly for research!", "CHUCKLE" } },
    zealous = { { "say", "Anchor your mind within {zone}'s strange hush, {pal}. Quiet faith keeps every dark murmur outside.", "NOD" } },
    grizzled = { { "say", "Drink up, check your poison antidotes, and breathe easy in {zone}, {pal}. Next chamber moves fast.", "NOD" } },
    humble = { { "say", "Please catch a gentle breath here in {zone}, {pal}. You have carried us so bravely through these tunnels.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Deeper into the ancient vaults of {zone}! Follow my compass through the sandstone and conquer the hive!", "CHEER" } },
    refined = { { "say", "Let us briskly exterminate these dreadfully intrusive hive-lords across {zone}, {pal}. Tidy spreads, please.", "SALUTE" } },
    eccentric = { { "say", "Charge into {zone}'s tunnels! Let us test how fast giant obsidian statues crumble under eccentric teamwork!", "CHEER" } },
    zealous = { { "say", "Purge the eldritch hive of {zone}! Advance with blazing conviction and silence the darkness beneath!", "ROAR" } },
    grizzled = { { "say", "Push into {zone} - watch the corners, spread clean on the pull, and crush the next swarm.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you through {zone}'s depths, {pal} - together no darkness can break us!", "SALUTE" } },
  },
})

addVoices("haunted", {
  social = {
    explorer = { { "say", "Look at the pale mist rolling over {zone}'s ruined watchtowers, {pal}! Every crooked lane holds forgotten history!", "WAVE" } },
    refined = { { "say", "Good evening in {zone}, {pal}. Dreadfully damp fog and gloomy scenery, yet fine company elevates any landscape.", "BOW" } },
    eccentric = { { "say", "Well met across {zone}, {pal}! Have you noticed how pale fireflies here blink in prime-number intervals? Curious!", "WAVE" } },
    zealous = { { "say", "Stand unbroken across the blighted soil of {zone}, {pal}! Our bright resolve cuts straight through this shadow!", "SALUTE" } },
    grizzled = { { "say", "Haunted ground in {zone}, {pal}. Keep your lantern high and watch the treeline - good having you on this road.", "NOD" } },
    humble = { { "say", "Walking the misty roads of {zone} beside someone as warm as you makes the shadows feel far less bleak, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Brilliant triumph out here in {zone}, {pal}! I am marking this misty ridge as a proud expedition milestone!", "CHEER" } },
    refined = { { "say", "Splendidly carried off in {zone}, {pal}. Truly a beam of cultured charm piercing this dreary fog.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheerful laugh just made three spooky owls in {zone} blink in utter astonishment!", "LAUGH" } },
    zealous = { { "say", "Righteous joy rings clear across {zone}'s gloom, {pal}! No creeping blight can silence triumphant hearts!", "CHEER" } },
    grizzled = { { "say", "Hah - sharp work on {zone}'s road, {pal}. Always nice taking a clean win out in dead country.", "CHUCKLE" } },
    humble = { { "say", "How brightly your cheer warms even {zone}'s chill fog, {pal}! So glad to share this trail with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Wise pause beside this milestone in {zone}, {pal}! Catch your breath while I check our compass through the mist.", "NOD" } },
    refined = { { "say", "Do pause calmly along {zone}'s road, {pal}. Even haunted countryside deserves measured pace and dry cuffs.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am bottling a wisp of glowing mist for later study - totally harmless!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart amid {zone}'s twilight fog, {pal}. Calm devotion outlasts every lurking shadow.", "NOD" } },
    grizzled = { { "say", "Mend up and drink by the road in {zone}, {pal}. I will watch the fog line until you are ready.", "NOD" } },
    humble = { { "say", "Please rest gently here in {zone}, {pal}. These are weary lanes, and you have earned it.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into the mist of {zone}! Follow my lantern, clear the blighted ridges, and reclaim the road!", "CHEER" } },
    refined = { { "say", "Let us briskly disperse these ghastly prowlers lurking across {zone}, {pal}. Crisp, spotless work.", "SALUTE" } },
    eccentric = { { "say", "Onward through {zone}'s fog! Time to see how fast haunted shadows scatter when bright sparks arrive!", "CHEER" } },
    zealous = { { "say", "Purge every creeping blight from {zone}! March forward with blazing courage and cleanse this soil!", "ROAR" } },
    grizzled = { { "say", "Move out along {zone}'s treeline - check the brush, hit fast, and leave nothing hostile behind.", "ROAR" } },
    humble = { { "say", "I will walk faithfully beside you across {zone}, {pal} - together we will bring light back to these woods!", "SALUTE" } },
  },
})

addVoices("snow", {
  social = {
    explorer = { { "say", "What crisp alpine vistas across {zone}, {pal}! Fresh powder, clear ridges, and endless mountain passes to chart!", "WAVE" } },
    refined = { { "say", "Good day amidst {zone}'s frost, {pal}. Brisk enough to chill the champagne, yet the snowy peaks look positively regal.", "BOW" } },
    eccentric = { { "say", "Hello in {zone}, {pal}! Have you noticed snow crunches at a higher pitch above the tree line? Fascinating!", "WAVE" } },
    zealous = { { "say", "Stand fierce against {zone}'s winter gale, {pal}! Burning conviction warms us better than any hearth!", "SALUTE" } },
    grizzled = { { "say", "Cold trail in {zone}, {pal}. Check your boot grip and keep your gloves dry - good seeing a steady ally out here.", "NOD" } },
    humble = { { "say", "Walking {zone}'s bright snowy ridges beside someone as warm-hearted as you takes the chill right away, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand summit triumph across {zone}, {pal}! Wait till I ink that victory onto my alpine route map!", "CHEER" } },
    refined = { { "say", "Bravo in {zone}, {pal}. Executing such polished flair amidst knee-deep snowdrifts is truly enviable.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-hoo, {pal}! That joyful laugh just shook sparkling snow-dust off four pines across {zone}!", "LAUGH" } },
    zealous = { { "say", "Victory blazes bright across {zone}'s frozen slopes, {pal}! No winter chill can dim our triumph!", "CHEER" } },
    grizzled = { { "say", "Hah - solid march across {zone}, {pal}. Clean work keeps the blood warm better than heavy furs.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to celebrate together beneath {zone}'s winter sky, {pal}! Your skill truly shines.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart stop out of {zone}'s ridge wind, {pal}! Warm your hands while I ink our mountain trail markers.", "NOD" } },
    refined = { { "say", "Do pause gracefully in the shelter of {zone}'s pines, {pal}. One should never rush recklessly over glare ice.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am sketching three extraordinarily symmetrical snowflakes before they melt!", "CHUCKLE" } },
    zealous = { { "say", "Gather your warmth and resolve here in {zone}, {pal}. Steady breath endures the harshest winter pass.", "NOD" } },
    grizzled = { { "say", "Step behind the snowdrift in {zone}, thaw your fingers, and drink up, {pal}. Watch the ice.", "NOD" } },
    humble = { { "say", "Please take a cozy breather out of {zone}'s chill, {pal}. Nobody should hurry through snow like this.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Up the snowy ridges of {zone}! Follow my tracks through the powder and conquer the pass!", "CHEER" } },
    refined = { { "say", "Let us briskly clear these unruly mountain foes from {zone}'s slopes, {pal}. Mind the footing.", "SALUTE" } },
    eccentric = { { "say", "Charge across {zone}'s drifts! Time to test how swiftly foes tumble when we strike from fresh snow!", "CHEER" } },
    zealous = { { "say", "Advance through {zone}'s winter fury! Let blazing resolve melt every obstacle standing in our path!", "ROAR" } },
    grizzled = { { "say", "Push across {zone}'s frost - keep solid boots on the ice, hit sharp, and take the high ridge.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through {zone}'s snows, {pal} - together we will weather every storm!", "SALUTE" } },
  },
})

addVoices("desert", {
  social = {
    explorer = { { "say", "Look at those sun-carved mesas stretching across {zone}, {pal}! Endless horizons and buried ruins waiting to be mapped!", "WAVE" } },
    refined = { { "say", "Good day under {zone}'s blazing sky, {pal}. Dramatic golden expanses, though sand has zero respect for fine boots.", "BOW" } },
    eccentric = { { "say", "Well met in {zone}, {pal}! Have you watched heat mirages turn distant rocks into floating castles? Simply marvelous!", "WAVE" } },
    zealous = { { "say", "Stand unbroken beneath {zone}'s scorching sun, {pal}! Hard sands only forge fiercer determination!", "SALUTE" } },
    grizzled = { { "say", "Dry miles across {zone}, {pal}. Ration your canteen and watch the dunes - glad to have reliable company out here.", "NOD" } },
    humble = { { "say", "Crossing {zone}'s wide, dusty miles beside a companion as kind as you makes each one feel lighter, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid victory across {zone}'s dunes, {pal}! That milestone deserves gold ink on our whole desert chart!", "CHEER" } },
    refined = { { "say", "Superbly handled in {zone}, {pal}. Maintaining cool aristocratic grace under desert sun is rare indeed.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheer carried clear across {zone}'s canyons and made a lizard do a tiny victory hop!", "LAUGH" } },
    zealous = { { "say", "Triumph rings fierce across {zone}'s sun-baked plains, {pal}! No harsh desert can halt resolute hearts!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp job out here in {zone}, {pal}. Beat the heat and beat the fight without breaking stride.", "CHUCKLE" } },
    humble = { { "say", "Sharing such bright cheer across {zone}'s open sands refreshes me more than cold water, {pal}!", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart shade pause here in {zone}, {pal}! Top off your water while I check our bearings toward the next mesa.", "NOD" } },
    refined = { { "say", "Do pause calmly in the lee of {zone}'s rocks, {pal}. Only the reckless hurry beneath a blazing sun.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am examining why desert quartz pebbles sing faintly when the dry breeze hits!", "CHUCKLE" } },
    zealous = { { "say", "Drink deep and steady your spirit in {zone}, {pal}. Endurance in the heat builds unstoppable resolve.", "NOD" } },
    grizzled = { { "say", "Grab shade, drink water, and shake the grit out of your boots in {zone}, {pal}. I will watch the dunes.", "NOD" } },
    humble = { { "say", "Please rest a while and drink some water here in {zone}, {pal}. You have earned it.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Over the high dunes of {zone}! Follow my compass across the mesas and sweep the sands clean!", "CHEER" } },
    refined = { { "say", "Let us briskly settle matters with the unruly prowlers of {zone}, {pal}. Swift, clean, minimal dust.", "SALUTE" } },
    eccentric = { { "say", "Charge across {zone}'s red sand! Time to kick up a whirlwind of dazzling desert experimentation!", "CHEER" } },
    zealous = { { "say", "March fierce across {zone}'s scorching wastes! Break every enemy lurking behind these dunes!", "ROAR" } },
    grizzled = { { "say", "Take the high ridge in {zone} - keep the sun behind us, strike hard, and end the fight fast.", "ROAR" } },
    humble = { { "say", "I will stand right beside you across {zone}'s sands, {pal} - together we can conquer any trail!", "SALUTE" } },
  },
})

addVoices("jungle", {
  social = {
    explorer = { { "say", "What lush, untamed canopy overhead in {zone}, {pal}! Ancient vines, hidden ruins, and exotic trails everywhere!", "WAVE" } },
    refined = { { "say", "Good day beneath {zone}'s canopy, {pal}. Dreadfully humid for tailored cloth, yet the emerald foliage is stunning.", "BOW" } },
    eccentric = { { "say", "Hello in {zone}, {pal}! I just spotted a luminescent tree-frog that blinked back in perfect rhythm - extraordinary!", "WAVE" } },
    zealous = { { "say", "Stay fierce beneath the tangled boughs of {zone}, {pal}! Neither prowling beast nor hidden ambush breaks our stride!", "SALUTE" } },
    grizzled = { { "say", "Thick brush in {zone}, {pal}. Watch the bushes, check for stealthed cats, and keep steel loose - glad you are here.", "NOD" } },
    humble = { { "say", "Trekking through {zone}'s emerald wilds beside a partner as dependable as you feels truly wonderful, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Capital triumph in {zone}'s wilds, {pal}! That expedition win deserves a bold star on my jungle chart!", "CHEER" } },
    refined = { { "say", "Exquisitely done in {zone}, {pal}. Carrying off such effortless elegance amidst jungle vines is remarkable.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That laugh just sent a whole flock of bright parrots wheeling across {zone}'s treetops!", "LAUGH" } },
    zealous = { { "say", "Victory roars louder than the beasts of {zone}, {pal}! True courage masters every untamed wild!", "CHEER" } },
    grizzled = { { "say", "Hah - clean work under {zone}'s leaves, {pal}. Caught the ambush before it sprang and dropped them neat.", "CHUCKLE" } },
    humble = { { "say", "How joyful it feels to celebrate beneath {zone}'s lush canopy with you, {pal}! Your calm skill shines bright.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Good breather in this clear glade of {zone}, {pal}! Rest up while I sketch the vine bridges and river bends.", "NOD" } },
    refined = { { "say", "Do pause calmly in {zone}'s cool shade, {pal}. Unhurried grace keeps one spotless even in wild brush.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am cataloging three peculiar spotted ferns - promise none of them bite!", "CHUCKLE" } },
    zealous = { { "say", "Catch your breath beneath {zone}'s towering boughs, {pal}. Quiet focus sharpens every strike on the trail.", "NOD" } },
    grizzled = { { "say", "Shake the mud off, drink up, and stay off the tall grass in {zone}, {pal}. I am watching the bushes.", "NOD" } },
    humble = { { "say", "Please take a peaceful pause under {zone}'s green leaves, {pal}. The wilds will still be here after.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Cut through the emerald trails of {zone}! Follow my compass and claim every hidden clearing ahead!", "CHEER" } },
    refined = { { "say", "Let us briskly tame these terribly ill-mannered prowlers across {zone}, {pal}. Crisp, neat footwork.", "SALUTE" } },
    eccentric = { { "say", "Charge into {zone}'s foliage! Time to see how fast jungle ambushers scatter when we surprise them first!", "CHEER" } },
    zealous = { { "say", "Push unstoppable through {zone}'s dense wilds! Sweep every threat off the trail with blazing heart!", "ROAR" } },
    grizzled = { { "say", "Move through {zone} - watch the flanks, flush out the prowlers, and hold the trail tight.", "ROAR" } },
    humble = { { "say", "I will guard your flank through {zone}'s wilds, {pal} - together we will safely clear every path!", "SALUTE" } },
  },
})

addVoices("volcanic", {
  social = {
    explorer = { { "say", "Look at those smoking obsidian crags across {zone}, {pal}! Raw volcanic geology right beneath our boots!", "WAVE" } },
    refined = { { "say", "Good day upon {zone}'s scorched ridges, {pal}. Dreadfully sooty air, yet the dramatic cinder skies hold stark grandeur.", "BOW" } },
    eccentric = { { "say", "Well met in {zone}, {pal}! Did you see that cinder vent puff a perfect smoke ring? Spectacular geothermal whimsy!", "WAVE" } },
    zealous = { { "say", "Stand unyielding upon {zone}'s charred rock, {pal}! Flame and ash only temper the steel of true crusaders!", "SALUTE" } },
    grizzled = { { "say", "Scorched country in {zone}, {pal}. Watch the fissures, check your boots, and keep sharp - glad you are with me.", "NOD" } },
    humble = { { "say", "Walking {zone}'s fiery ridges beside someone as steady as you turns harsh ash into warm fellowship, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Blazing triumph across {zone}'s craters, {pal}! That win goes straight into my volcanic expedition journal!", "CHEER" } },
    refined = { { "say", "Splendidly managed in {zone}, {pal}. Effortless composure even with volcanic embers drifting overhead.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That victory cheer just rattled loose a shower of shiny black obsidian sparks across {zone}!", "LAUGH" } },
    zealous = { { "say", "Righteous glory burns brighter than {zone}'s molten vents, {pal}! Let every dark foe hear our roar!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job on {zone}'s ash fields, {pal}. Kept your boots out of the cracks and handled business.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer glows over {zone}'s dark ridges, {pal}! Truly proud to walk beside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause on cool basalt here in {zone}, {pal}! Hydrate while I chart a clean path around the ash vents.", "NOD" } },
    refined = { { "say", "Do pause calmly clear of {zone}'s cinders, {pal}. Dusting soot from one's sleeves merits a civilized moment.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am testing whether warm volcanic pumice really floats in a canteen!", "CHUCKLE" } },
    zealous = { { "say", "Steady your breath amid {zone}'s drifting ash, {pal}. Calm hearts endure the fiercest furnace.", "NOD" } },
    grizzled = { { "say", "Step off the hot rock, drink water, and patch up in {zone}, {pal}. I will watch the ash ridges.", "NOD" } },
    humble = { { "say", "Please catch a quiet breather here in {zone}, {pal}. These are hard ridges, and you have earned it.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Over the obsidian crags of {zone}! Follow my lead across the ridges and conquer every fissure!", "CHEER" } },
    refined = { { "say", "Let us briskly clear these unruly ash-born foes from {zone}'s trails, {pal}. Crisp, spotless execution.", "SALUTE" } },
    eccentric = { { "say", "Charge across {zone}'s glowing craters! Time to make volcanic sparks fly in the name of bold curiosity!", "CHEER" } },
    zealous = { { "say", "Storm the scorched ridges of {zone}! Forge glorious victory through smoke, stone, and blazing fire!", "ROAR" } },
    grizzled = { { "say", "Push across {zone}'s slag - hold the high rock, strike sharp, and sweep the ridge clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you across {zone}'s embers, {pal} - together we will prevail over the heat!", "SALUTE" } },
  },
})

-- ========================================================== ROUND 2: OUTDOOR ZONES ==
-- One key per formerly unclassified outdoor zone. Each carries the default "jovial" voice for every group (so every
-- voice works through V.zoneLines' near-voice/default fallback) plus a few lines in honorable / mystic / grim.

ZL.LINES.mulgore = {
  social = {
    jovial = {
      { "say", "Well met on the plains of Mulgore, {pal}! Mind the plainstriders - they run faster than they look.", "WAVE" },
      { "emote", "gestures toward the Red Rocks and Bloodhoof Village. \"Good grazing and good company out here!\"", "WAVE" },
      { "say", "Hail, {pal}! Bloodhoof Village is a short ride off if you need a rest and a warm meal.", "NOD" },
    },
    honorable = {
      { "say", "Walk well across Mulgore, {pal}. The Earthmother guards these hills, and the Bloodhoof welcome every traveler.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the plainstriders are squawking along to that one, {pal}!", "LAUGH" },
      { "emote", "stomps a boot like a drumbeat on the red earth. \"That earns a Mulgore-sized whoop!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}! Rest a while on these soft hills - Mulgore does not hurry anybody.", "NOD" },
      { "emote", "settles on a flat stone near the Winterhoof Water Well. \"Plenty of fresh water and no hurry.\"", "NOD" },
    },
    mystic = {
      { "say", "The Earthmother's peace lies thick over Mulgore, {pal}. Rest easy; the land keeps watch.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward through the grass, {pal}! The Venture Co. diggers and Palemane gnolls will not chase themselves off!", "ROAR" },
      { "emote", "hefts a weapon toward Palemane Rock. \"Time to teach those gnolls some manners!\"", "CHEER" },
      { "say", "Forward, {pal}! The Bristleback quilboar will learn what the Mulgore plains can do!", "SALUTE" },
    },
    grim = {
      { "say", "Prairie wolves and quilboar raiders thin these hills. Strike fast and leave nothing for the scavengers.", "ROAR" },
    },
  },
}

ZL.LINES.elwynn = {
  social = {
    jovial = {
      { "say", "Well met in Elwynn Forest, {pal}! Goldshire is a short walk if you want a mug and a meal.", "WAVE" },
      { "emote", "gestures down the road toward the gates of Stormwind. \"Good roads, good folk, and not too many Defias.\"", "WAVE" },
      { "say", "Northshire Abbey welcomes every traveler, {pal} - Elwynn is a kind place to walk.", "NOD" },
    },
    honorable = {
      { "say", "Walk safely in Elwynn, {pal}. The Stormwind guard keeps these roads, and honor keeps the guard.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even Hogger would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee beside Crystal Lake. \"Eastvale would be talking about that one for a week!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest among the Maclure vineyards or beside Crystal Lake - Elwynn is gentle.", "NOD" },
      { "emote", "settles comfortably beside a quiet Elwynn trail. \"Plenty of shade and no Defias in sight.\"", "NOD" },
    },
    mystic = {
      { "say", "The forest of Elwynn hums with an old, gentle peace, {pal}. Rest here awhile.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Defias, the gnolls, and old Hogger will not clear themselves!", "CHEER" },
      { "emote", "unslings a weapon near the Fargodeep Mine. \"Time to send the Brotherhood packing!\"", "ROAR" },
      { "say", "Charge down the Goldshire road, {pal}! Elwynn's bandits are about to learn a hard lesson!", "ROAR" },
    },
    grim = {
      { "say", "Kobolds in the mines, bandits on the road, and gnolls in the hills. Strike fast and keep Elwynn safe.", "ROAR" },
    },
  },
}

ZL.LINES.teldrassil = {
  social = {
    jovial = {
      { "say", "Well met in Teldrassil, {pal}! Dolanaar is a short walk along the roots of the great tree.", "WAVE" },
      { "emote", "gestures up the vast trunk of the great tree. \"Teldrassil's boughs hold whole villages - Dolanaar, Starbreeze, Rut'theran.\"", "NOD" },
      { "say", "Hail, {pal}! Shadowglen lies close and the great tree keeps watch over every road.", "NOD" },
    },
    honorable = {
      { "say", "Walk gently, {pal}. Teldrassil is young and cherished, and every traveler is a guest of Dolanaar.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the owlbeasts would hoot at that one, {pal}!", "LAUGH" },
      { "emote", "grins beneath the great boughs. \"Lake Al'Ameth could not hold in a laugh like that!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest by the Pools of Arlithrien - Teldrassil does not hurry anyone.", "NOD" },
      { "emote", "settles on a mossy root by the water. \"Quiet bark, still water, and no hurry.\"", "NOD" },
    },
    mystic = {
      { "say", "The great tree hums with an old, gentle song, {pal}. Rest here and let it fill you.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Gnarlpine furbolgs and the twisted creatures of Teldrassil will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon near Ban'ethil Barrow Den. \"Time to drive out the Gnarlpine!\"", "ROAR" },
      { "say", "Forward through the boughs, {pal}! Let the guardians of the great tree hear us coming!", "ROAR" },
    },
    grim = {
      { "say", "Gnarlpine furbolgs and twisted wildlife skulk among the roots. Strike fast and keep Teldrassil safe.", "ROAR" },
    },
  },
}

ZL.LINES.westfall = {
  social = {
    jovial = {
      { "say", "Well met in Westfall, {pal}! Sentinel Hill is a short walk if you want news of the Defias.", "WAVE" },
      { "emote", "gestures along the golden wheat toward Sentinel Hill. \"Good farmland - when the harvest golems behave.\"", "NOD" },
      { "say", "Hail, {pal}! The farms of Westfall feed half of Stormwind - mind the harvest golems.", "NOD" },
    },
    honorable = {
      { "say", "Walk safely in Westfall, {pal}. The watch on Sentinel Hill has seen hard days, and honors every traveler.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the harvest golems are clanking along to that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee beside a wheat field. \"Moonbrook would be talking about that one for a week!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest near the Westfall lighthouse - the sea air is kind to a worn traveler.", "NOD" },
      { "emote", "settles on a hay bale at Saldean's farm. \"Quiet wheat, quiet fields.\"", "NOD" },
    },
    mystic = {
      { "say", "The wheat of Westfall whispers an old, tired song, {pal}. Rest, and let it soothe you.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Defias and the Dagger Hills bandits will not clear themselves!", "CHEER" },
      { "emote", "unslings a weapon toward the Jangolode Mine. \"Time to send the Defias packing!\"", "ROAR" },
      { "say", "Charge through the wheat, {pal}! Westfall's bandits are about to learn a hard lesson!", "ROAR" },
    },
    grim = {
      { "say", "Defias bandits, gnolls, and runaway harvest golems. Strike fast and keep Westfall's farms safe.", "ROAR" },
    },
  },
}

ZL.LINES.lochmodan = {
  social = {
    jovial = {
      { "say", "Well met in Loch Modan, {pal}! Thelsamar is a short walk and the dam is a sight to see.", "WAVE" },
      { "emote", "gestures toward the Stonewrought Dam across the water. \"Dwarven engineering at its finest!\"", "NOD" },
      { "say", "Hail, {pal}! Loch Modan is quiet by dwarven standards - just mind the troggs.", "NOD" },
    },
    honorable = {
      { "say", "Walk well, {pal}. The folk of Thelsamar have held Loch Modan against troggs and worse, and honor every traveler.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the troggs would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a boot in the dust beside the loch. \"Thelsamar would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beside the loch - Loch Modan is calm for now.", "NOD" },
      { "emote", "settles on a flat stone by the water. \"Quiet loch, quiet hills.\"", "NOD" },
    },
    mystic = {
      { "say", "The still water of Loch Modan holds an old, stony patience, {pal}. Rest here awhile.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The troggs of Dun Algaz and the Mo'grosh ogres will not clear themselves!", "CHEER" },
      { "emote", "hefts a weapon toward Algaz Station. \"Time to drive back the troggs!\"", "ROAR" },
      { "say", "Charge, {pal}! Loch Modan's stoutest defenders hold the line - stand with them!", "SALUTE" },
    },
    grim = {
      { "say", "Troggs in the mines, ogres in the hills. Strike fast and keep the dam safe.", "ROAR" },
    },
  },
}

ZL.LINES.darkshore = {
  social = {
    jovial = {
      { "say", "Well met on the Darkshore, {pal}! The lights of Auberdine are a welcome sight along this rough coast.", "WAVE" },
      { "emote", "gestures along the long coast road. \"Auberdine, Cliffspring, and Mathystra - all a fair walk apart.\"", "NOD" },
      { "say", "Hail, {pal}! The Darkshore is quiet but watchful - Auberdine welcomes every traveler.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe on the Darkshore, {pal}. The ruins of Mathystra remind us that no peace lasts without care.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Murkgill murlocs would blink at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee along the cold shore. \"The Cliffspring River would laugh at that one!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beside the water near Auberdine - the Darkshore tide is patient.", "NOD" },
      { "emote", "settles on a driftwood log along the shore. \"Slow tide, soft stone.\"", "NOD" },
    },
    mystic = {
      { "say", "The Darkshore holds ancient sorrows, {pal}, but also quiet peace. Rest, and let both pass.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The furbolgs of the Grove of the Ancients and the Twilight's Hammer lurk along this coast!", "CHEER" },
      { "emote", "draws a weapon toward the ruins of Mathystra. \"Time to drive them back!\"", "ROAR" },
      { "say", "Charge, {pal}! The corrupted wildlife of the Darkshore will not clear itself!", "ROAR" },
    },
    grim = {
      { "say", "Corrupted furbolgs, murlocs, and cultists along the coast. Strike fast and keep Auberdine safe.", "ROAR" },
    },
  },
}

ZL.LINES.redridge = {
  social = {
    jovial = {
      { "say", "Well met in Redridge, {pal}! Lakeshire is a short walk and the lake bridge is a fine place to rest.", "WAVE" },
      { "emote", "gestures along the red cliffs of the canyon. \"Lakeshire, Stonewatch, and the Blackrock threat - all a fair walk apart.\"", "NOD" },
      { "say", "Hail, {pal}! Redridge's red hills and Lake Everstill are a fine sight - just mind the Blackrock orcs.", "NOD" },
    },
    honorable = {
      { "say", "Walk well, {pal}. The watch of Lakeshire and Stonewatch Keep have held Redridge against orcs and gnolls alike.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Redridge gnolls would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee beside Lake Everstill. \"Lakeshire would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beside Lake Everstill - Redridge is calm enough for now.", "NOD" },
      { "emote", "settles on a flat rock by the shore. \"Quiet water, red cliffs, and no orcs in sight.\"", "NOD" },
    },
    mystic = {
      { "say", "The red hills of Redridge hold old battles and older peace, {pal}. Rest here awhile.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Blackrock orcs and the Redridge gnolls will not clear themselves!", "CHEER" },
      { "emote", "unslings a weapon toward Render's Valley. \"Time to hold the line for Lakeshire!\"", "ROAR" },
      { "say", "Charge, {pal}! Stonewatch needs every blade against the Blackrock tide!", "ROAR" },
    },
    grim = {
      { "say", "Blackrock orcs in the valley, gnolls in the hills. Strike fast and hold the Lakeshire road.", "ROAR" },
    },
  },
}

ZL.LINES.stonetalon = {
  social = {
    jovial = {
      { "say", "Well met in the Stonetalon Mountains, {pal}! Sun Rock Retreat is a short climb from here.", "WAVE" },
      { "emote", "gestures up the sheer cliffs. \"Windshear Crag, the Charred Vale, and Sun Rock - Stonetalon has plenty to see.\"", "NOD" },
      { "say", "Hail, {pal}! Stonetalon's cliffs are high and the roads are narrow - watch your step.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe, {pal}. The tauren of Sun Rock Retreat hold these heights, and the Venture Co. fells trees by the thousand.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the harpies would pause at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee on the cliff path. \"Sun Rock Retreat would laugh at that one for a week!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest on a quiet ledge - Stonetalon is peaceful when the loggers are not.", "NOD" },
      { "emote", "settles on a flat boulder. \"High country, hard stone, and no hurry.\"", "NOD" },
    },
    mystic = {
      { "say", "The cliffs of Stonetalon hold the old patience of stone, {pal}. Rest here and let it settle.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Venture Co. loggers and the harpies of Windshear Crag will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon toward the Charred Vale. \"Time to drive back the raiders!\"", "ROAR" },
      { "say", "Charge, {pal}! Stonetalon's cliffs will not defend themselves!", "ROAR" },
    },
    grim = {
      { "say", "Loggers in the woods, harpies on the cliffs, and worse in the Charred Vale. Strike fast and mind the ledges.", "ROAR" },
    },
  },
}

ZL.LINES.wetlands = {
  social = {
    jovial = {
      { "say", "Well met in the Wetlands, {pal}! Menethil Harbor is a short walk if you want a boat or a meal.", "WAVE" },
      { "emote", "gestures along the long Thandol Span. \"A fine bridge, that - and a fine view of the marsh.\"", "NOD" },
      { "say", "Hail, {pal}! The Wetlands are damp, but the folk of Menethil are warm.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe, {pal}. The Menethil guard watches the bog and the shadow of Grim Batol beyond.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the crocolisks would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee on the damp boards. \"Menethil Harbor would laugh at that one for a week!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest on a dry bank - the Wetlands are damp but quiet.", "NOD" },
      { "emote", "settles on a dry rock above the bog. \"Soft water, slow current.\"", "NOD" },
    },
    mystic = {
      { "say", "The Wetlands hold old, slow secrets, {pal}. Rest here and let the water carry them.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Dragonmaw orcs and the crocolisks of the Wetlands will not clear themselves!", "CHEER" },
      { "emote", "unslings a weapon toward Grim Batol. \"Time to drive the Dragonmaw back!\"", "ROAR" },
      { "say", "Charge, {pal}! Menethil's walls need every blade against the Dragonmaw!", "ROAR" },
    },
    grim = {
      { "say", "Dragonmaw orcs, crocolisks, and the dragon's shadow over Grim Batol. Strike fast and hold the line.", "ROAR" },
    },
  },
}

ZL.LINES.hillsbrad = {
  social = {
    jovial = {
      { "say", "Well met in the Hillsbrad Foothills, {pal}! Tarren Mill and Southshore are an angry pair of neighbors - mind both.", "WAVE" },
      { "emote", "gestures toward the orchards and apple fields. \"Hillsbrad's farms feed far more than they let on.\"", "NOD" },
      { "say", "Hail, {pal}! Durnholde Keep still looms over the hills - and so does the Syndicate.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe, {pal}. Tarren Mill and Southshore have long watched each other across these hills, and both honor travelers.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Syndicate rogues would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee in the Hillsbrad fields. \"Southshore and Tarren Mill would toast that one for a week!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest in the orchards - Hillsbrad is gentle, apart from the bandits.", "NOD" },
      { "emote", "settles beneath an apple tree. \"Fruit on the branch and no rush.\"", "NOD" },
    },
    mystic = {
      { "say", "Hillsbrad's old hills remember wars before and after Durnholde, {pal}. Rest here and let them pass.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Syndicate and the Alterac raiders of the Hillsbrad hills will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon toward Durnholde Keep. \"Time to drive back the Syndicate!\"", "ROAR" },
      { "say", "Charge, {pal}! Hillsbrad's farms will not defend themselves!", "ROAR" },
    },
    grim = {
      { "say", "Syndicate rogues, Alterac raiders, and old grudges between mill and shore. Strike fast and keep your back to a wall.", "ROAR" },
    },
  },
}

ZL.LINES.arathi = {
  social = {
    jovial = {
      { "say", "Well met in the Arathi Highlands, {pal}! Hammerfall and Refuge Pointe both welcome travelers - just not each other.", "WAVE" },
      { "emote", "gestures toward the ruined towers of Stromgarde. \"Old Arathor's kingdom, and the Witherbark still wander its hills.\"", "NOD" },
      { "say", "Hail, {pal}! Arathi's open plains and the Circle of Binding make quite a landscape.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe, {pal}. The highlands carry the memory of Stromgarde, and Hammerfall and Refuge Pointe both welcome travelers.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Witherbark trolls would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee along the road to Thoradin's Wall. \"Arathi would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest near the Circle of Binding - the old magic is quiet for now.", "NOD" },
      { "emote", "settles on a flat rock in the highlands. \"Long grass, old stone.\"", "NOD" },
    },
    mystic = {
      { "say", "The old binding magic sleeps beneath the highlands, {pal}. Rest here and let the land keep it.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Witherbark trolls and the Boulderfist ogres will not clear themselves!", "CHEER" },
      { "emote", "unslings a weapon toward the walls of Stromgarde. \"Time to drive back the invaders!\"", "ROAR" },
      { "say", "Charge, {pal}! Hammerfall and Refuge Pointe both need every blade!", "ROAR" },
    },
    grim = {
      { "say", "Witherbark trolls in the hills, ogres in the ruins, and Stromgarde's ghosts on the walls. Strike fast.", "ROAR" },
    },
  },
}

ZL.LINES.hinterlands = {
  social = {
    jovial = {
      { "say", "Well met in the Hinterlands, {pal}! Aerie Peak and Revantusk Village are a good walk apart - take your pick.", "WAVE" },
      { "emote", "gestures up at a Wildhammer gryphon circling Aerie Peak. \"Proud beasts, those gryphons.\"", "NOD" },
      { "say", "Hail, {pal}! The Hinterlands are wild and green - mind the Vilebranch trolls near Jintha'Alor.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe, {pal}. The Wildhammer of Aerie Peak and the Revantusk of the forest both hold these heights.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Vilebranch trolls would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee beneath the tall trees. \"Revantusk Village would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beneath the tall trees - the Hinterlands are kind to quiet travelers.", "NOD" },
      { "emote", "settles on a mossy root away from the Altar of Zul. \"Soft earth, quiet leaves, and no rush.\"", "NOD" },
    },
    mystic = {
      { "say", "The Altar of Zul hums with an old, dangerous power, {pal}. Rest elsewhere, and let it be.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Vilebranch trolls and the wild beasts of the Hinterlands will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon toward Jintha'Alor. \"Time to drive back the Vilebranch!\"", "ROAR" },
      { "say", "Charge, {pal}! The gryphons of Aerie Peak will cheer us on from above!", "ROAR" },
    },
    grim = {
      { "say", "Vilebranch trolls in the temples, beasts in the thickets, and the Altar of Zul over it all. Strike fast.", "ROAR" },
    },
  },
}

ZL.LINES.azshara = {
  social = {
    jovial = {
      { "say", "Well met in Azshara, {pal}! Valormok and Talrendis Point both welcome travelers - just not each other.", "WAVE" },
      { "emote", "gestures toward the Ruins of Eldarath on the coast. \"Highborne stone and naga tide - Azshara has seen everything.\"", "NOD" },
      { "say", "Hail, {pal}! Azshara's long coast and old ruins make a fine walk - just mind the naga.", "NOD" },
    },
    honorable = {
      { "say", "Walk safe, {pal}. These ruins were once a queen's pride, and the Highborne ghosts still watch every path.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the naga of Eldarath would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee on the Azshara shore. \"Valormok would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beside the shore - the waters of Azshara are patient.", "NOD" },
      { "emote", "settles on a weathered Highborne pillar. \"Old stone, soft tide.\"", "NOD" },
    },
    mystic = {
      { "say", "Azshara's ruins hold the long echo of the Queen's court, {pal}. Rest here and let it fade.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The naga of the Bay of Storms and the satyrs of the ruins will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon toward the Ruins of Eldarath. \"Time to drive back the Spitelash!\"", "ROAR" },
      { "say", "Charge, {pal}! Azshara's old ruins will not defend themselves!", "ROAR" },
    },
    grim = {
      { "say", "Naga in the surf, satyrs in the hills, and Highborne ghosts in the ruins. Strike fast and mind the tide.", "ROAR" },
    },
  },
}

ZL.LINES.moonglade = {
  social = {
    jovial = {
      { "say", "Well met in Moonglade, {pal}! Nighthaven and the shore of Lake Elune'ara are a peaceful place for a traveler.", "WAVE" },
      { "emote", "gestures toward the Shrine of Remulos. \"The Cenarion Circle keeps this glade, and keeps it well.\"", "NOD" },
      { "say", "Hail, {pal}! Moonglade is sacred ground - walk gently and the druids will welcome you.", "NOD" },
    },
    honorable = {
      { "say", "Walk gently, {pal}. The druids of the Cenarion Circle guard Moonglade, and honor every respectful traveler.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Moonglade druids would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee on the lakeshore. \"Nighthaven would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beside Lake Elune'ara - Moonglade is peaceful.", "NOD" },
      { "emote", "settles on a smooth stone by the water. \"Soft water, soft light.\"", "NOD" },
    },
    mystic = {
      { "say", "Moonglade hums with the old song of the Cenarion Circle, {pal}. Rest here and let it calm you.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! Moonglade's corrupted beasts will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon toward the edge of the glade. \"Time to drive back the corruption!\"", "ROAR" },
      { "say", "Charge, {pal}! The Cenarion Circle stands guard - stand with them!", "SALUTE" },
    },
    grim = {
      { "say", "Corruption creeps at the edges of Moonglade. Strike fast and keep the lake pure.", "ROAR" },
    },
  },
}

ZL.LINES.hyjal = {
  social = {
    jovial = {
      { "say", "Well met on Mount Hyjal, {pal}! Nordrassil once stood here - the whole mountain remembers.", "WAVE" },
      { "emote", "gestures toward the great tree on the summit. \"Archimonde fell at the foot of Nordrassil, and Hyjal has never forgotten.\"", "NOD" },
      { "say", "Hail, {pal}! Hyjal is old and proud - the Battle of Mount Hyjal turned the tide of the world.", "NOD" },
    },
    honorable = {
      { "say", "Walk well, {pal}. Those who fell on Hyjal gave the world another chance.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the ghosts of Hyjal would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "slaps a knee on the mountain path. \"Nordrassil would toast that one for a week!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest beneath the old tree - Hyjal remembers, and Hyjal forgives.", "NOD" },
      { "emote", "settles on a smooth root near the summit path. \"Old wood, quiet earth.\"", "NOD" },
    },
    mystic = {
      { "say", "Nordrassil's roots run deep beneath Hyjal, {pal}. Rest here and let them hold you.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The Burning Legion fell here once, and corruption will not stand a second time!", "CHEER" },
      { "emote", "draws a weapon toward the summit. \"Time to honor those who fell here!\"", "ROAR" },
      { "say", "Charge, {pal}! The old guardians of Hyjal stand with us - stand with them!", "SALUTE" },
    },
    grim = {
      { "say", "Fel corruption lingers on Hyjal's slopes. Strike fast and make Archimonde's fall mean something.", "ROAR" },
    },
  },
}

ZL.LINES.zephras = {
  social = {
    jovial = {
      { "say", "Well met on Zephras Isle, {pal}! The wind carries every greeting a long way here.", "WAVE" },
      { "emote", "gestures along the windswept cliffs. \"Zephras Isle has welcomed travelers since before most can remember.\"", "NOD" },
      { "say", "Hail, {pal}! Hold onto your hat - the wind on Zephras Isle never rests.", "NOD" },
    },
    honorable = {
      { "say", "Walk well, {pal}. Zephras Isle is a proud and ancient home, and every traveler is a guest here.", "BOW" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! That laugh will ride the Zephras wind all the way to the shore, {pal}!", "LAUGH" },
      { "emote", "slaps a knee on a windswept ledge. \"The whole isle would toast that one!\"", "CHEER" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest out of the wind - Zephras Isle will keep.", "NOD" },
      { "emote", "settles in the lee of a worn stone. \"Good windbreak, quiet stone.\"", "NOD" },
    },
    mystic = {
      { "say", "The wind of Zephras Isle carries old songs, {pal}. Rest here and listen.", "BOW" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward, {pal}! The wild things of Zephras Isle will not clear themselves!", "CHEER" },
      { "emote", "draws a weapon along the cliff path. \"Time to hold the isle!\"", "ROAR" },
      { "say", "Charge, {pal}! Let the Zephras wind carry our resolve!", "ROAR" },
    },
    grim = {
      { "say", "Wind-cut cliffs and wilder things beyond them. Strike fast and mind the edge.", "ROAR" },
    },
  },
}

-- The Stormwind-Ironforge tram tunnel: indoor, so none of these lines names weather, sky or open-air things.
ZL.LINES.deeprun = {
  social = {
    jovial = {
      { "say", "Well met aboard the Deeprun Tram, {pal}! Hold the rail - the cars rattle at full speed.", "WAVE" },
      { "emote", "watches the lamp-lit tunnel slide past. \"Stormwind to Ironforge in no time at all.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Deeprun rats are squeaking along to that one, {pal}!", "LAUGH" },
      { "emote", "grins as the cars rattle along the rails. \"That joke belongs in the rat roundup!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "A marvel of gnome and dwarf engineering, this tram, {pal}. Sit back and enjoy the ride.", "NOD" },
      { "emote", "settles onto a tram bench as the cars rattle on. \"Easy now - the tunnel runs a good while yet.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Next stop, adventure, {pal}! Wherever the Deeprun Tram lets us off, let us make it count!", "CHEER" },
      { "emote", "braces a boot on the rattling floor. \"Rats, rails, and rough rides - bring them on!\"", "ROAR" },
    },
  },
}

-- ======================================================== ROUND 2: LEVELING DUNGEONS ==
-- One key per leveling dungeon. Every line here is indoor-safe (no sky, sun, moon, stars, weather or camp words) and
-- may talk present tense, since these keys only classify inside an instance.

ZL.LINES.ragefire = {
  social = {
    jovial = {
      { "say", "Well met in Ragefire Chasm, {pal}! Warm welcome, hot floors - mind where you step.", "WAVE" },
      { "emote", "gestures toward the glowing lava channels beneath Orgrimmar. \"Cozy little cave of Burning Blade cultists, is it not?\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Burning Blade could not keep a straight face at that one, {pal}!", "LAUGH" },
      { "emote", "grins at the glowing cavern walls. \"Taragaman can keep the fire - that one lit the whole chasm!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Find your footing on the cooler stone before the next lava channel.", "NOD" },
      { "emote", "steps back from a seeping lava vent. \"Easy does it - Bazzalan is not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward across the next lava span, {pal}! Those Burning Blade cultists in Ragefire Chasm will not clear themselves!", "CHEER" },
      { "emote", "steps eagerly onto the warm volcanic stone. \"Burning Blade, meet the Ragefire welcome committee!\"", "ROAR" },
    },
    grim = {
      { "say", "Clear the next tunnel of Burning Blade cultists and troggs in Ragefire Chasm. Watch the lava edge.", "ROAR" },
    },
  },
}

ZL.LINES.wailing = {
  social = {
    jovial = {
      { "say", "Well met in the Wailing Caverns, {pal}! Hold onto your wits - the vines down here whisper.", "WAVE" },
      { "emote", "peers along a root-choked tunnel. \"Deviate fangs and druid dreams down here - stay close!\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even Naralex's nightmare looks brighter after that one, {pal}!", "LAUGH" },
      { "emote", "grins at a pair of coiled Deviate vipers. \"Even the serpents look amused!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest a moment beside the cavern pool and let the Wailing Caverns settle.", "NOD" },
      { "emote", "lowers onto a smooth root. \"Easy now - Mutanus the Devourer keeps for later.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward down the next winding tunnel, {pal}! Watch the ledges and clear the next Wailing Caverns pack!", "CHEER" },
      { "emote", "steps forward down the vine-draped cavern tunnel. \"Next pack of vipers and raptors, step right up!\"", "ROAR" },
    },
    grim = {
      { "say", "Clear the next root-choked turn in Wailing Caverns. Watch the wandering raptors and keep moving.", "ROAR" },
    },
  },
}

ZL.LINES.deadmines = {
  social = {
    jovial = {
      { "say", "Well met in the Deadmines, {pal}! Keep an eye on the Defias miners and a hand on your purse.", "WAVE" },
      { "emote", "taps a wooden support beam in the old shafts. \"Stay sharp - VanCleef's Brotherhood owns every corner here.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even a Defias goblin would pay to hear that one, {pal}!", "LAUGH" },
      { "emote", "grins in the glow of the goblin foundry. \"Mr. Smite would stop swinging for that joke!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Take a moment on the mine rails - the Deadmines will wait.", "NOD" },
      { "emote", "leans on a rusted ore cart. \"No harm done - the Defias are not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward down the mine tunnels, {pal}! Clear the next Defias crew and keep rolling through the Deadmines!", "CHEER" },
      { "emote", "steps briskly along the timbered Deadmines rails. \"Next pack of Defias troublemakers, coming right up!\"", "ROAR" },
    },
    grim = {
      { "say", "Push through the next tunnel in the Deadmines. Watch the corners for Defias patrols and drop the casters first.", "ROAR" },
    },
  },
}

ZL.LINES.shadowfang = {
  social = {
    jovial = {
      { "say", "Well met in Shadowfang Keep, {pal}! The worgen are restless and the stones are cold - stay close.", "WAVE" },
      { "emote", "scans the dark stone halls for glowing eyes. \"Archmage Arugal's pets are everywhere in Shadowfang.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! That would make even Baron Silverlaine crack a smile, {pal}!", "LAUGH" },
      { "emote", "grins up at the cold battlements of the Keep. \"Arugal's worgen will envy that one!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest a moment on the stairs - Shadowfang Keep keeps for later.", "NOD" },
      { "emote", "steadies against a cold stone wall. \"Easy - the Silverpine worgen can wait.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward through Shadowfang Keep's stone halls, {pal}! Let us clear the next room and keep the momentum rolling!", "CHEER" },
      { "emote", "steps eagerly toward the next Shadowfang Keep archway. \"Worgen howling down the hall - let us meet them!\"", "ROAR" },
    },
    grim = {
      { "say", "Check the next doorway in Shadowfang Keep, put down the worgen pack, and keep your back to solid stone.", "ROAR" },
    },
  },
}

ZL.LINES.blackfathom = {
  social = {
    jovial = {
      { "say", "Well met in Blackfathom Deeps, {pal}! The Twilight's Hammer lurks in these drowned halls - stay close.", "WAVE" },
      { "emote", "peers into the dripping temple ruins. \"Elven stonework, naga tides - Blackfathom has seen everything.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even Aku'mai would flinch at that laugh, {pal}!", "LAUGH" },
      { "emote", "grins at the glowing blue pools. \"Gelihast would crack a fin at that one!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest a moment on dry stone while the Blackfathom waters settle.", "NOD" },
      { "emote", "pauses beside a flooded shrine. \"Steady now - Kelris and the Twilight's Hammer cultists are not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward across the sunken stonework, {pal}! Clear the next pack in Blackfathom Deeps and watch your footing!", "CHEER" },
      { "emote", "steps lightly along the slick stone beside the dark pools. \"Next room of naga and cultists - let us roll!\"", "ROAR" },
    },
    grim = {
      { "say", "Cut through the Twilight's Hammer fanatics and the naga, then end the Old God's servant in the depths. No mercy.", "ROAR" },
    },
  },
}

ZL.LINES.stockade = {
  social = {
    jovial = {
      { "say", "Well met in the Stockade, {pal}! Prison riot underway - stay close and keep your gear in hand.", "WAVE" },
      { "emote", "looks down the cell block at the empty guard posts. \"Warden is gone - the inmates run the place now.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! That would get a grin out of Bazil Thredd, {pal}, and nothing else does!", "LAUGH" },
      { "emote", "grins at the barred cells. \"Even the Defias inmates are smirking at that one!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Take a seat on the cell bench - the Stockade will keep.", "NOD" },
      { "emote", "leans against the iron bars. \"Easy - the inmates are not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward down the next cell block, {pal}! Keep the runners close and clear the Stockade corridor by corridor!", "CHEER" },
      { "emote", "steps briskly down the iron-barred hall. \"Next cell block ahead - time to put this riot down!\"", "ROAR" },
    },
    grim = {
      { "say", "Go cell by cell. Put down every rioter and Defias inmate until the Stockade is quiet again.", "ROAR" },
    },
  },
}

ZL.LINES.gnomeregan = {
  social = {
    jovial = {
      { "say", "Well met in Gnomeregan, {pal}! Mind the leper gnomes and keep clear of the radiation puddles.", "WAVE" },
      { "emote", "scans the sputtering machinery of the fallen city. \"Mekgineer Thermaplugg's handiwork is everywhere.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Crowd Pummeler would stop to grin at that, {pal}!", "LAUGH" },
      { "emote", "grins at a sputtering gnome gadget. \"Now that is a joke worth a patent!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Let the alarms quiet and rest a moment - Gnomeregan will keep.", "NOD" },
      { "emote", "steps clear of a leaking radiation vent. \"Easy - the troggs are not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward down Gnomeregan's clanking halls, {pal}! Watch for runners and alarm bots on the next pull!", "CHEER" },
      { "emote", "strides briskly down the grated Gnomeregan corridor. \"Next pack of troggs and bots - let us clear it!\"", "ROAR" },
    },
    grim = {
      { "say", "Cut down the next pack of troggs and rogue bots in Gnomeregan. Watch every fallout puddle underfoot.", "ROAR" },
    },
  },
}

ZL.LINES.razorfenkraul = {
  social = {
    jovial = {
      { "say", "Well met in Razorfen Kraul, {pal}! Thorns on every wall and quilboar around every bend - stay close.", "WAVE" },
      { "emote", "pushes aside a thorny bramble wall. \"Charlga Razorflank's quilboar own this maze.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the quilboar would squeal at that one, {pal}!", "LAUGH" },
      { "emote", "grins at the tangle of thorny vines. \"Razorfen has never heard a better joke!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest on a clear patch between the thorns - Razorfen Kraul will keep.", "NOD" },
      { "emote", "settles against a bramble-free wall. \"Easy - Charlga is not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward up the thorny ramps of Razorfen Kraul, {pal}! Watch the patrols and clear the next quilboar pack!", "CHEER" },
      { "emote", "pushes past a thorny archway with a fierce grin. \"Next bramble bend ahead - let us clear it!\"", "ROAR" },
    },
    grim = {
      { "say", "Push through the next thorny bend in Razorfen Kraul. Drop the quilboar shamans first and hold the ramp.", "ROAR" },
    },
  },
}

ZL.LINES.razorfendowns = {
  social = {
    jovial = {
      { "say", "Well met in Razorfen Downs, {pal}! Bone and cold stone everywhere - stay close to the light.", "WAVE" },
      { "emote", "peers down a bone-lined passage. \"The Scourge has crept in among the quilboar - Amnennar walks here.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the undead quilboar would crack a grin at that, {pal}!", "LAUGH" },
      { "emote", "grins at a frost-cursed skull pile. \"Amnennar the Coldbringer could use a joke like that!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest a moment on clear stone - the cold will keep.", "NOD" },
      { "emote", "pauses beside a bone-white archway. \"Easy - the Coldbringer is not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward up the bone-lined ramps of Razorfen Downs, {pal}! Clear the next pack and keep moving together!", "CHEER" },
      { "emote", "strides up the chilled passage of Razorfen Downs. \"Next pack of skeletons ahead - let us break the cold!\"", "ROAR" },
    },
    grim = {
      { "say", "Put the next pack of undead quilboar down and keep climbing through Razorfen Downs. Watch the alcoves.", "ROAR" },
    },
  },
}

ZL.LINES.uldaman = {
  social = {
    jovial = {
      { "say", "Well met in Uldaman, {pal}! Ancient titan halls and Dark Iron dwarves - stay close.", "WAVE" },
      { "emote", "traces a carved rune on a vault wall. \"The Discs of Norgannon are in here somewhere.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the stone guardians would grin at that one, {pal}!", "LAUGH" },
      { "emote", "grins at a worn titan relief. \"Archaedas would crack a smile at that one!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest on this carved ledge - Uldaman has waited ten thousand years and can wait a moment more.", "NOD" },
      { "emote", "lowers onto a worn titan stair. \"Easy - the vault will keep.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward deeper into Uldaman's carved tunnels, {pal}! Clear the next pack and watch the stone alcoves!", "CHEER" },
      { "emote", "steps briskly across Uldaman's ancient flagstones. \"Next vault room ahead - ready or not!\"", "ROAR" },
    },
    grim = {
      { "say", "Clear the next chamber of Shadowforge dwarves and troggs in Uldaman. Hold the doorway choke.", "ROAR" },
    },
  },
}

ZL.LINES.zulfarrak = {
  social = {
    jovial = {
      { "say", "Well met in Zul'Farrak, {pal}! The Sandfury have held this pyramid a long time - stay close.", "WAVE" },
      { "emote", "peers up a sandstone stair. \"Gahz'rilla stirs in the pool below - stay alert.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even Chief Ukorz Sandscalp would crack a grin at that, {pal}!", "LAUGH" },
      { "emote", "grins at a Sandfury war banner. \"Zul'Farrak has never heard a better joke!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest on the cool sandstone - Zul'Farrak will keep.", "NOD" },
      { "emote", "settles against a carved troll pillar. \"Easy - the Sandfury are not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward across the sandstone courtyard of Zul'Farrak, {pal}! Clear the next Sandfury pack and keep rolling!", "CHEER" },
      { "emote", "steps briskly across Zul'Farrak's dusty stonework. \"Next Sandfury pack ahead - let us break their line!\"", "ROAR" },
    },
    grim = {
      { "say", "Cut down the next Sandfury troll pack in Zul'Farrak. Watch the corners and take each courtyard clean.", "ROAR" },
    },
  },
}

ZL.LINES.maraudon = {
  social = {
    jovial = {
      { "say", "Well met in Maraudon, {pal}! Glowing caverns and angry centaur spirits - stay close.", "WAVE" },
      { "emote", "peers at the glowing fungus in the caves. \"Princess Theradras reigns in the depths below.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even Celebras the Cursed would perk up at that one, {pal}!", "LAUGH" },
      { "emote", "grins at a glowing crystal. \"Zaetar's spirit would smile at that one!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest a moment by the cavern stream - Maraudon will keep.", "NOD" },
      { "emote", "pauses beside a glowing pool. \"Easy - Theradras is not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward through Maraudon's glowing caverns, {pal}! Watch the patrols and clear the next winding bend!", "CHEER" },
      { "emote", "steps forward past Maraudon's glowing crystals. \"Next cavern chamber ahead - stay close and push clean!\"", "ROAR" },
    },
    grim = {
      { "say", "Clear the next cavern bend in Maraudon. Watch the ledges and drop the casters before they pull another pack.", "ROAR" },
    },
  },
}

ZL.LINES.sunkentemple = {
  social = {
    jovial = {
      { "say", "Well met in the Temple of Atal'Hakkar, {pal}! The Atal'ai trolls guard every hall - stay close.", "WAVE" },
      { "emote", "peers at a green-lit troll statue. \"Hakkar's blood runs through this temple.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even the Atal'ai priests would crack a grin at that one, {pal}!", "LAUGH" },
      { "emote", "grins at a moss-slick statue. \"Atal'Hakkar has never heard a better joke!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest a moment on this dry stair - the temple will keep.", "NOD" },
      { "emote", "pauses beside a sealed green door. \"Easy - the Avatar of Hakkar is not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward down the green-lit halls of the Sunken Temple, {pal}! Clear the next Atal'ai pack and watch the balconies!", "CHEER" },
      { "emote", "strides along the mossy stones of the Sunken Temple. \"Next Atal'ai chamber ahead - clear the way!\"", "ROAR" },
    },
    grim = {
      { "say", "Cut down the next pack of Atal'ai trolls in the Sunken Temple. Watch the ledges and silence the priests first.", "ROAR" },
    },
  },
}

ZL.LINES.diremaul = {
  social = {
    jovial = {
      { "say", "Well met in Dire Maul, {pal}! Ogres, ancient elven halls, and a warped wood - stay close.", "WAVE" },
      { "emote", "peers along the vine-draped corridors of Eldre'Thalas. \"The old halls of the Shen'dralar hold many secrets.\"", "NOD" },
    },
  },
  cheer = {
    jovial = {
      { "say", "Ha! Even a Gordok ogre would grin at that one, {pal}!", "LAUGH" },
      { "emote", "grins at a carved Highborne column. \"Eldre'Thalas has never heard a better joke!\"", "CHUCKLE" },
    },
  },
  ease = {
    jovial = {
      { "say", "All good, {pal}. Rest on a quiet library bench - Dire Maul will keep.", "NOD" },
      { "emote", "pauses beside a worn Highborne pillar. \"Easy - Immol'thar is not going anywhere.\"", "NOD" },
    },
  },
  battle = {
    jovial = {
      { "say", "Onward through Dire Maul's ancient colonnades, {pal}! Watch the roving patrols and clear the next archway!", "CHEER" },
      { "emote", "strides boldly past Dire Maul's mossy elven pillars. \"Next courtyard pack ahead - let us clear it clean!\"", "ROAR" },
    },
    grim = {
      { "say", "Clear the next corridor in Dire Maul. Watch the patrolling packs between the pillars and hold tight.", "ROAR" },
    },
  },
}

return ZL
