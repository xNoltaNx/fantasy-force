-- FantasyForce Iconic Race Homeland & Starting Sub-Regions (RpHomelandLines.lua):
-- Extends ns.RpSubZoneLines via SZ.registerSubZone with 7 iconic Classic starting homeland sub-regions:
--   1. durotar_senjin     (Sen'jin Village, Echo Isles, Kolkar Crag, Southfury Watershed) - 56 lines
--   2. durotar_main       (Valley of Trials, Razor Hill, Tiragarde Keep, Durotar)         - 56 lines
--   3. tirisfal_brill     (Brill, Deathknell, Agamand Mills, Tirisfal Glades)             - 28 lines
--   4. mulgore_bloodhoof  (Bloodhoof Village, Camp Narache, Red Cloud Mesa, Mulgore)      - 28 lines
--   5. elwynn_goldshire   (Goldshire, Northshire, Lion's Pride, Elwynn Forest)            - 28 lines
--   6. dunmorogh_kharanos (Kharanos, Coldridge Valley, Anvilmar, Dun Morogh)              - 28 lines
--   7. teldrassil_dolanaar(Dolanaar, Shadowglen, Aldrassil, Teldrassil)                   - 28 lines
-- Total: 252 unique hand-crafted lines across all 7 RP voices x 4 groups (social, cheer, ease, battle).
-- Plain Lua 5.1 with zero WoW API calls and pure 7-bit ASCII text so it can be audited and tested outside the game.

local _, ns = ...
local SZ = type(ns) == "table" and ns.RpSubZoneLines
local HL = (type(ns) == "table" and ns.RpHomelandLines) or {}
if type(ns) == "table" then ns.RpHomelandLines = HL end

HL.KEYS = {
  "durotar_senjin",
  "durotar_main",
  "tirisfal_brill",
  "mulgore_bloodhoof",
  "elwynn_goldshire",
  "dunmorogh_kharanos",
  "teldrassil_dolanaar",
}

local function add(entry, lines)
  if SZ and type(SZ.registerSubZone) == "function" then
    SZ.registerSubZone(entry, lines)
  end
end

-- ======================== 1. DUROTAR COAST: SEN'JIN VILLAGE & ECHO ISLES ==
-- Registered BEFORE durotar_main so Sen'jin Village and Echo Isles always win over broad Durotar.
add({
  key = "durotar_senjin",
  terms = {
    "sen'jin", "senjin", "echo isles", "kolkar crag", "southfury watershed",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the coastal palms of Sen'jin Village, {pal}. Vol'jin's shore stands proud against the tide.", "SALUTE" },
      { "emote", "salutes where salt spray kisses the Darkspear banners of Sen'jin. \"Honor endures along these islands.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Warm sea breeze, pounding troll drums, and palm shade over Sen'jin Village - best coast in Durotar, {pal}!", "WAVE" },
      { "emote", "waves wide toward the surf breaking off the Echo Isles. \"Nothing beats the rhythm of Darkspear shores!\"", "WAVE" },
    },
    mystic = {
      { "say", "Tide-whisper and old voodoo drift across Sen'jin's sands from the Echo Isles, {pal}. Listen to the surf.", "NOD" },
      { "emote", "watches painted tiki lanterns sway along Vol'jin's coast and bows. \"Zalazane's shadow still clouds that water.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to Sen'jin Village, {pal}. Keep an eye on the Echo Isles surf - hexed tigers and Zalazane's kin lurk out there.", "NOD" },
      { "emote", "eyes the palm-lined cove of Sen'jin with a sly grin. \"Fresh crabs on the spit and trouble across the channel.\"", "WAVE" },
    },
    grim = {
      { "say", "Sen'jin shore holds firm, {pal}. Zalazane still squats on the Echo Isles - keep steel dry in the salt air.", "NOD" },
      { "emote", "nods sharply beside a carved Darkspear post on the coast. \"Pretty palms. Sharp reefs. Stay alert.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Sen'jin Village - cool sea breeze, swaying palms, and troll drums keeping time!", "WAVE" },
      { "emote", "waves happily beneath the thatched eaves of Sen'jin. \"Best beach view on the whole Durotar coast!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you on Sen'jin's shore, {pal}. May {spirits} calm the waters rolling toward the Echo Isles.", "BOW" },
      { "emote", "bows softly toward the sunlit surf beside Sen'jin Village. \"Darkspear drums carry prayers across every wave.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rolling across Sen'jin's palms out to the Echo Isles! Well done, {pal}!", "CHEER" },
      { "emote", "laughs cleanly above the crashing Darkspear surf. \"Vol'jin's shore shines brighter for stout deeds!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Beat those Sen'jin drums louder and laugh till the palm fronds rattle over the Echo Isles, {pal}!", "LAUGH" },
      { "emote", "roars with laughter along the sandy cove of Sen'jin Village. \"Even the tide claps for that one!\"", "CHEER" },
    },
    mystic = {
      { "say", "Bright omens dance on the tide off Sen'jin Village - may good fortune wash ashore with every swell.", "CHUCKLE" },
      { "emote", "chuckles softly beside a glowing Darkspear brazier. \"Fair tides turn swiftly along Vol'jin's coast.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching calm seas and fat spoils between Sen'jin and the Echo Isles is pure gold!", "CHUCKLE" },
      { "emote", "smirks toward the sunlit channel off Sen'jin Village. \"Let Zalazane frown while we celebrate on the beach.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Sen'jin's beach - the Echo Isles water turns ugly fast once the drums quiet.", "CHUCKLE" },
      { "emote", "cracks a rare grin into the warm Durotar sea spray. \"Good cheer beats wet boots any day.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even the coastal crabs near Sen'jin Village clicked their claws in applause for that one, {pal}!", "LAUGH" },
      { "emote", "grins brightly beneath the woven banners of Sen'jin. \"Island drums and good laughs - nothing finer!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness here on Sen'jin's sands and carry warm joy across the Echo Isles!", "CHEER" },
      { "emote", "smiles serenely as sea breeze stirs the palms of Sen'jin Village. \"Gratitude rings sweetest beside the tide.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beneath Sen'jin's swaying palms, {pal}. Steady rest honors Vol'jin's watch along this coast.", "NOD" },
      { "emote", "stands calmly by a driftwood post overlooking the Echo Isles. \"Pause awhile; the Darkspear shore stands safe.\"", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Kick back in the Sen'jin shade, listen to the surf, and we jump back into the fray fresh!", "CHEER" },
      { "emote", "stretches out comfortably in the salt breeze of Sen'jin Village. \"Drink up - the Echo Isles are not swimming off!\"", "NOD" },
    },
    mystic = {
      { "say", "Let the steady pulse of Sen'jin's tide quiet your thoughts, {pal}. Clear waters mirror a calm spirit.", "NOD" },
      { "emote", "listens to the distant drums drifting over Vol'jin's shore and bows. \"Breathe with the surf; strength returns.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - shake the sand from your boots here in Sen'jin and patch up before swimming out to the Isles.", "CHUCKLE" },
      { "emote", "scans the bright reefs off Sen'jin Village with a relaxed nod. \"Coast is clear for a quick breather.\"", "NOD" },
    },
    grim = {
      { "say", "Rest and dry your blades on Sen'jin's shore, {pal}. Zalazane's hexes wait across the water.", "NOD" },
      { "emote", "gives a curt nod beside a smoldering beach fire near Sen'jin. \"Short pause. Then back to the islands.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather under the Sen'jin palms - free sea breeze and troll drum music while we drink!", "NOD" },
      { "emote", "offers an easy grin beside the thatched huts of Sen'jin Village. \"Best spot in Durotar to catch your wind!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace beside Sen'jin's gentle surf, {pal}. May {spirits} renew weary hearts along this sunlit shore.", "BOW" },
      { "emote", "bows calmly beneath the leaning palms of Vol'jin's coast. \"Rest well while the tide sings softly.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "For Sen'jin and the Echo Isles! Push back Zalazane's shadow and defend Vol'jin's rightful shore!", "SALUTE" },
      { "emote", "raises steel beneath the crimson Darkspear banners of Sen'jin. \"Reclaim these islands with steadfast honor!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Splash into the Echo Isles surf and strike hard! Show Zalazane's minions how {folk} own this coast!", "ROAR" },
      { "emote", "slams a fist down to the thunder of Sen'jin war drums. \"Palm trees shaking and blades singing - let us go!\"", "ROAR" },
    },
    mystic = {
      { "say", "Shatter the dark hexes gripping the Echo Isles! Let clean craft break Zalazane's twisted wards!", "POINT" },
      { "emote", "traces a luminous sigil over the sea mist of Sen'jin's shore. \"Dark voodoo yields to disciplined power.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Flank along the Echo Isles reefs, drop the hex-casters first, and sweep every cove clean for Sen'jin!", "POINT" },
      { "emote", "points across the foam toward the palm ridges of the Echo Isles. \"Fast strikes, clean footing, rich spoils.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Cross the surf to the Echo Isles. Break Zalazane's hold and leave no hexed stalker standing.", "ROAR" },
      { "emote", "steps forward into the salt spray off Sen'jin shore. \"Weapons up. Reclaim the islands.\"", "NOD" },
    },
    jovial = {
      { "say", "Onward from Sen'jin Village, {pal}! Time to send Zalazane's crew packing off the Echo Isles!", "CHEER" },
      { "emote", "grins boldly toward the sunlit palms of the Echo Isles. \"Drums are rolling and the tide is ours - let us roll!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} watching over Sen'jin's shore, cleanse the Echo Isles and bring peace back to these sands!", "SALUTE" },
      { "emote", "fixes a resolute gaze across the waters toward the Echo Isles. \"Faith and courage heal every shadowed isle.\"", "NOD" },
    },
  },
})

-- ============== 2. DUROTAR MAIN: VALLEY OF TRIALS, RAZOR HILL & TIRAGARDE ==
add({
  key = "durotar_main",
  terms = {
    "valley of trials", "razor hill", "tiragarde keep",
    "drygulch ravine", "skull rock", "thunder ridge", "durotar",
  },
  zones = { "durotar" },
}, {
  social = {
    honorable = {
      { "say", "Well met on the red canyon road of Durotar, {pal}. From the Valley of Trials to Razor Hill, Horde pride runs deep.", "SALUTE" },
      { "emote", "salutes crisply beneath the sun-baked cliffs of Durotar. \"Every true champion learns grit in this red dust.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Red canyon dust on your boots and Orgrimmar's spires ahead - welcome to Durotar, {pal}!", "WAVE" },
      { "emote", "waves loudly beside the spiked watchtower of Razor Hill. \"Boars, cactus apples, and real Horde spirit!\"", "WAVE" },
    },
    mystic = {
      { "say", "Old desert winds sing through Durotar's red canyons, {pal}. Even the scorched stone around Skull Rock keeps secrets.", "NOD" },
      { "emote", "studies heat-shimmer rising over the Valley of Trials and bows. \"Harsh earth forges sharp awareness.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to Durotar, {pal}. Watch the road past Tiragarde Keep - Kul Tiran patrols never wander far from their walls.", "NOD" },
      { "emote", "glances along Razor Hill's busy crossroad with a wry grin. \"Dry gulches, fat boars, and quick coin.\"", "WAVE" },
    },
    grim = {
      { "say", "Durotar dust bites hard, {pal}. Keep watch from Razor Hill to Skull Rock - cultists and quilboar love ambush ground.", "NOD" },
      { "emote", "nods once beneath the blazing red bluffs of Durotar. \"Check your canteen and keep steel loose.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing says home like red Durotar dirt, Razor Hill lanterns, and fresh cactus apples!", "WAVE" },
      { "emote", "waves warmly along the dusty road south of Orgrimmar. \"Still remember dodging scorpids in the Valley of Trials!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and strength to you across Durotar's red earth, {pal}. May {spirits} guide every step toward Orgrimmar.", "BOW" },
      { "emote", "bows with quiet respect beneath the jagged red mesas of Durotar. \"Hard lands nurture unbreakable hearts.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer echoing from the Valley of Trials all the way to Razor Hill! Well struck, {pal}!", "CHEER" },
      { "emote", "laughs proudly beneath Durotar's fierce midday sky. \"Such spirit makes Orgrimmar's southern approach proud!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to scatter every boar between Razor Hill and Thunder Ridge, {pal}!", "LAUGH" },
      { "emote", "roars with laughter in a swirl of red Durotar dust. \"Pour the cactus apple cider - that deserves a toast!\"", "CHEER" },
    },
    mystic = {
      { "say", "Fierce desert omens smile across Durotar today - may bold fortune follow our trail north to Orgrimmar.", "CHUCKLE" },
      { "emote", "chuckles softly beneath a weathered canyon spire in Durotar. \"Even sun-cracked rock answers clear resolve.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - outsmarting both Skull Rock cultists and Tiragarde's scouts in one afternoon feels great!", "CHUCKLE" },
      { "emote", "smirks beneath the shade of Razor Hill's barracks. \"Smart work beats sweating twice in Durotar's heat.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Durotar's road - red dust and sunburn hand out few favors.", "CHUCKLE" },
      { "emote", "cracks a dry grin toward the spires above Razor Hill. \"Good cheer travels lighter than extra armor.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even the grumpy grunts standing watch at Razor Hill burst out laughing at that one, {pal}!", "LAUGH" },
      { "emote", "grins brightly along the sun-warmed Durotar highway. \"Best company south of Orgrimmar's great gates!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright hearts across Durotar's canyons and crown every trial with gladness!", "CHEER" },
      { "emote", "smiles warmly beneath the crimson ridges of Durotar. \"Joy blooms even amid thorn and red stone.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in the shade of Razor Hill, {pal}. Even seasoned veterans rest before climbing Durotar's mesas.", "NOD" },
      { "emote", "stands steady beside a weathered Durotar milepost. \"Drink water and mend your gear; the proving road waits.\"", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Shake the red Durotar sand from your boots, grab a cactus apple, and we march on!", "CHEER" },
      { "emote", "leans comfortably against a Razor Hill supply crate. \"Quick breather - those quilboar will still be grunting!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your pulse beneath Durotar's dry canyon hush, {pal}. Heat fades when the mind rests in balance.", "NOD" },
      { "emote", "pauses in the cool shadow of a red Durotar boulder and bows. \"Breathe easy; desert wind clears the mind.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - plenty of shade near Razor Hill's inn while we top off water and check the canyon rim.", "CHUCKLE" },
      { "emote", "scans the dusty ridge toward Drygulch Ravine with a calm nod. \"Trail is clear for a breather.\"", "NOD" },
    },
    grim = {
      { "say", "Drink up and patch your leather on Durotar's road, {pal}. Sunstroke drops fools faster than boars.", "NOD" },
      { "emote", "gives a flat nod in the lee of a red Durotar cliff. \"Short rest. Then back to work.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick pause by Razor Hill - cold water tastes twice as sweet in Durotar's sunshine!", "NOD" },
      { "emote", "offers a cheerful grin while dusting red sand off a cloak. \"No rush on the road to Orgrimmar!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest gently in the warm stillness of Durotar, {pal}. May {spirits} cool every brow beneath this wide red sky.", "BOW" },
      { "emote", "bows peacefully beside a sun-bleached Durotar stone. \"Take the pause your body asks for.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold fast for Durotar and Orgrimmar! Break the Burning Blade in Skull Rock and drive Tiragarde back to the sea!", "SALUTE" },
      { "emote", "lifts steel under the blazing red cliffs of Durotar. \"Prove our Horde mettle on these proving grounds!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge down the red canyons of Durotar! Show every Tiragarde marine and harpy how {folk} throw down!", "ROAR" },
      { "emote", "pounds a fist into the red dust beside Razor Hill's road. \"Boars, cultists, or raiders - bring them all!\"", "ROAR" },
    },
    mystic = {
      { "say", "Purge the fel taint creeping from Skull Rock! Strike true across Durotar's sun-scorched mesas!", "POINT" },
      { "emote", "channels crisp power against the dry canyon wind of Durotar. \"Focused craft breaks every hidden ambush.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Take the high ridge over Drygulch Ravine, cut off the patrols near Tiragarde Keep, and sweep Durotar clean!", "POINT" },
      { "emote", "points sharply down the red canyon trail of Durotar. \"Clean pulls, sharp steel, zero wasted sweat.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Forward across Durotar. Clear Skull Rock, break the raiders, and secure Orgrimmar's road.", "ROAR" },
      { "emote", "steps into the red canyon dust with eyes locked ahead. \"Weapons ready. Leave nothing hostile behind.\"", "NOD" },
    },
    jovial = {
      { "say", "Let us roll across Durotar, {pal}! From the Valley of Trials to Razor Hill, nobody stops this crew!", "CHEER" },
      { "emote", "grins boldly down the sun-baked road of Durotar. \"Red dust flying and banners high - onward we go!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our strides through Durotar, stand fearless and guard this proud Horde homeland!", "SALUTE" },
      { "emote", "fixes a calm, steady gaze over Durotar's red mesas. \"Strength and balance prevail on every proving ground.\"", "NOD" },
    },
  },
})

-- ======================== 3. TIRISFAL GLADES: BRILL & DEATHKNELL ==
add({
  key = "tirisfal_brill",
  terms = {
    "brill", "deathknell", "agamand mills", "solliden farmstead",
    "gallows' end", "gallows end", "tirisfal glades", "tirisfal",
  },
  zones = { "tirisfal glades", "tirisfal" },
}, {
  social = {
    honorable = {
      { "say", "Well met through the pale Tirisfal mist, {pal}. From Deathknell's bells to Brill's lanterns, stout resolve endures.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Green Forsaken lanterns glowing in Brill's fog and crypt bells ringing out from Deathknell - lively night, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Pale Tirisfal fog clings to every crooked pine from Agamand Mills to Brill, {pal}. Old echoes linger here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Brill, {pal}. Mind the road past Solliden Farmstead - Scarlet border patrols love snooping in this mist.", "NOD" },
    },
    grim = {
      { "say", "Tirisfal never warms up, {pal}. Keep your lantern close between Deathknell and Brill.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing cozier than pulling into Brill's Gallows' End while pale Tirisfal mist rolls by!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beneath Tirisfal's twilight pines, {pal}. May {spirits} soften every sorrowful bell ringing from Deathknell.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A steadfast cheer cutting straight through Tirisfal's chill mist! Well earned beside Brill's walls, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every shingle on Gallows' End Tavern in Brill, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A rare bright spark through Tirisfal's fog - may sharp fortune light our road beyond Brill.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - beating the Scarlet patrols to the best spoils in Tirisfal Glades never gets old!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh by Brill's green lanterns - Deathknell's crypts hand out silence soon enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Deathguards posted outside Brill cracked a crooked grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our warmth here in Brill and kindle gentle hope through Tirisfal's twilight!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beneath Brill's watch-lanterns, {pal}. Steady discipline outlasts Tirisfal's long twilight.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Grab a quick mug inside Brill's Gallows' End and we head right back into the mist!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet moment beside Brill's pale stone, {pal}. Stillness lets you hear every whisper in Tirisfal's fog.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Brill's Deathguards while we top off flasks and dry out from the Tirisfal damp.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up under Brill's lanterns, {pal}. Scarlet scouts roam past the fence once you leave town.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Brill - eerie green lanterns actually make nice reading light!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the hush of Tirisfal Glades, {pal}. May {spirits} mend weary hands beneath Brill's twilight sky.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March forth through Tirisfal's mist! Push the Scarlet patrols off Solliden Farmstead and secure Brill's roads!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through the fog from Brill to Agamand Mills! Show every Scarlet zealot and ghoul how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Pierce the gloom over Agamand Mills and Deathknell! Scatter every lingering curse across Tirisfal Glades!", "POINT" },
    },
    cunning = {
      { "say", "Use Tirisfal's mist for cover, drop the Scarlet border scouts near Solliden, and clear the road back to Brill!", "POINT" },
    },
    grim = {
      { "say", "Into the Tirisfal fog. Sweep Agamand Mills and leave no Scarlet scout breathing near Brill.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through Tirisfal Glades, {pal}! Crypt bells ringing, lanterns blazing, and our crew ready to roll!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} walking beside us across Tirisfal Glades, bring quiet resolve to every shadowed hill!", "SALUTE" },
    },
  },
})

-- ==================== 4. MULGORE: BLOODHOOF VILLAGE & CAMP NARACHE ==
add({
  key = "mulgore_bloodhoof",
  terms = {
    "bloodhoof village", "camp narache", "red cloud mesa",
    "palemane rock", "boulder'gor", "bouldergor", "mulgore",
  },
  zones = { "mulgore" },
}, {
  social = {
    honorable = {
      { "say", "Well met across the golden plains of Mulgore, {pal}. Thunder Bluff's mesas watch proudly over Bloodhoof Village.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Wide golden grass, thundering kodo herds, and painted totems at Bloodhoof Village - grand country, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Wind carries Earth Mother prayers from Camp Narache across Bloodhoof's calm lake, {pal}. Feel the plains breathe.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Mulgore, {pal}. Wide view from Red Cloud Mesa to Bloodhoof Village - hard for Venture Co. to hide out here.", "NOD" },
    },
    grim = {
      { "say", "Peaceful grass in Mulgore, {pal} - till Venture Co. goblins or Palemane gnolls creep over the ridge. Stay sharp.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing lifts the heart like Mulgore's golden hills and Bloodhoof Village under a clear sky!", "WAVE" },
    },
    spiritual = {
      { "say", "Walk softly on Mulgore's sacred plains, {pal}. May {spirits} bless every totem rising above Bloodhoof Village.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A noble cheer rising from Bloodhoof Village up to Thunder Bluff's high mesas! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to set the kodo herds stomping across all of Mulgore, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear skies and bright omens hang over Red Cloud Mesa - may gentle fortune walk with us across Mulgore.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - easy hunting and wide horizons around Bloodhoof Village beat cramped caves any day!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh beside Bloodhoof's totems - few lands stay this wide and honest.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the grazing tallstriders outside Bloodhoof Village perked up at that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} smile upon our joy here in Mulgore and bless every hearth burning in Bloodhoof Village!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside Bloodhoof Village's calm waters, {pal}. Mulgore's open horizon restores steady courage.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Stretch out on Mulgore's golden grass near Bloodhoof and we roam strong again soon!", "CHEER" },
    },
    mystic = {
      { "say", "Let the gentle prairie wind of Mulgore clear every worry, {pal}. Harmony lives along Red Cloud Mesa.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - peaceful stop by Bloodhoof Village while we restock and scan the distant hills.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest easy by Bloodhoof's campfires, {pal}. Watch the far ridges while you mend your gear.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Mulgore - golden grass, grazing kodos, and Thunder Bluff on the skyline!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace beside Mulgore's whispering totems, {pal}. May {spirits} grant quiet renewal under these wide skies.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Defend Mulgore's golden plains! Drive the Palemane raiders and Venture Co. back from Bloodhoof Village!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across Mulgore like a stampeding kodo herd! Show every raider near Palemane Rock how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Answer the call of Red Cloud Mesa! Cleanse the scars creeping across Mulgore's sacred meadows!", "POINT" },
    },
    cunning = {
      { "say", "Flank around Palemane Rock, cut off the raiders before they scatter across Mulgore, and claim the spoils!", "POINT" },
    },
    grim = {
      { "say", "Ride out from Bloodhoof Village. Clear the Palemane packs and guard Thunder Bluff's plains.", "ROAR" },
    },
    jovial = {
      { "say", "Onward across Mulgore, {pal}! From Camp Narache to Bloodhoof Village, these golden plains are ours to protect!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our strides beneath Thunder Bluff's mesas, protect Mulgore with steadfast grace!", "SALUTE" },
    },
  },
})

-- ==================== 5. ELWYNN FOREST: GOLDSHIRE & NORTHSHIRE ==
add({
  key = "elwynn_goldshire",
  terms = {
    "goldshire", "northshire", "lion's pride", "lions pride",
    "eastvale logging", "crystal lake", "fargodeep", "elwynn forest", "elwynn",
  },
  zones = { "elwynn forest", "elwynn" },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the golden oaks of Elwynn Forest, {pal}. Stormwind's road runs proud past Goldshire.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Warm hearthfire crackling at Lion's Pride Inn and golden Elwynn leaves overhead - lively crossroads, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Sunbeams filter softly through Elwynn's ancient oaks from Northshire to Crystal Lake, {pal}. Calm woods hide sly trails.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Goldshire, {pal}. Mind the kobold candles down in Fargodeep Mine and keep an eye on Stormwind's road!", "NOD" },
    },
    grim = {
      { "say", "Elwynn looks cozy near Goldshire, {pal}, yet Defias bandanas and hogger packs still prowl the treeline.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Pull up a chair by Goldshire's Lion's Pride hearth - golden Elwynn oaks always feel welcoming!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you along Elwynn's sunlit road, {pal}. May {spirits} bless every traveler passing Northshire and Goldshire.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright cheer ringing under Elwynn's golden canopy from Northshire all the way to Goldshire! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Raise a mug at Lion's Pride Inn and laugh loud enough to shake the oaks of Elwynn Forest, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Golden light shimmers across Crystal Lake - fair omens smile along Goldshire's storied crossroads today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - snatching shiny loot while the Fargodeep kobolds yell about their candles never gets dull!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh outside Lion's Pride - peaceful woods like Elwynn are worth savoring.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the busy blacksmiths in Goldshire paused their hammers to grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship beneath Elwynn's warm oaks and keep Goldshire's hearth glowing bright!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside Goldshire's cobbled road, {pal}. Stormwind's watch stands firm over Elwynn's glades.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Rest your boots near Lion's Pride hearth for a spell, then we hit Elwynn's trails fresh!", "CHEER" },
    },
    mystic = {
      { "say", "Still your mind beside the quiet shore of Crystal Lake, {pal}. Gentle shade under Elwynn's oaks restores focus.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - calm stop here in Goldshire while we repair gear and check the mailbox on Stormwind's road.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and restock at Goldshire, {pal}. Then back into the Elwynn brush before dark.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather under Elwynn's golden trees - tough to beat Lion's Pride hospitality!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently amid Elwynn's sunlit leaves, {pal}. May {spirits} bring quiet peace along Goldshire's peaceful lane.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Clear Elwynn's roads for Goldshire and Stormwind! Break the Defias plots and drive back the Fargodeep kobolds!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through Elwynn's oaks! Let every Defias thug and kobold candle-keeper hear {folk} coming!", "ROAR" },
    },
    mystic = {
      { "say", "Step briskly down Fargodeep's tunnels and Elwynn's back trails! Crisp discipline sweeps every shadow clean!", "POINT" },
    },
    cunning = {
      { "say", "Sweep past Eastvale Logging Camp, snuff the Fargodeep kobolds' candles, and secure Goldshire's road!", "POINT" },
    },
    grim = {
      { "say", "Down the Elwynn trail. Break the bandits, clear Fargodeep, and keep Stormwind's road safe.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll out from Goldshire, {pal}! Kobolds, bandits, and big Elwynn adventures wait right down the road!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} walking beside us through Elwynn Forest, guard these golden glades with steady heart!", "SALUTE" },
    },
  },
})

-- ==================== 6. DUN MOROGH: KHARANOS & COLDRIDGE VALLEY ==
add({
  key = "dunmorogh_kharanos",
  terms = {
    "kharanos", "coldridge valley", "anvilmar", "thunderbrew",
    "brewnall", "gol'bolar", "golbolar", "dun morogh",
  },
  zones = { "dun morogh" },
}, {
  social = {
    honorable = {
      { "say", "Well met amid the crisp pine snow of Dun Morogh, {pal}. Kharanos hearth smoke welcomes every stout ally.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Fresh snow on your shoulders and Thunderbrew stout pouring warm in Kharanos - grand mountain weather, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Frost glitters along Coldridge Valley's pines while Ironforge's warm glow hums high above Dun Morogh, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Kharanos, {pal}. Grab a mug of Thunderbrew stout and keep watch for Frostmane trolls along the snowdrifts!", "NOD" },
    },
    grim = {
      { "say", "Cold wind off Dun Morogh's peaks, {pal}. Keep your steel oiled between Anvilmar and Kharanos.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing warms frostbitten fingers faster than Kharanos hearth smoke and Thunderbrew cheer!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and warmth to you across Dun Morogh's quiet snow, {pal}. May {spirits} keep every mountain hearth burning bright.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout mountain cheer echoing from Anvilmar right up to Ironforge's gates! Well struck, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Clink the Thunderbrew tankards in Kharanos and laugh till snow slides off every pine in Dun Morogh, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright embers dance above Kharanos' chimneys - fair mountain omens favor our trail across Dun Morogh.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - warm Thunderbrew stout and clean trails past Gol'Bolar Quarry beat freezing in a snowbank!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh by Kharanos' hearth - Dun Morogh blizzards hand out chill for free.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the snow-dusted rams outside Kharanos snorted along with that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright fellowship and warm every lantern glowing through Dun Morogh's snow!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Warm your hands by Kharanos' hearthfire, {pal}. Steady rest keeps your footing sure on Dun Morogh's ice.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Thaw your boots by Thunderbrew Distillery for a minute and we stomp back into the snow!", "CHEER" },
    },
    mystic = {
      { "say", "Still your breath amid Dun Morogh's hushed snowdrifts, {pal}. Quiet mountain air sharpens every thought.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - cozy pause inside Kharanos while we dry our cloaks and top off hot drinks.", "CHUCKLE" },
    },
    grim = {
      { "say", "Thaw out and patch your kit at Kharanos, {pal}. Frostmane scouts lurk once you step past the road.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Kharanos - pine snow outside, sizzling hearth inside, perfection!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently in the warm shelter of Kharanos, {pal}. May {spirits} restore weary bones against Dun Morogh's frost.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the snowy ridges of Dun Morogh! Push back the Frostmane trolls and keep Ironforge's mountain road clear!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through Dun Morogh's snowdrifts! Show every Frostmane troll and trogg at Gol'Bolar how {folk} brawl!", "ROAR" },
    },
    mystic = {
      { "say", "Strike crisp through the winter mist of Coldridge Valley! Shatter every hostile ambush across Dun Morogh!", "POINT" },
    },
    cunning = {
      { "say", "Watch the icy ledges around Brewnall and Gol'Bolar, drop the Frostmane casters first, and sweep the drifts clean!", "POINT" },
    },
    grim = {
      { "say", "Into Dun Morogh's snow. Clear the Frostmane camps and guard the climb toward Ironforge.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through Dun Morogh, {pal}! Snow flying, Thunderbrew courage running warm, and glory up the ridge!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} warming our resolve across Dun Morogh's peaks, march steady and guard these mountain valleys!", "SALUTE" },
    },
  },
})

-- ==================== 7. TELDRASSIL: DOLANAAR & SHADOWGLEN ==
add({
  key = "teldrassil_dolanaar",
  terms = {
    "dolanaar", "shadowglen", "aldrassil", "starbreeze",
    "ban'ethil", "banethil", "rut'theran", "ruttheran", "teldrassil",
  },
  zones = { "teldrassil" },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the ancient silver boughs of Teldrassil, {pal}. Calm vigil guards every path from Shadowglen to Dolanaar.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Glowing wisps bobbing through canopy twilight and towering silver trunks over Dolanaar - wondrous woods, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Moonwell light shimmers softly along Dolanaar's mossy boughs, {pal}. Every wisp in Teldrassil carries an ancient whisper.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Dolanaar, {pal}. Lovely twilight canopy, though mind the furbolg burrows around Ban'ethil Hollow!", "NOD" },
    },
    grim = {
      { "say", "Teldrassil's twilight hides sharp claws beneath quiet moss, {pal}. Watch the paths past Starbreeze and Ban'ethil.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always enchanting strolling into Dolanaar with wisps glowing through Teldrassil's purple twilight!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside Teldrassil's silver moonwells, {pal}. May {spirits} watch tenderly beneath Aldrassil's ancient boughs.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A graceful cheer rising through Dolanaar's towering canopy toward the stars above Teldrassil! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh bright enough to make every drifting wisp in Dolanaar spin in a happy circle, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Silver ripples answer across Teldrassil's moonwells - luminous fortune favors our steps through Dolanaar.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - catching a clean breeze down to Rut'theran Village with full packs feels marvelous!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh beneath Dolanaar's silver lamps - quiet canopy nights are rare treasures.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the ancient owls perched above Aldrassil hooted along with that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath Teldrassil's silver leaves and ripple peace across every moonwell!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside Dolanaar's glowing moonwell, {pal}. Stillness beneath Teldrassil's canopy restores steady resolve.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Rest under the giant purple boughs of Dolanaar for a moment and we bound right back out!", "CHEER" },
    },
    mystic = {
      { "say", "Let the cool twilight hush of Shadowglen quiet your mind, {pal}. Ancient roots hold endless patience.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe pause by Dolanaar's lanterns while we sort bags and plan the road toward Rut'theran.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up beside Dolanaar's moonwell, {pal}. Restless shadows stir again past Starbreeze.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Dolanaar - drifting wisps and canopy twilight beat noisy streets any day!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace beneath Teldrassil's timeless boughs, {pal}. May {spirits} bathe weary hands in moonwell calm.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand firm for Dolanaar and Teldrassil! Cleanse the corruption spreading from Ban'ethil Hollow and protect these groves!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through Teldrassil's twilight trails! Show every maddened furbolg and timberling how {folk} strike!", "ROAR" },
    },
    mystic = {
      { "say", "Purge the dark blight creeping beneath Aldrassil's roots! Let bright craft heal Ban'ethil Hollow!", "POINT" },
    },
    cunning = {
      { "say", "Move light across Teldrassil's mossy roots, clear the Ban'ethil dens clean, and bring back the spoils to Dolanaar!", "POINT" },
    },
    grim = {
      { "say", "Into Ban'ethil Hollow. Cut out the blight and keep Dolanaar's canopy paths clear.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through Teldrassil, {pal}! Wisps lighting our path and our crew ready to tame every shadowy grove!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} shining through Teldrassil's twilight canopy, heal these ancient boughs with steady courage!", "SALUTE" },
    },
  },
})

return HL
