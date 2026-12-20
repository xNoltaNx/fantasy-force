-- FantasyForce Location-Aware RP Flair (RpZoneLines.lua): classifies the character's live zone/instance into 17
-- atmospheric keys and supplies 644 unique hand-crafted lines across 17 zones x 4 situation groups x 7 RP voices
-- (2 lines/voice on the top 6 zones: stratholme, dungeon, moltencore, naxxramas, city, bg; 1 line/voice on the rest).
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
  { key = "trolltemple", terms = { "zul'gurub", "zulgurub", "zul'farrak", "zulfarrak", "atal'hakkar", "atalhakkar", "sunken temple" } },
  { key = "scarlet", terms = { "scarlet monastery" } },
  { key = "ahnqiraj", terms = { "ahn'qiraj", "ahnqiraj" } },
  { key = "naxxramas", terms = { "naxxramas" } },
}

local BG_TERMS = {
  "warsong gulch", "arathi basin", "alterac valley",
  "eye of the storm", "isle of conquest", "strand of the ancients",
}

local OTHER_DUNGEON_TERMS = {
  "dire maul", "maraudon", "shadowfang keep", "deadmines", "wailing caverns",
  "razorfen kraul", "razorfen downs", "uldaman", "gnomeregan",
  "ragefire chasm", "stockade", "blackfathom deeps",
}

local CITY_TERMS = {
  "orgrimmar", "thunder bluff", "undercity", "stormwind", "ironforge", "darnassus",
  "booty bay", "gadgetzan", "everlook", "ratchet", "silvermoon", "exodar",
  "shattrath", "dalaran",
}

local BIOMES = {
  { key = "haunted", terms = { "eastern plaguelands", "western plaguelands", "plaguelands", "duskwood", "tirisfal glades", "silverpine forest", "deadwind pass" } },
  { key = "snow", terms = { "winterspring", "alterac mountains", "dun morogh" } },
  { key = "desert", terms = { "tanaris", "silithus", "blasted lands", "badlands", "thousand needles", "the barrens", "barrens", "desolace", "durotar" } },
  { key = "jungle", terms = { "stranglethorn", "un'goro", "ungoro", "swamp of sorrows", "dustwallow marsh", "feralas", "felwood", "ashenvale" } },
  { key = "volcanic", terms = { "searing gorge", "burning steppes" } },
}

-- Classifies live location info ({ zone, subZone, inInstance, instType, resting }) into one of 17 atmospheric keys,
-- or nil when in an unclassified outdoor zone.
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

  for _, entry in ipairs(NAMED_INSTANCES) do
    if hasAny(zone, entry.terms) or hasAny(subZone, entry.terms) then
      return entry.key
    end
  end

  if instType == "pvp" or instType == "arena" or hasAny(zone, BG_TERMS) then
    return "bg"
  end

  if inInst or instType == "party" or instType == "raid" or instType == "scenario" or hasAny(zone, OTHER_DUNGEON_TERMS) then
    return "dungeon"
  end

  if resting or hasAny(zone, CITY_TERMS) or hasAny(subZone, CITY_TERMS) then
    return "city"
  end

  for _, entry in ipairs(BIOMES) do
    if hasAny(zone, entry.terms) then
      return entry.key
    end
  end

  return nil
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
      { "say", "Shake the ash off your boots, {pal}! Stratholme tries to spook us, and we laugh it off!", "CHEER" },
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
      { "emote", "plants the boots on Stratholme's scorched stone and raises a weapon. \"For justice and the living!\"", "ROAR" },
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
      { "emote", "lifts a resolute gaze across Stratholme's embers. \"May peace follow where our blades clear the dark.\"", "NOD" },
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
      { "say", "May {spirits} light our footing through {zone}, {pal}. Peace to you.", "BOW" },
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
      { "say", "No worries at all, {pal}! {Zone} takes a few bruises to crack open!", "CHEER" },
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
      { "emote", "raises a weapon high inside {zone}. \"Onward with courage - victory awaits ahead!\"", "ROAR" },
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
      { "say", "Clean pull, sharp blades, and {zone} is ours from entrance to final vault!", "NOD" },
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
      { "say", "Brush the soot off, {pal}! A little singeing in Molten Core just builds character!", "CHEER" },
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
      { "say", "Forward through Molten Core! Douse the Firelord's minions with iron resolve!", "SALUTE" },
      { "emote", "raises a weapon against the crimson glare of Molten Core. \"Hold the bridge and strike true!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Smash the rock giants and wake the Firelord! Molten Core belongs to us tonight!", "ROAR" },
      { "emote", "bellows over the crackling lava of Molten Core. \"Too soon? Never too soon for a brawl!\"", "ROAR" },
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
      { "say", "Shake off the frostbite, {pal}! Even legends take a breather inside Naxxramas!", "CHEER" },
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
      { "say", "With {spirits} as our shield, advance into Naxxramas and silence the plague!", "SALUTE" },
      { "emote", "steps forward calmly into Naxxramas's chill. \"May light reclaim this darkened sky.\"", "NOD" },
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
      { "say", "Ha! Look who turned up in {zone}! The whole market just got livelier!", "WAVE" },
      { "emote", "waves broadly across the crowded square of {zone}. \"Good to see a friendly face in town!\"", "WAVE" },
    },
    mystic = {
      { "say", "Even amid the bustle of {zone}, our paths cross cleanly, {pal}. Well met.", "NOD" },
      { "emote", "steps lightly through {zone}'s crowd and offers a quiet bow. \"Peace to you in town.\"", "BOW" },
    },
    cunning = {
      { "say", "Fancy catching you in {zone}. Checking the auction house, or plotting our next run?", "NOD" },
      { "emote", "gives a smooth nod by the trade stalls of {zone}. \"Good coin moves through here.\"", "WAVE" },
    },
    grim = {
      { "say", "Good to catch you inside {zone}'s gates, {pal}. Enjoy the quiet while it lasts.", "NOD" },
      { "emote", "nods once beneath the banners of {zone}. \"Restock sharp before we head back out.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing like bumping into friends right here in {zone}!", "WAVE" },
      { "emote", "waves cheerfully over the chatter of {zone}. \"Grab a mug and catch me up!\"", "WAVE" },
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
      { "emote", "offers a warm nod along the safe cobbles of {zone}. \"No hurry - mend your gear and take heart.\"", "BOW" },
    },
    boisterous = {
      { "say", "Kick your boots up in {zone}, {pal}! Town is made for laughing off a rough run!", "CHEER" },
      { "emote", "claps a friendly palm down in {zone}. \"All is well - grab a roast and relax!\"", "NOD" },
    },
    mystic = {
      { "say", "Let the calm shelter of {zone} restore you, {pal}. No rush under friendly roofs.", "NOD" },
      { "emote", "draws a quiet breath beside {zone}'s lanterns. \"Peace returns swiftly in town.\"", "BOW" },
    },
    cunning = {
      { "say", "All good, {pal}. Inside {zone}, the only ambush is the auction house cut.", "CHUCKLE" },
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
      { "say", "Bags emptied, potions stocked in {zone} - time to go earn some real loot!", "NOD" },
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
      { "say", "Brush off that respawn, {pal}! In {zone}, the comeback is always the best part!", "CHEER" },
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
    boisterous = { { "say", "Shake off the crypt dust, {pal}! Even tight Scholomance pulls cannot rattle us!", "CHEER" } },
    mystic = { { "say", "Breathe calmly amid Scholomance's gloom, {pal}. Clear focus breaks dark study.", "NOD" } },
    cunning = { { "say", "No harm done, {pal}. In Scholomance, nobody clears the whelp room without a hiccup.", "CHUCKLE" } },
    grim = { { "say", "Steady yourself, {pal}. Scholomance punishes haste more than mistakes.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Take a breather before we open the next creaky Scholomance door!", "NOD" } },
    spiritual = { { "say", "Be at peace, {pal}. {Spirits} keep our hearts warm inside these cold crypts.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward through Scholomance! End the Darkmaster's vile school!", "SALUTE" } },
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
    boisterous = { { "say", "No worries, {pal}! Half of {zone} is a maze - catching a breather is smart!", "CHEER" } },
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
    boisterous = { { "say", "Dust the ash off your cloak, {pal}! Dragons take a bruise or two to topple!", "CHEER" } },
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
    cunning = { { "say", "Flank the scales, dodge the breath, and take everything in {zone}'s hoard!", "NOD" } },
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
    boisterous = { { "say", "Shake off that voodoo, {pal}! No temple curse in {zone} slows us down long!", "CHEER" } },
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
    boisterous = { { "say", "No worries, {pal}! Even a full chapel pull in Scarlet Monastery cannot stop us!", "CHEER" } },
    mystic = { { "say", "Calm your breath beneath Scarlet Monastery's arches, {pal}. Patience wins the hall.", "NOD" } },
    cunning = { { "say", "All good, {pal}. Pause a moment while the patrolling monks turn the corner.", "CHUCKLE" } },
    grim = { { "say", "Patch up and breathe, {pal}. Scarlet Monastery's zealots never rest.", "NOD" } },
    jovial = { { "say", "No sweat, {pal}! Quick breather in the courtyard, then back to clearing Scarlet Monastery!", "NOD" } },
    spiritual = { { "say", "Be at ease, {pal}. True grace rests with calm hearts, not Scarlet pride.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Advance through Scarlet Monastery! Meet their zeal with steadfast courage!", "SALUTE" } },
    boisterous = { { "say", "Charge down the Scarlet cloisters! Let the cathedral bells ring for us!", "ROAR" } },
    mystic = { { "say", "Break the fanatical line of Scarlet Monastery! Press forward cleanly!", "NOD" } },
    cunning = { { "say", "Drop the runners first, silence the healers, and sweep Scarlet Monastery bare!", "NOD" } },
    grim = { { "say", "Tear down the crimson banners of Scarlet Monastery. Finish the sweep.", "ROAR" } },
    jovial = { { "say", "Onward, {pal}! Let us show Scarlet Monastery who really owns this courtyard!", "CHEER" } },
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
    boisterous = { { "say", "Shake the sand from your boots, {pal}! No hive in {zone} can wear us down!", "CHEER" } },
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
    jovial = { { "say", "Hey there, {pal}! A friendly face warms up the gloomy woods of {zone} right away!", "WAVE" } },
    spiritual = { { "say", "May {spirits} light our path through the shadowed mists of {zone}, {pal}.", "BOW" } },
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
    boisterous = { { "say", "Shake off the creeps, {pal}! Nothing lurking in {zone} can rattle our nerve!", "CHEER" } },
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
    boisterous = { { "say", "Shake the snow off your shoulders, {pal}! A little frost never slowed us down!", "CHEER" } },
    mystic = { { "say", "Breathe the crisp air of {zone}, {pal}. Winter stillness clears every worry.", "NOD" } },
    cunning = { { "say", "No worries, {pal}. Warm your hands a moment before the next trek across {zone}.", "CHUCKLE" } },
    grim = { { "say", "Steady yourself in {zone}, {pal}. Save your energy for the mountain trail.", "NOD" } },
    jovial = { { "say", "All good, {pal}! Take a cozy breather - {zone}'s drifts are not going anywhere!", "NOD" } },
    spiritual = { { "say", "Be at ease, {pal}. {Spirits} shelter us gently beneath {zone}'s falling snow.", "BOW" } },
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
    boisterous = { { "say", "Ha! Good to spot a friendly silhouette across the red dunes of {zone}!", "WAVE" } },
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
    boisterous = { { "say", "Shake the sand out of your boots, {pal}! A quick drink and we own {zone}!", "CHEER" } },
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
    boisterous = { { "say", "Brush the mud off your boots, {pal}! {Zone}'s wilds cannot slow us down!", "CHEER" } },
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
    boisterous = { { "say", "Brush the cinders off, {pal}! A little volcanic grit never broke our stride!", "CHEER" } },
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

return ZL
