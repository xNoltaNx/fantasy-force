-- FantasyForce Class-Specific Historic World Lore (RpClassWorldLore.lua):
-- 54 iconic Classic & live Dec 2026 WoW Forever historic places (9 classes x 6 places) x 7 RP voices = 378 unique
-- hand-crafted lines. Pure 7-bit ASCII, plain Lua 5.1, zero WoW API/frame/global writes, secret-value-safe.

local _, ns = ...
local CWL = (type(ns) == "table" and ns.RpClassWorldLore) or {}
if type(ns) == "table" then ns.RpClassWorldLore = CWL end

local type, ipairs, pairs, tostring = type, ipairs, pairs, tostring
local strlower, strupper = string.lower, string.upper

CWL.CLASSES = {
  "MAGE", "DRUID", "PALADIN", "PRIEST", "WARLOCK", "SHAMAN", "ROGUE", "HUNTER", "WARRIOR",
}
CWL.VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
}

local function isSecret(v)
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function cleanStr(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  return (strlower(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function matchesAny(s, patterns)
  if s == "" or type(patterns) ~= "table" then return false end
  for _, pat in ipairs(patterns) do
    if s == pat or s:find(pat, 1, true) then return true end
  end
  return false
end

-- Race-heritage gating for faction/culture-specific class landmarks so, e.g., an Undead Priest does not know
-- Night Elf Elune shrines in Darnassus, a Night Elf Priest does not have Undercity Shadow heritage, and a Horde
-- Mage does not have Alliance Theramore heritage. Places absent here are universal to all races of that class.
-- Inherent order/sanctuary class landmarks known even on visit #1 from class training (once race-gated).
-- Non-heritage dungeon/raid/wilderness places (like Blackrock, Onyxia, Scholomance, Dire Maul) unlock once
-- the character has actually visited/explored that zone, respecting earned-knowledge lore gating.
CWL.HERITAGE_PLACES = {
  mage_dalaran = true,
  mage_theramore = true,
  druid_moonglade = true,
  druid_hyjal = true,
  paladin_stratholme = true,
  paladin_scarlet = true,
  paladin_stormwind = true,
  paladin_lordaeron = true,
  paladin_plaguelands = true,
  priest_cathedral = true,
  priest_darnassus = true,
  priest_undercity = true,
  priest_lights_hope = true,
  priest_hyjal = true,
  shaman_durotar_mulgore = true,
  rogue_ravenholdt = true,
  rogue_stormwind = true,
  warrior_barrens = true,
  warrior_thanes = true,
  hunter_stv = true,
}

function CWL.isInherentHeritage(placeKey)
  return type(placeKey) == "string" and CWL.HERITAGE_PLACES[placeKey] == true
end

CWL.PLACE_RACES = {
  priest_darnassus     = { nightelf = true },
  priest_undercity     = { undead = true },
  priest_cathedral     = { human = true, dwarf = true, undead = true },
  priest_hyjal         = { nightelf = true, tauren = true, skyborne = true },
  mage_theramore       = { human = true, gnome = true },
  paladin_stormwind    = { human = true, dwarf = true },
  paladin_lordaeron    = { human = true, dwarf = true },
  paladin_plaguelands  = { human = true, dwarf = true },
  paladin_stratholme   = { human = true, dwarf = true },
  paladin_scarlet      = { human = true, dwarf = true },
  shaman_durotar_mulgore = { orc = true, troll = true, tauren = true },
  rogue_stormwind      = { human = true, dwarf = true, gnome = true, nightelf = true },
  warrior_barrens      = { orc = true, troll = true, tauren = true, undead = true },
  warrior_thanes       = { dwarf = true, gnome = true, human = true },
}

local RACE_NORM = {
  troll = "troll", darkspear = "troll",
  orc = "orc",
  tauren = "tauren",
  undead = "undead", scourge = "undead", forsaken = "undead",
  human = "human",
  dwarf = "dwarf",
  gnome = "gnome",
  nightelf = "nightelf", kaldorei = "nightelf",
  skyborne = "skyborne", skyborn = "skyborne",
}

local function normRace(v)
  if isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  local k = strlower(v):gsub("[^a-z]", "")
  return RACE_NORM[k]
end

local function raceKeyOf(who)
  if type(who) ~= "table" then return nil end
  local RWL = type(ns) == "table" and ns.RpRaceWorldLore or nil
  if RWL and type(RWL.raceKey) == "function" then
    local rk = RWL.raceKey(who)
    if rk then return rk end
  end
  if who.race and strlower(tostring(who.race)) ~= "plain" then
    local rk = normRace(who.race)
    if rk then return rk end
  end
  return normRace(who.raceFile) or normRace(who.raceName)
end

local function raceAllowed(placeKey, rk)
  local allow = CWL.PLACE_RACES[placeKey]
  if not allow then return true end
  if not rk then return true end
  return allow[rk] == true
end

-- Priority order per class: specific dungeons, raids, and sub-zones are checked before broad parent zones.
CWL.CLASS_ORDER = {
  MAGE = {
    "mage_scholomance", "mage_eldrethalas", "mage_karazhan",
    "mage_dalaran", "mage_theramore", "mage_azshara",
  },
  DRUID = {
    "druid_barrow_deeps", "druid_hyjal", "druid_sunken_temple",
    "druid_moonglade", "druid_ashenvale", "druid_feralas",
  },
  PALADIN = {
    "paladin_stratholme", "paladin_scarlet", "paladin_scholomance",
    "paladin_stormwind", "paladin_lordaeron", "paladin_plaguelands",
  },
  PRIEST = {
    "priest_cathedral", "priest_shadowfang", "priest_darnassus",
    "priest_undercity", "priest_hyjal", "priest_lights_hope",
  },
  WARLOCK = {
    "warlock_diremaul", "warlock_deadwind", "warlock_blackrock",
    "warlock_felwood", "warlock_desolace", "warlock_blasted_lands",
  },
  SHAMAN = {
    "shaman_wailing", "shaman_maraudon", "shaman_blackrock",
    "shaman_hyjal", "shaman_drowned", "shaman_durotar_mulgore",
  },
  ROGUE = {
    "rogue_deadmines", "rogue_brd", "rogue_alcaz",
    "rogue_thanes", "rogue_ravenholdt", "rogue_stormwind",
  },
  HUNTER = {
    "hunter_blackrock", "hunter_wilds", "hunter_stv",
    "hunter_ungoro", "hunter_winterspring", "hunter_feralas",
  },
  WARRIOR = {
    "warrior_onyxia", "warrior_blackrock", "warrior_strongholds",
    "warrior_thanes", "warrior_hillsbrad", "warrior_barrens",
  },
}

CWL.PLACES = {
  -- ================================================================ MAGE (6) ==
  mage_dalaran = {
    class = "MAGE",
    name = "Dalaran",
    indoorSafe = true,
    patterns = { "city of dalaran", "dalaran crater", "dalaran" },
    lines = {
      honorable = { { "emote", "salutes the violet sigils of Dalaran. \"Antonidas and the Kirin Tor proved that disciplined arcane study defends the realm.\"", "SALUTE" } },
      boisterous = { { "say", "Ha! Dalaran's violet spires still crackle with raw arcane fire - every true mage feels ten feet taller standing here!", "CHEER" } },
      mystic = { { "emote", "traces a shimmering violet rune in the air of Dalaran. \"Every ley-line in the north remembers the Kirin Tor's grand wards.\"", "NOD" } },
      cunning = { { "say", "Dalaran's archmages preach caution, yet half the cleverest spells in Azeroth were cooked up in these violet halls.", "CHUCKLE" } },
      grim = { { "emote", "studies the ancient wards of Dalaran with a steady gaze. \"The Legion shattered these stones once; arcane mastery ensures it never happens again.\"", "NOD" } },
      jovial = { { "say", "Ah, Dalaran! Home of floating books, grumpy archmages, and the finest conjured refreshments in the kingdoms, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "bows respectfully to Dalaran's memory. \"May {spirits} guide our craft with the wisdom the fallen Kirin Tor once upheld.\"", "BOW" } },
    },
  },
  mage_eldrethalas = {
    class = "MAGE",
    name = "Eldre'Thalas",
    indoorSafe = true,
    patterns = { "shaper's terrace", "shapers terrace", "shen'dralas", "shendralas", "shen'dralar", "shendralar", "eldre'thalas", "eldrethalas", "dire maul" },
    lines = {
      honorable = { { "say", "These pillars of Eldre'Thalas hold ten thousand years of Highborne scholarship - a solemn warning against pride without restraint.", "NOD" } },
      boisterous = { { "emote", "grins wide beneath the towering vaults of Eldre'Thalas. \"Look at this Shen'dralar stonework! Imagine the grimoires stashed in these alcoves!\"", "CHEER" } },
      mystic = { { "emote", "senses the lingering resonance across Shaper's Terrace and Eldre'Thalas. \"Immense arcane currents still hum beneath these fractured obelisks.\"", "NOD" } },
      cunning = { { "say", "The Shen'dralar chained a demon just to keep the lights on in Eldre'Thalas. Brilliant trick, terrible long-term price.", "CHUCKLE" } },
      grim = { { "emote", "eyes the ruined Highborne arches of Dire Maul coldly. \"Madness and hunger hollowed out Eldre'Thalas; respect the weave or share their end.\"", "NOD" } },
      jovial = { { "say", "Ten millennia of dusty Highborne libraries in Eldre'Thalas, {pal}, and I bet not a single overdue scroll was ever returned!", "CHUCKLE" } },
      spiritual = { { "emote", "inclines the head amid the silent vaults of Eldre'Thalas. \"May {spirits} grant peace to the ancient minds lost to obsession here.\"", "BOW" } },
    },
  },
  mage_scholomance = {
    class = "MAGE",
    name = "Scholomance",
    indoorSafe = true,
    patterns = { "scholomance" },
    lines = {
      honorable = { { "emote", "tightens a grip on arcane focus inside Scholomance. \"Kel'Thuzad perverted Dalaran's teachings in these cellars; we end that stain.\"", "SALUTE" } },
      boisterous = { { "say", "Darkmaster Gandling calls Scholomance a school? Let us hand these necromancers a failing grade in elemental fire!", "ROAR" } },
      mystic = { { "emote", "winces at the warped mana threads of Scholomance. \"Every lecture hall here reeks of forbidden transposition and stolen arcane theory.\"", "NO" } },
      cunning = { { "say", "Notice how Scholomance's chalkboards borrow Kirin Tor geometry? Good mages steal back the best notes and burn the cursed ones.", "CHUCKLE" } },
      grim = { { "emote", "scans the cold stone crypts of Scholomance. \"One archmage's arrogance turned House Barov's cellar into a plague factory. Keep sharp.\"", "NOD" } },
      jovial = { { "say", "Worst faculty lounge in Lordaeron right here in Scholomance, {pal} - the lecturers are bone-dry and the tea is definitely cursed!", "LAUGH" } },
      spiritual = { { "emote", "whispers a quiet ward in Scholomance's dim corridors. \"May {spirits} cleanse this twisted hall of every profane incantation.\"", "BOW" } },
    },
  },
  mage_karazhan = {
    class = "MAGE",
    name = "Karazhan",
    indoorSafe = true,
    patterns = { "karazhan", "deadwind pass" },
    lines = {
      honorable = { { "say", "Medivh's spire in Deadwind Pass marks the heaviest burden any Guardian ever bore. Even now, arcane echoes test our resolve.", "SALUTE" } },
      boisterous = { { "emote", "lets out an impressed whistle near Karazhan. \"A tower built straight onto a ley-line crossroads! Now THAT is a wizard's workshop!\"", "CHEER" } },
      mystic = { { "emote", "feels the weave shiver around Deadwind Pass and Karazhan. \"Time and space bend like thin glass near the Last Guardian's sanctum.\"", "NOD" } },
      cunning = { { "say", "Karazhan's library holds spells worth a kingdom, {pal}, though half the books probably bite back if you skim too fast.", "CHUCKLE" } },
      grim = { { "emote", "stares toward Karazhan's dark stone spire. \"Unchecked power fractured the Guardian here and opened the Dark Portal. Never forget that lesson.\"", "NOD" } },
      jovial = { { "say", "Deadwind Pass gives every mage goosebumps, {pal} - still, imagine the staircase workout living at the top of Karazhan!", "CHUCKLE" } },
      spiritual = { { "emote", "bows with quiet reverence near Karazhan. \"May {spirits} quiet the restless visions lingering within the Last Guardian's walls.\"", "BOW" } },
    },
  },
  mage_azshara = {
    class = "MAGE",
    name = "Azshara",
    indoorSafe = false,
    patterns = { "azshara" },
    lines = {
      honorable = { { "say", "Azshara's broken marble arches recall the height of Zin-Azshari before hubris tore the continent apart. We learn from their ruin.", "NOD" } },
      boisterous = { { "emote", "sweeps an arm across Azshara's amber cliffs. \"Blue dragons, sunken palaces, and wild mana crystals - Azshara is a mage's playground!\"", "CHEER" } },
      mystic = { { "emote", "attunes to the crystalline hum along Azshara's ruins. \"Shards of the ancient Well's resonance still cling to these Highborne plinths.\"", "NOD" } },
      cunning = { { "say", "Azuregos guards Azshara's old relics like a jealous librarian. Good thing clever mages know how to read the runes from afar.", "CHUCKLE" } },
      grim = { { "emote", "looks across Azshara's shattered columns. \"One queen's thirst for infinite mana broke the world here. Power always demands a toll.\"", "NOD" } },
      jovial = { { "say", "Autumn gold, sunken Highborne patios, and cranky blue dragons - Azshara is basically a scenic history lesson for mages, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "offers a calm nod to Azshara's weathered statues. \"May {spirits} preserve the wisdom of ancient craft while washing away its vanity.\"", "BOW" } },
    },
  },
  mage_theramore = {
    class = "MAGE",
    name = "Theramore",
    indoorSafe = true,
    patterns = { "alcaz island prison", "alcaz island", "theramore", "dustwallow marsh" },
    lines = {
      honorable = { { "say", "From Theramore's bastion to the grim cells of Alcaz Island Prison, Dustwallow holds the hard choices of Dalaran's surviving mages.", "SALUTE" } },
      boisterous = { { "emote", "chuckles boldly across Dustwallow's stone causeways. \"Jaina's tower and Alcaz's heavy wards - plenty of arcane drama out on this coast!\"", "WAVE" } },
      mystic = { { "emote", "reads faint portal residue clinging to Dustwallow's mist. \"Kirin Tor transit runes and prison sigils alike mark these waters.\"", "NOD" } },
      cunning = { { "say", "Alcaz Island Prison locks up trouble behind thick stone and arcane bars - always smart to know both how a ward locks and how it breaks.", "CHUCKLE" } },
      grim = { { "emote", "surveys Dustwallow's marshland forts with cool eyes. \"War pushed Dalaran's scholars all the way to Theramore's walls. Stay vigilant.\"", "NOD" } },
      jovial = { { "say", "Dustwallow Marsh has damp robes, stubborn crocolisks, and more exiled Kirin Tor theorists per acre than anywhere else, {pal}!", "CHUCKLE" } },
      spiritual = { { "emote", "inclines the head in Dustwallow's stillness. \"May {spirits} guide every scholar on these shores toward peace instead of chains.\"", "BOW" } },
    },
  },

  -- =============================================================== DRUID (6) ==
  druid_moonglade = {
    class = "DRUID",
    name = "Moonglade",
    indoorSafe = false,
    patterns = { "nighthaven", "moonglade" },
    lines = {
      honorable = { { "emote", "bows with steady respect in Moonglade. \"In Nighthaven, Horde and Alliance druids stand united under the Cenarion oath.\"", "BOW" } },
      boisterous = { { "say", "Ha! Back in Moonglade! Let the faction banners rest at the gate - here in Nighthaven every shapeshifter is kin!", "CHEER" } },
      mystic = { { "emote", "listens to the serene pulse of Lake Elune'ara in Moonglade. \"The veil between waking earth and the Emerald Dream grows thin here.\"", "NOD" } },
      cunning = { { "say", "Moonglade is the one sanctuary where nobody starts a brawl - mostly because Remulos and the keepers do not forgive fools.", "CHUCKLE" } },
      grim = { { "emote", "breathes the quiet air of Nighthaven. \"Rare to find untouched ground in this war-torn age. Guard Moonglade's peace with iron resolve.\"", "NOD" } },
      jovial = { { "say", "Nothing beats a quick teleport home to Moonglade, {pal} - peaceful shrines, wise keepers, and zero goblin shredders!", "LAUGH" } },
      spiritual = { { "emote", "kneels briefly beside the sacred waters of Moonglade. \"May {spirits} bless Cenarius's legacy and keep Nighthaven whole forever.\"", "KNEEL" } },
    },
  },
  druid_hyjal = {
    class = "DRUID",
    name = "Mount Hyjal",
    indoorSafe = true,
    patterns = { "hyjal summit", "nordrassil", "mount hyjal" },
    lines = {
      honorable = { { "emote", "salutes the towering roots of Nordrassil on Mount Hyjal. \"Here the mortal peoples stood as one to save the World Tree.\"", "SALUTE" } },
      boisterous = { { "say", "Stand tall on Mount Hyjal! Nordrassil's ancient boughs still roar with wild strength - let the whole summit feel our vigor!", "ROAR" } },
      mystic = { { "emote", "places a palm against the living stone of Mount Hyjal. \"Nordrassil's roots drink deep from the sacred waters and anchor the Dream.\"", "NOD" } },
      cunning = { { "say", "Every warlord who tried to claim Hyjal Summit underestimated what angry wisps and ancient druids can pull off together.", "CHUCKLE" } },
      grim = { { "emote", "gazes steadily across Hyjal Summit's scarred slopes. \"Nordrassil survived the Legion's fury once; our claws will hold it now.\"", "NOD" } },
      jovial = { { "say", "Standing beside Nordrassil on Mount Hyjal gives even a seasoned shapeshifter butterflies, {pal} - talk about majestic roots!", "CHEER" } },
      spiritual = { { "emote", "bows deeply beneath Nordrassil's timeless canopy. \"May {spirits} renew Mount Hyjal's sacred heart through every trial to come.\"", "BOW" } },
    },
  },
  druid_barrow_deeps = {
    class = "DRUID",
    name = "Barrow Deeps",
    indoorSafe = true,
    patterns = { "barrow deeps" },
    lines = {
      honorable = { { "say", "For millennia, elder druids slumbered in the Barrow Deeps to tend the Emerald Dream. We tread these stone dens with deep respect.", "BOW" } },
      boisterous = { { "emote", "stretches both arms inside the echoing Barrow Deeps. \"Ten thousand years of hibernation in here? No wonder the elders woke up cranky!\"", "LAUGH" } },
      mystic = { { "emote", "traces the ancient carved roots lining the Barrow Deeps. \"Lingering Dream-echoes still drift softly through these subterranean chambers.\"", "NOD" } },
      cunning = { { "say", "The Barrow Deeps hid sleeping archdruids and dangerous prisoners alike - always check every dark alcove before you relax.", "NOD" } },
      grim = { { "emote", "checks the shadowed passages of the Barrow Deeps. \"Stone vaults keep secrets long after their wardens fall. Stay alert down here.\"", "NOD" } },
      jovial = { { "say", "Cozy subterranean stone beds in the Barrow Deeps, {pal}, though I prefer my naps shorter than a couple thousand years!", "CHUCKLE" } },
      spiritual = { { "emote", "bows quietly within the hushed Barrow Deeps. \"May {spirits} honor the ancient sleepers who watched over Azeroth from these dens.\"", "BOW" } },
    },
  },
  druid_ashenvale = {
    class = "DRUID",
    name = "Ashenvale",
    indoorSafe = false,
    patterns = { "ashenvale", "felwood" },
    lines = {
      honorable = { { "say", "Cenarius once walked these ancient boughs between Ashenvale and Felwood. Every cleansed root honors that timeless guardianship.", "SALUTE" } },
      boisterous = { { "emote", "pats a gnarled trunk with fierce pride. \"Nothing toughens a druid like the deep timber of Ashenvale and Felwood's wild border!\"", "FLEX" } },
      mystic = { { "emote", "touches the moss of these storied woods. \"Old songs of Ashenvale still push back against the blight that scarred Felwood.\"", "NOD" } },
      cunning = { { "say", "Know the hidden game paths through Ashenvale and Felwood, {pal}, and you can slip past lumber patrols and fel-beasts alike.", "CHUCKLE" } },
      grim = { { "emote", "eyes the blighted scars along these ancient trees. \"Axes and fel blood cut deep into this forest. Balance is won by stubborn work.\"", "NOD" } },
      jovial = { { "say", "Even with grumpy ancients and fel-tainted oozes nearby, these towering Kalimdor woods still smell like home to a druid, {pal}!", "CHUCKLE" } },
      spiritual = { { "emote", "offers a gentle blessing to the scarred woodland earth. \"May {spirits} mend every root from Ashenvale's glades to Felwood's hollow.\"", "BOW" } },
    },
  },
  druid_feralas = {
    class = "DRUID",
    name = "Feralas",
    indoorSafe = false,
    patterns = { "feralas", "un'goro crater", "ungoro crater", "un'goro", "ungoro" },
    lines = {
      honorable = { { "say", "From Feralas's emerald wilds to Un'Goro's primeval basin, untamed nature endures here in its fiercest, purest form.", "SALUTE" } },
      boisterous = { { "emote", "grins wide amid the giant canopy and wild beasts. \"Massive trees, roaring primeval lizards - now THIS is real druidic country!\"", "ROAR" } },
      mystic = { { "emote", "reads the vibrant life-force pulsing through Feralas and Un'Goro. \"Ancient Dreamways and titan-shaped earth still thrumming with growth.\"", "NOD" } },
      cunning = { { "say", "In wilds this deep, even the ferns look hungry. Shift fast, read the trails, and let the clumsy travelers feed the predators.", "CHUCKLE" } },
      grim = { { "emote", "watches the dense jungle foliage with keen eyes. \"The wilds of Feralas and Un'Goro spare no one who forgets their place in the cycle.\"", "NOD" } },
      jovial = { { "say", "If you ever wanted to swap stories with a forty-foot fern or a grumpy devilsaur, {pal}, these southern wilds are the spot!", "LAUGH" } },
      spiritual = { { "emote", "inclines the head to the thriving wild life all around. \"May {spirits} keep these ancient emerald basins wild and unbroken.\"", "BOW" } },
    },
  },
  druid_sunken_temple = {
    class = "DRUID",
    name = "Sunken Temple",
    indoorSafe = true,
    patterns = { "temple of atal'hakkar", "temple of atalhakkar", "atal'hakkar", "atalhakkar", "sunken temple", "swamp of sorrows" },
    lines = {
      honorable = { { "say", "Ysera's green dragonflight gave everything to seal Atal'Hakkar beneath this mire. We finish the cleansing they began.", "SALUTE" } },
      boisterous = { { "emote", "cracks knuckles inside the drowned stonework of Atal'Hakkar. \"Blood-troll hexes and nightmare drakes? Time to wake this temple up!\"", "ROAR" } },
      mystic = { { "emote", "frowns at the heavy Emerald Nightmare haze around Atal'Hakkar. \"Eranikus's sorrowful dream still echoes off these sunken walls.\"", "NOD" } },
      cunning = { { "say", "Atal'Hakkar is a maze of drowned stairs and corrupted green drakes - stay tight, watch the sleeping gas, and break the idols.", "NOD" } },
      grim = { { "emote", "studies the slime-slick carvings of the Sunken Temple. \"Even Ysera's chosen fell to Nightmare taint here. Show mercy by ending their torment.\"", "NOD" } },
      jovial = { { "say", "Drowned ruins, moody green dragons, and swamp-damp fur - every druid's favorite kind of field trip in Swamp of Sorrows, {pal}!", "CHUCKLE" } },
      spiritual = { { "emote", "bows sorrowfully within the shadow of Atal'Hakkar. \"May {spirits} free the trapped green flight from this sunken nightmare.\"", "BOW" } },
    },
  },

  -- ============================================================= PALADIN (6) ==
  paladin_stratholme = {
    class = "PALADIN",
    name = "Stratholme",
    indoorSafe = true,
    patterns = { "stratholme" },
    lines = {
      honorable = { { "emote", "raises a steadfast salute amid Stratholme's charred stones. \"The Silver Hand fractured at these gates, yet true justice endures.\"", "SALUTE" } },
      boisterous = { { "say", "Stratholme's flames will never outburn righteous fury! Swing wide and bring the Light back to every cobbled street!", "ROAR" } },
      mystic = { { "emote", "feels the lingering clash of sacred vows and dark ruin in Stratholme. \"Even through relentless ash, a quiet spark of grace persists.\"", "NOD" } },
      cunning = { { "say", "Stratholme teaches every paladin two lessons: zeal without mercy breeds Scarlet fanatics, and mercy without steel loses the city.", "NOD" } },
      grim = { { "emote", "sets a jaw of iron among Stratholme's embers. \"Uther refused the purge; Arthas chose ruin. Our oath is to carry the Light cleaner.\"", "NOD" } },
      jovial = { { "say", "Not the warmest homecoming for a paladin in Stratholme, {pal}, but nothing lifts the mood like consecrating a square full of ghouls!", "CHUCKLE" } },
      spiritual = { { "emote", "kneels a heartbeat on Stratholme's scorched cobbles. \"May {spirits} embrace the innocent souls lost when this proud city fell.\"", "KNEEL" } },
    },
  },
  paladin_scarlet = {
    class = "PALADIN",
    name = "Scarlet Monastery",
    indoorSafe = true,
    patterns = { "scarlet monastery" },
    lines = {
      honorable = { { "say", "These cloisters of the Scarlet Monastery once trained humble knights of the Light. Watching their zeal curdle into cruelty is a bitter grief.", "SALUTE" } },
      boisterous = { { "emote", "hefts a weapon boldly beneath the crimson banners of Scarlet Monastery. \"They wear bright red and shout loud, yet our Light hits twice as true!\"", "FLEX" } },
      mystic = { { "emote", "reads the warped radiance inside Scarlet Monastery. \"The Light answers conviction even when a dreadlord whispers behind the pulpit.\"", "NOD" } },
      cunning = { { "say", "The Scarlet Crusade kept all the shining armor of the Silver Hand and threw away every ounce of common sense. Easy to outthink.", "CHUCKLE" } },
      grim = { { "emote", "glares down the crimson halls of Scarlet Monastery. \"Blind hatred wearing a paladin's tabard is worse than any ghoul. Cut it clean.\"", "NOD" } },
      jovial = { { "say", "Lovely stonework in Scarlet Monastery, {pal} - shame the hosts are completely unhinged and never stop yelling about purges!", "LAUGH" } },
      spiritual = { { "emote", "bows with solemn sorrow inside Scarlet Monastery. \"May {spirits} remind every faithful heart that compassion must govern strength.\"", "BOW" } },
    },
  },
  paladin_plaguelands = {
    class = "PALADIN",
    name = "the Plaguelands",
    indoorSafe = true,
    patterns = { "uther's tomb", "uthers tomb", "light's hope chapel", "lights hope chapel", "hearthglen", "tyr's hand", "tyrs hand", "western plaguelands", "eastern plaguelands" },
    lines = {
      honorable = { { "emote", "salutes smartly across Lordaeron's fallen borderlands. \"From Uther's Tomb to Light's Hope Chapel, the Silver Hand's oath still stands unbroken.\"", "SALUTE" } },
      boisterous = { { "say", "Look at Light's Hope Chapel and Tyr's Hand standing stubborn against the Scourge! Not even a plague can break paladin steel!", "CHEER" } },
      mystic = { { "emote", "senses the hallowed resonance beneath these blighted borderlands. \"Beneath Light's Hope rest a thousand heroes whose vigil defies the dark.\"", "NOD" } },
      cunning = { { "say", "Between Hearthglen's towers and Light's Hope Chapel, the Argent Dawn proved old rivals can share a barricade when the dead come knocking.", "CHUCKLE" } },
      grim = { { "emote", "rests a gauntleted hand over the heart in these haunted marches. \"Uther fell on this soil. Every stride forward honors that sacrifice.\"", "NOD" } },
      jovial = { { "say", "Plagued mushrooms everywhere out here, {pal}, yet Light's Hope Chapel still keeps the warmest lanterns in the northern kingdoms!", "CHUCKLE" } },
      spiritual = { { "emote", "bows in quiet prayer upon this hallowed ground. \"May {spirits} watch over Uther's resting place and fortify Light's Hope forever.\"", "BOW" } },
    },
  },
  paladin_lordaeron = {
    class = "PALADIN",
    name = "Ruins of Lordaeron",
    indoorSafe = true,
    patterns = { "ruins of lordaeron", "tirisfal glades" },
    lines = {
      honorable = { { "say", "Within the Ruins of Lordaeron, the Knights of the Silver Hand once swore their earliest vows. Fallen stones cannot erase true honor.", "SALUTE" } },
      boisterous = { { "emote", "stands square-shouldered amid the broken arches of Tirisfal. \"Lordaeron's bells may lie silent, yet our hammers still ring loud!\"", "CHEER" } },
      mystic = { { "emote", "listens to the solemn hush of Lordaeron's shattered throne room. \"Echoes of Terenas's court and fallen paladins linger in every cracked tile.\"", "NOD" } },
      cunning = { { "say", "Lordaeron's fallen ramparts remind every knight that betrayal starts inside the throne room long before the siege engines arrive.", "NOD" } },
      grim = { { "emote", "looks upon the broken crest of Lordaeron without flinching. \"A crown shattered in one afternoon. Never drop your guard for a moment.\"", "NOD" } },
      jovial = { { "say", "Bit gloomy around Tirisfal and the Ruins of Lordaeron, {pal}, so let us bring enough bright Light to make the cobbles gleam again!", "CHUCKLE" } },
      spiritual = { { "emote", "bows softly over the weathered flags of Lordaeron. \"May {spirits} grant eternal rest to the defenders of this fallen realm.\"", "BOW" } },
    },
  },
  paladin_stormwind = {
    class = "PALADIN",
    name = "Stormwind City",
    indoorSafe = true,
    patterns = { "cathedral square", "stormwind city", "stormwind" },
    lines = {
      honorable = { { "emote", "salutes beneath the grand arches of Stormwind's Cathedral Square. \"Archbishop Faol forged the Silver Hand to shield the innocent.\"", "SALUTE" } },
      boisterous = { { "say", "Polished marble, ringing bells, and shining plate in Stormwind City! Nothing fires up a paladin like Cathedral Square!", "CHEER" } },
      mystic = { { "emote", "feels the steady radiance woven through Stormwind's stonework. \"Generations of solemn oaths still warm the nave of the Cathedral.\"", "NOD" } },
      cunning = { { "say", "Stormwind's paladins polish their shields in Cathedral Square while nobles scheme in the Keep - keep one eye on both.", "CHUCKLE" } },
      grim = { { "emote", "scans Stormwind's rebuilt ramparts with quiet pride. \"This city burned once in the First War and rose in stone. Duty endures.\"", "NOD" } },
      jovial = { { "say", "If you ever lose a paladin in Stormwind City, {pal}, just check Cathedral Square - someone is always polishing shoulderplates!", "LAUGH" } },
      spiritual = { { "emote", "bows reverently before the golden light of Stormwind's sanctuary. \"May {spirits} bless these halls and steady every defender within.\"", "BOW" } },
    },
  },
  paladin_scholomance = {
    class = "PALADIN",
    name = "Scholomance",
    indoorSafe = true,
    patterns = { "scholomance" },
    lines = {
      honorable = { { "say", "Scholomance's dark vaults defile everything the Silver Hand swore to protect. Let our hammers bring clean reckoning to every chamber.", "SALUTE" } },
      boisterous = { { "emote", "slams a gauntlet down in Scholomance's dim hall. \"An entire school of necromancers? Sounds like prime target practice for Exorcism!\"", "ROAR" } },
      mystic = { { "emote", "lifts a glowing palm against Scholomance's chill gloom. \"Unholy runes choke these crypts, yet even one spark of the Light scatters them.\"", "NOD" } },
      cunning = { { "say", "Darkmaster Gandling hid Scholomance under an island fortress thinking paladins would not swim the moat. Poor calculation.", "CHUCKLE" } },
      grim = { { "emote", "steps forward through Scholomance's bone-lined cellar. \"No mercy for the Cult of the Damned. Burn their work to ash.\"", "NOD" } },
      jovial = { { "say", "Funny how every undead scholar in Scholomance suddenly remembers another appointment when a paladin walks in glowing, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "offers a quiet prayer amid Scholomance's dark alcoves. \"May {spirits} unbind every captive soul trapped within these grim cellars.\"", "BOW" } },
    },
  },

  -- ============================================================== PRIEST (6) ==
  priest_cathedral = {
    class = "PRIEST",
    name = "the Cathedral",
    indoorSafe = true,
    patterns = { "stormwind cathedral", "cathedral square", "scarlet monastery" },
    lines = {
      honorable = { { "emote", "inclines the head beneath the vaulted cathedral arches. \"True clergy serve the wounded and humble, never the vanity of zealots.\"", "BOW" } },
      boisterous = { { "say", "Hear the acoustics in these vaulted cathedral halls! One proper hymn in here could patch up an entire warband!", "CHEER" } },
      mystic = { { "emote", "listens to the quiet cadence of devotion echoing off cathedral stone. \"Centuries of prayer leave a luminous imprint in the mortar.\"", "NOD" } },
      cunning = { { "say", "Whether in Stormwind's Cathedral or Scarlet Monastery, remember: robes and incense make a fine show, yet deeds reveal the heart.", "CHUCKLE" } },
      grim = { { "emote", "studies the tall nave walls with composed eyes. \"Sanctuaries stand only while their stewards resist corruption from within.\"", "NOD" } },
      jovial = { { "say", "Say what you like about cathedral life, {pal}, nobody ever runs short on candles or dramatic choral echoing!", "CHUCKLE" } },
      spiritual = { { "emote", "folds both palms in serene reflection beneath the high arches. \"May {spirits} illuminate every soul who seeks solace here.\"", "BOW" } },
    },
  },
  priest_lights_hope = {
    class = "PRIEST",
    name = "Light's Hope",
    indoorSafe = true,
    patterns = { "light's hope chapel", "lights hope chapel", "stratholme", "eastern plaguelands" },
    lines = {
      honorable = { { "say", "In Eastern Plaguelands and Stratholme's shadow, Light's Hope Chapel proves that steadfast faith outlasts every plague.", "SALUTE" } },
      boisterous = { { "emote", "raises a glowing staff high across these embattled marches. \"Not a single lich could snuff out Light's Hope - keep the faith blazing!\"", "CHEER" } },
      mystic = { { "emote", "attunes to the quiet sanctuary wards around Light's Hope. \"Beneath blighted soil, sacred memory forms an unbroken shield.\"", "NOD" } },
      cunning = { { "say", "A small wooden chapel holding off an army of undead in the Plaguelands? Either divine grace or very clever warding - likely both.", "CHUCKLE" } },
      grim = { { "emote", "surveys the ash-stained road between Light's Hope and Stratholme. \"We mend the living and lay the restless dead to sleep. No rest till done.\"", "NOD" } },
      jovial = { { "say", "If a tiny chapel can stay standing right next door to Stratholme, {pal}, I reckon our spirits can weather anything!", "CHUCKLE" } },
      spiritual = { { "emote", "bows tenderly in memory of the fallen of the Plaguelands. \"May {spirits} cradle Light's Hope and soothe every grieving heart.\"", "BOW" } },
    },
  },
  priest_darnassus = {
    class = "PRIEST",
    name = "Temple of the Moon",
    indoorSafe = true,
    patterns = { "temple of the moon", "darnassus" },
    lines = {
      honorable = { { "emote", "bows gracefully within Darnassus's silver sanctuary. \"Tyrande's Sisterhood kept Elune's vigil across ten thousand years of trial.\"", "BOW" } },
      boisterous = { { "say", "What a grand marble sanctuary in Darnassus! Silver braziers, ancient songs, and enough serenity to calm a raging warrior!", "CHEER" } },
      mystic = { { "emote", "senses the cool silver serenity of the Temple of the Moon. \"Elune's hymns weave healing and starborn vigilance into one thread.\"", "NOD" } },
      cunning = { { "say", "Do not mistake Darnassus's tranquil priests for soft scholars - the Temple of the Moon trained warriors who outlasted empires.", "CHUCKLE" } },
      grim = { { "emote", "observes the ancient silver pillars of Darnassus quietly. \"Immortal memory carries heavy grief; faith here is tempered like steel.\"", "NOD" } },
      jovial = { { "say", "So peaceful here in Darnassus's Temple of the Moon, {pal} - I almost feel guilty speaking above a polite whisper!", "CHUCKLE" } },
      spiritual = { { "emote", "kneels softly before the silver basin of Darnassus. \"May {spirits} honor Elune's gentle radiance and bring clarity to our path.\"", "KNEEL" } },
    },
  },
  priest_undercity = {
    class = "PRIEST",
    name = "Undercity",
    indoorSafe = true,
    patterns = { "undercity", "ruins of lordaeron" },
    lines = {
      honorable = { { "say", "Beneath Lordaeron's fallen crown in Undercity, even fractured souls wrestle with discipline, shadow, and the hard road of endurance.", "NOD" } },
      boisterous = { { "emote", "grins boldly beneath Undercity's vaulted green canals. \"Light or Forgotten Shadow, you cannot say these Forsaken clerics lack grit!\"", "LAUGH" } },
      mystic = { { "emote", "studies the quiet duality humming through Undercity's crypts. \"Here the Cult of Forgotten Shadow balances willpower against the void.\"", "NOD" } },
      cunning = { { "say", "Undercity's priests know a secret the cathedrals dislike: shadow and radiance are two sides of the same disciplined mind.", "CHUCKLE" } },
      grim = { { "emote", "walks steadily along Undercity's cold stone rings. \"When the Light burns the hand that calls it, willpower alone keeps the mind whole.\"", "NOD" } },
      jovial = { { "say", "Lovely cavernous echoes down here in Undercity, {pal}, though the apothecaries' incense smells a bit livelier than sandalwood!", "CHUCKLE" } },
      spiritual = { { "emote", "bows with quiet compassion beneath Lordaeron's ruins. \"May {spirits} grant peace to every weary soul walking these sunken halls.\"", "BOW" } },
    },
  },
  priest_shadowfang = {
    class = "PRIEST",
    name = "Shadowfang Keep",
    indoorSafe = true,
    patterns = { "shadowfang keep", "silverpine forest" },
    lines = {
      honorable = { { "say", "Archmage Arugal's madness cursed Baron Silverlaine's fortress in Silverpine. A priest's duty is to bring light to Shadowfang's dark halls.", "SALUTE" } },
      boisterous = { { "emote", "lifts a bright ward along Shadowfang's gloomy stonework. \"Howling worgen and restless ghosts? Nothing a loud hymn and holy fire cannot cure!\"", "CHEER" } },
      mystic = { { "emote", "feels the ragged rift-echoes clinging to Shadowfang Keep. \"Feral curses and grieving spirits tangle tightly inside these ancient walls.\"", "NOD" } },
      cunning = { { "say", "Shadowfang Keep is what happens when an archmage summons monsters from another realm and forgets to bring a cleric for cleanup.", "CHUCKLE" } },
      grim = { { "emote", "tightens a grip on sacred wards in Silverpine's gloom. \"Arugal broke faith with the living here. Lay Silverlaine's household to rest.\"", "NOD" } },
      jovial = { { "say", "Drafty battlements, howling tenants, and zero hospitality at Shadowfang Keep, {pal} - definitely needs a thorough blessing!", "CHUCKLE" } },
      spiritual = { { "emote", "murmurs a gentle benediction inside Shadowfang's chill shadows. \"May {spirits} release the sorrowful souls bound to Silverlaine's keep.\"", "BOW" } },
    },
  },
  priest_hyjal = {
    class = "PRIEST",
    name = "Mount Hyjal",
    indoorSafe = true,
    patterns = { "hyjal summit", "barrow deeps", "mount hyjal" },
    lines = {
      honorable = { { "emote", "bows with deep reverence across Mount Hyjal's sacred heights. \"Countless healers and wardens stood firm here to guard the World Tree.\"", "BOW" } },
      boisterous = { { "say", "Feel the sacred power pulsing across Mount Hyjal and the Barrow Deeps! Every prayer rings twice as strong on this peak!", "CHEER" } },
      mystic = { { "emote", "senses ancient choral threads woven through Hyjal's stone and roots. \"Grace, memory, and vigilance converge upon this summit.\"", "NOD" } },
      cunning = { { "say", "History remembers the generals at Hyjal Summit, yet every seasoned priest knows the healers kept the line breathing.", "CHUCKLE" } },
      grim = { { "emote", "looks calmly across Mount Hyjal's storied trails. \"Great miracles demand heavy sacrifice. Keep your wards raised and your mind clear.\"", "NOD" } },
      jovial = { { "say", "Standing atop Mount Hyjal makes every sermon sound twice as profound, {pal} - even my regular cough echoes like a blessing!", "LAUGH" } },
      spiritual = { { "emote", "inclines the head in quiet gratitude upon Mount Hyjal. \"May {spirits} preserve this hallowed summit and guide every pilgrim's steps.\"", "BOW" } },
    },
  },

  -- ============================================================= WARLOCK (6) ==
  warlock_blasted_lands = {
    class = "WARLOCK",
    name = "Blasted Lands",
    indoorSafe = false,
    patterns = { "tainted scar", "dark portal", "blasted lands" },
    lines = {
      honorable = { { "say", "The Dark Portal in the Blasted Lands stands as a grim monument to Gul'dan's treachery. We master fel fire so no demon masters us.", "SALUTE" } },
      boisterous = { { "emote", "grins fiercely at the crimson dust of the Blasted Lands. \"Feel that crackling rift energy by the Dark Portal? Pure fuel for a warlock!\"", "LAUGH" } },
      mystic = { { "emote", "traces a glowing violet sigil above the Tainted Scar's scorched earth. \"The planar seam here still bleeds faint whispers of the Twisting Nether.\"", "NOD" } },
      cunning = { { "say", "Gul'dan traded an entire world at the Dark Portal and still died in a tomb. Always read the fine print before signing a pact.", "CHUCKLE" } },
      grim = { { "emote", "stares coldly toward the Tainted Scar. \"Red dirt and scorched bones - this is what happens when a caster serves the Legion instead of chaining it.\"", "NOD" } },
      jovial = { { "say", "Lovely warm dry heat out here in the Blasted Lands, {pal} - my imp practically thinks we came on holiday!", "LAUGH" } },
      spiritual = { { "emote", "bows solemnly toward the scarred plains of the Dark Portal. \"May {spirits} strengthen our will so shadow remains our servant, never our master.\"", "BOW" } },
    },
  },
  warlock_felwood = {
    class = "WARLOCK",
    name = "Felwood",
    indoorSafe = true,
    patterns = { "shadow hold", "jaedenar", "felwood" },
    lines = {
      honorable = { { "say", "The Shadow Council schemes inside Jaedenar and Shadow Hold, yet our craft serves Azeroth's survival, not their reckless cult.", "NOD" } },
      boisterous = { { "emote", "snaps a spark of green flame inside Felwood's gloom. \"Jaedenar's cultists think they own the fel? Let us show them real summoning craft!\"", "ROAR" } },
      mystic = { { "emote", "reads the sulfurous runes etched around Shadow Hold. \"Sloppy binding circles - Jaedenar's adepts invite the very chaos they pretend to rule.\"", "NO" } },
      cunning = { { "say", "Jaedenar's Shadow Hold is packed with ambitious warlocks stabbing each other in the back. Watch their circles and steal the good tricks.", "CHUCKLE" } },
      grim = { { "emote", "eyes the blighted hollows of Felwood and Jaedenar. \"Gul'dan's Skull poisoned these roots. Never let power rot your judgment.\"", "NOD" } },
      jovial = { { "say", "Ah, Jaedenar in Felwood, {pal} - all the glowing green puddles of a proper warlock lounge, minus any decent manners!", "CHUCKLE" } },
      spiritual = { { "emote", "whispers a ward of containment near Shadow Hold. \"May {spirits} keep our resolve clear amid the corrupted echoes of Felwood.\"", "BOW" } },
    },
  },
  warlock_desolace = {
    class = "WARLOCK",
    name = "Desolace",
    indoorSafe = false,
    patterns = { "mannoroc coven", "shadowbreak", "desolace" },
    lines = {
      honorable = { { "say", "The Burning Blade's altars at Mannoroc Coven twist dark arts toward mindless ruin. True warlocks bind demons; fools worship them.", "SALUTE" } },
      boisterous = { { "emote", "laughs darkly across Desolace's ash-grey flats. \"Mannoroc Coven's cultists keep summoning fresh targets for Banish - how thoughtful of them!\"", "LAUGH" } },
      mystic = { { "emote", "senses residual summoning tethers along Mannoroc Coven and Shadowbreak. \"Dozens of clumsy rifts fray the ether across Desolace.\"", "NOD" } },
      cunning = { { "say", "Mannoroc Coven's warlocks leave half their summoning braziers unguarded in Desolace. Amateur work, easy pickings.", "CHUCKLE" } },
      grim = { { "emote", "surveys the bleak wastes of Desolace without blinking. \"Nothing grows near Mannoroc Coven. Power without discipline leaves only dust.\"", "NOD" } },
      jovial = { { "say", "Desolace has kodo bones, bleak ash, and the Mannoroc Coven throwing infernal parties without inviting us, {pal}!", "CHUCKLE" } },
      spiritual = { { "emote", "inclines the head over Desolace's grey sands. \"May {spirits} hold steady against the reckless summonings of Shadowbreak and Mannoroc.\"", "BOW" } },
    },
  },
  warlock_diremaul = {
    class = "WARLOCK",
    name = "Dire Maul",
    indoorSafe = true,
    patterns = { "capital gardens", "dire maul" },
    lines = {
      honorable = { { "say", "In Dire Maul's Capital Gardens, Highborne arcanists bound Immol'thar for ten thousand years - proof that reckless siphon craft always exacts a price.", "NOD" } },
      boisterous = { { "emote", "grins wickedly among the broken pylons of Dire Maul. \"Binding a void hound to power a whole city? Bold move, Shen'dralar - messy ending!\"", "LAUGH" } },
      mystic = { { "emote", "studies the crystal prison pylons of Dire Maul's Capital Gardens. \"Masterful containment geometry, though hubris cracked every seal.\"", "NOD" } },
      cunning = { { "say", "Every warlock should tour Dire Maul's Capital Gardens once: brilliant demon-binding pylons, terrible exit strategy.", "CHUCKLE" } },
      grim = { { "emote", "eyes the crumbling Highborne columns of Dire Maul. \"Feed too long on a captive demon and you become its prisoner instead. Remember that.\"", "NOD" } },
      jovial = { { "say", "Say what you want about Dire Maul, {pal}, the Capital Gardens proved demons make terrible long-term houseguests!", "LAUGH" } },
      spiritual = { { "emote", "offers a calm nod within Dire Maul's hushed vaults. \"May {spirits} keep our ambition tethered by wisdom within these ruined halls.\"", "BOW" } },
    },
  },
  warlock_blackrock = {
    class = "WARLOCK",
    name = "Blackrock",
    indoorSafe = true,
    patterns = { "blackrock depths", "blackrock spire", "blackrock mountain", "burning steppes", "searing gorge" },
    lines = {
      honorable = { { "say", "Blackrock's volcanic shadow recalls the Old Horde's warlocks and Dark Iron summoners alike. We wield flame with iron restraint.", "SALUTE" } },
      boisterous = { { "emote", "warms both palms toward Blackrock's volcanic glow. \"Brimstone, obsidian, and roaring magma - feels like home for a master of hellfire!\"", "CHEER" } },
      mystic = { { "emote", "reads the scorched summoning scars across Blackrock's obsidian halls. \"Fire elementals and dark pacts alike left deep grooves in this stone.\"", "NOD" } },
      cunning = { { "say", "Between Searing Gorge and Blackrock Spire, half the locals play with fire they cannot control. Makes our job much simpler.", "CHUCKLE" } },
      grim = { { "emote", "gazes across Blackrock's soot-blackened stonework. \"Emperor Thaurissan summoned doom here; the Old Horde bled here. Keep your soul shards close.\"", "NOD" } },
      jovial = { { "say", "No need to conjure a warm spark in Blackrock, {pal} - the whole mountain is already set to broil!", "LAUGH" } },
      spiritual = { { "emote", "bows quietly amid Blackrock's heated haze. \"May {spirits} temper our fire with clear judgment inside these blazing depths.\"", "BOW" } },
    },
  },
  warlock_deadwind = {
    class = "WARLOCK",
    name = "Deadwind and Scholomance",
    indoorSafe = true,
    patterns = { "scholomance", "deadwind pass" },
    lines = {
      honorable = { { "say", "Deadwind's haunted pass and Scholomance's crypts mark where dark scholarship lost its soul. Discipline separates our path from theirs.", "NOD" } },
      boisterous = { { "emote", "chuckles with a sharp glint in the dark halls. \"Forbidden tomes, restless shadows, and zero squeamish onlookers - a warlock's favorite scenery!\"", "CHUCKLE" } },
      mystic = { { "emote", "traces a ward against the necrotic chill of these shadowed grounds. \"Ancient ley-scars and dark grimoires whisper loudly in places like this.\"", "NOD" } },
      cunning = { { "say", "Medivh's tower and Gandling's cellars both drew ambitious casters - only the clever ones walked back out with their wits intact.", "CHUCKLE" } },
      grim = { { "emote", "keeps a cool grip on a glowing soul shard. \"Shadows linger thick along Deadwind Pass and Scholomance. Command them or be swallowed.\"", "NOD" } },
      jovial = { { "say", "Cheerful neighborhood around Deadwind and Scholomance, {pal} - practically begging for a proper curse or two!", "LAUGH" } },
      spiritual = { { "emote", "inclines the head amid the chill dark. \"May {spirits} anchor our minds whenever we step through halls haunted by dark ambition.\"", "BOW" } },
    },
  },

  -- ============================================================== SHAMAN (6) ==
  shaman_durotar_mulgore = {
    class = "SHAMAN",
    name = "the Horde Heartlands",
    indoorSafe = true,
    patterns = { "valley of wisdom", "orgrimmar", "thunder bluff", "mulgore", "the barrens", "barrens" },
    lines = {
      honorable = { { "emote", "salutes the ancestral totems of the Horde heartlands. \"From Orgrimmar's Valley of Wisdom to Thunder Bluff, Thrall and Cairne restored the old shamanic path.\"", "SALUTE" } },
      boisterous = { { "say", "Hear the drums echo from Orgrimmar to Thunder Bluff! Earth, storm, and ancestral thunder run deep in this red soil!", "CHEER" } },
      mystic = { { "emote", "listens to the steady pulse of earth and spirit across these heartlands. \"The elements remember the oath that rebuilt our tribes.\"", "NOD" } },
      cunning = { { "say", "Fools think the Barrens and Durotar are empty dust - any shaman knows the earth spirits here hear every footstep for miles.", "CHUCKLE" } },
      grim = { { "emote", "plants a steady boot upon the ancestral stone. \"We broke the blood curse and earned back the elements' trust. Never squander it.\"", "NOD" } },
      jovial = { { "say", "Warm stone, wise elders in Valley of Wisdom and Thunder Bluff, and cooperative earth spirits - good to be on home turf, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "bows gently in gratitude to the ancestral lands. \"May {spirits} bless the tribes of Mulgore, the Barrens, and Orgrimmar alike.\"", "BOW" } },
    },
  },
  shaman_blackrock = {
    class = "SHAMAN",
    name = "Blackrock",
    indoorSafe = true,
    patterns = { "blackrock depths", "blackrock mountain", "burning steppes", "searing gorge" },
    lines = {
      honorable = { { "say", "Blackrock's tortured stone cries out from ancient elemental enslavement. We answer the mountain's fury with respect and balance.", "SALUTE" } },
      boisterous = { { "emote", "grins boldly in the volcanic heat of Blackrock. \"Fire and earth roaring at full boil! Keep your grounding totems ready!\"", "ROAR" } },
      mystic = { { "emote", "places a hand near Blackrock's warm obsidian wall. \"The magma spirits here burn with centuries of anger since the Dark Iron summoning.\"", "NOD" } },
      cunning = { { "say", "Blackrock's fire elementals are furious for a reason - Dark Iron sorcerers chained them in the deep forge. Tread smart around the lava.", "CHUCKLE" } },
      grim = { { "emote", "steadies a breath in Blackrock's choking ash. \"Forced bindings turn noble elements into raging beasts. Restore order by force if needed.\"", "NOD" } },
      jovial = { { "say", "Ask the fire spirits nicely in Blackrock, {pal}, and they still try to singe your eyebrows - stubborn bunch down here!", "LAUGH" } },
      spiritual = { { "emote", "bows respectfully to the restless flame of Blackrock. \"May {spirits} soothe the ancient elemental wound carved into this mountain.\"", "BOW" } },
    },
  },
  shaman_maraudon = {
    class = "SHAMAN",
    name = "Maraudon",
    indoorSafe = true,
    patterns = { "maraudon", "desolace" },
    lines = {
      honorable = { { "say", "Within Maraudon's crystal caverns, Princess Theradras's grief drained Desolace dry. Restoring harmony here honors earth and water alike.", "SALUTE" } },
      boisterous = { { "emote", "admires the roaring subterranean waterfalls of Maraudon. \"Crystal caverns, raging stone giants, and thunderous water - what a shrine!\"", "CHEER" } },
      mystic = { { "emote", "listens to the resonant hum of Maraudon's singing pools. \"Deep earth-mother power and sorrowful elemental currents collide in these caves.\"", "NOD" } },
      cunning = { { "say", "Theradras stole half the life out of Desolace to hide inside Maraudon's crystal halls. Bring clean water totems and watch the poison.", "CHUCKLE" } },
      grim = { { "emote", "eyes the crystal-studded grottoes of Maraudon steadily. \"When an elemental princess loses balance, an entire land turns to ash.\"", "NOD" } },
      jovial = { { "say", "Who knew a bleak desert like Desolace hid subterranean waterfalls and mossy halls like Maraudon, {pal}? Earth spirits love a good twist!", "CHUCKLE" } },
      spiritual = { { "emote", "kneels briefly beside Maraudon's clear underground pools. \"May {spirits} bring peace to Zaetar's tomb and mend Desolace's parched earth.\"", "KNEEL" } },
    },
  },
  shaman_drowned = {
    class = "SHAMAN",
    name = "the Drowned Waters",
    indoorSafe = true,
    patterns = { "the drowned city", "drowned city", "riverglades", "azshara" },
    lines = {
      honorable = { { "say", "From The Drowned City's sunken stonework to Azshara's tides and Riverglades, ancient water spirits remember the Sundering's roar.", "SALUTE" } },
      boisterous = { { "emote", "laughs heartily at the surging water-craft of these shores. \"Tides, rushing rivers, and ancient sunken halls - water totems sing loud here!\"", "CHEER" } },
      mystic = { { "emote", "listens to the deep tidal cadence of The Drowned City and Riverglades. \"Restless currents carry old memories beneath every wave.\"", "NOD" } },
      cunning = { { "say", "Water always reclaims arrogant stonework - ask the ruins of Azshara and The Drowned City. Stay light on your feet near deep tides.", "CHUCKLE" } },
      grim = { { "emote", "watches the dark water-lines along these ancient walls. \"The ocean broke empires here once. Respect the tide before it drags you under.\"", "NOD" } },
      jovial = { { "say", "Good thing shamans bring Water Walking, {pal} - between Riverglades and The Drowned City, dry boots are a rare treasure!", "LAUGH" } },
      spiritual = { { "emote", "bows with serene respect to the surging waters. \"May {spirits} calm the restless tides of The Drowned City, Azshara, and Riverglades.\"", "BOW" } },
    },
  },
  shaman_hyjal = {
    class = "SHAMAN",
    name = "Mount Hyjal",
    indoorSafe = true,
    patterns = { "hyjal summit", "barrow deeps", "mount hyjal" },
    lines = {
      honorable = { { "emote", "salutes the elemental harmony of Mount Hyjal. \"Here the Horde's shamans fought beside druids and defenders to preserve Azeroth.\"", "SALUTE" } },
      boisterous = { { "say", "Thunder rolls right off Mount Hyjal's cliffs! Earth, flame, and storm answer loud from Hyjal Summit down to the Barrow Deeps!", "ROAR" } },
      mystic = { { "emote", "attunes to the ancient elemental chorus beneath Mount Hyjal. \"Root, stone, and living water weave an unbroken chord through this peak.\"", "NOD" } },
      cunning = { { "say", "Mount Hyjal taught every faction one plain truth: when the world is on the line, a steady totem line beats proud speeches.", "CHUCKLE" } },
      grim = { { "emote", "plants firm footing along Mount Hyjal's ancient ridge. \"The elements bled for this mountain once. Stand ready to defend it again.\"", "NOD" } },
      jovial = { { "say", "Every totem I drop on Mount Hyjal hums a half-step louder, {pal} - the spirits clearly love the view up here!", "CHUCKLE" } },
      spiritual = { { "emote", "bows in deep reverence upon Mount Hyjal's sacred slopes. \"May {spirits} keep earth, water, and life in balance across this peak.\"", "BOW" } },
    },
  },
  shaman_wailing = {
    class = "SHAMAN",
    name = "Wailing Caverns",
    indoorSafe = true,
    patterns = { "wailing caverns", "thousand needles" },
    lines = {
      honorable = { { "say", "Naralex's broken dream twisted Wailing Caverns' underground springs, while Thousand Needles' stone mesas stand as ancient spirit spires.", "SALUTE" } },
      boisterous = { { "emote", "grins at the echoing caverns and towering rock pillars. \"Steam vents, coiled serpents, and wild cavern echoes - great ground to test a totem!\"", "CHEER" } },
      mystic = { { "emote", "hears the haunting sigh running through Wailing Caverns' vents. \"Trapped water spirits and nightmare roots still plead for release.\"", "NOD" } },
      cunning = { { "say", "Wailing Caverns' twisting tunnels swallow careless travelers whole - follow the water's flow and you will always find the fang-lords.", "CHUCKLE" } },
      grim = { { "emote", "checks the damp cavern stonework with steady eyes. \"Even noble dreams sour when forced upon the earth. Cleanse the taint cleanly.\"", "NOD" } },
      jovial = { { "say", "Between Wailing Caverns' maze and Thousand Needles' narrow bridges, {pal}, the elements definitely have a sense of humor!", "LAUGH" } },
      spiritual = { { "emote", "bows gently to the subterranean springs of the caverns. \"May {spirits} heal these troubled waters and restore quiet to the mesas.\"", "BOW" } },
    },
  },

  -- =============================================================== ROGUE (6) ==
  rogue_ravenholdt = {
    class = "ROGUE",
    name = "Ravenholdt",
    indoorSafe = true,
    patterns = { "ravenholdt", "alterac mountains", "hillsbrad foothills" },
    lines = {
      honorable = { { "emote", "offers a discreet nod toward the northern passes. \"Lord Jorach Ravenholdt's house upholds a strict code among blades in the dark.\"", "NOD" } },
      boisterous = { { "say", "Ha! Hillsbrad and Alterac's hidden trails lead right up to Ravenholdt Manor - every pickpocket's favorite finishing school!", "CHUCKLE" } },
      mystic = { { "emote", "scans the misty mountain folds of Alterac and Hillsbrad. \"Old Syndicate whispers and Ravenholdt shadow-marks cross every trail here.\"", "NOD" } },
      cunning = { { "say", "Remember the first rule of Ravenholdt in these hills: never boast about the lock you picked until you are two zones away.", "CHUCKLE" } },
      grim = { { "emote", "checks the hilt of a concealed blade along Alterac's rocky passes. \"Ravenholdt trains survivors, not heroes. Keep your shadow close.\"", "NOD" } },
      jovial = { { "say", "Lovely manor hidden up in these hills, {pal} - just do not ask Ravenholdt's instructors where your coin purse went!", "LAUGH" } },
      spiritual = { { "emote", "inclines the head quietly along the mountain paths. \"May {spirits} keep our footsteps silent and our blades true to our word.\"", "BOW" } },
    },
  },
  rogue_deadmines = {
    class = "ROGUE",
    name = "The Deadmines",
    indoorSafe = true,
    patterns = { "the deadmines", "deadmines", "westfall" },
    lines = {
      honorable = { { "say", "Edwin VanCleef's Stonemasons built Stormwind's walls before turning to banditry in Westfall's Deadmines - a bitter tale of broken oaths.", "NOD" } },
      boisterous = { { "emote", "grins sharply beside the timber shafts of Deadmines. \"A whole hidden warship tucked inside a gold mine! Have to admire VanCleef's nerve!\"", "CHEER" } },
      mystic = { { "emote", "reads the red bandanas and hidden chalk signs of Westfall's shafts. \"Resentment forged an underground brotherhood inside these tunnels.\"", "NOD" } },
      cunning = { { "say", "VanCleef's Defias had the best hideout in Westfall until they started bragging with red masks. Subtlety always pays longer.", "CHUCKLE" } },
      grim = { { "emote", "tests a blade's edge inside the dim Deadmines tunnels. \"Unpaid craftsmen became cutthroats under Moonbrook. Watch the shadows and disarm traps.\"", "NOD" } },
      jovial = { { "say", "Gotta hand it to the Defias in Deadmines, {pal} - building a giant juggernaut in a basement takes serious commitment!", "LAUGH" } },
      spiritual = { { "emote", "bows briefly within the shadowed mine shafts. \"May {spirits} mend the old bitterness that turned honest builders into outlaws.\"", "BOW" } },
    },
  },
  rogue_stormwind = {
    class = "ROGUE",
    name = "Old Town and Booty Bay",
    indoorSafe = true,
    patterns = { "old town", "stormwind city", "stormwind", "booty bay", "stranglethorn vale" },
    lines = {
      honorable = { { "say", "From Stormwind's Old Town intelligence halls to Booty Bay's tangled docks, sharp eyes keep trouble at bay before swords ever draw.", "SALUTE" } },
      boisterous = { { "emote", "flips a glint of coin along the bustling timber and cobbles. \"Old Town spies or Booty Bay smugglers - nobody throws a livelier night than rogues!\"", "CHEER" } },
      mystic = { { "emote", "observes the coded glances traded across every shadowed doorway. \"A silent network of whispers connects Old Town to Stranglethorn's cove.\"", "NOD" } },
      cunning = { { "say", "SI:7 runs Stormwind's Old Town and Baron Revilgaz rules Booty Bay - either way, the smart rogue keeps two exits and a clean alibi.", "CHUCKLE" } },
      grim = { { "emote", "keeps a shoulder to the stone wall along these crowded lanes. \"Cutpurses, spies, and pirate blades around every corner. Stay sharp.\"", "NOD" } },
      jovial = { { "say", "Between Old Town's back alleys and Booty Bay's goblin docks, {pal}, keep one hand on your dagger and the other on your wallet!", "LAUGH" } },
      spiritual = { { "emote", "gives a quiet nod amid the busy alleys and harbors. \"May {spirits} guide our steps cleanly through every shadowed bargain.\"", "BOW" } },
    },
  },
  rogue_brd = {
    class = "ROGUE",
    name = "the Grim Guzzler",
    indoorSafe = true,
    patterns = { "grim guzzler", "blackrock depths" },
    lines = {
      honorable = { { "say", "Shadowforge's deep halls and the Grim Guzzler's rowdy back room reward a cool head and nimble lockpicks far better than noisy brawls.", "NOD" } },
      boisterous = { { "emote", "snickers loudly near the kegs of Blackrock Depths. \"Dark Iron brewers never notice a light finger in the Grim Guzzler until the barrel runs dry!\"", "LAUGH" } },
      mystic = { { "emote", "listens to the clink of iron keys echoing across Blackrock Depths. \"Every vault door in Shadowforge yields to patience and quiet hands.\"", "NOD" } },
      cunning = { { "say", "Pickpocket a Dark Iron mug in the Grim Guzzler, lift Plugger's key, and slip right past the guards - classic rogue craftsmanship.", "CHUCKLE" } },
      grim = { { "emote", "checks the iron grates and shadowed ledges of Blackrock Depths. \"One bad step in Shadowforge brings twenty dwarves running. Move quiet.\"", "NOD" } },
      jovial = { { "say", "Best underground drinking hall in Blackrock Depths right here at the Grim Guzzler, {pal} - just dodge the flying mugs!", "LAUGH" } },
      spiritual = { { "emote", "offers a subtle nod amid Shadowforge's warm stone halls. \"May {spirits} steady our hands on every tumbler and hidden latch.\"", "BOW" } },
    },
  },
  rogue_alcaz = {
    class = "ROGUE",
    name = "Alcaz Island Prison",
    indoorSafe = true,
    patterns = { "alcaz island prison", "alcaz island", "dustwallow marsh" },
    lines = {
      honorable = { { "say", "Alcaz Island Prison in Dustwallow holds iron bars built for kings and masterminds alike. No lock is unbreakable to a steady hand.", "SALUTE" } },
      boisterous = { { "emote", "twirls a pair of lockpicks with a bold grin. \"Heavy cells on Alcaz Island Prison? Sounds like an open invitation for a master rogue!\"", "CHUCKLE" } },
      mystic = { { "emote", "studies the salt-worn iron grates of Dustwallow's island cells. \"Many hushed conspiracies have been locked behind Alcaz's thick walls.\"", "NOD" } },
      cunning = { { "say", "Every guard at Alcaz Island Prison watches the front dock - which is why a smart rogue checks the drainage grates first.", "CHUCKLE" } },
      grim = { { "emote", "eyes the grim stone cells of Alcaz Island coldly. \"Prison walls exist for those who get caught. Keep your vanish powder dry.\"", "NOD" } },
      jovial = { { "say", "Lovely ocean view at Alcaz Island Prison, {pal}, though I definitely plan on leaving by the same boat I arrived on!", "LAUGH" } },
      spiritual = { { "emote", "bows quietly beside the weathered prison stones of Dustwallow. \"May {spirits} keep us swift, unseen, and free of every iron chain.\"", "BOW" } },
    },
  },
  rogue_thanes = {
    class = "ROGUE",
    name = "the Royal Vaults",
    indoorSafe = true,
    patterns = { "hall of thanes", "ironforge", "undercity" },
    lines = {
      honorable = { { "say", "From the Hall of Thanes and Ironforge's deep vaults to Undercity's silent rings, shadow-craft guards thrones as often as it tests them.", "SALUTE" } },
      boisterous = { { "emote", "grins beneath the grand subterranean arches. \"Hall of Thanes, Ironforge, Undercity - thick stone ceilings make the very best acoustics for sneaking!\"", "CHUCKLE" } },
      mystic = { { "emote", "traces the cool shadows behind these carved royal pillars. \"Whispered plots outlive loud decrees inside every underground capital.\"", "NOD" } },
      cunning = { { "say", "Walk through the Hall of Thanes or Undercity's corridors with your eyes open - the real power always stands three paces behind the throne.", "CHUCKLE" } },
      grim = { { "emote", "scans the vaulted corridors with practiced poise. \"Royal guards watch for armies, not quiet blades. Never let routine dull your edge.\"", "NOD" } },
      jovial = { { "say", "Impressive stonework in these royal halls, {pal} - I promise I am strictly admiring the locks for educational purposes!", "LAUGH" } },
      spiritual = { { "emote", "gives a quiet bow within the stone vaults. \"May {spirits} guide our unseen work toward justice beneath these ancient halls.\"", "BOW" } },
    },
  },

  -- ============================================================== HUNTER (6) ==
  hunter_stv = {
    class = "HUNTER",
    name = "Stranglethorn Vale",
    indoorSafe = false,
    patterns = { "nesingwary", "stranglethorn vale", "stranglethorn" },
    lines = {
      honorable = { { "emote", "checks a bowstring amid Stranglethorn's dense green canopy. \"Hemet Nesingwary's trails test every hunter's patience, aim, and respect for wild prey.\"", "SALUTE" } },
      boisterous = { { "say", "Ha! Stranglethorn Vale! Tigers, panthers, raptors, and King Bangalash waiting in the brush - welcome to the grandest safari in Azeroth!", "CHEER" } },
      mystic = { { "emote", "reads faint pawprints pressed into Stranglethorn's damp jungle loam. \"Every shadow under these ferns breathes with primal stalkers.\"", "NOD" } },
      cunning = { { "say", "Out in Stranglethorn Vale, if you do not spot the stealthed panther first, you are the trophy instead of the hunter.", "CHUCKLE" } },
      grim = { { "emote", "scans Stranglethorn's tangled vines with steady aim. \"Jungle beasts strike silent and rival hunters strike louder. Keep your traps set.\"", "NOD" } },
      jovial = { { "say", "Hemet Nesingwary wants thirty pelts again, {pal} - good thing Stranglethorn's wildlife never seems to run short!", "LAUGH" } },
      spiritual = { { "emote", "bows respectfully to the vibrant wilds of Stranglethorn. \"May {spirits} honor every clean shot and keep our bond with the pack true.\"", "BOW" } },
    },
  },
  hunter_ungoro = {
    class = "HUNTER",
    name = "Un'Goro Crater",
    indoorSafe = false,
    patterns = { "un'goro crater", "ungoro crater", "un'goro", "ungoro" },
    lines = {
      honorable = { { "say", "Un'Goro Crater is the ultimate proving ground for a marksman - where thunder-lizards stalk the mists and only steady nerves prevail.", "SALUTE" } },
      boisterous = { { "emote", "grins wide at the giant footprints in Un'Goro's mud. \"Devilsaurs the size of guard towers! Now THAT is a hunt worth bragging about!\"", "ROAR" } },
      mystic = { { "emote", "touches the steam-warmed ferns of Un'Goro Crater. \"Primeval instinct rules this basin; listen to the tremor of the ground before you shoot.\"", "NOD" } },
      cunning = { { "say", "First rule of hunting in Un'Goro Crater: a forty-foot devilsaur can somehow sneak right up behind you. Always check your six.", "CHUCKLE" } },
      grim = { { "emote", "nocks an arrow cleanly beside Un'Goro's tar pits. \"No room for sloppy footing down here. Track the giants or become their supper.\"", "NOD" } },
      jovial = { { "say", "Nothing wakes up a sleepy hunter faster than a surprise devilsaur stomping through Un'Goro Crater, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "inclines the head to Un'Goro's ancient primeval life. \"May {spirits} steady our aim and honor the fierce creatures of this crater.\"", "BOW" } },
    },
  },
  hunter_winterspring = {
    class = "HUNTER",
    name = "the Frostlands",
    indoorSafe = false,
    patterns = { "winterspring", "dun morogh" },
    lines = {
      honorable = { { "say", "From Dun Morogh's crisp ridges to Winterspring's high drifts, cold-country trackers learn patience in every frozen footprint.", "SALUTE" } },
      boisterous = { { "emote", "laughs into the crisp mountain chill of Winterspring and Dun Morogh. \"Frostsabers, snow bears, and crystal-clear sightlines - finest hunting ground alive!\"", "CHEER" } },
      mystic = { { "emote", "reads crisp white tracks cutting across the snowdrifts. \"Winter hides nothing from a calm tracker's eye.\"", "NOD" } },
      cunning = { { "say", "White fur against white snow makes Winterspring's frostsabers tricky prey - watch the shadows, not the coats.", "CHUCKLE" } },
      grim = { { "emote", "flexes gloved fingers against the mountain freeze. \"Cold numbs sloppy archers in minutes. Keep your bow oiled and your breath slow.\"", "NOD" } },
      jovial = { { "say", "Crisp snow in Winterspring and Dun Morogh keeps the rations fresh and the frostsabers feisty, {pal}!", "CHUCKLE" } },
      spiritual = { { "emote", "bows peacefully to the quiet snow-covered pines. \"May {spirits} guide our steps cleanly across the white silence of these peaks.\"", "BOW" } },
    },
  },
  hunter_feralas = {
    class = "HUNTER",
    name = "the Ancient Wilds",
    indoorSafe = false,
    patterns = { "feralas", "ashenvale", "mulgore" },
    lines = {
      honorable = { { "say", "Across Mulgore's tall grasses and the deep boughs of Ashenvale and Feralas, generations of hunters have learned the true rhythm of the wild.", "SALUTE" } },
      boisterous = { { "emote", "pats a quiver proudly across these storied Kalimdor wilds. \"Plainstriders, proud stags, and fierce wolves - every trail here sings a hunter's song!\"", "CHEER" } },
      mystic = { { "emote", "kneels to inspect fresh trail signs along the ancient woodland floor. \"The old hunting grounds of Kalimdor speak clearly to patient eyes.\"", "NOD" } },
      cunning = { { "say", "Read the branches in Feralas and the grass in Mulgore, {pal} - the wild always tells you where the pack passed before you see a paw.", "CHUCKLE" } },
      grim = { { "emote", "keeps a calm watch along the tall timber line. \"Take only what is needed, respect the predator's ground, and never miss twice.\"", "NOD" } },
      jovial = { { "say", "Hard to beat a good stretch of legs through Feralas, Ashenvale, or Mulgore, {pal} - my companion always perks right up!", "LAUGH" } },
      spiritual = { { "emote", "offers a quiet bow to the thriving wilds of Kalimdor. \"May {spirits} bless the Great Hunt and keep these ancient trails plentiful.\"", "BOW" } },
    },
  },
  hunter_blackrock = {
    class = "HUNTER",
    name = "Blackrock Spire",
    indoorSafe = true,
    patterns = { "lower blackrock spire", "upper blackrock spire", "blackrock spire" },
    lines = {
      honorable = { { "say", "Blackrock Spire's beast-pens and dragonkin halls demand sharp traps and iron discipline - every hunter proves their mettle in these corridors.", "SALUTE" } },
      boisterous = { { "emote", "grins boldly inside Blackrock Spire's smoky stonework. \"Giant worgs, fire-breathing hounds, and dragonkin perches - what a hunting trophy hall!\"", "ROAR" } },
      mystic = { { "emote", "listens to the low growls echoing through Blackrock Spire's ledges. \"Wild blood and draconic fury prowl every tier of this fortress.\"", "NOD" } },
      cunning = { { "say", "Keep your Freezing Trap down and watch the ledges in Blackrock Spire - one stray shot in the rookery or wolf pens ruins everyone's evening.", "CHUCKLE" } },
      grim = { { "emote", "draws an arrow along Blackrock Spire's scorched battlements. \"Halycon's wolves and the Beast show zero mercy. Pull clean and kite tight.\"", "NOD" } },
      jovial = { { "say", "Remember, {pal}, if a massive two-headed core hound wanders into Blackrock Spire's hall, do NOT try to feed it jerky!", "LAUGH" } },
      spiritual = { { "emote", "bows steadily amid Blackrock Spire's echoing halls. \"May {spirits} steady our aim and protect our pack inside these fierce stone pens.\"", "BOW" } },
    },
  },
  hunter_wilds = {
    class = "HUNTER",
    name = "the High Wilds",
    indoorSafe = true,
    patterns = { "barrow deeps", "hyjal summit", "mount hyjal", "riverglades" },
    lines = {
      honorable = { { "say", "From Mount Hyjal's high ledges and the Barrow Deeps to Riverglades' tangled banks, ancient trails call for steady trackers.", "SALUTE" } },
      boisterous = { { "emote", "checks a bow with an eager grin along these storied trails. \"Mountain crags, deep barrows, and Riverglades rapids - no finer test for a ranger!\"", "CHEER" } },
      mystic = { { "emote", "tracks faint hoof and claw marks across these ancient wild reaches. \"Old spirits of the hunt still linger along Hyjal and Riverglades.\"", "NOD" } },
      cunning = { { "say", "High ground on Mount Hyjal, tight chokepoints in Barrow Deeps, and slick rocks in Riverglades - every terrain favors the sharpest tracker.", "CHUCKLE" } },
      grim = { { "emote", "keeps eyes fixed down the trail with quiet focus. \"Uncharted wilds punish careless scouts. Watch the overhangs and read every sign.\"", "NOD" } },
      jovial = { { "say", "Between Mount Hyjal's heights and Riverglades' wild creeks, {pal}, we are earning every ounce of our ranger boots!", "CHUCKLE" } },
      spiritual = { { "emote", "inclines the head respectfully to these ancient hunting reaches. \"May {spirits} guide our steps cleanly from Riverglades to Hyjal's summit.\"", "BOW" } },
    },
  },

  -- ============================================================= WARRIOR (6) ==
  warrior_barrens = {
    class = "WARRIOR",
    name = "the Proving Grounds",
    indoorSafe = true,
    patterns = { "hall of the brave", "fray island", "orgrimmar", "the barrens", "barrens" },
    lines = {
      honorable = { { "emote", "salutes smartly with a fist over the chest. \"From Fray Island's ring to Orgrimmar's Hall of the Brave, true warriors are forged in honest steel.\"", "SALUTE" } },
      boisterous = { { "say", "Ha! Fray Island and the Hall of the Brave! Nothing builds calluses and glory like the Barrens' warrior proving grounds!", "FLEX" } },
      mystic = { { "emote", "feels the steady thrum of old combat vows along this red stone. \"Thousands of challengers tested their iron upon Fray Island's sands.\"", "NOD" } },
      cunning = { { "say", "Every rookie thinks Fray Island is just about swinging heavy steel - the survivors learn footwork and timing first.", "CHUCKLE" } },
      grim = { { "emote", "checks shield straps with a hardened nod. \"No tricks in the Hall of the Brave or on Fray Island. Stand your ground or fall.\"", "NOD" } },
      jovial = { { "say", "Still remember earning my first bruises out by Fray Island and the Hall of the Brave, {pal} - finest workout in Kalimdor!", "LAUGH" } },
      spiritual = { { "emote", "bows with warrior's respect to the ancestral proving rings. \"May {spirits} honor every honest duel fought upon these storied sands.\"", "BOW" } },
    },
  },
  warrior_blackrock = {
    class = "WARRIOR",
    name = "Blackrock",
    indoorSafe = true,
    patterns = { "ring of law", "blackrock depths", "blackrock spire", "blackrock mountain" },
    lines = {
      honorable = { { "say", "Inside Blackrock's volcanic halls and the Ring of Law, a warrior's shield wall is the sole barrier between order and ruin.", "SALUTE" } },
      boisterous = { { "emote", "pounds steel against armor in Blackrock's fiery roar. \"The Ring of Law and Blackrock Spire! Nowhere finer to test an axe edge!\"", "ROAR" } },
      mystic = { { "emote", "watches heat shimmer off Blackrock's dark iron pillars. \"Anvil-forged steel and ancient war-cries echo endlessly inside this mountain.\"", "NOD" } },
      cunning = { { "say", "Blackrock's corridors and the Ring of Law love ambushes - keep your back off the lava and use every pillar for cover.", "CHUCKLE" } },
      grim = { { "emote", "sets shoulders square in Blackrock's soot-heavy halls. \"Orgrim Doomhammer and Anduin Lothar clashed outside these gates. Hold the line.\"", "NOD" } },
      jovial = { { "say", "Nothing quite like stepping into the Ring of Law in Blackrock Depths with a roaring crowd cheering for our hide, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "bows steadily in honor of the fallen warriors of Blackrock. \"May {spirits} grant us unyielding courage inside these volcanic walls.\"", "BOW" } },
    },
  },
  warrior_hillsbrad = {
    class = "WARRIOR",
    name = "Hillsbrad and Alterac",
    indoorSafe = true,
    patterns = { "alterac valley", "hillsbrad foothills" },
    lines = {
      honorable = { { "emote", "salutes the embattled frontlines of Hillsbrad and Alterac Valley. \"Countless banners have stood and fallen along these storied marches.\"", "SALUTE" } },
      boisterous = { { "say", "Alterac Valley and Hillsbrad Foothills! Sound the warhorns and charge - real frontline brawls live right here!", "ROAR" } },
      mystic = { { "emote", "looks across the scarred crossroads of Hillsbrad and Alterac. \"Iron willpower and generational rivalries are etched deep into this ground.\"", "NOD" } },
      cunning = { { "say", "Hold the bridge, guard the towers, and watch the flank - Alterac Valley and Hillsbrad reward tacticians over reckless chargers.", "CHUCKLE" } },
      grim = { { "emote", "tightens gauntlets over a weathered grip. \"Frostwolf, Stormpike, Tarren Mill, Southshore - war never sleeps along these passes.\"", "NOD" } },
      jovial = { { "say", "If you ever want an instant skirmish without looking hard, {pal}, Hillsbrad Foothills and Alterac Valley never disappoint!", "LAUGH" } },
      spiritual = { { "emote", "bows quietly for the soldiers who fell in Hillsbrad and Alterac. \"May {spirits} remember their valor and guide our blades with honor.\"", "BOW" } },
    },
  },
  warrior_thanes = {
    class = "WARRIOR",
    name = "the Hall of Thanes",
    indoorSafe = true,
    patterns = { "hall of thanes", "ironforge", "stormwind city", "stormwind" },
    lines = {
      honorable = { { "say", "From the Hall of Thanes and Ironforge's great anvil to Stormwind's Valley of Heroes, mighty stone honors those who held the line.", "SALUTE" } },
      boisterous = { { "emote", "flexes proudly beneath the towering stone arches. \"Hall of Thanes, Ironforge, Stormwind - real warrior stonework built to outlast empires!\"", "FLEX" } },
      mystic = { { "emote", "runs a steady gaze over the carved shields and statues of these grand halls. \"Every chisel mark celebrates oaths kept in blood and iron.\"", "NOD" } },
      cunning = { { "say", "Admire the statues in the Hall of Thanes and Ironforge all you want, {pal}, just remember living warriors win the next fight.", "CHUCKLE" } },
      grim = { { "emote", "stands tall before the carved martial crests. \"Champions earn stone monuments by refusing to yield an inch. Remember why we fight.\"", "NOD" } },
      jovial = { { "say", "Walking through the Hall of Thanes makes me want to polish my breastplate and challenge someone to an arm-wrestle, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "inclines the head before the martial memorials. \"May {spirits} bless the memory of every champion honored within these halls.\"", "BOW" } },
    },
  },
  warrior_onyxia = {
    class = "WARRIOR",
    name = "Onyxia's Lair",
    indoorSafe = true,
    patterns = { "onyxia's lair", "onyxias lair", "dustwallow marsh" },
    lines = {
      honorable = { { "say", "Facing the Broodmother in Onyxia's Lair is the supreme test of a vanguard's nerve - plant the shield, hold position, and never flinch.", "SALUTE" } },
      boisterous = { { "emote", "beats a fist against heavy plate near Onyxia's Lair. \"Dragonfire, tail whips, and roaring whelps - time to show the Broodmother real steel!\"", "ROAR" } },
      mystic = { { "emote", "feels the scorching subterranean draft of Onyxia's cavern. \"Ancient black dragonflight fury coils deep beneath Dustwallow's stone.\"", "NOD" } },
      cunning = { { "say", "Stance-dance the fear, turn the Broodmother's head away from the raid, and nobody gets knocked into the whelp eggs. Clean work.", "CHUCKLE" } },
      grim = { { "emote", "checks the rivets on a heavy shield inside Dustwallow's dragon den. \"One sloppy turn costs the whole raid. Hold Onyxia steady.\"", "NOD" } },
      jovial = { { "say", "Always bring extra fire-resistant polish to Onyxia's Lair, {pal} - dragon breath does dreadful things to good armor!", "LAUGH" } },
      spiritual = { { "emote", "draws a calm breath at the threshold of the lair. \"May {spirits} make our shield wall unbreakable against the Broodmother's flame.\"", "BOW" } },
    },
  },
  warrior_strongholds = {
    class = "WARRIOR",
    name = "the Embattled Strongholds",
    indoorSafe = true,
    patterns = { "krol'dok stronghold", "kroldok stronghold", "blackmaw hold", "stratholme" },
    lines = {
      honorable = { { "emote", "raises steel with unwavering composure. \"Krol'dok Stronghold, Blackmaw Hold, and Stratholme's burning gates all demand frontline courage.\"", "SALUTE" } },
      boisterous = { { "say", "Thick walls at Krol'dok Stronghold, Blackmaw Hold, and Stratholme? Just means more armored foes lined up for a good Cleave!", "ROAR" } },
      mystic = { { "emote", "measures the scarred battlements of these fierce strongholds. \"Siege echoes and iron grit cling to every weathered stone here.\"", "NOD" } },
      cunning = { { "say", "Tight choke points in Krol'dok Stronghold, Blackmaw Hold, and Stratholme favor a disciplined shield wall - pull smart and break their line.", "CHUCKLE" } },
      grim = { { "emote", "grips a weapon tightly before the fortress gates. \"Strongholds do not surrender to speeches. Breach the line and clear every room.\"", "NOD" } },
      jovial = { { "say", "Fortified gates at Krol'dok Stronghold, Blackmaw Hold, or Stratholme - good thing a warrior's favorite key is a heavy axe, {pal}!", "LAUGH" } },
      spiritual = { { "emote", "bows briefly before advancing into the stronghold. \"May {spirits} fortify our stance and bring every comrade home unbroken.\"", "BOW" } },
    },
  },
}

-- Matches who.class + live zoneInfo ({ zone, subZone, minimapZone, inInstance }) to a historic placeKey, or nil.
-- Checks subZone and minimapZone first (specific wings/sub-zones), then broad zone; checks per-class priority order.
function CWL.match(who, zoneInfo)
  local cls
  if type(who) == "string" then
    cls = not isSecret(who) and strupper(who) or ""
  elseif type(who) == "table" then
    cls = (not isSecret(who.class) and type(who.class) == "string") and strupper(who.class) or ""
  else
    return nil
  end
  local order = CWL.CLASS_ORDER[cls]
  if type(order) ~= "table" then return nil end

  local zone, subZone, mini = "", "", ""
  if type(zoneInfo) == "string" then
    zone = cleanStr(zoneInfo)
  elseif type(zoneInfo) == "table" then
    zone = cleanStr(zoneInfo.zone)
    subZone = cleanStr(zoneInfo.subZone)
    mini = cleanStr(zoneInfo.minimapZone)
  else
    return nil
  end
  if zone == "" and subZone == "" and mini == "" then return nil end

  local rk = raceKeyOf(who)

  -- Pass 1: specific subZone / minimapZone match first
  if subZone ~= "" or mini ~= "" then
    for _, placeKey in ipairs(order) do
      local place = CWL.PLACES[placeKey]
      if type(place) == "table" and raceAllowed(placeKey, rk) and (matchesAny(subZone, place.patterns) or matchesAny(mini, place.patterns)) then
        return placeKey
      end
    end
  end

  -- Pass 2: broad zone match
  if zone ~= "" then
    for _, placeKey in ipairs(order) do
      local place = CWL.PLACES[placeKey]
      if type(place) == "table" and raceAllowed(placeKey, rk) and matchesAny(zone, place.patterns) then
        return placeKey
      end
    end
  end

  return nil
end

-- True when who's class has historic world lore for zoneInfo.
function CWL.isClassHeritage(who, zoneInfo)
  return CWL.match(who, zoneInfo) ~= nil
end

-- Shapes class world lore lines for who and placeKey: resolves voice via ns.RpVoices (fallback "honorable"),
-- applies race token expansion & accenting via V.make, and substitutes any {place} token post-accent so proper
-- place names are never mangled.
function CWL.linesFor(who, placeKey, placeName)
  if isSecret(placeKey) or type(placeKey) ~= "string" then return {} end
  local place = CWL.PLACES[placeKey]
  if type(place) ~= "table" or type(place.lines) ~= "table" then return {} end

  local V = type(ns) == "table" and ns.RpVoices or nil
  local w = type(who) == "table" and who or {}
  local voice = (not isSecret(w.voice) and type(w.voice) == "string") and strlower(w.voice) or ""
  local raw
  if voice ~= "" and type(place.lines[voice]) == "table" and #place.lines[voice] > 0 then
    raw = place.lines[voice]
  elseif V and type(V.voice) == "function" then
    local vObj = V.voice(voice)
    if vObj and vObj.near and type(place.lines[vObj.near]) == "table" and #place.lines[vObj.near] > 0 then
      raw = place.lines[vObj.near]
    end
  end
  if not raw then
    raw = place.lines.honorable or place.lines.jovial
  end
  if type(raw) ~= "table" or #raw == 0 then return {} end

  local race = (V and type(V.WORDS) == "table" and not isSecret(w.race) and V.WORDS[w.race]) and w.race or "plain"
  local strength = (not isSecret(w.strength) and w.strength == "thick") and "thick" or "light"
  local raceName = (not isSecret(w.raceName) and type(w.raceName) == "string") and w.raceName or nil
  local spec = (not isSecret(w.spec) and type(w.spec) == "string") and w.spec or nil
  local cls = (not isSecret(w.class) and type(w.class) == "string") and w.class or place.class
  local resolvedPlace = (not isSecret(placeName) and type(placeName) == "string" and placeName ~= "" and placeName) or place.name

  local out = {}
  for _, e in ipairs(raw) do
    local kind, text, anim = e[1], e[2], e[3]
    if (kind == "say" or kind == "emote") and type(text) == "string" and text ~= "" then
      local shaped = (V and type(V.make) == "function")
        and V.make(text, race, strength, raceName, spec, cls)
        or text
      if type(resolvedPlace) == "string" and resolvedPlace ~= "" and shaped:find("{place}", 1, true) then
        shaped = shaped:gsub("{place}", function() return resolvedPlace end)
      end
      local normAnim = (type(anim) == "string" and anim ~= "") and strupper(anim) or nil
      out[#out + 1] = { kind = kind, text = shaped, anim = normAnim }
    end
  end
  return out
end

return CWL
