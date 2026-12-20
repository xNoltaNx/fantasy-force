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

VL.VOICES = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial" }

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
    terms = {
      "zephras isle", "windshaper's terrace", "windshapers terrace",
      "shaper's terrace", "shapers terrace", "skywall", "zephras",
    },
  },
  {
    key = "vista_riverglades",
    label = "The Riverglades",
    terms = {
      "the riverglades", "riverglades", "farholde", "powderfuse port", "powderfuse",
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
      "emerald sanctuary", "bloodvenom post", "timbermaw hold",
    },
  },
  {
    key = "vista_alliance_capitals",
    label = "Stormwind & Ironforge",
    terms = {
      "stormwind city", "stormwind", "ironforge", "cathedral square", "trade district",
      "mage quarter", "the park", "dwarven district", "old town", "the great forge",
      "tinker town", "hall of explorers", "the commons", "mystic ward",
    },
  },
  {
    key = "vista_horde_capitals",
    label = "Orgrimmar & Undercity",
    terms = {
      "orgrimmar", "undercity", "valley of strength", "valley of spirits", "valley of wisdom",
      "valley of honor", "the drag", "cleft of shadow", "grommash hold", "the apothecarium",
      "royal quarter", "magic quarter", "war quarter", "rogues' quarter", "trade quarter",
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
  },

  -- Universal outdoor scenic pool (2 lines/voice = 14 lines, using {place}/{Place} post-accent!)
  vista_any = {
    honorable = {
      { "say", "Pause a breath and take in the horizon across {place}, {pal}. Azeroth rewards eyes that look up from the blade.", "SALUTE" },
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
      { "say", "What a gorgeous sweep of scenery out here in {place}, {pal}! Almost makes you want to pitch camp just for the view!", "CHEER" },
      { "emote", "beams across the open landscape of {place}. \"Moments like this remind me why I love exploring Azeroth!\"", "WAVE" },
    },
  },
}

-- --------------------------------------------------- matching & post-accent line shaping --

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
function VL.match(ctx)
  local sub, mini, zone, inInst
  if type(ctx) == "string" then
    sub, mini, zone, inInst = "", "", cleanStr(ctx), false
  elseif type(ctx) == "table" then
    if not isSecret(ctx.inInstance) and ctx.inInstance == true then return nil end
    sub = cleanStr(ctx.subZone)
    mini = cleanStr(ctx.minimapZone)
    zone = cleanStr(ctx.zone)
  else
    return nil
  end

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
  local p = placeName(ctx)
  local pCap = strupper(strsub(p, 1, 1)) .. strsub(p, 2)
  local zRaw = type(ctx) == "table" and trimStr(ctx.zone) or (type(ctx) == "string" and trimStr(ctx) or "")
  local z = zRaw ~= "" and zRaw or p
  local zCap = strupper(strsub(z, 1, 1)) .. strsub(z, 2)
  s = s:gsub("{place}", function() return p end)
  s = s:gsub("{Place}", function() return pCap end)
  s = s:gsub("{zone}", function() return z end)
  s = s:gsub("{Zone}", function() return zCap end)
  return s
end

-- Returns shaped vista lines ({ kind, text, anim }) for who and vistaKey, resolving voice via ns.RpVoices
-- and running V.make token/accent shaping BEFORE substituting {place}/{Place}.
function VL.linesFor(who, vistaKey, ctx)
  if isSecret(vistaKey) or type(vistaKey) ~= "string" then return {} end
  local byVoice = VL.LINES[vistaKey]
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
  return out
end

return VL
