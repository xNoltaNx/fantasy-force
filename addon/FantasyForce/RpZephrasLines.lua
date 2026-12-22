-- FantasyForce Zephras Isle Skyborne Sub-Zone Flair (RpZephrasLines.lua):
-- Extends ns.RpSubZoneLines via SZ.registerSubZone with all 6 canon WoW Forever (Patch 1.60.1) Zephras Isle
-- subzones, strictly zone-scoped to Zephras Isle / Skywall so they beat the broad ow_zephras_isle fallback
-- with zero cross-zone bleed:
--   1. zephras_thendal    (Thendal Village - Lv 1-5 intro hub, failing pylons, High Order vs. Windshapers)
--   2. zephras_shendar    (Shen'dar Village - Lv 5-9 ancient Shen'dorei stonework, pilfered windstones)
--   3. zephras_alaketh    (Al'Aketh Cult Territory - Lv 8-9 servants of Al'Akir, Constable Aonda)
--   4. zephras_valanaar   (Valanaar - Lv 9 sky-harbor, Galestrider stables, Dalaran & Mulgore skyboats)
--   5. zephras_gustberry  (Gustberry Lowlands - Lv 9-11 prideclaws, musical gustjumpers, crisp updrafts)
--   6. zephras_shadowgale (Shadowgale Forest - Lv 11-13 pink-barked twilight woods, vanishing wind spirits)
-- Full 13-voice coverage x 4 groups (social, cheer, ease, battle) = 312 unique, indoor-safe, weapon-agnostic,
-- non-avian Shen'dorei lines. Plain Lua 5.1, pure 7-bit ASCII, zero WoW API calls.

local _, ns = ...
local SZ = type(ns) == "table" and ns.RpSubZoneLines
local ZL_ZEP = (type(ns) == "table" and ns.RpZephrasLines) or {}
if type(ns) == "table" then ns.RpZephrasLines = ZL_ZEP end

ZL_ZEP.KEYS = {
  "zephras_thendal",
  "zephras_shendar",
  "zephras_alaketh",
  "zephras_valanaar",
  "zephras_gustberry",
  "zephras_shadowgale",
}

local function add(entry, lines)
  if SZ and type(SZ.registerSubZone) == "function" then
    SZ.registerSubZone(entry, lines)
  end
end

-- ============================================== 1. THENDAL VILLAGE (LV 1-5) ==
add({
  key = "zephras_thendal",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "thendal village", "thendal" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in Thendal Village, {pal}. Whether High Order or Windshaper, steady duty keeps Zephras aloft.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'claps both palms together beside a humming pylon. "Welcome to Thendal Village, {pal} - crisp wind and lively debate!"', "WAVE" },
    },
    mystic = {
      { "say", "Listen to the aether pylons humming through Thendal Village, {pal}. Their rhythm wavers as the wind spirits stay silent.", "NOD" },
    },
    cunning = {
      { "emote", 'glances between the High Order banners and Windshaper wards. "Welcome to Thendal, {pal} - watch who claims the windstones."', "NOD" },
    },
    grim = {
      { "say", "Thendal Village stands on thinning air-currents, {pal}. Keep alert while the pylons strain.", "NOD" },
    },
    jovial = {
      { "say", "Fair winds in Thendal Village, {pal}! Nothing greets a traveler like floating cliffs and fresh cooking smoke!", "WAVE" },
    },
    spiritual = {
      { "emote", 'presses an open palm toward the gentle updrafts of Thendal. "May {spirits} steadying grace answer Ayessa Dawnsinger here."', "BOW" },
    },
    explorer = {
      { "say", "Fascinating layout here in Thendal Village, {pal}! Every archway echoes ancient Eldre'Thalas stonework lifted into Skywall!", "WAVE" },
    },
    refined = {
      { "emote", 'inclines the chin with crisp Highborne poise in Thendal square. "Elaadrin Evengale would approve of such punctual company."', "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Feel that tingling static off Thendal's pylons? My hair-tips practically hum with Skywall resonance!", "WAVE" },
    },
    zealous = {
      { "say", "Stand proud on the stones of Thendal Village, {pal}! No vanishing spirit shall break Shen'dorei resolve!", "SALUTE" },
    },
    grizzled = {
      { "emote", 'tests the footing along Thendal Village parapet with a booted heel. "Solid masonry, shaky pylons. Stay sharp, {pal}."', "NOD" },
    },
    humble = {
      { "say", "So glad to cross paths in Thendal Village, {pal}. Every helping hand means the world while the sanctuary strains.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying clean across Thendal Village! Stout hearts keep Zephras standing, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make Thendal's wind-chimes ring from cliff to cliff, {pal}!", "LAUGH" },
    },
    mystic = {
      { "emote", 'traces a bright ring of sparks above Thendal square. "A clear omen - even flickering pylons brighten for good fortune."', "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - outsmarting both pylon politics and pilferers in Thendal Village earns a proper laugh!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Thendal Village, {pal} - failing air-currents leave precious few spares.", "CHUCKLE" },
    },
    jovial = {
      { "emote", 'grins brightly beside the lantern posts of Thendal. "Even the village apprentices paused to laugh at that one, {pal}!"', "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} lift our gladness across Thendal Village and call the gentle winds closer!", "CHEER" },
    },
    explorer = {
      { "say", "Splendid triumph right here in Thendal Village, {pal}! Worthy of a gold ink star on my Skywall chart!", "CHEER" },
    },
    refined = {
      { "emote", 'offers a poised, understated smile in Thendal plaza. "Impeccable style, {pal} - worthy of Shen' .. "'dorei" .. ' elders."', "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! That bright cheer practically gave Thendal's sagging aether pylon a jolt of fresh lift, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Victory rings clear over Thendal Village! Let every doubting shadow hear Shen'dorei pride!", "CHEER" },
    },
    grizzled = {
      { "emote", 'cracks a weathered grin near Thendal watchpost. "Clean work, {pal}. Keeps the village standing another watch."', "CHUCKLE" },
    },
    humble = {
      { "say", "What a joy to celebrate together in Thendal Village, {pal}! You make even hard watches feel light.", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause along Thendal's walkways, {pal}. Calm focus serves Zephras better than haste.", "NOD" },
    },
    boisterous = {
      { "emote", 'leans comfortably against a carved balustrade in Thendal. "No rush, {pal} - catch your wind and enjoy the village calm!"', "CHEER" },
    },
    mystic = {
      { "say", "Quiet your thoughts beside Thendal's humming stones, {pal}. The arcane currents settle when we are still.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - check your satchel and windstones here in Thendal Village before taking the outer cliff road.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in Thendal Village, {pal}. Mend your gear and keep an eye on the outer trail.", "NOD" },
    },
    jovial = {
      { "emote", 'stretches out calmly near the village well of Thendal. "All good, {pal} - nothing wrong with a cozy break in town!"', "NOD" },
    },
    spiritual = {
      { "say", "Find stillness in Thendal Village, {pal}. Even quiet drafts whisper reassurance from {spirits}.", "BOW" },
    },
    explorer = {
      { "say", "Smart breather in Thendal Village, {pal}! Gives me a moment to sketch these Highborne runes into my journal!", "NOD" },
    },
    refined = {
      { "emote", 'smooths a sleeve crisply in the quiet plaza of Thendal. "A brief, civilized pause suits the Shen' .. "'dorei" .. ' standard."', "BOW" },
    },
    eccentric = {
      { "say", "Take five in Thendal, {pal}! I am timing the exact hum-pitch of that floating lantern beside us!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather your vigor in Thendal Village, {pal}. A rested spirit strikes twice as true for Zephras.", "NOD" },
    },
    grizzled = {
      { "say", "Sit, drink, and sort your kit in Thendal Village, {pal}. I will watch the cliff path until you are set.", "NOD" },
    },
    humble = {
      { "emote", 'offers a reassuring smile beneath Thendal archways. "Take all the time you need, {pal} - we move when you are ready."', "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step forth from Thendal Village with resolve! Secure the windstones and defend Zephras Isle!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Thendal's gates, {pal}! Time to teach every raider and prowler how {folk} hold the cliffs!", "ROAR" },
    },
    mystic = {
      { "emote", 'raises an open palm sparkling with clean arcane light outside Thendal. "Steady the currents and clear the path ahead!"', "POINT" },
    },
    cunning = {
      { "say", "Flank wide beyond Thendal Village, recover those pilfered windstones, and leave zero loose ends!", "POINT" },
    },
    grim = {
      { "say", "Move out from Thendal Village. Clear the cliff road and keep the pylons standing.", "ROAR" },
    },
    jovial = {
      { "say", "Step light out of Thendal Village, {pal}! Fresh errands, crisp tailwinds, and adventure straight ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our stride beyond Thendal Village, restore calm to these troubled cliffs!", "SALUTE" },
    },
    explorer = {
      { "emote", 'gestures briskly down the winding trail out of Thendal. "Bearings set - onward into Zephras Isle!"', "POINT" },
    },
    refined = {
      { "say", "Let us handle the disturbances beyond Thendal Village with crisp discipline and zero wasted motion, {pal}.", "SALUTE" },
    },
    eccentric = {
      { "say", "Onward past Thendal's pylons, {pal}! Time to test fresh storm-craft against whatever prowls the trail!", "CHEER" },
    },
    zealous = {
      { "emote", 'lifts a clenched fist high beside Thendal gate. "For Zephras! Drive every threat back from these cliffs!"', "ROAR" },
    },
    grizzled = {
      { "say", "Check your straps and roll out from Thendal Village. Sweep the perimeter clean.", "ROAR" },
    },
    humble = {
      { "say", "Lead on past Thendal Village, {pal} - I will stand right beside you for every step of the watch.", "SALUTE" },
    },
  },
})

-- ============================================== 2. SHEN'DAR VILLAGE (LV 5-9) ==
add({
  key = "zephras_shendar",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "shen'dar village", "shendar village", "shen'dar", "shendar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in Shen'dar Village, {pal}. Ancient Shen'dorei craftsmanship still stands proud along these terraces.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'spreads both arms wide across Shen' .. "'dar" .. ' plaza. "Good to see you in Shen' .. "'dar" .. ' Village, {pal} - finest stone on the isle!"', "WAVE" },
    },
    mystic = {
      { "say", "Eldre'Thalas memory lives in every carved pillar of Shen'dar Village, {pal}. Feel the old wards whisper.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Shen'dar Village, {pal}. Keep your windstones tucked tight - cult scouts love poking around here.", "NOD" },
    },
    grim = {
      { "emote", 'scans the outer balustrades of Shen' .. "'dar" .. ' Village with narrow eyes. "Quiet terrace. Too close to Al' .. "'Aketh" .. ' ground."', "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Shen'dar Village - graceful arches, warm lanterns, and lively Skyborne company!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Shen'dar Village, {pal}. May {spirits} bless the elders who anchored this refuge in Skywall.", "BOW" },
    },
    explorer = {
      { "emote", 'runs a fingertip along a weathered Highborne inscription in Shen' .. "'dar" .. '. "Look at this masonry, {pal} - centuries old!"', "WAVE" },
    },
    refined = {
      { "say", "How refreshing to meet poised company in Shen'dar Village, {pal}. True elven architecture endures every crisis.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Stand right in the center of Shen'dar's stone arch - the wind acoustics here are downright musical!", "WAVE" },
    },
    zealous = {
      { "say", "Stand firm in Shen'dar Village, {pal}! Our forebears fled ruin to build this haven, and we will never yield it!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good catching you in Shen'dar Village, {pal}. Watch the eastern approach and keep your kit ready.", "NOD" },
    },
    humble = {
      { "emote", 'offers a warm, quiet smile beneath the carved eaves of Shen' .. "'dar" .. '. "Thank you for sharing this watch with me, {pal}."', "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer echoing off the ancient stonework of Shen'dar Village! Fine work, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every wind-lantern hanging across Shen'dar Village, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright omens shimmer along Shen'dar's carved runes - fortune favors steady hearts today.", "CHUCKLE" },
    },
    cunning = {
      { "emote", 'smirks beside a stone brazier in Shen' .. "'dar" .. ' Village. "Always sweet when plans land cleaner than expected, {pal}!"', "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Shen'dar Village - calm nights on the rim never last long.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the quietest stone watcher in Shen'dar Village cracked a grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "emote", 'lifts a thankful glance above Shen' .. "'dar" .. ' courtyard. "May {spirits} bless our gladness and steady every pylon!"', "CHEER" },
    },
    explorer = {
      { "say", "Marvelous milestone right here in Shen'dar Village, {pal}! My field notes are brimming with triumphs!", "CHEER" },
    },
    refined = {
      { "say", "Bravissimo in Shen'dar Village, {pal}. Effortless poise worthy of Highborne chronicle.", "CHUCKLE" },
    },
    eccentric = {
      { "emote", 'claps hands gleefully beneath Shen' .. "'dar" .. ' archway. "Hear that echo? Even the stone approves, {pal}!"', "LAUGH" },
    },
    zealous = {
      { "say", "Triumph rings loud through Shen'dar Village! Shen'dorei spirit stands unbroken!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid timing here in Shen'dar Village, {pal}. No wasted steps, clean finish.", "CHUCKLE" },
    },
    humble = {
      { "say", "How lovely to share a bright laugh in Shen'dar Village, {pal}! All credit goes to your steady hand.", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy along Shen'dar's quiet terraces, {pal}. Steady resolve outlasts every storm.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Catch your pause in Shen'dar Village and we will march out twice as strong!", "CHEER" },
    },
    mystic = {
      { "emote", 'rests a palm gently on a warm Shen' .. "'dar" .. ' ward-stone. "Breathe easy; let the ancient ley-hush mend your focus."', "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet corner of Shen'dar Village while we check supplies and map the next ridge.", "CHUCKLE" },
    },
    grim = {
      { "say", "Short rest in Shen'dar Village, {pal}. Patch up and watch the outer steps.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Shen'dar Village - nothing beats a calm halt on storied stone!", "NOD" },
    },
    spiritual = {
      { "emote", 'folds hands serenely in the stillness of Shen' .. "'dar" .. ' plaza. "{Spirits} restore our calm between every trial."', "BOW" },
    },
    explorer = {
      { "say", "Smart pause in Shen'dar Village, {pal}! Gives me time to trace these old Eldre'Thalas glyphs properly!", "NOD" },
    },
    refined = {
      { "say", "Do take a composed pause here in Shen'dar Village, {pal}. Unhurried grace keeps every venture smooth.", "NOD" },
    },
    eccentric = {
      { "say", "Take five in Shen'dar, {pal}! I just spotted a delightfully uneven rune-tile that deserves inspection!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Steady your footing in Shen'dar Village, {pal}. Discipline in rest sharpens courage in battle.", "NOD" },
    },
    grizzled = {
      { "emote", 'checks the perimeter from a Shen' .. "'dar" .. ' parapet. "Drink up and mend, {pal}. I have eyes on the road."', "NOD" },
    },
    humble = {
      { "say", "Please take all the pause you need in Shen'dar Village, {pal}. There is zero hurry on my watch.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March out from Shen'dar Village! Keep the terrace safe and push back every raider on the cliffs!", "SALUTE" },
    },
    boisterous = {
      { "emote", 'steps boldly past Shen' .. "'dar" .. ' pillars with a fierce grin. "Out onto the cliffs, {pal} - time to rattle some trouble!"', "ROAR" },
    },
    mystic = {
      { "say", "Channel clear focus beyond Shen'dar Village! Every dark current yields to steady craft!", "POINT" },
    },
    cunning = {
      { "say", "Use Shen'dar's ridge line for cover, cut off the cult scouts, and sweep the trail clean!", "POINT" },
    },
    grim = {
      { "say", "Move out from Shen'dar Village. Hold tight and clear what waits ahead.", "ROAR" },
    },
    jovial = {
      { "say", "Onward past Shen'dar Village, {pal}! Stolen supplies to recover and fresh trails to win!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} steadying our step from Shen'dar Village, bring balance back to these cliffs!", "SALUTE" },
    },
    explorer = {
      { "say", "Trail mapped straight out of Shen'dar Village, {pal}! Stride sharp and claim the ridge ahead!", "POINT" },
    },
    refined = {
      { "emote", 'squares the shoulders cleanly at Shen' .. "'dar" .. ' arch. "Crisp timing, clean execution - let us clear the path."', "SALUTE" },
    },
    eccentric = {
      { "say", "Forward out of Shen'dar Village! Let us see how the local troublemakers handle clever footwork!", "CHEER" },
    },
    zealous = {
      { "say", "Advance from Shen'dar Village with blazing resolve! Not one intruder claims Shen'dorei stone!", "ROAR" },
    },
    grizzled = {
      { "say", "Out past Shen'dar's wall, {pal}. Watch the flanks and finish clean.", "ROAR" },
    },
    humble = {
      { "say", "Step ahead from Shen'dar Village, {pal} - I have your back for every yard of this ridge.", "SALUTE" },
    },
  },
})

-- ============================================== 3. AL'AKETH TERRITORY (LV 8-9) ==
add({
  key = "zephras_alaketh",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "al'aketh", "alaketh" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met along the border of Al'Aketh territory, {pal}. Constable Aonda counts on steady hands here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'cracks knuckles facing the jagged Al' .. "'Aketh" .. ' shrines. "Glad to have you along here, {pal} - cultists hate company!"', "WAVE" },
    },
    mystic = {
      { "say", "Harsh storm-wards crackle across Al'Aketh ground, {pal}. Al'Akir's servants twist currents meant for shelter.", "NOD" },
    },
    cunning = {
      { "say", "Keep low near Al'Aketh territory, {pal}. Those fanatics hoard pilfered windstones and watch every ridge.", "NOD" },
    },
    grim = {
      { "say", "Al'Aketh territory ahead, {pal}. Fanatics of Al'Akir leave no mercy - stay awake.", "NOD" },
    },
    jovial = {
      { "emote", 'offers a bright grin beside the warning cairns of Al' .. "'Aketh" .. '. "Nothing cheers up cult country like good company, {pal}!"', "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} shield our steps near Al'Aketh ground, {pal}. Blind devotion to Al'Akir only deepens the rift.", "BOW" },
    },
    explorer = {
      { "say", "Remarkable - and perilous - markings along Al'Aketh territory, {pal}! Definitely keeping this sketch brief!", "WAVE" },
    },
    refined = {
      { "say", "Quite the unruly neighborhood around Al'Aketh territory, {pal}. High time someone restored proper order.", "BOW" },
    },
    eccentric = {
      { "emote", 'eyes a crackling Al' .. "'Aketh" .. ' totem with fascinated skepticism. "Terribly sloppy storm-wiring these cultists use, {pal}!"', "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute before Al'Aketh territory, {pal}! Servants of Al'Akir will not drag Zephras into ruin!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good seeing backup near Al'Aketh territory, {pal}. Watch the totem circles and keep moving.", "NOD" },
    },
    humble = {
      { "say", "I am truly grateful to walk beside you near Al'Aketh territory, {pal}. Constable Aonda's watch feels safer together.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer right in the teeth of Al'Aketh's cultists! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every stolen windstone in Al'Aketh territory, {pal}!", "LAUGH" },
    },
    mystic = {
      { "emote", 'lets out a quiet, knowing smile near the fractured storm-wards. "Al' .. "'Aketh" .. ' rituals cannot dim bright fortune."', "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - catching Al'Aketh fanatics off balance is pure satisfaction!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin near Al'Aketh territory - storm-cultists never hand out easy wins.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Bet Constable Aonda heard that victory cheer all the way down the ridge, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and break the dark hold of Al'Aketh over these stones!", "CHEER" },
    },
    explorer = {
      { "say", "Splendid victory in Al'Aketh territory, {pal}! Marking this shrine cleared in bold ink!", "CHEER" },
    },
    refined = {
      { "emote", 'brushes storm-dust cleanly off a sleeve. "Such clumsy cultists, such crisp triumph, {pal}."', "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! We knocked the static right out of Al'Aketh's pompous little storm-shrines, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Victory over Al'Aketh! Let every servant of Al'Akir hear the roar of unbroken resolve!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean strike on Al'Aketh ground, {pal}. One less cult problem for the isle.", "CHUCKLE" },
    },
    humble = {
      { "say", "What a relief to celebrate safely beside you near Al'Aketh territory, {pal}! Your courage shines.", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a clean pause behind this ridge above Al'Aketh ground, {pal}. Steady discipline wins this fight.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a breather at the rim of Al'Aketh territory and we smash the next shrine!", "CHEER" },
    },
    mystic = {
      { "say", "Still your mind against the harsh Al'Aketh crackle, {pal}. Calm focus sees through every storm-trick.", "NOD" },
    },
    cunning = {
      { "emote", 'watches the cult patrol loop from behind a jagged rock. "Easy, {pal} - clean gap to drink up and reset."', "CHUCKLE" },
    },
    grim = {
      { "say", "Quick patch-up outside Al'Aketh shrines, {pal}. Keep eyes on the patrol paths.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick pause near Al'Aketh territory - even cult-busters deserve a snack break!", "NOD" },
    },
    spiritual = {
      { "say", "Find calm before the storm-shrines of Al'Aketh, {pal}. {Spirits} anchor our peace amid the static.", "BOW" },
    },
    explorer = {
      { "say", "Smart breather outside Al'Aketh territory, {pal}! Let me double-check our route past those wind-totems!", "NOD" },
    },
    refined = {
      { "say", "A composed pause before engaging Al'Aketh fanatics again, {pal}. Poise separates craft from chaos.", "NOD" },
    },
    eccentric = {
      { "emote", 'jots a rapid rune diagram on a scrap of parchment. "Take five, {pal} - I just figured out how their pylons misfire!"', "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather strength at the rim of Al'Aketh territory, {pal}. Renewed conviction shatters every cult ward.", "NOD" },
    },
    grizzled = {
      { "say", "Sit, mend, and drink quick, {pal}. I will watch Al'Aketh's scouts until you give the word.", "NOD" },
    },
    humble = {
      { "say", "Take the breather you need here near Al'Aketh, {pal}. We press back in only when you are ready.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Strike into Al'Aketh territory! Reclaim the pilfered windstones and break Al'Akir's hold on Zephras!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge straight into Al'Aketh territory! Time to topple those storm-cultists and scatter their wards, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Unravel the twisted Al'Aketh wards! Let disciplined power silence Al'Akir's cult!", "POINT" },
    },
    cunning = {
      { "emote", 'motions sharply toward the flanked ridge of Al' .. "'Aketh" .. '. "Drop the casters first and grab the stolen supplies!"', "POINT" },
    },
    grim = {
      { "say", "Push into Al'Aketh territory. Break the cult line and leave no totem standing.", "ROAR" },
    },
    jovial = {
      { "say", "Forward into Al'Aketh territory, {pal}! Constable Aonda will love seeing these shrines cleared out!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, cleanse Al'Aketh territory of Al'Akir's cruel storm-zeal!", "SALUTE" },
    },
    explorer = {
      { "say", "Bearings locked on Al'Aketh's inner circle, {pal}! Press forward and scatter the fanatics!", "POINT" },
    },
    refined = {
      { "say", "Let us dismantle Al'Aketh's crude little operation with crisp precision, {pal}.", "SALUTE" },
    },
    eccentric = {
      { "emote", 'springs forward with sparkling fingertips. "Into Al' .. "'Aketh" .. ' territory - time to short-circuit their whole ritual!"', "CHEER" },
    },
    zealous = {
      { "say", "Shatter the Al'Aketh cult! No servant of Al'Akir defiles Shen'dorei ground while we stand!", "ROAR" },
    },
    grizzled = {
      { "say", "Move in on Al'Aketh territory. Interrupt the chants and clear the ridge.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you into Al'Aketh territory, {pal} - together we will keep Zephras safe!", "SALUTE" },
    },
  },
})

-- ============================================== 4. VALANAAR (LV 9 SKY-HARBOR) ==
add({
  key = "zephras_valanaar",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "valanaar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in Valanaar, {pal}. Valennia Stormfist keeps sharp peace along these cliffside sky-harbor piers.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gestures proudly toward the docked skycutters of Valanaar. "Welcome to Valanaar, {pal} - Galestriders and high-wind adventure!"', "WAVE" },
    },
    mystic = {
      { "say", "Ley-beacons and air-currents converge at Valanaar's docks, {pal}. Every skyboat carries Shen'dorei destiny outward.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Valanaar, {pal}. Catch the Dalaran skyboat or the Mulgore craft, and check the Galestrider stables while you wait!", "NOD" },
    },
    grim = {
      { "say", "Valanaar harbor stands busy, {pal}. Both High Order and Windshaper eyes watch these docks - mind your step.", "NOD" },
    },
    jovial = {
      { "say", "Fair winds in Valanaar, {pal}! Skyboats creaking at the piers and Empyrean Galestriders prancing by the stables!", "WAVE" },
    },
    spiritual = {
      { "emote", 'inclines gently toward the moored vessels of Valanaar. "May {spirits} grant safe passage to every skycutter launching here."', "BOW" },
    },
    explorer = {
      { "say", "What a crossroads here in Valanaar, {pal}! One pier heads for Dalaran, another for Thunder Bluff - the whole world awaits!", "WAVE" },
    },
    refined = {
      { "say", "A pleasure meeting you on the terraces of Valanaar, {pal}. Even amid crisis, our capital port keeps its dignity.", "BOW" },
    },
    eccentric = {
      { "emote", 'peers eagerly over Valanaar pier railings at the floating dock-anchors. "Remarkable lift-rigging on these skyboats, {pal}!"', "WAVE" },
    },
    zealous = {
      { "say", "Stand tall on Valanaar's stones, {pal}! From this sky-harbor, Shen'dorei resolve reaches all of Azeroth!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good catching you in Valanaar, {pal}. Check your mount tack, talk to Valennia Stormfist, and keep ready.", "NOD" },
    },
    humble = {
      { "say", "So warm to meet a friendly face in Valanaar, {pal}! The harbor feels welcoming whenever good allies gather.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying clean across Valanaar's sky-harbor! Splendid form, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make every Galestrider in Valanaar's stables prance in applause, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair currents gather off Valanaar's piers - bright omens attend our next voyage.", "CHUCKLE" },
    },
    cunning = {
      { "emote", 'grins wryly beside the Valanaar dockmaster post. "Catching the skyboat right as lines cast off beats half the luck in Azeroth!"', "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Valanaar - long voyages down to the lowlands give few easy moments.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even stern Valennia Stormfist nearly cracked a smile at that one in Valanaar, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy in Valanaar and carry tailwinds behind every vessel leaving port!", "CHEER" },
    },
    explorer = {
      { "say", "Grand milestone right here at Valanaar's piers, {pal}! Next stop, every uncharted corner of Azeroth!", "CHEER" },
    },
    refined = {
      { "emote", 'offers a velvet-smooth smile overlooking Valanaar plaza. "Impeccable timing and gracious wit, {pal}."', "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! That bright laugh practically filled every sail docked along Valanaar's cliffs, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Triumph rings out from Valanaar! Let both Dalaran and Thunder Bluff hear our pride!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - fine work in Valanaar, {pal}. Solid footing, sharp crew, zero fuss.", "CHUCKLE" },
    },
    humble = {
      { "emote", 'smiles brightly beside the warm harbor lanterns of Valanaar. "Celebrating beside friends like you means everything, {pal}!"', "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breather along Valanaar's stone piers, {pal}. Wise travelers check their gear before boarding.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Kick back in Valanaar, admire the Stormy Galestriders, and we roll out fresh!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beside Valanaar's steady wind-beacons, {pal}. Calm spirit makes every crossing smooth.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under Valennia Stormfist's watch here in Valanaar while we sort bags and supplies.", "CHUCKLE" },
    },
    grim = {
      { "emote", 'leans quietly against a harbor bollard in Valanaar. "Rest quick, {pal}. Restock before the next leg."', "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Valanaar - love watching the skyboats sway at the cliffside piers!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Valanaar's shelter, {pal}. {Spirits} steady every traveler between distant shores.", "BOW" },
    },
    explorer = {
      { "say", "Smart stop in Valanaar, {pal}! Gives me time to compare Dalaran and Mulgore flight routes on my chart!", "NOD" },
    },
    refined = {
      { "say", "Do enjoy a restful pause in Valanaar, {pal}. Composed preparation marks every seasoned envoy.", "NOD" },
    },
    eccentric = {
      { "say", "Take five in Valanaar, {pal}! I am admiring the trim-rudders on that moored skycutter!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Steady your vigor on Valanaar's plaza, {pal}. Fresh strength honors every duty ahead.", "NOD" },
    },
    grizzled = {
      { "say", "Sit, drink, and check your saddle straps in Valanaar, {pal}. Plenty of road once we leave port.", "NOD" },
    },
    humble = {
      { "say", "Rest as long as you like in Valanaar, {pal}. Sharing a quiet harbor moment is gift enough.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stride out from Valanaar with honor! Keep the sky-harbor secure and clear the outer cliffs!", "SALUTE" },
    },
    boisterous = {
      { "say", "Mount the Galestriders and roll out from Valanaar, {pal}! Time to show these cliffs how {folk} ride!", "ROAR" },
    },
    mystic = {
      { "say", "Step beyond Valanaar's beacons with clear focus! Every storm on Zephras yields to disciplined craft!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the approaches outside Valanaar, catch troublemakers off guard, and keep the trade lanes clean!", "POINT" },
    },
    grim = {
      { "emote", 'squares up at Valanaar gate with a cold glare. "Out past the harbor wall. Keep tight and clear the trail."', "ROAR" },
    },
    jovial = {
      { "say", "Onward from Valanaar, {pal}! Crisp tailwinds at our backs and big deeds waiting down the path!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our departure from Valanaar, carry calm strength across the isle!", "SALUTE" },
    },
    explorer = {
      { "say", "Chart set straight out of Valanaar's gates, {pal}! Follow my lead into fresh territory!", "POINT" },
    },
    refined = {
      { "say", "Let us clear the roads beyond Valanaar with immaculate poise and decisive grace, {pal}.", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge out from Valanaar's cliffs! Time for swift footwork and dazzling sky-craft!", "CHEER" },
    },
    zealous = {
      { "say", "Press onward from Valanaar! Defend Shen'dorei ground and scatter every foe before us!", "ROAR" },
    },
    grizzled = {
      { "say", "Move out past Valanaar's watch. Keep eyes peeled and finish the sweep clean.", "ROAR" },
    },
    humble = {
      { "say", "Lead on past Valanaar, {pal} - I will stay right at your shoulder every step of the way.", "SALUTE" },
    },
  },
})

-- ============================================== 5. GUSTBERRY LOWLANDS (LV 9-11) ==
add({
  key = "zephras_gustberry",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "gustberry lowlands", "gustberry" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met across the Gustberry Lowlands, {pal}. Watch the tall grass for prowling prideclaws.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'taps a lively rhythm with a boot heel on the Gustberry path. "Welcome to the Gustberry Lowlands, {pal} - watch the musical gustjumpers!"', "WAVE" },
    },
    mystic = {
      { "say", "Gentle air-currents sing through the Gustberry Lowlands, {pal}. Even the creatures here answer a clear melody.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Gustberry Lowlands, {pal}. Keep an eye on hippogryphs overhead and prideclaws in the brush!", "NOD" },
    },
    grim = {
      { "say", "Gustberry Lowlands ahead, {pal}. Pretty berry vines hide sharp prideclaw fangs - stay alert.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Gustberry Lowlands - sweet wild berries and singing gustjumpers bouncing past!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Gustberry Lowlands, {pal}. May {spirits} keep harmony between these wild hills and our kin.", "BOW" },
    },
    explorer = {
      { "emote", 'sketches a leaping gustjumper rapidly in a pocket notebook. "Marvelous fauna here in the Gustberry Lowlands, {pal}!"', "WAVE" },
    },
    refined = {
      { "say", "Charming country here in the Gustberry Lowlands, {pal}, provided one keeps one's boots clear of unruly prideclaws.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Try humming a quick tune in the Gustberry Lowlands - the local gustjumpers practically dance on cue!", "WAVE" },
    },
    zealous = {
      { "say", "Stride strong through the Gustberry Lowlands, {pal}! Even Zephras's wild pastures deserve steady guardianship!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good catching you in the Gustberry Lowlands, {pal}. Watch the brushline for cats and keep loose.", "NOD" },
    },
    humble = {
      { "say", "How pleasant to wander the Gustberry Lowlands beside you, {pal}. Even wild trails feel gentle in good company.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright cheer sweeping clean across the Gustberry Lowlands! Well struck, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to set every musical gustjumper in the Gustberry Lowlands hopping, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A lively harmony ripples through the Gustberry Lowlands - fair luck rides these updrafts.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - bagging fresh gustberries without a single prideclaw scratch is top craft!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in the Gustberry Lowlands - rare enough to smile between beast ambushes.", "CHUCKLE" },
    },
    jovial = {
      { "emote", 'grins ear to ear watching the Gustberry grass sway. "Even the gustjumpers are applauding that one, {pal}!"', "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our laughter across the vibrant hills of the Gustberry Lowlands!", "CHEER" },
    },
    explorer = {
      { "say", "Splendid moment in the Gustberry Lowlands, {pal}! Definitely earning a cheerful sketch in my travel log!", "CHEER" },
    },
    refined = {
      { "say", "Quite delightful here in the Gustberry Lowlands, {pal}. Crisp execution with effortless charm.", "CHUCKLE" },
    },
    eccentric = {
      { "emote", 'claps a jaunty beat along the Gustberry trail. "Hoo-ha! Listen to the gustjumpers chime right back, {pal}!"', "LAUGH" },
    },
    zealous = {
      { "say", "Victory rings bright over the Gustberry Lowlands! Steady hearts claim every ridge!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - tidy work out in the Gustberry Lowlands, {pal}. Keeps the trails clear for travelers.", "CHUCKLE" },
    },
    humble = {
      { "say", "What a joyful moment to share in the Gustberry Lowlands, {pal}! You brighten every trail we walk.", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather along the Gustberry path, {pal}. Clear pacing keeps our stride sure.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Grab a handful of gustberries, rest up a minute, and we roll right on!", "CHEER" },
    },
    mystic = {
      { "say", "Pause amid the soft updrafts of the Gustberry Lowlands, {pal}. Quiet listening steadies the spirit.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear slope in the Gustberry Lowlands with good sightlines while we drink up.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in the Gustberry Lowlands, {pal}. Keep eyes on the tall grass.", "NOD" },
    },
    jovial = {
      { "emote", 'relaxes happily beside a cluster of wild gustberry vines. "All good, {pal} - sweetest pit stop on Zephras Isle!"', "NOD" },
    },
    spiritual = {
      { "say", "Rest gently in the Gustberry Lowlands, {pal}. {Spirits} whisper peace through these rolling hills.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause in the Gustberry Lowlands, {pal}! Let me catalog these wild berry shoots while you rest!", "NOD" },
    },
    refined = {
      { "say", "A pleasant interlude in the Gustberry Lowlands, {pal}. Unhurried poise serves every outing well.", "NOD" },
    },
    eccentric = {
      { "say", "Take five in the Gustberry Lowlands, {pal}! I am teaching this curious gustjumper a three-note whistle!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Renew your vigor here in the Gustberry Lowlands, {pal}. Rested resolve holds every ridge.", "NOD" },
    },
    grizzled = {
      { "say", "Sit, mend, and drink in the Gustberry Lowlands, {pal}. I will keep watch for stalking prideclaws.", "NOD" },
    },
    humble = {
      { "say", "Take all the pause you wish in the Gustberry Lowlands, {pal}. No rush at all on these trails.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press across the Gustberry Lowlands! Drive back the prideclaws and keep the island paths safe!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through the Gustberry Lowlands! Show every roaring prideclaw and swooping hippogryph who owns these hills, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Move swift through the Gustberry Lowlands! Calm precision clears the wild trails clean!", "POINT" },
    },
    cunning = {
      { "emote", 'gestures low across the swaying Gustberry hills. "Flank the prideclaws clean and watch the dive angles!"', "POINT" },
    },
    grim = {
      { "say", "Sweep the Gustberry Lowlands. Clear the prowlers and hold the path.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Gustberry Lowlands, {pal}! Bold stride and quick wits win these trails!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding us across the Gustberry Lowlands, restore quiet balance to these hills!", "SALUTE" },
    },
    explorer = {
      { "say", "Trail plotted straight across the Gustberry Lowlands, {pal}! Forward into wild country!", "POINT" },
    },
    refined = {
      { "say", "Let us handle these unruly prideclaws across the Gustberry Lowlands with brisk finesse, {pal}.", "SALUTE" },
    },
    eccentric = {
      { "say", "Forward through the Gustberry Lowlands! Watch your footing - clever angles beat brute claws every time!", "CHEER" },
    },
    zealous = {
      { "say", "Advance across the Gustberry Lowlands! Clear every threat prowling Zephras's pastures!", "ROAR" },
    },
    grizzled = {
      { "say", "Move out through the Gustberry brush, {pal}. Check your flanks and finish clean.", "ROAR" },
    },
    humble = {
      { "say", "Right behind you through the Gustberry Lowlands, {pal} - together we can handle anything in the grass!", "SALUTE" },
    },
  },
})

-- ============================================== 6. SHADOWGALE FOREST (LV 11-13) ==
add({
  key = "zephras_shadowgale",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "shadowgale forest", "shadowgale" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the twilight boughs of Shadowgale Forest, {pal}. Keep close as the island rim darkens.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'eyes the pink-barked trunks of Shadowgale Forest with a fierce grin. "Moody woods out here, {pal} - glad to share the watch!"', "WAVE" },
    },
    mystic = {
      { "say", "The vanished wind spirits left strange echoes in Shadowgale Forest, {pal}. Feel the chill clinging to these roots.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Shadowgale Forest, {pal}. Watch the dim hollows along the cliff rim - shadows bite back here.", "NOD" },
    },
    grim = {
      { "say", "Shadowgale Forest, {pal}. Failing pylons, creeping gloom, and zero room for careless steps.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Pink-barked trees, eerie twilight gales, and brave company here in Shadowgale Forest!", "WAVE" },
    },
    spiritual = {
      { "emote", 'folds both palms peacefully among the rustling druidic groves of Shadowgale. "May {spirits} heal the sorrow settling over these ancient boughs."', "BOW" },
    },
    explorer = {
      { "say", "Unbelievable flora along Shadowgale Forest, {pal}! Twilight-tinted bark right at the floating edge of Zephras!", "WAVE" },
    },
    refined = {
      { "say", "A hauntingly poised woodland, this Shadowgale Forest, {pal}. Even at Zephras's darkening rim, grace persists.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Notice how the updrafts twist backward around Shadowgale's pink trunks? Fascinating drift anomaly!", "WAVE" },
    },
    zealous = {
      { "say", "Stand steadfast in Shadowgale Forest, {pal}! Whatever gloom creeps onto Zephras's edge stops right here!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good having solid backup in Shadowgale Forest, {pal}. Watch the root-shadows and stay sharp.", "NOD" },
    },
    humble = {
      { "say", "Shadowgale Forest feels far less daunting with you walking beside me, {pal}. Thank you for holding the line.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A fearless cheer cutting straight through the gloom of Shadowgale Forest! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to chase every eerie shadow right out of Shadowgale Forest, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright spark answers through Shadowgale's hush - even darkening groves yield to clear fortune.", "CHUCKLE" },
    },
    cunning = {
      { "emote", 'flashes a dry smirk between the shadowed boughs of Shadowgale. "Always nice walking out ahead in spooky woods, {pal}!"', "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Shadowgale Forest - twilight woods offer few reasons to grin.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the brooding shadows of Shadowgale Forest backed up a step at that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} brighten Shadowgale Forest with our joy and summon the gentle winds homeward!", "CHEER" },
    },
    explorer = {
      { "say", "Brilliant triumph deep in Shadowgale Forest, {pal}! Marking the edge of Zephras conquered in my log!", "CHEER" },
    },
    refined = {
      { "say", "Splendid poise in Shadowgale Forest, {pal}. Not even twilight gloom ruffles crisp craft.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! That bright cheer sent clean ripples straight through Shadowgale's moody canopy, {pal}!", "LAUGH" },
    },
    zealous = {
      { "emote", 'raises a triumphant fist beneath Shadowgale boughs. "Light and courage prevail at the edge of Zephras!"', "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean finish in Shadowgale Forest, {pal}. Kept our boots steady on dark ground.", "CHUCKLE" },
    },
    humble = {
      { "say", "How heartwarming to celebrate together in Shadowgale Forest, {pal}! Your courage lifts every spirit.", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quiet pause beneath these Shadowgale boughs, {pal}. Steady hearts endure the darkest rim.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Rest up a beat in Shadowgale Forest and we push the gloom right back!", "CHEER" },
    },
    mystic = {
      { "emote", 'rests fingers lightly against a cool pink-barked trunk in Shadowgale. "Still your thoughts; feel the old grove endure."', "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet clearing in Shadowgale Forest while we mend up and check the trail ahead.", "CHUCKLE" },
    },
    grim = {
      { "say", "Short halt in Shadowgale Forest, {pal}. Drink quick and watch the trees.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Shadowgale Forest - even twilight woods feel fine with steady company!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness among Shadowgale's roots, {pal}. {Spirits} keep watch even where the wind spirits fell quiet.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause in Shadowgale Forest, {pal}! Gives me a moment to map these twilight trails accurately!", "NOD" },
    },
    refined = {
      { "say", "A composed pause amid Shadowgale's hush, {pal}. Quiet dignity outlasts any creeping shadow.", "NOD" },
    },
    eccentric = {
      { "say", "Take five in Shadowgale Forest, {pal}! I am listening to the odd hollow whistle these cliff-roots make!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Steady your resolve in Shadowgale Forest, {pal}. Calm preparation turns every dark watch into triumph.", "NOD" },
    },
    grizzled = {
      { "say", "Sit, patch up, and drink in Shadowgale Forest, {pal}. I will watch the dim treeline.", "NOD" },
    },
    humble = {
      { "say", "Take every moment you need in Shadowgale Forest, {pal}. We move onward together when you are set.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press deeper into Shadowgale Forest! Hold the darkening rim and guard Zephras Isle!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through Shadowgale Forest! Show whatever lurks in these twilight woods how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Pierce the gloom of Shadowgale Forest! Let clear craft scatter the creeping dark!", "POINT" },
    },
    cunning = {
      { "say", "Use Shadowgale's wide trunks for cover, pick off the lurkers clean, and sweep the grove!", "POINT" },
    },
    grim = {
      { "say", "Forward through Shadowgale Forest. Watch the dim corners and clear every shadow.", "ROAR" },
    },
    jovial = {
      { "emote", 'steps lively down the winding twilight path of Shadowgale. "Onward, {pal} - time to bring bright spirit to dark woods!"', "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} lighting our stride through Shadowgale Forest, drive the encroaching shadow back!", "SALUTE" },
    },
    explorer = {
      { "say", "Bearings set through Shadowgale Forest, {pal}! Push to the cliff rim and clear the trail!", "POINT" },
    },
    refined = {
      { "say", "Let us restore orderly calm to Shadowgale Forest with swift, exact finesse, {pal}.", "SALUTE" },
    },
    eccentric = {
      { "say", "Into the heart of Shadowgale Forest! Time to dazzle every lurking shadow with bright spark and nimble steps!", "CHEER" },
    },
    zealous = {
      { "say", "Shatter the darkness gripping Shadowgale Forest! Zephras Isle will never surrender its edge!", "ROAR" },
    },
    grizzled = {
      { "say", "Move out into Shadowgale Forest, {pal}. Keep tight, check the shadows, finish clean.", "ROAR" },
    },
    humble = {
      { "say", "Step ahead into Shadowgale Forest, {pal} - I will stay right beside you through every shadow!", "SALUTE" },
    },
  },
})

return ZL_ZEP
