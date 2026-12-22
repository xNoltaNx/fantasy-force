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
    "gallows' end", "gallows end",
  },
  zones = { "tirisfal glades", "tirisfal" },
  zoneFallback = true,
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
      { "say", "Steady your stance beneath Brill's watch-lanterns, {pal}. Calm discipline outlasts Tirisfal's long twilight.", "NOD" },
    },
    boisterous = {
      { "say", "No trouble, {pal}! Grab a quick mug inside Brill's Gallows' End and we head right back into the mist!", "NOD" },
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
    "brewnall", "gol'bolar", "golbolar",
  },
  zones = { "dun morogh" },
  zoneFallback = true,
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

-- ============================================================ BUILD 46 VOICES ==
-- Adds the 6 Build 46 RP voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across all 7 iconic starting homelands (216 unique hand-crafted lines).
local function addVoices(key, extra)
  local dst = SZ and SZ.LINES and SZ.LINES[key]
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

addVoices("durotar_senjin", {
  social = {
    explorer = {
      { "say", "What a coast, {pal}! Look at those Echo Isles reefs off Sen'jin Village - I already sketched three cove approaches!", "WAVE" },
      { "emote", "unrolls a salt-sprayed chart beside Sen'jin's palms. \"Tide tables, coral shoals, and a whole archipelago to map!\"", "WAVE" },
    },
    refined = {
      { "say", "Good day in Sen'jin Village, {pal}. Rustic thatchwork, certainly, though the ocean frontage is positively enviable.", "BOW" },
      { "emote", "brushes a stray grain of Sen'jin sand from a cuff with serene poise. \"Do mind the surf; salt ruins fine trim.\"", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Did you notice the Sen'jin drums match the exact splash cadence of Echo Isles crabs? Fascinating acoustics!", "WAVE" },
      { "emote", "holds a glowing seashell from Sen'jin's tidepool to an ear and grins. \"It hums in three-part harmony!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand vigilant upon Sen'jin's shore, {pal}! Zalazane's dark corruption across the Echo Isles cries out for cleansing!", "SALUTE" },
      { "emote", "fixes a blazing gaze across the strait toward the Echo Isles. \"No hexed tyrant shall claim Vol'jin's islands!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Sen'jin shore, {pal}. Keep your boots out of the coral and eyes on the Echo Isles channel - good seeing you here.", "NOD" },
      { "emote", "gives a weathered nod by a Darkspear dock post. \"Salt rots sloppy steel. Keep your kit dry and stay sharp.\"", "NOD" },
    },
    humble = {
      { "say", "What a blessing to walk Sen'jin's sunny shore beside such capable company, {pal}. These Darkspear palms feel so welcoming.", "BOW" },
      { "emote", "offers a gentle wave beneath Sen'jin's woven awnings. \"I am truly grateful to share this coastal trail with you.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Magnificent, {pal}! That triumph belongs straight in the Sen'jin expedition log - mark the Echo Isles map with gold ink!", "CHEER" },
      { "emote", "whoops joyfully along the tidal flats of Sen'jin Village. \"Best coastal milestone of the whole voyage!\"", "LAUGH" },
    },
    refined = {
      { "say", "Splendidly executed, {pal}. One rarely witnesses such effortless panache beside the rustic surf of Sen'jin Village.", "CHUCKLE" },
      { "emote", "offers a poised, approving smile toward the Echo Isles horizon. \"Simply sterling form, even in salt air.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That cheer just startled three shiny hermit crabs into synchronized dancing down Sen'jin's beach!", "LAUGH" },
      { "emote", "giggles wildly while tossing a striped Echo Isles pebble skyward. \"Lucky tides and peculiar miracles!\"", "CHEER" },
    },
    zealous = {
      { "say", "Rejoice upon Sen'jin's shore, {pal}! Every righteous victory sends tremors straight through Zalazane's dark coves!", "CHEER" },
      { "emote", "raises a triumphant fist toward the Echo Isles surf. \"Let the drums thunder our glorious triumph!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid work on Sen'jin's sands, {pal}. You lot actually make patrolling the Echo Isles look easy.", "CHUCKLE" },
      { "emote", "cracks a gruff, proud grin beside a weathered Darkspear beacon. \"Not half bad. Grab yourself a cold drink later.\"", "NOD" },
    },
    humble = {
      { "say", "How wonderful to celebrate together on Sen'jin's bright shore, {pal}! All the credit belongs to your fine skill.", "CHEER" },
      { "emote", "smiles warmly beneath the swaying palms of Sen'jin Village. \"Every small joy tastes sweeter beside friends like you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Perfect moment for a field pause in Sen'jin Village, {pal}! Catch your breath while I ink these Echo Isles soundings.", "NOD" },
      { "emote", "jots neat margin notes beneath a Sen'jin palm. \"Every great shore survey needs a calm breather between crossings.\"", "NOD" },
    },
    refined = {
      { "say", "Do take a composed pause here in Sen'jin, {pal}. Haste is dreadfully unbecoming when the tide sets its own pace.", "NOD" },
      { "emote", "smooths a travel mantle in the palm shade of Sen'jin Village. \"A brief restorative interlude suits us admirably.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Sen'jin, {pal}! I am testing whether salt spray makes Echo Isles driftwood float two inches higher!", "CHUCKLE" },
      { "emote", "balances three smooth Sen'jin pebbles in a neat spiral. \"Rest easy - science never rushes a snack break!\"", "NOD" },
    },
    zealous = {
      { "say", "Regain your vigor upon Sen'jin's sands, {pal}. Even righteous crusaders steel their resolve before crossing to the Isles.", "NOD" },
      { "emote", "pauses firmly beside the coastal surf of Sen'jin Village. \"Drink deep and ready your heart for the reckoning.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Sit down, dump the sand from your boots, and drink up at Sen'jin, {pal}. I will watch the Echo Isles waterline.", "NOD" },
      { "emote", "leans against a Darkspear timber with a steady grunt. \"Take your breather. Nobody marches well on empty canteens.\"", "NOD" },
    },
    humble = {
      { "say", "Please take all the rest you need beneath Sen'jin's palms, {pal}. You have worked so hard along this shore.", "BOW" },
      { "emote", "offers a gentle, reassuring nod beside the calm cove of Sen'jin. \"No hurry at all - we are in good hands.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Expedition across the Echo Isles reefs - follow my lead from Sen'jin and chart every cove Zalazane tries to hide!", "POINT" },
      { "emote", "points a brass compass straight toward the Echo Isles palms. \"High tide, clear bearings, bold advance!\"", "CHEER" },
    },
    refined = {
      { "say", "Do let us restore proper order to the Echo Isles, {pal}. Zalazane's little island tantrum has gone on far too long.", "POINT" },
      { "emote", "draws a crisp stance at the edge of Sen'jin's surf. \"Swift, tidy work, if you please - spare the boots.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge the Echo Isles! I have a wild hypothesis about what happens when we bonk Zalazane's totems in reverse order!", "CHEER" },
      { "emote", "bounds eagerly into the Sen'jin shallows with wide glee. \"Hexes, tigers, coastal acoustics - test everything!\"", "POINT" },
    },
    zealous = {
      { "say", "Purge every foul hex from the Echo Isles! Strike with blazing conviction until Sen'jin's waters run pure once more!", "ROAR" },
      { "emote", "lifts steel high beneath the burning sun over Sen'jin Village. \"Judgment crosses this channel right now!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Wading out from Sen'jin - watch the reefs, drop the hexers first, and keep tight across the Echo Isles.", "ROAR" },
      { "emote", "jerks a chin toward the Echo Isles breakers. \"Check your footing, guard your flank, move out.\"", "NOD" },
    },
    humble = {
      { "say", "I will gladly do my small part beside you across the Echo Isles, {pal} - together we can bring peace back to Sen'jin!", "SALUTE" },
      { "emote", "steps forward quietly from Sen'jin's beach with steady heart. \"Lead the way; I have your back every step.\"", "NOD" },
    },
  },
})

addVoices("durotar_main", {
  social = {
    explorer = {
      { "say", "Look at those iron-red strata along Durotar's cliffs, {pal}! From Razor Hill to Thunder Ridge, every gorge begs to be mapped!", "WAVE" },
      { "emote", "points excitedly toward the canyon rim above the Valley of Trials. \"Wait till you see the ridge trail I found!\"", "WAVE" },
    },
    refined = {
      { "say", "Charmed to meet you in Durotar, {pal}. The crimson landscape is strikingly dramatic, if rather aggressive with its dust.", "BOW" },
      { "emote", "inclines the head with crisp dignity outside Razor Hill. \"A brisk walk to Orgrimmar, provided one spares the satin.\"", "BOW" },
    },
    eccentric = {
      { "say", "Greetings in Durotar, {pal}! Have you ever tapped two red canyon pebbles near Skull Rock? They spark violet if you hum!", "WAVE" },
      { "emote", "squints delightedly at a spiky Durotar cactus near Razor Hill. \"Nature invented armor and fruit on the same stalk!\"", "WAVE" },
    },
    zealous = {
      { "say", "Well met upon Durotar's proving sands, {pal}! Let every step from the Valley of Trials burn with unbroken devotion!", "SALUTE" },
      { "emote", "salutes fiercely beneath the blazing canyon sky of Durotar. \"Here the weak falter and the faithful forge iron will!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Durotar road, {pal}. Keep your canteen full between Razor Hill and Tiragarde Keep - glad to see a steady face out here.", "NOD" },
      { "emote", "gives a terse, seasoned nod beside a spiked Durotar signpost. \"Watch the ravine rims and check your straps.\"", "NOD" },
    },
    humble = {
      { "say", "It is an honor to walk Durotar's storied red road beside you, {pal}. So many great heroes took their first steps right here.", "BOW" },
      { "emote", "waves kindly along the warm canyon trail near Razor Hill. \"Thank you for letting me travel in such fine company.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Brilliant work across Durotar, {pal}! Wait till I ink that feat right beside Thunder Ridge on our expedition map!", "CHEER" },
      { "emote", "pumps a fist under the bright red arches near Razor Hill. \"Now that is how trailblazers cross a canyon!\"", "LAUGH" },
    },
    refined = {
      { "say", "Bravo, {pal}. Truly a triumph worthy of a fine toast - even if Razor Hill only stocks spiced cactus cider.", "CHUCKLE" },
      { "emote", "gives a crisp, appreciative chuckle along Durotar's red road. \"Remarkable poise under a blistering sun.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Haha, {pal}! That echo bounced off Drygulch Ravine four whole times and startled a perfectly innocent scorpid!", "LAUGH" },
      { "emote", "claps eagerly in a puff of red Durotar clay. \"What glorious canyon acoustics - do it again!\"", "CHEER" },
    },
    zealous = {
      { "say", "Glory rings across Durotar's crimson cliffs, {pal}! Let every foe hiding in Skull Rock hear our unyielding triumph!", "CHEER" },
      { "emote", "lifts a fist toward Orgrimmar's distant spires. \"Thus do the resolute conquer every proving ground!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Heh - sharp work out here in Durotar, {pal}. Been marching this red dirt for years and that still impressed me.", "CHUCKLE" },
      { "emote", "gives a dry, approving nod beside Razor Hill's tower. \"Clean job. You have got grit in your boots.\"", "NOD" },
    },
    humble = {
      { "say", "What a joyful moment along Durotar's road, {pal}! Watching you work makes every mile in this heat feel effortless.", "CHEER" },
      { "emote", "smiles warmly against the sunlit cliffs near Razor Hill. \"I am lucky just to cheer from beside you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart stop in Razor Hill's shade, {pal}! Catch your wind while I update our Durotar ridge bearings and water marks.", "NOD" },
      { "emote", "checks a dusty compass beside a red canyon boulder. \"Every long trek through Durotar runs smoother with calm stops.\"", "NOD" },
    },
    refined = {
      { "say", "By all means, pause in the shade of Razor Hill, {pal}. Only amateurs march themselves ragged in midday desert heat.", "NOD" },
      { "emote", "takes a measured breath beside a Durotar waystone. \"Composed pacing separates travelers from mere stragglers.\"", "BOW" },
    },
    eccentric = {
      { "say", "Rest easy by Razor Hill, {pal}! I am timing how fast a drop of water evaporates off this warm Durotar sandstone!", "CHUCKLE" },
      { "emote", "fans a pocket notebook enthusiastically in the canyon shade. \"Pause and hydrate - my wild charts can wait!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your breath beneath Durotar's unforgiving sky, {pal}. Discipline in rest sharpens the blade for battle.", "NOD" },
      { "emote", "stands firm beside a Razor Hill banner. \"Drink, mend, and rise twice as fierce for the march ahead.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Water first, boots off the sun-baked rock, {pal}. I will keep an eye on the Durotar canyon rim while you breathe.", "NOD" },
      { "emote", "checks the ridge line above Razor Hill with a low grunt. \"Take five. Smart soldiers never skip a drink.\"", "NOD" },
    },
    humble = {
      { "say", "Please rest comfortably here in Razor Hill's shade, {pal}. You have carried us far across Durotar's heat today.", "BOW" },
      { "emote", "offers a quiet, grateful smile along the red canyon road. \"Take all the time you need; we are in no rush.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Trail leads straight into Skull Rock and across Drygulch Ravine! Follow me, {pal} - let us clear every ridge in Durotar!", "POINT" },
      { "emote", "points briskly up the crimson canyon wall of Durotar. \"High ground first, bold stride, zero hesitation!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us politely escort the Tiragarde interlopers and Skull Rock cultists right off Durotar's soil, shall we?", "POINT" },
      { "emote", "squares the shoulders crisply along Razor Hill's road. \"A tidy sweep across the canyon, and mind the dust.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Onward across Durotar! Let us test whether Skull Rock's cultists bounce higher than Thunder Ridge's thunder lizards!", "CHEER" },
      { "emote", "darts eagerly down the red trail past Razor Hill. \"Field research at full gallop - watch the sparks fly!\"", "POINT" },
    },
    zealous = {
      { "say", "Burn away the dark cult festering inside Skull Rock! March across Durotar with righteous fury and claim the road!", "ROAR" },
      { "emote", "raises steel blazing bright beneath Durotar's harsh sun. \"No shadow survives on this sacred proving ground!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Move out along Durotar's canyon wall - watch the ridge ambushers, hit Skull Rock hard, and keep your spacing.", "ROAR" },
      { "emote", "checks the straps and nods down the red dust road. \"Eyes on the high rocks. Clear them clean.\"", "NOD" },
    },
    humble = {
      { "say", "Stay close and we will keep Durotar's road safe together, {pal}! I am proud to fight beside you from Razor Hill onward.", "SALUTE" },
      { "emote", "steps forward quietly along the red canyon trail. \"Point the way; I will give everything I have.\"", "NOD" },
    },
  },
})

addVoices("tirisfal_brill", {
  social = {
    explorer = {
      { "say", "Look at this twilight mist curling between Deathknell and Brill, {pal}! I already mapped three old Agamand Mill cellar lanes!", "WAVE" },
    },
    refined = {
      { "say", "Good evening in Brill, {pal}. Tirisfal's damp fog is terribly unkind to velvet, yet the gothic stonework has a certain charm.", "BOW" },
    },
    eccentric = {
      { "say", "Hello in Tirisfal, {pal}! Have you counted how many pale moths orbit Brill's green lanterns? Exactly eleven per lamp!", "WAVE" },
    },
    zealous = {
      { "say", "Hold steadfast through Tirisfal's fog, {pal}! Every hollow bell from Deathknell calls us to crush Scarlet arrogance!", "SALUTE" },
    },
    grizzled = {
      { "say", "Brill road, {pal}. Keep your lantern dry and watch the fence past Solliden Farmstead - glad to have you watching my back.", "NOD" },
    },
    humble = {
      { "say", "What a comfort to walk Tirisfal's misty road beside a friend as steady as you, {pal}. Brill's lanterns look warmer already.", "BOW" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Capital work across Tirisfal Glades, {pal}! Even Agamand Mills' old weathervanes spun around for that victory!", "CHEER" },
    },
    refined = {
      { "say", "Exquisite form, {pal}. A triumph bright enough to make even Brill's grim stone gables look positively festive.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hee-hee, {pal}! That laugh made the fog around Brill swirl counterclockwise - textbook atmospheric whimsy!", "LAUGH" },
    },
    zealous = {
      { "say", "Triumph rings past Deathknell and across all Tirisfal, {pal}! Let every lurking enemy tremble in the mist!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - nice work out here by Brill, {pal}. Not often Tirisfal gives an old hand something worth grinning over.", "CHUCKLE" },
    },
    humble = {
      { "say", "Seeing you shine through Tirisfal's gloom warms my whole heart, {pal}! Truly marvelous work beside Brill.", "CHEER" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause under Brill's lanterns, {pal}! Catch your breath while I dry out my Tirisfal footpath sketches.", "NOD" },
    },
    refined = {
      { "say", "Do pause a dignified moment in Brill, {pal}. Even the briskest campaign through Tirisfal merits dry boots and calm nerves.", "NOD" },
    },
    eccentric = {
      { "say", "Take a breather in Brill, {pal}! I am collecting glowing Tirisfal moss spores in a jar - completely harmless, mostly!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather your fire beneath Brill's watch-lights, {pal}. Calm steel strikes twice as clean when we re-enter the mist.", "NOD" },
    },
    grizzled = {
      { "say", "Rest up inside Brill's gate, {pal}. Dry your gear and catch your wind before we head back into Tirisfal's woods.", "NOD" },
    },
    humble = {
      { "say", "Please rest gently here in Brill, {pal}. You have guided us safely through Tirisfal's shadows and earned every quiet moment.", "BOW" },
    },
  },
  battle = {
    explorer = {
      { "say", "Bearings locked on Agamand Mills and Solliden Farmstead! Follow my lantern through Tirisfal's mist, {pal}!", "POINT" },
    },
    refined = {
      { "say", "Let us clear these uncouth Scarlet trespassers from Tirisfal's lanes with brisk, immaculate efficiency.", "POINT" },
    },
    eccentric = {
      { "say", "Into Tirisfal's fog! Let us find out whether Agamand ghosts prefer frost, fire, or a loud surprise from behind!", "CHEER" },
    },
    zealous = {
      { "say", "Drive every foe from Agamand Mills and Tirisfal's roads! Strike with relentless fervor beneath Brill's twilight sky!", "ROAR" },
    },
    grizzled = {
      { "say", "Out past Brill's gate - watch the mist line, check the hedges by Solliden, and drop hostiles fast.", "ROAR" },
    },
    humble = {
      { "say", "Walk with me into Tirisfal's mist, {pal} - together we can keep Brill's roads safe for every weary traveler.", "SALUTE" },
    },
  },
})

addVoices("mulgore_bloodhoof", {
  social = {
    explorer = {
      { "say", "Look at that sweep from Red Cloud Mesa to Bloodhoof Village, {pal}! Best sightlines in all Kalimdor for charting trails!", "WAVE" },
    },
    refined = {
      { "say", "A lovely day across Mulgore, {pal}. Such spacious golden hills - positively refreshing after cramped stone corridors.", "BOW" },
    },
    eccentric = {
      { "say", "Well met in Mulgore, {pal}! Did you know Bloodhoof's totems whistle a perfect fifth whenever wind blows off Red Cloud Mesa?", "WAVE" },
    },
    zealous = {
      { "say", "Stand proud on Mulgore's sacred soil, {pal}! Let no greedy interloper scar the golden plains beneath Thunder Bluff!", "SALUTE" },
    },
    grizzled = {
      { "say", "Bloodhoof Village, {pal}. Wide grass makes spotting Venture Co. scouts easy - good to have a reliable partner out here.", "NOD" },
    },
    humble = {
      { "say", "How peaceful it feels to walk Mulgore's golden hills beside you, {pal}. Bloodhoof Village always reminds me to stay grateful.", "BOW" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Huzzah across Mulgore, {pal}! That feat deserves a bold star right between Camp Narache and Bloodhoof Village!", "CHEER" },
    },
    refined = {
      { "say", "Splendidly done, {pal}. Truly a performance worthy of the grand horizons stretching above Bloodhoof Village.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hahaha, {pal}! Three prairie dogs near Bloodhoof just stood upright and applauded in perfect rhythm!", "LAUGH" },
    },
    zealous = {
      { "say", "Raise a triumphant cry from Bloodhoof Village to Thunder Bluff's mesas, {pal}! Righteous resolve always prevails!", "CHEER" },
    },
    grizzled = {
      { "say", "Heh - clean work across Mulgore's grass, {pal}. You handle yourself like a seasoned trail hand.", "CHUCKLE" },
    },
    humble = {
      { "say", "What a bright joy to celebrate under Mulgore's wide sky with you, {pal}! Your skill leaves me in awe.", "CHEER" },
    },
  },
  ease = {
    explorer = {
      { "say", "Ideal camp-stop by Bloodhoof's lake, {pal}! Catch your breath while I sketch the ridge paths around Red Cloud Mesa.", "NOD" },
    },
    refined = {
      { "say", "Do indulge in a serene pause beside Bloodhoof Village, {pal}. Mulgore's golden calm was practically tailored for composure.", "NOD" },
    },
    eccentric = {
      { "say", "Rest easy in Mulgore, {pal}! I am comparing four shades of golden grass beside Camp Narache - riveting botanical work!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Renew your strength beside Bloodhoof's banners, {pal}. Calm hearts strike truest when defending sacred ground.", "NOD" },
    },
    grizzled = {
      { "say", "Take five by Bloodhoof's water, {pal}. I will watch the Palemane ridge while you mend up and drink.", "NOD" },
    },
    humble = {
      { "say", "Please rest comfortably here by Bloodhoof Village, {pal}. Mulgore's gentle breeze is yours to enjoy as long as you wish.", "BOW" },
    },
  },
  battle = {
    explorer = {
      { "say", "Trail's hot toward Palemane Rock and Boulder'gor! Follow my lead across Mulgore's hills and clear every ridge!", "POINT" },
    },
    refined = {
      { "say", "Let us briskly remind the Palemane gnolls and Venture Co. ruffians of proper etiquette on Mulgore's plains.", "POINT" },
    },
    eccentric = {
      { "say", "Charge across Mulgore! Let us see how fast Venture Co. boots scatter when real brilliance hits Palemane Rock!", "CHEER" },
    },
    zealous = {
      { "say", "Purge every raider defiling Mulgore's sacred meadows! Strike like thunder from Red Cloud Mesa to Bloodhoof!", "ROAR" },
    },
    grizzled = {
      { "say", "Move out toward Palemane Rock - use the high grass, flank tight, and sweep Mulgore's ridges clean.", "ROAR" },
    },
    humble = {
      { "say", "Let us defend Mulgore's gentle plains together, {pal}! I will stand right beside you from Bloodhoof onward.", "SALUTE" },
    },
  },
})

addVoices("elwynn_goldshire", {
  social = {
    explorer = {
      { "say", "What a classic trail hub Goldshire is, {pal}! From Northshire Abbey to Crystal Lake, every Elwynn path has stories!", "WAVE" },
    },
    refined = {
      { "say", "Charmed to meet you in Goldshire, {pal}. Elwynn's sunlit oaks possess timeless taste, even if Lion's Pride grows rowdy.", "BOW" },
    },
    eccentric = {
      { "say", "Hello in Elwynn Forest, {pal}! I have a marvelous theory that Fargodeep kobold wax holds twice the luminescence of tallow!", "WAVE" },
    },
    zealous = {
      { "say", "Stay resolute beneath Elwynn's golden canopy, {pal}! Neither Defias brigands nor mine vermin shall stain Stormwind's road!", "SALUTE" },
    },
    grizzled = {
      { "say", "Goldshire crossroads, {pal}. Looks peaceful under these oaks, yet Defias scouts love the side trails - glad you are here.", "NOD" },
    },
    humble = {
      { "say", "What a lovely day to stroll past Goldshire's golden oaks with a friend like you, {pal}. Elwynn feels like a warm storybook.", "BOW" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Splendid milestone in Elwynn Forest, {pal}! Mark Crystal Lake and Goldshire down as a grand expedition highlight!", "CHEER" },
    },
    refined = {
      { "say", "Hear, hear, {pal}! Truly worthy of the finest vintage tucked behind Lion's Pride Inn's modest counter.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Wahoo, {pal}! That cheer just shook three shiny acorns straight into my pocket right outside Goldshire!", "LAUGH" },
    },
    zealous = {
      { "say", "Let victory echo from Northshire's bells across all of Elwynn Forest, {pal}! No outlaw can stand before true resolve!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - good work out here by Goldshire, {pal}. Clean execution beats loud boasting every day of the week.", "CHUCKLE" },
    },
    humble = {
      { "say", "How heartwarming to share a laugh beneath Elwynn's bright canopy with you, {pal}! You make every task look graceful.", "CHEER" },
    },
  },
  ease = {
    explorer = {
      { "say", "Great spot for a breather beside Crystal Lake, {pal}! Rest up while I ink the Eastvale Logging Camp trail markers.", "NOD" },
    },
    refined = {
      { "say", "Do pause a serene moment near Goldshire, {pal}. One should always approach Stormwind's grand gates properly composed.", "NOD" },
    },
    eccentric = {
      { "say", "Take five under Elwynn's oaks, {pal}! I am cataloging seven different kinds of shiny pebbles along Crystal Lake's bank!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Restore your strength along Goldshire's road, {pal}. Even steadfast guardians pause to sharpen blade and spirit.", "NOD" },
    },
    grizzled = {
      { "say", "Grab a bench near Goldshire and mend your gear, {pal}. I will keep an eye down the tree line toward Fargodeep.", "NOD" },
    },
    humble = {
      { "say", "Please take a peaceful rest beside Goldshire's oaks, {pal}. You have been so steady and kind along Elwynn's road.", "BOW" },
    },
  },
  battle = {
    explorer = {
      { "say", "Onward past Eastvale and into Fargodeep Mine! Follow my bearings through Elwynn's woods and clear every trail!", "POINT" },
    },
    refined = {
      { "say", "Let us briskly tidy up those ill-mannered Defias brigands and candle-hoarding kobolds along Goldshire's lanes.", "POINT" },
    },
    eccentric = {
      { "say", "Charge into Elwynn's brush! Time to test whether Fargodeep kobolds drop their candles faster when startled in stereo!", "CHEER" },
    },
    zealous = {
      { "say", "Cleanse Elwynn's woods of every Defias traitor and gnoll pack! Advance from Goldshire with blazing justice!", "ROAR" },
    },
    grizzled = {
      { "say", "Out past Goldshire's fence - check the treeline, clear Fargodeep clean, and leave no bandit behind us.", "ROAR" },
    },
    humble = {
      { "say", "I will stand right beside you along Elwynn's forest paths, {pal} - together we will keep Goldshire's travelers safe!", "SALUTE" },
    },
  },
})

addVoices("dunmorogh_kharanos", {
  social = {
    explorer = {
      { "say", "Crisp mountain air in Dun Morogh, {pal}! From Coldridge Valley to Kharanos, every snowy pass begs for a fresh map!", "WAVE" },
    },
    refined = {
      { "say", "Good day in Kharanos, {pal}. Brisk alpine weather, certainly, though Ironforge's stonework up the ridge is immaculate.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Did you know snowflakes near Thunderbrew Distillery crystallize in tiny barrel hexagons? I checked twice!", "WAVE" },
    },
    zealous = {
      { "say", "Stand unyielding in Dun Morogh's frost, {pal}! Let blazing conviction thaw every shadow between Anvilmar and Kharanos!", "SALUTE" },
    },
    grizzled = {
      { "say", "Kharanos road, {pal}. Keep your laces tight on this Dun Morogh ice and watch for Frostmane scouts - good seeing you.", "NOD" },
    },
    humble = {
      { "say", "How cozy it feels to meet a trusted companion amid Dun Morogh's snow, {pal}. Kharanos' warm smoke welcomes us both.", "BOW" },
    },
  },
  cheer = {
    explorer = {
      { "say", "First-rate work across Dun Morogh, {pal}! Even the peaks above Coldridge Valley echoed that grand milestone!", "CHEER" },
    },
    refined = {
      { "say", "Capital show, {pal}. One could almost forget the frostbite - almost - after such an admirably crisp success in Kharanos.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-hoo, {pal}! That cheer just rattled icicles off Kharanos' eaves in a delightful xylophone scale!", "LAUGH" },
    },
    zealous = {
      { "say", "Victory blazes warm across Dun Morogh's frozen valleys, {pal}! Let every Frostmane raider hear our triumph!", "CHEER" },
    },
    grizzled = {
      { "say", "Heh - sturdy work in Dun Morogh's drifts, {pal}. Earned yourself a hot mug by Thunderbrew's stove.", "CHUCKLE" },
    },
    humble = {
      { "say", "Sharing such bright cheer beside Kharanos' snowy pines warms me straight through, {pal}! Well done indeed.", "CHEER" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart warming stop at Kharanos, {pal}! Thaw your boots while I update our Dun Morogh elevation marks toward Ironforge.", "NOD" },
    },
    refined = {
      { "say", "Do pause gracefully by Kharanos' hearth, {pal}. Shivering in the snowdrifts is terribly poor form when warmth awaits.", "NOD" },
    },
    eccentric = {
      { "say", "Take a cozy breather in Kharanos, {pal}! I am measuring whether Gol'Bolar snow melts faster near dwarf boots!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Warm your hands and steady your resolve at Kharanos, {pal}. True fire never gutters in Dun Morogh's winter wind.", "NOD" },
    },
    grizzled = {
      { "say", "Step inside Kharanos' lee and thaw your fingers, {pal}. Frostbite ruins good grip faster than any trogg.", "NOD" },
    },
    humble = {
      { "say", "Please warm up comfortably here in Kharanos, {pal}. You have braved Dun Morogh's chill so steadily for us.", "BOW" },
    },
  },
  battle = {
    explorer = {
      { "say", "Crunch through the snow toward Gol'Bolar Quarry and Brewnall! Follow my tracks across Dun Morogh's ridges!", "POINT" },
    },
    refined = {
      { "say", "Let us briskly put those unruly Frostmane trolls and Gol'Bolar troggs back in their proper place, {pal}.", "POINT" },
    },
    eccentric = {
      { "say", "Charge into Dun Morogh's snowdrifts! Let us test how far a trogg slides on fresh Coldridge ice!", "CHEER" },
    },
    zealous = {
      { "say", "Drive every Frostmane marauder from Dun Morogh's valleys! Forge righteous victory through ice and snow!", "ROAR" },
    },
    grizzled = {
      { "say", "Up the ridge out of Kharanos - watch the ice patches, hit the Frostmane flank, and keep Ironforge's road clear.", "ROAR" },
    },
    humble = {
      { "say", "Stay beside me in Dun Morogh's snow, {pal} - together we will guard Kharanos and every mountain trail!", "SALUTE" },
    },
  },
})

addVoices("teldrassil_dolanaar", {
  social = {
    explorer = {
      { "say", "What a towering canopy over Dolanaar, {pal}! Mapping roots from Shadowglen to Rut'theran feels like exploring a sky-world!", "WAVE" },
    },
    refined = {
      { "say", "A serene greeting in Dolanaar, {pal}. Teldrassil's silver twilight and moonwell symmetry display truly exquisite taste.", "BOW" },
    },
    eccentric = {
      { "say", "Well met beneath Aldrassil's boughs, {pal}! I swear a Teldrassil wisp just hummed back when I tapped my compass!", "WAVE" },
    },
    zealous = {
      { "say", "Stand watchful under Teldrassil's boughs, {pal}! The creeping blight in Ban'ethil Hollow must be purged without mercy!", "SALUTE" },
    },
    grizzled = {
      { "say", "Dolanaar road, {pal}. Soft moss hides noisy twigs and furbolg dens near Ban'ethil - glad to have sharp eyes beside me.", "NOD" },
    },
    humble = {
      { "say", "What quiet grace to walk beneath Teldrassil's silver leaves beside you, {pal}. Dolanaar's moonwells feel truly blessed.", "BOW" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Marvelous feat beneath Teldrassil's boughs, {pal}! I am bookmarking Dolanaar as our finest canopy expedition yet!", "CHEER" },
    },
    refined = {
      { "say", "Gracefully done, {pal}. Such effortless elegance fits Dolanaar's silver boughs like moonlight on fine crystal.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Haha, {pal}! Two luminous wisps above Dolanaar just spun into a figure-eight in honor of your brilliance!", "LAUGH" },
    },
    zealous = {
      { "say", "Let righteous gladness ring from Shadowglen to Dolanaar, {pal}! Darkness cannot endure beneath these boughs!", "CHEER" },
    },
    grizzled = {
      { "say", "Heh - tidy work along Teldrassil's trails, {pal}. Even these quiet groves respect someone who gets things done.", "CHUCKLE" },
    },
    humble = {
      { "say", "Celebrating beneath Dolanaar's glowing canopy beside you feels like pure magic, {pal}! Thank you for shining so brightly.", "CHEER" },
    },
  },
  ease = {
    explorer = {
      { "say", "Peaceful field stop by Dolanaar's moonwell, {pal}! Catch your breath while I chart the shortcuts down to Starbreeze.", "NOD" },
    },
    refined = {
      { "say", "Do pause calmly beside Dolanaar's moonwell, {pal}. Even hurried journeys deserve a poised moment under silver leaves.", "NOD" },
    },
    eccentric = {
      { "say", "Rest easy in Dolanaar, {pal}! I am sketching the exact glow radius of Shadowglen mushrooms - purely for science!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Draw steady breath beneath Aldrassil's boughs, {pal}. Quiet devotion fortifies the heart before we cleanse the hollows.", "NOD" },
    },
    grizzled = {
      { "say", "Take five by Dolanaar's lanterns, {pal}. Check your boots and bandages before we head back toward Ban'ethil.", "NOD" },
    },
    humble = {
      { "say", "Please rest softly beside Dolanaar's moonwell, {pal}. You have carried us so gently along Teldrassil's winding paths.", "BOW" },
    },
  },
  battle = {
    explorer = {
      { "say", "Trail leads straight into Ban'ethil Hollow and past Starbreeze! Follow my bearings under Teldrassil's roots!", "POINT" },
    },
    refined = {
      { "say", "Let us restore serene order to Ban'ethil Hollow, {pal}. Unruly corruption has no business spoiling Teldrassil's canopy.", "POINT" },
    },
    eccentric = {
      { "say", "Onward into Ban'ethil Hollow! Let us see what glowing curiosities pop loose when we untangle these corrupted roots!", "CHEER" },
    },
    zealous = {
      { "say", "Purge every shred of blight from Ban'ethil Hollow! March beneath Teldrassil's boughs with blazing resolve!", "ROAR" },
    },
    grizzled = {
      { "say", "Into Ban'ethil's roots - watch the side tunnels, drop the corrupted shamans first, and clear Dolanaar's paths.", "ROAR" },
    },
    humble = {
      { "say", "Let us heal Teldrassil's shadowed groves together, {pal}! I will stand faithfully beside you through Ban'ethil Hollow.", "SALUTE" },
    },
  },
})

return HL
