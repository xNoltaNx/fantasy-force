-- FantasyForce Zone-Specific Vistas & Scenic World Moments (RpVistaLines.lua):
-- Celebrates breathtaking Azeroth & WoW Forever vistas across 20 iconic outdoor regions plus a universal
-- outdoor scenic pool (154 unique hand-crafted lines across all 7 RP voices) for Set & Setting (/rp vibe).
-- Plain Lua 5.1, pure 7-bit ASCII, zero Blizzard frame/global writes, secret-value-safe, and strictly
-- outdoors/non-closed-instance so characters never admire sweeping horizons inside dungeons or raids.

local _, ns = ...
local VL = (type(ns) == "table" and ns.RpVistaLines) or {}
if type(ns) == "table" then ns.RpVistaLines = VL end

local type, ipairs, tostring = type, ipairs, tostring
local strlower, strupper, strsub = string.lower, string.upper, string.sub

VL.VOICES = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

local function isSecret(v)
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function trimStr(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cleanStr(s)
  local t = trimStr(s)
  if t == "" then return "" end
  return strlower(t)
end

local function hasAny(s, terms)
  if s == "" then return false end
  for _, term in ipairs(terms) do
    if s:find(term, 1, true) then return true end
  end
  return false
end

-- 20 iconic Azeroth & WoW Forever scenic vistas (matched subZone -> minimapZone -> zone).
VL.VISTAS = {
  {
    key = "vista_hyjal",
    label = "Mount Hyjal",
    terms = {
      "mount hyjal", "hyjal summit", "nordrassil", "summit of eternity",
      "sanctuary of malorne", "shrine of aviana", "shrine of goldrinn", "grove of aessina", "hyjal",
    },
  },
  {
    key = "vista_zephras",
    label = "Zephras Isle",
    -- not "shaper's terrace": that's the Titan dungeon in Un'Goro Crater
    terms = {
      "zephras isle", "windshaper's terrace", "windshapers terrace", "skywall", "zephras",
      "thendal village", "shen'dar village", "valanaar", "gustberry lowlands", "shadowgale forest",
    },
  },
  {
    key = "vista_riverglades",
    label = "The Riverglades",
    terms = {
      "the riverglades", "riverglades", "farholde", "powderfuse port", "powderfuse",
      "rog'mar", "rogmar", "sunnyglade", "bolder'ok", "bolderok",
    },
  },
  {
    key = "vista_shendralas",
    label = "Shen'Dralas",
    terms = {
      "shen'dralas", "shendralas", "evenshade's overlook", "evenshades overlook", "evenshade",
    },
  },
  {
    key = "vista_mulgore",
    label = "Mulgore & Thunder Bluff",
    terms = {
      "mulgore", "thunder bluff", "bloodhoof village", "red cloud mesa",
      "spirit rise", "elder rise", "hunter rise", "high mesa",
    },
  },
  {
    key = "vista_durotar_coast",
    label = "Durotar & Echo Isles",
    terms = {
      "sen'jin village", "senjin village", "echo isles", "durotar",
      "razor hill", "valley of trials", "tiragarde keep", "southfury",
    },
  },
  {
    key = "vista_barrens",
    label = "The Barrens",
    terms = {
      "the barrens", "barrens", "crossroads", "ratchet", "camp taurajo", "lushwater oasis",
    },
  },
  {
    key = "vista_nightelf_woods",
    label = "Kalimdor Ancient Woods",
    terms = {
      "ashenvale", "teldrassil", "moonglade", "darnassus", "darkshore",
      "astranaar", "auberdine", "dolanaar", "nighthaven", "shadowglen", "rut'theran",
    },
  },
  {
    key = "vista_feralas_ungoro",
    label = "Feralas & Un'Goro",
    terms = {
      "feralas", "un'goro crater", "un'goro", "ungoro", "feathermoon",
      "camp mojache", "marshal's refuge", "marshals refuge", "twin colossals", "fire plume ridge",
    },
  },
  {
    key = "vista_stv",
    label = "Stranglethorn Vale",
    terms = {
      "stranglethorn vale", "stranglethorn", "booty bay", "grom'gol",
      "gromgol", "nesingwary", "yojamba isle", "gurubashi", "jaguero isle",
    },
  },
  {
    key = "vista_desert_spires",
    label = "Southern Deserts & Mesas",
    terms = {
      "tanaris", "thousand needles", "shimmering flats", "gadgetzan", "desolace", "silithus",
      "freewind post", "mirage raceway", "steamwheedle port", "cenarion hold", "shadowprey village", "nijel's point",
    },
  },
  {
    key = "vista_alpine",
    label = "Alpine Peaks",
    terms = {
      "winterspring", "everlook", "dun morogh", "alterac mountains", "kharanos",
      "coldridge valley", "frostwhisper gorge", "starfall village", "lake kel'theril",
    },
  },
  {
    key = "vista_elwynn_redridge",
    label = "Elwynn, Redridge & Westfall",
    terms = {
      "elwynn forest", "elwynn", "redridge mountains", "redridge", "westfall",
      "lakeshire", "goldshire", "northshire", "sentinel hill", "eastvale", "crystal lake", "stonewatch",
    },
  },
  {
    key = "vista_highlands",
    label = "Eastern Highlands",
    terms = {
      "loch modan", "stonewrought dam", "thelsamar", "wetlands", "menethil harbor",
      "the hinterlands", "hinterlands", "aerie peak", "revantusk", "arathi highlands",
      "arathi", "refuge pointe", "hammerfall", "hillsbrad foothills", "hillsbrad", "southshore", "tarren mill",
    },
  },
  {
    key = "vista_azshara",
    label = "Azshara",
    terms = {
      "azshara", "bay of storms", "valormok", "ravencrest monument",
      "ruins of eldarath", "talrendis point", "forlorn ridge",
    },
  },
  {
    key = "vista_gloom_woods",
    label = "Mist-Shrouded Woods",
    terms = {
      "duskwood", "darkshire", "raven hill", "tirisfal glades", "tirisfal",
      "brill", "silverpine forest", "silverpine", "the sepulcher", "deadwind pass", "karazhan",
    },
  },
  {
    key = "vista_blackrock_fire",
    label = "Blackrock & Scorched Wastes",
    terms = {
      "blackrock mountain", "burning steppes", "searing gorge", "badlands", "blasted lands",
      "thorium point", "morgan's vigil", "flame crest", "kargath", "nethergarde keep", "dark portal",
    },
  },
  {
    key = "vista_plaguelands",
    label = "Plaguelands & Felwood",
    terms = {
      "eastern plaguelands", "western plaguelands", "plaguelands", "felwood",
      "light's hope chapel", "lights hope", "chillwind camp", "hearthglen",
      "emerald sanctuary", "bloodvenom post",
    },
  },
  {
    key = "vista_alliance_capitals",
    label = "Stormwind & Ironforge",
    terms = {
      "stormwind city", "stormwind", "cathedral square", "trade district",
      "mage quarter", "the park", "dwarven district", "old town",
    },
  },
  {
    key = "vista_horde_capitals",
    label = "Orgrimmar & Undercity",
    terms = {
      "orgrimmar", "valley of strength", "valley of spirits", "valley of wisdom",
      "valley of honor", "the drag", "grommash hold",
    },
  },
}

-- --------------------------------------------------- 20 named vistas + vista_any (154 unique lines) --

VL.LINES = {
  -- 1. Mount Hyjal / Nordrassil / Summit of Eternity
  vista_hyjal = {
    honorable = {
      { "say", "Nordrassil's silver boughs rise clean above the cloud line, {pal}. A summit worth every oath we keep.", "SALUTE" },
    },
    boisterous = {
      { "emote", "tilts the head way back at Mount Hyjal's towering World Tree. \"Now that canopy reaches straight into the heavens!\"", "CHEER" },
    },
    mystic = {
      { "say", "Silver leaves shimmer above a sea of clouds on Mount Hyjal; the World Tree remembers every age of Azeroth.", "BOW" },
    },
    spiritual = {
      { "emote", "gazes up through Nordrassil's luminous boughs in hush. \"May {spirits} keep this sacred crown forever bright.\"", "BOW" },
    },
    cunning = {
      { "say", "Standing up among Mount Hyjal's cloud-wrapped branches gives a view of half Kalimdor - hard to top that perch.", "CHUCKLE" },
    },
    grim = {
      { "emote", "studies the massive silver roots and cloud-ringed cliffs of Mount Hyjal. \"Ancient ground. Worth holding.\"", "NOD" },
    },
    jovial = {
      { "say", "Look at Nordrassil's silver leaves catching the sky above the clouds, {pal}! What a breathtaking climb!", "WAVE" },
    },
    explorer = {
      { "say", "We actually made it up to Nordrassil's cloud-ringed boughs, {pal}! Wait till I sketch Mount Hyjal's summit in my journal!", "CHEER" },
    },
    refined = {
      { "emote", "admires Nordrassil's silver canopy above the cloud line with poised approval. \"Mount Hyjal offers an extraordinarily elevated panorama.\"", "NOD" },
    },
    eccentric = {
      { "say", "A tree taller than the clouds on Mount Hyjal, {pal}! Imagine how much arcane dew drips off Nordrassil's upper branches!", "LAUGH" },
    },
    zealous = {
      { "emote", "gazes up at Nordrassil's towering crown with burning awe. \"Mount Hyjal stands eternal - a living monument to Azeroth's sacred defense!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "High ground above the clouds on Mount Hyjal, {pal}. Seen plenty of peaks, none quite like Nordrassil's canopy.", "NOD" },
    },
    humble = {
      { "emote", "looks up softly through Nordrassil's silver leaves. \"It is such a blessing to stand beneath Mount Hyjal's boughs beside friends like you.\"", "BOW" },
    },
  },

  -- 2. Zephras Isle / Skywall / Windshaper's Terrace
  vista_zephras = {
    honorable = {
      { "say", "Floating sky-spires and wind-carved stone above an endless cloud sea - Zephras Isle lifts the heart, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "leans out near the wind-carved rim with a huge grin. \"Floating spires over a whole ocean of clouds - unbelievable!\"", "LAUGH" },
    },
    mystic = {
      { "say", "Windshaper's stone hangs poised above the cloud sea like a rune suspended in pure open air.", "NOD" },
    },
    spiritual = {
      { "emote", "opens both palms to the high currents around Zephras Isle. \"In {spirits}' grace, even stone learns to soar.\"", "BOW" },
    },
    cunning = {
      { "say", "Wind-carved cliffs and floating spires above the clouds - brilliant view, just watch that first step off the terrace.", "CHUCKLE" },
    },
    grim = {
      { "emote", "eyes the sheer drop from the floating spires into the cloud sea below. \"High ground. Clean sightlines.\"", "NOD" },
    },
    jovial = {
      { "say", "Nothing compares to looking out from Zephras Isle across floating spires and endless clouds, {pal}!", "CHEER" },
    },
    explorer = {
      { "emote", "peers eagerly over the wind-carved rim of Zephras Isle. \"Floating stone spires over a cloud sea - best landmark on my entire map!\"", "POINT" },
    },
    refined = {
      { "say", "Floating spires suspended above an endless cloud ocean at Zephras Isle, {pal} - dramatic architecture, if somewhat drafty for formal wear.", "NOD" },
    },
    eccentric = {
      { "emote", "hops excitedly near Zephras Isle's hovering stones. \"How does solid granite float right above the clouds?! I need ten notebooks right now!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Even the wind-carved spires of Zephras Isle rise toward the heavens in triumph, {pal}! Behold the majesty of the heights!", "ROAR" },
    },
    grizzled = {
      { "emote", "checks the sheer drop off Zephras Isle's floating terrace. \"Long way down into those clouds. Keep your boots planted and enjoy the view.\"", "NOD" },
    },
    humble = {
      { "say", "I never dreamed I would walk among floating spires above the clouds on Zephras Isle, {pal}. What a wondrous sight to share.", "WAVE" },
    },
  },

  -- 3. The Riverglades / Farholde / Powderfuse Port
  vista_riverglades = {
    honorable = {
      { "say", "Sunlit river bends and mist-veiled falls wind right past these timber piers - the Riverglades shine today, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "gestures toward the sparkling waterfalls and timber piers of the Riverglades. \"Now that is a valley built for grand tales!\"", "CHEER" },
    },
    mystic = {
      { "say", "Silver waterfall mist drifts along the green bends of the Riverglades, softening every stone and quay.", "BOW" },
    },
    spiritual = {
      { "emote", "pauses beside the sunlit water of the Riverglades. \"Thank {spirits} for lush valleys and clear flowing streams.\"", "BOW" },
    },
    cunning = {
      { "say", "Busy timber piers, winding river bends, and tall waterfalls - the Riverglades look peaceful and full of trade.", "CHUCKLE" },
    },
    grim = {
      { "emote", "watches mist curl off the waterfalls above the timber piers. \"Good valley. Worth keeping safe.\"", "NOD" },
    },
    jovial = {
      { "say", "Sunlit bends, misty waterfalls, and lively timber piers - the Riverglades feel like a postcard come alive, {pal}!", "WAVE" },
    },
    explorer = {
      { "say", "Chart every bend of those Riverglades waterfalls and timber piers, {pal}! You could spend a whole season exploring this valley!", "CHEER" },
    },
    refined = {
      { "emote", "observes the sunlit bends and mist-veiled cascades of the Riverglades. \"Quite a picturesque valley - practically begs for a riverside estate.\"", "BOW" },
    },
    eccentric = {
      { "say", "Listen to the waterfalls singing past the Riverglades piers, {pal}! Bet the river mist makes every brass compass spin happier!", "LAUGH" },
    },
    zealous = {
      { "emote", "gestures boldly across the shining waters and timber docks of the Riverglades. \"Bright waters and proud craftsmanship - worth every drop of vigilance!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Good clear water, solid timber piers, and tall ridges overlooking the Riverglades, {pal}. Fine valley to catch a breather.", "NOD" },
    },
    humble = {
      { "emote", "smiles warmly at the sparkling waterfalls of the Riverglades. \"What a gentle, bright valley to wander through with good company.\"", "WAVE" },
    },
  },

  -- 4. Shen'Dralas / Evenshade's Overlook
  vista_shendralas = {
    honorable = {
      { "say", "Weathered Highborne marble arches still stand proud over Shen'Dralas, {pal}. Quiet majesty lingers in every stone.", "SALUTE" },
    },
    boisterous = {
      { "emote", "whistles low at the overgrown marble arches and crystal ruins. \"Those old Highborne sure knew how to build a view!\"", "POINT" },
    },
    mystic = {
      { "say", "Crystal shards gleam along Shen'Dralas' ivy-draped marble arches, humming softly with forgotten elegance.", "BOW" },
    },
    spiritual = {
      { "emote", "bows gently toward the vine-wrapped pillars of Shen'Dralas. \"Nature and ancient craft rest in quiet harmony here.\"", "BOW" },
    },
    cunning = {
      { "say", "Overgrown marble arches and gleaming crystal ruins at Evenshade's Overlook - looks majestic, smells like old treasure.", "CHUCKLE" },
    },
    grim = {
      { "emote", "surveys the pale marble columns and quiet ruins of Shen'Dralas. \"Empires fade, yet the stone endures.\"", "NOD" },
    },
    jovial = {
      { "say", "Look how the light catches those ivy-draped marble arches and crystal ruins in Shen'Dralas, {pal}! Pure wonder!", "CHEER" },
    },
    explorer = {
      { "emote", "traces the weathered Highborne arches of Shen'Dralas with bright eyes. \"Ivy-wrapped marble and gleaming crystal ruins - archaeologist's paradise!\"", "POINT" },
    },
    refined = {
      { "say", "Even in ruin, Shen'Dralas's carved marble arches and crystal colonnades display exquisite Highborne taste, {pal}.", "NOD" },
    },
    eccentric = {
      { "emote", "tilts the head toward Shen'Dralas's crystal ruins with a thrilled grin. \"Wait - do those ivy-draped arches hum in harmony or is that just my hat?\"", "CHUCKLE" },
    },
    zealous = {
      { "say", "Look upon Shen'Dralas's fallen marble, {pal} - timeless proof that grand stonework crumbles without righteous purpose!", "SALUTE" },
    },
    grizzled = {
      { "emote", "eyes the pale marble pillars of Shen'Dralas with veteran calm. \"Old Highborne stone still holds its shape. Good view from the overlook.\"", "NOD" },
    },
    humble = {
      { "say", "It feels so peaceful watching green vines embrace the ancient marble arches of Shen'Dralas, {pal}.", "BOW" },
    },
  },

  -- 5. Mulgore / Thunder Bluff / Bloodhoof Village / Red Cloud Mesa
  vista_mulgore = {
    honorable = {
      { "say", "Emerald mesas and towering bluff bridges rise beneath Mulgore's wide painted sky, {pal}. Pride fills this horizon.", "SALUTE" },
    },
    boisterous = {
      { "emote", "takes a deep breath overlooking Mulgore's green plains and high bridges. \"Wide skies and tall mesas - what a sight!\"", "CHEER" },
    },
    mystic = {
      { "say", "Painted clouds drift slow above Thunder Bluff's lofty spans while emerald grass ripples across the valley floor.", "NOD" },
    },
    spiritual = {
      { "emote", "smiles across Mulgore's vast emerald plains. \"In {spirits}' gaze, every mesa and bridge here breathes peace.\"", "BOW" },
    },
    cunning = {
      { "say", "Those high bluff bridges over Mulgore let you spot riders miles out across the green plains - fine engineering.", "CHUCKLE" },
    },
    grim = {
      { "emote", "looks out across the tall mesas and open green valley of Mulgore. \"Clear horizon. Solid ground.\"", "NOD" },
    },
    jovial = {
      { "say", "Emerald grass, swaying bluff bridges, and endless painted skies - Mulgore always steals my breath away, {pal}!", "WAVE" },
    },
    explorer = {
      { "say", "Just look at those towering bluff bridges over Mulgore's emerald valley, {pal}! Every mesa top feels like the roof of Kalimdor!", "CHEER" },
    },
    refined = {
      { "emote", "gazes graciously across Mulgore's emerald mesas and high spans. \"Remarkably sweeping pastoral grandeur beneath a painted sky.\"", "NOD" },
    },
    eccentric = {
      { "say", "Giant wind-swept bridges linking mesa to mesa over Mulgore, {pal}! Imagine flying a kite off Thunder Bluff's highest rise!", "LAUGH" },
    },
    zealous = {
      { "emote", "stands tall overlooking Mulgore's vast emerald plains. \"Under so wide and noble a sky, every righteous heart rises higher!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Open emerald grass and high bluffs across Mulgore, {pal}. Clean air, miles of sightline, good ground to rest your boots.", "NOD" },
    },
    humble = {
      { "emote", "looks softly across Mulgore's green plains and lofty bridges. \"Such quiet, generous beauty out here - I feel lucky just to witness it.\"", "BOW" },
    },
  },

  -- 6. Sen'jin Village / Echo Isles / Durotar / Razor Hill
  vista_durotar_coast = {
    honorable = {
      { "say", "Crimson canyon cliffs meet bright turquoise waves along this Durotar shore, {pal}. Fierce land, striking beauty.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins out toward the turquoise surf and red canyon walls. \"Palms swaying, sea sparkling, red dust flying - love this coast!\"", "CHEER" },
    },
    mystic = {
      { "say", "Where red canyon stone drops into turquoise tide, the sea hums an ancient rhythm beneath swaying palms.", "NOD" },
    },
    spiritual = {
      { "emote", "watches turquoise swells kiss the warm crimson coast. \"May {spirits} bless these shores and tall palms.\"", "BOW" },
    },
    cunning = {
      { "say", "Red cliffs behind, turquoise coves ahead, and swaying palms for shade - this Durotar shoreline has serious charm.", "CHUCKLE" },
    },
    grim = {
      { "emote", "scans the stark crimson cliffs and turquoise surf of the coast. \"Harsh stone, bright sea. Fits us fine.\"", "NOD" },
    },
    jovial = {
      { "say", "Crimson cliffs, swaying palms, and glittering turquoise water - hard not to smile along the Durotar coast, {pal}!", "LAUGH" },
    },
    explorer = {
      { "emote", "points eagerly where Durotar's red canyon stone meets turquoise surf. \"Crimson cliffs, bright coves, and palm-lined isles - what a coastline!\"", "POINT" },
    },
    refined = {
      { "say", "A strikingly bold palette along this Durotar coast, {pal} - terracotta cliffs against turquoise surf have an undeniable flair.", "NOD" },
    },
    eccentric = {
      { "emote", "watches turquoise waves splash bright red Durotar rock. \"Red stone, blue sea, green palms - nature clearly spilled every paint jar right here!\"", "CHEER" },
    },
    zealous = {
      { "say", "Iron-red cliffs standing firm against the surging turquoise tide of Durotar, {pal} - a fierce shoreline forged for bold hearts!", "ROAR" },
    },
    grizzled = {
      { "emote", "squints across the red canyon walls and bright turquoise surf. \"Rough rock, warm salt wind. Seen uglier coasts than this.\"", "NOD" },
    },
    humble = {
      { "say", "Watching turquoise waves dance beneath the swaying palms of Durotar fills my heart with simple joy, {pal}.", "WAVE" },
    },
  },

  -- 7. The Barrens / Crossroads / Ratchet
  vista_barrens = {
    honorable = {
      { "say", "The golden savannah of the Barrens stretches clear to the rim of the world, {pal}. Endless sky for bold journeys.", "SALUTE" },
    },
    boisterous = {
      { "emote", "spreads both arms toward the vast golden horizon of the Barrens. \"Look at all that open savannah - room to run for days!\"", "ROAR" },
    },
    mystic = {
      { "say", "Lone acacia trees stand like quiet sentinels across the Barrens' golden grass and boundless open sky.", "NOD" },
    },
    spiritual = {
      { "emote", "gazes across the sunlit savannah toward distant acacias. \"The wide Barrens sky reminds every heart how vast creation is.\"", "BOW" },
    },
    cunning = {
      { "say", "Flat golden savannah, lonely acacia trees, and twenty miles of clear view - nobody sneaks up on you in the Barrens.", "CHUCKLE" },
    },
    grim = {
      { "emote", "squints across the sun-baked savannah and sparse acacias. \"Big sky, long road. Plenty of room to breathe.\"", "NOD" },
    },
    jovial = {
      { "say", "Golden savannah rolling forever under that massive Barrens sky - something magical about those lonely acacias, {pal}!", "WAVE" },
    },
    explorer = {
      { "say", "Twenty leagues of golden savannah stretching clear to the rim in the Barrens, {pal}! Makes every compass needle itch for the horizon!", "CHEER" },
    },
    refined = {
      { "emote", "surveys the vast golden savannah and solitary acacias of the Barrens. \"A minimalist panorama, yet undeniably majestic in its sheer scale.\"", "NOD" },
    },
    eccentric = {
      { "say", "So much flat golden grass in the Barrens, {pal}, you can practically watch the curvature of Azeroth from behind an acacia tree!", "LAUGH" },
    },
    zealous = {
      { "emote", "lifts a bold salute toward the boundless horizon of the Barrens. \"Under this endless golden sky, no march is too long for our cause!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Wide golden savannah and scattered acacias across the Barrens, {pal}. Long road, honest horizon, nowhere for trouble to hide.", "NOD" },
    },
    humble = {
      { "emote", "smiles quietly across the sunlit savannah of the Barrens. \"Standing beneath so big a sky reminds me how thankful I am for good company.\"", "BOW" },
    },
  },

  -- 8. Ashenvale / Teldrassil / Moonglade / Darnassus / Darkshore
  vista_nightelf_woods = {
    honorable = {
      { "say", "Silver moonwells and towering violet boughs guard these ancient groves, {pal}. Timeless beauty lives beneath this canopy.", "BOW" },
    },
    boisterous = {
      { "emote", "grins as bright wisps drift past glowing moss and giant violet trunks. \"Feels like stepping straight into an old legend!\"", "CHEER" },
    },
    mystic = {
      { "say", "Drifting wisps and luminous moss trace quiet constellations beneath the violet forest canopy.", "NOD" },
    },
    spiritual = {
      { "emote", "pauses by the hush of silver moonwells and ancient boughs. \"In {spirits}' stillness, these woods sing softly.\"", "BOW" },
    },
    cunning = {
      { "say", "Glowing moss, violet canopy, and floating wisps lighting the paths - scenic enough to make you forget the shadows.", "CHUCKLE" },
    },
    grim = {
      { "emote", "looks up through the tall violet trees and drifting wisps. \"Old woods. Deeper roots than any fortress.\"", "NOD" },
    },
    jovial = {
      { "say", "Violet treetops, silver moonwells, and glowing moss everywhere - these ancient woods look pure enchanted, {pal}!", "WAVE" },
    },
    explorer = {
      { "emote", "gazes up through violet boughs and glowing moss in delight. \"Silver moonwells and drifting wisps - every trail here feels magical!\"", "POINT" },
    },
    refined = {
      { "say", "Luminous moss, silver moonwells, and towering violet canopies, {pal} - these ancient groves possess truly peerless elegance.", "BOW" },
    },
    eccentric = {
      { "emote", "waves cheerfully at a drifting wisp beneath the violet treetops. \"Glowing moss AND floating forest sparks? Best botanical excursion ever!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Ten thousand years of ancient canopy stand unbroken above these silver moonwells, {pal} - proof of eternal vigilance!", "SALUTE" },
    },
    grizzled = {
      { "emote", "eyes the giant violet trunks and bright wisps with quiet respect. \"Deep roots and old moonlight. Stay on the lit path.\"", "NOD" },
    },
    humble = {
      { "say", "Walking quietly beneath glowing moss and towering violet boughs fills my spirit with wonder, {pal}.", "BOW" },
    },
  },

  -- 9. Feralas / Un'Goro Crater / Feathermoon
  vista_feralas_ungoro = {
    honorable = {
      { "say", "Misty emerald cliffs and towering waterfalls crown this primeval valley, {pal}. Azeroth's wild heart beats strong here.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs loud while pointing at the soaring waterfalls and giant jungle fronds. \"Now this is wild country at full volume!\"", "CHEER" },
    },
    mystic = {
      { "say", "Steam curls around vivid crystal spires and primeval canopy, as though the dawn of the world still lingers here.", "BOW" },
    },
    spiritual = {
      { "emote", "breathes in the lush mist rising from emerald cliffs. \"Thank {spirits} for untouched canopies and plunging waters.\"", "NOD" },
    },
    cunning = {
      { "say", "Soaring waterfalls, mist-draped cliffs, and glowing crystal spires - jaw-dropping scenery if you dodge the giant lizards.", "CHUCKLE" },
    },
    grim = {
      { "emote", "eyes the mist-wrapped crags and towering ancient canopy. \"Untamed land. Fierce and grand all at once.\"", "NOD" },
    },
    jovial = {
      { "say", "Emerald cliffs, roaring waterfalls, and gleaming crystal spires - feels like stepping into a lost world, {pal}!", "LAUGH" },
    },
    explorer = {
      { "say", "Look at those towering emerald cliffs, plunging waterfalls, and glowing crystal spires, {pal}! Uncharted paradise at its finest!", "CHEER" },
    },
    refined = {
      { "emote", "observes the misty cascades and primeval cliffs with dry admiration. \"Astonishing natural drama - though the humidity is fierce on curls.\"", "NOD" },
    },
    eccentric = {
      { "say", "Giant crystal spires jutting straight out of primeval jungle mist, {pal}! My satchel is already rattling with curiosity!", "LAUGH" },
    },
    zealous = {
      { "emote", "beholds the soaring cliffs and untamed waterfalls with fierce fervor. \"Primeval majesty endures here - let our resolve match its scale!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Steep emerald cliffs, roaring water, and thick canopy, {pal}. Grand view, just keep an eye on the tall brush.", "NOD" },
    },
    humble = {
      { "emote", "gazes in warm awe at the misty cliffs and roaring waterfalls. \"How wondrous to witness so much untamed life thriving together.\"", "BOW" },
    },
  },

  -- 10. Stranglethorn Vale / Booty Bay / Grom'gol
  vista_stv = {
    honorable = {
      { "say", "Turquoise jungle coves and lantern-lit harbors gleam along Stranglethorn's tall sea cliffs, {pal}. A vivid coast indeed.", "NOD" },
    },
    boisterous = {
      { "emote", "beams toward the swaying palms, turquoise coves, and lantern-draped docks. \"Salt air and jungle green - unbeatable!\"", "CHEER" },
    },
    mystic = {
      { "say", "Warm dockside lanterns reflect across Stranglethorn's turquoise coves while tall palms frame the sea cliffs.", "BOW" },
    },
    spiritual = {
      { "emote", "gazes where lush jungle meets glittering turquoise tide. \"May {spirits} smile on every vessel sailing these coves.\"", "WAVE" },
    },
    cunning = {
      { "say", "Swaying palms, hidden turquoise coves, and lantern-lit docks - Stranglethorn was practically built for bold escapades.", "CHUCKLE" },
    },
    grim = {
      { "emote", "surveys the sheer sea cliffs and bright jungle coves of Stranglethorn. \"Pretty water. Watch the treeline.\"", "NOD" },
    },
    jovial = {
      { "say", "Look at those turquoise coves, swaying palms, and glowing harbor lanterns in Stranglethorn, {pal}! Pure paradise!", "DANCE" },
    },
    explorer = {
      { "emote", "points excitedly across Stranglethorn's turquoise coves and harbor lanterns. \"Swaying palms, hidden bays, and sea cliffs - let us explore every cove!\"", "POINT" },
    },
    refined = {
      { "say", "Lantern-lit harbors framing turquoise jungle coves in Stranglethorn, {pal} - positively idyllic, if one overlooks the rowdy buccaneers.", "CHUCKLE" },
    },
    eccentric = {
      { "emote", "sniffs the tropical salt air of Stranglethorn with a beaming grin. \"Warm turquoise water, jungle echoes, and lantern reflections - sensory bliss!\"", "CHEER" },
    },
    zealous = {
      { "say", "Even where lush jungle cliffs plunge into Stranglethorn's vivid tide, {pal}, our steadfast banner shines brightest!", "SALUTE" },
    },
    grizzled = {
      { "emote", "scans Stranglethorn's bright turquoise coves and dense palm line. \"Nice harbor lights. Keep your eye on the jungle rim.\"", "NOD" },
    },
    humble = {
      { "say", "How lovely those harbor lanterns glow over Stranglethorn's turquoise water, {pal}. What a cheerful sight to share.", "WAVE" },
    },
  },

  -- 11. Tanaris / Thousand Needles / Shimmering Flats / Gadgetzan / Desolace / Silithus
  vista_desert_spires = {
    honorable = {
      { "say", "Towering stone spires and sunlit golden dunes command this vast desert horizon, {pal}. Stark land, noble scale.", "SALUTE" },
    },
    boisterous = {
      { "emote", "shades the eyes across the glittering salt flats and giant mesa pillars. \"What a sweeping stretch of golden rock!\"", "CHEER" },
    },
    mystic = {
      { "say", "Wind-sculpted mesa pillars rise from glittering salt and golden sand like monuments carved by time itself.", "NOD" },
    },
    spiritual = {
      { "emote", "looks quietly across the sunlit dunes and stone spires. \"Even in vast deserts, {spirits} shape stark beauty.\"", "BOW" },
    },
    cunning = {
      { "say", "Glittering salt flats, towering stone needles, and golden dunes - gorgeous vista, plus zero mud on the boots.", "CHUCKLE" },
    },
    grim = {
      { "emote", "takes in the towering rock spires and endless sunlit dunes. \"Bleak, bright, and honest terrain.\"", "NOD" },
    },
    jovial = {
      { "say", "Towering mesa pillars and glittering flats stretching clear to the horizon - desert country sure knows how to dazzle, {pal}!", "WAVE" },
    },
    explorer = {
      { "say", "Just look at those wind-carved stone spires and glittering salt flats, {pal}! Every mesa looks like a monument waiting to be mapped!", "CHEER" },
    },
    refined = {
      { "emote", "views the golden dunes and soaring mesa pillars with serene poise. \"Stark sculptural elegance - nature's own grand colonnade.\"", "NOD" },
    },
    eccentric = {
      { "say", "Stone needles taller than wizard towers rising straight out of sparkling salt flats, {pal}! Imagine the echoes bouncing off those pillars!", "LAUGH" },
    },
    zealous = {
      { "emote", "stands unwavering before the towering desert spires and golden dunes. \"Only iron will endures across horizons this vast and stark!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Sun-baked spires, golden dunes, and clear horizons, {pal}. Dry boots, clean sightlines - keep your waterskin topped off.", "NOD" },
    },
    humble = {
      { "emote", "looks gently across the sunlit golden dunes and tall rock pillars. \"Even the quietest desert holds a beauty worth pausing to appreciate.\"", "BOW" },
    },
  },

  -- 12. Winterspring / Dun Morogh / Alterac Mountains / Kharanos
  vista_alpine = {
    honorable = {
      { "say", "Crisp mountain peaks and frosted pines gleam over glittering alpine snowfields, {pal}. Clean air for clear minds.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins wide at the towering frosted pines and shining alpine ridges. \"Nothing beats crisp mountain views like this!\"", "CHEER" },
    },
    mystic = {
      { "say", "Alpine light turns frosted pines and high snowfields into pale silver glass beneath sharp mountain spires.", "BOW" },
    },
    spiritual = {
      { "emote", "gazes up at the quiet white ridges and frosted evergreens. \"May {spirits} bless the stillness of these peaks.\"", "NOD" },
    },
    cunning = {
      { "say", "Glittering alpine ridges and frosted pines all around - crisp view, and the cold keeps the riffraff indoors.", "CHUCKLE" },
    },
    grim = {
      { "emote", "eyes the jagged alpine peaks and frosted pine ridges. \"Cold heights, clear view. Respect the mountain.\"", "NOD" },
    },
    jovial = {
      { "say", "Frosted pines, glittering snowfields, and sharp mountain peaks - this alpine view sparkles like cut crystal, {pal}!", "LAUGH" },
    },
    explorer = {
      { "emote", "breathes deep looking across the frosted pines and glittering alpine ridges. \"Nothing beats cresting a snowy pass and seeing peaks for miles!\"", "POINT" },
    },
    refined = {
      { "say", "Crisp alpine peaks framed in frosted evergreens, {pal} - quite breathtaking, provided one's cloak is properly fur-lined.", "NOD" },
    },
    eccentric = {
      { "emote", "squints delightedly at the sparkling alpine snowfields. \"Every pine needle up here wears its own little prism of frost - dazzling!\"", "CHEER" },
    },
    zealous = {
      { "say", "Soaring white peaks stand unbowed against the freezing heights, {pal} - let our conviction stand just as tall!", "ROAR" },
    },
    grizzled = {
      { "emote", "studies the jagged alpine ridges and frosted evergreens. \"Crisp air, honest peaks. Keep your gloves snug and enjoy the ridge.\"", "NOD" },
    },
    humble = {
      { "say", "The frosted pines and quiet mountain peaks shine so peacefully today, {pal}. I am thankful to share this climb with you.", "BOW" },
    },
  },

  -- 13. Elwynn Forest / Redridge Mountains / Westfall / Lakeshire / Goldshire
  vista_elwynn_redridge = {
    honorable = {
      { "say", "Golden oak canopies, sunlit lake bridges, and quiet amber hills - this peaceful countryside reminds us what we guard, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins across the sunlit oaks, stone bridges, and rolling amber fields. \"Now this is storybook countryside!\"", "CHEER" },
    },
    mystic = {
      { "say", "Warm gold filters through broad oak leaves onto still lake water and timeless stone arches.", "BOW" },
    },
    spiritual = {
      { "emote", "takes in the quiet hills, amber fields, and sunlit bridges. \"Thank {spirits} for gentle lands and calm water.\"", "NOD" },
    },
    cunning = {
      { "say", "Sunlit oak woods, stone lake bridges, and golden fields - cozy enough to make any traveler linger a spell.", "CHUCKLE" },
    },
    grim = {
      { "emote", "watches sunlight glint off the quiet hills and broad oaks. \"Peaceful country. Good to see it still standing.\"", "NOD" },
    },
    jovial = {
      { "say", "Golden oaks, shimmering lake bridges, and rolling amber hills - feels like home on a bright afternoon, {pal}!", "WAVE" },
    },
    explorer = {
      { "say", "Sunlit oak woods, stone lake bridges, and rolling amber hills, {pal}! Even well-mapped country still hides the prettiest views!", "CHEER" },
    },
    refined = {
      { "emote", "admires the golden oak canopies and quiet stone bridges with poised warmth. \"Charming pastoral countryside - quite worthy of a gallery canvas.\"", "BOW" },
    },
    eccentric = {
      { "say", "Look how the sunlight dances across those stone lake bridges and golden oaks, {pal}! Almost makes me forget my next experiment!", "LAUGH" },
    },
    zealous = {
      { "emote", "surveys the peaceful amber hills and sunlit oak woods with earnest fire. \"These bright, tranquil valleys are precisely why we hold the line!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Quiet oak woods, solid stone bridges, and sunlit amber fields, {pal}. Good country - worth every scar it took to keep peaceful.", "NOD" },
    },
    humble = {
      { "emote", "smiles warmly at the golden oaks and calm lake bridges. \"Such a gentle, welcoming landscape - makes the heart feel right at home.\"", "WAVE" },
    },
  },

  -- 14. Loch Modan / Wetlands / The Hinterlands / Arathi Highlands / Hillsbrad Foothills
  vista_highlands = {
    honorable = {
      { "say", "Mighty stonework, roaring highland waterfalls, and mossy green crags command these heights, {pal}. A proud vista.", "SALUTE" },
    },
    boisterous = {
      { "emote", "points across the thundering waterfalls and sheer highland crags. \"Look at the scale of these cliffs and cascades!\"", "CHEER" },
    },
    mystic = {
      { "say", "Silver cascades tumble down mossy highland crags toward broad valleys and salt-carved coastal cliffs.", "NOD" },
    },
    spiritual = {
      { "emote", "listens to the steady roar of highland water over ancient stone. \"Strength and grace meet in these green hills.\"", "BOW" },
    },
    cunning = {
      { "say", "High mossy crags, roaring waterfalls, and sweeping coastal cliffs - grand scenery with great vantage points everywhere.", "CHUCKLE" },
    },
    grim = {
      { "emote", "studies the sheer mossy crags and crashing highland cascades. \"Stout stone and wild water. Fine country.\"", "NOD" },
    },
    jovial = {
      { "say", "Roaring highland waterfalls, mossy crags, and sweeping green valleys - every turn up here is a showstopper, {pal}!", "WAVE" },
    },
    explorer = {
      { "emote", "points proudly toward the thundering highland cascades and mossy crags. \"Look at that stonework and those plunging falls - what a trek!\"", "POINT" },
    },
    refined = {
      { "say", "Magnificent highland cascades tumbling past mossy crags, {pal} - rugged scenery, yet composed with remarkable grandeur.", "NOD" },
    },
    eccentric = {
      { "emote", "listens gleefully to the booming highland waterfalls. \"Imagine harnessing all that plunging water to turn giant clockwork bells!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Carved into mossy highland rock and crowned by roaring waterfalls, {pal} - true strength endures across every age!", "SALUTE" },
    },
    grizzled = {
      { "emote", "takes in the sheer mossy crags and crashing highland cascades. \"Sturdy stonework and high ground. Good country for stout boots.\"", "NOD" },
    },
    humble = {
      { "say", "Standing beside roaring waterfalls and broad green highland valleys fills me with quiet gratitude, {pal}.", "BOW" },
    },
  },

  -- 15. Azshara
  vista_azshara = {
    honorable = {
      { "say", "Crimson and gold autumn leaves cascade down Azshara's sheer cliffs above sunken sapphire bays, {pal}. Unforgettable.", "BOW" },
    },
    boisterous = {
      { "emote", "whistles in awe at Azshara's blazing gold cliffs dropping into deep blue sea. \"Looks like a painter went wild out here!\"", "CHEER" },
    },
    mystic = {
      { "say", "Azshara's scarlet and gold boughs lean over sapphire bays where sunken ruins slumber beneath the tide.", "NOD" },
    },
    spiritual = {
      { "emote", "watches crimson and gold leaves drift above Azshara's blue bay. \"Even ancient loss blooms into quiet splendor.\"", "BOW" },
    },
    cunning = {
      { "say", "Blazing autumn cliffs over sunken sapphire bays - Azshara is half scenic masterpiece, half forgotten treasure vault.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gazes down Azshara's sheer crimson cliffs toward the sapphire bay. \"Quiet coast. Striking contrast.\"", "NOD" },
    },
    jovial = {
      { "say", "Crimson-and-gold trees tumbling down steep cliffs into sapphire water - Azshara might be the prettiest coast in Azeroth, {pal}!", "LAUGH" },
    },
    explorer = {
      { "say", "Scarlet-and-gold cliffs plunging straight into Azshara's sapphire bay, {pal}! Wait till I mark this overlook on the map!", "CHEER" },
    },
    refined = {
      { "emote", "admires Azshara's crimson foliage cascading above sapphire coves. \"Exquisite contrast - autumn velvet draped over sunken marble.\"", "BOW" },
    },
    eccentric = {
      { "say", "Perpetual autumn cliffs overhanging sunken blue ruins in Azshara, {pal}! Whoever calibrated this shoreline had phenomenal taste!", "LAUGH" },
    },
    zealous = {
      { "emote", "looks down Azshara's blazing gold cliffs over the sunken bay. \"Even shattered empires cannot dim the fierce splendor of this coast!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Steep red-and-gold cliffs over a deep sapphire bay in Azshara, {pal}. Quiet perch, sharp drop - worth a slow look.", "NOD" },
    },
    humble = {
      { "emote", "gazes peacefully at Azshara's crimson leaves and sapphire tide. \"What a gentle, unforgettable corner of the world to share.\"", "WAVE" },
    },
  },

  -- 16. Duskwood / Tirisfal Glades / Silverpine Forest / Deadwind Pass
  vista_gloom_woods = {
    honorable = {
      { "say", "Warm lantern light piercing pale silver mist beneath ancient boughs - there is a quiet, steadfast beauty here, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "chuckles at the drifting silver mist and crooked ancient boughs. \"Spooky? Sure - yet you cannot deny the atmosphere!\"", "LAUGH" },
    },
    mystic = {
      { "say", "Pale silver mist coils between gnarled boughs while distant lanterns glow like steady embers in the hush.", "BOW" },
    },
    spiritual = {
      { "emote", "watches lantern light soften the drifting silver mist. \"Even shadowed woods hold still grace beneath {spirits}' watch.\"", "BOW" },
    },
    cunning = {
      { "say", "Pale mist, ancient gnarled trees, and warm lantern halos - hauntingly pretty, and prime cover for quiet travel.", "CHUCKLE" },
    },
    grim = {
      { "emote", "takes in the pale silver mist threading through towering dark boughs. \"Still, eerie, and honest. My kind of road.\"", "NOD" },
    },
    jovial = {
      { "say", "Lantern glow cutting through pale silver mist and old crooked trees - eerie as it gets, yet strangely gorgeous, {pal}!", "WAVE" },
    },
    explorer = {
      { "emote", "holds a lantern aloft amid the silver mist and gnarled ancient boughs. \"Eerie? Definitely - and every crooked trail begs to be mapped!\"", "POINT" },
    },
    refined = {
      { "say", "Pale silver mist threading gnarled boughs and warm lantern halos, {pal} - wonderfully gothic atmosphere, rather like an old tragedy.", "NOD" },
    },
    eccentric = {
      { "emote", "peers excitedly through drifting silver mist between twisted ancient trunks. \"Haunting silhouettes and glowing lanterns - prime inspiration!\"", "CHUCKLE" },
    },
    zealous = {
      { "say", "See how warm lantern light pierces these silver-misted boughs, {pal} - proof that steadfast radiance outlasts every shadow!", "SALUTE" },
    },
    grizzled = {
      { "emote", "scans the pale mist curling beneath dark ancient trees. \"Quiet woods, glowing lamps. Keep your wits sharp and enjoy the hush.\"", "NOD" },
    },
    humble = {
      { "say", "Even in mist-shrouded woods, warm lantern light and kind friends beside me make the road feel safe, {pal}.", "BOW" },
    },
  },

  -- 17. Blackrock Mountain / Burning Steppes / Searing Gorge / Badlands / Blasted Lands
  vista_blackrock_fire = {
    honorable = {
      { "say", "Jagged obsidian peaks rise above glowing magma chasms, {pal}. A fierce, unforgiving vista forged in fire.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins into the amber glow rising off obsidian ridges and magma chasms. \"Talk about dramatic scenery!\"", "ROAR" },
    },
    mystic = {
      { "say", "Amber ash drifts against dark skies while molten veins illuminate jagged obsidian ridges below.", "NOD" },
    },
    spiritual = {
      { "emote", "looks solemnly over the glowing chasms and black stone spires. \"Elemental fire carves awesome majesty from the deep.\"", "BOW" },
    },
    cunning = {
      { "say", "Obsidian cliffs, glowing magma fissures, and floating amber ash - looks epic, just mind your cloak hem.", "CHUCKLE" },
    },
    grim = {
      { "emote", "surveys the jagged black peaks and molten fissures without blinking. \"Raw iron and ember. No illusions here.\"", "NOD" },
    },
    jovial = {
      { "say", "Glowing magma chasms, jagged obsidian peaks, and amber ash in the air - fierce as a forge and twice as grand, {pal}!", "POINT" },
    },
    explorer = {
      { "say", "Look at those jagged obsidian peaks rising over glowing magma fissures, {pal}! Geological marvel - just mind your boot soles!", "CHEER" },
    },
    refined = {
      { "emote", "surveys the obsidian crags and glowing molten fissures with poised composure. \"Fiercely theatrical terrain, if dreadful for pale silk.\"", "NOD" },
    },
    eccentric = {
      { "say", "Molten stone rivers lighting jagged black peaks from below, {pal}! Imagine the thermal drafts lifting that glowing amber ash!", "LAUGH" },
    },
    zealous = {
      { "emote", "glares fiercely across the volcanic chasms and obsidian spires. \"Forged in flame and iron - let our righteous fury burn just as bright!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Black obsidian rock and glowing magma cracks ahead, {pal}. Harsh country, dramatic glow - watch the ledges.", "NOD" },
    },
    humble = {
      { "emote", "looks solemnly over the glowing volcanic fissures and towering dark peaks. \"Such awesome power in the deep earth - glad we walk together here.\"", "BOW" },
    },
  },

  -- 18. Eastern Plaguelands / Western Plaguelands / Felwood
  vista_plaguelands = {
    honorable = {
      { "say", "Golden shafts of light pierce pale mist through towering amber canopies and old watchtowers, {pal}. Hope still stands here.", "SALUTE" },
    },
    boisterous = {
      { "emote", "points up where bright gold rays slice through pale mist and tall amber trees. \"Look at that light breaking through!\"", "POINT" },
    },
    mystic = {
      { "say", "Pale mist clings around quiet ruined towers while golden beams slant through tall amber boughs.", "BOW" },
    },
    spiritual = {
      { "emote", "folds hands as golden light cuts through the pale mist. \"May {spirits} heal these storied woods and stones.\"", "BOW" },
    },
    cunning = {
      { "say", "Tall amber canopies, mist-wrapped ruins, and bright gold sunbeams - dramatic backdrop for keen-eyed travelers.", "CHUCKLE" },
    },
    grim = {
      { "emote", "watches golden shafts slant past quiet ruined watchtowers. \"Scarred land, yet the light still finds it.\"", "NOD" },
    },
    jovial = {
      { "say", "Look how those golden shafts break through the pale mist and tall amber trees, {pal} - quiet, haunting, and vivid!", "NOD" },
    },
    explorer = {
      { "emote", "points toward golden beams cutting across tall amber trees and old watchtowers. \"Even scarred lands hold vistas you never forget!\"", "POINT" },
    },
    refined = {
      { "say", "Amber canopies, mist-veiled towers, and slanting gold rays, {pal} - a melancholy vista, yet undeniably striking.", "BOW" },
    },
    eccentric = {
      { "emote", "tilts the head watching golden shafts slice past pale mist and tall amber boughs. \"Fascinating light angles out here - like stained glass in a forest!\"", "CHUCKLE" },
    },
    zealous = {
      { "say", "Behold those golden shafts breaking through pale mist above the watchtowers, {pal} - righteous hope refuses to die on this soil!", "SALUTE" },
    },
    grizzled = {
      { "emote", "watches golden light slant past weathered towers and amber woods. \"Hard country with deep scars, yet the light still comes through.\"", "NOD" },
    },
    humble = {
      { "say", "Seeing warm gold rays break through the pale mist over these old woods gives my heart real comfort, {pal}.", "WAVE" },
    },
  },

  -- 19. Stormwind City / Ironforge
  vista_alliance_capitals = {
    honorable = {
      { "say", "Sunlit stone canals, soaring cathedral spires, and the Great Forge's molten gold - proud monuments of craft and valor, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "admires the towering stonework and gleaming golden glow of the capital. \"Now these builders knew how to make a statement!\"", "CHEER" },
    },
    mystic = {
      { "say", "White stone arches, bright canals, and molten golden light reflect centuries of resolute craft.", "BOW" },
    },
    spiritual = {
      { "emote", "gazes up at the soaring arches and warm golden light. \"May peace and wisdom endure within these grand walls.\"", "NOD" },
    },
    cunning = {
      { "say", "Soaring spires, sunlit canals, and molten gold forge-light - grand architecture, and every district tells a story.", "CHUCKLE" },
    },
    grim = {
      { "emote", "eyes the heavy carved stonework and soaring battlements. \"Thick walls, tall arches. Built to outlast sieges.\"", "NOD" },
    },
    jovial = {
      { "say", "Sunlit canals, tall spires, and warm golden forge-light - this capital always feels larger than life, {pal}!", "WAVE" },
    },
    explorer = {
      { "say", "Soaring stonework, sunlit canals, and the Great Forge's molten gold, {pal}! Even after leagues of wild trails, these capitals still amaze me!", "CHEER" },
    },
    refined = {
      { "emote", "admires the sculpted arches, bright canals, and golden forge-glow with crisp approval. \"Now this is architecture worthy of civilized company.\"", "BOW" },
    },
    eccentric = {
      { "say", "Bridges over sunlit canals, towering stone arches, and a giant molten forge indoors, {pal}! Who engineered this wonder?!", "LAUGH" },
    },
    zealous = {
      { "emote", "salutes the soaring spires and radiant stonework of the capital. \"Proud bastions built to stand unbroken through every coming storm!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Heavy carved masonry, tall battlements, and warm forge-light, {pal}. Good solid walls - nice to walk inside them now and then.", "NOD" },
    },
    humble = {
      { "emote", "looks warmly up at the soaring spires and bright golden stonework. \"So many honest hands built these grand halls - truly humbling to see.\"", "BOW" },
    },
  },

  -- 20. Orgrimmar / Undercity
  vista_horde_capitals = {
    honorable = {
      { "say", "Crimson banners carved into canyon stone and vaulted green-lit arches - fierce, proud strongholds standing unbroken, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins up at the towering iron spikes, crimson banners, and grand stone vaults. \"Pure Horde might carved straight into rock!\"", "ROAR" },
    },
    mystic = {
      { "say", "Red canyon ramparts and emerald-lit grand vaults speak of resilience hammered out of harsh ages.", "BOW" },
    },
    spiritual = {
      { "emote", "looks across the bold banners and towering stonework. \"May {spirits} watch over every hearth within these strong walls.\"", "BOW" },
    },
    cunning = {
      { "say", "Towering canyon bastions, crimson banners, and luminous green vaults - intimidating from afar, cozy once you know the corners.", "CHUCKLE" },
    },
    grim = {
      { "emote", "nods toward the massive iron-bound gates and soaring banners. \"Hard stone, bold colors. No soft edges.\"", "NOD" },
    },
    jovial = {
      { "say", "Crimson banners flying high over carved stone and glowing grand vaults - nothing looks quite like home turf, {pal}!", "CHEER" },
    },
    explorer = {
      { "emote", "looks up excitedly at the crimson banners, red canyon bastions, and glowing vaults. \"Boldest skyline on the map - pure character in every arch!\"", "POINT" },
    },
    refined = {
      { "say", "Carved canyon ramparts, crimson banners, and emerald-lit stone vaults, {pal} - fierce aesthetics, certainly, yet commanding in presence.", "NOD" },
    },
    eccentric = {
      { "emote", "grins wide at the giant iron-bound gates and luminous green stone vaults. \"Dramatic red rock AND glowing subterranean lighting? Inspired!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Crimson banners and unyielding stone vaults rise defiant before all Azeroth, {pal} - strength carved forever into the rock!", "ROAR" },
    },
    grizzled = {
      { "emote", "nods once toward the heavy iron-bound gates and towering canyon walls. \"No frills, thick stone, proud banners. Built to hold.\"", "NOD" },
    },
    humble = {
      { "say", "Seeing crimson banners waving high over these sturdy stone walls makes me grateful for a strong shelter, {pal}.", "WAVE" },
    },
  },

  -- Underground Capital 1: Undercity (100% indoor-safe across all 13 voices)
  vista_undercity = {
    honorable = {
      { "say", "Vaulted crypt arches and eerie emerald canals carve a stark, unbroken fortress beneath Lordaeron, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "leans over a stone bridge eyeing the glowing emerald canals. \"Wildest subterranean stronghold in all Azeroth!\"", "CHEER" },
    },
    mystic = {
      { "say", "Luminous green mist drifts across Undercity's vaulted crypt arches, where old memory lingers in every carved stone.", "BOW" },
    },
    spiritual = {
      { "emote", "gazes quietly along the lantern-lit crypt arches and emerald canals. \"Even beneath deep stone, {spirits} witness quiet endurance.\"", "BOW" },
    },
    cunning = {
      { "say", "Emerald canals, tiered rings, and shadowy crypt arches - Undercity is a maze built for folks who know every shortcut.", "CHUCKLE" },
    },
    grim = {
      { "emote", "surveys the vaulted crypt stonework and glowing emerald canals without flinching. \"Cold stone, dim lanterns. Honest fortress.\"", "NOD" },
    },
    jovial = {
      { "say", "Glowing emerald canals, towering crypt arches, and eerie lantern glow - Undercity sure commits to its dramatic flair, {pal}!", "WAVE" },
    },
    explorer = {
      { "emote", "sketches the concentric rings and emerald canals of Undercity into a journal. \"Vaulted crypt arches and glowing walkways - architectural marvel!\"", "POINT" },
    },
    refined = {
      { "say", "Vaulted crypt arches reflected in luminous emerald canals, {pal} - macabre aesthetics, certainly, yet executed with gothic grandeur.", "NOD" },
    },
    eccentric = {
      { "emote", "peers delightedly over Undercity's bubbling emerald canals and vaulted arches. \"Subterranean alchemy lighting every hallway? Simply inspired!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Carved deep beneath shattered stone, Undercity's vaulted crypt arches and emerald canals stand defiant against every age, {pal}!", "ROAR" },
    },
    grizzled = {
      { "emote", "scans the vaulted stone bridges and glowing emerald canals with veteran calm. \"Solid subterranean walls. Mind the slime and stay sharp.\"", "NOD" },
    },
    humble = {
      { "say", "The soft lantern glow and emerald mist drifting beneath Undercity's vaulted arches hold a quiet, haunting beauty, {pal}.", "BOW" },
    },
  },

  -- Underground Capital 2: Ironforge (100% indoor-safe across all 13 voices)
  vista_ironforge = {
    honorable = {
      { "say", "The Great Forge's molten glow and towering carved dwarven pillars proclaim Ironforge's timeless craft, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins wide at the Great Forge's roaring glow and ringing anvils. \"Now that is how you carve a capital inside a mountain!\"", "CHEER" },
    },
    mystic = {
      { "say", "Molten gold pours around Ironforge's colossal carved pillars while ringing anvils keep ancient stone humming.", "BOW" },
    },
    spiritual = {
      { "emote", "pauses in warm awe before the Great Forge's steady radiance. \"May {spirits} bless the tireless craft resonating through these halls.\"", "BOW" },
    },
    cunning = {
      { "say", "Carved dwarven pillars, ringing anvils, and the Great Forge warming the whole mountain - solid trade hub, zero weather worries.", "CHUCKLE" },
    },
    grim = {
      { "emote", "eyes the massive carved dwarven pillars and glowing magma rings of the Great Forge. \"Deep stone, fierce fire. Built to endure.\"", "NOD" },
    },
    jovial = {
      { "say", "Warm amber glow from the Great Forge, ringing anvils, and giant carved pillars - Ironforge always hums with energy, {pal}!", "WAVE" },
    },
    explorer = {
      { "emote", "cranes the neck admiring Ironforge's soaring carved pillars and molten Great Forge. \"An entire grand ring hollowed inside solid rock - incredible!\"", "POINT" },
    },
    refined = {
      { "say", "Monumental carved dwarven pillars bathed in the Great Forge's amber light, {pal} - ruggedly industrial, yet undeniably majestic.", "NOD" },
    },
    eccentric = {
      { "emote", "listens gleefully as ringing anvils echo across Ironforge's giant stone arches. \"Molten central heating and epic cavern acoustics? Pure genius!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Behold the Great Forge blazing amid Ironforge's mighty carved pillars, {pal} - unyielding dwarven resolve forged in living stone!", "ROAR" },
    },
    grizzled = {
      { "emote", "gazes steadily at the ringing anvils and towering carved dwarven pillars. \"Thick granite overhead, warm forge-light all around. Fine bastion.\"", "NOD" },
    },
    humble = {
      { "say", "Watching the Great Forge's warm golden glow shine across Ironforge's carved pillars makes me grateful for such sturdy shelter, {pal}.", "BOW" },
    },
  },

  -- Universal outdoor scenic pool (2 lines/voice = 14 lines, using {place}/{Place} post-accent!)
  vista_any = {
    honorable = {
      { "say", "Pause a breath and take in the horizon across {place}, {pal}. Azeroth rewards eyes that look up from the march.", "SALUTE" },
      { "emote", "surveys the sweeping skyline over {place} with quiet pride. \"Fine country to witness together.\"", "NOD" },
    },
    boisterous = {
      { "say", "Will you look at the view stretching out over {place}, {pal}! Makes every mile of dust worth it!", "CHEER" },
      { "emote", "gestures wide across the open horizon of {place} with a big grin. \"Now that is a proper Azeroth vista!\"", "LAUGH" },
    },
    mystic = {
      { "say", "Light and distance gather gracefully across {place}, {pal}; even familiar horizons hold new wonder.", "BOW" },
      { "emote", "traces the distant ridge line of {place} with a calm gaze. \"Every corner of this world wears its own splendor.\"", "NOD" },
    },
    spiritual = {
      { "say", "{Place} unfolds with quiet beauty today, {pal}. Give thanks to {spirits} for wide skies and living land.", "BOW" },
      { "emote", "pauses to drink in the wide panorama of {place}. \"What a gift to walk beneath this open sky.\"", "WAVE" },
    },
    cunning = {
      { "say", "Not a bad vantage point overlooking {place}, {pal} - grand view and clear sightlines all the way out.", "CHUCKLE" },
      { "emote", "sizes up the sprawling skyline of {place} with an appreciative smirk. \"Gotta admit, the scenery delivers.\"", "POINT" },
    },
    grim = {
      { "say", "Take a good look across {place}, {pal}. Even hard roads hand out a view worth remembering now and then.", "NOD" },
      { "emote", "stands still a heartbeat, watching the far horizon of {place}. \"Good country. Worth the walk.\"", "NOD" },
    },
    jovial = {
      { "say", "What a gorgeous sweep of scenery out here by {place}, {pal}! Almost makes you want to pitch camp just for the view!", "CHEER" },
      { "emote", "beams across the open landscape of {place}. \"Moments like this remind me why I love exploring Azeroth!\"", "WAVE" },
    },
    explorer = {
      { "say", "Hold everything and look out across {place}, {pal}! Every mile on the trail is worth a sweeping horizon like this!", "CHEER" },
      { "emote", "sketches the distant ridge line of {place} into a worn journal. \"Definitely marking this lookout spot for the next expedition!\"", "POINT" },
    },
    refined = {
      { "say", "Quite a picturesque stretch across {place}, {pal} - remarkably well composed, even by discerning standards.", "NOD" },
      { "emote", "pauses with aristocratic grace to survey the expanse of {place}. \"One must occasionally linger for a truly worthy panorama.\"", "BOW" },
    },
    eccentric = {
      { "say", "Look at the angles of the hills out across {place}, {pal}! My compass is spinning happy circles just taking it in!", "LAUGH" },
      { "emote", "squints delightedly across the wide skyline of {place}. \"Magnificent scenery - makes my brain spark with three new hypotheses!\"", "POINT" },
    },
    zealous = {
      { "say", "Behold the sweeping expanse of {place}, {pal}! A land this grand deserves every ounce of our steadfast devotion!", "SALUTE" },
      { "emote", "gazes fiercely across the open horizon of {place}. \"From ridge to ridge, this realm calls us to noble purpose!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Not a bad view stretching out over {place}, {pal}. Take a heartbeat to look before we move out.", "NOD" },
      { "emote", "stands quiet a moment overlooking the far ridges of {place}. \"Seen plenty of horizons. This one earns a second glance.\"", "SALUTE" },
    },
    humble = {
      { "say", "It is such a blessing to see this view across {place} beside friends like you, {pal}.", "BOW" },
      { "emote", "smiles gently across the wide landscape of {place}. \"Moments of quiet beauty like this fill my heart right up.\"", "WAVE" },
    },
  },
}

-- Indoor-safe atmospheric vibe pool across all 13 RP voices (2 lines/voice = 26 lines):
-- strictly free of outdoor sky, horizon, weather, campfire, or tavern/inn words so it is 100% safe inside
-- dungeons, raids, halls, and cozy interiors alike.
VL.VIBE_INDOOR = {
  honorable = {
    { "say", "Steady lantern glow and solid stone all around us, {pal}. Good shelter for stout hearts.", "SALUTE" },
    { "emote", "takes in the quiet arches and warm torchlight with calm resolve. \"A fine mood within these walls.\"", "NOD" },
  },
  boisterous = {
    { "say", "Listen to the echo bouncing off these rafters, {pal}! Now this room has proper spirit!", "CHEER" },
    { "emote", "grins wide beneath the flickering lamps. \"Cozy stone, bright company - unbeatable atmosphere!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Soft lantern light paints quiet patterns across these walls, {pal}; the air feels uncommonly still.", "BOW" },
    { "emote", "listens to the low hush beneath the carved ceiling. \"Every chamber holds a pulse of its own.\"", "NOD" },
  },
  spiritual = {
    { "say", "A gentle calm fills these sheltered walls today, {pal}. May {spirits} bless this quiet pause.", "BOW" },
    { "emote", "pauses serenely amid the steady glow of candlelight. \"Warm company softens even ancient stone.\"", "WAVE" },
  },
  cunning = {
    { "say", "Good acoustics, warm light, and clear exits, {pal} - I can appreciate a room with solid atmosphere.", "CHUCKLE" },
    { "emote", "glances along the dim rafters and flickering lamps with a smooth smirk. \"Nice mood in here.\"", "NOD" },
  },
  grim = {
    { "say", "Quiet walls, steady lamps, no sudden surprises yet, {pal}. Enjoy the stillness while it lasts.", "NOD" },
    { "emote", "watches torchlight shift across weathered stone. \"Heavy roof overhead. Good enough mood.\"", "NOD" },
  },
  jovial = {
    { "say", "Love the cozy glow in here, {pal}! Flickering torches and good company make any room shine!", "CHEER" },
    { "emote", "beams around at the warm lamplight and carved arches. \"Now this is the kind of mood I came for!\"", "WAVE" },
  },
  explorer = {
    { "say", "Look at the craftsmanship carved into these indoor arches, {pal}! Every chamber has its own character!", "CHEER" },
    { "emote", "peers around the lantern-lit stonework with bright curiosity. \"Gotta admire the mood of these halls!\"", "POINT" },
  },
  refined = {
    { "say", "Warm ambient lighting and remarkably composed acoustics in here, {pal} - quite an agreeable mood.", "NOD" },
    { "emote", "takes in the candlelit stonework with poised approval. \"Charming atmosphere for civilized company.\"", "BOW" },
  },
  eccentric = {
    { "say", "Do you hear how the torchlight practically hums off these stone walls, {pal}?! Top-tier room ambiance!", "LAUGH" },
    { "emote", "leans in delighting at the dancing lamp shadows. \"Marvelous indoor resonance - pure inspiration!\"", "CHEER" },
  },
  zealous = {
    { "say", "Even beneath thick stone vaults, {pal}, warm light drives back every creeping shadow!", "SALUTE" },
    { "emote", "gazes around the torchlit chamber with steady fervor. \"Let the bright spirit of this room lift us!\"", "ROAR" },
  },
  grizzled = {
    { "say", "Dry floor, steady lamps, solid roof overhead, {pal}. Hard to argue with that kind of atmosphere.", "NOD" },
    { "emote", "scans the quiet stonework and warm sconces with calm approval. \"Decent shelter. Good mood.\"", "SALUTE" },
  },
  humble = {
    { "say", "What a warm, peaceful atmosphere inside these walls, {pal}. So nice to soak it in together.", "BOW" },
    { "emote", "smiles gently beneath the soft lantern glow. \"Good friends make every quiet hall feel bright.\"", "WAVE" },
  },
}

-- Companion-targeted indoor-safe vibe lines (13 voices x 2 = 26 lines) for V.LINES[voice].vibe (%t invariant).
VL.VIBE_TARGETED = {
  honorable = {
    { "say", "Soak in the atmosphere beside me a heartbeat, %t. Good moments deserve to be remembered.", "SALUTE" },
    { "emote", "shares a quiet, appreciative glance with %t. \"Fine vibe to share on the journey, {pal}.\"", "NOD" },
  },
  boisterous = {
    { "say", "Feel the energy around us right now, %t?! Best company, best vibe!", "CHEER" },
    { "emote", "grins ear to ear toward %t. \"Soaking up every bit of this mood with you, {pal}!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Sense how calm the air sits around us, %t? Rare stillness worth lingering over.", "BOW" },
    { "emote", "turns a serene gaze toward %t. \"A luminous mood gathers when we pause together.\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless this peaceful moment we share here, %t.", "BOW" },
    { "emote", "smiles gently at %t in the quiet hush. \"Such calm grace fills the air beside you.\"", "WAVE" },
  },
  cunning = {
    { "say", "Hard to beat the mood right here, %t - sharp company makes any scene twice as good.", "CHUCKLE" },
    { "emote", "gives %t an easy, approving nod. \"Gotta admit, we know how to pick our moments.\"", "NOD" },
  },
  grim = {
    { "say", "Take a quiet breath and hold this mood a moment, %t. Calm like this comes rare.", "NOD" },
    { "emote", "glances once at %t with steady calm. \"Good pause. Good company.\"", "NOD" },
  },
  jovial = {
    { "say", "Tell me the vibes are not immaculate right now, %t! Loving every second of this!", "CHEER" },
    { "emote", "beams happily toward %t. \"Everything feels ten times brighter hanging out with you, {pal}!\"", "WAVE" },
  },
  explorer = {
    { "say", "Take a good look around with me, %t! Moments like this are why we travel!", "CHEER" },
    { "emote", "gestures enthusiastically to %t. \"Wait till we remember this spot later, {pal}!\"", "POINT" },
  },
  refined = {
    { "say", "An altogether splendid atmosphere we have discovered, %t - elevated further by your company.", "BOW" },
    { "emote", "offers %t a poised, warm nod. \"A truly tasteful moment to savor.\"", "NOD" },
  },
  eccentric = {
    { "say", "Are you picking up this phenomenal vibe right now, %t?! My mood meter is off the charts!", "LAUGH" },
    { "emote", "bounces lightly toward %t with sparkling eyes. \"Absolute peak ambiance, {pal}!\"", "CHEER" },
  },
  zealous = {
    { "say", "Drink in the power of this moment beside me, %t! Our spirit shines unmistakable here!", "SALUTE" },
    { "emote", "salutes %t with bright conviction. \"No finer mood or comrade under Azeroth!\"", "ROAR" },
  },
  grizzled = {
    { "say", "Not a bad spot to soak in the mood for a beat, %t. Glad you are along.", "NOD" },
    { "emote", "gives %t a seasoned, friendly nod. \"Good vibe. Worth remembering.\"", "SALUTE" },
  },
  humble = {
    { "say", "Sharing such a lovely vibe beside you truly brightens my day, %t.", "BOW" },
    { "emote", "smiles warmly at %t. \"Every moment feels gentle and special in your company.\"", "WAVE" },
  },
}

-- --------------------------------------------------- matching & post-accent line shaping --

local floor = math.floor

local function rollIdx(rng, n)
  if n <= 1 then return 1 end
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

local function rollUnit(rng)
  local v = (rng or math.random)()
  if type(v) ~= "number" then return 0.5 end
  if v < 0 then return 0 elseif v >= 1 then return 0.999999 end
  return v
end

local function shuffled(list, rng)
  local out = {}
  for i, v in ipairs(list) do out[i] = v end
  for i = #out, 2, -1 do
    local j = rollIdx(rng, i)
    out[i], out[j] = out[j], out[i]
  end
  return out
end

local function resolveVoiceList(byVoice, voice)
  if type(byVoice) ~= "table" then return nil end
  local V = type(ns) == "table" and ns.RpVoices
  local vObj = V and V.voice and V.voice(voice)
  local def = (V and V.DEFAULT) or "jovial"
  for i = 1, 3 do
    local k = i == 1 and voice or i == 2 and (vObj and vObj.near) or i == 3 and def
    local list = k and byVoice[k]
    if type(list) == "table" and #list > 0 then return list end
  end
  return nil
end

local function matchText(s)
  if s == "" then return nil end
  for _, v in ipairs(VL.VISTAS) do
    if hasAny(s, v.terms) then return v.key end
  end
  return nil
end

-- Pure, deterministic outdoor vista matcher: returns nil inside instances (ctx.inInstance == true),
-- matches VL.VISTAS against subZone -> minimapZone -> zone, else "vista_any" when any outdoor
-- zone/subZone/minimapZone is non-empty. Secret-value-safe.
local UNDERGROUND_ZONES = {
  undercity = true,
  ironforge = true,
  ["timbermaw hold"] = true,
  ["cleft of shadow"] = true,
}

-- Underground capital vistas (100% indoor-safe: never mention sky, sun, stars, or horizon).
VL.INDOOR_VISTAS = {
  {
    key = "vista_undercity",
    label = "Undercity",
    zones = { "undercity" },
    terms = {
      "undercity", "the apothecarium", "apothecarium", "royal quarter",
      "magic quarter", "war quarter", "rogues' quarter", "rogues quarter", "trade quarter",
    },
  },
  {
    key = "vista_ironforge",
    label = "Ironforge",
    zones = { "ironforge" },
    terms = {
      "ironforge", "the great forge", "great forge", "tinker town",
      "hall of explorers", "hall of arms", "hall of mysteries",
      "mystic ward", "the mystic ward", "military ward", "the military ward",
      "forlorn cavern", "the forlorn cavern", "the commons",
    },
  },
}

-- Matches underground capitals (Undercity, Ironforge) for indoor-safe capital vistas, regardless of
-- ctx.indoors, while still returning nil inside dungeons/raids (ctx.inInstance == true) or outside Ironforge gates.
function VL.matchIndoor(ctx)
  local sub, mini, zone
  if type(ctx) == "string" then
    sub, mini, zone = "", "", cleanStr(ctx)
  elseif type(ctx) == "table" then
    if not isSecret(ctx.inInstance) and ctx.inInstance == true then return nil end
    sub = cleanStr(ctx.subZone)
    mini = cleanStr(ctx.minimapZone)
    zone = cleanStr(ctx.zone)
  else
    return nil
  end
  if sub == "gates of ironforge" or mini == "gates of ironforge" then return nil end
  for _, v in ipairs(VL.INDOOR_VISTAS) do
    for _, z in ipairs(v.zones) do
      if zone == z or sub == z or mini == z then return v.key end
    end
    if zone == "" or zone == v.zones[1] then
      if hasAny(sub, v.terms) or hasAny(mini, v.terms) then return v.key end
    end
  end
  return nil
end

function VL.match(ctx)
  local sub, mini, zone, inInst
  if type(ctx) == "string" then
    sub, mini, zone, inInst = "", "", cleanStr(ctx), false
  elseif type(ctx) == "table" then
    if not isSecret(ctx.inInstance) and ctx.inInstance == true then return nil end
    if not isSecret(ctx.indoors) and ctx.indoors == true then return nil end
    sub = cleanStr(ctx.subZone)
    mini = cleanStr(ctx.minimapZone)
    zone = cleanStr(ctx.zone)
  else
    return nil
  end

  if UNDERGROUND_ZONES[zone] or UNDERGROUND_ZONES[sub] or UNDERGROUND_ZONES[mini] then return nil end
  local hit = matchText(sub) or matchText(mini) or matchText(zone)
  if hit then return hit end
  if sub ~= "" or mini ~= "" or zone ~= "" then return "vista_any" end
  return nil
end

-- Resolves outdoor place name (subZone -> minimapZone -> zone) without passing it through Accent.
local function placeName(ctx)
  local sub, mini, zone
  if type(ctx) == "table" then
    sub = trimStr(ctx.subZone)
    mini = trimStr(ctx.minimapZone)
    zone = trimStr(ctx.zone)
  elseif type(ctx) == "string" then
    zone = trimStr(ctx)
  end
  if sub and sub ~= "" then return sub end
  if mini and mini ~= "" then return mini end
  if zone and zone ~= "" then return zone end
  return "these wilds"
end

-- Post-accent substitution of {place}/{Place}/{zone}/{Zone} so proper Azeroth names are never mangled.
local function applyPlace(text, ctx)
  local s = tostring(text or "")
  local SL = type(ns) == "table" and ns.RpSettingLines
  local the = SL and type(SL.withPlaceArticle) == "function" and SL.withPlaceArticle or function(n) return n end
  local p = the(placeName(ctx))
  local pCap = strupper(strsub(p, 1, 1)) .. strsub(p, 2)
  local zRaw = type(ctx) == "table" and trimStr(ctx.zone) or (type(ctx) == "string" and trimStr(ctx) or "")
  local z = zRaw ~= "" and the(zRaw) or p
  local zCap = strupper(strsub(z, 1, 1)) .. strsub(z, 2)
  s = s:gsub("{place}", function() return p end)
  s = s:gsub("{Place}", function() return pCap end)
  s = s:gsub("{zone}", function() return z end)
  s = s:gsub("{Zone}", function() return zCap end)
  s = s:gsub("([Tt]he%s+)[Tt]he%s+", "%1")
  return s
end

-- Whether ctx is under a roof: indoors, or in an instance with a roof on it (RpWeather's isRoofless: a battleground,
-- Zul'Gurub and the like are out of doors).
function VL.isSheltered(ctx)
  if not isSecret(ctx.indoors) and ctx.indoors == true then return true end
  if isSecret(ctx.inInstance) or ctx.inInstance ~= true then return false end
  local W = type(ns) == "table" and ns.RpWeather or nil
  return not (W and type(W.isRoofless) == "function" and not isSecret(ctx.zone) and W.isRoofless(ctx))
end

-- Returns shaped vista lines ({ kind, text, anim }) for who and vistaKey, resolving voice via ns.RpVoices
-- and running V.make token/accent shaping BEFORE substituting {place}/{Place}.
function VL.linesFor(who, vistaKey, ctx)
  if isSecret(vistaKey) or type(vistaKey) ~= "string" then return {} end
  local byVoice = vistaKey == "vibe_indoor" and VL.VIBE_INDOOR or VL.LINES[vistaKey]
  if type(byVoice) ~= "table" then return {} end
  local w = type(who) == "table" and who or { voice = "jovial", race = "plain", strength = "light", class = "" }
  local voice = (not isSecret(w.voice) and type(w.voice) == "string" and w.voice ~= "") and w.voice or "jovial"
  local rawList = resolveVoiceList(byVoice, voice)
  if not rawList then return {} end

  local V = type(ns) == "table" and ns.RpVoices
  local out = {}
  for _, e in ipairs(rawList) do
    local kind, text, anim = e[1], e[2], e[3]
    if (kind == "say" or kind == "emote") and type(text) == "string" and text ~= "" then
      local shaped = text
      if V and type(V.make) == "function" then
        shaped = V.make(text, w.race, w.strength, w.raceName, w.spec, w.class)
      end
      local finalText = applyPlace(shaped, ctx)
      local cleanAnim = (type(anim) == "string" and anim ~= "") and strupper(anim) or nil
      out[#out + 1] = { kind = kind, text = finalText, anim = cleanAnim }
    end
  end
  -- M-6, H-3, L-3: the same filters R.next uses: no breath or heartbeat for a Forsaken, nothing of the sky under a
  -- roof, no sunshine in the rain.
  local R = type(ns) == "table" and ns.RpLines
  if R and #out > 0 then
    local Smart = ns.rpContextSmart
    local hours = type(ctx) == "table" and Smart and type(Smart.wrongHour) == "function" and not isSecret(ctx.hour)
    local sheltered = type(ctx) == "table" and VL.isSheltered(ctx)
      or vistaKey == "vibe_indoor" or vistaKey == "vista_undercity" or vistaKey == "vista_ironforge"
    local wk = type(ctx) == "table" and type(ctx.weather) == "table" and not isSecret(ctx.weather.kind) and ctx.weather.kind or nil
    local kept = {}
    for _, l in ipairs(out) do
      local ok = true
      if w.race == "undead" and type(R.isLivingOnlyLine) == "function" and R.isLivingOnlyLine(l) then ok = false end
      if ok and sheltered and type(R.isIndoorSafe) == "function" and not R.isIndoorSafe(l) then ok = false end
      if ok and not sheltered and wk and type(R.weatherClashes) == "function" and R.weatherClashes(l, wk) then ok = false end
      -- no sun after dark, no starlight at noon (Smart Context's own words and hours for it)
      if ok and hours and Smart.wrongHour(l, ctx.hour, ctx.zone, not sheltered) then ok = false end
      if ok and type(ctx) == "table" and ctx.resting == true and ctx.inInstance ~= true and type(R.isDungeonTalkLine) == "function"
        and R.isDungeonTalkLine(l) then ok = false end
      if ok and type(ctx) == "table" and ctx.inGroup == false and type(R.isGroupOnlyLine) == "function" and R.isGroupOnlyLine(l) then ok = false end
      if ok then kept[#kept + 1] = l end
    end
    out = kept
  end
  return out
end

-- Dedicated shuffle-bag storage when caller omits db (pure Lua tests).
VL._bags = {}

local function getVibeBagStore(db, who)
  local R = type(ns) == "table" and ns.RpLines
  local setKey = (R and type(R.setKey) == "function") and R.setKey(who) or ((who and who.voice or "jovial") .. ":plain:all")
  if type(db) == "table" and R and type(R.store) == "function" then
    local bags = R.store(db).bags
    if type(bags[setKey]) ~= "table" then bags[setKey] = {} end
    return bags[setKey]
  end
  if type(VL._bags[setKey]) ~= "table" then VL._bags[setKey] = {} end
  return VL._bags[setKey]
end

local function drawFromVibeBag(bagStore, poolKey, lines, lastGlobal, rng)
  local bagKey = "@vibe:" .. poolKey
  local bag = bagStore[bagKey]
  if type(bag) ~= "table" or type(bag.left) ~= "table" then
    bag = { left = {} }
    bagStore[bagKey] = bag
  end
  local byText = {}
  for _, l in ipairs(lines) do
    if l and type(l.text) == "string" and not byText[l.text] then byText[l.text] = l end
  end
  local left = {}
  for _, t in ipairs(bag.left) do
    if byText[t] then left[#left + 1] = t end
  end
  if #left == 0 then
    local all = {}
    for _, l in ipairs(lines) do all[#all + 1] = l.text end
    left = shuffled(all, rng)
    if #left > 1 and (left[1] == bag.last or left[1] == lastGlobal) then
      for j = 2, #left do
        if left[j] ~= bag.last and left[j] ~= lastGlobal then
          left[1], left[j] = left[j], left[1]
          break
        end
      end
    end
  elseif #left > 1 and left[1] == lastGlobal then
    for j = 2, #left do
      if left[j] ~= lastGlobal then
        left[1], left[j] = left[j], left[1]
        break
      end
    end
  end
  local pickedText = table.remove(left, 1)
  bag.left, bag.last = left, pickedText
  return byText[pickedText]
end

-- Picks one contextual /rp vibe line:
--   - Indoors or inside an instance: 100% indoor-safe VL.VIBE_INDOOR lines (zero outdoor sky/horizon leaks).
--   - Outdoors in any of the 20 iconic Azeroth/Forever vista regions: zone-specific vista first, rotating with
--     scenic vista_any and live weather wonder when raining/snowing/stormy.
--   - Outdoors anywhere else: vista_any scenic outdoor lines + live non-clear weather wonder.
function VL.pickVibe(ctx, who, db, rng)
  ctx = type(ctx) == "table" and ctx or {}
  rng = rng or ctx.rng
  db = db or ctx.db
  local R = type(ns) == "table" and ns.RpLines
  local w = type(who) == "table" and (R and R.who and R.who(who) or who)
    or (type(ctx.who) == "table" and (R and R.who and R.who(ctx.who) or ctx.who))
    or { voice = ctx.voice or "jovial", race = "plain", strength = "light", class = "" }

  local inInst = (not isSecret(ctx.inInstance)) and ctx.inInstance == true
  local sheltered = VL.isSheltered(ctx)

  local bagStore = getVibeBagStore(db, w)
  local globalBag = bagStore["@vibe"]
  if type(globalBag) ~= "table" then
    globalBag = {}
    bagStore["@vibe"] = globalBag
  end
  local lastGlobal = globalBag.last

  local Smart = type(ns) == "table" and (ns.rpContextSmart or ns.RpContextSmart) or nil
  local eq = type(ctx.eq) == "table" and ctx.eq or nil
  if not eq and Smart and type(Smart.equipment) == "function" then
    local okEq, gotEq = pcall(Smart.equipment)
    if okEq and type(gotEq) == "table" then eq = gotEq end
  end
  local function filterWeapon(lines)
    if not (Smart and type(Smart.filterCandidates) == "function") or type(lines) ~= "table" then return lines end
    local okF, kept = pcall(Smart.filterCandidates, lines, eq)
    if not (okF and type(kept) == "table") then return lines end
    -- no hands, fingers or sleeves on four paws (R.next's own check)
    if type(eq) == "table" and eq.noWeapon and R and type(R.isHandsLine) == "function" then
      local paws = {}
      for _, l in ipairs(kept) do if not R.isHandsLine(l) and not (Smart.isPropLine and Smart.isPropLine(l)) then paws[#paws + 1] = l end end
      return paws
    end
    return kept
  end

  local uvKey = (not inInst) and VL.matchIndoor(ctx) or nil
  if sheltered or uvKey then
    local pools = {}
    local namedPool
    if uvKey then
      local uvLines = filterWeapon(VL.linesFor(w, uvKey, ctx))
      if #uvLines > 0 then
        namedPool = { key = "vista:" .. uvKey, weight = 5, lines = uvLines }
        pools[#pools + 1] = namedPool
      end
    end
    local indoorLines = filterWeapon(VL.linesFor(w, "vibe_indoor", ctx))
    if #indoorLines > 0 then
      pools[#pools + 1] = { key = "vibe_indoor", weight = uvKey and 2 or 5, lines = indoorLines }
    end
    if #pools == 0 then
      return nil, { pool = uvKey and ("vista:" .. uvKey) or "vibe_indoor", sheltered = true, vistaKey = uvKey }
    end
    local chosen
    if namedPool and namedPool.lines[1] and namedPool.lines[1].text ~= lastGlobal then
      local nBag = bagStore["@vibe:" .. namedPool.key]
      if not (type(nBag) == "table" and nBag.last == namedPool.lines[1].text) then
        chosen = namedPool
      end
    end
    if not chosen then
      local eligible = {}
      for _, p in ipairs(pools) do
        local hasFresh = false
        for _, l in ipairs(p.lines) do
          if l.text ~= lastGlobal then hasFresh = true break end
        end
        if hasFresh then eligible[#eligible + 1] = p end
      end
      if #eligible == 0 then eligible = pools end
      local totalWeight = 0
      for _, p in ipairs(eligible) do totalWeight = totalWeight + p.weight end
      local targetW = rollUnit(rng) * totalWeight
      chosen = eligible[#eligible]
      local acc = 0
      for _, p in ipairs(eligible) do
        acc = acc + p.weight
        if targetW <= acc then
          chosen = p
          break
        end
      end
    end
    local line = drawFromVibeBag(bagStore, chosen.key, chosen.lines, lastGlobal, rng)
    if line then globalBag.last = line.text end
    return line, { pool = chosen.key, sheltered = true, vistaKey = uvKey }
  end

  local pools = {}
  local Rl = type(ns) == "table" and ns.RpLines
  local function add(key, weight, lines)
    -- Weather lines come straight from RpWeather: drop the ones that talk to a group you don't have, or give the
    -- Forsaken breath (VL.linesFor filters the vista pools the same way).
    if type(lines) == "table" and type(key) == "string" and key:find("^weather:") and Rl then
      local kept = {}
      for _, l in ipairs(lines) do
        local ok = true
        if ctx.inGroup == false and type(Rl.isGroupOnlyLine) == "function" and Rl.isGroupOnlyLine(l) then ok = false end
        if ok and w.race == "undead" and type(Rl.isLivingOnlyLine) == "function" and Rl.isLivingOnlyLine(l) then ok = false end
        if ok and Smart and type(Smart.wrongHour) == "function" and not isSecret(ctx.hour) and Smart.wrongHour(l, ctx.hour, ctx.zone, true) then ok = false end
        if ok then kept[#kept + 1] = l end
      end
      lines = kept
    end
    lines = filterWeapon(lines)
    if weight > 0 and type(lines) == "table" and #lines > 0 then
      pools[#pools + 1] = { key = key, weight = weight, lines = lines }
    end
  end

  local vKey = VL.match(ctx)
  local namedVistaPool
  if type(vKey) == "string" and vKey ~= "" and vKey ~= "vista_any" then
    local namedLines = filterWeapon(VL.linesFor(w, vKey, ctx))
    if #namedLines > 0 then
      namedVistaPool = { key = "vista:" .. vKey, weight = 5, lines = namedLines }
      pools[#pools + 1] = namedVistaPool
    end
  end
  add("vista:vista_any", 2, VL.linesFor(w, "vista_any", ctx))

  local weatherState = type(ctx.weather) == "table" and ctx.weather or nil
  local W = type(ns) == "table" and ns.RpWeather
  if weatherState and W and type(W.linesFor) == "function" then
    local wKind = not isSecret(weatherState.kind) and weatherState.kind or nil
    if type(wKind) == "string" and wKind ~= "" and wKind ~= "clear" then
      local wPoolKey = weatherState.poolKey
      if type(wPoolKey) ~= "string" or wPoolKey == "" then
        if wKind == "rain" then wPoolKey = weatherState.heavy and "rain_heavy" or "rain"
        elseif wKind == "snow" then wPoolKey = weatherState.heavy and "snow_heavy" or "snow"
        else wPoolKey = wKind end
      end
      add("weather:" .. wPoolKey, 3, W.linesFor(w, wPoolKey, ctx))
    end
  end

  if #pools == 0 then return nil, { pool = nil, sheltered = false } end

  local chosen
  if namedVistaPool and namedVistaPool.lines[1] and namedVistaPool.lines[1].text ~= lastGlobal then
    local nBag = bagStore["@vibe:" .. namedVistaPool.key]
    if not (type(nBag) == "table" and nBag.last == namedVistaPool.lines[1].text) then
      chosen = namedVistaPool
    end
  end

  if not chosen then
    local eligible = {}
    for _, p in ipairs(pools) do
      local hasFresh = false
      for _, l in ipairs(p.lines) do
        if l.text ~= lastGlobal then hasFresh = true break end
      end
      if hasFresh then eligible[#eligible + 1] = p end
    end
    if #eligible == 0 then eligible = pools end

    local totalWeight = 0
    for _, p in ipairs(eligible) do totalWeight = totalWeight + p.weight end
    local targetW = rollUnit(rng) * totalWeight
    chosen = eligible[#eligible]
    local acc = 0
    for _, p in ipairs(eligible) do
      acc = acc + p.weight
      if targetW <= acc then
        chosen = p
        break
      end
    end
  end

  local line = drawFromVibeBag(bagStore, chosen.key, chosen.lines, lastGlobal, rng)
  if line then globalBag.last = line.text end
  return line, { pool = chosen.key, sheltered = false, vistaKey = vKey }
end

-- Register base 13-voice lines into RpVoices.LINES[voice].vibe (8 lines/voice, including >= 2 %t companion lines,
-- >= 2 indoor-safe lines, and static copies of vista_any + iconic vistas with zero raw {place} braces so V.build &
-- /rp edit work cleanly; live /rp vibe uses VL.pickVibe with live zone/weather/indoors detection).
do
  local V = type(ns) == "table" and ns.RpVoices
  if type(V) == "table" and type(V.LINES) == "table" then
    local function staticCopy(list, fallback)
      local cap = strupper(strsub(fallback, 1, 1)) .. strsub(fallback, 2)
      local out = {}
      for _, e in ipairs(list or {}) do
        local txt = tostring(e[2] or ""):gsub("{place}", fallback):gsub("{Place}", cap)
        out[#out + 1] = { e[1], txt, e[3] }
      end
      return out
    end
    for _, voice in ipairs(VL.VOICES) do
      if type(V.LINES[voice]) ~= "table" then V.LINES[voice] = {} end
      local combined = {}
      for _, e in ipairs(staticCopy(VL.LINES.vista_any[voice], "this land")) do combined[#combined + 1] = e end
      for _, e in ipairs(VL.VIBE_INDOOR[voice] or {}) do combined[#combined + 1] = e end
      for _, e in ipairs(VL.LINES.vista_hyjal[voice] or {}) do combined[#combined + 1] = e end
      for _, e in ipairs(VL.LINES.vista_mulgore[voice] or {}) do combined[#combined + 1] = e end
      for _, e in ipairs(VL.VIBE_TARGETED[voice] or {}) do combined[#combined + 1] = e end
      V.LINES[voice].vibe = combined
    end
  end
end

return VL
