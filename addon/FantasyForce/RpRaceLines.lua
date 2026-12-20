-- FantasyForce RP lines, race flair: lines only one race says, in each voice, mixed into a situation's own lines. Plain
-- Lua 5.1 data; RpVoices.lua (V.build) adds them to a character's set when it's made. Empty until the writers fill it.
--
-- RL.RACE_LINES[scope][key][RACE][voice] = { line, ... }
--   scope  "SHARED" for the shared situations (RpVoiceLines.lua: hello bye thanks yw sorry laugh yes no group fight victory grats death
--          welcome recruit taunt), or a class's token ("MAGE", "WARLOCK" ...) for that class's own situations (RpClasses.lua).
--   key    the situation's key, or a fly-out button's key (flat, as C.LINES has them: "orgrimmar", not "portal.orgrimmar").
--   RACE   the race, as UnitRace's file token: "Troll", "Orc", "Tauren", "Scourge" (Forsaken), "Skyborne". A key matches
--          the race's file token or its name, case, spaces and punctuation aside, so "Skyborne" works whatever
--          Forever's own token for it is, and "Undead" or "Forsaken" work as "Scourge" does. Any other race ("Human",
--          "NightElf") may have lines too: they're picked by the character's own race.
--   voice  a voice of RpVoices.VOICES (honorable boisterous mystic cunning grim jovial spiritual). A voice missing
--          has no race lines there (never another voice's).
--   Which race: the one picked in the voice wizard (the character's RP profile; their own unless they changed it).
--
-- A line: { "say" or "emote", text, anim }, the shapes C.LINES uses (RpClasses.lua's note has them all):
--   - "say" is speech; "emote" an action ("touches a tusk."); an emote ending in one quoted part is action and speech
--     ("touches a tusk. \"The loa see you, {pal}.\""): the action goes as /e, the speech as /say (a chat bubble).
--   - Plain words, never dialect: the race's accent adds its own once. Tokens take the race's words ({spirits} {home}
--     {folk} {race} {pal} {warcry} {farewell} {feature} {land} {tongue}, a capital at a sentence's start).
--   - %t is your target's name: with a player targeted, lines holding it come first; with none, never.
--   - anim: optional, one of RpLines.ANIMS, upper case.
--
-- Mixing: a race's lines join the situation's shuffle bag as ordinary lines: each comes once a round, with the voice's
-- own. Write about 3 per situation per voice: beside its 8 to 10, race flair comes about one press in four, often but
-- never every time.
--
-- Example:
--   RL.RACE_LINES.SHARED.hello = {
--     Troll = { jovial = { { "emote", "touches a tusk in greeting. \"The loa are smiling on us, {pal}.\"", "WAVE" } } },
--   }
--   RL.RACE_LINES.MAGE.orgrimmar = { Orc = { grim = { { "say", "Orgrimmar. Home, and the Warchief's walls." } } } }

local _, ns = ...
local RL = { RACE_LINES = { SHARED = {} } }
if type(ns) == "table" then ns.RpRaceLines = RL end

-- ----------------------------------------------------------------- lines --
-- (written by the class-sets builder's race-build.mjs from each race's drafts)

-- ---------------------------------------------------------------- Shared --
RL.RACE_LINES.SHARED.hello = {
  Troll = {
    honorable = {
      { "emote", "touches two fingers to a tusk, then to the heart, in the old Darkspear greeting. \"The Darkspear welcome you with open hands, {pal}.\"", "BOW" },
      { "emote", "inclines the head to %t and rests a hand on the carved juju at the belt. \"The loa said a friend was on the road. I see they spoke true.\"" },
      { "say", "Well met. Sen'jin taught us that every stranger is a fire we have not yet sat beside.", "NOD" },
    },
    boisterous = {
      { "emote", "pounds both fists on the chest like a war drum, tusks gleaming. \"The Darkspear are HERE! Somebody tell the loa to pull up a stump!\"", "ROAR" },
      { "emote", "throws an arm around %t and lifts them clean off the ground. \"Look who it is! Sen'jin Village never had a welcome this loud!\"" },
      { "say", "Greetings from the Echo Isles, finest beaches a troll ever fought a witch doctor for!", "LAUGH" },
    },
    mystic = {
      { "emote", "tilts the masked head, listening to something only the loa can hear. \"Ah. The spirits whispered your name before you arrived.\"" },
      { "emote", "shakes a rattle of knucklebones at %t, then grins slowly. \"The bones say you are welcome. The bones are rarely wrong.\"" },
      { "say", "Peace, {pal}. The smoke over the Echo Isles drifted your way this morning, so I followed it." },
    },
    cunning = {
      { "emote", "flicks a knucklebone into the air, catches it and smiles slowly. \"Greetings, {pal}. Bwonsamdi says everyone owes something. Let us see what you owe me.\"", "CHUCKLE" },
      { "say", "Sen'jin Village taught me that every stranger carries a story, and every story has a price." },
      { "emote", "leans toward %t, tusks half hidden in a sly grin, and taps the side of the nose. \"You and I will do well together, {pal}. I can feel it in the juju.\"" },
    },
    grim = {
      { "emote", "gives a single slow nod, eyes steady beneath the heavy brow. \"Darkspear. Still breathing. Good.\"" },
      { "say", "The loa are quiet today. That is either good or very bad.", "NOD" },
      { "emote", "lifts two fingers from a tusk toward %t. \"Greetings. Keep your back to a wall.\"" },
    },
    jovial = {
      { "emote", "breaks into a grin wide enough to show every tusk and waves a long arm. \"Greetings, {pal}! It is good to see a friendly face on a road full of scorpids!\"", "WAVE" },
      { "say", "Come, sit by the fire! The Echo Isles had the best fish, and I will tell you all about it, I swear!", "CHEER" },
      { "emote", "drapes a long arm over the shoulders of %t, laughing. \"Look at you! Sen'jin would have shared the last fruit on the Echo Isles with you, {pal}.\"" },
    },
    spiritual = {
      { "emote", "presses a hand to the juju at the belt, then lifts it high. \"Praise the loa, {pal}! They sent a friend down my road today.\"", "WAVE" },
      { "say", "Every friend is a gift of the loa, and I give them a song for each one. You are getting a loud song." },
      { "emote", "touches a tusk, then the heart, and bows to %t. \"The loa smile on this meeting, {pal}. I will leave them fruit for it.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "slams a fist to the chest in the old salute of the clans. \"Throm-Ka, {pal}. Your name will be spoken with respect at this fire.\"", "SALUTE" },
      { "emote", "clasps %t by the forearm, warrior to warrior. \"Well met. May your clan banner never fall.\"" },
      { "say", "Durotar is a hard land, and it is kinder for honest company. Be welcome.", "BOW" },
    },
    boisterous = {
      { "emote", "booms a greeting that sets every wolf in the valley howling. \"THROM-KA! Pull up a stump and a mug, the boar is nearly roasted!\"", "CHEER" },
      { "emote", "hauls %t into a bear hug that cracks a rib or two. \"Look at you! Orgrimmar has not seen a face this fine since the last brawl!\"", "LAUGH" },
      { "say", "Ha! Another warrior! Somebody drum for this one, they deserve a loud welcome!", "ROAR" },
    },
    mystic = {
      { "emote", "pauses with a hand raised, as if listening to the ancestors. \"The spirits stirred before you arrived. Be welcome at the fire, {pal}.\"" },
      { "emote", "studies %t a moment, the way one reads tracks in the red dust of Durotar. \"Your path has been walked before. The ancestors nod.\"" },
      { "say", "Throm-Ka. The wind out of Nagrand carried a dream of you to me an hour ago. I only waited." },
    },
    cunning = {
      { "emote", "slides a thumb along a Shattered Hand knife hilt and tips the head to %t. \"Throm-Ka. Every clan keeps its secrets, {pal}. Yours I will learn over a drink.\"", "WAVE" },
      { "emote", "flips a copper coin across the knuckles, Cleft of Shadow style. \"Throm-Ka. Strength wins a brawl. Knowing who is watching wins everything else.\"" },
      { "say", "Throm-Ka. The Warchief won the orcs a home. I am the one who read the fine print." },
    },
    grim = {
      { "emote", "grips a Frostwolf fang at the throat and gives %t a short nod. \"Still standing. The camps took many who were not.\"", "NOD" },
      { "emote", "looks out over the red dust of Durotar, jaw set. \"Throm-Ka. Draenor is gone. Those left should at least know each other's names.\"" },
      { "say", "Throm-Ka. I remember the grey years. Seeing you upright is enough." },
    },
    jovial = {
      { "emote", "booms a laugh that rattles the tusks and claps %t on the shoulder. \"Throm-Ka, {pal}! Sit! The boar is roasting and the grog is warm!\"", "CHEER" },
      { "emote", "waves a mug so wide that half the grog lands in the Durotar dust. \"Zug zug! A new face! I was nearly bored of my own jokes.\"" },
      { "say", "Throm-Ka! Grommash Hold is grand, but the finest welcome in Orgrimmar is a loud orc laugh!", "LAUGH" },
    },
    spiritual = {
      { "emote", "strikes a fist to the chest and lifts it to the sky. \"The ancestors are with us, {pal}. Praise them, a friend has come.\"", "SALUTE" },
      { "say", "Well met. The ancestors walked every road before us, and they sent you down mine. I am grateful." },
      { "emote", "bows to %t and touches the earth. \"The spirits of earth and sky greet you, {pal}, and so do I.\"", "BOW" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lowers the horned head and lays a palm flat over the heart. \"Greetings, {pal}. The Earth Mother's grass grows greenest where friends meet.\"", "BOW" },
      { "emote", "dips the horns to %t in the manner of the shu'halo. \"An'she lights this meeting. Be welcome at my fire.\"" },
      { "say", "Well met. The tribes of Mulgore teach that a stranger is only kin not yet greeted.", "NOD" },
    },
    boisterous = {
      { "emote", "stamps a hoof so hard the ground thrums, then grins wide. \"Ha! The Bloodhoof are here, and the whole plain rings with it!\"", "CHEER" },
      { "emote", "claps a hand the size of a shield onto the shoulder of %t. \"There you are! Thunder Bluff never gave a welcome as loud as mine!\"" },
      { "say", "Greetings, and somebody fetch a keg! Mulgore did not raise a tauren to stand about quietly!", "LAUGH" },
    },
    mystic = {
      { "emote", "turns the great head to the sky, as though listening to the wind between the mesas. \"Greetings. The Earth Mother stirred when you drew near.\"" },
      { "emote", "traces a slow spiral in the dust with one hoof, then looks up at %t. \"The spirits of Red Cloud Mesa spoke of a traveller today. I think it is you.\"" },
      { "say", "Peace to you. Mu'sha watched the road last night, and her light fell across your path." },
    },
    cunning = {
      { "emote", "rubs a horn tip and studies you the way a hunter reads old tracks. \"Greetings, {pal}. The grass whispered that someone was coming. It did not say who owes whom.\"" },
      { "emote", "tilts a horned head toward %t and smiles slowly. \"A shu'halo never asks the price of a visit. The wise ones simply count it afterwards.\"" },
      { "say", "Well met on the plains, {pal}. A seat by the fire costs nothing. The conversation is where I make my living.", "CHUCKLE" },
    },
    grim = {
      { "emote", "stands still as a standing stone, only the ears flicking. \"You walk. The Barrens did not take you. Good.\"", "NOD" },
      { "emote", "dips a horned head to %t, slow and grave. \"Greetings. The Grimtotem are not at the gate today. Take what peace there is.\"" },
      { "say", "Greetings, {pal}. The centaur are quiet. That never lasts." },
    },
    jovial = {
      { "emote", "laughs a deep belly laugh and swings both arms wide, horns bobbing. \"Greetings, {pal}! An'she is shining and the grass is tall. Come, sit, and tell me everything!\"", "WAVE" },
      { "emote", "gives %t a hug that lifts them off the ground, hooves stamping with delight. \"There! The plains grow smaller every time a friend turns up!\"" },
      { "say", "Greetings, {pal}! Thunder Bluff has so many rope bridges, and not one of them is half as good as meeting you!", "CHEER" },
    },
    spiritual = {
      { "emote", "lowers the horns and lays a palm on the grass. \"The Earth Mother brought us together, {pal}. Praise be.\"", "BOW" },
      { "say", "Well met beneath An'she's light. Every friend is a gift from the Earth Mother." },
      { "emote", "lifts both hands to the sky, then opens them to %t. \"Blessings of the Earth Mother on you, {pal}.\"", "WAVE" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "inclines the head, a hand pressed where a heartbeat used to be. \"Well met. The dead keep their manners, {pal}, whatever the Scarlets say.\"", "BOW" },
      { "emote", "offers a pale, steady hand to %t. \"Greetings. A Forsaken's word is the one thing the grave could not take.\"" },
      { "say", "Greetings from the Undercity, traveler. Our halls are cold, but a guest is always honored there.", "NOD" },
    },
    boisterous = {
      { "emote", "bursts in with arms flung wide, and a loose jaw rattles on its hinge. \"Look who is still walking about! Come here, you magnificent wretch!\"", "ROAR" },
      { "emote", "claps %t on the back so hard a rib shows through the shirt. \"Ha! Pardon the rib! I will tuck it back in later!\"", "LAUGH" },
      { "say", "Tirisfal Glades, make some room! The dead have arrived, and we brought the noise!", "CHEER" },
    },
    mystic = {
      { "emote", "tilts the head, listening to a whisper from beyond the veil. \"Ah. The dead murmured your name before you arrived, {pal}.\"" },
      { "emote", "draws a slow circle in the air toward %t with a bony finger. \"The Forgotten Shadow looks kindly on you today. Welcome.\"" },
      { "say", "Peace, traveler. I walked from the grave to this very spot, and somehow you were already waiting." },
    },
    cunning = {
      { "emote", "steeples bony fingers and tilts the jaw at %t, a stitch creaking. \"Ah, a living face. Tell me what you want, and I will tell you what it costs.\"" },
      { "say", "Greetings. The Undercity keeps a ledger on everyone, and yours makes for interesting reading.", "CHUCKLE" },
      { "emote", "slides a small vial across an invisible counter, label turned away. \"A sample? The Royal Apothecary Society insists it is only a tonic.\"" },
    },
    grim = {
      { "emote", "lifts a gloved hand, the jaw clicking, to %t. \"You are still on your feet. That counts for something.\"" },
      { "say", "Greetings. I woke in Deathknell with no name and a mouth full of dirt. I remember yours.", "NOD" },
      { "emote", "gives one slow nod, ribs showing through a torn coat." },
    },
    jovial = {
      { "emote", "waves at %t so hard a finger nearly comes off. \"Greetings, {pal}! Do not mind the smell, it is my best feature!\"", "WAVE" },
      { "say", "Well, look at you, all warm and full of pulse! Come in, the Undercity is lovely this time of year!", "LAUGH" },
      { "emote", "bows low and catches the head before it rolls. \"Brill sends its regards, and so do the pumpkins!\"" },
    },
    spiritual = {
      { "emote", "touches two cold fingers to the brow, then to the silent heart. \"The Forgotten Shadow keeps you, {pal}. Well met.\"", "BOW" },
      { "say", "Greetings. I prayed in the dark this morning, and the Shadow answered with a friend. Praise be." },
      { "emote", "lifts a bony hand to %t. \"Blessings of the Forgotten Shadow, {pal}. It remembers everyone.\"", "WAVE" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lays a hand over the heart and dips the feathered head to %t, as Valanaar's harbor-keepers do for arriving ships. \"Be welcome, traveler. The sky was kind to bring us together.\"", "BOW" },
      { "say", "A Windshaper greets you in good faith, {pal}. Zephras Isle taught us that no one should cross the open sky alone." },
      { "emote", "steps lightly forward and offers an open palm, fingers spread like a feather. \"Well met. May your road be a gentle one.\"", "WAVE" },
    },
    boisterous = {
      { "emote", "drops from a ledge in a slow, showy glide and lands in front of %t with a flourish. \"The sky sends its finest, and it is ME! Greetings, {pal}!\"", "CHEER" },
      { "say", "Durotar is all dust and shouting, and every grain of it is new to me! Greetings, {pal}, you are the best part!", "LAUGH" },
      { "emote", "shakes out the feathers in the hair and flings both arms wide, as if catching a gale. \"Windshapers do not whisper a welcome, we blow it down the whole valley!\"" },
    },
    mystic = {
      { "emote", "tilts the head and studies the air around %t, as if reading something written in it. \"The wind carried your name ahead of you. It was a kind name.\"" },
      { "say", "Listen. Even the standing stones of the Shen'dar Highlands hum when a stranger draws near. They hum for you." },
      { "emote", "lets a single feather drift from the fingers and watches how it falls. \"It fell toward you. That is a very good sign, {pal}.\"" },
    },
    cunning = {
      { "emote", "turns a feather between two fingers like a coin, then tips it toward %t. \"Hello. Zephras Isle stayed hidden for ages; I am only a little easier to find.\"", "WAVE" },
      { "say", "Hello, {pal}. The shen'dorei are the hidden people. Ask nicely and I may reveal something.", "CHUCKLE" },
      { "emote", "glances at the sky, then smiles as if the weather had agreed to something. \"The winds told me nothing about you. That makes you interesting.\"" },
    },
    grim = {
      { "emote", "touches two fingers to the feathers in the hair and gives %t a flat look. \"Still above the dust. Good.\"", "NOD" },
      { "say", "Hello. The wind spirits are gone and the pylons are failing, but you are here. That is something." },
      { "emote", "watches the sky a moment longer than the greeting needs. \"Zephras drifts. We remain. Greetings.\"" },
    },
    jovial = {
      { "emote", "beams at %t and waves with both hands, feathers fluttering. \"Hello, friend! The Horde keeps surprising me, and the best surprise is people greeting me back!\"", "WAVE" },
      { "emote", "stumbles on the dusty path, laughs, and bows anyway. \"Forgive me, I am still learning where the floor is! Hello, {pal}.\"", "LAUGH" },
      { "say", "Hello! Skycutters from Valanaar to Thunder Bluff, and I never tired of the view. Neither will you!" },
    },
    spiritual = {
      { "emote", "lifts an open palm to the breeze before offering it in greeting. \"The winds brought you, {pal}. Praise them.\"", "WAVE" },
      { "say", "Well met. Every breeze that carries a friend to me is a blessing from the wind spirits, wherever they have gone." },
      { "emote", "touches the feathers in the hair, then bows to %t. \"Blessings of the four winds on you, {pal}.\"", "BOW" },
    },
  },
}
RL.RACE_LINES.SHARED.bye = {
  Troll = {
    honorable = {
      { "emote", "presses a fist to the chest and bows the crested head. \"Walk well, {pal}. The Darkspear will keep a fire lit for you.\"", "SALUTE" },
      { "emote", "clasps the forearm of %t in the old way. \"Until the drums call us together again. Go with the loa's favor.\"" },
      { "say", "Sen'jin said a road is only long when walked alone. Go well, and do not walk it so.", "NOD" },
    },
    boisterous = {
      { "emote", "waves one huge arm over the head so hard the beads rattle. \"I am off, {pal}! Keep the rum warm and the Alliance cold!\"", "WAVE" },
      { "emote", "slaps %t on the shoulder hard enough to stagger a kodo. \"Do not die without me, {pal}! I want to hear about it!\"" },
      { "say", "Leaving! Somebody throw a spear after me for luck, a TROLL leaves in style!", "CHEER" },
    },
    mystic = {
      { "emote", "scatters a pinch of ash and watches where it falls. \"The loa's smoke says our paths cross again. Soon, I think. Soon.\"", "WAVE" },
      { "emote", "traces a small sign for Bwonsamdi in the air before %t. \"May the keeper of the dead pass you by a long, long while.\"" },
      { "say", "Go, {pal}. The loa walk the road a step ahead of you, and a step behind." },
    },
    cunning = {
      { "emote", "pockets a bone charm with a sly little smile. \"Until next time, {pal}. I will remember what you owe me. Bwonsamdi remembers everything too.\"" },
      { "say", "Go, then. The smoke from Bwonsamdi's fire will tell me where you wander, so do not bother hiding.", "NOD" },
      { "emote", "winks at %t and flicks two fingers off a tusk in farewell. \"Do not spend all your luck at once, {pal}. Save a little for me.\"" },
    },
    grim = {
      { "emote", "turns toward the road, one hand on the axe. \"Go. The road takes the careless, and the loa take the rest.\"" },
      { "say", "Walk with the loa, or do not walk long.", "NOD" },
      { "emote", "grips the forearm of %t for a moment. \"Come back alive, {pal}.\"" },
    },
    jovial = {
      { "emote", "waves with a whole long arm, grinning. \"Go well, {pal}! If the loa are kind, we will share a fish fry soon!\"", "WAVE" },
      { "say", "Off you go! Tell everyone in Sen'jin Village that I am still the handsomest troll in Durotar!", "LAUGH" },
      { "emote", "claps a big hand on the shoulder of %t. \"Until next time, {pal}. Save me some rum!\"" },
    },
    spiritual = {
      { "emote", "ties a small feather charm to the pack of the departing traveler. \"Gonk run with you, and the loa keep you.\"" },
      { "say", "Go with the loa, {pal}. I will pour a little rum on the shrine tonight and say your name.", "WAVE" },
      { "emote", "lays both palms on the shoulders of %t. \"May every loa you pass bless your steps, {pal}.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "raises a closed fist in farewell, the salute of the clans. \"{Farewell}, {pal}. Keep your blade sharp and your word sharper.\"", "SALUTE" },
      { "emote", "grips %t by the forearm one last time. \"Until we stand together again. The ancestors watch your road.\"" },
      { "say", "Go with honor. If you must fall, fall facing the enemy, and I will speak your name in Grommash Hold.", "NOD" },
    },
    boisterous = {
      { "emote", "bellows a farewell across the whole Valley of Strength. \"Off with you! Come back with scars worth boasting about!\"", "WAVE" },
      { "emote", "clouts %t on the shoulder hard enough to turn them half around. \"Go on, before I drink your share of the Horde's grog!\"", "LAUGH" },
      { "say", "Save me a seat at the fire and a rib of the boar! Lok'tar ogar, you madmen!" },
    },
    mystic = {
      { "emote", "draws a slow circle in the dust with one finger. \"The wolves will run beside you tonight. I have asked them.\"" },
      { "emote", "turns to %t with eyes that seem to see farther than the road. \"Walk well. The ancestors count your steps, and so do I.\"" },
      { "say", "We part as the rivers of Nagrand part, to meet again lower down. Go gently, {pal}.", "WAVE" },
    },
    cunning = {
      { "emote", "tucks the knife away and melts toward the crowd of the Valley of Strength. \"You never saw me leave, {pal}. The peons will swear to it for a copper.\"" },
      { "emote", "flicks a coin to %t and steps backward into a shadow. \"For the road. Spend it where the Burning Blade cannot find it.\"", "WAVE" },
      { "say", "Lok'tar, {pal}. A clever orc leaves while everyone is still guessing what the deal was." },
    },
    grim = {
      { "emote", "turns toward the road out of Razor Hill without a backward glance. \"Stay alive. Orcs have buried enough.\"", "NOD" },
      { "emote", "grips the weapon and nods once to %t. \"Mind the road. The dust of Durotar keeps count of every step.\"" },
      { "say", "Lok'tar ogar. Today we choose life. Go." },
    },
    jovial = {
      { "emote", "thumps a fist on the chest and bellows across the Valley of Honor. \"Come back with scars and stories, {pal}! I will keep the grog warm!\"", "WAVE" },
      { "emote", "waves so hard that a nearby wolf wags its tail at %t. \"Safe roads! Bring me a boar leg from the Barrens next time!\"" },
      { "say", "Off you go! Razor Hill will be quieter without you, and I hate quiet!", "LAUGH" },
    },
    spiritual = {
      { "emote", "pours a splash of grog onto the red dust. \"For the ancestors, so they walk your road with you.\"" },
      { "say", "May the spirits of earth, fire, water and wind keep you, {pal}. I will speak your name at the fire.", "WAVE" },
      { "emote", "grips the forearm of %t. \"Go with the ancestors, {pal}. They never leave a warrior alone.\"", "SALUTE" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "presses a fist to the chest and bows the horns. \"Go well, {pal}. The grass of Mulgore will remember that you walked it.\"", "BOW" },
      { "emote", "lays a heavy hand on the shoulder of %t. \"Until the winds meet us again. A place at the Bloodhoof's fire is yours always.\"" },
      { "say", "Walk with the Earth Mother's blessing, and return to the Bloodhoof's fire with a tale worth hearing.", "SALUTE" },
    },
    boisterous = {
      { "emote", "booms a laugh and swings an arm wide like a windmill sail. \"Off with you, then! Leave the kodo some room to weep over your going!\"", "WAVE" },
      { "emote", "bumps a horn gently against the brow of %t. \"Come back soon, or I will come find you, and I will bring the whole tribe!\"" },
      { "say", "The Barrens will be quieter without you, and the centaur will sleep easy. Shame! Come back and wake them!", "LAUGH" },
    },
    mystic = {
      { "emote", "gazes toward the horizon where the sun sinks over Mulgore, and goes still a moment. \"The wind is already carrying you away. I only walk beside the echo.\"" },
      { "emote", "scatters a pinch of dust from an open palm toward %t. \"May the ancestors turn the road beneath your hooves. We will meet in the dream, if not before.\"" },
      { "say", "Every parting is a circle not yet closed. The Earth Mother holds the other end." },
    },
    cunning = {
      { "emote", "slips a pouch of dried herbs into the belt and trails away with a quiet hoof-fall. \"Go well, {pal}. Remember that I was never here, and neither was this conversation.\"", "WAVE" },
      { "emote", "touches a horn to %t in farewell, eyes glinting. \"If anyone asks, we spoke only of the weather.\"" },
      { "say", "The plains are wide, but news travels faster than a wind rider. I will hear how you fared, {pal}.", "NOD" },
    },
    grim = {
      { "emote", "watches the horizon until the road is empty, then lowers a horned head. \"Go on. Come back alive. The ancestors have enough company.\"", "NOD" },
      { "emote", "stamps one hoof once at %t, a promise made without words. \"Keep your back to the Bluff and your eyes on the road.\"" },
      { "say", "Do not die in some ditch. The Earth Mother is patient, but I am not." },
    },
    jovial = {
      { "emote", "waves with an arm the size of a tree branch, grinning broadly. \"Walk with the Earth Mother, {pal}, and bring back stories! I will save you the best haunch of the roast.\"", "WAVE" },
      { "emote", "bumps horns gently with %t and laughs. \"Go on, then! The kodo will miss you, and so will I.\"" },
      { "say", "Off you trot! May the grass be sweet under your hooves, and the feast sweeter at the end of it!", "CHEER" },
    },
    spiritual = {
      { "emote", "presses a palm to the earth, then to the heart. \"May the Earth Mother cradle every step you take.\"" },
      { "say", "May An'she light your road by day and Mu'sha keep you by night, {pal}.", "WAVE" },
      { "emote", "rests a broad hand on the shoulder of %t. \"The Earth Mother walks with you, {pal}. Come back to us whole.\"", "BOW" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "lays a fist over the still chest and bows to the departing. \"Go with honor, {pal}. I have buried enough companions in Lordaeron's soil to want no more.\"", "BOW" },
      { "emote", "salutes %t with a pale hand, in the old Lordaeron manner. \"Until we meet again. Remain unbroken.\"", "SALUTE" },
      { "say", "Walk safely. Should the road go ill, the Undercity will hold a door open for you.", "NOD" },
    },
    boisterous = {
      { "emote", "waves with a hand that very nearly stays on. \"Off you go! Bring back stories, and if you die, bring back the body too!\"", "WAVE" },
      { "emote", "thumps %t on the shoulder, sending up a puff of grave dust. \"Farewell, you glorious wretch! Do not rot while I am away!\"", "LAUGH" },
      { "say", "Away with you! The Undercity will keep a cold slab ready for your return!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the traveler go, eyes pale as candle flames. \"The graves will whisper where you walk, {pal}. Listen, and do not be afraid.\"" },
      { "emote", "traces a rune of ash in the air for %t. \"We part where the veil is thin. For the Forsaken it is thin everywhere.\"", "WAVE" },
      { "say", "Go. I have already dreamed your return, and it was quiet and cold and kind.", "NOD" },
    },
    cunning = {
      { "emote", "taps the side of the nose and holds %t's eye a moment longer than needed. \"Do remember who in the Undercity knows your name.\"" },
      { "say", "Use the front door, {pal}. The back ones belong to the Royal Apothecary Society." },
      { "emote", "melts into the shadows like someone struck from the Undercity's registry. \"Forget this talk. I have already forgotten yours.\"" },
    },
    grim = {
      { "emote", "turns to the road, grave dirt trailing from the hem. \"Go. The living keep unreasonable hours.\"" },
      { "say", "Walk careful. I have buried enough faces from Lordaeron already." },
      { "emote", "nods once to %t and leaves without a sound. \"Try not to join the dead early.\"" },
    },
    jovial = {
      { "emote", "waves a hand cheerfully, then catches it before it drops. \"{Farewell}, {pal}! Come see us in the Undercity, we always have room!\"", "WAVE" },
      { "say", "Off you go! Mind the Scarlets, they have no sense of humor, and I have plenty for both!", "LAUGH" },
      { "emote", "waves a bony hand at %t, fingers clicking like applause. \"Until next time! I will keep the crypt warm.\"" },
    },
    spiritual = {
      { "emote", "traces the sign of the Forgotten Shadow over the traveler with one grey finger. \"Walk in its keeping.\"" },
      { "say", "May the Shadow cover you, {pal}. It never once turned its back on us.", "WAVE" },
      { "emote", "bows to %t, slow and creaking. \"The Shadow goes with you, {pal}. So do my prayers, for what they are worth.\"", "BOW" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "presses a fist to the heart and bows to %t, the way the harbor at Valanaar bids a skycutter farewell. \"Until the winds bring us together again. It was an honor.\"", "BOW" },
      { "say", "Keep your footing, {pal}, on the lowlands as in the sky. I will hold a place for you on Zephras Isle.", "WAVE" },
      { "emote", "raises an open hand, palm outward, as if parting a curtain of cloud. \"Fare on with a clear heart. You have earned a calm sky.\"" },
    },
    boisterous = {
      { "emote", "leaps onto the nearest rock, throws out both arms and bellows after %t. \"Come back soon, or I will glide over and fetch you myself!\"", "WAVE" },
      { "say", "Off to find some sky, {pal}! If you hear a very loud elf crashing about in the dust, that is me coming back!", "LAUGH" },
      { "emote", "flicks the feathers in the hair with a grin and tips an imaginary hat to the whole company. \"Farewell, you magnificent lowlanders!\"" },
    },
    mystic = {
      { "emote", "watches the breeze lift toward the horizon, then turns a quiet gaze on %t. \"The wind is already leaving. I think it wants us to follow.\"" },
      { "say", "Every parting is only the wind changing its mind about who it carries. We will cross paths again, {pal}." },
      { "emote", "releases a feather into the air and lets the breeze take it away. \"A message for the road. It will find you.\"" },
    },
    cunning = {
      { "emote", "flicks a feather toward %t like a tossed coin. \"Bye for now. Do not mention where I went; I would hate to be easy to find.\"", "WAVE" },
      { "emote", "steps back toward the edge of the light, already half hidden. \"Until later. If anyone asks, I was never on Zephras Isle, and neither were you.\"" },
      { "say", "Bye, {pal}. A debt left open is the best reason to meet again.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a short nod and turns toward the open sky. \"Stay alive. The skies are emptier already.\"", "NOD" },
      { "emote", "watches the clouds a moment, jaw set. \"Bye. The winds have gone quiet. I will find out why.\"" },
      { "say", "Farewell. If the pylons fail while I am gone, tell Valanaar I tried." },
    },
    jovial = {
      { "emote", "waves with a whole arm, feathers bobbing, and calls after %t. \"Bye, {pal}! Come back and tell me everything!\"", "WAVE" },
      { "emote", "hops from foot to foot as though about to glide away. \"Off I drift! Save me a seat at the fire, and a loaf if the Horde has loaves!\"", "CHEER" },
      { "say", "Bye for now! Zephras Isle will still be floating when you return, and so will I!" },
    },
    spiritual = {
      { "emote", "lets a small feather go on the breeze toward the traveler. \"May the wind spirits carry you, and carry you back.\"" },
      { "say", "The winds go everywhere, {pal}. So do my prayers for you.", "WAVE" },
      { "emote", "lays a light hand on the shoulder of %t. \"Walk where the wind is kind, {pal}. I will pray it always is.\"", "BOW" },
    },
  },
}
RL.RACE_LINES.SHARED.thanks = {
  Troll = {
    honorable = {
      { "emote", "touches a fist to the heart and lowers the tusks in a bow. \"The Darkspear remember a kindness. You have my thanks, {pal}.\"", "THANK" },
      { "emote", "presses a palm to the forehead before %t. \"A debt, freely owed. The Darkspear repay when your need comes.\"" },
      { "say", "Sen'jin said a gift unrepaid is a stone in the shoe. I will carry yours with honor.", "BOW" },
    },
    boisterous = {
      { "emote", "squeezes the helper in a hug that creaks every rib. \"THANK you! The loa should send you a whole fruit basket!\"", "CHEER" },
      { "emote", "hoists %t onto one shoulder and parades about. \"A true friend, worth ten tusks! Bring me more like them, Darkspear style!\"" },
      { "say", "You are the best thing to wash up on the Echo Isles since the fish! Many thanks!", "LAUGH" },
    },
    mystic = {
      { "emote", "sprinkles a pinch of herbs in thanks and murmurs to an unseen loa. \"I will pay your kindness forward. The spirits keep careful count.\"", "THANK" },
      { "emote", "lays two fingers on the brow of %t. \"The bones foretold a helping hand today. Yours.\"" },
      { "say", "A good deed makes a bright mark on the soul, {pal}. Bwonsamdi himself would nod at yours." },
    },
    cunning = {
      { "emote", "tucks the favor away like a coin in a pouch. \"Noted, {pal}. A good deal leaves both sides smiling, and I am smiling.\"" },
      { "say", "You have my thanks, and the loa know I do not give those cheaply. Bwonsamdi would trade a soul for a deal that good.", "THANK" },
      { "emote", "touches a tusk with a knowing smile toward %t. \"I will pay this back, {pal}. With interest. Probably.\"" },
    },
    grim = {
      { "emote", "bows the head once, briefly. \"I will remember this. The Darkspear do not forget a debt.\"" },
      { "say", "Thanks. A Darkspear does not find help often.", "NOD" },
      { "emote", "clasps the arm of %t hard. \"A debt, {pal}. I will pay it. In blood if I must.\"" },
    },
    jovial = {
      { "emote", "beams, tusks gleaming, and shakes both hands. \"Ha! Thank you! The loa sent me a good one today!\"", "THANK" },
      { "say", "You are a kind soul! I will bring fruit to the shrine and say your name to the loa." },
      { "emote", "lifts %t clean off the ground in a hug. \"Sen'jin would have liked you, {pal}, and he was picky! I am in your debt!\"" },
    },
    spiritual = {
      { "say", "Praise the loa for a kind heart like yours! I will leave the best fish of the day at the shrine for you.", "THANK" },
      { "emote", "claps both hands together and lifts them to the sky. \"The loa saw that, {pal}. They will remember it, and so will I.\"" },
      { "emote", "bows deep to %t, tusks nearly touching the ground. \"Bless you, {pal}. A gift like that deserves an offering.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "presses a fist to the chest and bows the head. \"Dabu. An orc pays every debt, and I will pay this one.\"" },
      { "emote", "grips the forearm of %t and holds it a moment. \"You stood with me when it counted. The clan will hear of it.\"" },
      { "say", "Your deed is cut into my memory like a name on a Warsong banner, {pal}.", "THANK" },
    },
    boisterous = {
      { "emote", "claps a huge palm on the helper's back with a crack like a war drum. \"Dabu! You are worth ten grunts and a barrel of grog!\"", "CHEER" },
      { "emote", "lifts %t clean off the ground in a grateful hug. \"I owe you a boar, a whole one, roasted on the best fire in the Valley of Honor!\"", "LAUGH" },
      { "say", "Zug zug! Remember this day when the bards sing of heroes, and tell them I paid you back DOUBLE!" },
    },
    mystic = {
      { "emote", "touches two fingers to the brow, then to the earth. \"The ancestors saw this kindness. They are not forgetful.\"" },
      { "emote", "inclines the head to %t as to an ancestor seen across a long distance. \"What you gave returns as the wind returns to Nagrand. I felt it arrive.\"" },
      { "say", "A modest gift, and the whole spirit-world leans closer to listen. Dabu, {pal}.", "THANK" },
    },
    cunning = {
      { "emote", "slides the favour into a belt pouch beside the coins and eyes %t. \"Dabu. The clans never forget a debt, and I am the cleverest clan of one.\"", "THANK" },
      { "emote", "taps the side of a scarred nose and smiles slowly. \"A favour from you. I will return it, with interest.\"" },
      { "say", "Dabu. Do not worry. I only collect favours I can afford to repay." },
    },
    grim = {
      { "emote", "presses a fist to the chest, jaw tight, and nods to %t. \"Dabu. The camps taught us who helps and who only watches.\"", "NOD" },
      { "emote", "lowers the head a moment, grave. \"I will not forget. Orcs repay what they owe.\"" },
      { "say", "Few gave anything in the grey years of the camps. I remember that you did." },
    },
    jovial = {
      { "emote", "grabs %t in a bone-crushing hug and lifts clean off the ground. \"Dabu, {pal}! The ancestors smile on you, and so does this belly!\"", "CHEER" },
      { "emote", "slams a mug down to toast the kindness. \"Dabu! A drink on me, and the best slice of boar!\"" },
      { "say", "Ha! Orcs repay a kindness in axes or in roast boar. I choose the boar!", "LAUGH" },
    },
    spiritual = {
      { "say", "The ancestors saw your kindness, {pal}. I will tell them your name at the fire tonight." },
      { "emote", "presses a fist to the heart and bows. \"Dabu, {pal}. The spirits of my fathers are grateful with me.\"", "BOW" },
      { "emote", "lays a hand on the shoulder of %t and lifts the other to the sky. \"Blessed be your clan, {pal}, and your ancestors.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "bows the horns low, a hand over the heart. \"You have the gratitude of the Bloodhoof. A debt like this is carved on the totem.\"", "THANK" },
      { "emote", "presses a palm to the chest of %t, then to the earth. \"The Earth Mother sees what you did, and so do I. I am in your debt.\"" },
      { "say", "A shu'halo does not forget a kindness, {pal}. I will repay it in kind.", "NOD" },
    },
    boisterous = {
      { "emote", "thumps the chest so hard it echoes off the nearest mesa. \"Bless you! You are worth a whole herd of kodo, {pal}!\"", "CHEER" },
      { "emote", "takes the hand of %t in both hands and shakes the whole arm like a rope bridge in a gale. \"I owe you a feast, and the Great Hunt will provide it!\"" },
      { "say", "Ha! That was well done! Thunder Bluff will hear of it before sundown!", "THANK" },
    },
    mystic = {
      { "say", "A kindness is a seed, and the Earth Mother keeps the whole field. I will watch what grows from yours." },
    },
    cunning = {
      { "emote", "inclines a horned head and tucks the favour away like a bundle of dried herbs. \"You have my gratitude, {pal}. The shu'halo keep long memories. This will be repaid, with interest, in time.\"" },
      { "emote", "presses a hand to the chest and smiles slowly at %t. \"A good turn, quietly done. The best kind. The Earth Mother loves a quiet debt. I will match it.\"" },
      { "say", "Generous. The Barrens taught me never to trust a gift. I accept this one anyway.", "CHUCKLE" },
    },
    grim = {
      { "emote", "lays a heavy hand over the chest and holds your gaze a moment. \"I owe you. The Earth Mother keeps count, and so do I.\"", "THANK" },
      { "emote", "gives %t a single slow nod of the horned head." },
      { "say", "A kindness among so many Grimtotem knives. The Earth Mother will not forget it, and neither will I.", "NOD" },
    },
    jovial = {
      { "emote", "beams, horns tipping, and stamps both hooves with delight. \"Bless your heart, {pal}! You have made An'she shine twice as bright on me today!\"", "THANK" },
      { "emote", "folds %t into an enormous hug, gentle as a spring breeze. \"You are a good soul. The Earth Mother made you with extra care.\"" },
      { "say", "A feast for you, {pal}, with a whole spit of roast boar! I insist, I insist, I insist!", "CHEER" },
    },
    spiritual = {
      { "say", "The Earth Mother sees every kindness, {pal}, and yours made her smile today." },
      { "emote", "bows the great horned head low. \"Bless you, {pal}. I will remember your name at the Spirit Rise.\"", "BOW" },
      { "emote", "lays a hand over the heart and bows to %t. \"Your kindness honors the Earth Mother, {pal}. I give praise for you both.\"" },
      { "emote", "touches the brow to the ground, quiet as a prayer. \"The wind brought you at the needed hour. The Earth Mother does nothing by chance.\"" },
      { "emote", "breathes slowly onto a palm and opens it toward %t, as if releasing a small spirit. \"Take my gratitude upon the wind, like seed over the plains. It will find you again.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "presses a hand to the chest and bows low. \"A debt of honor, {pal}. The dead have long memories, and I will remember this one.\"", "BOW" },
      { "emote", "clasps the hand of %t in both cold ones. \"It has been long since a kindness reached me from the living. I am grateful.\"" },
      { "say", "My gratitude. Lordaeron taught me to repay what I owe, and the grave has not changed that.", "THANK" },
    },
    boisterous = {
      { "emote", "lifts the helper off the ground in a bone-creaking hug. \"Thanks! If I had a heart, it would be swelling! It is not, but I felt the thought!\"", "THANK" },
      { "emote", "slaps %t on the shoulder, loses a finger doing it, and laughs. \"Worth it! I owe you a drink, though embalming fluid has ruined my tongue, so I will pour it on a grave for you!\"", "LAUGH" },
      { "say", "You are a champion! The Undercity will sing of this, loudly, off key, and from the sewers!", "CHEER" },
    },
    mystic = {
      { "emote", "bows the head, and for a breath the green glow in the eyes brightens. \"Kindness echoes in the dark, {pal}. Yours will carry far.\"" },
      { "emote", "presses two fingers to the brow toward %t. \"The Forgotten Shadow has noted what you did. The grave never forgets, and neither do I.\"" },
      { "say", "The wheel turns even for the dead. Today it turned for me, and you pushed it.", "THANK" },
    },
    cunning = {
      { "emote", "inclines the skull toward %t with a thin smile. \"Noted in the Apothecary Society ledger, under favours owed. Interest accrues, naturally.\"" },
      { "say", "Generous. In the Undercity nobody gives for nothing, so I will wait to hear what you want.", "THANK" },
      { "emote", "pockets the gift with a dry, deft hand. \"The Apothecarium remembers its allies. Eventually.\"" },
    },
    grim = {
      { "emote", "presses a fist to the breastbone where a heartbeat used to be and nods to %t. \"Thanks. The dead remember kindness. It is rare enough.\"" },
      { "say", "Few helped us after the plague. I will not forget this.", "NOD" },
      { "emote", "bows the head once, stiff as an old coffin hinge." },
    },
    jovial = {
      { "emote", "takes %t's hand in both bony ones and shakes it warmly. \"Thank you! You have warmed my heart, which is quite a trick, since it stopped in the plague!\"" },
      { "say", "Bless you, {pal}! Well, the Light would sting, so thank you instead!", "LAUGH" },
      { "emote", "does a little jig that rattles every rib. \"I would buy you a drink to thank you, but I am dead, and it all leaks out!\"", "DANCE" },
    },
    spiritual = {
      { "say", "Bless you, {pal}. The Forgotten Shadow saw your kindness. It sees everything the Light forgot." },
      { "emote", "presses a cold hand over the silent heart and bows. \"Praise the Shadow for friends like you.\"", "BOW" },
      { "emote", "lays a hand on the arm of %t and bows the head. \"I will name you in my prayers, {pal}. I have time. I do not sleep.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "presses a fist to the heart and bows low to %t. \"Among the Skyborne a debt is a thing to be honored. I owe you one, and I will not forget it.\"", "THANK" },
      { "say", "Your kindness lifted me like a rising current, {pal}. I am grateful.", "BOW" },
      { "emote", "inclines the head slowly, one hand resting over the heart. \"The wind spirits taught us to repay what we are given. You have my word.\"" },
    },
    boisterous = {
      { "emote", "seizes the hand of %t in both of its own and pumps it like a bellows. \"You are a marvel! I would shout it from the top of Valanaar, so listen close: THANK YOU!\"", "THANK" },
      { "say", "That was sky-high of you, {pal}! I would hug you, but I might crack a rib, and my feathers are very proud.", "LAUGH" },
      { "emote", "whoops, spins on a heel and claps both hands together over the head. \"Somebody buy this one a drink on Zephras Isle!\"", "CHEER" },
    },
    mystic = {
      { "emote", "touches two fingers to the brow, then opens the hand toward %t as if releasing a bird. \"The wind keeps no tally, yet it remembers. So shall I.\"" },
      { "say", "A good deed makes a small stir in the air, {pal}. It will come back round to you, in time.", "NOD" },
      { "emote", "closes both eyes for a moment, face turned toward the breeze. \"I asked the winds how to repay you. They only laughed.\"" },
    },
    cunning = {
      { "emote", "tucks the favour away like a coin in a glove, with a nod to %t. \"Thanks. A Windshaper keeps very good books, and you are now in the credit column.\"", "THANK" },
      { "emote", "inclines the head, feathers swaying, as if sealing a bargain. \"A kindness is a debt that keeps the door open. Thank you.\"" },
      { "say", "Thanks. Not even the wind spirits could have arranged that better, and they arranged an island in the sky.", "CHUCKLE" },
    },
    grim = {
      { "emote", "meets the eyes of %t and gives one slow nod. \"Thank you. A debt, then. The Windshapers pay what they owe.\"", "NOD" },
      { "emote", "exhales slowly, the wind-hardened face easing a little. \"Thanks. Few help without wanting something. I noticed.\"" },
      { "say", "I owe you. The wind spirits are owed too, and I mean to settle both." },
    },
    jovial = {
      { "emote", "clasps the hands of %t and shakes them with great enthusiasm, feathers fluttering. \"Thank you, {pal}! You have lifted me higher than a Galestrider on a good updraft!\"", "THANK" },
      { "emote", "presses both hands to the chest and bows, grinning. \"Thank you! On Zephras Isle we would bake you a cake. I cannot bake. I would try, though!\"" },
      { "say", "Thanks! The Horde keeps surprising me with kindness. Valanaar would be proud.", "CHEER" },
    },
    spiritual = {
      { "say", "The winds saw your kindness, {pal}. I will speak of it at the Shrine of the Four Winds." },
      { "emote", "presses a hand to the heart and bows with a flutter of feathers. \"Bless you, {pal}. The sky is brighter for it.\"", "BOW" },
      { "emote", "lifts both hands to the breeze, then lays them on the shoulders of %t. \"Praise the winds for sending you, {pal}.\"" },
    },
  },
}
RL.RACE_LINES.SHARED.group = {
  Troll = {
    honorable = {
      { "emote", "steps to the group's side and plants the feet like a tree. \"I stand with you. The Darkspear do not leave a comrade behind.\"", "SALUTE" },
      { "emote", "nods to %t and falls into step beside the group. \"A troll's axe and word are yours until this road ends.\"" },
      { "say", "Sen'jin's people kept faith with one another on the sea. I will do no less on this land.", "NOD" },
    },
    boisterous = {
      { "emote", "bounds in and bangs both fists together. \"A new pack! Good! I have been bored since the last raptor!\"", "CHEER" },
      { "emote", "claps %t on the back, knocking the breath out. \"We will be GREAT together, {pal}! Songs will be sung! By me! Loudly!\"" },
      { "say", "Troll in the group! Somebody hide the rum before I find it!", "LAUGH" },
    },
    mystic = {
      { "emote", "shakes a small gourd rattle over the heads of the group. \"The loa wove us into one cord today. I felt it pull.\"" },
      { "emote", "circles %t once, murmuring, then settles close by. \"Your shadow and mine have walked together before, the loa say. I remember it.\"" },
      { "say", "I am with you, {pal}. Even the dead will have to go through me first." },
    },
    cunning = {
      { "emote", "slides into the group quiet as a shadow and smiles. \"I am with you. Think of me as a juju charm that bites.\"" },
      { "say", "Count me in, {pal}. A Darkspear on your side means Shadra's venom on theirs.", "NOD" },
      { "emote", "nods at %t, eyes already scanning the group for weak spots. \"I will watch your back, {pal}, and anything worth taking.\"" },
    },
    grim = {
      { "emote", "steps into the line without a word, tusks set, axe loose in the hand. \"I am with you.\"" },
      { "say", "The Darkspear fight where they are needed. Lead.", "NOD" },
      { "emote", "stands beside %t, eyes on the horizon. \"I will not leave your side, {pal}. Not until it is done.\"" },
    },
    jovial = {
      { "emote", "bounces into the group on both big toes, grinning. \"I am with you, {pal}! Wherever we are going, there will be stories after!\"", "CHEER" },
      { "say", "A group! Just like the old days on the Echo Isles, only with fewer murlocs. Lead on!" },
      { "emote", "slaps %t on the back and falls in step. \"Do not worry, {pal}. I regenerate, so you can lean on me.\"" },
    },
    spiritual = {
      { "emote", "sprinkles a little rum on the earth before falling in with the group. \"One for the loa. Now we can go.\"" },
      { "say", "Sen'jin always asked the loa to bless a war band before it set out. I am asking now. Done!", "SALUTE" },
      { "emote", "draws a small loa sign in ash on the shoulder of %t. \"For luck and blessing, {pal}. The loa ride with us.\"", "NOD" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "steps into the line and grounds the heel of a weapon in the earth. \"I am with you. Lok'tar ogar, and let it mean something.\"", "SALUTE" },
      { "emote", "gives %t a short, formal nod and takes the flank. \"Your back is mine to guard. That is the way of the clans.\"" },
      { "say", "No orc stands alone while the Horde has a banner. Lead on, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "shoulders into the group and sets down a keg with a thump. \"Make room, make room! The loudest axe in Durotar has arrived!\"", "ROAR" },
      { "emote", "slings an arm around %t and shakes them like a sapling. \"You and me, side by side! The Alliance will not know which orc to run from!\"", "LAUGH" },
      { "say", "WAR PARTY! Somebody beat a drum, I want to hear us coming from Razor Hill!", "CHEER" },
    },
    mystic = {
      { "emote", "falls in beside the group, gaze fixed on something unseen over the shoulder. \"The ancestors walk with us. I counted them, and there are many.\"" },
      { "emote", "turns to %t and nods slowly, as if recognizing an old tale. \"So it is you. The ancestors said our paths would braid together.\"" },
      { "say", "I am with you. The wolves of the spirit-world follow wherever we go, {pal}.", "NOD" },
    },
    cunning = {
      { "emote", "falls into step beside %t and weighs the party's pouches with one glance. \"One orc, clever and cheap. Who is carrying the map?\"" },
      { "emote", "slips a dagger up a sleeve and grins. \"Mak'gora is for fools. I plan to leave this one alive and richer.\"", "CHUCKLE" },
      { "say", "I am with you, {pal}. Keep the Alliance staring at the big orcs. I will handle the rest.", "NOD" },
    },
    grim = {
      { "emote", "steps in with a nod to %t, axe already unhooked. \"Count me in. Grommash Hold has no room for the idle.\"", "NOD" },
      { "emote", "shoulders the pack and takes the rear without a word. \"I will take the back. Whatever follows the Horde meets me first.\"" },
      { "say", "Death comes for all of us. I would rather meet it beside a clan than alone." },
    },
    jovial = {
      { "emote", "barrels into the group and nearly knocks %t over with a shoulder-bump. \"Zug zug! Room for one more orc and a very large appetite!\"", "CHEER" },
      { "emote", "swings a roasted boar leg over a shoulder like a banner. \"Lok'tar! I have brought supper for the whole party!\"" },
      { "say", "Where we go, the wolves go quiet and the Alliance goes pale. I am coming!" },
    },
    spiritual = {
      { "emote", "scoops up a handful of red dust and lets the wind take it. \"Ancestors, watch over this war band.\"" },
      { "say", "The old shamans of Draenor blessed every war band before the march. I will do the same. Throm-Ka!", "SALUTE" },
      { "emote", "presses a thumb of ash to the brow of %t. \"The ancestors know you now, {pal}. We march together.\"", "NOD" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "steps in beside the party and plants both hooves. \"I walk with you, {pal}. The Earth Mother's strength will carry us.\"", "SALUTE" },
      { "emote", "inclines the horns to %t and takes a place at the side. \"I will guard your flank as the braves of the tribes guard the herd.\"", "NOD" },
      { "say", "Count me among you. A tauren's word is a totem: it stands where it was planted." },
    },
    boisterous = {
      { "emote", "barrels into the party like a kodo into a cart, grinning. \"Make room! A Bloodhoof joins the herd, and the herd just got louder!\"", "CHEER" },
      { "emote", "slings an arm around %t and tows them toward the front. \"Together we are a stampede, {pal}! Let the centaur try to stop us!\"" },
      { "say", "I am with you! Where we are going I do not know, but I will stomp it flat on arrival!", "FLEX" },
    },
    mystic = {
      { "emote", "falls in step, hoofbeats matching the others as if led by an old drum. \"The path showed me this company. I follow where the spirits point.\"" },
      { "emote", "holds two fingers over the shoulder of %t, as if feeling a spirit there. \"Ah. Our spirits already run together, like streams down the mesas toward one river.\"" },
      { "say", "Our journey began in the dream, {pal}. The waking road only follows." },
    },
    cunning = {
      { "emote", "slips into the line with a quiet hoof-fall, eyes already counting the exits. \"Count me in, {pal}. I will keep an eye on the way out, and another on the way you are leading us.\"", "NOD" },
      { "emote", "nods to %t and falls in at the rear, a Great Hunt tracker's place. \"The rear is where a Mulgore hunter sees the most. I will take it.\"" },
      { "say", "A group has no secrets, only things nobody has asked about yet. I am with you, {pal}." },
    },
    grim = {
      { "emote", "steps into the line and plants both hooves, saying nothing. \"I am with you. The Barrens have taken enough from us already.\"", "NOD" },
      { "emote", "meets the eyes of %t and nods once, hooves planted. \"Lead. I will hold what you leave behind.\"" },
      { "say", "Mulgore is far behind us. The road ahead is not kind. Let us walk it together.", "SALUTE" },
    },
    jovial = {
      { "emote", "trots up with a rumbling laugh, a pouch of dried berries swinging at the belt. \"Room for one more? I brought enough snacks for the whole plain, {pal}!\"", "CHEER" },
      { "emote", "stamps a hoof in delight and beams at %t. \"Together we are a whole herd! Lead on and I will follow, singing.\"" },
      { "say", "A group! The best thing since the first spring thaw on Mulgore! Count me in, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "kneels, touches the grass, and rises to join the group. \"Earth Mother, walk with this company.\"" },
      { "say", "The shu'halo never set out without a blessing. Earth Mother, keep us, and keep us together.", "SALUTE" },
      { "emote", "draws a small sun sign on the arm of %t with a thumb of ochre. \"An'she will watch over you, {pal}.\"", "NOD" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "steps into the line with a nod, shoulders squared like a soldier of old Lordaeron. \"I am with you. The dead do not tire, and I do not break my word.\"", "SALUTE" },
      { "emote", "clasps forearms with %t and takes the rear guard. \"I will watch our backs. Nothing creeps up on the dead, who no longer sleep.\"" },
      { "say", "Lead on. I once marched under the banner of Lordaeron, and I will follow a worthy one again.", "NOD" },
    },
    boisterous = {
      { "emote", "barges into the party, shedding a little grave dust on everyone. \"The undead have arrived! Do not worry, I am only mostly rotten!\"", "CHEER" },
      { "emote", "drapes a thin arm over %t. \"You are stuck with me now! I never tire, I never sleep, and I will tell grave jokes all night!\"", "LAUGH" },
      { "say", "A group! Finally, someone to hold my arm on when the fighting starts! The Apothecaries only stitch so well!" },
    },
    mystic = {
      { "emote", "slips into the company without a sound, and a chill settles over everyone. \"Do not mind the cold. It is only the grave leaning in to see how you fare.\"" },
      { "emote", "glances at %t, and the pale eyes flicker. \"You were in my dream beneath the Undercity, {pal}. Let us see how it ends.\"" },
      { "say", "I walk with you. The dead know a few roads the living never find.", "NOD" },
    },
    cunning = {
      { "emote", "slips into the party and eyes %t's pack with professional interest. \"Count me in. I work for a fair share and a grave silence.\"" },
      { "say", "I am with you, {pal}. The Undercity taught me which allies to keep close, and which to keep an eye on." },
      { "emote", "falls in with a faint smile, one hand lingering near a hidden vial. \"Do not worry about the plan. I have contingencies. Mostly plague.\"" },
    },
    grim = {
      { "emote", "falls in beside %t, silent as a grave and about as warm. \"I am with you.\"" },
      { "say", "Lead. I do not breathe, I do not tire, and I do not turn back.", "NOD" },
      { "emote", "joins the line, an old soldier's step surfacing from some Lordaeron parade ground." },
    },
    jovial = {
      { "emote", "beams at %t and links a bony arm through theirs. \"A party! Wonderful! I have not been this popular since before the plague!\"" },
      { "say", "I am with you, {pal}! I never tire, never sleep, and I tell excellent stories about my own funeral!", "CHEER" },
      { "emote", "falls into step, whistling through the gaps in the jaw." },
    },
    spiritual = {
      { "emote", "bows the head over the company in a short, dry prayer. \"Forgotten Shadow, keep these few.\"" },
      { "say", "I prayed to the Shadow for good company on this road. It sent the living, and you. Close enough.", "SALUTE" },
      { "emote", "marks the brow of %t with a smudge of grave dust. \"The Shadow knows you now, {pal}. We walk together.\"", "NOD" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "steps into line beside %t and lays a fist over the heart. \"I am with you. My blade and my skysight are yours for the whole journey.\"", "SALUTE" },
      { "say", "The Empyrean Blades teach that a company flies as one or not at all. Count me among you, {pal}.", "NOD" },
      { "emote", "takes a place at the edge of the company and scans the horizon. \"I will watch the sky while you watch the road.\"" },
    },
    boisterous = {
      { "emote", "claps a heavy arm round the shoulders of %t and steers them toward the road. \"Aha, a company! Fine! Marvelous! Let us make a legend the sky will envy before the dust of Durotar settles!\"", "CHEER" },
      { "say", "Count me in, {pal}! I have flown over worse odds with a worse crowd! Not by much, mind you!", "LAUGH" },
      { "emote", "bounces on the toes, fists up, grinning at each member of the group in turn. \"Which way is the wind blowing? Who are we hitting? Tell me, tell me!\"" },
    },
    mystic = {
      { "emote", "falls in step beside %t, eyes half closed, listening to the air. \"The wind says we are meant to walk together a while. I never argue with it.\"" },
      { "say", "Many paths, one breeze. I will follow where it carries us, {pal}." },
      { "emote", "draws a slow circle in the air with one finger, as if sketching the company inside it. \"There. Now the wind knows who we are.\"" },
    },
    cunning = {
      { "emote", "falls in beside %t, one hand resting loosely near a hidden pocket. \"Count me in. A party is only a plan with more witnesses, and the shen'dorei prefer a crowd to hide in.\"" },
      { "emote", "slides into the line, eyes already scanning for gaps, skysight at the ready. \"I am with you. Tell me the plan; I will tell you the better one.\"", "CHUCKLE" },
      { "say", "A group is a fine disguise. Nobody looks for a hidden elf in a crowd, least of all the Alliance." },
    },
    grim = {
      { "emote", "steps in beside %t without a word, then nods once, feathers still in the wind. \"I am with you. Do not expect a song.\"", "NOD" },
      { "emote", "checks the sky, then the party, and settles at the edge of the line. \"Whoever falls, I stay. The wind spirits left us. I will not.\"" },
      { "say", "Count me in. Anvilas and Siroccas are cut off from us. I will not be cut off from you." },
    },
    jovial = {
      { "emote", "bounces on the toes beside %t, feathers swinging. \"I am with you, {pal}! Wherever you walk, I shall glide a little, to be fair.\"", "CHEER" },
      { "emote", "takes a spot in the group and beams down the whole line. \"What a lovely crew! Someone tell the Horde the Windshapers have arrived, with snacks!\"" },
      { "say", "Together, then! I once rode a skycutter with forty strangers and a goat. This is far better." },
    },
    spiritual = {
      { "emote", "tosses a pinch of dust into the air and watches the wind take it. \"The winds go before us. Good.\"" },
      { "say", "The Windshapers bless every journey before it begins. Winds, keep this company together.", "SALUTE" },
      { "emote", "ties a small blessed feather to the gear of %t. \"For the winds to know you by, {pal}.\"", "NOD" },
    },
  },
}
RL.RACE_LINES.SHARED.fight = {
  Troll = {
    honorable = {
      { "emote", "draws a throwing axe and plants a foot, eyes level. \"For the Darkspear and the Warchief. Let none say we shirked.\"", "SALUTE" },
      { "emote", "points the axe at %t, the foe, with perfect calm. \"Fight me properly, then. The loa are watching, and so is Sen'jin.\"" },
      { "say", "We held the Echo Isles in our hearts through every dark year. This fight is small beside that.", "NOD" },
    },
    boisterous = {
      { "emote", "spins an axe over the head, bellowing, tusks bared. \"DARKSPEAR! Break them like driftwood!\"", "ROAR" },
      { "emote", "stomps the ground and stabs a finger at %t. \"Stand still, small one! I have wanted a good fight since Zalazane!\"" },
      { "say", "Berserk time, {pal}! Hold the line or hold your breath, because I am COMING THROUGH!", "CHEER" },
    },
    mystic = {
      { "emote", "mutters a hex under the breath and flicks a bone toward the enemy. \"The bones fell wrong for you. Very wrong.\"" },
      { "emote", "stares at %t until the eyes seem to glow faintly. \"Bwonsamdi is already writing your name, little one.\"" },
      { "say", "Feel that chill? That is the loa leaning in to watch." },
    },
    cunning = {
      { "emote", "rolls the neck, tusks bared, a sly gleam in the eye. \"Shadra, lend me a drop of venom. This will be quick and unfair.\"" },
      { "say", "Come close. Closer. The Darkspear have a surprise, and it has a pointy end.", "POINT" },
      { "emote", "points a long finger at %t and whispers a hex under the breath. \"Bwonsamdi is already counting you.\"" },
    },
    grim = {
      { "emote", "grips the axe, the crest bristling and the tusks bared. \"Now.\"" },
      { "say", "The loa watch. Make it worth their time." },
      { "emote", "fixes a cold stare on %t. \"Come. The loa say this is where you stop.\"" },
    },
    jovial = {
      { "emote", "cracks both knuckles, grinning wide, a berserk glint in the eye. \"Ha ha! Finally! I was so bored I started talking to the loa!\"", "LAUGH" },
      { "say", "For the Darkspear! Somebody bring snacks, because this is going to be fun!", "CHEER" },
      { "emote", "grins at %t and bounces on both big toes. \"Do not be scared, {pal}! It only hurts a lot!\"" },
    },
    spiritual = {
      { "say", "Loa of the Darkspear, look upon us! We fight in your name!", "ROAR" },
      { "emote", "drums both fists on the chest like the shrine drums at night. \"Bless my arm, Gonk! Bless my axe!\"" },
      { "emote", "points at %t, then lifts the juju high. \"The loa are watching, {pal}! Show them nothing but courage!\"", "POINT" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "draws a weapon and plants both feet like roots. \"Lok'tar ogar! Behind me, all of you. None will pass while I stand!\"", "ROAR" },
      { "emote", "salutes %t with the flat of the blade, then lowers it. \"Stand and face me, and let this be settled with honor.\"" },
      { "say", "I offer no mak'gora to those who ambush us. I offer only the axe." },
    },
    boisterous = {
      { "emote", "beats both fists on the chest like war drums and charges. \"FOR THE HORDE! Somebody hold my grog, this will be glorious!\"", "ROAR" },
      { "emote", "points an axe at %t and bellows with a laugh. \"You! You look sturdy, and an orc likes sturdy! Do not fall down too fast!\"", "FLEX" },
      { "say", "Hear that rumbling? That is Orgrimmar coming for you, and it brought its fists!", "ROAR" },
    },
    mystic = {
      { "emote", "whispers a name to the axe, as to an old wolf. \"Ancestors, hold this arm. The red earth is thirsty today.\"" },
      { "emote", "fixes %t with a stare, as if already seeing the end of the tale. \"I have dreamed this battle, and the wolves of the dream did not howl for you.\"" },
      { "say", "The ancestors take no side. They only watch to see which orc earns the song." },
    },
    cunning = {
      { "emote", "spins a dagger twice, catches it, and points the tip at %t. \"Mak'gora? How quaint. I prefer to win from behind.\"", "CHUCKLE" },
      { "emote", "rubs a thumb along a knuckle scar from the Shattered Hand. \"Strength is loud. Cunning is what walks home afterwards.\"" },
      { "say", "Charge in, if you like, {pal}. I will be along in the back, doing the part you will take credit for." },
    },
    grim = {
      { "emote", "draws the axe slowly and fixes a hard stare on %t. \"Lok'tar ogar. Win or fall. I have fallen before.\"" },
      { "emote", "plants both feet and lets the war drums beat in the chest. \"Grom Hellscream died for this freedom. I will not waste it.\"" },
      { "say", "No speeches. Orgrimmar sent us. We finish this." },
    },
    jovial = {
      { "emote", "cracks both knuckles and roars with laughter at %t. \"For the Horde! Come, taste an orc fist before supper!\"", "ROAR" },
      { "emote", "beats on the chest like a Warsong drum and bares tusks in a grin. \"A duel? A dozen? Whatever you bring, orcs have two fists for each!\"" },
      { "say", "Lok'tar ogar! I smell the Alliance! They smell of wet linen and worry!", "LAUGH" },
    },
    spiritual = {
      { "say", "Ancestors, witness us! Lok'tar ogar!", "ROAR" },
      { "emote", "slams both fists into the dust and rises roaring. \"Earth, give me strength! Fire, give me fury!\"", "ROAR" },
      { "emote", "points at %t and calls to the sky. \"My ancestors are watching, {pal}! Make them proud of the fight you give!\"", "POINT" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "sets both hooves and lowers the horns toward the enemy. \"The Earth Mother wants no needless blood. You leave me no choice!\"", "ROAR" },
      { "emote", "plants the hooves before %t and raises a fist to the sun. \"Face the shu'halo, and answer for your deeds!\"", "POINT" },
      { "say", "You have walked onto the Bloodhoof's plains. I am slow to anger, but I am here now!", "ROAR" },
    },
    boisterous = {
      { "emote", "stomps so hard the ground jumps and dust flies. \"WAR STOMP! Hold still while I flatten you!\"", "ROAR" },
      { "emote", "bellows at %t, horns lowered, hooves pawing. \"Come, come! I have chewed grass all day and wanted something with more fight in it!\"" },
      { "say", "Who wants a Mulgore welcome? Line up! I have two fists and a whole mesa of temper!", "FLEX" },
    },
    mystic = {
      { "emote", "murmurs a low chant, one hand raised to the sky. \"The Earth Mother turns away from this. Hear the sorrow of the land, and break.\"" },
      { "emote", "fixes a still, unblinking gaze on %t. \"The winds over the plains already know how this ends. Do you?\"" },
      { "say", "Slow to anger, say the Elder Rise. They never said what comes after." },
    },
    cunning = {
      { "emote", "lowers both horns and smiles slowly, as if the ambush were already sprung. \"You came into the tall grass looking for a fight. I came into it looking for you.\"", "POINT" },
      { "emote", "paws the ground with one hoof at %t, slow and deliberate, horns tilted toward the weak side." },
      { "say", "A centaur once taught me the best charge is the one nobody saw coming. Watch closely, {pal}." },
    },
    grim = {
      { "emote", "sets both hooves, lowers the horns, and breathes out once. \"Stand behind me. It will be quick, or it will not.\"" },
      { "emote", "fixes a flat stare on %t and stomps the earth once." },
      { "say", "For the plains. For the dead who cannot stand. Come on." },
    },
    jovial = {
      { "emote", "thumps both fists on the chest, bellowing a laugh that shakes the ground. \"Oh, you picked a tauren, did you? Let us see who dances better, {pal}!\"", "LAUGH" },
      { "emote", "grins at %t and stamps a hoof, dust flying. \"Come on, then! I have been looking forward to this since breakfast!\"" },
      { "say", "By the Earth Mother, a proper fight at last! Make some room, {pal}, and tell the drummers to hurry!", "ROAR" },
    },
    spiritual = {
      { "say", "Earth Mother, give me strength! For the shu'halo!", "ROAR" },
      { "emote", "stamps a hoof so hard the ground shakes, and lifts both fists to the sky. \"Bless this fight, Earth Mother!\"" },
      { "emote", "points at %t and lowers the horns. \"The Earth Mother is watching, {pal}! Fight with honor!\"", "POINT" },
    },
  },
  Scourge = {
    honorable = {
      { "say", "Stand behind me, {pal}. Death has had its turn with me and left me nothing to fear.", "ROAR" },
      { "emote", "levels the blade at %t. \"I answer to no Lich King now. Come, and learn what that means.\"" },
      { "emote", "sets both feet and raises a fist in salute to the foe. \"For the Dark Lady, and for the will we won back!\"", "SALUTE" },
    },
    boisterous = {
      { "emote", "cracks the neck, and the whole spine rattles audibly. \"Hear that? That is the undead cracking knuckles! Come and get it!\"", "ROAR" },
      { "emote", "points a grinning skull at %t. \"You! I have died once and it was boring! Make this exciting!\"", "POINT" },
      { "say", "Plague take you all! The Apothecaries have a better one brewing!", "ROAR" },
    },
    mystic = {
      { "emote", "lets the green light fade from the eyes, listening to the dark. \"The grave whispers that none of you will leave this field. I am only passing it along.\"" },
      { "emote", "fixes %t with an unblinking, glowing stare. \"I saw your end in the Plaguelands smoke. I am sorry it is today.\"" },
      { "say", "Death waits in every direction. I have already met it, and it is not so terrible.", "NOD" },
    },
    cunning = {
      { "emote", "sidles toward %t with a vial in each hand and a sweet smile. \"Let us settle this like Apothecaries: quietly, and with a slight burning.\"" },
      { "say", "Everyone underestimates the dead. It is my favourite advantage.", "CHUCKLE" },
      { "emote", "draws a blade sideways, hides it behind the back, and smiles. \"Come closer. The Dark Lady's agents only ever want to talk. With knives.\"" },
    },
    grim = {
      { "emote", "draws steel and fixes %t with hollow eyes. \"I have been dead once. You will not teach me anything new.\"" },
      { "say", "I owe the Lich King nothing and you less. Come.", "POINT" },
      { "emote", "plants both feet and lowers the head, unblinking, no breath stirring the chest." },
    },
    jovial = {
      { "emote", "cracks every knuckle with a sound like kindling and grins at %t. \"A fight! The best part of being dead is that there is nothing left to lose!\"" },
      { "say", "A warning, {pal}: I have no nerves, no fear, and absolutely no sense of occasion! Charge!", "ROAR" },
      { "emote", "rolls a neck held on by stitches, which makes a worrying noise, then bounces on the toes." },
    },
    spiritual = {
      { "say", "For the Forgotten Shadow, and for the Dark Lady!", "ROAR" },
      { "emote", "lifts a rusted blade and bows the head once. \"Shadow, keep my bones together for one more fight.\"", "BOW" },
      { "emote", "points a skeletal finger at %t. \"The Shadow will judge you, {pal}. I will only introduce you.\"", "POINT" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "draws the weapon in a single clean motion and plants both feet, facing %t. \"I do not hate you. But the Windshapers owe a debt, and you stand between us and its payment.\"", "ROAR" },
      { "say", "For Zephras Isle, and for every spirit that was lost! Stand behind me, {pal}!", "ROAR" },
      { "emote", "lowers the head in a brief salute to the foe, then lifts both hands, ready. \"Let this be clean and swift, as the wind is.\"" },
    },
    boisterous = {
      { "emote", "springs from a high rock and glides toward %t with both fists first. \"Heads UP! Or down! I have no wings, and I am coming either way!\"", "ROAR" },
      { "say", "Make a hole in the sky, because I am about to send you through it! Come on, {pal}, with me!", "CHEER" },
      { "emote", "whirls a weapon overhead until the feathers in the hair stand straight out. \"A gale is coming, and its name is ME!\"" },
    },
    mystic = {
      { "emote", "closes both eyes and the air around %t stills for an instant before the first blow. \"The wind has already decided how this ends. I only deliver it.\"" },
      { "say", "Skywall remembers every storm. Be still, {pal}, and let this one pass through us." },
      { "emote", "lifts a hand, and a breeze lifts every feather in the group at once. \"Hold your breath. It begins.\"" },
    },
    cunning = {
      { "emote", "snaps both hands open, and the wind curls around the fingers like a cat. \"Watch the quiet one. The loud ones are only decoration.\"" },
      { "emote", "points a feather at %t like a promise. \"You have already lost. You have just not been told.\"", "POINT" },
      { "say", "My skysight has seen where your feet will land. Come on, then.", "CHUCKLE" },
    },
    grim = {
      { "emote", "draws the weapon in a single quiet motion, eyes on %t. \"Windshapers do not boast. We finish.\"" },
      { "emote", "sets the jaw as the wind goes still around the feet. \"No spirits to ask for help. Then I will do it myself.\"" },
      { "say", "Hold the line. The sky has taken enough from us." },
    },
    jovial = {
      { "emote", "grins at %t and rolls both shoulders, feathers flaring. \"Shall we dance? Fair warning, I lead, and I never stop moving!\"", "DANCE" },
      { "emote", "whoops and bounces on the toes like a young Galestrider before a flight. \"Up and at them! The wind is in our favour and the sky is watching!\"", "CHEER" },
      { "say", "Big grin, steady hands, a good gale at the back! Today's story is going to be wonderful." },
    },
    spiritual = {
      { "say", "Winds of Skywall, lend us your strength!", "ROAR" },
      { "emote", "spreads both arms as a sudden gust rises round the feet. \"The winds are with us! Praise them, and strike!\"" },
      { "emote", "points at %t, the hair whipping in a rising wind. \"The winds are watching, {pal}. Fight well, or not at all.\"", "POINT" },
    },
  },
}
RL.RACE_LINES.SHARED.victory = {
  Troll = {
    honorable = {
      { "emote", "lowers the axe and touches a fist to the heart, quiet in the dust. \"It is done. May the fallen find Bwonsamdi merciful.\"", "SALUTE" },
      { "emote", "clasps the hand of %t. \"Well fought, and well kept. The Darkspear are proud to stand with you.\"" },
      { "say", "No cheer for a dead foe. A prayer to the loa for the living, and rum for later.", "NOD" },
    },
    boisterous = {
      { "emote", "leaps onto a rock and pounds both fists on the chest. \"WHO is the finest troll to ever swing an axe? Do not answer, I know!\"", "ROAR" },
      { "emote", "hauls %t into a crushing hug, spinning in a circle. \"We WON, {pal}! Sing! Dance! Somebody find me a fish to throw!\"" },
      { "say", "Tell the Echo Isles! Tell Sen'jin Village! Tell the whole sea! The Darkspear win again!", "CHEER" },
    },
    mystic = {
      { "emote", "kneels and lays a bone on the ground for the fallen. \"Their spirits travel on. The loa will sort the rest.\"", "KNEEL" },
      { "emote", "breathes the smoke of a small fire toward %t and smiles. \"I saw this ending in the loa's embers. It still tastes strange.\"" },
      { "say", "A fight won is a debt to the dead, {pal}. The drums will remember it long after we forget." },
    },
    cunning = {
      { "emote", "wipes a blade on a rag and counts the spoils with a smile. \"Another debt settled, Bwonsamdi. Mark it in the ledger of the dead.\"" },
      { "say", "That went exactly as foreseen. The bones never lie, and neither do I. Much.", "CHUCKLE" },
      { "emote", "tips a tusk toward %t. \"Well done, {pal}. I will not mention your mistakes. For a price.\"" },
    },
    grim = {
      { "emote", "stands over the fallen a moment, then spits for Bwonsamdi. \"Done.\"" },
      { "say", "They fell. The loa have their due.", "NOD" },
      { "emote", "nods once at %t. \"You held. The loa saw it.\"" },
    },
    jovial = {
      { "emote", "throws both arms up, whooping, tusks flashing. \"We won! Somebody pour the rum, the loa want a toast!\"", "CHEER" },
      { "say", "Ha! Did you see that? Sen'jin Village will hear this story by sunrise, and it will grow on the way!", "LAUGH" },
      { "emote", "scoops up %t and spins around in a victory dance. \"You were wonderful, {pal}!\"" },
    },
    spiritual = {
      { "emote", "dances a quick, glad step of thanksgiving, the way the Darkspear do round the shrine fire.", "CHEER" },
      { "say", "Praise the loa! Tonight the drums play for them, and the best fruit goes on the shrine." },
      { "emote", "clasps the arms of %t and lifts them high. \"The loa fought beside us, {pal}! Give them praise!\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lowers the weapon and presses a fist to the chest. \"Lok'tar ogar. The day is ours, and the fallen are not forgotten.\"", "SALUTE" },
      { "emote", "grips the forearm of %t. \"You fought like the Warsong of old. I am proud to stand beside you.\"", "NOD" },
      { "say", "A clean win is no reason for boasting. It is a reason to thank the ancestors." },
    },
    boisterous = {
      { "emote", "throws both arms to the sky and roars until the dust shakes. \"Did you see that?! Tell the Warchief! Tell the Alliance! Tell the boars!\"", "ROAR" },
      { "emote", "hoists %t onto a shoulder and marches around the field. \"Make way for the champion of the Horde! Grog for everyone, and the first mug is theirs!\"", "CHEER" },
      { "say", "HA! They came for a battle and left with a lesson! Pour the grog, the drums are still warm!", "LAUGH" },
    },
    mystic = {
      { "emote", "kneels and presses a palm to the blood-dark ground. \"The earth drinks, and the ancestors sleep easier. Listen, {pal}, they are singing.\"" },
      { "emote", "looks to %t, then up at the empty sky. \"It went as the ancestors' smoke said it would. You stood where you were meant to stand.\"" },
      { "say", "The old shamans of Draenor said every battle ends twice: on the field, and in the dream." },
    },
    cunning = {
      { "emote", "wipes a blade on a fallen banner and winks at %t. \"Lok'tar ogar. The Horde takes the glory. I take the loot.\"", "CHUCKLE" },
      { "emote", "checks the fallen for pouches with a quick, practised hand. \"Call it salvage, Horde style. The dead will not need it.\"" },
      { "say", "The Warsong called it a fair fight. I called it an arrangement in my favour." },
    },
    grim = {
      { "emote", "lowers the axe and gives %t a long, silent nod. \"It is done. Count the clan's own before you cheer, Lok'tar.\"", "NOD" },
      { "emote", "wipes the axe on the grass and looks over the field. \"We live. That is all the war owes the Horde.\"" },
      { "say", "Grom Hellscream bled for a day like this. I do not take it lightly." },
    },
    jovial = {
      { "emote", "hoists %t onto a shoulder and spins around. \"Lok'tar ogar! Hah! Who is thirsty? I am thirsty!\"", "CHEER" },
      { "emote", "roars with laughter and pounds a fist on the chest. \"That was a proper brawl! My ancestors are cheering in the clouds!\"" },
      { "say", "Roast boar for everyone, and the first slice goes to whoever bled the most!", "LAUGH" },
    },
    spiritual = {
      { "emote", "kneels in the dust and lays the weapon flat before the ancestors. \"For you. All of it.\"", "KNEEL" },
      { "say", "Lok'tar ogar! The ancestors fought beside us today. Pour the grog and praise them!", "CHEER" },
      { "emote", "clasps the arm of %t and raises it high. \"The ancestors saw your courage, {pal}. Praise be!\"", "BOW" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lays a palm upon the earth and lowers the horns toward the fallen. \"Rest, foe. The Earth Mother takes you as she takes us all.\"", "BOW" },
      { "emote", "clasps the forearm of %t. \"Well fought. The Bloodhoof will sing of this day.\"" },
      { "say", "We took no more than the day required. May the ancestors judge us fairly, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "throws both fists to the sky and bellows so loudly that a harpy falls off a distant crag. \"HA! Did you see that? Tell Thunder Bluff this was a good Hunt!\"", "CHEER" },
      { "emote", "hoists %t onto a shoulder and spins in a circle. \"We won! We WON! Somebody roast a boar for the whole herd!\"" },
      { "say", "That was a proper fight! My horns are still ringing and I want another!", "LAUGH" },
    },
    mystic = {
      { "emote", "stands still as the dust settles, head bowed, then breathes out slowly. \"The song of the fight fades. Only the grass remains, and the grass forgives.\"" },
      { "emote", "draws a slow circle in the air above %t and lets it fall. \"The spirits are satisfied. The wind carries the quarrel away over the plains.\"" },
      { "say", "A win is only the moment the dream changes. Listen, the Earth Mother is already turning the page." },
    },
    cunning = {
      { "emote", "straightens, dusts both hands, and smiles slowly at the empty field. \"They fell for it, {pal}. They always do. A tauren is only slow if you let them think so.\"" },
      { "emote", "inclines a horn toward %t and counts the spoils on slow fingers." },
      { "say", "The centaur will tell it as a defeat. I will tell it as a bargain that went my way.", "CHUCKLE" },
    },
    grim = {
      { "emote", "stands over the fallen a long moment, then lowers the horns in respect. \"It is done. Tell the shamans to say the words.\"", "NOD" },
      { "emote", "lays a hand on the shoulder of %t, saying nothing, a hoof still planted in the dust." },
      { "say", "We stand. The Earth Mother will take the rest. Count your wounds, {pal}.", "SALUTE" },
    },
    jovial = {
      { "emote", "bursts into a rumbling laugh and swings a fist in the air. \"Did you see that? Tell it at every fire from Mulgore to the Barrens, {pal}!\"", "CHEER" },
      { "emote", "slaps %t on the back, nearly knocking them flat, and roars with laughter. \"Nicely done! The drums will be playing tonight!\"" },
      { "say", "A fine fight, a fine day, and a fine appetite! Who wants a feast, {pal}? The first roast is on me!", "CHEER" },
    },
    spiritual = {
      { "emote", "kneels on the field and lays both palms on the earth. \"Praise the Earth Mother. We are kept.\"", "KNEEL" },
      { "say", "An'she shone on us today! Praise the Earth Mother, and let the drums sound!", "CHEER" },
      { "emote", "clasps the hands of %t. \"The Earth Mother held us both, {pal}. Praise be!\"", "BOW" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "lowers the blade and bows to the fallen foe. \"You fought as one who still held a cause. Rest now, and know the Forsaken will not desecrate you.\"", "BOW" },
      { "emote", "clasps the shoulder of %t. \"Well fought, {pal}. The dead owe the living nothing, but I owe you much today.\"" },
      { "say", "A fair victory. The soldiers of Lordaeron would have been proud, and we are proud in their place.", "SALUTE" },
    },
    boisterous = {
      { "emote", "throws both arms up, and one forearm stays up a moment after the rest comes down. \"WE WON! And I did not even die this time!\"", "CHEER" },
      { "emote", "pounds %t on the back, raising grave dust. \"Drinks all round! We cannot drink, but the floor will!\"", "LAUGH" },
      { "say", "Ha ha! The living ran and the dead stood fast! Put that in a song!", "ROAR" },
    },
    mystic = {
      { "emote", "breathes out slowly, a chill fog rising from the empty chest. \"It ended as the shadows said. They are seldom wrong, only late.\"" },
      { "emote", "inclines the head to %t. \"Another thread cut, another saved. You were the needle, {pal}.\"" },
      { "say", "Their souls pass beyond the veil now. Some will find the door. We Forsaken never did, and we still walk." },
    },
    cunning = {
      { "emote", "nods to %t, then discreetly checks a fallen pocket. \"Well fought. The spoils are shared, in the Undercity sense: I have already counted them.\"" },
      { "say", "Pity about the Alliance. Their purses were so well made, and the Undercity so in need of coin.", "CHUCKLE" },
      { "emote", "wipes the blade on a scrap of Alliance banner with a bony hand and folds it away for the Apothecaries." },
    },
    grim = {
      { "emote", "stands over the fallen, silent, then nods once at %t. \"Done. Let them lie while the dead keep watch.\"" },
      { "say", "It is quiet again. The quiet is the only thing I miss from before the plague." },
      { "emote", "sheathes the weapon and looks up at the sky, as if remembering the Lordaeron sun." },
    },
    jovial = {
      { "emote", "throws both arms up, grins at %t, and catches a rib that flew loose. \"We won! Somebody put that in the Apothecaries' records!\"" },
      { "say", "Ha! That was diverting! I have not felt this lively since Deathknell!", "CHEER" },
      { "emote", "performs a stiff victory dance that clicks from the ankles up, bones and all.", "DANCE" },
    },
    spiritual = {
      { "emote", "kneels among the fallen and bows the head. \"Praise the Shadow. We stand, and they do not.\"", "KNEEL" },
      { "say", "The Forgotten Shadow was with us today! Praise it, all of you, even the breathing ones!", "CHEER" },
      { "emote", "clasps the hand of %t with cold fingers. \"The Shadow kept us both, {pal}. Give it praise.\"", "BOW" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lowers the weapon and bows to %t in thanks for a battle fought well. \"You stood firm, and none of us fell alone. That is what a Windshaper's company is for.\"", "SALUTE" },
      { "say", "The sky is a little clearer for what we did today, {pal}. Rest, and be proud.", "NOD" },
      { "emote", "wipes the brow, straightens, and turns a long, respectful look on the fallen foe. \"May the winds forgive what we had to do.\"" },
    },
    boisterous = {
      { "emote", "leaps onto a boulder and drags %t up beside it, raising their arm high. \"VICTORY! They will sing about this on Zephras Isle! Loudly! And badly!\"", "CHEER" },
      { "say", "Did you see that, {pal}? I did, because I was the one doing it! Ha! Drinks are on whoever is not me!", "LAUGH" },
      { "emote", "flips the feathered hair back with a swagger and thumps both fists against the chest. \"Sky-high, every one of you!\"", "FLEX" },
    },
    mystic = {
      { "emote", "stands very still amid the quiet and listens to the dust settle around %t. \"Hear that? The air is easier now. It thanks us.\"" },
      { "emote", "scatters a pinch of dust on the breeze and watches it rise. \"For those who did not make it. The wind will carry them on.\"" },
    },
    cunning = {
      { "emote", "sketches a small, mocking bow to %t, a feather drifting down. \"Exactly as planned. If anyone asks, I was lucky. Do not ask.\"", "BOW" },
      { "emote", "slips a hand into the sleeve and smiles at the still sky. \"A clean win, and the winds did not charge a thing.\"" },
      { "say", "They never saw the second plan. A Windshaper always brings a second plan.", "CHUCKLE" },
    },
    grim = {
      { "emote", "wipes the weapon on a scrap of cloth and looks to %t, wind tugging the feathers. \"It is done. Count the living.\"", "NOD" },
      { "emote", "stands in the quiet, the wind stirring the feathers. \"We won. The spirits did not see it. Remember it for them.\"" },
      { "say", "One less thing that wants us dead. Stay sharp; the sky is still full of them." },
    },
    jovial = {
      { "emote", "throws both arms skyward, spins once laughing, then claps %t on the shoulder. \"We did it! Did you see me? No? Then I shall tell it three times!\"", "CHEER" },
      { "emote", "flops onto the dust, giggling, feathers everywhere. \"Marvelous! Valanaar will not believe a word of this.\"" },
      { "say", "Sky-high work, everyone! Someone find me water, or a song, or both!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "kneels and lifts both open palms to the sky. \"Praise the winds. We are still standing.\"", "KNEEL" },
      { "say", "The wind spirits fought beside us today! I felt them, I am sure of it! Praise be!", "CHEER" },
      { "emote", "clasps the hands of %t as the breeze stirs round them both. \"The winds kept us, {pal}. Give them praise.\"", "BOW" },
      { "say", "A victory is only a wind that blew our way, {pal}. Be grateful it did, and quiet." },
    },
  },
}
-- Grats (the Director, 17 Dec): as many as Thanks has, race by race and voice by voice. Short: a grats is quick.
RL.RACE_LINES.SHARED.grats = {
  Troll = {
    honorable = {
      { "emote", "touches a tusk, then the heart, the Darkspear way. \"Well earned, {pal}. Sen'jin would be proud.\"", "BOW" },
      { "emote", "bows to %t, tusks low. \"The Darkspear honor what you have done today.\"", "BOW" },
      { "say", "A deed for the fire stories on the Echo Isles. Congratulations.", "SALUTE" },
    },
    boisterous = {
      { "emote", "beats both fists on the chest like a war drum. \"GRATS! Somebody wake the loa, they will want to hear this!\"", "ROAR" },
      { "emote", "swings %t round in a circle, cackling. \"The whole Echo Isles is going to hear about you!\"", "CHEER" },
      { "say", "Ha! That deserves a feast and a whole night of drums!", "CHEER" },
    },
    mystic = {
      { "emote", "rattles a string of bones and grins at what they say. \"The loa told me this was coming.\"", "CHUCKLE" },
      { "emote", "draws a small spiral of ash on the brow of %t. \"A mark of good fortune. The loa are watching you now.\"", "CONGRATULATE" },
      { "say", "The smoke on the Echo Isles rose straight this morning. Now I know why. Congratulations.", "NOD" },
    },
    cunning = {
      { "emote", "flicks a knucklebone to %t. \"For luck. You will need more of it, now that people are watching.\"", "CHUCKLE" },
      { "say", "Grats, {pal}. Bwonsamdi always collects, so enjoy it while it is yours.", "LAUGH" },
      { "emote", "taps a tusk and smiles slowly. \"Well done. I knew you were worth knowing.\"", "NOD" },
    },
    grim = {
      { "emote", "gives a slow nod, tusks barely moving. \"Grats. Bwonsamdi can wait for you a while longer.\"", "NOD" },
      { "say", "Good. The loa do not give much away. Hold on to it.", "NOD" },
      { "emote", "taps %t once on the shoulder. \"Earned. Now stay alive.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "breaks into a Darkspear dance, tusks flashing. \"GRATS! The loa love a party!\"", "DANCE" },
      { "emote", "throws an arm round %t, laughing. \"Look at you! The Echo Isles never saw anything so fine!\"", "CHEER" },
      { "say", "Grats, {pal}! I am bringing fruit to the shrine for this one!", "CHEER" },
    },
    spiritual = {
      { "say", "Praise the loa! They smiled on you today, {pal}!", "CHEER" },
      { "emote", "lifts the juju at the belt to the sky. \"The loa saw your good fortune. Sing them a little song for it.\"", "CONGRATULATE" },
      { "emote", "bows deep to %t, tusks near the ground. \"Blessed by the loa. I will leave an offering in your name.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "slams a fist to the chest in salute. \"Lok'tar. The clans will speak your name with respect.\"", "SALUTE" },
      { "emote", "grips the forearm of %t, warrior to warrior. \"Well earned. Your ancestors stand taller today.\"", "SALUTE" },
      { "say", "A worthy deed. I will tell it at the fire in Orgrimmar, and tell it true.", "BOW" },
    },
    boisterous = {
      { "emote", "pounds the nearest table until the mugs jump. \"GRATS! Grog for the hero, and grog for me!\"", "ROAR" },
      { "emote", "hauls %t into a crushing hug. \"Look at this one! The drums of Orgrimmar should be beating for you!\"", "CHEER" },
      { "say", "HA! Somebody roast a boar! This calls for a feast in Durotar!", "CHEER" },
    },
    mystic = {
      { "emote", "lets a pinch of red dust fall on the wind. \"The ancestors whispered of this. They are pleased, {pal}.\"", "NOD" },
      { "emote", "looks long at %t, then nods. \"The spirits of Draenor would know your name now.\"", "BOW" },
      { "say", "The smoke over the clan fires turned gold last night. Now I see what it meant.", "CONGRATULATE" },
    },
    cunning = {
      { "emote", "slaps %t on the back and lowers the voice. \"Well done. Now, about that favor you owe me.\"", "CHUCKLE" },
      { "say", "Grats. In Orgrimmar, good fortune draws friends and thieves alike. Keep it close.", "NOD" },
      { "emote", "bares a tusk in a sly grin. \"I bet on you, {pal}. The bookmaker in the Drag owes me now.\"", "LAUGH" },
    },
    grim = {
      { "emote", "nods once, arms crossed. \"Grats. The ancestors saw. That is enough.\"", "NOD" },
      { "say", "Well done. Do not boast. Boasting gets orcs killed.", "NOD" },
      { "emote", "grunts at %t, a short nod. \"Good. Strength and honor.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "pounds a fist on the chest, laughing. \"GRATS! Lok'tar! Pour the grog!\"", "CHEER" },
      { "emote", "lifts %t onto a shoulder. \"Make way! A champion of the Horde, coming through!\"", "CHEER" },
      { "say", "Ha! My ancestors are cheering in the clouds for you, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "Praise the ancestors! They guided your hand, {pal}!", "CHEER" },
      { "emote", "kneels and touches the earth. \"Ancestors, see what this one has done. Bless them for it.\"", "KNEEL" },
      { "emote", "clasps the arm of %t and raises it high. \"The ancestors honor you today. Praise be!\"", "CHEER" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lowers the horns in a slow, respectful bow. \"The Earth Mother saw your deed. So did I.\"", "BOW" },
      { "emote", "places a heavy hand on the shoulder of %t. \"Well earned. The Bloodhoof would be proud to call you kin.\"", "SALUTE" },
      { "say", "A deed worthy of the elders' fire in Thunder Bluff. Congratulations.", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "stamps both hooves until the ground shakes. \"GRATS! Beat the drums, the whole herd should hear!\"", "ROAR" },
      { "emote", "scoops %t up and spins around. \"Look at you! Mulgore never saw a finer sight!\"", "CHEER" },
      { "say", "Ha! Roast a kodo! No, roast two! This deserves it!", "LAUGH" },
    },
    mystic = {
      { "emote", "lifts a hand to the wind and smiles. \"An'she shone a little brighter today. Now I know why.\"", "NOD" },
      { "emote", "traces a small circle of blessing above %t. \"The spirits of the plains walk beside you now.\"", "CONGRATULATE" },
      { "say", "The dream told me something good was coming your way. I am glad it came.", "BOW" },
    },
    cunning = {
      { "emote", "flicks an ear and smiles slowly. \"Well done. Slow and steady takes the prize, as I always say.\"", "CHUCKLE" },
      { "say", "Most think a tauren never notices a thing. I notice everything. Congratulations, {pal}.", "NOD" },
      { "emote", "leans close to %t. \"Grats. If the goblins in Ratchet hear of this, they will want a cut. Say nothing.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "nods slowly, horns dipping once. \"Grats. The Earth Mother gives, and she takes. Enjoy it.\"", "NOD" },
      { "say", "Well done. Now rest. The plains will test you again soon.", "NOD" },
      { "emote", "rests a hand on the shoulder of %t a moment. \"Earned. Do not waste it.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "laughs a deep, rumbling laugh and claps. \"GRATS! The drums will play all night for this!\"", "APPLAUD" },
      { "emote", "slaps %t on the back, nearly knocking them flat. \"Look at you! Mulgore is proud!\"", "CHEER" },
      { "say", "A feast! A feast for my friend! Grats, {pal}!", "CHEER" },
    },
    spiritual = {
      { "say", "Praise the Earth Mother! She blessed you today, {pal}!", "CHEER" },
      { "emote", "kneels and lays both palms on the earth. \"Mother, thank you for the gift you gave my friend.\"", "KNEEL" },
      { "emote", "clasps the hands of %t. \"An'she and Mu'sha both smile on you. Praise be!\"", "BOW" },
      { "say", "Every good gift comes up from the earth, {pal}. Praise her with me.", "CONGRATULATE" },
      { "emote", "lifts both hands to the sky and sings a short song of praise for a friend's good fortune.", "CHEER" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "inclines the head with a soldier's stiff courtesy. \"Well earned. Lordaeron would have honored you for it.\"", "BOW" },
      { "emote", "clasps the shoulder of %t with cold fingers. \"Congratulations. The Forsaken remember those who earn their way.\"", "SALUTE" },
      { "say", "A worthy deed. The Dark Lady values those who rise. Rise further, {pal}.", "SALUTE" },
    },
    boisterous = {
      { "emote", "claps so hard a finger nearly flies off. \"GRATS! I would toast you, but the ale runs straight through me!\"", "APPLAUD" },
      { "emote", "throws a bony arm round %t. \"Look at this one! The whole Undercity should hear!\"", "CHEER" },
      { "say", "Ha! Even the dead are cheering for you! Well, I am. That counts.", "LAUGH" },
    },
    mystic = {
      { "emote", "breathes out a thin, cold mist. \"The shadows whispered your name today. Kindly, for once.\"", "NOD" },
      { "emote", "leans toward %t, hollow eyes glinting. \"A rare thing in the Undercity: a good omen. You are it.\"", "BOW" },
      { "say", "Fortune is fickle with the living. Hold this one tightly, {pal}.", "CONGRATULATE" },
    },
    cunning = {
      { "emote", "rubs bony fingers together. \"Congratulations. The Apothecaries would pay well to know your secret.\"", "CHUCKLE" },
      { "say", "Grats. Spend it quickly. The Undercity has a way of taking things back.", "LAUGH" },
      { "emote", "gives %t a slow, knowing nod. \"Well done. I will be sure to stay on your good side. For now.\"", "NOD" },
    },
    grim = {
      { "say", "Grats. Enjoy it while you still have a pulse.", "NOD" },
      { "emote", "nods once, jaw creaking. \"Congratulations. Death will not care, but I do. A little.\"", "NOD" },
      { "emote", "lifts a hand to %t, briefly. \"Well done. Now keep breathing. It suits you.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "does a stiff little jig that clicks from the ankles up. \"GRATS! I have not felt this lively since Deathknell!\"", "DANCE" },
      { "emote", "slaps %t on the back, raising a puff of grave dust. \"Well done! The best news the Undercity has heard in years!\"", "CHEER" },
      { "say", "Ha! Grats, {pal}! I laughed so hard my jaw nearly fell off!", "LAUGH" },
    },
    spiritual = {
      { "say", "Praise the Forgotten Shadow! It smiled on you today, {pal}!", "CHEER" },
      { "emote", "kneels in the shadows and bows the head. \"Shadow, keep this good fortune safe for my friend.\"", "KNEEL" },
      { "emote", "clasps the hand of %t with cold fingers. \"The Shadow blesses you, {pal}. Give it praise.\"", "BOW" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "bows low, feathers stirring. \"Well earned. Zephras Isle will hear your name on the wind.\"", "BOW" },
      { "emote", "touches two fingers to the brow and offers them to %t. \"A Windshaper's salute. You have earned it.\"", "SALUTE" },
      { "say", "A fine deed, {pal}. May the winds carry word of it far.", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "leaps onto the nearest crate and whoops. \"GRATS! Sky-high, every bit of it!\"", "CHEER" },
      { "emote", "drags %t up beside it and raises their arm high. \"Look at this one! They will sing of it on Zephras Isle!\"", "CHEER" },
      { "say", "Ha! Somebody fetch a drum and a cask! We are celebrating, {pal}!", "LAUGH" },
    },
    mystic = {
      { "emote", "lifts a feather and lets it ride the breeze. \"The winds turned your way today. I felt it.\"", "NOD" },
      { "emote", "breathes softly toward %t, as if handing over a little wind. \"For luck. The sky is watching you now.\"", "CONGRATULATE" },
      { "say", "The clouds over Shadowgale parted this morning. Now I know who for.", "BOW" },
    },
    cunning = {
      { "emote", "sketches a small, mocking bow, a feather drifting down. \"Congratulations. I would have done it faster, of course.\"", "BOW" },
      { "say", "Grats, {pal}. Good fortune is like the wind. Catch it while it blows.", "CHUCKLE" },
      { "emote", "winks at %t. \"Well done. Remember who cheered first when you are famous.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "nods, wind tugging the feathers. \"Grats. Winds change. Enjoy this one.\"", "NOD" },
      { "say", "Well done. The sky gives little for free. You paid for this.", "NOD" },
      { "emote", "gives %t a short nod. \"Earned. Fly carefully.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "spins once, laughing, feathers everywhere. \"GRATS! That is sky-high news!\"", "DANCE" },
      { "emote", "claps %t on the shoulder. \"Did you see that? I did! Grats, {pal}!\"", "CHEER" },
      { "say", "Grats! Someone find me a song, a drink and a very tall cliff to shout it from!", "LAUGH" },
    },
    spiritual = {
      { "say", "Praise the winds! They lifted you up today, {pal}!", "CHEER" },
      { "emote", "kneels and lifts both open palms to the sky. \"Winds, thank you for blessing my friend.\"", "KNEEL" },
      { "emote", "clasps the hands of %t as the breeze stirs round them both. \"The winds bless you, {pal}. Give them praise.\"", "BOW" },
    },
  },
}
RL.RACE_LINES.SHARED.wish = {
  Troll = {
    honorable = {
      { "emote", "touches the juju charm at the belt and bows slightly. \"May the loa send worthy spoils to the Darkspear today.\"", "BOW" },
      { "say", "Fair fortune and clean juju to us all, {pal}. May the loa watch over our rolls.", "SALUTE" },
      { "emote", "offers %t a respectful nod, tusks gleaming. \"Good juju follow your roll today, {pal}.\"", "NOD" },
    },
    boisterous = {
      { "emote", "rattles a fistful of carved bone dice loud enough to wake the Echo Isles. \"COME ON, LOA! DROP THE GOOD STUFF!\"", "CHEER" },
      { "say", "Ha! Put some good juju on that chest! Big loot and hundred rolls all night!", "LAUGH" },
      { "emote", "slaps %t on the back and grins wide. \"May the loa load your dice with pure Darkspear luck!\"", "CHEER" },
    },
    mystic = {
      { "emote", "casts three carved knucklebones across the palm and studies how they settle. \"The loa lean kindly today.\"", "NOD" },
      { "say", "The juju hums warm before the chest opens. Ask the loa softly and see what answers." },
      { "emote", "traces a faint spiral of luck in the air before %t. \"The loa see your wish, {pal}.\"", "BOW" },
    },
    cunning = {
      { "emote", "gives a lucky charm at the belt a quick tap and smirks. \"Come on, loa. Drop the shiny one while nobody is looking.\"", "CHUCKLE" },
      { "say", "Good juju beats fair odds every time, {pal}. Here is hoping the boss brought something pricey." },
      { "emote", "flicks a lucky knucklebone toward %t with a wink. \"Roll high, {pal}. Split the juju with me later.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "stares down at a cracked bone charm. \"Bwonsamdi laughs at my rolls. Maybe the other loa are listening today.\"", "NOD" },
      { "say", "Good juju is rare in the jungle. Still, I hope the boss drops something worth carrying." },
      { "emote", "gives %t a short, dry nod. \"May the loa treat your roll better than mine.\"", "NOD" },
    },
    jovial = {
      { "emote", "shakes a beaded juju charm and grins, tusks flashing. \"Good juju! Come on, shiny drop!\"", "CHEER" },
      { "say", "Blow on the bones and ask the loa nice, {pal}! Today smells like big loot!", "LAUGH" },
      { "emote", "taps a lucky charm against the shoulder of %t. \"Sharing my best Echo Isles juju with you!\"", "CHUCKLE" },
    },
    spiritual = {
      { "emote", "kneels and lifts a woven juju talisman toward the sky. \"Loa, hear our prayer and bless our bounty.\"", "KNEEL" },
      { "say", "May the loa pour good juju over our rolls and reward our faithful hearts, {pal}.", "BOW" },
      { "emote", "bows the head toward %t, hands folded over a charm. \"May the loa answer your wish today.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "strikes a fist to the chest and looks skyward. \"Ancestors, grant us worthy spoils for an honest fight.\"", "SALUTE" },
      { "say", "May the ancestors favor our rolls today, {pal}. Strength, honor, and a fair share of loot.", "NOD" },
      { "emote", "grips the forearm of %t firmly. \"May the ancestors guide your roll to victory.\"", "SALUTE" },
    },
    boisterous = {
      { "emote", "shakes two heavy bone dice like a battle rattle. \"ANCESTORS! DROP AN AXE WORTH SINGING ABOUT IN ORGRIMMAR!\"", "CHEER" },
      { "say", "Ha! Fortune favors the loudest clan! Roll big and bring home the war spoils!", "LAUGH" },
      { "emote", "claps %t on the shoulder with a booming laugh. \"Roll a hundred and make the clans proud!\"", "CHEER" },
    },
    mystic = {
      { "emote", "lets a pinch of red Durotar dust drift across the wind. \"The ancestors stir. Fortune is near.\"", "NOD" },
      { "say", "The old spirits over Orgrimmar remember those who ask with steady hearts. Wish well, {pal}." },
      { "emote", "inclines the head toward %t. \"The ancestors watch your hands today. May the spoils answer.\"", "BOW" },
    },
    cunning = {
      { "emote", "rattles carved bone dice behind one hand and grins. \"Learned this throw in the Drag. Come on, big drop.\"", "CHUCKLE" },
      { "say", "A sharp orc never leaves battle spoils entirely to chance, {pal}. Still, a little luck helps." },
      { "emote", "winks at %t with a sly grin. \"Good luck on the roll. I already backed you in Orgrimmar.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "crosses both arms and eyes the loot. \"The red sands teach patience. Still, drop something useful.\"", "NOD" },
      { "say", "The ancestors owe us nothing, {pal}. Wish for luck if you like, then earn the rest." },
      { "emote", "gives %t a curt salute. \"Good luck. May the spoils serve you well.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "blows on both fists and grins, tusks wide. \"Come on, Orgrimmar luck, do not fail me now!\"", "CHUCKLE" },
      { "say", "Ha! Wishing for big spoils and bigger rolls, {pal}! Let the ancestors cheer us on!", "CHEER" },
      { "emote", "nudges %t with an encouraging grin. \"Good luck! Win that drop and drinks in Durotar are on you!\"", "LAUGH" },
    },
    spiritual = {
      { "emote", "kneels and presses one palm to the ground. \"Ancestors of the clans, bless our path with bounty.\"", "KNEEL" },
      { "say", "I pray to the ancestors for good fortune and worthy rewards for every soul here, {pal}.", "BOW" },
      { "emote", "bows respectfully to %t. \"May the ancestors watch over your wish and bless your roll.\"", "BOW" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lowers the horns in quiet respect beneath the sky. \"May the Earth Mother grant fair bounty to us all.\"", "BOW" },
      { "say", "May the stars over Thunder Bluff shine kindly on our fortune today, {pal}.", "NOD" },
      { "emote", "rests a steady hand on the shoulder of %t. \"Walk in good fortune today, {pal}.\"", "SALUTE" },
    },
    boisterous = {
      { "emote", "stamps a hoof once and laughs loud. \"Come on, big treasure! Give us a tale for Thunder Bluff!\"", "CHEER" },
      { "say", "Ha! Shake the earth and shake the dice! May the plains bring us a mighty drop!", "LAUGH" },
      { "emote", "claps %t warmly on the back. \"Good luck! Roll high enough to rattle the totems!\"", "CHEER" },
    },
    mystic = {
      { "emote", "lifts open palms to the breeze and watches the light. \"An'she and Mu'sha turn kindly toward our wish.\"", "NOD" },
      { "say", "The stars over Mulgore align in quiet circles. Hold your wish steady and let fortune arrive." },
      { "emote", "traces a gentle blessing in the air for %t. \"May the plains carry good fortune to your hands.\"", "BOW" },
    },
    cunning = {
      { "emote", "flicks an ear and smiles slowly. \"Patience catches the best loot in Mulgore. A lucky roll helps too.\"", "CHUCKLE" },
      { "say", "Let the loud ones shout at the chest. A quiet wish often walks away with the prize, {pal}." },
      { "emote", "leans toward %t with a knowing smile. \"Good luck on that drop. Keep it quiet if you win big.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "dips the horns once in dry resignation. \"The plains give what they will. Still, I hope it is worth the climb.\"", "NOD" },
      { "say", "Luck drifts like Mulgore mist, {pal}. Wish for a clean drop, and brace if the wind turns." },
      { "emote", "gives %t a calm, steady nod. \"Good fortune to you. Hold it tight if it comes.\"", "NOD" },
    },
    jovial = {
      { "emote", "chuckles a warm, rumbling laugh and clasps both hands. \"Come on, lucky stars of Mulgore!\"", "CHUCKLE" },
      { "say", "Wishing good luck to the whole herd today! May the Earth Mother drop something wonderful!", "CHEER" },
      { "emote", "gives %t a gentle pat on the shoulder. \"Good luck, {pal}! May your roll soar higher than Thunder Bluff!\"", "CHEER" },
    },
    spiritual = {
      { "emote", "kneels and lays both palms on the earth. \"Earth Mother, bless our hands and grant us kind fortune.\"", "KNEEL" },
      { "say", "May the Earth Mother and the watchful stars answer our prayers with bounty today, {pal}.", "BOW" },
      { "emote", "bows the horns gently toward %t. \"May the Earth Mother smile on your wish and bless your roll.\"", "BOW" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "inclines the head with stiff courtesy. \"May dark fortune tip the scales in our favor today.\"", "BOW" },
      { "say", "Good fortune to our company, {pal}. Even the Undercity respects a well-won prize.", "SALUTE" },
      { "emote", "offers %t a crisp salute with cold fingers. \"May luck stand beside you when the spoils fall.\"", "SALUTE" },
    },
    boisterous = {
      { "emote", "rattles a pair of bony knuckles like tavern dice and cackles. \"COME ON, LOOT! GIVE ME SOMETHING WORTH DIGGING UP!\"", "LAUGH" },
      { "say", "Ha! I did not climb out of the grave to roll single digits! Bring on the shiny purple!", "CHEER" },
      { "emote", "claps %t on the shoulder in a puff of grave dust. \"Good luck! Roll high enough to wake Tirisfal!\"", "CHEER" },
    },
    mystic = {
      { "emote", "exhales a faint curl of cold mist over the palm. \"The shadows whisper of a rare turn in fortune.\"", "NOD" },
      { "say", "Fortune lingers around old tombs when called properly. Speak your wish and watch the dark." },
      { "emote", "tilts the head toward %t, eyes glowing faintly. \"May the shadows bend the odds your way today.\"", "BOW" },
    },
    cunning = {
      { "emote", "rolls a polished knucklebone across the fingers and smirks. \"Undercity luck: never fair, always useful.\"", "CHUCKLE" },
      { "say", "Here is hoping the boss carries something worth fencing in the Undercity, {pal}." },
      { "emote", "winks at %t with a crooked grin. \"Good luck on the roll. Try not to let the Apothecaries tax it.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a hollow, rattling sigh. \"Already died once. Surely my loot luck cannot sink any lower.\"", "NOD" },
      { "say", "Fortune rarely visits Tirisfal, {pal}. Still, I would not turn down a decent drop for once." },
      { "emote", "gives %t a stiff, dry nod. \"Good luck. Enjoy the drop while you still have warm hands.\"", "NOD" },
    },
    jovial = {
      { "emote", "blows on bony fingers and rattles them for luck. \"Come on, lucky bones, bring home the treasure!\"", "CHUCKLE" },
      { "say", "Ha! Wishing for a drop so good it puts a grin back on every skull in the Undercity!", "LAUGH" },
      { "emote", "taps %t lightly on the arm with a cheerful grin. \"Good luck, {pal}! May your roll be lively!\"", "CHEER" },
    },
    spiritual = {
      { "emote", "kneels quietly in the shadow and bows the head. \"Forgotten Shadow, grant us favor and hidden bounty.\"", "KNEEL" },
      { "say", "May the Forgotten Shadow bless our persistence and guide worthy spoils into our hands, {pal}.", "BOW" },
      { "emote", "bows slowly toward %t. \"May the Shadow watch over your wish and grant you fortune.\"", "BOW" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "bows smoothly, feathers catching the breeze. \"May fair tailwinds carry good fortune to our company.\"", "BOW" },
      { "say", "Clear skies and high rolls to us all, {pal}. May the winds favor worthy hands.", "SALUTE" },
      { "emote", "touches two fingers to the brow in salute to %t. \"Fair winds and high fortune on your roll.\"", "SALUTE" },
    },
    boisterous = {
      { "emote", "tosses a bright feather skyward and whoops. \"WIND AT OUR BACKS! DROP US SOMETHING SKY-HIGH!\"", "CHEER" },
      { "say", "Ha! Let the storm blow the best loot straight into our packs! Roll for the clouds, {pal}!", "LAUGH" },
      { "emote", "claps %t on the shoulder, feathers ruffling. \"Good luck! Soar straight to a hundred on that roll!\"", "CHEER" },
    },
    mystic = {
      { "emote", "holds a slender feather to the breeze and watches it lift. \"The high winds shift toward good fortune.\"", "NOD" },
      { "say", "The currents above Zephras Isle whisper when rare spoils draw near. Make your wish on the wind." },
      { "emote", "breathes a gentle gust toward %t. \"May a kind tailwind guide the right drop into your hands.\"", "BOW" },
    },
    cunning = {
      { "emote", "twirls a gilt feather between two fingers with a smirk. \"Catch the right updraft and the best loot lands first.\"", "CHUCKLE" },
      { "say", "Fair winds are lovely, {pal}, especially when they blow the purple loot right into my pack." },
      { "emote", "winks at %t as a feather drifts down. \"Good luck on the roll. Fly fast if you win the big one.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "watches the clouds tighten and nods once. \"Winds turn cold fast. Still, may today bring one fair drop.\"", "NOD" },
      { "say", "The high skies hand out few favors, {pal}. Wish for a tailwind, and keep both feet ready." },
      { "emote", "gives %t a brief, steady nod. \"Good luck. May the storm spare your roll.\"", "NOD" },
    },
    jovial = {
      { "emote", "fluffs the feathers and grins bright. \"Fair winds and lucky rolls, everybody! Come on, shiny loot!\"", "CHEER" },
      { "say", "Send a wish up into the blue sky, {pal}! Today feels bright enough for a golden drop!", "LAUGH" },
      { "emote", "taps %t cheerfully on the shoulder. \"Wishing you Zephras tailwinds and a sky-high roll!\"", "CHEER" },
    },
    spiritual = {
      { "emote", "kneels with open palms lifted toward the breeze. \"Winds of the high sky, bless our road with bounty.\"", "KNEEL" },
      { "say", "I lift a prayer to the winds for gentle fortune and a blessed drop for every friend here.", "BOW" },
      { "emote", "bows the head to %t as the air stirs softly. \"May the winds answer your wish with grace.\"", "BOW" },
    },
  },
}
RL.RACE_LINES.SHARED.rest = {
  Troll = {
    honorable = {
      { "emote", "rests a spear across the knees and nods calmly. \"Even on the Echo Isles, a warrior stops for cool water, {pal}.\"", "NOD" },
      { "say", "Take a quiet pause, everyone. Sen'jin taught the Darkspear that steady breath wins long fights." },
      { "emote", "offers %t an unhurried nod, tusks gleaming softly. \"Drink up and rest easy, {pal}. No rush at all.\"", "NOD" },
    },
    boisterous = {
      { "emote", "flops onto a flat rock and grins wide, tusks flashing. \"Break time! Somebody crack the jungle rum!\"", "CHEER" },
      { "say", "HA! Take five, folks! Even the loudest drums in Sen'jin Village pause for a fresh mug!", "WAVE" },
      { "emote", "waves a long arm cheerfully at %t. \"No rush, {pal}! Catch your breath and grab a drink!\"" },
    },
    mystic = {
      { "emote", "settles cross-legged and lets the smoke from a small charm drift slow. \"The loa favor a calm breather.\"" },
      { "say", "Let the tide come back in, {pal}. Drink and rest while the jungle grows quiet." },
      { "emote", "inclines the head gently toward %t. \"Take your moment, {pal}. The loa are in no hurry today.\"", "NOD" },
    },
    cunning = {
      { "emote", "leans back against a shadow and twirls a carved bead lazily. \"Drink up, {pal}. Bwonsamdi can wait.\"" },
      { "say", "Smart trolls take their breather before the pull, not on the spirit road back to Sen'jin." },
      { "emote", "gives %t an easygoing wink. \"Take all the time you need, {pal}. Zero hurry on my end.\"" },
    },
    grim = {
      { "emote", "watches the tree line with steady eyes, completely unhurried. \"Sit and drink. I have watch.\"", "NOD" },
      { "say", "Catch your breath while the jungle is quiet, {pal}. We move when everyone is ready." },
      { "emote", "gives %t a brief, calm nod. \"No rush, {pal}. Top off your mana first.\"" },
    },
    jovial = {
      { "emote", "stretches both long arms overhead with a sunny grin. \"Ooh, break time! Grab a drink and chill out!\"", "WAVE" },
      { "say", "Relax, everybody! Pretend we are sitting by a warm fire on the Echo Isles with fresh fish!", "CHEER" },
      { "emote", "grins warmly at %t and pats the ground nearby. \"Take your time, {pal}! No rush at all!\"" },
    },
    spiritual = {
      { "emote", "lowers the head peacefully, hands resting over a juju charm. \"Let the loa refresh your breath, {pal}.\"" },
      { "say", "Pause a quiet heartbeat, friends. May the loa restore our mana and ease our steps.", "NOD" },
      { "emote", "offers %t a serene nod. \"Drink and be at ease, {pal}. The loa bless a gentle rest.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "plants the weapon butt in the dirt and stands easy. \"Rest and drink, {pal}. The clans never march on empty.\"", "NOD" },
      { "say", "Take a steady breather, everyone. Orgrimmar was not built in a single breathless charge." },
      { "emote", "nods firmly to %t, jaw relaxed. \"Catch your breath, {pal}. We hold the road until you are ready.\"", "NOD" },
    },
    boisterous = {
      { "emote", "pats a heavy waterskin and booms a friendly laugh. \"DRINK UP, EVERYBODY! Even Durotar boars take a nap!\"", "CHEER" },
      { "say", "Ha! Stretch those shoulders and grab a mug, {pal}! The next fight can wait five minutes!", "WAVE" },
      { "emote", "gives %t a big encouraging grin. \"No hurry at all, {pal}! Top off that mana and relax!\"" },
    },
    mystic = {
      { "emote", "listens to the dry Durotar wind with eyes half closed. \"The ancestors know the value of a quiet halt.\"" },
      { "say", "Drink and let your spirit settle, {pal}. Still water reflects the sky clearest." },
      { "emote", "bows the head lightly toward %t. \"Take your pause in peace, {pal}. There is no rush.\"", "NOD" },
    },
    cunning = {
      { "emote", "leans against a boulder, inspecting a knife edge without a care. \"Take five. I like full mana bars.\"" },
      { "say", "Every veteran in the Drag knows the best move before a big pull is a relaxed drink, {pal}." },
      { "emote", "throws %t a relaxed salute. \"No rush at all, {pal}. Grab your break while the getting is good.\"" },
    },
    grim = {
      { "emote", "folds thick arms across the chest and waits in quiet patience. \"Drink up. I am not going anywhere.\"", "NOD" },
      { "say", "The red sands teach endurance, {pal}. Take the breather now so you last the whole march." },
      { "emote", "gives %t a steady, unhurried nod. \"Take your time, {pal}. I will watch the flank.\"" },
    },
    jovial = {
      { "emote", "lets out a warm rumble of laughter and waves everyone to sit. \"Break time! Grog, water, snacks - go for it!\"", "WAVE" },
      { "say", "No rush at all, folks! Catch your breath like we are kicking back by the Valley of Strength!", "CHEER" },
      { "emote", "beams a tusked grin at %t. \"Take all the time you need, {pal}! Ready whenever you are!\"" },
    },
    spiritual = {
      { "emote", "rests one palm calmly on the earth and breathes deep. \"May the ancestors bring calm to this pause.\"" },
      { "say", "Take a gentle moment to drink and restore yourself, {pal}. The spirits bless a patient company.", "NOD" },
      { "emote", "gives %t a peaceful nod. \"Rest well a moment, {pal}. We walk on together when you are whole.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "dips the horns gently and settles into an unhurried stance. \"Take your rest, {pal}. The plains teach patience.\"", "NOD" },
      { "say", "Drink and catch your breath, everyone. Among the tribes of Mulgore, no one is rushed along the trail." },
      { "emote", "offers %t a calm, reassuring nod. \"Take all the time you need, {pal}. We stand with you.\"", "NOD" },
    },
    boisterous = {
      { "emote", "stretches wide enough to cast a shadow like Thunder Bluff and laughs. \"Break time! Sit down and drink up!\"", "CHEER" },
      { "say", "Ha! Even a kodo herd stops by the watering hole, {pal}! Grab a drink and stretch those legs!", "WAVE" },
      { "emote", "waves a broad, friendly hand at %t. \"No rush at all, {pal}! Catch your breath and relax!\"" },
    },
    mystic = {
      { "emote", "turns the horned head toward the warm breeze and exhales slowly. \"An'she shines on those who pause.\"" },
      { "say", "Let the grass sway and your mana return, {pal}. The Earth Mother never hurries the seasons." },
      { "emote", "gives %t a gentle, unhurried nod. \"Rest easy, {pal}. Time is wide as Mulgore today.\"", "NOD" },
    },
    cunning = {
      { "emote", "flicks an ear lazily and settles back on the heels. \"Wise hunters rest before the chase, {pal}.\"" },
      { "say", "Go right ahead and top off, everyone. Nobody ever won a prize in Thunder Bluff by pulling dry." },
      { "emote", "gives %t a warm, knowing smile. \"Take your breather, {pal}. Zero hurry from this corner.\"" },
    },
    grim = {
      { "emote", "stands steady as a mesa stone, keeping quiet watch. \"Drink up. We wait until every pack is ready.\"", "NOD" },
      { "say", "The Barrens is long, {pal}. Catch your breath now while the trail is clear." },
      { "emote", "dips the horns once toward %t. \"No rush, {pal}. Take the minute you need.\"" },
    },
    jovial = {
      { "emote", "chuckles a cozy, rumbling laugh and gestures to sit. \"Take five, folks! Cool water and warm sun!\"", "WAVE" },
      { "say", "No rush at all, {pal}! Relax a minute like we are watching the clouds drift past Thunder Bluff!", "CHEER" },
      { "emote", "smiles warmly at %t. \"Drink up and catch your breath, {pal}! We are happy to wait!\"" },
    },
    spiritual = {
      { "emote", "lowers the horns in serene stillness. \"May the Earth Mother refresh your spirit while you rest.\"" },
      { "say", "Pause beneath the open sky, friends. Drink, breathe, and let peace fill your bones.", "NOD" },
      { "emote", "offers %t a gentle nod. \"Rest in the Earth Mother's calm, {pal}. There is no haste here.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "inclines the head with crisp courtesy and steps aside to keep watch. \"Take your breather, {pal}.\"", "NOD" },
      { "say", "Drink and restore your strength, everyone. Even the Forsaken respect a well-timed pause." },
      { "emote", "offers %t a composed, unhurried nod. \"Take your time, {pal}. We hold our ground until you are ready.\"", "NOD" },
    },
    boisterous = {
      { "emote", "slumps casually onto a crate and rattles a cheerful laugh. \"Break time! Drink up while your pulse still needs it!\"", "CHEER" },
      { "say", "Ha! Take five, everybody! Even Brill taverns pour a fresh round between skirmishes!", "WAVE" },
      { "emote", "waves a pale hand briskly at %t. \"No rush, {pal}! Catch your breath - I have all eternity!\"" },
    },
    mystic = {
      { "emote", "folds thin hands calmly in the quiet gloom. \"Time moves softly in Tirisfal. Take the pause you need.\"" },
      { "say", "Rest and let your mana return, {pal}. The shadows are patient, and so am I." },
      { "emote", "tilts the head gently toward %t. \"No haste, {pal}. Gather your breath in peace.\"", "NOD" },
    },
    cunning = {
      { "emote", "taps a small tonic vial on the belt and smirks. \"Drink up, {pal}. Better water now than bandages later.\"" },
      { "say", "Take your break, everyone. The Undercity taught me patience pays far better than rushing." },
      { "emote", "gives %t an easy crooked grin. \"Zero rush, {pal}. Grab a drink and stretch those living legs.\"" },
    },
    grim = {
      { "emote", "stands motionless as a Tirisfal gravestone, keeping watch. \"Rest. I do not tire, and I can wait.\"", "NOD" },
      { "say", "Take a minute to drink, {pal}. I waited years in the dark - five minutes is nothing." },
      { "emote", "gives %t a dry, reassuring nod. \"No hurry, {pal}. Top off before we move.\"" },
    },
    jovial = {
      { "emote", "kicks back with a bright, toothy grin. \"Break time, folks! Grab a drink - I will cheer you on from here!\"", "WAVE" },
      { "say", "Take all the time you need, {pal}! I literally have nowhere else to be for the next century!", "CHEER" },
      { "emote", "grins cheerfully at %t. \"Drink up and relax, {pal}! Zero rush in this party!\"" },
    },
    spiritual = {
      { "emote", "bows the head quietly in the cool air. \"May the Forgotten Shadow grant stillness while you recover.\"" },
      { "say", "Pause and refresh yourself, {pal}. Quiet patience is its own kind of strength.", "NOD" },
      { "emote", "offers %t a calm, unhurried nod. \"Rest easy, {pal}. We wait in peace for you.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "folds the arms easily, feathers settling in the breeze. \"Take a breather, {pal}. Every voyage needs a calm harbor.\"", "NOD" },
      { "say", "Drink and recover, everyone. Even the swiftest Windshapers rest between long flights from Zephras Isle." },
      { "emote", "offers %t a gracious, unhurried nod. \"Take your time, {pal}. Fair winds wait for no rushed step.\"", "NOD" },
    },
    boisterous = {
      { "emote", "fluffs out the feathers and stretches wide with a bright grin. \"Break time! Perch, drink, and catch that breeze!\"", "CHEER" },
      { "say", "Ha! Fold those wings and grab a drink, folks! Even Valanaar harbor slows down for a good mug!", "WAVE" },
      { "emote", "waves cheerfully at %t. \"No rush at all, {pal}! Catch your breath and take five!\"" },
    },
    mystic = {
      { "emote", "turns the face gently into the air current and breathes slow. \"The high winds pause between gusts. So should we.\"" },
      { "say", "Let your mana rise like a calm updraft, {pal}. There is no hurry under this sky." },
      { "emote", "gives %t a serene nod as a feather drifts past. \"Rest easy, {pal}. Take all the time you need.\"", "NOD" },
    },
    cunning = {
      { "emote", "leans back lightly, balancing on one heel with an easy smile. \"Drink up, {pal}. Never fly into a storm dry.\"" },
      { "say", "Take five, everyone. Catching the right tailwind beats sprinting out of breath every time." },
      { "emote", "winks lightly at %t. \"Zero rush, {pal}. Grab a sip and enjoy the view for a minute.\"" },
    },
    grim = {
      { "emote", "scans the horizon calmly, feathers still. \"Drink and catch your breath. The storm can wait.\"", "NOD" },
      { "say", "Rest while the sky is clear, {pal}. Long flights punish anyone who skips a pause." },
      { "emote", "gives %t a steady, unhurried nod. \"Take your minute, {pal}. I am watching the road.\"" },
    },
    jovial = {
      { "emote", "bounces lightly on the heels and grins bright. \"Break time, everyone! Grab a drink and enjoy the breeze!\"", "WAVE" },
      { "say", "Take all the time you want, {pal}! Pretend we are relaxing on a sunny deck back at Zephras Isle!", "CHEER" },
      { "emote", "gives %t a warm, cheerful smile. \"No rush at all, {pal}! Drink up and catch your breath!\"" },
    },
    spiritual = {
      { "emote", "lifts open palms softly to the air in quiet gratitude. \"May the gentle winds restore your breath, {pal}.\"" },
      { "say", "Take a peaceful moment to drink and rest, friends. The open sky blesses unhurried hearts.", "NOD" },
      { "emote", "offers %t a calm, welcoming nod. \"Be at ease, {pal}. We wait gladly until you are refreshed.\"" },
    },
  },
}
RL.RACE_LINES.SHARED.onward = {
  Troll = {
    honorable = {
      { "emote", "levels a spear down the corridor and signals the line forward. \"Darkspear vanguard moving in - stay tight, {pal}!\"", "POINT" },
      { "say", "Mana is up and spears are steady. Push into the next room, everyone!", "SALUTE" },
      { "emote", "touches two fingers to a tusk and salutes %t. \"Eyes front, {pal} - let us clear the next hall!\"", "SALUTE" },
    },
    boisterous = {
      { "emote", "bangs a spear shaft loud against the floor, tusks flashing. \"UP AND MOVING! Next pack belongs to the Darkspear!\"", "CHEER" },
      { "say", "HA! Mana is full - stick on my heels and let us stomp the next room, folks!", "CHEER" },
      { "emote", "points boldly down the hallway with a huge grin at %t. \"Keep up, {pal}! Pulling the next pack!\"", "POINT" },
    },
    mystic = {
      { "emote", "lifts a juju charm toward the next doorway and steps to point. \"The loa say the next hall is ready. Move in.\"", "POINT" },
      { "say", "The spirits clear the corridor ahead, {pal}. Stay behind me and keep the pace." },
      { "emote", "salutes %t with bright eyes toward the next archway. \"Step with the vanguard, {pal}. The room awaits.\"", "SALUTE" },
    },
    cunning = {
      { "emote", "checks the corner, flicks a carved bead ahead, and signals the push. \"Patrol just passed, {pal} - push up now!\"", "POINT" },
      { "say", "Clean Darkspear tempo wins dungeons, folks. Stay tight on point and sweep the next pack!" },
      { "emote", "flashes %t a sharp tusked grin toward the next pull. \"Eyes on point, {pal} - let us chain this room clean.\"", "SALUTE" },
    },
    grim = {
      { "emote", "steps into point with steady eyes locked on the next pack. \"Break is done. Behind me. Move.\"", "POINT" },
      { "say", "Mana is topped off, {pal}. Next hallway will not clear itself. Push up." },
      { "emote", "gives %t a brisk, iron salute toward the archway. \"Stay on my heels, {pal}. Pulling next.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "bounces up to the front with a wide tusked grin and waves the crew in. \"Mana is full, folks - next pull!\"", "CHEER" },
      { "say", "Keep rolling, team! Smooth pace like a Sen'jin hunt - let us clear the next room!", "CHEER" },
      { "emote", "grins brightly at %t and points down the corridor. \"Stay on my heels, {pal} - onward to the next pack!\"", "POINT" },
    },
    spiritual = {
      { "emote", "touches the juju at the belt and raises a guiding hand at the front. \"The loa steady our vanguard. Push forward!\"", "SALUTE" },
      { "say", "Refreshed by the loa, friends - gather behind point and advance into the next hall.", "CHEER" },
      { "emote", "offers %t a serene salute and gestures down the passage. \"Step forward together, {pal}. The loa guard our line.\"", "POINT" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "slams a fist to the chest and gestures firmly down the corridor. \"Form on the vanguard! Next hall, {pal}!\"", "SALUTE" },
      { "say", "Mana is full and weapons are up. Push the next pack for Orgrimmar!", "SALUTE" },
      { "emote", "salutes %t with crisp warrior resolve. \"Eyes front, {pal} - stay at my flank as we take the next room!\"", "POINT" },
    },
    boisterous = {
      { "emote", "hefts the weapon high and charges to the front with a roaring grin. \"SOUND THE WARHORN! Stay on my heels - next pull!\"", "CHEER" },
      { "say", "HA! Loot is bagged and mana is full - let us smash through the next hall, {pal}!", "CHEER" },
      { "emote", "claps %t on the back and points at the next pack. \"Keep up, {pal}! Let us show this room Orcish thunder!\"", "POINT" },
    },
    mystic = {
      { "emote", "steps calmly to the lead as the corridor grows still. \"The ancestors call the advance, {pal}. Moving in.\"", "POINT" },
      { "say", "The spirits steady our line for the next chamber. Gather close and press forward." },
      { "emote", "salutes %t with quiet dignity toward the doorway. \"Walk with the vanguard, {pal}. The next pack awaits.\"", "SALUTE" },
    },
    cunning = {
      { "emote", "checks the doorway, signals tight formation, and steps ahead. \"Clear lane, {pal} - push up before patrols turn!\"", "POINT" },
      { "say", "Keep the tempo sharp like a Drag raid, crew. Stick on point and sweep the next room!" },
      { "emote", "flashes %t a sharp grin and signals toward the next hall. \"Stay tight, {pal} - pulling clean on three.\"", "SALUTE" },
    },
    grim = {
      { "emote", "straightens heavy shoulders at the front and points at the next pack. \"Mana is full. Behind me. Forward.\"", "POINT" },
      { "say", "Durotar forged us to keep pushing, {pal}. Next room. Weapons up." },
      { "emote", "gives %t a hard, steady salute toward the corridor. \"Hold my flank, {pal}. Pushing in.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "springs to point with a hearty laugh and waves everyone along. \"All topped off, crew? Next room is ours!\"", "CHEER" },
      { "say", "Come on, team - fresh mana, sharp steel, and another hall to clear! Let us go!", "CHEER" },
      { "emote", "beams a broad tusked grin at %t and points down the hall. \"Stick with me, {pal} - next pull!\"", "POINT" },
    },
    spiritual = {
      { "emote", "lifts a hand at the front of the line with steady grace. \"May the ancestors guide our push into the next hall.\"", "SALUTE" },
      { "say", "Strength renewed, friends - close ranks behind point and advance together.", "CHEER" },
      { "emote", "offers %t a calm salute and gestures down the passage. \"Press onward beside me, {pal}. The ancestors watch.\"", "POINT" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lifts the horns proudly at the front of the group and gestures onward. \"Stay behind my shoulders, {pal} - moving in!\"", "SALUTE" },
      { "say", "Breath is caught and mana is full. Form up - we push the next chamber!", "SALUTE" },
      { "emote", "offers %t a resolute salute and points down the hall. \"Eyes front, {pal} - let us clear the next stretch together.\"", "POINT" },
    },
    boisterous = {
      { "emote", "stomps a hoof that shakes the flagstones and charges to point. \"STAMPEDE! Stay on my heels - next pack is ours!\"", "CHEER" },
      { "say", "HA! Break is done, everybody - let us bowl straight through the next room, {pal}!", "CHEER" },
      { "emote", "waves a broad hand ahead and grins at %t. \"Keep up, {pal}! Next hall is about to feel Thunder Bluff!\"", "POINT" },
    },
    mystic = {
      { "emote", "turns the horned head toward the next archway and steps forward. \"An'she lights the hall ahead. Advance with me.\"", "POINT" },
      { "say", "The calm has done its work, {pal}. Stay close behind point as we push into the next room." },
      { "emote", "inclines the horns with serene grace toward %t. \"Match our stride, {pal}. The next chamber awaits.\"", "SALUTE" },
    },
    cunning = {
      { "emote", "steps smoothly to the doorway and signals the group up. \"Next pack is wide open, {pal} - push in before patrol resets!\"", "POINT" },
      { "say", "A sharp Mulgore hunter keeps the momentum rolling. Stay tight on point, crew!" },
      { "emote", "gives %t a warm, knowing grin and gestures onward. \"Stay on my flank, {pal} - clean pull coming up.\"", "SALUTE" },
    },
    grim = {
      { "emote", "hefts the weapon at point like moving mesa stone. \"Mana is full. Stay behind me. Next pack.\"", "POINT" },
      { "say", "Keep the pace steady, {pal}. We clear the next corridor now." },
      { "emote", "dips the horns in a crisp salute to %t. \"Eyes front, {pal}. Moving in.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "chuckles warmly from the front and waves the crew down the corridor. \"Ready to roll, folks? Next room awaits!\"", "CHEER" },
      { "say", "Keep those heels moving, team! Let us clear the next hall at a brisk Mulgore clip!", "CHEER" },
      { "emote", "smiles broadly at %t and points down the passage. \"Stick behind me, {pal} - let us take the next pack!\"", "POINT" },
    },
    spiritual = {
      { "emote", "raises open palms briefly before stepping to the vanguard. \"May the Earth Mother guard our advance into the next hall.\"", "SALUTE" },
      { "say", "Refreshed and whole, friends - gather behind point and press forward together.", "CHEER" },
      { "emote", "salutes %t gently and gestures ahead. \"Walk with the vanguard, {pal}. An'she lights our pace.\"", "POINT" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "snaps a crisp Forsaken salute from point and points down the hall. \"Vanguard advancing, {pal}. Close ranks!\"", "SALUTE" },
      { "say", "Break is concluded and mana is restored. Push into the next chamber, company!", "SALUTE" },
      { "emote", "salutes %t with cold, steady precision. \"Eyes front, {pal} - stay on my flank for the next pull.\"", "POINT" },
    },
    boisterous = {
      { "emote", "bounds to the front with a rattling laugh and pumps a fist. \"MANA IS UP! Stick on my heels - next room is ours!\"", "CHEER" },
      { "say", "HA! Enough standing around - let us tear into the next pack before my joints stiffen, everybody!", "CHEER" },
      { "emote", "points boldly down the hallway with a wild grin at %t. \"Keep pace, {pal}! Let us wake up the next room!\"", "POINT" },
    },
    mystic = {
      { "emote", "glides to the front of the party and gestures into the gloom ahead. \"The next chamber calls. Advance in order.\"", "POINT" },
      { "say", "Quiet has served its hour, {pal}. Gather behind point - we press into the next hall." },
      { "emote", "salutes %t with a poised bow toward the next doorway. \"Follow the vanguard, {pal}. The mist opens before us.\"", "SALUTE" },
    },
    cunning = {
      { "emote", "checks the corner, taps a vial, and jerks a thumb down the hall. \"Lane is clear, {pal} - push up and sweep!\"", "POINT" },
      { "say", "Undercity precision means zero wasted minutes. Stick on point, crew - next pack!" },
      { "emote", "flashes %t a crooked smirk and points at the next pull. \"Stay sharp, {pal} - pulling clean into the corner.\"", "SALUTE" },
    },
    grim = {
      { "emote", "steps into point without wasted motion and points down the dark corridor. \"Rest is over. Stay behind me.\"", "POINT" },
      { "say", "I do not tire, {pal}, and neither should our pace. Next pack. Move." },
      { "emote", "offers %t a curt, sharp salute toward the next room. \"Eyes front, {pal}. Pushing now.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "springs to the lead with a bright, rattling grin and waves everyone on. \"Full mana, folks - let us clear the next hall!\"", "CHEER" },
      { "say", "Come on, crew! No moss growing on these bones - stay on my heels for the next pull!", "CHEER" },
      { "emote", "grins cheerfully at %t and points down the passage. \"Right with me, {pal} - next pack is waiting!\"", "POINT" },
    },
    spiritual = {
      { "emote", "lifts a steady hand from the vanguard toward the misty archway. \"In the resolve of the Forgotten Shadow, advance!\"", "SALUTE" },
      { "say", "Strength restored, friends - close ranks behind point and push into the next hall.", "CHEER" },
      { "emote", "offers %t a calm salute and gestures down the corridor. \"Step forward together, {pal}. We clear the path in unity.\"", "POINT" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "straightens at point, feathers catching the draft, and gestures down the hall. \"Tailwind is up, {pal} - vanguard moving in!\"", "SALUTE" },
      { "say", "Mana is full and the corridor ahead is ours. Press forward, company!", "SALUTE" },
      { "emote", "salutes %t with crisp poise and points toward the next doorway. \"Eyes front, {pal} - let us sweep the next room!\"", "POINT" },
    },
    boisterous = {
      { "emote", "fluffs the feathers and bounds to the front with a bright laugh. \"TAILWIND IS UP! Stay on my heels - next pull!\"", "CHEER" },
      { "say", "HA! Break is done, crew - wings out, weapons up, let us blitz the next hall!", "CHEER" },
      { "emote", "points excitedly down the corridor and grins at %t. \"Keep pace, {pal}! Let us storm the next room together!\"", "POINT" },
    },
    mystic = {
      { "emote", "steps smoothly to point as a brisk draft pulls down the passage. \"The currents favor our push, {pal}. Moving in.\"", "POINT" },
      { "say", "The air shifts toward the next chamber now. Gather behind point and advance." },
      { "emote", "salutes %t calmly toward the next threshold. \"Move with the vanguard, {pal}. The path clears ahead.\"", "SALUTE" },
    },
    cunning = {
      { "emote", "glides cleanly to the corner and signals the team up. \"Patrol turned away, {pal} - push in while the gap holds!\"", "POINT" },
      { "say", "Good tempo beats slow pulls every day on Zephras Isle. Stay tight on point, crew!" },
      { "emote", "gives %t a breezy wink and points at the next pack. \"Stay on my wing, {pal} - clean sweep ahead.\"", "SALUTE" },
    },
    grim = {
      { "emote", "casts one sharp glance down the corridor and steps to point. \"Mana is full. Stay tight. Moving in.\"", "POINT" },
      { "say", "No room clears itself while we stand still, {pal}. Weapons up. Next pack." },
      { "emote", "gives %t a crisp, steady salute toward the archway. \"Hold my wing, {pal}. Pushing up.\"", "SALUTE" },
    },
    jovial = {
      { "emote", "hops up to the front on light heels and waves everyone on. \"All topped off, crew? Let us clear the next hall!\"", "CHEER" },
      { "say", "Stay on my heels, team! Smooth breeze, full mana, and the next pack is all ours!", "CHEER" },
      { "emote", "beams brightly at %t and gestures down the corridor. \"Eyes front, {pal} - onward to the next pull!\"", "POINT" },
    },
    spiritual = {
      { "emote", "lifts open palms briefly before leading into the next passage. \"May the fair winds steady our vanguard onward!\"", "SALUTE" },
      { "say", "Refreshed in spirit and strength, friends - gather behind point and press ahead.", "CHEER" },
      { "emote", "salutes %t with gentle grace and points down the hall. \"Walk beside me, {pal} - we clear the next chamber as one.\"", "POINT" },
    },
  },
}
RL.RACE_LINES.SHARED.allgood = {
  Troll = {
    honorable = {
      { "say", "No worries, {pal}. Sen'jin taught the Darkspear to forgive a small slip as quick as we draw a spear.", "NOD" },
      { "emote", "touches two fingers to a tusk and nods calmly to %t. \"No harm done, {pal}. Our word stays good.\"", "NOD" },
      { "emote", "waves an easy hand over a belt charm. \"It is alright. The Echo Isles wash away small mistakes with the tide.\"", "WAVE" },
    },
    boisterous = {
      { "say", "Ha! No problem at all, {pal}! Takes way more than that to spoil a Darkspear mood!", "CHUCKLE" },
      { "emote", "grins wide, tusks gleaming, and waves off %t. \"Forget it, {pal}! Back on the Echo Isles we laugh off twice as much!\"", "WAVE" },
      { "emote", "slaps a knee with an easy chuckle. \"All good! Nobody lost a tusk, so we are fine!\"", "CHUCKLE" },
    },
    mystic = {
      { "say", "Be at ease, {pal}. The loa drift past little stumbles like sea mist over the palms.", "NOD" },
      { "emote", "waves a calm hand past %t as if clearing incense smoke. \"It is alright, {pal}. The juju stays smooth.\"", "WAVE" },
      { "emote", "tilts the head with a soft chuckle. \"No worries. Even Bwonsamdi is not keeping score on that one.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "No problem, {pal}. Good Darkspear juju says you only hold a grudge when gold is missing.", "CHUCKLE" },
      { "emote", "flicks a carved knucklebone and grins at %t. \"Relax, {pal}. All good - I am not even docking your share.\"", "WAVE" },
      { "emote", "shrugs lazily with a sly smirk. \"Do not sweat it. Sen'jin Village taught me when to let a slip slide.\"", "NOD" },
    },
    grim = {
      { "say", "It is fine. The jungle hits a lot harder than that.", "NOD" },
      { "emote", "gives %t a brief, steady wave from a tusk. \"No worries, {pal}. Still standing, still whole.\"", "WAVE" },
      { "emote", "nods once with quiet calm. \"Forget it. The Darkspear have survived worse than a minor slip.\"", "NOD" },
    },
    jovial = {
      { "say", "Aw, relax, {pal}! No worries at all - grab a hammock and breathe easy!", "WAVE" },
      { "emote", "flashes an easygoing tusked grin at %t. \"It is totally alright, {pal}! No bad juju here!\"", "CHUCKLE" },
      { "emote", "chuckles warmly and waves both hands. \"No problem! Island pace, friend - nothing worth stressing over!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Let it go in peace, {pal}. The loa love a gentle, forgiving heart.", "BOW" },
      { "emote", "bows lightly to %t with a warm smile. \"All is well, {pal}. The spirits bless our friendship, not perfection.\"", "BOW" },
      { "emote", "rests a calm palm over a tribal charm. \"It is alright. May the tide of the Echo Isles wash every worry clean.\"", "NOD" },
    },
  },
  Orc = {
    honorable = {
      { "say", "No harm done, {pal}. Among the clans, an honest apology settles the matter at once.", "NOD" },
      { "emote", "gives %t a firm, reassuring nod. \"It is alright, {pal}. Honor asks for strength, and forgiving is strength.\"", "NOD" },
      { "emote", "waves off the apology with quiet dignity. \"Think no more of it. Orgrimmar was built by folk who moved forward.\"", "WAVE" },
    },
    boisterous = {
      { "say", "Hah! No worries, {pal}! A little dust in Durotar never stopped a good march!", "CHUCKLE" },
      { "emote", "chuckles deep in the chest and waves off %t. \"No problem at all, {pal}! Buy the next grog and we call it even!\"", "WAVE" },
      { "emote", "grins around broad tusks with an easy shrug. \"All good! In Orgrimmar that barely counts as a hiccup!\"", "CHUCKLE" },
    },
    mystic = {
      { "say", "It is alright, {pal}. Red dust settles quickly once the desert wind slows.", "NOD" },
      { "emote", "inclines the head gently to %t. \"No worries, {pal}. The ancestors look to the road ahead, not one stray step.\"", "BOW" },
      { "emote", "waves a tranquil hand. \"Be at ease. The campfire burns just as warm as before.\"", "WAVE" },
    },
    cunning = {
      { "say", "Do not sweat it, {pal}. Around the Cleft of Shadow, clean slips are forgotten before sundown.", "CHUCKLE" },
      { "emote", "gives %t a relaxed wave and a half-grin. \"All good, {pal}. No blood spilled, no ledger opened.\"", "WAVE" },
      { "emote", "nods smoothly with a dry chuckle. \"It is fine. Half the clans have pulled messier stunts before breakfast.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Forget it. Durotar has taught us to shrug off far heavier blows.", "NOD" },
      { "emote", "meets the gaze of %t and nods once. \"No problem, {pal}. Keep your grip and leave it behind.\"", "NOD" },
      { "emote", "waves a weathered hand flatly. \"It is fine. Nobody fell, so there is nothing to mend.\"", "WAVE" },
    },
    jovial = {
      { "say", "Ha, no problem at all, {pal}! Even Grommash Hold has a crooked timber or two!", "CHUCKLE" },
      { "emote", "grins warmly at %t and gives a casual wave. \"No worries, {pal}! We are all good by this campfire!\"", "WAVE" },
      { "emote", "chuckles easily, tusks flashing. \"It is alright! Shrug off the red dust and keep smiling!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Peace, {pal}. The ancestors smile when clanmates forgive without hesitation.", "BOW" },
      { "emote", "lays a palm over the heart and nods to %t. \"It is alright, {pal}. The spirits hold no grudge, and neither do I.\"", "NOD" },
      { "emote", "bows the head softly. \"No worries. Earth and sky endure far more than a passing slip.\"", "BOW" },
    },
  },
  Tauren = {
    honorable = {
      { "say", "Think nothing of it, {pal}. The tall grass of Mulgore bends for a step and stands straight again.", "NOD" },
      { "emote", "dips the horns respectfully to %t. \"It is alright, {pal}. Between shu'halo and friends, no ill will lingers.\"", "BOW" },
      { "emote", "offers a calm, open palm. \"No harm done. Thunder Bluff endures on patience and grace.\"", "WAVE" },
    },
    boisterous = {
      { "say", "Haha! No worries at all, {pal}! A kodo barely feels a pebble under a hoof!", "CHUCKLE" },
      { "emote", "lets out a warm, rumbling chuckle at %t. \"No problem, {pal}! Big horns, bigger patience - we are all good!\"", "CHUCKLE" },
      { "emote", "waves a sturdy hand cheerfully. \"Do not sweat it! Mulgore is too wide for small worries!\"", "WAVE" },
    },
    mystic = {
      { "say", "Be at ease, {pal}. The breeze across Thunder Bluff carries small regrets away in a heartbeat.", "WAVE" },
      { "emote", "inclines the horned head gently toward %t. \"It is alright, {pal}. An'she shines just as kindly on us both.\"", "BOW" },
      { "emote", "nods slowly, eyes calm. \"No worries. Even the plains shift with the seasons and stay whole.\"", "NOD" },
    },
    cunning = {
      { "say", "No problem, {pal}. A tauren knows when a small stumble is not worth raising dust over.", "CHUCKLE" },
      { "emote", "gives %t an easy wink and a relaxed wave. \"All good, {pal}. No fences broken, no kodo spooked.\"", "WAVE" },
      { "emote", "chuckles softly and nods. \"It is fine. I have traded on tighter margins in Thunder Bluff without blinking.\"", "NOD" },
    },
    grim = {
      { "say", "It is fine, {pal}. The plains are wide, and this is nothing.", "NOD" },
      { "emote", "gives %t a slow, steady nod of the horns. \"No worries, {pal}. Leave it in the grass.\"", "NOD" },
      { "emote", "waves a heavy hand calmly. \"No harm done. Save your breath for the trail ahead.\"", "WAVE" },
    },
    jovial = {
      { "say", "Aw, no worries, {pal}! Take a slow breath of Mulgore air - everything is just fine!", "WAVE" },
      { "emote", "beams warmly at %t with a gentle chuckle. \"It is alright, {pal}! Not a single feather or hair ruffled!\"", "CHUCKLE" },
      { "emote", "nods happily with an easy smile. \"No problem at all! Plenty of sunny sky left over Thunder Bluff!\"", "NOD" },
    },
    spiritual = {
      { "say", "Rest easy, {pal}. The Earth Mother wraps every honest heart in gentle forgiveness.", "BOW" },
      { "emote", "lowers the horned head warmly to %t. \"All is well, {pal}. Walk lightly under An'she's light.\"", "BOW" },
      { "emote", "extends a peaceful palm. \"No worries. Like rain on the plains, it passes and leaves only calm.\"", "WAVE" },
    },
  },
  Scourge = {
    honorable = {
      { "say", "No harm done, {pal}. Having endured Lordaeron's fall, I do not begrudge a friend a small slip.", "NOD" },
      { "emote", "inclines the head cleanly to %t. \"It is alright, {pal}. My respect for you remains intact.\"", "BOW" },
      { "emote", "waves a gloved hand with dry grace. \"Think no more of it. The Forsaken value loyalty over flawless steps.\"", "WAVE" },
    },
    boisterous = {
      { "say", "Hah! No worries, {pal}! You cannot rattle bones that already survived the grave!", "CHUCKLE" },
      { "emote", "lets out a raspy, cheerful chuckle at %t. \"No problem at all, {pal}! Nothing fell off that I cannot stitch back!\"", "CHUCKLE" },
      { "emote", "waves off the apology with a lively grin. \"All good! In Undercity we call that a smooth afternoon!\"", "WAVE" },
    },
    mystic = {
      { "say", "Be at ease, {pal}. When you have all of eternity, a fleeting slip means nothing at all.", "NOD" },
      { "emote", "gestures smoothly toward %t with a calm nod. \"It is alright, {pal}. Shadows hold no grudges over trifles.\"", "WAVE" },
      { "emote", "bows faintly with a knowing smile. \"No worries. The Tirisfal mist softens far rougher edges than that.\"", "BOW" },
    },
    cunning = {
      { "say", "No problem, {pal}. If an apothecary did not lose a vial over it, we are completely fine.", "CHUCKLE" },
      { "emote", "gives %t a casual wave and a wry smirk. \"Relax, {pal}. All good - I am not even writing that one down.\"", "WAVE" },
      { "emote", "chuckles dryly and nods once. \"Do not sweat it. Undercity has seen much sloppier work pass inspection.\"", "NOD" },
    },
    grim = {
      { "say", "Forget it. I have died once already; this barely registers.", "NOD" },
      { "emote", "gives %t a flat, reassuring nod. \"It is fine, {pal}. Nothing broken that matters.\"", "NOD" },
      { "emote", "waves a bony hand once. \"No worries. Keep moving, and stop apologizing.\"", "WAVE" },
    },
    jovial = {
      { "say", "Hey, no worries at all, {pal}! After Tirisfal, I am way too chill to sweat the small stuff!", "CHUCKLE" },
      { "emote", "grins brightly at %t with a playful wave. \"It is totally alright, {pal}! No bones about it, we are good!\"", "WAVE" },
      { "emote", "chuckles warmly, shoulders relaxed. \"No problem! We have literally forever - why rush or fuss?\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace, {pal}. Even in twilight, grace is freely given among the Forsaken.", "BOW" },
      { "emote", "bows gently to %t with calm eyes. \"All is forgiven, {pal}. Let the shadows take that worry from you.\"", "BOW" },
      { "emote", "nods serenely. \"It is alright. Quiet mercy outlives every mistake.\"", "NOD" },
    },
  },
  Skyborne = {
    honorable = {
      { "say", "No harm done, {pal}. Even the finest flyers of Zephras Isle catch a stray crosswind now and then.", "NOD" },
      { "emote", "smooths a wing-mantle and bows neatly to %t. \"It is alright, {pal}. Our wings still fly level together.\"", "BOW" },
      { "emote", "waves a graceful hand. \"Think no more of it. Honor on the high perches prizes a steady, forgiving heart.\"", "WAVE" },
    },
    boisterous = {
      { "say", "Hah! No worries, {pal}! A little crosswind never ruffled these tailfeathers for long!", "CHUCKLE" },
      { "emote", "flashes an easy grin and waves off %t. \"No problem at all, {pal}! Just a bump in the breeze, keep flying!\"", "WAVE" },
      { "emote", "chuckles brightly, feathers puffing in amusement. \"All good! Up over Zephras Isle we laugh off bigger gusts!\"", "CHUCKLE" },
    },
    mystic = {
      { "say", "It is alright, {pal}. A passing cloud never leaves a mark on the open sky.", "NOD" },
      { "emote", "inclines the head gently to %t. \"No worries, {pal}. The updrafts over Shadowgale Forest smooth every ripple.\"", "BOW" },
      { "emote", "waves a serene palm like a drifting breeze. \"Be at ease. The wind already carried it past us.\"", "WAVE" },
    },
    cunning = {
      { "say", "No problem, {pal}. As long as nobody clipped my feathers, we are completely fine.", "CHUCKLE" },
      { "emote", "gives %t a breezy wave and a sly smile. \"Relax, {pal}. All good - consider the air cleared.\"", "WAVE" },
      { "emote", "chuckles lightly and nods. \"Do not sweat it. Sharp eyes know which little slips are not worth circling back for.\"", "NOD" },
    },
    grim = {
      { "say", "Forget it. High storms hit harder than that.", "NOD" },
      { "emote", "gives %t a calm, crisp nod. \"It is fine, {pal}. Wings are whole, flight continues.\"", "NOD" },
      { "emote", "waves a hand once without fuss. \"No worries. Shake off the wind and stay sharp.\"", "WAVE" },
    },
    jovial = {
      { "say", "Aw, no worries at all, {pal}! Smooth skies and zero hard feelings from me!", "WAVE" },
      { "emote", "beams at %t with a cheerful chuckle. \"It is totally fine, {pal}! Not even a feather out of place!\"", "CHUCKLE" },
      { "emote", "nods warmly with an easy grin. \"No problem! Over Zephras Isle we let little slips ride right off on the breeze!\"", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace, {pal}. The fair winds ask us to carry grace, never grudges.", "BOW" },
      { "emote", "bows warmly to %t with open palms. \"All is well, {pal}. May the sky lift every worry from your heart.\"", "BOW" },
      { "emote", "waves softly with a tranquil smile. \"It is alright. Under open skies, forgiveness comes as easily as breath.\"", "WAVE" },
    },
  },
}
RL.RACE_LINES.SHARED.comfort = {
  Troll = {
    honorable = {
      { "say", "Steady your heart, {pal}. Even the tallest palm on the Echo Isles bends before a storm and rises whole.", "NOD" },
      { "emote", "touches two fingers to a tusk and nods calmly to %t. \"Sen'jin taught the Darkspear that a rough fall never stains an honest warrior.\"", "NOD" },
      { "emote", "rests a steady palm on the shoulder of %t. \"Breathe easy, {pal}. The loa remember your courage, not a stray roll.\"" },
    },
    boisterous = {
      { "say", "Ha, brush off that jungle mud, {pal}! Trolls bounce back faster than a raptor after a fresh feast!", "NOD" },
      { "emote", "slings a warm arm around %t and flashes a tusked grin. \"Rough pull? Bah! Sen'jin Village has seen worse before breakfast!\"", "NOD" },
      { "emote", "pats the back of %t with surprising gentleness. \"Shake it off, {pal} - the loa owe you a giant shiny drop now!\"" },
    },
    mystic = {
      { "say", "Let the smoke clear, {pal}. Even Bwonsamdi knows your luck only stepped behind a tree to catch its breath.", "NOD" },
      { "emote", "shakes a quiet bone charm beside %t and tilts the head gently. \"The juju settles, {pal}. Better tides already roll toward the Echo Isles.\"" },
      { "emote", "offers %t a calm, knowing nod. \"Do not mourn a crooked roll, {pal}. The loa weave longer threads than one pull.\"", "NOD" },
    },
    cunning = {
      { "say", "Do not sweat a sour pull, {pal}. Even the craftiest Darkspear shadow hunter steps on a dry twig once in a while.", "NOD" },
      { "emote", "tucks a bone die away and gives %t an unexpectedly warm nod. \"Rough luck, {pal}. Next chest, we collect with interest.\"", "NOD" },
      { "emote", "slides a clean jug of jungle juice toward %t. \"Catch your breath, {pal}. The bad juju just spent itself on that roll.\"" },
    },
    grim = {
      { "say", "Bwonsamdi did not keep you today, {pal}. Shake the dirt off your tusks and keep breathing.", "NOD" },
      { "emote", "sets a scarred hand gently on the shoulder of %t. \"Bad pull. Still standing. The Darkspear endure worse.\"", "NOD" },
      { "emote", "gives %t a single slow, loyal nod beneath a heavy brow. \"No shame in a scar, {pal}. We take the next room.\"" },
    },
    jovial = {
      { "say", "Hey now, lift those tusks up, {pal}! One soggy pull cannot ruin a good fire and better friends!", "NOD" },
      { "emote", "nudges a roasted Echo Isles fish toward %t with a sunny grin. \"Eat up and breathe, {pal} - the loa are saving the best loot for next run!\"", "NOD" },
      { "emote", "gives %t a warm, friendly pat on the back. \"Chin up, {pal}! Even Sen'jin's finest tripped over a crab now and then.\"" },
    },
    spiritual = {
      { "say", "Rest in peace, {pal}. The loa hold every bruised spirit close until the sting fades away.", "NOD" },
      { "emote", "presses a hand over the carved juju at the belt and nods tenderly to %t. \"May the loa mend your heart tonight, {pal}.\"", "NOD" },
      { "emote", "lifts a gentle palm in quiet blessing toward %t. \"You walked with grace through a hard trial, {pal}. Let the weight fall.\"" },
    },
  },
  Orc = {
    honorable = {
      { "say", "Stand tall, {pal}. Durotar's red dust tests every warrior, and true honor is rising after the fall.", "NOD" },
      { "emote", "clasps %t firmly by the forearm, warrior to warrior. \"One bitter pull does not touch your standing with the clans, {pal}.\"", "NOD" },
      { "emote", "meets the gaze of %t with steady respect. \"Catch your breath, {pal}. Orgrimmar was built by folk who never quit on a rough day.\"" },
    },
    boisterous = {
      { "say", "Bah, dust off that armor, {pal}! An orc without a good wipe tale has nothing to roar about at the fire!", "NOD" },
      { "emote", "gives %t a warm, steady clap on the back. \"Rough roll? Forget it, {pal}! Next boss drops twice the glory!\"", "NOD" },
      { "emote", "slides a steaming roast skewer toward %t with a wide tusked grin. \"Eat up, {pal} - Durotar grit beats bad luck every time!\"" },
    },
    mystic = {
      { "say", "Be still a moment, {pal}. The ancestors remember every storm that passed over Nagrand, and every calm dawn after.", "NOD" },
      { "emote", "touches the red earth and looks calmly at %t. \"The spirits did not turn from you, {pal}. This shadow passes soon.\"", "NOD" },
      { "emote", "offers %t a quiet, steady nod. \"Let the sting cool like forge iron, {pal}. Your path remains strong.\"" },
    },
    cunning = {
      { "say", "Hey, even the sharpest blade in the Cleft of Shadow hits a knot now and then, {pal}. Shake it off.", "NOD" },
      { "emote", "drops the usual sly edge and gives %t a warm, straight nod. \"Tough break, {pal}. The clans owe you a sweet haul next chest.\"", "NOD" },
      { "emote", "taps a mug gently beside %t. \"Take a breather, {pal}. Better odds are already walking down the canyon.\"" },
    },
    grim = {
      { "say", "Durotar is hard. You are harder, {pal}. Catch your breath and stay on your feet.", "NOD" },
      { "emote", "grips the shoulder of %t with quiet, iron loyalty. \"One ugly run means nothing, {pal}. The clans remember who held the line.\"", "NOD" },
      { "emote", "offers %t a terse, steadying nod. \"Still breathing. Still fighting. That is enough.\"" },
    },
    jovial = {
      { "say", "Aw, do not hang those tusks low, {pal}! Even Grommash Hold has days when the boar burns on the spit!", "NOD" },
      { "emote", "gives %t a warm shoulder squeeze and a bright grin. \"Rough luck happens to the best of Orgrimmar, {pal} - next pull is ours!\"", "NOD" },
      { "emote", "hands %t a warm mug of grog with easy cheer. \"Sip slow, {pal}. Bad rolls melt right off by campfire light.\"" },
    },
    spiritual = {
      { "say", "Peace to your spirit, {pal}. The ancestors walk closest beside us when the canyon grows steep.", "NOD" },
      { "emote", "touches a fist to the heart and inclines the head warmly toward %t. \"May the ancestors ease your burden tonight, {pal}.\"", "NOD" },
      { "emote", "lays a gentle, steadying palm on the arm of %t. \"Rest in the spirits' care, {pal}. You gave your all.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "say", "Take heart, {pal}. Even the great mesas of Thunder Bluff weather harsh winds without losing their grace.", "NOD" },
      { "emote", "lowers the horned head in quiet solidarity with %t. \"No lost roll diminishes a stout heart, {pal}. The tribes stand beside you.\"", "NOD" },
      { "emote", "lays a broad, gentle hand upon the shoulder of %t. \"Breathe the plains air, {pal}. Tomorrow's hunt will be kinder.\"" },
    },
    boisterous = {
      { "say", "Ha, shake the dust off those boots, {pal}! A kodo barely notices a pebble in the trail, and neither should you!", "NOD" },
      { "emote", "wraps a huge, warm arm carefully around %t. \"Rough pull? Bah! Mulgore wind blows bad luck clean off the bluff!\"", "NOD" },
      { "emote", "nudges a hearty wedge of spice bread toward %t. \"Cheer up, {pal}! Next chest is bound to tip our way!\"" },
    },
    mystic = {
      { "say", "Rest easy, {pal}. Mu'sha watches the dark hours so An'she may warm the grass come morning.", "NOD" },
      { "emote", "turns a serene horned gaze toward %t and nods slowly. \"The tall grass bends under the storm, {pal}, yet never breaks.\"", "NOD" },
      { "emote", "holds an open palm gently toward %t. \"Let the sorrow drift across the plains, {pal}. Peace returns with the breeze.\"" },
    },
    cunning = {
      { "say", "Do not let one crooked hoof-step sour the whole trail across Mulgore, {pal}. Better pasture lies ahead.", "NOD" },
      { "emote", "rubs a horn tip and gives %t a surprisingly tender nod. \"Tough roll, {pal}. Stick close and we will turn the next run into gold.\"", "NOD" },
      { "emote", "slides a quiet cup of plains tea toward %t. \"Take five, {pal}. Even the wisest shu'halo hits a dry creek once in a while.\"" },
    },
    grim = {
      { "say", "The Barrens take plenty. They did not take you today, {pal}. Breathe and steady up.", "NOD" },
      { "emote", "dips the horns slowly toward %t with quiet, rock-steady loyalty. \"Hard fight, {pal}. You stood like stone. Enough.\"", "NOD" },
      { "emote", "steps beside %t like a quiet shelter against the wind. \"Rest a moment, {pal}. We walk the next ridge together.\"" },
    },
    jovial = {
      { "say", "Oh, cheer up, {pal}! Even on Thunder Bluff's highest bridge, a stumble just gives you a better look at the clouds!", "NOD" },
      { "emote", "gives %t a gentle, cozy pat that warms right through the armor. \"Rough run, {pal} - sit by the hearth and let Mulgore calm you down!\"", "NOD" },
      { "emote", "smiles warmly at %t, horns bobbing kindly. \"Bad luck never stays long where good friends share the fire, {pal}.\"" },
    },
    spiritual = {
      { "say", "Be comforted, {pal}. The Earth Mother cradles every weary traveler beneath the wide sky.", "NOD" },
      { "emote", "places a gentle palm over the heart and nods softly to %t. \"May An'she's warmth soothe your spirit tonight, {pal}.\"", "NOD" },
      { "emote", "bows the horned head in quiet blessing toward %t. \"Walk gently, {pal}. The Earth Mother holds you whole.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "say", "Hold your chin up, {pal}. If the Forsaken can endure the grave itself, one rough pull cannot break us.", "NOD" },
      { "emote", "presses a pale hand where a heartbeat once sat and nods to %t. \"Your resolve stays unbroken, {pal}. That is true dignity.\"", "NOD" },
      { "emote", "offers %t a steady, respectful clasp of the wrist. \"Take heart, {pal}. Undercity remembers who kept their nerve.\"" },
    },
    boisterous = {
      { "say", "Ha! Shake those bones out, {pal}! I have lost whole fingers and still had a finer night than that boss!", "NOD" },
      { "emote", "claps %t gently on the shoulder, careful not to rattle a rib loose. \"Bad roll? Bah! Tirisfal mud washes right off, {pal}!\"", "NOD" },
      { "emote", "grins wide at %t with crooked warmth. \"Chin up, {pal}! We are already tougher than anything still breathing in this hall!\"" },
    },
    mystic = {
      { "say", "Be calm, {pal}. The Forgotten Shadow teaches that strength is forged most deeply in the quiet after a fall.", "NOD" },
      { "emote", "inclines the head gently toward %t, faint glow soft in the eyes. \"Let the chill pass, {pal}. Better omens stir beyond the mist.\"", "NOD" },
      { "emote", "traces a calm sign in the air before %t. \"One lost roll is only dust on the crypt stone, {pal}. Your will endures.\"" },
    },
    cunning = {
      { "say", "Hey, do not sulk over a rotten drop, {pal}. The Undercity ledger always balances out in the next chapter.", "NOD" },
      { "emote", "gives %t an unexpectedly gentle nod, zero apothecary schemes in sight. \"Tough break, {pal}. Next vault, we take the whole shelf.\"", "NOD" },
      { "emote", "sets a harmless cup of Brill cider beside %t. \"Guaranteed non-blighted, {pal}. Take a breather and shake it off.\"" },
    },
    grim = {
      { "say", "Worse nights have fallen over Tirisfal, {pal}. You are still upright. Keep moving.", "NOD" },
      { "emote", "gives %t a slow, quiet nod, jaw clicking softly. \"Rough wipe, {pal}. You did not flinch. That counts.\"", "NOD" },
      { "emote", "stands silently beside %t in steady solidarity. \"Deathknell taught me one thing, {pal}: getting back up is the whole game.\"" },
    },
    jovial = {
      { "say", "Aw, do not look so gloomy, {pal}! That is my job, and even I am still smiling!", "NOD" },
      { "emote", "pats %t gently on the arm with a warm, rattling grin. \"Rough luck happens, {pal} - at least your jaw stayed attached through the wipe!\"", "NOD" },
      { "emote", "offers %t a cheerful pumpkin tart from Brill. \"Here, {pal} - sweet pastry fixes almost any sour roll!\"" },
    },
    spiritual = {
      { "say", "Rest easy, {pal}. Even in the longest dark of Tirisfal, the Forgotten Shadow keeps watch over a steadfast soul.", "NOD" },
      { "emote", "touches two cold fingers to the brow and nods gently to %t. \"Peace to your spirit, {pal}. Let tonight's sting fade.\"", "NOD" },
      { "emote", "lifts a quiet hand of blessing toward %t. \"You endured with grace, {pal}. May the Shadow grant you calm.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "say", "Lift your gaze, {pal}. Every Windshaper knows a squall only tests how cleanly we spread our wings afterward.", "NOD" },
      { "emote", "lays a hand over the heart and dips the feathered head to %t. \"No rough landing dims a Valanaar traveler's honor, {pal}.\"", "NOD" },
      { "emote", "offers %t a calm, open palm in quiet support. \"Take a breath, {pal}. Zephras Isle stands behind every honest ally.\"" },
    },
    boisterous = {
      { "say", "Ha, ruffle those feathers and laugh it off, {pal}! Even the fastest skycutter hits a crosswind now and then!", "NOD" },
      { "emote", "drops lightly beside %t with a warm, encouraging grin. \"Rough roll? Pah! The next updraft is lifting us straight to the loot!\"", "NOD" },
      { "emote", "gives %t a breezy, friendly pat on the shoulder. \"Shake off the dust, {pal} - clear skies wait right past this hall!\"" },
    },
    mystic = {
      { "say", "Breathe with the breeze, {pal}. No gale over Zephras Isle holds its anger past sundown.", "NOD" },
      { "emote", "watches a single feather settle calmly near %t and nods gently. \"The air is already smoothing around you, {pal}. Be at ease.\"", "NOD" },
      { "emote", "offers %t a serene, reassuring nod. \"One missed roll is only a stray gust, {pal}. Your true course holds steady.\"" },
    },
    cunning = {
      { "say", "Do not let one gust blow your plans off course, {pal}. The shen'dorei always keep a better updraft in reserve.", "NOD" },
      { "emote", "tucks a feather smoothly behind the ear and gives %t a warm, sincere nod. \"Tough break, {pal}. Next chest, the wind favors us.\"", "NOD" },
      { "emote", "glances at %t with quiet, unfeigned kindness. \"Take five, {pal}. Even Valanaar's sharpest scouts miss a perch once in a while.\"" },
    },
    grim = {
      { "say", "The pylons hold and so do you, {pal}. Shake the dust off and breathe.", "NOD" },
      { "emote", "touches two fingers to the feathers in the hair and gives %t a steady nod. \"Bad pull, {pal}. Still above the dirt. Good.\"", "NOD" },
      { "emote", "stands quietly beside %t, watching the horizon. \"Storms pass over Zephras, {pal}. We stay standing.\"" },
    },
    jovial = {
      { "say", "Aw, do not let a bumpy landing get you down, {pal}! Half the fun of flying is laughing off the wobbles!", "NOD" },
      { "emote", "beams gently at %t, feathers rustling with warmth. \"Rough run, {pal}, I know - take a breather and let the breeze cheer you up!\"", "NOD" },
      { "emote", "nudges %t warmly with an encouraging smile. \"Chin up, {pal}! Fair winds and shiny drops are right around the bend!\"" },
    },
    spiritual = {
      { "say", "Peace on the breeze, {pal}. May the four winds carry every heavy thought far beyond the clouds.", "NOD" },
      { "emote", "lifts an open palm to the air and nods tenderly toward %t. \"May gentle winds soothe your heart tonight, {pal}.\"", "NOD" },
      { "emote", "bows the feathered head in soft blessing to %t. \"Rest easy, {pal}. The sky still holds you kindly.\"" },
    },
  },
}
RL.RACE_LINES.SHARED.joke = {
  Troll = {
    honorable = {
      { "say", "Why do Darkspear never lose a duel over footwear? Because we never bothered wearing boots in the first place.", "CHUCKLE" },
      { "emote", "clears the throat solemnly, tusks gleaming. \"An elder once asked a raptor to fetch wood. The raptor brought back three goblins.\"", "CHUCKLE" },
      { "say", "Careful, %t - if you stand any taller, you might finally see over a troll's shoulder.", "LAUGH" },
    },
    boisterous = {
      { "say", "HA! What do you call a troll who stepped on a goblin mine? Still standing, just two toes shorter until lunch!", "LAUGH" },
      { "emote", "slaps a knee and roars loud enough to scatter jungle bats. \"Why do witch doctors make terrible bartenders? Every drink talks back!\"", "LAUGH" },
      { "emote", "grins wide at %t, tusks flashing. \"Careful around my brew, %t - last person who drank it grew tusks and won a dancing contest!\"", "LAUGH" },
    },
    mystic = {
      { "say", "I asked the loa for a sign of great wealth. A crab pinched my toe on the Echo Isles and stole my copper.", "CHUCKLE" },
      { "emote", "shakes a rattle of knucklebones with dry amusement. \"What did Bwonsamdi say to the clumsy rogue? Save yourself the walk, I am already here.\"", "CHUCKLE" },
      { "say", "The smoke whispers a secret about %t: your luck improves the moment you stop petting strange jungle frogs.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Never play dice with a Darkspear shadow hunter. If the bones roll badly, they tell you the loa changed the rules.", "CHUCKLE" },
      { "emote", "flicks a carved bone charm with a sly smirk. \"How does a troll haggle in Sen'jin? Offer three fish, keep two, and bless the buyer.\"", "LAUGH" },
      { "emote", "winks at %t with a crooked tusked grin. \"Relax, %t - my voodoo hex only turns your bad rolls into slightly funnier bad rolls.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Trolls regenerate fingers. Still waiting to regenerate the gold I spent on repair bills.", "CHUCKLE" },
      { "emote", "lets out a single dry chuckle from beneath a heavy brow. \"Bwonsamdi gave me a punch card. Tenth visit gets a free cloak.\"", "CHUCKLE" },
      { "say", "Relax, %t. Even if this pull goes south, Bwonsamdi says your timing is terrible.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Why did the troll open a barber shop in Sen'jin Village? Because nobody else knew how to comb tusks!", "LAUGH" },
      { "emote", "chuckles warmly, beads rattling with every laugh. \"What is a Darkspear's favorite weather? Anything where the campfire stays lit!\"", "LAUGH" },
      { "emote", "grins brightly at %t. \"Come visit the Echo Isles, %t - we promise the raptors only nibble on Tuesdays!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "I prayed to the loa for quiet contemplation. They sent three noisy jungle parrots and a curious raptor.", "CHUCKLE" },
      { "emote", "chuckles softly and taps a wooden juju charm. \"Never offer a loa stale fish - you will spend all week sneezing sparks.\"", "CHUCKLE" },
      { "say", "The loa have a fine sense of humor, %t - just look at the company they placed on my road today!", "LAUGH" },
    },
  },
  Orc = {
    honorable = {
      { "say", "Why do Orgrimmar builders put spikes on every roof? So nobody mistakes the barracks for a tea house.", "CHUCKLE" },
      { "emote", "chuckles deeply with proud, dry dignity. \"A young grunt asked how to polish an axe. The veteran said: try swinging it more.\"", "CHUCKLE" },
      { "say", "Even Grommash Hold would admire your stubbornness, %t - and I mean that as high praise.", "LAUGH" },
    },
    boisterous = {
      { "say", "HA! How many peons does it take to raise a watchtower? One to chop, and four to yell 'Work work!' from the shade!", "LAUGH" },
      { "emote", "booms a tavern laugh that shakes the dust off the pauldrons. \"What is an orc's idea of stealth? Only shouting AFTER the door splinters!\"", "LAUGH" },
      { "emote", "claps %t lightly on the shoulder, roaring with mirth. \"Watch out, %t - one more mug of Orgrimmar grog and you will wrestle a kodo!\"", "LAUGH" },
    },
    mystic = {
      { "say", "I sought wisdom in the red winds of Durotar. The wind blew sand straight into my mouth. Very humbling.", "CHUCKLE" },
      { "emote", "lets out a dry, serene chuckle. \"What did the shaman say when the fire elemental sneezed? Well, that saves us kindling.\"", "CHUCKLE" },
      { "say", "The ancestors laughed when they saw your latest roll, %t. At least you keep them entertained.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Why did the orc merchant move out of the Valley of Strength? Too many customers tested the axes on the counter.", "CHUCKLE" },
      { "emote", "grins slyly, thumbing a Cleft of Shadow coin. \"Never argue with a peon over wages. They just go back to sleep holding your shovel.\"", "LAUGH" },
      { "emote", "eyes %t with a dry, teasing chuckle. \"Tell me, %t - did you learn your bargaining skills from a Durotar boar, or was that natural?\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Durotar has two seasons: red dust, and hotter red dust. Both taste awful.", "CHUCKLE" },
      { "emote", "exhales a flat, grim chuckle. \"An orc blacksmith told me my armor looked battle-tested. That is polite Orcish for ruined.\"", "CHUCKLE" },
      { "say", "Keep your tusks clean, %t. Razor Hill runs out of bandages before sundown.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Why did the wolf refuse to chase the orc baker? Because the bread was already tougher than leather!", "LAUGH" },
      { "emote", "laughs heartily, tusks bobbing with cheer. \"What do you call an orc who whispers in a tavern? Either asleep or plotting dessert!\"", "LAUGH" },
      { "emote", "nudges %t with a sunny tusked grin. \"Stick with me, %t - Orgrimmar has the loudest jokes and the biggest roasts!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "I asked the ancestors for a smooth trail through Durotar. They pointed at a cliff and told me to build character.", "CHUCKLE" },
      { "emote", "chuckles warmly with gentle pride. \"Even the fiercest Frostwolf curls up by the hearth once the snow starts falling.\"", "CHUCKLE" },
      { "say", "May the ancestors bless your aim, %t - because your jokes certainly hit their mark!", "LAUGH" },
    },
  },
  Tauren = {
    honorable = {
      { "say", "Why do tauren walk so calmly through narrow doorways? Experience, mostly, and two very expensive chandeliers.", "CHUCKLE" },
      { "emote", "lets out a deep, courteous chuckle. \"Never rush a kodo in Mulgore. You only arrive at the same time, just much louder.\"", "CHUCKLE" },
      { "say", "Stand tall, %t - though perhaps stand slightly sideways on Thunder Bluff's elevators.", "LAUGH" },
    },
    boisterous = {
      { "say", "HA! What is the fastest way down from Thunder Bluff? Stepping onto the lift half a second too late!", "LAUGH" },
      { "emote", "stamps a hoof and bellows with laughter. \"Why do gnomes hate standing behind tauren in the auction house? Total solar eclipse!\"", "LAUGH" },
      { "emote", "beams down at %t with a booming belly laugh. \"Careful on the rope bridges, %t - I sneeze once and the whole mesa sways!\"", "LAUGH" },
    },
    mystic = {
      { "say", "I gazed into the Mulgore clouds seeking an omen. The cloud looked remarkably like a napping kodo.", "CHUCKLE" },
      { "emote", "tilts the horned head with quiet amusement. \"Why do plainstriders never carry feathers when you need them? Because nature loves irony.\"", "CHUCKLE" },
      { "say", "The wind across the bluff whispered your name, %t. Mostly to ask where you left your boots.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Why did the tauren open an inn at the bottom of the Thunder Bluff lift? Guaranteed business every five minutes.", "LAUGH" },
      { "emote", "rubs a horn tip with a sly chuckle. \"A goblin tried to sell me a tiny stool once. I used it as a coaster.\"", "CHUCKLE" },
      { "emote", "smiles slyly at %t. \"Trust me, %t - if you ever lose a wager in Mulgore, just pay in fresh clover and walk away rich.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "The Thunder Bluff elevator has claimed more Horde heroes than the centaur ever did.", "CHUCKLE" },
      { "emote", "gives one low, gravelly rumble of dry mirth. \"People say tauren are patient. Try waiting three hours behind a stubborn kodo.\"", "CHUCKLE" },
      { "say", "Watch the edge of the bluff, %t. The ground below is terribly unforgiving.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Why did the tauren bard switch from flute to war drum? Hooves are terrible on tiny finger holes!", "LAUGH" },
      { "emote", "chuckles deeply, horns bobbing with campfire mirth. \"What do you call a dancing kodo? An earthquake with good rhythm!\"", "LAUGH" },
      { "emote", "grins warmly at %t. \"Ever try herding plainstriders in Mulgore, %t? Best comedy show in Kalimdor!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "I meditated under An'she's light for three hours until a curious calf chewed clean through my cloak hem.", "CHUCKLE" },
      { "emote", "lets out a gentle, earthy laugh. \"The Earth Mother made us tall so we could see trouble coming - and bump into every tavern beam.\"", "LAUGH" },
      { "say", "May the plains stay wide beneath your feet, %t, and may no rogue lift catch you napping!", "CHUCKLE" },
    },
  },
  Scourge = {
    honorable = {
      { "say", "People claim the Forsaken lack manners. Nonsense - I always catch my jaw before yawning in polite company.", "CHUCKLE" },
      { "emote", "inclines the head with dry, courtly humor. \"Never challenge a Forsaken to a breath-holding contest. It is dreadfully unsporting.\"", "CHUCKLE" },
      { "say", "It is an honor fighting beside you, %t - you bring enough pulse for both of us.", "LAUGH" },
    },
    boisterous = {
      { "say", "HA! What did the Undercity apothecary say when the cauldron turned purple? Good news, we invented a new soup!", "LAUGH" },
      { "emote", "laughs so hard a loose shoulder bone clicks loudly. \"Why did the Forsaken fail stealth class? Knees sounded like wind chimes!\"", "LAUGH" },
      { "emote", "claps %t on the back with a rattling roar of laughter. \"Stick with me, %t - if a boss knocks my head off, just roll me toward the loot!\"", "LAUGH" },
    },
    mystic = {
      { "say", "I consulted the whispers of the Undercity canals. They mostly complained about the damp.", "CHUCKLE" },
      { "emote", "tilts the skull with faint, eerie amusement. \"What is the difference between a Forsaken and a fine wine? Both improve after a cellar nap.\"", "CHUCKLE" },
      { "say", "The shadows tell me you are in fine health, %t. Enjoy that warm heartbeat while it lasts.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Why do Undercity merchants love the elevators? Every time the door closes too fast, free salvage drops right to the bottom.", "LAUGH" },
      { "emote", "steeples bony fingers with a wicked chuckle. \"The Royal Apothecary Society calls it a tonic. Everyone else calls it evidence.\"", "CHUCKLE" },
      { "emote", "grins slyly at %t, stitches creaking. \"Do not worry, %t - if you fall in battle, I promise not to auction your boots right away.\"", "LAUGH" },
    },
    grim = {
      { "say", "Brill's tavern serves ale that could wake the dead. Clearly it worked on me.", "CHUCKLE" },
      { "emote", "lets out a hollow, deadpan chuckle. \"I died once already. Compared to repair bills, it was a bargain.\"", "CHUCKLE" },
      { "say", "Relax, %t. You look livelier than half of Tirisfal Glades already.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Why did the Forsaken join the tavern choir? Nobody else can hit a high note AND rattle percussion at the same time!", "LAUGH" },
      { "emote", "chuckles brightly and taps a spare rib like a xylophone. \"How do you compliment a cook in Brill? Tell them the stew has real body!\"", "LAUGH" },
      { "emote", "grins cheerily at %t. \"Do not mind the creaking, %t - that just means I am excited for the next pull!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "I gave thanks in the quiet dark of Tirisfal this morning, and a passing bat applauded. Or possibly sneezed.", "CHUCKLE" },
      { "emote", "chuckles softly with warm graveyard grace. \"Even the Forgotten Shadow smiles when a Forsaken forgets where they left a boot.\"", "CHUCKLE" },
      { "say", "May the Shadow keep your spirit light, %t - and considerably warmer than mine!", "LAUGH" },
    },
  },
  Skyborne = {
    honorable = {
      { "say", "Why do Windshapers make such courteous houseguests? Because we rarely touch the carpet.", "CHUCKLE" },
      { "emote", "smoothes a stray feather with quiet dignity and a warm chuckle. \"A Valanaar captain once tried marching in mud. We never spoke of it again.\"", "CHUCKLE" },
      { "say", "You walk with steady grace, %t - though you might still enjoy learning how to glide over puddles.", "LAUGH" },
    },
    boisterous = {
      { "say", "HA! What is the hardest part of visiting Durotar for a Skyborne? Realizing the dirt stays down there on purpose!", "LAUGH" },
      { "emote", "ruffles the feathers and lets out a bright, breezy laugh. \"Why do skycutters never get stuck in Barrens traffic? Better parking!\"", "LAUGH" },
      { "emote", "grins wide at %t with playful swagger. \"Hold onto your hat, %t - next time I leap off a ledge, I am bringing you along!\"", "LAUGH" },
    },
    mystic = {
      { "say", "I read the future in a drifting feather on Zephras Isle. It landed straight in my tea. Clear enough omen.", "CHUCKLE" },
      { "emote", "tilts the head with serene dry wit. \"What did the standing stones say when the storm arrived? Nothing. They are stones.\"", "CHUCKLE" },
      { "say", "The high winds speak fondly of %t, though they admit your cloak flaps terribly in a crosswind.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Why did the shen'dorei hide Zephras Isle in the clouds for ages? Have you seen the price of ground-level rent?", "LAUGH" },
      { "emote", "twirls a feather between two fingers with a sly grin. \"Never bet against a Skyborne in a footrace. We rarely use our feet.\"", "CHUCKLE" },
      { "emote", "winks at %t with smooth, airy amusement. \"Careful, %t - keep leaving your pack open and a stray updraft might donate your snacks to me.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Everybody envies the open sky until a seagull steals lunch at three hundred feet.", "CHUCKLE" },
      { "emote", "lets out a single dry chuckle while flicking dust off a feather. \"Falling is easy. Remembering to catch the wind is the tricky part.\"", "CHUCKLE" },
      { "say", "Stay on solid ground if you like, %t. Fewer pigeons up close.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Why did the Skyborne fail the Thunder Bluff elevator test? Kept gliding off the platform and waving on the way down!", "LAUGH" },
      { "emote", "giggles lightly, feathers fluttering in delight. \"What is a Windshaper's worst enemy in a tavern? A low ceiling and a big sneeze!\"", "LAUGH" },
      { "emote", "beams cheerfully at %t. \"Forgive the stray feathers, %t - think of them as free souvenirs from Zephras Isle!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "I offered a quiet prayer to the four winds this morning, and the west wind blew my hat straight into Orgrimmar.", "CHUCKLE" },
      { "emote", "chuckles warmly, lifting an open palm to the breeze. \"The sky teaches humility - especially whenever you misjudge a landing.\"", "LAUGH" },
      { "say", "May gentle breezes always lift your spirits, %t, and never tangle your cloak in a dungeon!", "CHUCKLE" },
    },
  },
}
RL.RACE_LINES.SHARED.death = {
  Troll = {
    honorable = {
      { "emote", "falls to the knees, tusks to the dust, one fist clenched on the heart. \"Tell the Darkspear I did not run.\"", "KNEEL" },
      { "emote", "rises slowly, flesh knitting, and nods to %t. \"A troll mends. Thank you for guarding the body, {pal}.\"" },
      { "say", "Bwonsamdi offered a bargain. I told him I have unfinished business, and he laughed.", "NOD" },
    },
    boisterous = {
      { "emote", "crashes down like a felled tree and groans loudly. \"OW! That one will make a SONG, {pal}!\"" },
      { "emote", "springs up, wounds closing with a hiss, and cracks the neck at %t. \"Did anyone miss me? Troll regeneration, {pal}! I was only dead a minute!\"" },
      { "say", "Trolls regenerate! Bwonsamdi can wait in line behind my enemies!", "ROAR" },
    },
    mystic = {
      { "emote", "lies still, a faint smile beneath the tusks, and the eyes roll up to the loa. \"I hear the drums of the other side. They are beautiful.\"", "KNEEL" },
      { "emote", "sits up slowly, shaking off the grave dust, and meets the gaze of %t. \"Bwonsamdi sent me back. He says I owe him a favor.\"" },
      { "say", "Death is a door, {pal}, and the keeper of it has a long ledger. Mine was not yet due." },
    },
    cunning = {
      { "emote", "crumples with a theatrical sigh, one eye still open. \"Bwonsamdi, we should talk terms. Surely a troll can negotiate.\"" },
      { "say", "Back on my feet after a clever deal. The loa owe me one now.", "CHUCKLE" },
      { "emote", "blinks up at %t and bares a tusk in a crooked smile. \"Bwonsamdi was just starting to like my price, {pal}. I owe you a favor.\"" },
    },
    grim = {
      { "emote", "sinks down, one hand pressed to the earth. \"The dark is near. Tell the Darkspear I did not run.\"" },
      { "say", "Bwonsamdi will wait. I am not done.", "KNEEL" },
      { "emote", "grips the hand of %t and hauls upright. \"You pulled me back from Bwonsamdi. I owe you.\"" },
    },
    jovial = {
      { "emote", "flops over with a groan, tongue lolling, then grins. \"Ow! Somebody tell Bwonsamdi I was only visiting!\"", "LAUGH" },
      { "say", "Not dead, only resting! A troll regenerates, you know, and I am regenerating very dramatically." },
      { "emote", "sits up, brushes dirt off the crest, and beams at %t. \"You brought me back, {pal}! The first rum is on me!\"" },
    },
    spiritual = {
      { "say", "Bwonsamdi, keeper of the dead, be gentle with me. I have always left you a cup of rum." },
      { "emote", "wakes with a long breath and touches both tusks. \"Bwonsamdi let me go! Praise the loa, I owe that one a drink.\"" },
      { "emote", "grips the hand of %t and presses it to the heart. \"The loa sent you to fetch me back, {pal}. Bless you!\"", "THANK" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "sinks to one knee, a fist still pressed to the chest. \"I fall facing the foe. Carry my name to Grommash Hold, {pal}.\"" },
      { "emote", "rises slowly and clasps the forearm of %t. \"You called me back from the ancestors' fire. I will not waste the gift.\"", "THANK" },
      { "say", "Death weighs lightly on a warrior who kept the oath. Tell the clan I held." },
    },
    boisterous = {
      { "emote", "topples like a felled tree and shakes the ground from Razor Hill to Orgrimmar. \"Ha! Worth it! Tell the Horde I went down swinging, and BIG!\"", "LAUGH" },
      { "emote", "sits up and seizes %t in a crushing grip. \"You brought me back! Now where is the Horde's grog? I earned two!\"", "CHEER" },
      { "say", "The ancestors sent me back! They said the feast is not ready without me!", "ROAR" },
    },
    mystic = {
      { "emote", "falls and lies smiling at the sky, as at an old companion. \"Draenor is on the other side. It is greener than I remembered.\"" },
      { "emote", "opens the eyes and finds %t kneeling close. \"I walked among the ancestors a moment. They said it was not yet time, and that you were right to call.\"" },
      { "say", "The spirit-wolves ran beside me, and I ran with them. Odd, to return to the dust.", "NOD" },
    },
    cunning = {
      { "emote", "crumples in the red dust of Durotar, then cracks one eye open toward %t. \"Do not search the pockets yet. I am merely resting.\"" },
      { "emote", "slumps in the dust, one hand quietly hiding a dagger. \"Death is a negotiation. I will return with better terms, ancestors permitting.\"" },
      { "say", "The ancestors and I have an understanding. They send me back, for a cut." },
    },
    grim = {
      { "emote", "falls to one knee, then the other, and looks up at %t. \"Tell the clan I did not run.\"" },
      { "emote", "lies still in the dust, fist still around the axe. \"Draenor's dead call me. Not yet. Not yet.\"" },
      { "say", "I have seen the grey of the camps. I can wait one more breath for the ancestors to decide." },
    },
    jovial = {
      { "emote", "drops flat in the dust and gives %t a weak thumbs up. \"Ha! Tell the ancestors to save me a seat. And the boar!\"", "LAUGH" },
      { "emote", "flops onto the red rock and laughs until the ribs ache. \"Ow. Ow! Do that again! I felt the Warsong drums!\"" },
      { "say", "I am up, I am up! You cannot keep a stubborn orc down for long!", "CHEER" },
    },
    spiritual = {
      { "say", "Ancestors, I come to your fire. Keep a seat warm for me." },
      { "emote", "wakes with a gasp and presses a palm to the earth. \"The ancestors sent me back. There is more to do.\"" },
      { "emote", "grips the hand of %t and rises. \"The spirits answered, and they sent you, {pal}. Dabu. Praise them.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "sinks to both knees, one hand still gripping the earth. \"Mother, I come to you. Let the Bloodhoof know I did not turn back.\"", "KNEEL" },
      { "emote", "rises slowly and bows to %t, horns nearly touching the ground. \"You called me back from the Spirit Rise. I will not forget this debt.\"" },
      { "say", "The ancestors greeted me, but told me it was not yet my hour. I will honor that.", "NOD" },
    },
    boisterous = {
      { "emote", "topples like a felled oak and shakes the ground one last time. \"Tell the herd... I was LOUD!\"" },
      { "emote", "pops up, shakes the dust from the mane, and booms at %t. \"Ha! The ancestors tried to hold me, but I kicked until they let go!\"", "LAUGH" },
      { "say", "Dead, and it was dull! Wake me when the real fight starts, ancestors, and not before!" },
    },
    mystic = {
      { "emote", "lies still while the wind carries the sound of distant drums. \"The Spirit Rise calls. Not yet. Not yet.\"" },
      { "emote", "opens the eyes slowly and finds %t standing in the light. \"I walked the long grass beyond the mesas. You were there to guide me back.\"" },
      { "say", "Dying is a door in the dream. I met the ancestors there, and found it opens both ways." },
    },
    cunning = {
      { "emote", "lies still, one eye cracking open to count who is left standing. \"Death is only a bargain with the Earth Mother. I mean to haggle for more time, {pal}.\"" },
      { "emote", "sits up slowly, shakes the horns, takes in %t, and smiles faintly. \"I came back. The ancestors sent me. I owe you now. Please do not collect before I plan how to pay.\"" },
      { "say", "The ancestors were kind. I asked for another turn, and they only asked what I would offer.", "NOD" },
    },
    grim = {
      { "emote", "falls heavily, horns scraping the dirt, and does not rise. \"Tell the Bluff I held. Tell them nothing else.\"", "KNEEL" },
      { "emote", "rises slowly on shaking hooves with a hand on the arm of %t and a long, hard breath." },
      { "say", "The spirits sent me back. They are not done with the plains. Nor am I.", "NOD" },
    },
    jovial = {
      { "emote", "goes down like a felled Mulgore oak and lets out a surprised, booming laugh. \"Oof! The Earth Mother is harder than she looks!\"", "LAUGH" },
      { "emote", "heaves upright on wobbly hooves and wraps %t in a huge, grateful hug. \"You brought me back! I will tell the elders of Thunder Bluff you are a hero!\"" },
      { "say", "Back already? The ancestors said the feast was not cooked yet, so they sent me home to help!", "LAUGH" },
    },
    spiritual = {
      { "say", "Earth Mother, I return to you. Hold me gently." },
      { "emote", "wakes with a long breath and presses a palm to the grass. \"The Earth Mother is not finished with me. Praise be.\"" },
      { "emote", "takes the hand of %t and rises slowly. \"The Earth Mother sent you to me, {pal}. Bless you.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "sinks to one knee, a hand still on the hilt. \"I have died before. It is a habit I mean to break. Tell {folk} I held.\"", "KNEEL" },
      { "emote", "rises from the ground and bows to %t. \"Twice now death has failed to keep me, and twice I am in your debt.\"", "BOW" },
      { "say", "The grave knows me, and I know it. I will rise again, with my honor intact.", "NOD" },
    },
    boisterous = {
      { "emote", "falls apart in several large pieces, laughing all the way down. \"Ha! Not again! Somebody fetch an Apothecary and some thread, I am in pieces!\"", "LAUGH" },
      { "emote", "reassembles with a crunch and grins up at %t. \"You rescued me! Back from the grave twice in one lifetime! I will tell all of Brill LOUDLY!\"", "THANK" },
      { "say", "Dead again! That is a new record, and I intend to beat it!" },
    },
    mystic = {
      { "emote", "slumps, and a thin green mist leaves the body to hover a moment. \"The veil opens once more. I have crossed it before, in Deathknell, and I will cross it again.\"" },
      { "emote", "stirs, eyes flaring, as the magic of %t pulls the spirit back. \"You called me back from the other side. It was quiet there. Quieter than the Undercity.\"" },
      { "say", "Three whispers I heard in the grave. The Dark Lady's was the kindest. Do you wish to know what they said?" },
    },
    cunning = {
      { "emote", "collapses with a theatrical sigh, one eye still open, still counting. \"Check the pockets after, {pal}. I hid a few things in the wrong ones.\"" },
      { "say", "Dying again. I have done this before, and I still negotiate better than Death does." },
      { "emote", "rises, brushes grave dirt from the coat, pats every pocket, and nods to %t. \"Thank you. I will not mention what you looked at while I was down.\"" },
    },
    grim = {
      { "emote", "falls like a corpse, without a sound, the eyes open on nothing. \"Again.\"" },
      { "say", "I have been dead before. It was quieter." },
      { "emote", "rises slowly, stiff, and nods at %t. \"Dragged back from the grave. Fine.\"" },
    },
    jovial = {
      { "emote", "collapses with a clatter and a long, cheerful sigh. \"Oh dear. Go on without me! I will be right here in the dirt, probably!\"" },
      { "say", "Dead again! At this rate I will be owed a discount!", "LAUGH" },
      { "emote", "sits up, pops the jaw back in, and beams at %t. \"Up and about! Thank you, {pal}, I was just getting comfortable down there!\"" },
    },
    spiritual = {
      { "say", "Back to the Shadow, then. It always has room for one more." },
      { "emote", "rises with a creak of old bones and bows the head. \"The Shadow sent me back. It is not done with me.\"" },
      { "emote", "grips the hand of %t and stands. \"You called me back from the dark, {pal}. Bless you, and praise the Shadow.\"", "THANK" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "sinks to one knee, a hand pressed to the chest and the feathers in the hair sagging. \"I fall, but I do not break. Tell Valanaar that I held until the end.\"", "KNEEL" },
      { "emote", "rises slowly, steadying on the arm of %t, and bows the head. \"I am in your debt for this second breath. The wind lent it, and you lifted me. I will spend it well.\"", "BOW" },
      { "say", "Let the winds carry me back to Zephras Isle if I fall. If I stand, let it be at your side, {pal}." },
    },
    boisterous = {
      { "emote", "crashes flat on the back with both arms flung out, staring up at the sky. \"Ha! Not a single wing, and I still fell the whole way! Somebody pick me up, I want to do that again!\"", "LAUGH" },
      { "emote", "bounces to the feet, grabs the shoulders of %t and shakes them hard. \"You did it! You pulled me out of the dust! I will name a skycutter after you!\"", "CHEER" },
      { "say", "Death has the wrong elf, {pal}! I have far too much shouting left in me!" },
    },
    mystic = {
      { "emote", "lies utterly still, a single feather stirring beside the cheek. \"The wind slips away through the lungs, and I drift with it. Listen for me.\"" },
      { "emote", "opens both eyes slowly and touches %t on the sleeve. \"The wind brought me back to the shore, and your hand was waiting.\"" },
      { "say", "I have seen how thin the air becomes, {pal}. It is not a place to stay. I am back for now." },
    },
    cunning = {
      { "emote", "falls with theatrical grace, one eye cracking open to watch %t. \"Do not look so pleased. I am only resting. Planning, really. The wind will bring me back.\"" },
      { "emote", "goes limp, feathers drifting loose on the wind. \"Well. That was not on the list. Add it for next time.\"" },
      { "say", "Dead, perhaps. Never beaten. I intend to rise and send the winds the bill." },
    },
    grim = {
      { "emote", "sinks to both knees, feathers stirring, eyes on %t. \"Tell Valanaar... no. Tell no one. I will tell it myself.\"" },
      { "emote", "rises slowly, breath hard, a hand on the wounded side, the wind in the feathers. \"Not yet. The wind spirits are still owed.\"" },
      { "say", "If the wind spirits are listening, I am not finished." },
    },
    jovial = {
      { "emote", "collapses flat with a cheerful sigh, then waves weakly to %t. \"Tell the sky I fell with style! And that I was heroic. And handsome!\"" },
      { "emote", "sits up, blinking, and pats down the feathers one by one. \"Still here! Walk on Air would have been a lovely thing to have a moment ago!\"", "LAUGH" },
      { "say", "Ow! Hard dust, harder lesson. Zephras Isle never hit that hard! Help me up and I shall laugh about it by supper!" },
    },
    spiritual = {
      { "say", "Winds, carry me gently. I am not afraid." },
      { "emote", "wakes with a long breath and smiles at the breeze on the face. \"The winds blew me back. Praise them.\"" },
      { "emote", "grips the hand of %t and rises lightly. \"The winds sent you to me, {pal}. Bless you.\"", "THANK" },
    },
  },
}
RL.RACE_LINES.SHARED.welcome = {
  Troll = {
    honorable = {
      { "emote", "bows low to the newcomer, a hand over the heart. \"You are welcome at our fire. The Darkspear take in those who need a home.\"", "BOW" },
      { "emote", "offers a clasped forearm to %t. \"Sen'jin's people were once strangers on a stranger shore. You will not be one here.\"" },
      { "say", "Whoever stands with us, we stand with. That has been the Darkspear way since the islands.", "NOD" },
    },
    boisterous = {
      { "emote", "claps the newcomer's shoulder with a hand like a boulder. \"A NEW face! Pull up a stump! We have rum, raptor, and almost no rules!\"", "CHEER" },
      { "emote", "drags %t toward the fire by the arm. \"You are one of ours now, {pal}! The loa insist! I insist louder!\"" },
      { "say", "WELCOME! Tell the Echo Isles! Tell Durotar! Tell the rum barrel!", "LAUGH" },
    },
    mystic = {
      { "emote", "walks a slow circle around the newcomer, scattering a pinch of herbs. \"The spirits already know you. They are only waiting for us to catch up.\"" },
      { "emote", "traces a mark on the brow of %t with a thumb of warm ash. \"There. Now the loa will know you walk with the Darkspear.\"" },
      { "say", "You were expected, {pal}. The smoke has told stories of you for days." },
    },
    cunning = {
      { "emote", "slides a small juju charm into the hand of the newcomer. \"Welcome to Fantasy Force. A first gift. Consider it an investment.\"" },
      { "say", "Welcome, {pal}. We keep good company and good loot, and Bwonsamdi has no claim on any of us. Yet.", "CHUCKLE" },
      { "emote", "looks over %t with a quick, appraising grin. \"Welcome to the guild, {pal}. I like you already. That is usually a mistake.\"" },
    },
    grim = {
      { "emote", "nods once at the newcomer. \"Welcome. Fantasy Force keeps its own, like the Darkspear.\"" },
      { "say", "A guild is a drum fire in a cold night. Keep it lit.", "NOD" },
      { "emote", "grips the shoulder of %t. \"Welcome, {pal}. Do not let us down.\"" },
    },
    jovial = {
      { "emote", "throws both arms wide, grinning from tusk to tusk. \"Welcome to Fantasy Force, {pal}! Sit! Eat! The fish is fresh!\"", "CHEER" },
      { "say", "Another one for the tribe! The Darkspear always said the more the merrier, and the loa agree!" },
      { "emote", "tosses a ripe fruit to %t and laughs. \"Welcome, {pal}! Catch! That is how we say it on the Echo Isles.\"" },
    },
    spiritual = {
      { "emote", "hangs a small blessed charm round the newcomer's neck. \"From the shrine, {pal}. The loa welcome you, and so do the Darkspear.\"", "CHEER" },
      { "say", "Welcome! Sen'jin taught us that a new friend is a blessing from the loa. We are blessed again today." },
      { "emote", "sprinkles a pinch of sacred ash over %t. \"Now the loa know your face, {pal}. Welcome among us.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "strikes a fist to the chest before the newcomer. \"Welcome to Fantasy Force. Our banner is yours now, as is our fire, as among the old clans.\"", "BOW" },
      { "emote", "clasps the forearm of %t in the warrior's grip. \"You are kin now. The clan stands behind you, and you behind it.\"" },
      { "say", "In the old Horde, orcs were bound by blood. Here we are bound by choice, and it holds stronger. Welcome, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "slams a keg on the table and cracks it open with a fist. \"Welcome to Fantasy Force! Drink the grog! Eat the boar! Brawl like an orc!\"", "CHEER" },
      { "emote", "slaps %t between the shoulder blades and nearly sends them across the room. \"You are in the loudest orc guild in Kalimdor now, and there is no leaving!\"", "LAUGH" },
      { "say", "New blood! Somebody beat a drum, and somebody else fetch the boar!", "CHEER" },
    },
    mystic = {
      { "emote", "sprinkles a pinch of red dust on the new member's shoulder. \"There. The ancestors know your name now, and so does the guild.\"" },
      { "emote", "studies %t for a long breath and nods once. \"The ancestors said you would come. They did not say how welcome you would be. I add that.\"" },
      { "say", "Another thread joins the cloth. Welcome to Fantasy Force, {pal}." },
    },
    cunning = {
      { "emote", "slides a guild-stamped copper into the palm of %t. \"Welcome to the clan. The first coin is free. The rest, we shall see.\"", "BOW" },
      { "emote", "leans on a pillar of Grommash Hold with an easy, knowing smile. \"The rules here are few: be useful, be loyal, and never trust an orc at dice.\"" },
      { "say", "Pull up a stool. We are the clever ones of the Horde, and now so are you." },
    },
    grim = {
      { "emote", "offers a forearm to %t and clasps it hard. \"Welcome. The clans lost much, so we keep our own close.\"", "NOD" },
      { "emote", "looks the newcomer over, then makes room by the fire. \"Sit. The nights in Durotar are long and the Alliance is patient.\"" },
      { "say", "You are blood to us now. Do not make us bury you." },
    },
    jovial = {
      { "emote", "sweeps %t into a huge, back-thumping hug. \"Welcome, welcome! Everyone who joins gets a bowl of boar stew!\"", "CHEER" },
      { "emote", "slides a full mug of grog down the table. \"Drink! We are a loud bunch, but a loyal one. Zug zug!\"" },
      { "say", "Another face! The more the merrier! Lok'tar!", "LAUGH" },
    },
    spiritual = {
      { "emote", "marks the newcomer's brow with a thumb of red Durotar clay. \"Now the ancestors know your face. Welcome!\"", "CHEER" },
      { "say", "Welcome to the fire, {pal}. Our ancestors are your ancestors now. That is the Horde way." },
      { "emote", "sprinkles ash over the shoulders of %t. \"The spirits of the clans welcome you, {pal}. Be blessed among us.\"", "BOW" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lays a palm on the shoulder of the newcomer and bows the horns. \"Welcome to Fantasy Force. Our fire has room, and the Earth Mother's blessing is wide.\"", "BOW" },
      { "emote", "offers %t the place of honor beside the herd's fire. \"You are among kin now, whatever your tribe. Sit, and eat.\"" },
      { "say", "Fantasy Force asks for loyalty, and gives it back. Welcome, {pal}.", "NOD" },
    },
    boisterous = {
      { "emote", "slaps the new arrival on the back hard enough to lurch them a step. \"Welcome! Pull up a stump! We have kodo stew and a whole guild of troublemakers!\"", "CHEER" },
      { "emote", "sweeps %t into a hug that lifts them off the ground. \"Fantasy Force! The greatest herd on Kalimdor, and now larger!\"" },
      { "say", "A new face! Thunder Bluff itself would stop to cheer, and it never stops for anything!", "APPLAUD" },
    },
    mystic = {
      { "emote", "studies the newcomer a long moment, as if reading the spirits. \"The Earth Mother led you here. Fantasy Force is only where the road bends.\"" },
      { "emote", "presses a thumb lightly to the brow of %t. \"There. Now the winds of Mulgore know you. They will find you wherever you roam.\"" },
      { "say", "I dreamed of an empty seat at our fire on the Spirit Rise. Now it is filled, and the dream is quiet." },
    },
    cunning = {
      { "emote", "clasps a forearm and appraises the new face with a slow, measuring look. \"Welcome to Fantasy Force, {pal}. A good guest is worth a herd, and you look like a good guest.\"", "NOD" },
      { "emote", "presses a small carved totem token into the hand of %t with a wink. \"Keep this. It means nothing, but every shu'halo elder will wonder what it means.\"" },
      { "say", "Fantasy Force keeps a long ledger of favours, {pal}. You start with a clean page. Do try to keep it that way for a day.", "CHUCKLE" },
    },
    grim = {
      { "emote", "looks the newcomer over for a long moment, horns level, then nods once. \"Welcome to Fantasy Force. Few last on the road. Stay among them.\"", "NOD" },
      { "emote", "sets a place by the fire for %t, as the old tribes did on the long road, and does not speak." },
      { "say", "You are one of us now. The plains are wide, and the dead are many. Stand with us.", "SALUTE" },
    },
    jovial = {
      { "emote", "sweeps the newcomer into a hug that lifts them off the ground, laughing the whole time. \"Welcome to Fantasy Force, {pal}! You are family now, and family eats first!\"", "CHEER" },
      { "emote", "drums a happy rhythm on a barrel for %t, hooves stamping time. \"A new face! Pull up a seat by the fire, we saved you the softest one!\"" },
      { "say", "Welcome to the herd, {pal}! There is room at the fire, room at the table, and always room for a laugh!", "WAVE" },
    },
    spiritual = {
      { "emote", "ties a small totem charm to the newcomer's belt. \"Carved in Thunder Bluff and blessed by the Earth Mother. Welcome!\"", "CHEER" },
      { "say", "Welcome, {pal}. The Earth Mother sends us the ones we need. You are one of them." },
      { "emote", "lays a broad hand on the head of %t. \"The Earth Mother welcomes you to this family, {pal}, and so do I.\"", "BOW" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "offers an open pale hand and a slow bow to the newcomer. \"Welcome. The Forsaken know what it is to have no place to stand, and Fantasy Force will give you one.\"" },
      { "emote", "clasps the arm of %t in the old Lordaeron greeting. \"Welcome, {pal}. You are among those who keep their word.\"", "NOD" },
      { "say", "Sit with us. The fire no longer warms me, but I will gladly keep a place for you at it.", "BOW" },
    },
    boisterous = {
      { "emote", "slams open the door of the guild hall and bellows into it. \"NEW BLOOD! Not literally! We are not hungry! Welcome, pull up a coffin!\"", "CHEER" },
      { "emote", "throws a heavy arm about %t. \"Welcome to Fantasy Force! Everyone here is a little dead inside, and some of us outside, too!\"", "LAUGH" },
      { "say", "Another one for the guild! Pull up a crypt, grab a mug, and do not mind the smell!" },
    },
    mystic = {
      { "emote", "turns to the newcomer, eyes bright as marsh-lights. \"I saw you in a dream beneath the Undercity. You were already one of us.\"" },
      { "emote", "bows to %t, tracing a small rune of welcome in the air. \"The Shadow brought you here, {pal}. It brings no one by chance.\"" },
      { "say", "Welcome. All roads end in the dark, but this one stops at a warm hall on the way.", "NOD" },
    },
    cunning = {
      { "emote", "circles %t once, appraising, then bows with a thin smile. \"Welcome to Fantasy Force. The Royal Apothecary Society keeps worse ledgers than we do.\"" },
      { "say", "Welcome. We take on newcomers the way the Undercity takes on tunnels: carefully, and with traps." },
      { "emote", "slides a small, unlabelled vial across the table. \"A welcome gift. It is not plague. Probably.\"" },
    },
    grim = {
      { "emote", "inclines the head toward %t, the stitches in the neck creaking. \"Welcome. Few places take in the Forsaken. This one does.\"" },
      { "say", "You are in. Do not make the dead regret it.", "NOD" },
      { "emote", "steps aside from the doorway and gestures with a cold hand toward a fire the dead cannot feel." },
    },
    jovial = {
      { "emote", "opens both arms to %t with a rattle of ribs. \"Welcome, welcome! We have snacks! Well, you do, I am dead and only enjoy the smell!\"" },
      { "say", "Welcome to Fantasy Force! The company is lively, and that is a miracle in the Forsaken line of work!", "CHEER" },
      { "emote", "shakes a hand so eagerly the rotted wrist comes loose, then hands it back with an apologetic bow." },
    },
    spiritual = {
      { "emote", "presses a small carved bone charm into the newcomer's hand. \"Blessed in the Undercity. Welcome among us.\"", "CHEER" },
      { "say", "Welcome, {pal}. We were forsaken once. Here, no one is. Praise the Shadow for that." },
      { "emote", "bows to %t with grave courtesy. \"The Forgotten Shadow welcomes you, {pal}, and so do the Forsaken.\"", "BOW" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "steps forward, bows to %t, and clasps their forearm in the old Skyborne manner. \"Be welcome in Fantasy Force. A guild is a company that keeps its word, and you are among it now.\"", "BOW" },
      { "say", "We are few, and we are wide-flung, but we keep faith. You are one of us, {pal}.", "NOD" },
      { "emote", "places a feather in an open palm and holds it out to the newcomer. \"Keep it as a sign. Where there is a place on Zephras Isle, there is a place for you.\"" },
    },
    boisterous = {
      { "emote", "sweeps %t into an enormous hug and swings them in a circle. \"A new face! Welcome to Fantasy Force! Nobody here is quiet, so you will fit in on the winds!\"", "CHEER" },
      { "say", "Make room, make room! A new face has joined, {pal}, and they are already one of us!", "APPLAUD" },
      { "emote", "whistles a loud, clear note across the whole camp and spreads both arms. \"That was the Fantasy Force welcome! You are lucky it was not a gale!\"" },
    },
    mystic = {
      { "emote", "regards %t quietly, head tilted, as if the newcomer were a sky not seen before. \"The wind turned toward you as you came. It rarely does that for just anyone.\"" },
      { "say", "You are not a stranger. You are a breeze that had not found us yet, {pal}." },
      { "emote", "traces a small circle in the air over the newcomer, then lets the hand fall. \"There. The wind knows you now, and so do we.\"" },
    },
    cunning = {
      { "emote", "steps to %t with a sweep of the arm and a measuring eye. \"Welcome. In the guild we trade in favours, secrets, and the occasional sandwich. Nobody trades in the sky, so you are safe.\"", "BOW" },
      { "emote", "tilts the head, feathers sliding like a curtain. \"A new face. Ask me anything. I will answer something, and it may even be true.\"" },
      { "say", "Welcome aboard. The shen'dorei hide in plain sight, and the best seats are the ones nobody has noticed yet." },
    },
    grim = {
      { "emote", "gives %t a long, steady look, then a short nod, the wind in the feathers. \"You are one of us now. That is not a gift, it is a weight. Carry it well.\"", "NOD" },
      { "emote", "shifts aside to make room at the edge of the fire. \"Sit. The Horde took in the Windshapers. We take in whoever stands.\"" },
      { "say", "Welcome. Learn the names of the others. Above the clouds or below, someone must be remembered." },
    },
    jovial = {
      { "emote", "sweeps a low bow to %t, feathers nodding. \"Welcome, welcome! The dust is terrible and the company is wonderful!\"", "BOW" },
      { "emote", "pulls out a chair with a flourish. \"Come in, come in! We have room for one more, and for a very silly hat.\"" },
      { "say", "Welcome to the guild! I used to live on a floating island, and this is nearly as nice as Zephras Isle!", "LAUGH" },
    },
    spiritual = {
      { "emote", "ties a blessed feather into the newcomer's hair. \"Now the winds will know you. Welcome!\"", "CHEER" },
      { "say", "Welcome, {pal}. The wind spirits lifted our island so we would never be alone. Neither will you." },
      { "emote", "bows to %t, feathers stirring in a gentle breeze. \"The winds welcome you to this family, {pal}, and so do I.\"", "BOW" },
    },
  },
}
RL.RACE_LINES.SHARED.recruit = {
  Troll = {
    honorable = {
      { "emote", "stands tall and lays a hand on the guild banner. \"Fantasy Force seeks those who keep their word. The Darkspear would be glad to know you.\"", "SALUTE" },
      { "emote", "extends an open palm to %t. \"Stand with Fantasy Force, {pal}. Sen'jin taught us a tribe is made, not born.\"" },
      { "say", "We are few, like the Darkspear, but we keep faith. Fantasy Force has a place by the fire if you seek one.", "NOD" },
    },
    boisterous = {
      { "emote", "bangs a drum with a fist, drawing every eye. \"FANTASY FORCE needs YOU! We have rum, glory and a very large troll!\"", "ROAR" },
      { "emote", "points a finger the size of a spear at %t. \"Join Fantasy Force, {pal}! I will even carry your things! Briefly!\"" },
      { "say", "Fantasy Force is recruiting! Bring an axe, a spell, or a tusk-sized appetite! The loa approve!", "CHEER" },
    },
    mystic = {
      { "emote", "casts a handful of bones on the ground and reads them with a slow nod. \"The bones spell it out: Fantasy Force needs one more soul. Perhaps yours.\"" },
      { "emote", "holds a feathered fetish before %t and watches it turn. \"The loa point at you, {pal}. They rarely point without reason.\"" },
      { "say", "Fantasy Force is a fire in the dark. The spirits say some wanderers are meant to sit beside it." },
    },
    cunning = {
      { "emote", "beckons with a crooked finger, a juju charm swinging from the wrist. \"Fantasy Force. Good company, fair shares, and nobody asks where the loot came from.\"" },
      { "say", "Looking for a guild? Fantasy Force sells a simple deal: friends, fortune and the favor of the loa." },
      { "emote", "leans toward %t, smile sly. \"A word, {pal}. Fantasy Force has a place for sharp minds. Interested?\"" },
    },
    grim = {
      { "emote", "plants both feet and watches the crowd over the tusks. \"Fantasy Force needs fighters. Are you one?\"" },
      { "say", "The Darkspear learned on the Echo Isles to stand together or fall. Fantasy Force. Ask me.", "NOD" },
      { "emote", "fixes a steady look on %t. \"Fantasy Force has room for you, {pal}. Say yes or walk on.\"" },
    },
    jovial = {
      { "emote", "waves a long arm at the crowd, grinning. \"Fantasy Force wants YOU, {pal}! Friends, feasts and fights, all in one!\"", "CHEER" },
      { "say", "Join Fantasy Force! The Darkspear say a bigger fire is a warmer fire!" },
      { "emote", "bounces up to %t on both big toes. \"Looking for a guild, {pal}? Fantasy Force is the best! I am a little biased.\"" },
    },
    spiritual = {
      { "say", "Fantasy Force, {pal}! We share our fires, our fights and our offerings. Even the loa approve." },
      { "emote", "holds up a carved juju painted with the guild's colors. \"Blessed at the shrine. Fantasy Force has room for you.\"" },
      { "emote", "offers %t a ripe fruit from the shrine basket. \"A gift of the loa, {pal}. Come and share many more with Fantasy Force.\"", "NOD" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "stands tall at the gates of Orgrimmar, banner in hand. \"Fantasy Force seeks warriors of honor. Stand with the Horde, stand with us.\"" },
      { "emote", "offers a hand to %t, palm open and steady. \"A clan banner is only as strong as those who carry it. Will you carry ours?\"" },
      { "say", "Fantasy Force keeps its word, shares its fire and guards its own. Any orc is welcome to ask.", "NOD" },
    },
    boisterous = {
      { "emote", "bellows from atop a barrel in the Valley of Strength. \"Fantasy Force wants YOU! Free grog! Free glory! Free bruises!\"", "CHEER" },
      { "emote", "claps %t on the shoulder and spins them toward the guild banner. \"You look like you can swing something! Come join the finest brawlers in the Horde!\"", "POINT" },
      { "say", "Join Fantasy Force! We have boar, we have axes, and the singing is only a bit tuneless!", "LAUGH" },
    },
    mystic = {
      { "emote", "draws a rune in the air and lets it fade. \"Fantasy Force. The ancestors told me to look for one who walks alone. Perhaps you.\"" },
      { "emote", "meets the eyes of %t and holds them. \"The ancestors whispered your path, and I think it bends toward us.\"" },
      { "say", "There is a fire in Fantasy Force that does not die. Come warm your hands, {pal}." },
    },
    cunning = {
      { "emote", "flicks a Fantasy Force token across the table toward %t. \"Interested in guild work? Fair pay, loud Horde glory, and I take only my cut, clan or no clan.\"" },
      { "emote", "leans in with a sly, tusky grin. \"Fantasy Force is looking. We have loot, we have loyalty, and I know where the best deals hide.\"" },
      { "say", "Join Fantasy Force. The Horde taught me to read the fine print, and I will even explain it. Possibly." },
    },
    grim = {
      { "emote", "plants a Fantasy Force banner in the dust before %t. \"Fantasy Force needs those who do not flinch, like the Warsong. Do you?\"" },
      { "emote", "stands at the edge of the road with arms crossed. \"The Horde needs fighters. Join Fantasy Force.\"" },
      { "say", "The Alliance will not rest. Neither will the Horde. Fantasy Force has a place for you." },
    },
    jovial = {
      { "emote", "bellows at the crowd and waves %t closer with a mug. \"Fantasy Force wants you! Fine company, fine loot, and Horde stories louder than a war drum!\"", "CHEER" },
      { "emote", "hoists a Fantasy Force banner and shakes it like a Warsong pennant. \"Join us! We have wolves, we have boar, we have one very loud orc!\"" },
      { "say", "Come join Fantasy Force! The Horde laughs louder than the Alliance can scream! Lok'tar!", "LAUGH" },
    },
    spiritual = {
      { "say", "Fantasy Force keeps the old ways, {pal}. We honor the ancestors and stand together." },
      { "emote", "holds a guild banner up to the wind. \"The spirits of the air carry our name. Come and stand under it.\"" },
      { "emote", "offers %t a cup of grog, then pours a splash on the dust first. \"For the ancestors. The rest is for you, if you join us.\"", "NOD" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "stands tall at the edge of the road, one hand raised for notice. \"Fantasy Force seeks brave hearts. Come stand with us, as the tribes once stood together on the plains.\"" },
      { "emote", "inclines the horns to %t. \"Are you without a herd? Fantasy Force would be honored to count you among its own.\"" },
      { "say", "We ask for honor, not for rank, as the tribes asked of each other. Speak to me if that suits you." },
    },
    boisterous = {
      { "emote", "climbs onto a crate and bellows across the crowd. \"FANTASY FORCE wants YOU! Bring your axe, your bow, your appetite, and your worst jokes! The Bloodhoof are already inside!\"", "ROAR" },
      { "emote", "waves a huge arm at %t, nearly knocking over a vendor. \"You! Right there, you! The herd with the loudest cheers on the plains is looking for you!\"" },
      { "say", "Join Fantasy Force! The Venture Company can keep its sawmills, we have all the fun, and the trees of Mulgore!", "CHEER" },
    },
    mystic = {
      { "emote", "gazes into the crowd, then points a calm finger at no one in particular. \"Someone here has been dreaming of a guild. Fantasy Force is the answer, as the Earth Mother always answers.\"" },
      { "emote", "holds a carved totem toward %t, eyes half closed. \"The totem hums near you, as the totems of Thunder Bluff do. Fantasy Force listens for those who hear it.\"" },
      { "say", "Those who wander should know there is a fire at Fantasy Force, like the herd-fires of the old wandering tribes. It burns for the lost." },
    },
    cunning = {
      { "emote", "leans close to a passer-by and taps a horn, as though sharing a secret. \"Fantasy Force is looking for sharp eyes, {pal}. Come and tell me what you can sniff out.\"" },
      { "emote", "presses a guild token into the palm of %t with a slow smile. \"Fantasy Force. The best bargain on the plains, and I would not say it if it were not true.\"" },
      { "say", "The Venture Company felled half of Mulgore for profit. Fantasy Force only wants your loyalty. A better trade, {pal}.", "POINT" },
    },
    grim = {
      { "emote", "stands beside the guild banner, still as a standing stone on the plains, watching the crowd. \"Fantasy Force. The road is long. Better with company.\"", "NOD" },
      { "emote", "fixes a heavy gaze on %t from beneath the horns and taps the guild crest." },
      { "say", "Fantasy Force has a place for hands that do not shake. The plains are not safe. We are the nearest thing to it.", "SALUTE" },
    },
    jovial = {
      { "emote", "waves a guild banner like a tribal standard and bellows over the crowd, horns bobbing. \"Fantasy Force wants you! Meals, laughs, and the best company on any plain!\"", "CHEER" },
      { "emote", "throws a huge arm around %t, grinning. \"Join Fantasy Force, {pal}! We have bread, we have drums, and we have plenty of room.\"" },
      { "say", "Fantasy Force has fine friends, fine fires, and fine feasts! Come and see, {pal}!", "WAVE" },
    },
    spiritual = {
      { "say", "Fantasy Force walks the path of the Earth Mother, {pal}: gentle with friends, fierce for the Horde." },
      { "emote", "plants a small carved totem in the earth beside the road. \"Fantasy Force. A tribe of good hearts, blessed and strong.\"" },
      { "emote", "offers %t a hand, palm up. \"The Earth Mother made us to live in tribes, {pal}. Fantasy Force could be yours.\"", "NOD" },
    },
  },
  Scourge = {
    honorable = {
      { "say", "We are Forsaken, and we kept our word when we had nothing else. Fantasy Force seeks the same. Join us.", "NOD" },
      { "emote", "holds out a pale hand to %t. \"Fantasy Force has a place for you, {pal}. We ask only your honor.\"", "BOW" },
      { "emote", "stands straight beneath the guild tabard, as a Lordaeron guardsman once stood at the gate. \"Fantasy Force is recruiting. Speak to me.\"" },
    },
    boisterous = {
      { "emote", "bangs a ladle against a rusty helm in the middle of the street. \"FANTASY FORCE IS RECRUITING! Living or dead, we do not discriminate!\"", "CHEER" },
      { "emote", "throws an arm over %t, jaw clacking. \"Join Fantasy Force! The company is loud, the dead are loyal, and the funerals are cheap!\"" },
      { "say", "Looking for a guild? Fantasy Force has glory, loot, and at least one fully functioning skeleton!", "ROAR" },
    },
    mystic = {
      { "say", "The shadows told me you were seeking something, {pal}. Fantasy Force is what you seek." },
      { "emote", "presses a scroll of bone-white parchment into the hand of %t. \"Fantasy Force. Read it when the moon is high.\"" },
      { "emote", "traces the words Fantasy Force in a thread of green light that lingers in the cold air." },
    },
    cunning = {
      { "emote", "draws %t aside with a cold hand on the shoulder. \"Fantasy Force is recruiting. We offer coin, glory, and one very discreet apothecary.\"" },
      { "say", "The Dark Lady wants the Horde strong. Fantasy Force needs able hands. The terms are generous, if you do not read them." },
      { "emote", "slips a folded note into a pocket that was recently empty. \"Fantasy Force, with the Apothecaries' compliments. Read it alone.\"" },
    },
    grim = {
      { "emote", "fixes %t with a long stare. \"Fantasy Force needs fighters, not mourners. We already have graves for that.\"" },
      { "say", "We are recruiting. The dead are already accounted for, so bring the living." },
      { "emote", "plants a Forsaken banner at the roadside, the cloth gone grey with grave dirt, and says nothing more." },
    },
    jovial = {
      { "emote", "bounds up to %t, nearly shedding an arm. \"Fantasy Force wants you! We have friends, glory, and excellent funeral rates!\"" },
      { "say", "Looking for a guild? Come to Fantasy Force! We are so friendly we welcome the dead and the living alike!", "CHEER" },
      { "emote", "waves a flyer that is mostly Undercity mold, grinning with a loose jaw." },
    },
    spiritual = {
      { "say", "Fantasy Force takes in the forgotten, {pal}, just as the Shadow took us in. Come and be remembered." },
      { "emote", "holds up a guild tabard, careful not to tear it with bony fingers. \"Fantasy Force. Faithful to the end, and past it.\"" },
      { "emote", "offers %t a cold, open hand. \"The Shadow keeps the forsaken, {pal}. Fantasy Force keeps its friends. Join us.\"", "NOD" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "stands tall with a hand over the heart and addresses %t directly. \"Fantasy Force seeks those who keep their oaths, as the Windshapers do. If that is you, there is a place for you.\"" },
      { "say", "We fly together, we hold the line together, and we remember our debts. Fantasy Force has room for one more, {pal}.", "SALUTE" },
      { "emote", "offers a hand, palm up, as steady as a stone on the Shen'dar Highlands. \"A guild is a promise. Will you make this one with us?\"" },
    },
    boisterous = {
      { "emote", "leaps onto a crate and points a finger straight at %t. \"YOU! Yes, you! Fantasy Force wants you, and I will shout louder than a Zephras gale until you say yes!\"", "POINT" },
      { "say", "Fantasy Force has the best company, the loudest elf and a very big appetite for adventure! Join us, {pal}!", "CHEER" },
      { "emote", "waves a bundle of feathers like a banner and spins it overhead. \"Recruiting! Recruiting! Come soar with the best loudmouths in Azeroth!\"" },
    },
    mystic = {
      { "emote", "stops by %t as if drawn there by a draft, and tilts the head. \"The wind brought me to you for a reason. I think the reason is Fantasy Force.\"" },
      { "say", "Some doors open only for those who hear the wind in them, {pal}. Fantasy Force has such a door." },
      { "emote", "holds out a feather and lets the breeze turn it slowly between two fingers. \"If it settles on your side, you are meant to join.\"" },
    },
    cunning = {
      { "emote", "beckons %t closer with two fingers and a sly smile. \"Fantasy Force is looking for the right sort. You may be the wrong sort, which is better. The shen'dorei know how to spot a hidden talent.\"" },
      { "emote", "turns a feather over like a calling card. \"Join Fantasy Force. The pay is poor, the stories are excellent, and the secrets are shared.\"" },
      { "say", "Psst. Fantasy Force has open seats. Do not tell the High Order.", "CHUCKLE" },
    },
    grim = {
      { "emote", "stands tall, arms folded, the wind pulling at the feathers, eyes on %t. \"Fantasy Force needs people who stay. Are you one?\"" },
      { "emote", "lowers the voice to a hard, even tone. \"The Horde is a war. Fantasy Force does not leave its own behind, as the wind spirits did.\"" },
      { "say", "Fantasy Force. Few words. Many scars. Room for one more under the same sky.", "NOD" },
    },
    jovial = {
      { "emote", "waves a feather like a banner at %t. \"Fantasy Force wants you! We have laughter, battle, and, once a week, cake!\"", "WAVE" },
      { "emote", "spreads both hands as if showing a whole sky of choices. \"Come fly with us, {pal}! Fantasy Force has a place with your name on it!\"" },
      { "say", "Looking for a guild? Fantasy Force has laughs, friends, and not once have I been bored since leaving the skies!", "CHEER" },
    },
    spiritual = {
      { "say", "Fantasy Force welcomes every soul the winds bring, {pal}. Perhaps they brought you to us." },
      { "emote", "holds the guild banner up into the breeze and lets it fly. \"The winds carry our name. Follow it, and join us.\"" },
      { "emote", "offers %t a hand, palm up like a feather. \"The winds blew you this way for a reason, {pal}. Fantasy Force is the reason.\"", "NOD" },
    },
  },
}
RL.RACE_LINES.SHARED.taunt = {
  Troll = {
    honorable = {
      { "emote", "stands calm and unarmed before the Alliance, tusks high, and slowly shakes the head in pity. \"Few have faced a Darkspear and learned from it.\"", "NO" },
      { "emote", "salutes %t with exaggerated courtesy and points toward the sea they will need. \"Go home, {pal}. The Horde is not a place for you.\"", "SALUTE" },
      { "emote", "bows low to the Alliance, a flourish the Darkspear keep for fallen opponents. \"A courtesy, before the end. We are not savages, whatever you were told.\"", "BOW" },
    },
    boisterous = {
      { "emote", "bellows with laughter at the Alliance and slaps both knees. \"HA! The Alliance! Like a raptor with no teeth!\"", "LAUGH" },
      { "emote", "flexes both massive arms at %t and bares every tusk. \"Come on, little one! I have two big toes and I will use them both!\"", "FLEX" },
      { "emote", "waggles the two big toes of one foot at the Alliance, grinning wildly. \"Bring more of you! The Echo Isles needs fish bait!\"", "RUDE" },
    },
    mystic = {
      { "emote", "points a bone fetish at the Alliance and mutters a very slow hex. \"The bones are not kind to you today.\"", "POINT" },
      { "emote", "stares at %t with a faint, knowing smile. \"Bwonsamdi is already drawing up your papers. He is thorough.\"", "CHUCKLE" },
      { "emote", "draws a thumb across the throat, then tips an imaginary hat to the Alliance. \"A kind word to the loa on your behalf. They did not listen.\"", "CHICKEN" },
    },
    cunning = {
      { "emote", "counts the Alliance on long troll fingers, then shakes the head with a pitying smile. \"Not enough fingers for all your mistakes.\"", "NO" },
      { "emote", "bows to the Alliance with elaborate courtesy, a shrunken head dangling from one hand. \"After you, please. Bwonsamdi insists.\"", "BOW" },
      { "emote", "points at %t, then at a skull fetish on the belt, and grins. \"There is room for one more.\"", "POINT" },
    },
    grim = {
      { "emote", "stares at the Alliance over the tusks without blinking and draws a slow finger across the throat. \"Soon.\"", "POINT" },
      { "emote", "spits on the ground toward the Alliance, a Darkspear hex without a word.", "RUDE" },
      { "emote", "holds the gaze of %t and slowly sharpens a throwing spear. \"Come closer.\"", "FLEX" },
    },
    jovial = {
      { "emote", "laughs until the tusks rattle at the Alliance and slaps a knee. \"Ha ha ha! Is that your army?\"", "LAUGH" },
      { "emote", "dances a little Darkspear jig at the Alliance, arms flapping. \"Come and catch me!\"", "DANCE" },
      { "emote", "waves cheerfully at %t, tusks grinning wide. \"Bye bye!\"", "WAVE" },
    },
    spiritual = {
      { "emote", "laughs and points at the Alliance. \"Not one of your gods would last a night with the loa!\"", "LAUGH" },
      { "emote", "shakes the head at the Alliance and taps the juju at the belt. \"Bwonsamdi is waiting for you. Be polite to him.\"", "NO" },
      { "emote", "points at %t, then at the sky. \"The loa have seen your face, {pal}. Pray they forget it.\"", "POINT" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "salutes the Alliance with cold, perfect formality and a single raised fist. \"The Horde stands here. Come and learn what that means.\"", "SALUTE" },
      { "emote", "points an axe at %t and mouths a single word: mak'gora. \"Mak'gora, if there is honor in you.\"", "POINT" },
      { "emote", "shakes a tusked head slowly at the Alliance, sorrowful over such poor courage.", "NO" },
    },
    boisterous = {
      { "emote", "bangs an axe on a shield until the Alliance can hear nothing else. \"Lovely banner! Shame about the Horde fire that is coming for it!\"", "ROAR" },
      { "emote", "pounds the chest and bellows at %t, tusks bared. \"Even a scorpid from Durotar hits harder than you!\"", "LAUGH" },
      { "emote", "laughs a Durotar-sized laugh until the Alliance covers its ears.", "LAUGH" },
    },
    mystic = {
      { "emote", "stares at the Alliance as if reading names already written in the red dust. \"The ancestors have your names. They are not telling.\"", "POINT" },
      { "emote", "smiles at %t and shakes a rattle of bone and red dust. \"Do not worry. The wolves are only curious.\"", "CHUCKLE" },
      { "emote", "turns away from the Alliance, listening to the ancestors, and slowly nods.", "NOD" },
    },
    cunning = {
      { "emote", "tosses a copper at %t, then picks it back up with the same Shattered Hand flick. \"Alliance coin, orc fingers. Funny how that always works out.\"", "CHUCKLE" },
      { "emote", "bobs up and down in a clucking crouch, glaring at the Alliance. \"Run along, lion cub. The Warchief will send word if we need you.\"", "CHICKEN" },
      { "emote", "points at an Alliance banner and mimes a sad, tiny funeral with a Horde drum beat on the chest.", "POINT" },
    },
    grim = {
      { "emote", "stares down %t, tusks bared, and slowly drags a thumb across the throat.", "RUDE" },
      { "emote", "turns away from the Alliance with a snort, as if they were not worth the axe. \"Not today. Not worth the Frostwolf steel.\"", "NO" },
      { "emote", "spits into the red dust and gives one slow, mocking clap. \"Draenor's dead bled more than your whole army.\"", "APPLAUD" },
    },
    jovial = {
      { "emote", "doubles over with laughter at %t and slaps a knee. \"Ha! Is this all the Alliance has? Lok'tar!\"", "LAUGH" },
      { "emote", "flexes both arms and flashes a huge tusky grin at the Alliance.", "FLEX" },
      { "emote", "stomps a Durotar jig, tusks wagging. \"Lok'tar! Come dance with me!\"", "DANCE" },
    },
    spiritual = {
      { "emote", "laughs at the Alliance and thumps the chest. \"My ancestors fought yours. Mine are still laughing!\"", "LAUGH" },
      { "emote", "slams a fist into the dust and roars. \"The earth itself is Horde, Alliance! It does not want you here!\"", "ROAR" },
      { "emote", "points at %t, then down at the ground. \"The ancestors will judge you, {pal}. Pray they are kind.\"", "POINT" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "stands tall, folds both arms, and regards the Alliance with a calm, heavy stare. \"The plains remember who built Thunder Bluff. Do the Alliance?\"", "NO" },
      { "emote", "gives %t a courteous dip of the horns and a very slow, very patient look. \"You may leave now. I will not ask twice.\"", "SALUTE" },
      { "say", "Walk away, Alliance, while the Earth Mother is still patient with you.", "NO" },
    },
    boisterous = {
      { "emote", "drops to all fours, paws the ground, and snorts like a bull kodo. \"Come at me, Alliance, or run back to your walls!\"", "ROAR" },
      { "emote", "turns around and wiggles the tail at %t. \"Come back when you have grown some horns!\"", "RUDE" },
      { "say", "Is that all the Alliance has? A Bloodhoof calf could hold you back!", "LAUGH" },
    },
    mystic = {
      { "emote", "traces a slow sign in the air, as if cursing you with something quiet. \"The winds of Mulgore do not speak your name, Alliance. They have forgotten you already.\"", "POINT" },
      { "emote", "tilts the head at %t and chuckles low, like distant thunder. \"Poor thing. The Earth Mother gave you not even a shadow to be proud of.\"", "CHUCKLE" },
      { "say", "Do you hear that? It is the plains laughing at you.", "LAUGH" },
    },
    cunning = {
      { "emote", "tips a horn at the Alliance and sharpens a hunting knife, smiling slowly. \"Do keep walking. The Barrens are lovely this time of year, and so full of places to disappear.\"", "CHUCKLE" },
      { "emote", "pats the belt pouch, points at the Alliance, then shakes a horned head in mock pity.", "NO" },
      { "emote", "bows slowly to %t with a smile too calm to trust. \"After you. I insist. The grass is soft for falling.\"", "BOW" },
    },
    grim = {
      { "emote", "stares down the Alliance from beneath the horns and raises two fingers, then lowers them one at a time, counting the dead.", "POINT" },
      { "emote", "turns a back to the Alliance, utterly unafraid, and plants a hoof in the dust. \"You are not worth the arrow.\"", "NO" },
      { "emote", "stamps one hoof before %t, the dust settling like grave soil. \"Come, then. The Earth Mother is waiting.\"", "POINT" },
    },
    jovial = {
      { "emote", "doubles over laughing at the Alliance, slapping both knees until the hooves leave the ground.", "LAUGH" },
      { "emote", "waggles two fingers on either side of the head like horns and prances in a happy circle. \"Come and get it, little ones!\"", "DANCE" },
      { "emote", "puffs out the chest at %t and flexes both arms, horns gleaming, grinning. \"Is that all your kingdom has to offer?\"", "FLEX" },
    },
    spiritual = {
      { "emote", "stamps a hoof and bellows at the Alliance. \"The Earth Mother does not know your names!\"", "ROAR" },
      { "emote", "shakes the horned head slowly at the Alliance, like an elder at a foolish calf.", "NO" },
      { "emote", "points at %t, then at the sky. \"An'she sees everything you do, {pal}. She is not impressed.\"", "POINT" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "salutes the Alliance with perfect Lordaeron military precision, hollow eyes unblinking. \"Lordaeron's dead are watching, and not one of us will look away.\"", "SALUTE" },
      { "emote", "stands motionless before %t, a fallen soldier of Lordaeron daring them to look away.", "POINT" },
      { "say", "You left Lordaeron to rot. We rose anyway. Come and face what you made.", "ROAR" },
    },
    boisterous = {
      { "emote", "pops the jaw off, waves it at the Alliance, and clacks it back on, laughing. \"Still attached! Come closer, Alliance, and see what the Undercity builds to last!\"", "LAUGH" },
      { "emote", "blows a raspberry at %t, and a little grave dust comes out too.", "RUDE" },
      { "say", "Alliance! Come closer! I want to see which of you looks fresh! The Forsaken do not waste a corpse!", "ROAR" },
    },
    mystic = {
      { "emote", "stares into the faces of the Alliance and whispers something that makes them glance over their shoulders. \"The Dark Lady's banshees are already behind you. Do not turn around.\"", "POINT" },
      { "emote", "slowly shakes the head at %t, as if reading how they will die.", "NO" },
      { "say", "Your names are already carved on a tomb in Tirisfal. Do not worry; the stone is patient.", "POINT" },
    },
    cunning = {
      { "emote", "bows low to %t and holds out a plague vial labelled in perfect handwriting: for the Alliance. \"A free sample from the Royal Apothecary Society.\"", "BOW" },
      { "emote", "counts the Alliance on bony fingers, then shrugs, unimpressed.", "CHUCKLE" },
      { "emote", "mimes pouring something green over the Alliance, and winks. \"The Undercity sends its regards.\"", "RUDE" },
    },
    grim = {
      { "emote", "looks at %t, then at the ground, and points to a plot already marked. \"Your grave is dug, Alliance.\"", "POINT" },
      { "emote", "draws one finger slowly across the throat at the Alliance and does not blink. \"The Scourge was kinder.\"", "RUDE" },
      { "emote", "shakes the head slowly at the Alliance, as at a grave not worth the digging.", "NO" },
    },
    jovial = {
      { "emote", "waves at %t with a skeletal hand, grinning like a corpse at a feast. \"Come visit the Undercity, Alliance! We will keep a coffin warm for you!\"", "WAVE" },
      { "emote", "does a little jig and flicks a rib at the Alliance for luck.", "DANCE" },
      { "emote", "falls over laughing, jaw hanging, then points at the Alliance and rises again. \"Is that all, Alliance? We have died of worse!\"", "LAUGH" },
    },
    spiritual = {
      { "emote", "laughs a dry, rattling laugh at the Alliance. \"Your Light forgot us. It will forget you too!\"", "LAUGH" },
      { "emote", "points at the Alliance, then at the ground. \"Pray, if you like. The Shadow is already waiting for you.\"", "POINT" },
      { "emote", "shakes the head at %t, a jaw creaking. \"I will pray for you, {pal}. The Shadow takes everyone in the end.\"", "NO" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "regards %t with a long, level look, then turns away as if the Alliance were not worth a second glance. \"A fine cloak, for someone who cannot even keep to the sky.\"", "NO" },
      { "emote", "bows with exaggerated courtesy, one hand fluttering like a feather. \"An Alliance banner! How charming. We Windshapers have a word for such banners: scenery.\"", "BOW" },
      { "emote", "folds both arms and shakes the head slowly, like a Valanaar tutor watching a student drop a kite.", "NO" },
    },
    boisterous = {
      { "emote", "cups both hands to the mouth and bellows across the field at %t. \"OI, ALLIANCE! The wind is already telling the whole sky what a fine target you make!\"", "ROAR" },
      { "emote", "stretches both arms wide and pretends to flap, grinning wide. \"Look at me! I am the High Order! I am afraid of anything that is not a ley line!\"", "CHICKEN" },
      { "emote", "points at the nearest Alliance banner, falls about laughing, and has to be held up by a wingmate, feathers shaking.", "LAUGH" },
    },
    mystic = {
      { "emote", "regards %t with eyes half closed, murmuring something to the wind. \"The air tells me you are afraid. It tells me, also, that you should be.\"", "POINT" },
      { "emote", "lets a feather drift down at the Alliance feet, then looks up with a thin smile. \"A gift. It is the lightest thing you will carry today.\"", "RUDE" },
      { "emote", "raises one finger, tilts the head as if the wind spirits whispered something, and slowly shakes the head.", "NO" },
    },
    cunning = {
      { "emote", "lets a feather drift down onto %t, then looks away, bored. \"Is the Alliance's best all you have? I brought a second plan just for amusement.\"", "CHICKEN" },
      { "emote", "tips an invisible hat to the Alliance and counts imaginary coins into an empty palm. \"Even the High Order blushes for you.\"", "BOW" },
      { "say", "Ley lines are scars on the land, and the Alliance walks them like children on a rope.", "LAUGH" },
    },
    grim = {
      { "emote", "stares flatly at %t, then slowly shakes the head. \"Alliance. The wind spirits stayed away. Now I understand.\"", "NO" },
      { "emote", "draws a thumb across the throat, once, unhurried, under the empty sky. \"Come closer. Make it simple.\"", "RUDE" },
      { "say", "Every sight my skysight has says you fall first.", "POINT" },
    },
    jovial = {
      { "emote", "doubles over laughing at %t, wiping a tear with a feather. \"Alliance! I came all the way from the sky for this!\"", "LAUGH" },
      { "emote", "bounces on the toes and blows a loud, wobbly raspberry at the Alliance. \"Wind Blessed, and I still caught you flat-footed!\"", "RUDE" },
      { "say", "Bring your best, Alliance! I will bring snacks and the laughter of Zephras Isle!", "CHEER" },
    },
    spiritual = {
      { "emote", "laughs and lets the wind toss a handful of dust at the Alliance. \"The winds do not like you either!\"", "LAUGH" },
      { "emote", "waves the Alliance off with a flick of the fingers, and a sudden gust follows. \"Off you blow.\"", "WAVE" },
      { "emote", "points at %t as the wind rises. \"The winds have your scent, {pal}. They will tell us where you hide.\"", "POINT" },
    },
  },
}

-- ------------------------------------------------------------------ Mage --
RL.RACE_LINES.MAGE = {}
RL.RACE_LINES.MAGE.mage = {
  Troll = {
    honorable = {
      { "emote", "sets a thick book on the knee, the pages glowing a faint green. \"Few trolls carry a spellbook. I carry it with the honor of the Darkspear behind it.\"" },
      { "emote", "touches the tusk to the book's cover as a sign of respect. \"Mojo and magic both answer a steady hand. Ask, and I will serve, {pal}.\"" },
      { "say", "A mage among the Darkspear is a rare thing. I intend to be a worthy one." },
    },
    boisterous = {
      { "emote", "slams a huge book shut with a thunderous clap, sending sparks flying. \"Mage for hire! A troll with a SPELLBOOK! The loa are still laughing!\"" },
      { "emote", "flips the pages with a gigantic thumb and whoops at the sparks. \"Fire, water, portals! If it has a spell, this troll has probably set it on fire! Juju cannot do that!\"" },
      { "say", "The only troll who reads AND throws fireballs! Step right up, {pal}, before the book bites!" },
    },
    mystic = {
      { "emote", "holds a bone and a book side by side, murmuring to both. \"The old mojo and the new magic are cousins. They share a language, if you listen.\"" },
      { "emote", "lets a trail of violet sparks drift from the fingertip, watching them like omens. \"The arcane sings like the drums, {pal}. Slightly out of tune.\"" },
      { "say", "Bwonsamdi watches those who bargain with power. I bargain with books, and he is... amused." },
    },
    cunning = {
      { "emote", "shuffles a deck of glowing rune cards with long fingers. \"A troll mage. Rare, so the price is rare too. Portals, water, fire: ask.\"" },
      { "say", "Mojo with a spellbook. The loa find it funny, and so will your enemies. Hire me, {pal}." },
      { "emote", "taps a tusk against the cover of a battered spellbook. \"The Darkspear taught me hexes. The books taught me fire. Together, they are for sale.\"" },
    },
    grim = {
      { "emote", "holds a spellbook against the chest, tusks set and eyes hard. \"Mage. Water, portals, fire. Ask.\"" },
      { "say", "A troll with a spellbook. Laugh once. See what happens." },
      { "emote", "lets a flame gutter in a palm, then snuffs it out with a Darkspear hex. \"Fire when you need it. Portals when you must run.\"" },
    },
    jovial = {
      { "emote", "waves a spellbook like a drumstick, grinning. \"A troll mage! The loa say it cannot be done, so naturally I did it twice!\"" },
      { "say", "Need water, bread or a door to Orgrimmar? Just holler, {pal}! This troll conjures with a smile." },
      { "emote", "sets a little spark dancing between two tusks. \"Fire, frost and a very good story. All three are free if you ask nicely!\"" },
    },
    spiritual = {
      { "emote", "lays a hand on the spellbook and bows to the loa before opening it. \"Even mojo with books needs a blessing.\"" },
      { "say", "The loa gave this troll a quick mind and a strange gift for the arcane. I praise them for both, {pal}." },
      { "emote", "hangs a small juju from the end of the staff. \"So the loa keep watch on every spell.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "opens a spellbook with the care of a warrior unsheathing a blade. \"An orc mage serves the Horde like any warrior. Water, bread and portals are yours for the asking.\"" },
      { "emote", "lets a mote of arcane light settle on an open palm. \"The clans laughed at the book, {pal}. They stopped laughing when the portal opened.\"" },
      { "say", "Blade or spell, the orc's oath is the same. If the Horde has need of it, I will make it." },
    },
    boisterous = {
      { "emote", "slams a spellbook the size of a Warsong shield onto the table. \"MAGE! An ORC mage! Laugh now, you will be thirsty later!\"" },
      { "emote", "conjures a fireball and juggles it in huge green orc hands. \"Anyone hungry? Thirsty? Need a portal? Do not worry, I only drop the fireballs on the Alliance!\"" },
      { "say", "They said orcs are too loud for magic! They were right! WATCH THIS!" },
    },
    mystic = {
      { "emote", "turns a page that was blank a moment ago. \"The elements spoke to the Warchief. The arcane speaks to me. Both are old, both are patient.\"" },
      { "emote", "draws a violet glyph in the air that fades like breath on a cold morning in Durotar. \"Water from a spring that does not exist, bread from nowhere. What do you need, {pal}?\"" },
      { "say", "The clans laughed at an orc with a spellbook, but the book chose me. I only read where it opens." },
    },
    cunning = {
      { "emote", "flips open a thick spellbook with the same tusky grin as a trader opening a ledger. \"Portals, water, bread. Orc magic, cheap and fast.\"" },
      { "emote", "rests a finger on a spellbook propped against a coin pouch. \"The clans laughed at an orc mage. I send them the bill for the portal.\"" },
      { "say", "Need a portal, a snack, or a spell? Name your price. The Horde takes coin, favours, and interesting secrets." },
    },
    grim = {
      { "emote", "stands with a book clenched in one orc fist, cold blue light on the knuckles. \"I traded the axe for the arcane. Ask what you need.\"" },
      { "emote", "turns a page with a calloused thumb. \"Durotar's dust taught me patience. Magic asked for more.\"" },
      { "say", "The elders of the clans said an orc mage was a waste. I am not a waste." },
    },
    jovial = {
      { "emote", "holds the spellbook up like a prize boar leg. \"Look! Orc and magic! Who would have thought? Not the clans, and they laughed!\"" },
      { "emote", "conjures a puff of smoke that smells of roasting boar and bows with a flourish. \"Your cheerful orc mage is here!\"" },
      { "say", "Need a spell? Need a portal? Need a laugh? I am your orc, Horde style!" },
    },
    spiritual = {
      { "emote", "sets the spellbook down and bows to the ancestors before opening it. \"The clans laughed. The ancestors did not.\"" },
      { "say", "The spirits gave this orc a gift no one expected, {pal}. I honor it by sharing it." },
      { "emote", "presses a fist to the heart before every spell. \"For the ancestors, who saw something in me.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "opens a hand and a little arcane light gathers, steady as a lantern. \"I studied the arcane in Lordaeron's halls before the plague. My craft is yours for honest service, {pal}.\"", "BOW" },
      { "say", "Water, bread, a portal: ask, and I will not refuse. The plague took my Lordaeron, not my training." },
      { "emote", "straightens the tattered robe, once the proud colors of a Lordaeron magus. \"At your service. The arcane is a discipline, and a dead mind keeps it as well as a living one.\"" },
    },
    boisterous = {
      { "emote", "flicks fire from the fingertips and lights a cheerful bonfire on the nearest tombstone. \"Mage for hire! Portals, water, bread, and explosions! Extra explosions on request!\"" },
      { "say", "Step right up! Wizard, corpse, and the cheapest portal service in the Plaguelands! Ask me anything!" },
      { "emote", "juggles three glowing orbs with bony hands and drops one, which goes off, to rattling delight. \"Oops! Mage! Water! Portals! Do not just stand there!\"" },
    },
    mystic = {
      { "emote", "draws a slow sigil in the air, and the green light of the Undercity answers it. \"The arcane remembers me, though I have been dead. Ask what you need, {pal}.\"" },
      { "say", "Water for the thirsty, a door for the lost. I have both, and the grave has no use for either." },
      { "emote", "lets motes of pale violet drift around the skull-white fingers, like lingering ghosts." },
    },
    cunning = {
      { "emote", "fans a spellbook open to a page of prices, written in a neat Lordaeron hand. \"A mage for hire. Dalaran taught me the arcane, the Undercity taught me the prices.\"" },
      { "say", "Need a portal, {pal}? My rates are cheaper than a funeral." },
      { "emote", "turns the pages with a bony thumb, each stamped with a faint plague seal. \"Spells for hire. The ink is only slightly infectious.\"" },
    },
    grim = {
      { "emote", "raises a hand and arcane light flickers, pale against bone. \"A mage. Lordaeron's magi died before the Scourge. I rose after.\"" },
      { "say", "Spells, portals, water. Ask once, and the dead answer once." },
      { "emote", "closes a plague-stained spellbook with a dry snap and waits, bone fingers drumming." },
    },
    jovial = {
      { "emote", "juggles three sparks and one very small bone. \"Mage for hire! Portals, water, and the occasional accidental sheep!\"" },
      { "say", "Need a mage? I trained before things got a little dead! I still have the touch!" },
      { "emote", "makes a spark dance between two bare finger bones, grinning with a jaw hanging loose." },
    },
    spiritual = {
      { "emote", "bows the head over the spellbook in a short prayer to the Shadow. \"I was a mage of Lordaeron once. I am one still, by grace.\"" },
      { "say", "The plague took my breath, {pal}, but the Shadow left me my spells. I give praise by sharing them." },
      { "emote", "lets a pale flame burn in a bony palm. \"Every spell is a prayer the Light never heard.\"" },
    },
  },
}
RL.RACE_LINES.MAGE.water = {
  Troll = {
    honorable = {
      { "emote", "conjures cool flasks of water and sets them out with both hands, palms up. \"Drink deep, {pal}. A Darkspear never lets a guest go thirsty.\"" },
      { "emote", "pours a little water on the ground first, for the loa. \"The spirits take the first sip. The rest is yours, friend.\"" },
      { "say", "On the Echo Isles, the sea gave us fish. Here, my magic gives you water." },
    },
    boisterous = {
      { "emote", "waves a hand and a whole barrel of ice-cold water appears with a crash. \"DRINK! Pour it until your tusks chatter, {pal}!\"" },
      { "emote", "flings a frosty flask across the room with startling accuracy. \"Catch! The coldest water in all of Durotar, conjured by me, and still sparkling!\"" },
      { "say", "Water! Cold water! No rum, and the Echo Isles would be ashamed of me! The spell does not do rum!" },
    },
    mystic = {
      { "emote", "draws a wet sign in the air and clear water fills a cup from nothing. \"Water remembers the South Seas it came from. Drink, and remember the Echo Isles with it.\"" },
      { "say", "Cool water for the thirsty, {pal}. The spring that fills it is older than the Gurubashi." },
    },
    cunning = {
      { "emote", "conjures a frosty flask and a cup with a flourish, then holds out an open palm. \"Cold water, {pal}. The first cup is free. The rest, we will talk about.\"" },
      { "say", "Clean water, chilled flasks, no questions asked. Better than anything drawn in Sen'jin Village. Drink up." },
      { "emote", "pulls a cold flask from thin air and uncorks it with a thumb. \"Dry mouths make poor allies, and trolls with dry mouths snap. Drink.\"" },
    },
    grim = {
      { "emote", "sets a conjured cup down without a word, tusks lowered. \"Drink.\"" },
      { "say", "Plain water. The Darkspear drank far worse on the Echo Isles." },
      { "emote", "slides a frost-chilled flask across the stone. \"Drink. A troll regenerates, but mana does not refill itself.\"" },
    },
    jovial = {
      { "emote", "summons a frosty pitcher and a cool cup with a grin. \"Water! Fresh water! Sweeter than Sen'jin Village rain, and twice as cold!\"" },
      { "say", "Come get it, {pal}! A mage never lets an ally run dry, and a troll pours it cold!" },
      { "emote", "juggles three frosted flasks, then catches the last one behind the back with a grin. \"Cold water! Who wants a sip?\"" },
    },
    spiritual = {
      { "emote", "sets the first cup of conjured water at the foot of a small loa shrine. \"For you first, always.\"" },
      { "say", "Clear water from nothing, flask after flask! The loa are generous, {pal}, and so am I." },
      { "emote", "pours a drop of conjured water on the earth and hums a short song for the loa. \"Now drink, {pal}.\"" },
      { "emote", "cups a conjured flask and murmurs a blessing to the loa of the rain. \"Water that never fell from a cloud. The loa find this very funny.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "conjures clean flasks of water and offers them with both hands. \"Drink deep and keep your strength. A parched caster serves the Horde poorly.\"" },
      { "emote", "sets a chilled flask and a cold cup before each in turn. \"No orc will thirst in the heat of Durotar while I stand here.\"" },
      { "say", "It is not clan grog, but it is honest water. Take it, {pal}." },
    },
    boisterous = {
      { "emote", "conjures a whole barrel of frost-cold water and thumps it down in front of the grunts. \"DRINK! POUR! It is not grog, but I make up for it with VOLUME!\"" },
      { "emote", "tosses a frosted flask across the camp at Razor Hill and a cup after it. \"Catch! Drop it and I conjure another, and another, until we flood the camp!\"" },
      { "say", "Water! Fresh water! Conjured by an ORC, which is a miracle! Come and be amazed, you peons!" },
    },
    mystic = {
      { "emote", "cups empty hands and water rises in them like a spring in the red sand. \"Rain from a dry cloud, cold from the memory of winter. Take it.\"" },
      { "emote", "breathes on a flask and frost rims the glass, clear as a mountain stream. \"This water remembers the rivers of Nagrand. Drink slowly, {pal}.\"" },
      { "say", "A quiet word to the elements, a quiet word to the arcane, and here is a spring for the Horde." },
    },
    cunning = {
      { "emote", "slides a conjured flask and a cold cup across the table with two thick fingers. \"Cold water. The first round is free. The second... the Horde will see.\"" },
      { "emote", "pockets the leftover flasks with a wink. \"Conjured from nothing, sold to a peon for something. Marvellous, this orc magic.\"" },
      { "say", "No grunt ever went parched on my account. They did overpay for the cup, though." },
    },
    grim = {
      { "emote", "sets down two cold flasks, wordlessly. \"Drink. The camps taught the orcs what thirst does.\"" },
      { "emote", "pours half a flask into a battered cup and holds it out, face unreadable. \"Plain water. Cold water. Draenor's last years had less.\"" },
      { "say", "Drink. Do not waste it. Water is gold in Durotar." },
    },
    jovial = {
      { "emote", "juggles three frosted flasks, then catches the lot with a big tusky grin. \"Cold water, fresh from thin air! The clan grog costs extra, ha!\"" },
      { "emote", "pops a flask open with a thumb and sprays the nearest peon. \"Hah! Too much magic! Drink up, drink up!\"" },
      { "say", "Cold water from empty air! The ancestors are impressed, and Durotar is jealous!" },
    },
    spiritual = {
      { "emote", "pours the first conjured cup onto the red dust. \"For the ancestors, who crossed the desert thirsty.\"" },
      { "say", "Water in Durotar is a blessing, {pal}. Conjured water is a blessing twice over." },
      { "emote", "hands out conjured water with a short prayer to the spirits of water. \"Drink, and remember who gave it.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "conjures a cool cup of water and offers it with both hands. \"The dead need no drink, but you do. Take it. I will not have a comrade go thirsty.\"" },
      { "emote", "sets a frosty flask of conjured water in the hands of the thirsty. \"Take it. I remember thirst from my living days, and I would spare you that.\"" },
      { "say", "Clean water, conjured freely. The dead do not hoard what the living need." },
    },
    boisterous = {
      { "emote", "slams down a tray of frosty conjured flasks with a flourish and a bony grin. \"Drink! Pour! I cannot, I am dead, but I will watch with tremendous enthusiasm!\"" },
      { "emote", "flings a conjured flask in a high arc. \"Catch! Cold water! No grave dust in it! Mostly!\"" },
      { "say", "Free water! Ice-cold flasks! Courtesy of the finest wizard in the Undercity! Do not ask which canal I did NOT draw it from!" },
    },
    mystic = {
      { "emote", "cups empty hands, and water wells from nowhere, clear and cold as a crypt. \"Water from nothing. I know the trick well; I was nothing once, too.\"" },
      { "emote", "uncorks a flask of conjured water, and a pale mist briefly glows above the rim. \"I remember this thirst. It is not mine anymore, the grave took it. Drink, {pal}, and be restored.\"" },
      { "say", "Drink. The water has been to the other side and come back unchanged. That is more than the Forsaken can say." },
    },
    cunning = {
      { "emote", "conjures a goblet and slides it across the table. \"Water for the living. I do not drink it, so I can afford to be generous. Mostly.\"" },
      { "say", "First cup is free. The rest of the flasks cost favours. The Undercity runs on them." },
      { "emote", "sets down a frosted flask and a cup with a bony hand, one eyebrow raised at a bill that does not exist yet." },
    },
    grim = {
      { "emote", "conjures a cup of cold water and a plain flask, offering both without comment. \"Drink. The dead cannot.\"" },
      { "say", "Cold water. It is what the dead cannot use, so it is yours." },
      { "emote", "sets the cold water down for the living, turns away from a drink the dead cannot taste, and says nothing." },
    },
    jovial = {
      { "emote", "conjures chilled water with a flourish, then looks briefly wistful. \"On the house! I would drink with you, but I am dead and it goes straight through the ribs!\"" },
      { "say", "Drink up, {pal}! I conjure it, you drink it, and I enjoy the frost from a safe distance!" },
      { "emote", "hands out cold flasks of water with a bow that nearly clatters the skull loose." },
    },
    spiritual = {
      { "emote", "conjures a cup of water and sets the first one down for the Shadow. \"I cannot drink it. Someone should be blessed by it.\"" },
      { "say", "Clear water for the living, {pal}. I have no use for drink, yet I praise the Shadow for every cup." },
      { "emote", "hands out conjured water with a creak and a quiet blessing. \"Drink. Remember the dead who served you.\"" },
    },
  },
}
RL.RACE_LINES.MAGE.portal = {
  Troll = {
    honorable = {
      { "emote", "draws a circle in the air as a doorway begins to shimmer into being. \"Opening the way now. Stand ready, and the Darkspear walk with you.\"" },
      { "emote", "holds the portal steady, one palm raised, jaw set against the strain. \"Step quickly, friends. A Darkspear holds a door as long as honor requires.\"" },
      { "say", "Sen'jin crossed a sea to find us a home. I only cross a hallway, and it feels easy beside that." },
    },
    boisterous = {
      { "emote", "claps both hands as a portal starts popping open with a crack like a whip. \"Portal coming up! Get ready, before Bwonsamdi gets curious!\"" },
      { "emote", "shoves the nearest friend toward the glowing doorway with one big hand. \"Go! Go! It is perfectly safe! Probably! A troll has tried it only twice!\"" },
      { "say", "Doors in the air! Who needs boats? Not this troll! Boats are for PEOPLE who get SEASICK!" },
    },
    mystic = {
      { "emote", "sketches an arch in the air with a bone, and the world folds open. \"A door between places. The loa taught the old trolls the same trick, once.\"" },
      { "emote", "stares into the shimmering gap and tilts the head. \"Something looks back, {pal}. Do not mind it. It means no harm.\"" },
      { "say", "Space is only a very long drum beat, and a mage may skip a beat. Step through." },
    },
    cunning = {
      { "emote", "traces a shimmering door in the air and raps on it with a knuckle. \"Doors are a matter of knowing the right people. I know the right loa.\"" },
      { "say", "A portal is a shortcut, {pal}. I am always fond of those." },
      { "emote", "traces a rippling door in the air and grins over a tusk. \"Weaving the shortcut now - ready?\"" },
    },
    grim = {
      { "emote", "opens a portal and watches the swirling light, a Darkspear charm clenched in a fist. \"Step through. Quickly.\"" },
      { "say", "A door holds as long as I do. The loa do not keep it open. Be quick." },
      { "emote", "tightens a grip on the staff as the portal swirls, a skull fetish rattling at the belt. \"Go. I will follow.\"" },
    },
    jovial = {
      { "emote", "spins a finger and a shimmering door pops open. \"Portal time! Hold on to your stomach, {pal}, because the ride gets bumpy!\"" },
      { "say", "A magic door! The loa never made one of these, so I take full credit!" },
      { "emote", "bounces on both big troll toes beside the shimmering door. \"Everybody in! The line starts here and ends somewhere great!\"" },
    },
    spiritual = {
      { "emote", "chalks a loa sign beside the portal before stepping back. \"The loa watch every road, even this kind.\"" },
      { "say", "I asked the loa to bless this doorway, {pal}. They did. Probably." },
      { "emote", "drums a quick blessing on the staff as the portal swirls open. \"Go with the loa.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "traces the shape of a doorway and holds the glowing arch steady. \"The road is long, but the road of the Horde is shorter. Step through with confidence.\"" },
      { "emote", "raises a hand and the air opens like the gate of Orgrimmar. \"Step through, one at a time. I will hold the way until the last of you is across.\"" },
      { "say", "A portal is only a door. It matters who stands on either side of it, and I am glad it is a Horde warrior." },
    },
    boisterous = {
      { "emote", "slaps the air and a portal bursts open with a thump. \"PORTAL! Hop in! No pushing! Orcs go first, because we are heavy!\"" },
      { "emote", "leans an elbow on the glowing arch as if it were a tavern door in Orgrimmar. \"Walking is for peons! Step on in and arrive before you finish your joke!\"" },
      { "say", "Ha! A thousand leagues in one step, and an orc barely sweated!" },
    },
    mystic = {
      { "emote", "drags a finger through the air and the world folds there. \"Distance is a rumor. The ancestors never believed it either.\"" },
      { "emote", "listens to the shimmer of the portal as to a war drum far away. \"It is the road the old shamans walked from Draenor, only shorter.\"" },
      { "say", "Close your eyes, step, and open them. The world remembers how to fold, orc or not." },
    },
    cunning = {
      { "emote", "draws a shimmering arch in the air and holds out a palm for a toll. \"One step, one stride, anywhere in Azeroth. The Horde takes its fee.\"" },
      { "emote", "looks at the portal and smirks, hand extended. \"The Burning Blade would sell their own for a gate like this. I ask only a copper.\"" },
      { "say", "Step through. The other side is exactly where I said. Mostly. Orc's honour." },
    },
    grim = {
      { "emote", "holds the portal open with an orc hand that trembles slightly. \"Step through. I will not hold it long.\"" },
      { "emote", "stares into the shimmer, jaw tight. \"The Dark Portal took the Horde once. This one, I chose.\"" },
      { "say", "One doorway took the clans from Draenor. Do not dawdle at this one." },
    },
    jovial = {
      { "emote", "twirls a hand and makes the gate swirl like boiling boar stew. \"Who wants a quick trip? Mind the sparks!\"" },
      { "emote", "twirls a hand as a portal begins to swirl into being, laughing, tusks intact. \"Coming right up! All limbs accounted for!\"" },
      { "say", "Step in, step out, and tell no one in the Horde how scared you were! Ha!" },
    },
    spiritual = {
      { "emote", "draws the portal and bows to the four winds. \"Spirits of the air, carry them safely.\"" },
      { "say", "The ancestors crossed from Draenor through a portal of fire and blood, {pal}. Mine are kinder. Praise be." },
      { "emote", "presses a palm to the earth as the portal opens, as if asking the ground for leave." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "opens a shimmering doorway with a steady hand, once a Lordaeron magus's. \"Weaving the way open now. Stand ready, and I will follow last. A Forsaken magus guards the door.\"" },
      { "say", "A portal is a promise: the way back exists. A Forsaken magus keeps promises, {pal}." },
      { "emote", "gestures, and a gate of pale light opens, humming softly. \"Go on. I have never lost a traveler to a door of mine, living or dead.\"" },
    },
    boisterous = {
      { "emote", "slaps open a swirling portal with a thump of the fist. \"Portals! Step in, step in! Mind the swirly bits, and do not stare at the undead!\"" },
      { "emote", "waves both arms wide as the portal begins to swirl open. \"Almost ready! If anything goes wrong, the Undercity has spare limbs!\"" },
      { "say", "One portal, zero questions asked, and absolutely no refund if you arrive in pieces! I should know, I did!" },
    },
    mystic = {
      { "emote", "tears a thin seam in the air, and cold mist spills from the gap. \"Doors open where the veil is thin. For the dead it is always thin. Step, {pal}.\"" },
      { "emote", "traces a circle, and the world beyond it shimmers like a reflection in a grave-pool. \"Every place is a step from every other. The dead learn this first.\"" },
      { "say", "Walk through, and leave nothing behind but your doubts. I left my heartbeat behind long ago." },
    },
    cunning = {
      { "emote", "traces a rune and a shimmering portal blooms, then glances at an invisible clock. \"One portal, expertly arranged. I do not ask where you are going, and you do not tell the Scarlet Crusade.\"" },
      { "say", "Doors that lead somewhere else. I wish the Undercity had more of them." },
      { "emote", "holds out a bony hand beside the portal, palm up, for the customary toll." },
    },
    grim = {
      { "emote", "opens a portal with a gesture, the light bruise-purple against dead grey skin. \"Step through. I will follow when everyone else is safe.\"" },
      { "say", "Every portal is a grave you do not have to dig. Use it." },
      { "emote", "holds the portal open with a hand missing two fingers and waits, still as a tomb statue." },
    },
    jovial = {
      { "emote", "spins a hand and a portal pops open with a flourish. \"One portal, coming right up! Mind the gap, and my fingers, they fell off in the plague!\"" },
      { "say", "Weaving the portal now! The trip is quick, and you almost always arrive in one piece! Unlike me, but that is the plague's doing!" },
      { "emote", "bows to the portal like a crypt doorman, skull nodding a beat late.", "BOW" },
    },
    spiritual = {
      { "emote", "traces the sign of the Shadow beside the portal before it opens. \"Carry them safely.\"" },
      { "say", "Every door between places is a small mercy, {pal}. The Shadow taught me to value mercies." },
      { "emote", "holds the portal open with both grey hands raised in prayer." },
    },
  },
}
RL.RACE_LINES.MAGE.intellect = {
  Troll = {
    honorable = {
      { "emote", "lays two fingers on the brow and a clear blue light settles within. \"May your mind be as keen as a headhunter's axe, {pal}.\"" },
      { "emote", "murmurs a blessing and touches the forehead of %t. \"Sen'jin was wise, and that wisdom kept a people alive. Carry some of it.\"" },
      { "say", "A sharp mind is a gift of the loa. Use it to serve the Darkspear and the Horde well." },
    },
    boisterous = {
      { "emote", "claps both hands on the head and the sparks fly. \"BIG BRAINS! You will be so smart even a troll's crest will curl!\"" },
      { "emote", "thumps the forehead of %t with a knuckle and blue light fizzes out. \"There! Now think of something clever, {pal}! Quickly, before it wears off!\"" },
      { "say", "Smarter! Faster! Sharper! Ha! Now you are almost as clever as a troll!" },
    },
    mystic = {
      { "emote", "weaves a faint blue thread from the fingertip into the air above the head. \"The loa of memory are listening, and will lend you a measure of sight.\"" },
      { "emote", "whispers into the ear of %t and a pale blue light slips inside. \"Now you can hear what the loa are thinking. Do not be alarmed.\"" },
      { "say", "Clarity, {pal}, like river water over old bones. Drink it in." },
    },
    cunning = {
      { "emote", "sketches a blue sigil in the air and flicks it toward the nearest head. \"A little smarter, a little faster. A troll gives nothing for free, but this one is for fun.\"" },
      { "say", "Sharper minds win more deals. Think of this as a tip from the loa's own books." },
      { "emote", "presses a thumb to the brow of %t and blue light flares. \"There, {pal}. Now you can almost keep up with me.\"" },
    },
    grim = {
      { "emote", "murmurs a short spell, and cold blue light flows toward the nearest head. \"Think clearly. Hakkar's cult will not wait.\"" },
      { "say", "More mana. More thought. The loa gave both. Use them." },
      { "emote", "nods at %t as blue light settles over the brow. \"Sharp mind, {pal}. Keep it sharp.\"" },
    },
    jovial = {
      { "emote", "waves a hand, scattering sparkling blue dust, and laughs. \"There! Brains for everybody! Even the loa would be jealous!\"" },
      { "say", "A little thinking juice! Drink it up, {pal}, and the spellbooks will finally make sense!" },
      { "emote", "taps %t gently on the brow, blue sparks dancing. \"Smarter already! I can tell! You look very wise, {pal}.\"" },
    },
    spiritual = {
      { "emote", "touches two fingers to the brow, then to the juju at the belt. \"Sharp minds are a gift of the loa. Here is yours.\"" },
      { "say", "The loa love a clever troll. Now they will love you too, {pal}." },
      { "emote", "taps the brow of %t with a painted fingertip. \"Bright thoughts, blessed by the loa, {pal}. Use them well.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "murmurs the words and a pale blue light settles over the head of an ally. \"Clear mind, steady blade. That is the orc's way, even with the book open.\"" },
      { "emote", "touches two fingers to the brow of %t, then to the chest. \"Let your thought be as keen as a clan axe. I would have you wise in battle.\"" },
      { "say", "A sharp mind is a weapon too. The Horde needs yours, {pal}." },
    },
    boisterous = {
      { "emote", "slaps blue light onto the forehead of an ally with a hand like a shovel. \"THERE! Now you are a bit smarter! Do not let it go to your thick orc head!\"" },
      { "emote", "thumps %t on the skull with a knuckle and blue sparks fly. \"Brain, MEET mana! Do not waste it on thinking, use it on smashing, like a true orc!\"" },
      { "say", "Extra wits for everyone! Orcs are not slow, we are loud! This spell makes you LOUDLY clever!" },
    },
    mystic = {
      { "emote", "breathes a pale mist across the brow of an ally. \"A door in the mind opens, as the ancestors' shrine opens at dawn. Do not walk through it too quickly.\"" },
      { "emote", "whispers over %t and the blue light blossoms behind the eyes. \"The arcane sees what the ancestors only feel. Now you see it as well.\"" },
      { "say", "Thought is a river in Nagrand, and I have only cleared the stones. Go and drink, {pal}." },
    },
    cunning = {
      { "emote", "taps a finger to the brow of %t, and a blue shimmer settles behind the eyes. \"A sharper mind, free of charge. Do use it before the Alliance does. Orc cunning, free of charge.\"" },
      { "emote", "traces a rune in the air, smiling at its subtle glow. \"Brains are the weapon the orc clans respected least. Use yours.\"" },
      { "say", "Think quicker. Plan harder. Outwit them all. Cunning is a Horde virtue too." },
    },
    grim = {
      { "emote", "presses two fingers to the forehead of %t and murmurs. \"Mind sharp, mana full. The Horde cannot afford waste.\"" },
      { "emote", "traces a faint sigil in the air with a calloused orc finger. \"Thought wins where the axe cannot. Remember that.\"" },
      { "say", "The clan elders did not trust a clever orc. Be one anyway." },
    },
    jovial = {
      { "emote", "thumps %t on the head, grinning, as arcane light fizzes around. \"There! Smarter and full of mana! Do not let it go to your head, or mine, ha! Lok'tar!\"" },
      { "emote", "taps a tusk and raises both brows with a grin. \"Think big, think bold, think fast! You can do it!\"" },
      { "say", "Magic for the mind! This orc made a boar disappear last week. Do not ask where it went." },
    },
    spiritual = {
      { "emote", "lays a hand on a brow and murmurs to the ancestors. \"Wisdom of the old shamans, light this mind.\"" },
      { "say", "The ancestors were wise, {pal}. Here is some of their wisdom, for you." },
      { "emote", "touches two fingers to the brow of %t. \"Clear thoughts, {pal}, blessed by the spirits of my fathers.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "touches two fingers lightly to the brow of %t, lending the arcane's clarity. \"Think clearly, {pal}. A sharp mind is the best armor.\"" },
      { "emote", "draws a rune of clarity on the air before the group. \"Lordaeron's magi taught us the mind is a blade. I will sharpen yours.\"" },
      { "say", "The plague left me only my mind of what I was, and I share it gladly. Use it well." },
    },
    boisterous = {
      { "emote", "taps %t on the forehead with a bony finger, and arcane sparks pop. \"Brains! Er, a BIGGER brain for you! Probably bigger than mine!\"" },
      { "say", "Presenting the Arcane Intellect, now with 100 percent more brain! Do not ask whose! The Apothecaries never tell!" },
      { "emote", "smacks the temple, and sparks fly up from a skull with little left in it. \"There! A smarter you! Mine rotted out years ago, so I know the feeling!\"" },
    },
    mystic = {
      { "emote", "traces a rune on the brow of %t, and violet light seeps in behind the eyes. \"The arcane sees through you now, {pal}. Think of it as a second sight, like the dead have.\"" },
      { "emote", "whispers into the air, and a dozen soft murmurs seem to circle the group. \"Memories of knowledge, left behind by the dead. I give them to you.\"" },
      { "say", "A thought is a candle in a crypt. I have lit one for you." },
    },
    cunning = {
      { "emote", "taps a finger to %t's temple with a conspiratorial grin. \"There. A sharper mind. Use it to keep your coins, not to count mine. The Undercity has taught me nothing is free.\"" },
      { "say", "A little Arcane Intellect, free of charge. The magi of Dalaran never offered that rate before the plague." },
      { "emote", "traces a rune with a bony finger and the glow settles behind the eyes, unnervingly knowing." },
    },
    grim = {
      { "emote", "touches a bony finger to %t's brow and murmurs a word. \"Think clearly. The dead have no time to waste.\"" },
      { "say", "Sharpen your mind. Dull minds end up in the Scourge." },
      { "emote", "steps back as the arcane light fades, expression unreadable on a half-rotted face." },
    },
    jovial = {
      { "emote", "gives %t a joyful tap on the forehead. \"Smart as a spellbook now, {pal}! Do not let it go to your head!\"" },
      { "say", "Mana up, mind up! Any sharper and you will have to join the Royal Apothecary Society!" },
      { "emote", "sprinkles a bit of arcane glitter on the head and beams, grave dirt falling from the sleeve." },
    },
    spiritual = {
      { "emote", "lays a cold finger on a brow. \"A clear mind, by the Shadow's grace. Mine still works, thank the dark.\"" },
      { "say", "The Shadow kept my mind when the plague took the rest, {pal}. Here is a share of its gift." },
      { "emote", "touches the brow of %t with a bony finger. \"Bright thoughts, {pal}, blessed in the dark.\"" },
    },
  },
}
RL.RACE_LINES.MAGE.orgrimmar = {
  Troll = {
    honorable = {
      { "emote", "opens a red-gold portal and bows to the Valley of Strength beyond it. \"Orgrimmar awaits, and the Warchief who saved the Darkspear. Step through with honor.\"", "BOW" },
      { "emote", "stands at the glimmering archway like a sentry. \"Durotar's red dust is just a few steps off. Walk well, {pal}.\"" },
      { "say", "The Darkspear swore themselves to the Horde at the Warchief's side. It is an honor to open this door.", "SALUTE" },
    },
    boisterous = {
      { "emote", "stomps and a red-hot portal erupts, smelling of dust and roast boar. \"Orgrimmar! Next stop the biggest, loudest, finest city in the world, {pal}!\"" },
      { "emote", "swings the arms wide like a showman at the glowing archway. \"Everyone to the Valley of Strength! Last one through feeds the raptors!\"" },
      { "say", "To Orgrimmar, home of the Warchief, the grog and our loud orc neighbors! A troll's second home!" },
    },
    mystic = {
      { "emote", "waves a bone through the air and a doorway of red dust peels open. \"Durotar breathes on the other side, and Sen'jin Village on its shore. Can you smell the sea?\"" },
      { "emote", "listens at the portal's edge, head tilted. \"Drums in the Valley of Spirits, {pal}. They are expecting someone.\"" },
      { "say", "The red city was a loa's dream before it was a wall. Step into the dream." },
    },
    cunning = {
      { "emote", "paints a red shimmer in the air that smells of Durotar dust. \"Orgrimmar, the city of tolls and bargains. Mind your pockets. Sen'jin Village never charged this much.\"" },
      { "say", "Step through, {pal}. The Valley of Strength has the best prices, if you know how to haggle." },
      { "emote", "holds the red portal open with a long finger. \"The Warchief's city. A troll haggles down everything. Try it.\"" },
    },
    grim = {
      { "emote", "drags a red-lit door through the air. \"Orgrimmar. The Warchief's city. The Darkspear swore to it. Do not disgrace it.\"" },
      { "say", "Durotar's dust waits on the other side, and Sen'jin's village beyond. Step through." },
      { "emote", "stands aside as the red portal hums. \"Orgrimmar. Move. The loa do not wait.\"" },
    },
    jovial = {
      { "emote", "flings open a bright red door, grinning. \"Orgrimmar! The Warchief's home! The Darkspear are always welcome there, so come on!\"" },
      { "say", "To the Valley of Strength and good rum, {pal}! Everyone through!" },
      { "emote", "waves the group toward the portal with a long arm. \"Last one through buys the first rum in Orgrimmar!\"" },
    },
    spiritual = {
      { "emote", "opens the way to Orgrimmar and bows toward Sen'jin Village. \"The loa keep our neighbors close.\"" },
      { "say", "Orgrimmar, {pal}. The Darkspear swore to the Horde, and the loa blessed the oath. Step through." },
      { "emote", "drums a short blessing on the staff as the red walls of Orgrimmar shimmer beyond the portal." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "begins opening a portal glowing with the red of a Durotar sunset. \"Weaving the road to Orgrimmar now. Stand ready for the city of the Warchief.\"" },
      { "emote", "holds the arch of the portal and nods to each who passes. \"Grommash Hold awaits, {pal}, and the Valley of Honor beyond it.\"" },
      { "say", "Orgrimmar bears the name of Orgrim Doomhammer. Walk its streets as one worthy of it." },
    },
    boisterous = {
      { "emote", "slams the portal open and a gust of Orgrimmar dust blows out. \"Orgrimmar! Grog, noise, and a whole city of orcs to shout at! Everyone through!\"" },
      { "emote", "beckons the group toward the glowing arch with one huge arm. \"Last one to Grommash Hold buys the first round!\"" },
      { "say", "Portal to Orgrimmar! The Valley of Strength is waiting, and the boar is already on the spit!" },
    },
    mystic = {
      { "emote", "opens a portal that smells faintly of red dust and cook-smoke. \"Orgrimmar. I hear the war drums through the gate, {pal}. They are calling your name.\"" },
      { "emote", "watches the portal pulse like the heart of a great wolf. \"The city that Orgrim's hammer named waits for us on the other side.\"" },
      { "say", "Step through, and the dust of Durotar will know you. It forgets no one." },
    },
    cunning = {
      { "emote", "opens a gate toward the Valley of Strength and nods at the toll posts. \"Orgrimmar, doors wide. Mind the pickpockets in the Valley. Or become one.\"" },
      { "emote", "gestures at the roaring portal as if presenting a prize. \"One step to the Cleft of Shadow. Ask for me. Tell them nothing.\"" },
      { "say", "Orgrimmar awaits. The Warchief has his hall, and I have my corner of the market." },
    },
    grim = {
      { "emote", "raises a hand and the portal glows red like a Durotar sunset. \"Orgrimmar. The home the orcs carved from the dust. Step in.\"" },
      { "emote", "holds the gate steady and watches the group file past. \"Walls, drums and the Warchief. It is more than we had.\"" },
      { "say", "Grommash Hold stands because the clans bled for it. Go home." },
    },
    jovial = {
      { "emote", "opens the portal with a flourish and a jolly bow. \"Orgrimmar! The loudest drums, the busiest taverns, the roastiest boar! Come on!\"", "BOW" },
      { "emote", "stamps both feet in a happy rhythm beside the portal. \"Home to the Valley of Honor! Grog is waiting, and so is the dancing!\"" },
      { "say", "Orgrimmar, here we come! Race you to the boar! Lok'tar!" },
    },
    spiritual = {
      { "emote", "opens the way to Orgrimmar and bows toward the Valley of Wisdom. \"The ancestors keep the Warchief's city.\"" },
      { "say", "Orgrimmar, {pal}. Raised out of the red rock with the blessing of the earth spirits. Step through." },
      { "emote", "salutes the shimmering walls of Orgrimmar beyond the portal. \"Home of the clans. Praise be.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "opens a red-lit portal and steps aside to hold it open. \"Orgrimmar awaits. The Forsaken are guests there, but honorable ones. Mind your manners.\"" },
      { "say", "To Orgrimmar, then. The Forsaken did not join the Horde from affection, but we honor the oath that holds us." },
      { "emote", "holds the portal steady, the pale face cold against the red dust drifting out. \"The Valley of Strength is on the other side. May you be worthy of it.\"" },
    },
    boisterous = {
      { "emote", "slams a portal open in a shower of red dust. \"ORGRIMMAR! Orcs, trolls, and the loudest smell this side of the Undercity! Hop in!\"" },
      { "say", "Next stop, Orgrimmar! Where everyone shouts, and a rotting corpse fits right in!" },
      { "emote", "shoves a portal wide with both hands, grinning through a loose jaw. \"Go! The orcs will be delighted to see more Forsaken! Probably!\"" },
    },
    mystic = {
      { "emote", "calls a portal the color of dry blood, which the dead remember well. \"Red rock awaits, and old drums. Orgrimmar has always been a loud country for the quiet dead.\"" },
      { "say", "Durotar's dust remembers all who pass through. Let it remember you well." },
      { "emote", "stares into the portal with pale, sunken eye sockets, as if reading the swirl. \"Orgrimmar. The shadows there are shorter than ours, and sharper.\"" },
    },
    cunning = {
      { "emote", "opens a portal and flicks a bony hand toward the red dust beyond. \"Orgrimmar. The orcs are loud, but the trade is excellent.\"" },
      { "say", "Off to Orgrimmar. Keep your purse tight in the Valley of Strength. The living orcs can count, too." },
      { "emote", "peers at the portal's red glow and smirks, the lips long since rotted thin. \"The Cleft of Shadow is on the way. They will pretend they do not know me.\"" },
    },
    grim = {
      { "emote", "opens a portal; red dust drifts through it. \"Orgrimmar. Loud, bright, and full of the living. Steel yourselves.\"" },
      { "say", "The Warchief's city. The Dark Lady's alliance is one of need, and no affection. Go." },
      { "emote", "stands aside as the group steps through, jaw set." },
    },
    jovial = {
      { "emote", "conjures a portal glowing the deep red of Durotar. \"Next stop, Orgrimmar! The orcs shout so loud, I almost feel a pulse again!\"" },
      { "say", "To Orgrimmar! Give the Warchief a wave for me, and mind the grunts, they hug like they have never smelled a corpse and I am fond of them anyway!", "WAVE" },
      { "emote", "waves everyone into the portal with a bony hand. \"Lok'tar, everybody! I am practising!\"" },
    },
    spiritual = {
      { "emote", "opens the way to Orgrimmar and bows to the warm red walls beyond. \"The Shadow keeps our allies too.\"" },
      { "say", "Orgrimmar, {pal}. The orcs took us in when no one else would. I pray for them often." },
      { "emote", "murmurs a prayer to the Shadow as the portal to Orgrimmar blooms open." },
    },
  },
}
RL.RACE_LINES.MAGE.undercity = {
  Troll = {
    honorable = {
      { "emote", "conjures a sickly green portal and gives a solemn nod to the dark beyond. \"The Undercity lies below. The Dark Lady's people are the Darkspear's allies. Go with respect.\"" },
      { "emote", "steadies the portal with a firm hand, jaw tight at the smell. \"Few trolls like the dark crypts, but the Horde is the Horde. Go well.\"" },
      { "say", "Darkspear honor our word, even to those who lie in the ground. Step through.", "BOW" },
    },
    boisterous = {
      { "emote", "opens a green portal and waves a hand under the nose, wincing at the stench. \"Undercity! Hold your breath, {pal}! The smell is half the charm!\"" },
      { "emote", "pushes the nearest friend toward the gloomy swirl with a grin. \"Down you go! Give the Forsaken my regards! Bwonsamdi would love their crypts!\"" },
      { "say", "To the sewers beneath Lordaeron, where the dead host a party even Bwonsamdi would crash!" },
    },
    mystic = {
      { "emote", "draws a green circle and waves a hand at something that is not quite there. \"Bwonsamdi's cousins keep house down there. Mind your manners.\"" },
      { "emote", "peers into the portal as green mist curls out. \"The dead keep their own bargains below, {pal}. Do not sign anything.\"" },
      { "say", "Damp stone, old grief and sharp wit. The Forsaken are strange kin to a troll, but kin." },
    },
    cunning = {
      { "emote", "opens a sickly green door and wrinkles the nose. \"The Undercity. The Forsaken drive a hard bargain, but a troll drives a harder one, and the smell comes free.\"" },
      { "say", "Down to the Dark Lady's sewers. Keep one hand on your coin and the other on a juju charm." },
      { "emote", "peers through the portal into the dim green light. \"After you, {pal}. I insist. Someone should check the traps first.\"" },
    },
    grim = {
      { "emote", "holds open a pale green portal, jaw set. \"The Undercity. Dead folk and bad air. Even Bwonsamdi would sniff. Step through.\"" },
      { "say", "The Forsaken are allies, not kin. Bwonsamdi trades with the dead, I do not. Remember that below." },
      { "emote", "lowers the voice beside the sickly portal, a juju charm in hand. \"Do not drink the water down there.\"" },
    },
    jovial = {
      { "emote", "swings open a sickly green door, holding the nose. \"The Undercity! Smelly but friendly, if you ignore the loose jaws! Even Bwonsamdi would visit!\"" },
      { "say", "Down we go, {pal}! The Forsaken make wonderful hosts, as long as you do not stare at the stitches!" },
      { "emote", "waves a hand in front of the nose and chuckles. \"Bring a ripe jungle fruit to hide the smell! Come on through!\"" },
    },
    spiritual = {
      { "emote", "opens the way to the Undercity and leaves a small offering at its edge. \"For Bwonsamdi. He has many friends there.\"" },
      { "say", "The Undercity, {pal}. Bwonsamdi keeps the dead, and the loa keep us. Step through without fear." },
      { "emote", "bows to the green glow beyond the portal. \"Even the restless dead deserve a blessing.\"", "BOW" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "begins opening a portal that breathes cold and the sweet rot of old crypts. \"Opening the way to the Undercity now. Mind your manners, {pal}.\"" },
      { "emote", "nods gravely as the portal glows a sickly green. \"Beneath Lordaeron lies a hard bargain made for the Horde. Go with respect.\"" },
      { "say", "An orc faces what lies ahead, even a city of the dead. Step through, and hold your head high." },
    },
    boisterous = {
      { "emote", "slaps open a portal that stinks of damp stone and old bones. \"Undercity! Bring a nose-plug, and do not drink the green water! Orcs first, we are used to bad smells!\"" },
      { "emote", "peers through the arch and winces theatrically, tusks bared. \"Smells like a week-old boar in there! Everybody in!\"" },
      { "say", "Portal to the Undercity! The Dark Lady's folk are waiting. Mostly friendly, for the Horde!" },
    },
    mystic = {
      { "emote", "opens a portal whose light is the green of a very old grave. \"The dead keep their own counsel there. The ancestors say listen, and do not argue.\"" },
      { "emote", "holds the arch while cold air stirs the hair and something whispers behind it. \"The Forsaken walk where the spirits of our clans fear to go. Step gently, and speak softly.\"" },
      { "say", "Beneath the broken city, the old plague still sleeps. We will pass quietly, {pal}." },
    },
    cunning = {
      { "emote", "opens a green-edged portal and covers the tusks with the back of a hand. \"The Undercity. The Forsaken take coin and keep secrets. Offer neither, orc or not.\"" },
      { "emote", "holds the gate with a wry look. \"Down to the Dark Lady's halls. The Apothecaries sell marvellous things. Do not drink the samples, orc or not.\"" },
      { "say", "Undercity, everyone. The Horde asks no questions about the green." },
    },
    grim = {
      { "emote", "opens the gate and stares into the damp gloom beyond. \"The Undercity. The Forsaken are Horde allies. Mind your manners.\"" },
      { "emote", "grips the portal's edge, jaw tight. \"Dead things beneath a dead city. I have seen worse in Draenor. Go.\"" },
      { "say", "An ally is an ally. Keep the axe sheathed in the Dark Lady's halls. The Warchief asks it." },
    },
    jovial = {
      { "emote", "waves the portal open and fans the nose theatrically. \"Undercity! Bring a handkerchief! The Forsaken are strange, but they pour a mean drink, almost like Orgrimmar grog!\"" },
      { "emote", "pretends to hold the breath as the green swirl begins. \"Down to the Dark Lady's halls! Wave at the bats for the Horde!\"" },
      { "say", "Undercity! Dead or alive, everyone laughs at orc jokes eventually!" },
    },
    spiritual = {
      { "emote", "opens the way to the Undercity and pours a drop of grog at its edge. \"For the restless dead below.\"" },
      { "say", "The Undercity, {pal}. Even there the ancestors can find you. Step through without fear." },
      { "emote", "murmurs a short prayer to the ancestors as the green portal opens." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "opens a sickly green portal and steps back with a courtly gesture. \"The Undercity. Our halls are cold and our roads are damp, but all are welcome who walk with honor.\"" },
      { "say", "To the Undercity, then. Beneath Lordaeron's ruins we made a place to stand. Step through." },
      { "emote", "holds the portal steady, a pale hand outstretched. \"Mind the canals, and speak courteously to the Apothecaries. They remember insults.\"" },
    },
    boisterous = {
      { "emote", "blasts open a bubbling green portal, spattering ooze on the ground. \"Undercity! Fresh sewer air, bat droppings, and the finest crypts in the world! Jump in!\"" },
      { "say", "Next stop, the Undercity! Everything is damp, everything is dead, and everyone is cheerful about it!" },
      { "emote", "shoves the group at the portal one by one, whooping. \"Sweet crypt, sweet crypt! In you go!\"" },
    },
    mystic = {
      { "emote", "breathes on the air, and a green gate opens onto cold stone and quiet water. \"Beneath the ruined throne, the dead keep their council. Come and be counted.\"" },
      { "say", "The Undercity hums. Not with voices, but with something older. Follow it through." },
      { "emote", "whispers to the portal, and bats stir far below in the crypts. \"The Dark Lady's halls remember every footstep. Tread well.\"" },
    },
    cunning = {
      { "emote", "opens a portal and green light spills out, smelling faintly of the canals. \"Back down to the Undercity, where the best secrets are buried, and so are the worst.\"" },
      { "say", "To the Undercity. Stay out of the Apothecarium, unless invited. Even then." },
      { "emote", "gestures grandly at the portal, like a host opening a crypt." },
    },
    grim = {
      { "emote", "opens a portal, sickly green light on pale bone. \"The Undercity. It is where we are buried and where we are free. Both.\"" },
      { "say", "Our city lies beneath the ruins of Lordaeron. Step through." },
      { "emote", "steps through last, stopping once to look back at the sun the dead can no longer feel." },
    },
    jovial = {
      { "emote", "spins up a green portal and spreads both arms. \"To the Undercity, {pal}! Lovely canals, wonderful bats, and a smell you will never forget!\"" },
      { "say", "Back to the Undercity, to the sludge canals! There is nothing like a green sunrise to start the day!" },
      { "emote", "sweeps a bony hand toward the green glow of the Undercity like a tour guide." },
    },
    spiritual = {
      { "emote", "opens the way to the Undercity and bows the head. \"Home, where the Shadow keeps us.\"" },
      { "say", "The Undercity, {pal}. The Dark Lady's halls, and the Forgotten Shadow's chapels. Step through, and be blessed." },
      { "emote", "bows deep to the green glow beyond the portal. \"Praise the Shadow. Our city waits.\"", "BOW" },
    },
  },
}
RL.RACE_LINES.MAGE.thunderbluff = {
  Troll = {
    honorable = {
      { "emote", "begins weaving a warm golden portal toward the high mesas. \"Thunder Bluff is coming up. The tauren have been good friends to the Darkspear. Go with respect.\"" },
      { "emote", "weaves a shimmering archway and nods to the company. \"The High Chieftain's lands will open in a moment. Mind the hooves, as a Darkspear guest should.\"" },
      { "say", "The Darkspear and the shu'halo have shared a fire since the Warchief united us. Walk on." },
    },
    boisterous = {
      { "emote", "begins spinning a portal wide as a gust of high mesa wind stirs the crest. \"Thunder Bluff coming up! The city on the big flat rock! Hold on to your hats, {pal}!\"" },
      { "emote", "points the whole group at the portal with a jab of the thumb. \"Up you go! Mind the rope bridges! The tauren will not catch you if you fall! Trolls only regenerate!\"" },
      { "say", "To the city where everyone is TALLER than a troll! My tusks are keeping an eye on them!" },
    },
    mystic = {
      { "emote", "raises a hand and the portal glows with the soft gold of dawn on the plains. \"The wind on the Bluff has a long memory, like the loa. It remembers every footstep.\"" },
      { "emote", "sniffs the air through the portal, eyes half closed. \"Grass and drums, {pal}. The Earth Mother's children are singing.\"" },
      { "say", "The tauren and the trolls both listen to what the land says. Go listen with them." },
    },
    cunning = {
      { "emote", "paints a sandy gold door in the air and tips a tusk toward it. \"Thunder Bluff. The tauren are generous hosts. Trade fairly, and you may leave with a gift.\"" },
      { "say", "Up the lifts and across the rope bridges. The Earth Mother's people sell the best herbs, {pal}." },
      { "emote", "shapes the pale gold portal and glances up, as if counting the mesas. \"Stand ready. They sell excellent hides, and they respect a troll who haggles.\"" },
    },
    grim = {
      { "emote", "lets a pale gold portal steady. \"Thunder Bluff. The tauren are good hosts. Do not shame the Darkspear.\"" },
      { "say", "High mesas. Long drop. Not a jungle, but just as deadly. Mind the edge." },
      { "emote", "stands guard at the edge of the portal. \"Quiet there. The Earth Mother listens, and so do the loa.\"" },
    },
    jovial = {
      { "emote", "begins weaving a golden door and beams. \"Thunder Bluff coming up! The tauren are gentle giants, and they make wonderful stew, {pal}!\"" },
      { "say", "Up and away to the mesas! Trolls and tauren have always shared a good fire!" },
      { "emote", "grins at the portal and does a little hop. \"Do not look down from the rope bridges! I have climbed jungle trees taller, but do not tell!\"" },
    },
    spiritual = {
      { "emote", "opens the way to Thunder Bluff and lifts a hand to the high mesas. \"The loa and the Earth Mother are old friends.\"" },
      { "say", "Thunder Bluff, {pal}! Good grass, high winds, and gentle folk. The loa bless the road there." },
      { "emote", "hums a song for the loa as the portal to Thunder Bluff begins to form." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "begins weaving a portal as a hint of wide grass drifts through. \"Thunder Bluff coming up. The tauren stood with the Warchief when the Horde was young. Greet them with respect.\"" },
      { "emote", "bows to the portal as if to a mesa. \"The High Chieftain's city, {pal}. Mind the rope bridges and the lifts, and mind your Horde manners.\"" },
      { "say", "The tauren shield our flank and we shield theirs. Stand ready, and give honor to the Earth Mother." },
    },
    boisterous = {
      { "emote", "hammers the runes for a portal as if driving a tent peg. \"Thunder Bluff coming up! Mind the lifts! The tauren are friendly to the Horde, but their horns are not, so no poking!\"" },
      { "emote", "leans through the arch and sniffs the wind, tusks twitching. \"Grass, kodo and big sky! Last orc up the lift carries the kegs!\"" },
      { "say", "Stand ready! The tauren make fine allies of the Horde, and the kodo make fine neighbors if you stand clear of the stomping!" },
    },
    mystic = {
      { "emote", "opens a portal that hums with the low sound of kodo drums. \"The Earth Mother's children keep the high plains. The orcs are only guests of their sun.\"" },
      { "emote", "stares through the arch toward the high mesas. \"Wind and earth meet there. The old shamans of Draenor would have wept to see it.\"" },
      { "say", "Walk lightly on the bluff, {pal}. The ancestors of the shu'halo listen to every step." },
    },
    cunning = {
      { "emote", "opens a gate toward a breeze that smells of grass and kodo. \"Thunder Bluff. The tauren trade fairly, which is bad for business, even for the Horde.\"" },
      { "emote", "adjusts the book and gestures at the gate with a lazy smile. \"The High Chieftain's mesa. Take the lift. Bring a gift. Tauren remember generosity.\"" },
      { "say", "Up to the bluffs. Keep your hands where the tauren totems can see them, and your Horde manners on." },
    },
    grim = {
      { "emote", "opens the gate to bright mesa air and a distant kodo drum. \"Thunder Bluff. The tauren stood with the Horde in the Barrens. We do not forget.\"" },
      { "emote", "stands straight as the wind rolls through the portal. \"The High Chieftain's lands. Tread softly.\"" },
      { "say", "Old Horde allies, high above the plains. Go, and show respect." },
    },
    jovial = {
      { "emote", "opens a portal and breathes in a lungful of Mulgore grass. \"Thunder Bluff! Rope bridges, kodo drums, and big, gentle neighbours!\"" },
      { "emote", "rocks to the beat of a distant kodo drum. \"The tauren know a feast when they see one! Stand ready, stand ready!\"" },
      { "say", "Up the mesa we go! Mind the heights. This orc once dropped a boar leg from up there." },
    },
    spiritual = {
      { "emote", "opens the way to Thunder Bluff and lifts a hand to the wind. \"The spirits of the air are strong up there.\"" },
      { "say", "Thunder Bluff, {pal}. The tauren honor their ancestors as we honor ours. You will be welcome." },
      { "emote", "bows to the high mesas beyond the portal. \"Kin of the Horde, and kin of the spirits.\"", "BOW" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "opens a portal onto sunlit mesas and bows to the group. \"Thunder Bluff. The tauren are an old and patient nation. Honor their city, and mind the hooves.\"" },
      { "say", "Thunder Bluff is high, bright, and not the sort of place a corpse thrives. Go anyway, and respect the Earth Mother." },
      { "emote", "holds the portal and shades the sunken eyes against the sunlight spilling out. \"Mulgore's sun is bright. The Forsaken bear it for the sake of the Horde.\"" },
    },
    boisterous = {
      { "emote", "begins weaving a bright portal and winces at the sunlight gathering. \"Thunder Bluff coming up! Sun, grass, rope bridges, and not a single crypt! Try not to melt!\"" },
      { "say", "Thunder Bluff! Hold on to the bridges and do not look down! I fall apart enough up there already!" },
      { "emote", "spins a portal wide and shields the skull from the rising glare. \"Stand ready! The tauren feed everyone, and nobody asks whether you are breathing!\"" },
    },
    mystic = {
      { "emote", "begins opening a portal of warm light, flinching a little at the gold. \"An'she's eye is fierce up there. The dead feel it more than most. Stand ready, {pal}.\"" },
      { "say", "High mesas, wind, the old spirits of the tauren. Even the dead can listen there." },
      { "emote", "draws the portal in the air as if tracing the rope bridges of the Bluff, far above any grave. \"Up and up, until the earth is far below. Come back down, to the crypts, when you must.\"" },
    },
    cunning = {
      { "emote", "opens a portal and tilts the head toward the high mesas beyond. \"Thunder Bluff. The tauren are polite about the dead. Mind the cliff.\"" },
      { "say", "Off to Thunder Bluff. Do not stare at the rope bridges. Heights are for those with something to lose, and the dead lost it long ago." },
      { "emote", "studies the portal's glow, the colour of Mulgore grass, and pockets a feather that blew through, with the grave-dirt hands of the Forsaken." },
    },
    grim = {
      { "emote", "opens a portal; wind and grass-smell drift through. \"Thunder Bluff. The tauren never flinch at a corpse. I respect that.\"" },
      { "say", "High mesas, rope bridges. Falling means little to the dead. Stand ready." },
      { "emote", "lets the group pass first, then follows, hollow eye sockets on the open sky." },
    },
    jovial = {
      { "emote", "conjures a portal as green as Mulgore, waving at the bridges beyond. \"Thunder Bluff! The tauren are the kindest hosts, and they never once mention the smell of the grave!\"" },
      { "say", "Up to the bluff, {pal}! If anyone falls off a rope bridge, I promise it will be funny!" },
      { "emote", "tips an imaginary hat to the sky and waves everyone toward the portal, jaw clacking a cheery tune." },
    },
    spiritual = {
      { "emote", "opens the way to Thunder Bluff and shades the empty eyes from the sun beyond. \"Even there, the Shadow follows.\"" },
      { "say", "Thunder Bluff, {pal}. The tauren pray to their Earth Mother. I pray the sun is kind to my skin." },
      { "emote", "murmurs a blessing as the bright portal to Thunder Bluff begins to open." },
    },
  },
}

-- --------------------------------------------------------------- Warlock --
RL.RACE_LINES.WARLOCK = {}
RL.RACE_LINES.WARLOCK.summon = {
  Troll = {
    honorable = {
      { "emote", "draws the ritual circle in the dust with the butt of the staff, gravely. \"Summoning %t! Click the portal, friends, and we bring our comrade home.\"" },
      { "emote", "stands steady at the glowing stones as violet fire climbs. \"Summoning %t now - click the portal, {pal}. The Darkspear leave no ally wandering alone.\"" },
      { "say", "Sen'jin crossed a sea to unite his people; I need only open a summoning portal. Click the portal, friends." },
    },
    boisterous = {
      { "emote", "stomps a circle onto the ground and green fire roars up with a bang. \"SUMMONING %t! Click the portal, click the portal, or Bwonsamdi gets the last click!\"" },
      { "emote", "slaps the glowing stones and bellows toward the horizon. \"Summoning %t! Click the portal, {pal}, so we can haul them here by the TUSKS!\"" },
      { "say", "Summoning portal going up! Two more clickers on the portal, {pal}, before I summon an imp to do it!" },
    },
    mystic = {
      { "emote", "traces a circle of green light and hums low into the dark. \"Summoning %t along the loa's thread. Click the portal to pull our traveler near.\"" },
      { "emote", "draws an invisible cord hand over hand beside the runes. \"Hush, %t. Click the portal, {pal} - the summon bends the loa's shadow to bring you home.\"" },
      { "say", "Even Bwonsamdi cannot trace every lost path, yet a summoning portal folds them all. Click the portal with me." },
    },
    cunning = {
      { "emote", "draws a glowing rune on the ground and beckons the group over. \"Summoning %t. Two clicks on the portal, {pal} - no troll works alone when the loa can share the blame.\"" },
      { "say", "Summoning %t right now. Click the portal or the traveler walks through the jungle. The loa had nothing to do with it." },
      { "emote", "traces a swift sigil over the swirling circle with a sly smile. \"Summoning portal up! Click the portal, {pal}, and nobody gets left in the jungle.\"" },
    },
    grim = {
      { "emote", "carves a ritual circle in the dirt with a sharp glance at the group. \"Summoning %t. Two more click the portal. We do not have all night.\"" },
      { "say", "Summoning %t. Click the portal, or they walk the jungle road alone.", "POINT" },
      { "emote", "speaks low over the dark flaring runes. \"Opening a summoning portal. Click the portal now and keep moving.\"" },
    },
    jovial = {
      { "emote", "draws a glowing circle and dances around it, grinning wide. \"Summoning %t! Click the portal, click, click - the loa will not bite!\"" },
      { "emote", "waves toward the swirling purple rift with a laugh. \"Summoning %t! Click the portal, {pal}, so their shiny ride gets moving!\"", "WAVE" },
      { "say", "Summoning portal up! Anyone free to click the portal? No offering to the loa - mostly no offering!" },
    },
    spiritual = {
      { "emote", "sets a drop of shrine rum beside the glowing ritual stones. \"Summoning %t. Click the portal, friends, and may the loa grant safe passage.\"" },
      { "emote", "lifts a juju charm over the swirling runes in quiet reverence. \"Click the portal to summon %t, {pal} - may the loa guide them safely here.\"" },
      { "say", "The demons pull the gate open, {pal}, while I ask the loa to bless the summon. Click the portal with me." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "draws a violet circle in the red dust and stands guard at its edge. \"Summoning %t! Two of you click the portal - the Horde leaves no one behind.\"" },
      { "emote", "holds out an open hand over the swirling stones. \"Summoning %t to the clan. Click the portal, {pal}; old magic turned to an oath of honor.\"" },
      { "say", "It is old Shadow Council magic, yet honor keeps the tool clean. Click the portal to help with the summon, {pal}." },
    },
    boisterous = {
      { "emote", "stomps a ring of violet fire into the dust and roars for helpers. \"SUMMONING %t! Two big orcs click the portal, and NO slackers!\"" },
      { "emote", "yanks the air like a war-rope beside the flaring gate. \"Summoning %t across the void! Click the portal before they try riding a boar all the way here!\"" },
      { "say", "Summoning portal coming up! Click the portal, {pal} - the Burning Blade would have finished by now!" },
    },
    mystic = {
      { "emote", "whispers into the circle in a tongue older than Orgrimmar. \"Summoning %t while the dark between places is narrow. Click the portal, {pal}, to fold the distance.\"" },
      { "emote", "watches the runes align with half-closed eyes. \"The ancestors showed %t in the flames. Click the portal to seal the summon.\"" },
      { "say", "Distance is a debt the shadows collect. Click the portal so this summoning settles it for the clan." },
    },
    cunning = {
      { "emote", "lights a green ritual stone and flashes a sharp smirk. \"Summoning %t. Click the portal, {pal} - the Cleft of Shadow would charge twice the coin.\"" },
      { "emote", "stands beside the swirling rune and holds a hand out for helpers. \"Two clicks on the portal to summon %t, and no orc asks where the shadows came from.\"" },
      { "say", "Summoning portal up! Click the portal fast, {pal} - Orgrimmar watches me closely enough already." },
    },
    grim = {
      { "emote", "calls a circle of shadow into the red dust with a curt nod. \"Summoning %t. Click the portal. The Cleft of Shadow does not wait.\"" },
      { "emote", "draws a jagged rune in the dirt and looks to two allies. \"Summoning %t back to the clan. Two more click the portal.\"" },
      { "say", "The old Shadow Council arts serve the Horde now. Click the portal and finish the summon." },
    },
    jovial = {
      { "emote", "waves both arms over a crackling green swirl, tusks gleaming. \"Summoning %t! Click the portal, {pal} - hurry before it smells like a wet wolf!\"", "WAVE" },
      { "emote", "bounces on the toes beside the ritual stones with a broad grin. \"Summoning %t! Two clickers on the portal - orc warlock express, free of charge!\"" },
      { "say", "Summoning portal ready! Click the portal, {pal} - it is like a wolf ride, only louder!" },
    },
    spiritual = {
      { "emote", "kneels by the ritual circle and murmurs a prayer to the ancestors. \"Summoning %t for the Horde. Click the portal and bring our ally safely home.\"", "KNEEL" },
      { "emote", "lifts both hands over the glowing runes. \"Click the portal to summon %t, {pal}, and may the ancestors steady their step.\"" },
      { "say", "The old Horde used this summon for war, {pal}. I use it to unite friends - click the portal with me." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "draws a ritual circle in green fire and calls across the void. \"Summoning %t! Two honest hands click the portal so our companion joins the ranks.\"" },
      { "emote", "kneels at the points of a glowing sigil, steady and calm. \"Summoning %t through the grave-dark. Click the portal, {pal} - I swear the passage holds.\"", "KNEEL" },
      { "say", "Opening a summoning portal. Two hands click the portal, friends; having survived death, I assure you it is safe." },
    },
    boisterous = {
      { "emote", "throws both arms wide as a swirling green circle roars open. \"SUMMONING %t! Two of you click the portal, quick, before it bites!\"" },
      { "emote", "stomps a smoldering rune into the dirt, jaw rattling with laughter. \"Summoning %t! Click the portal, you lot, so our stray arrives in one piece - mostly!\"" },
      { "say", "Summoning portal up! Click the portal! If it fizzles I will be dead embarrassed, and also dead twice!" },
    },
    mystic = {
      { "emote", "traces a circle of green fire humming with distant echoes. \"Summoning %t through the veil. Click the portal, {pal}, and let the echo draw them near.\"" },
      { "emote", "holds thin fingers over the dark sigils as the ground breathes cold. \"Two hands click the portal to summon %t across the shadow.\"" },
      { "say", "Distance means little to the dead. Click the portal to open the summoning doorway." },
    },
    cunning = {
      { "emote", "chalks a glowing circle and beckons two helpers with bony fingers. \"Summoning %t. Click the portal, {pal} - dragging the living across Azeroth costs favours.\"" },
      { "say", "Summoning %t right now. Two volunteers click the portal - it is how every proper Undercity meeting begins." },
      { "emote", "smiles coldly beside the spinning runes and taps a skeletal wrist. \"Summoning portal open. Click the portal before the shard bills overtime.\"" },
    },
    grim = {
      { "emote", "kneels at the ritual, grave dirt in the sigils. \"Summoning %t. Two more click the portal, then it is done.\"", "KNEEL" },
      { "say", "Summoning %t. Click the portal. The dead have waited longer.", "POINT" },
      { "emote", "holds the circle steady with unshaking dead hands. \"Summoning portal ready. Click the portal and pull them through.\"" },
    },
    jovial = {
      { "emote", "claps bony hands beside the green swirl with a cheerful grin. \"Summoning %t! Click the portal, {pal} - I promise it only tickles!\"" },
      { "say", "Summoning %t! Two more hands click the portal - hauling folks out of nowhere is my specialty!" },
      { "emote", "swirls a hand through green sparks, humming a lively dirge. \"Summoning portal coming up! Click the portal, friends!\"" },
    },
    spiritual = {
      { "emote", "kneels at the ritual circle and whispers a prayer to the Shadow. \"Summoning %t. Click the portal, friends, to bring them safely through the dark.\"", "KNEEL" },
      { "emote", "lifts both hands over the glowing sigil in quiet devotion. \"Click the portal to summon %t, {pal} - may the Shadow guide their passage.\"" },
      { "say", "The Shadow knows every hidden road, {pal}. Click the portal and let this summon bring our ally home." },
    },
  },
}
RL.RACE_LINES.WARLOCK.healthstone = {
  Troll = {
    honorable = {
      { "emote", "presses a faintly glowing green stone into a waiting palm with both hands. \"Hold it close. The life in it is borrowed, like a bargain with Bwonsamdi, but it is yours to use.\"" },
      { "emote", "breathes on the stone, and a warm green light pulses within. \"A troll mends. Now you can, too, if only once.\"" },
      { "say", "Bwonsamdi trades in souls. I trade in stones, and mine are given freely." },
    },
    boisterous = {
      { "emote", "tosses a handful of glowing stones into the air and catches them one by one. \"FREE stones! Healing stones! Do NOT ask Bwonsamdi where the life came from!\"" },
      { "emote", "juggles a green stone, then pitches it hard at an open hand. \"It heals you up like a troll! Well, ALMOST like a troll! Troll is better!\"" },
      { "say", "Take one, {pal}! Hide it from the loa, they love green things!" },
    },
    mystic = {
      { "emote", "cups a stone in both palms and whispers until it glows the green of a deep swamp. \"A little of the dead's patience is kept inside, and the loa watch it. Use it carefully.\"" },
      { "emote", "holds the stone to the light and watches the shadow inside it swirl. \"It remembers being alive. Trolls regenerate, stones remember. Perhaps it will remember for you.\"" },
      { "say", "The loa say life is a river, {pal}. I only fill a cup from it." },
    },
    cunning = {
      { "emote", "holds out a glowing green stone between two fingers. \"Healing in your pocket. Do not ask whose life went into it. The loa did not.\"" },
      { "say", "A little life in a stone, {pal}. Spend it wisely, because I only make so many." },
      { "emote", "tosses a green stone, catches it, and tosses it again to an ally. \"Heals what hurts. Costs what even Bwonsamdi does not mention.\"" },
    },
    grim = {
      { "emote", "holds out a dully glowing stone. \"Healthstone. Use it before Bwonsamdi calls, not after.\"" },
      { "say", "Soul in a stone. Bwonsamdi wants it back. Do not waste it." },
      { "emote", "presses a warm green stone into a palm. \"Keep it close. It is life borrowed from the loa.\"" },
    },
    jovial = {
      { "emote", "juggles a glowing green stone, grinning. \"Healthstones! Pocket-sized health! No rum needed! Well, maybe a little!\"" },
      { "say", "Take one, {pal}! The loa said I might, and then the loa went quiet, so I assume that is a blessing!" },
      { "emote", "tosses a green stone to an ally and laughs. \"Catch! It fixes a scrape almost as fast as troll blood!\"" },
    },
    spiritual = {
      { "emote", "blesses each Healthstone with a dab of shrine paint before handing it out. \"The loa approved. Mostly.\"" },
      { "say", "A stone full of life, {pal}. I asked Bwonsamdi first. He said he will collect later." },
      { "emote", "holds up the glowing green stone to the sky. \"Loa, forgive where this came from, and bless who carries it.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "places a glowing green stone in the hand of each ally in turn. \"It is life taken from the dark and given back to the Horde. Keep it, and I will hope you never need it.\"" },
      { "emote", "closes a hand around a healthstone, then opens it with a nod. \"Orcs once drank demon blood and called it strength. This is a cleaner draught.\"" },
      { "say", "Hold it close. A warlock's gift is not given lightly, and an orc warlock is watched closely." },
    },
    boisterous = {
      { "emote", "tosses a glowing green stone at the grunts like a rock. \"HEALTHSTONE! Eat it when you are bleeding! It tastes like stone and sin!\"" },
      { "emote", "pops a stone into the mouth, crunches loudly and grins with tusks. \"Do not ask where the life came from! No orc has ever asked twice!\"" },
      { "say", "Green rocks for the whole Horde! Better than a bandage, and you can throw it at a gnome too!" },
    },
    mystic = {
      { "emote", "holds the green stone to an ear as if it were a shell from the shores of Durotar. \"Someone's heartbeat is in this. It will beat for you now.\"" },
      { "emote", "breathes across the stone and it glows like a swamp lantern. \"Life borrowed from the dark pays interest, {pal}. Use it well.\"" },
      { "say", "The ancestors dislike this magic, but they tolerate it. I do not ask them." },
    },
    cunning = {
      { "emote", "polishes a glowing green stone and slips it to a passing grunt. \"Life in a rock. I will not say whose life. It heals, and that is what matters.\"" },
      { "emote", "balances the stone on a knuckle like a Shattered Hand coin. \"Free stones for the clan. Do not look at the green glow too closely.\"" },
      { "say", "The stone costs a soul. I made the soul cheap this time. Do not tell the Warchief." },
    },
    grim = {
      { "emote", "holds out a pulsing green stone, faintly flickering. \"Take it. It heals. Do not ask where the life came from. The clans learned not to.\"" },
      { "emote", "brushes the dust from both hands and offers the stone. \"The old Horde drank worse than this. Take it, live.\"" },
      { "say", "Fel energy in a pebble. The clans learned the price. Use it fast." },
    },
    jovial = {
      { "emote", "tosses the glowing stone from hand to hand and grins with both tusks. \"Tasty! Well, no. But healing! Here, catch!\"" },
      { "emote", "bows and presents the stone like a prize boar leg. \"One green rock for every orc! Stay healthy and keep laughing!\"" },
      { "say", "Not even a Frostwolf would chew it. But it heals better than boar stew!" },
    },
    spiritual = {
      { "emote", "blesses each Healthstone with a pinch of red dust. \"The earth spirits will steady whoever holds it.\"" },
      { "say", "The ancestors would not like how I make these, {pal}. They would like them saving your life." },
      { "emote", "hands out the glowing stones with a short prayer for each." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "shapes a green stone out of nothing and offers it with a nod. \"A healthstone. The unlife in it is taken from the enemy, and no honest soul will weep for that.\"" },
      { "say", "Take the stone. The Forsaken know what a second chance is worth, and I will not see you waste yours." },
      { "emote", "places a glowing healthstone in each palm in turn, cold fingers lingering. \"Heal with it when the moment comes. Better the stone than the grave.\"" },
    },
    boisterous = {
      { "emote", "tosses a glowing healthstone to the nearest hand with a clack of bones. \"Healthstone! Fresh from the pit of my soul, which is where I keep the spares!\"" },
      { "say", "Eat the rock! It heals! Do not ask where the unlife in it came from, it is MOSTLY legal!" },
      { "emote", "juggles a green stone, and the ribs rattle with laughter. \"Here! One free healthstone each! I am practically an Apothecary!\"" },
    },
    mystic = {
      { "emote", "breathes into a green stone as it forms, and it glows with a stolen pulse. \"A little unlife borrowed from the dark. It remembers a heartbeat. I do not.\"" },
      { "say", "The stone holds what the grave could not keep. Use it before the shadows ask for it back." },
      { "emote", "cups the green stone, and the light inside flickers like a lantern in a crypt." },
    },
    cunning = {
      { "emote", "holds up a glowing green stone between two fingers. \"A fresh healthstone. Ask no questions about the donor, and the Apothecaries will tell no lies.\"" },
      { "say", "This stone heals you. The life in it came from someone who will not miss it. Probably a Scarlet." },
      { "emote", "tucks a stone into each hand of the party, one by one, with a polite bow of a stitched neck." },
    },
    grim = {
      { "emote", "shapes a green stone, and the light dims around it. \"A healthstone. Stolen life, for those of us who lost ours. Use it quickly.\"" },
      { "say", "It heals. Do not ask which corpse it came from." },
      { "emote", "presses the stone into a palm with a cold, dead hand and closes the fingers over it." },
    },
    jovial = {
      { "emote", "juggles a glowing stone, then tosses it up. \"Healthstone! Fresh from the grave! Well, from someone, and it works!\"" },
      { "say", "Have a healthstone, {pal}! The life in it is slightly used, like everything about me, and good as new!" },
      { "emote", "hands out glowing stones like an Undercity baker with fresh rolls, rot and all." },
    },
    spiritual = {
      { "emote", "blesses each Healthstone with a whispered word to the Shadow. \"May it mend the flesh I no longer have.\"" },
      { "say", "Healing in a stone, {pal}. I cannot use it, but I pray over every one I make." },
      { "emote", "hands out the glowing stones with a creaking bow. \"From the dead, for the living. The Shadow approves.\"" },
    },
  },
}
RL.RACE_LINES.WARLOCK.soulstone = {
  Troll = {
    honorable = {
      { "emote", "kneels and sets a gleaming soulstone on a friend's chest, bowing the head. \"Should you fall, the stone will bring you back. I give the word of a Darkspear.\"" },
      { "emote", "closes the hand around the stone and touches the brow of %t. \"Your soul is tied to mine for a while, {pal}. I will not let it go astray.\"" },
      { "say", "A Darkspear does not abandon the fallen. This stone is my promise." },
    },
    boisterous = {
      { "emote", "claps a glowing stone into a friend's hand with a crack that echoes. \"Your soul is SAFE from Bwonsamdi! Do not die! But if you DO, hurry back!\"" },
      { "emote", "thumps the chest of %t with the stone, grinning wide. \"There! One free ticket back from the dead, {pal}! Do not tell Bwonsamdi!\"" },
      { "say", "Do not waste it! Dying twice in one day is bad manners! Even for a troll!" },
    },
    mystic = {
      { "emote", "holds the stone to the ear and listens to a faint, whispering soul within. \"It sings your name softly. The loa's shadow is willing to hold you.\"" },
      { "emote", "draws a thin thread of shadow from %t into the stone. \"There. Even Bwonsamdi, keeper of the dead, will have to ask me first.\"" },
      { "say", "Death is a door, {pal}. I have only pinned it open, just a little." },
    },
    cunning = {
      { "emote", "presses a glowing stone to the hand of the chosen soul. \"A soul on a string. If you fall, I pull. Bwonsamdi can wait in line.\"" },
      { "say", "Think of this as insurance, {pal}. Death collects, but I collect first." },
      { "emote", "binds a thread of soul-light around the wrist of %t. \"You are tied to me now, {pal}. Do not die cheaply.\"" },
    },
    grim = {
      { "emote", "presses a pale stone into a hand and mutters a binding. \"If you die, I call you back from Bwonsamdi. Once.\"" },
      { "say", "Soul bound. Bwonsamdi will have to wait." },
      { "emote", "grips the wrist of %t, binding the soul with a low word. \"Do not waste it, {pal}.\"" },
    },
    jovial = {
      { "emote", "taps a glowing stone against a brow, grinning. \"There! Your soul has a handle now! Bwonsamdi will have to bargain with me first!\"" },
      { "say", "If you fall, I will pull you right back up, and the loa can wait! That is what friends are for!" },
      { "emote", "ties a faint glowing thread to %t and tugs gently. \"All tied up, {pal}! Do not wander off to meet the loa without telling me!\"" },
    },
    spiritual = {
      { "emote", "wraps the Soulstone in a strip of blessed cloth before binding it. \"Bwonsamdi, keep your hands off this one.\"" },
      { "say", "I bargain with demons, {pal}, but I pray to the loa. The prayer is the part that keeps your soul safe." },
      { "emote", "presses the Soulstone into the hands of %t. \"If you fall, the loa will hand you back, {pal}. I asked nicely.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "holds a glowing stone over the heart and speaks a binding. \"A soul is bound to this stone. If it falls, it rises, and the ancestors will not have it yet.\"" },
      { "emote", "presses a stone into the hand of %t and closes the fingers over it. \"A warrior's soul is a trust. I bind yours, and I swear by my clan to guard it.\"" },
      { "say", "This stone holds a promise, not a prison. I bind it to the one who must not fall, {pal}." },
    },
    boisterous = {
      { "emote", "slams a soulstone into an open palm so hard it sparks. \"Soulstone! If you die, you get up again and finish the battle! The Horde accepts no excuses!\"" },
      { "emote", "hangs the stone around the neck of %t like a Warsong medal. \"You are bound to this rock! It is an excellent rock, so DO NOT lose it!\"" },
      { "say", "Death is rude! This stone lets an orc tell it to wait its turn!" },
    },
    mystic = {
      { "emote", "breathes a name into the stone and the glow answers softly. \"The ancestors say: not yet. I only write it down.\"" },
      { "emote", "whispers to %t as a violet light curls through the stone. \"Your thread is tied to this. When it frays, the stone pulls it back before the ancestors can.\"" },
      { "say", "The old shamans of Draenor called such things the second breath. The warlocks call them a bargain." },
    },
    cunning = {
      { "emote", "presses a gleaming stone to the brow of %t and murmurs a binding. \"Your soul has a spare seat now. The Shadow Council would charge a fortune.\"" },
      { "emote", "holds the glowing stone to the light and smirks. \"A second life, stitched in the shadows. Nobody in the clans has to know.\"" },
      { "say", "Think of it as insurance. The best kind pays out after you die, and the Horde pays well." },
    },
    grim = {
      { "emote", "grips the soulstone and binds the soul of %t with a low chant. \"Die, and I will pull you back. That is the bargain. The ancestors can wait.\"" },
      { "emote", "stares into the stone's pale glow, shoulders heavy. \"The old Horde used souls cruelly. I use them to keep orcs alive.\"" },
      { "say", "Do not die lightly, orc. The stone is cold company, and the camps were colder." },
    },
    jovial = {
      { "emote", "taps the stone against the head of %t, giggling at the spark. \"A spare life, {pal}! Do not spend it all in one brawl!\"" },
      { "emote", "tosses the stone from hand to hand with a gleeful whoop. \"Soul in a rock! It gets you out of death like an orc out of a bath!\"" },
      { "say", "If you fall, the stone says up! The ancestors say it is bossy!" },
    },
    spiritual = {
      { "emote", "holds the Soulstone up to the sky. \"Ancestors, guard this soul until it is needed.\"" },
      { "say", "Soul magic shamed the old clans, {pal}. I use it to keep the clans alive. I pray it is enough." },
      { "emote", "presses the Soulstone into the hands of %t. \"Your soul is kept, {pal}, and the ancestors will see it home.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "presses a glowing soulstone into the hand of %t. \"Your soul is bound to this, {pal}. Should you fall, you will rise, as the Forsaken did.\"" },
      { "emote", "binds the soulstone with a murmured oath. \"I never had a choice in rising from my grave. I give you one.\"" },
      { "say", "A soul is not to be lightly held. The Lich King held mine once. I will keep yours safe, and return it whole." },
    },
    boisterous = {
      { "emote", "slams a soulstone onto the palm of %t with a clack of bony fingers. \"Your soul is in a rock now! Do not lose it, or I will lose it for you!\"" },
      { "say", "Soulstoned! You can die and rise again! I would know, I managed it without a stone!" },
      { "emote", "waves a glowing stone like a prize. \"One soul, one stone, one second chance! The Undercity does a brisk trade!\"" },
    },
    mystic = {
      { "emote", "touches a glowing soulstone to the brow of %t, and the shadows lean in to listen. \"Your soul now has a door. The dead know where it is. Do not fear it.\"" },
      { "emote", "holds the stone to the ear as if it whispers. \"It remembers your name, {pal}. It will say it when you need it.\"" },
      { "say", "Between the last breath and the first, there is a space. I know it well, I have lived there. The stone will keep it open." },
    },
    cunning = {
      { "emote", "presses a soulstone to %t's chest and murmurs the binding. \"Your soul is on loan now. Die, and I call it back. Unlike the Lich King, I put the terms in writing.\"" },
      { "say", "A soulstone. Insurance against the one thing the living fear. For us, it is only paperwork." },
      { "emote", "turns the stone in bony fingers, reading the light inside like an Apothecary ledger." },
    },
    grim = {
      { "emote", "binds %t's soul to the stone with a low word. \"Die, and you come back. The Lich King never gave us that.\"" },
      { "say", "Your soul is bound. Mine was not, and the Lich King took it anyway. Do not waste yours." },
      { "emote", "holds the dim stone up to the green fires of the Undercity." },
    },
    jovial = {
      { "emote", "taps the stone to %t's head with a cheerful pop. \"There! One soul, bound and ready! Dying is so much easier with a spare! Trust me, I am a professional corpse!\"" },
      { "say", "Soul bound! I know a fair bit about coming back from the grave, and it is far more diverting with a stone!" },
      { "emote", "polishes the stone on a ragged burial-shroud sleeve and beams at its glow." },
    },
    spiritual = {
      { "emote", "holds the Soulstone up to the dark and murmurs a prayer. \"Keep this soul, Shadow, as you kept mine.\"" },
      { "say", "I know what it is to lose a soul, {pal}. The Shadow returned mine. I will not let yours wander." },
      { "emote", "presses the Soulstone into the hands of %t. \"Your soul is kept, {pal}, in the Shadow's keeping.\"" },
    },
  },
}
RL.RACE_LINES.WARLOCK.demons = {
  Troll = {
    honorable = {
      { "emote", "draws a binding rune and stands tall before the flare of fel light. \"A demon is a tool. A Darkspear wields it with care, and answers to the loa for what it does.\"" },
      { "emote", "stares down the summoned creature without a flinch. \"The Darkspear bow to no demon. Remember that, and serve.\"" },
      { "say", "The loa may not approve of this art. I will bear their judgment when it comes." },
    },
    boisterous = {
      { "emote", "stomps the ground and a demon bursts out of a ring of fire, snarling. \"COME, servant! A troll has a mighty task for you!\"" },
      { "emote", "wags a finger at the demon, tusks bared, sparks flying. \"You listen to ME, little hellspawn! I have fought witch doctors scarier than you!\"" },
      { "say", "Demons! They are just loa with worse manners, {pal}! And I have fixed their manners!" },
    },
    mystic = {
      { "emote", "mutters in the old troll tongue, and the shadows lengthen into shapes. \"The loa wear many faces. This one wears a worse face, but it listens.\"" },
      { "emote", "lets a pinch of ash fall into the green fire and watches the smoke twist. \"Hush. The ones who answer are not the ones who agree, {pal}.\"" },
      { "say", "A demon is a bargain with a hungry thing. I only hope Bwonsamdi is not taking notes." },
    },
    cunning = {
      { "emote", "draws a rune with a bone and smiles as something stirs inside it. \"A demon is a loa with worse manners. Sign here, and it works for me.\"" },
      { "say", "They snarl, they scheme, they serve. Like a good merchant. Do not tell the loa I said so." },
      { "emote", "holds out a hand as a chained shape coalesces in the flare. \"Contracts. Bwonsamdi taught me to love a binding contract.\"" },
    },
    grim = {
      { "emote", "draws a circle of ash and fire flares from within, tusks bared. \"Come. Obey.\"" },
      { "say", "The loa will not approve. They are not here." },
      { "emote", "stares into the green-lit rune, eyes unblinking. \"Hakkar made servants too. Tools are not trusted.\"" },
    },
    jovial = {
      { "emote", "claps both hands and a cloud of smoke puffs up with a pop. \"Meet my new pet! It is grumpy, but only because it has not met you yet! The loa are very confused!\"" },
      { "say", "The loa say demons have bad manners. I say they are good company, if you feed them!" },
      { "emote", "shoos a snarling shape and ruffles the crest. \"Behave, now! The nice troll is only borrowing you!\"" },
    },
    spiritual = {
      { "emote", "sprinkles shrine ash over the summoning circle. \"Loa, forgive me this company. It serves the Darkspear.\"" },
      { "say", "A demon is a loa with no manners and no shrine, {pal}. I keep it on a short chain and pray for patience." },
      { "emote", "bows to the loa before every summoning, and glares at the demon after." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "stands before a bound demon with arms folded and eyes level. \"It serves because I bind it, and I bind it for the Horde. I will not forget the cost.\"" },
      { "emote", "rests a hand on the ritual circle and keeps the gaze steady. \"The old Horde drank demon blood and lost itself. I do not drink. I command.\"" },
      { "say", "A demon bound for honor is a tool. A demon bound for pride is a master. An orc must choose carefully." },
    },
    boisterous = {
      { "emote", "drags a snarling demon by the scruff and drops it with a thud. \"Demon! Behave! Do the thing! Do not make an orc do the thing!\"" },
      { "emote", "slaps the demon's flank like a stubborn kodo. \"Orcs once got drunk on demon blood! I prefer grog, and I keep the demon on a LEASH!\"" },
      { "say", "Never trust a demon, say the grunts! I trust it exactly as far as the chain is long!" },
    },
    mystic = {
      { "emote", "listens to the demon's whispers and shakes the head softly. \"It tells me what I want to hear. That is how an orc knows to ignore it.\"" },
      { "emote", "draws a ring of ash around the summoned thing and smiles at the dark. \"The Shadow Council once opened such doors for the Horde. I only borrow the key.\"" },
      { "say", "Every demon has a name. Knowing it is a chain, and I forged mine in the shadow of Mannoroth." },
    },
    cunning = {
      { "emote", "runs a thumb over a chain of binding runes with a thin smile. \"Demons are contracts with teeth. An orc warlock reads the fine print.\"" },
      { "emote", "glances toward the Cleft of Shadow with a bland expression. \"The Shadow Council fed the Horde to demons. I make demons serve the Horde.\"" },
      { "say", "The Burning Blade calls it worship. I call it a fine arrangement." },
    },
    grim = {
      { "emote", "stares into the swirling void for a long while. \"Mannoroth's blood broke the clans once. I bind the demons now, not the other way.\"" },
      { "emote", "tightens a binding rune and does not blink. \"Every demon I call remembers who holds the leash. The Horde watches me, and I know it.\"" },
      { "say", "The Horde paid dearly for this magic. I pay again, daily." },
    },
    jovial = {
      { "emote", "slaps a thigh and cackles as shadow swirls around the tusks. \"Demon time! Mind the grumbling, they are all bark and fire!\"" },
      { "emote", "pats a demon's invisible head and chuckles. \"They bite, they burn, and they never beg for the last of the boar!\"" },
      { "say", "Ooh, a demon! Do not tell the Warchief this orc is enjoying it." },
    },
    spiritual = {
      { "emote", "kneels before every summoning and touches the earth. \"Ancestors, forgive me. It is for the Horde this time.\"" },
      { "say", "The Shadow Council chained the clans to demons, {pal}. I chain the demons to the clans. I pray that is better." },
      { "emote", "binds the demon with a prayer to the spirits, and keeps an eye on it." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "speaks a binding word, and a fel shape bends to obey. \"A demon bound is a demon commanded. It serves the Forsaken now, whether it likes it or not.\"" },
      { "say", "The Forsaken know the dark. We do not fear it, and we do not kneel to it." },
      { "emote", "stands firm as the summoned shape strains at its leash. \"I was bound once, to the Lich King. I will not bind lightly, nor be mastered again.\"" },
    },
    boisterous = {
      { "emote", "throws open a smoking portal and bellows at what steps out, jaw swinging. \"Come out, you ugly beast! I have met worse in the Scarlet Monastery! Make yourself useful!\"" },
      { "say", "DEMONS! I have the best ones! They are rude, they bite, and they are MINE! Even the Apothecaries are jealous!" },
      { "emote", "slaps a snarling demon on the head, and it bites back, to uproarious laughter. \"Good boy! Bad boy! GOOD boy! It bit the dead arm, so no harm done!\"" },
    },
    mystic = {
      { "emote", "whispers a name that is not in any language the living know. \"The pact speaks in the dark. I only listen and nod.\"" },
      { "say", "Demons are only another kind of dead, in a different dark. We understand each other." },
      { "emote", "gazes at the bound shape, and the sunken eyes glow the same green as its own." },
    },
    cunning = {
      { "emote", "snaps the fingers and a demon steps from the shadows, glaring. \"Demons are like the Apothecaries: everyone disapproves, and everyone uses them.\"" },
      { "say", "A demon is a contract with teeth. The Royal Apothecary Society taught me to read the small print." },
      { "emote", "adjusts a binding sigil with a careful, bony, practiced hand." },
    },
    grim = {
      { "emote", "stands before a bound demon, unmoved by its snarling. \"I served the Lich King. You are an improvement. Obey.\"" },
      { "say", "It serves. It hates me. Half the Undercity feels the same, and I sleep fine. Well, I do not sleep." },
      { "emote", "lowers the head, bony arms crossed, the demon silent behind, grave dust on both." },
    },
    jovial = {
      { "emote", "pats a snarling demon on the head as if it were a puppy. \"Meet my companion! It is only a little bit cursed, and a little bit dead, like me!\"" },
      { "say", "Demons! Bad manners, worse breath, excellent company, and they never ask what is in the Apothecarium pantry!" },
      { "emote", "introduces everybody to the demon with a flourish and a gentle bow, the jaw clicking." },
    },
    spiritual = {
      { "emote", "bows the head before every summoning. \"Forgotten Shadow, these are tools, not gods.\"" },
      { "say", "The Lich King made me a slave, {pal}. I bind demons, but I bow only to the Shadow." },
      { "emote", "binds the demon with a dry prayer and a firmer chain." },
    },
  },
}
RL.RACE_LINES.WARLOCK.imp = {
  Troll = {
    honorable = {
      { "emote", "points a staff at a small, sparking imp, calm as a lake. \"Fire for the Darkspear, little one. No chatter. Your troll master expects obedience.\"" },
      { "emote", "inclines the head as an imp pops into being in a puff of smoke. \"I will treat you fairly if you serve fairly. Even a troll can be patient with an imp.\"" },
      { "say", "The loa would not bargain with this one. I will, and keep the terms." },
    },
    boisterous = {
      { "emote", "yanks a squealing imp out of the fire by the scruff of the neck. \"Smoke it, fire it, throw it! The imp is HERE! Do not bite a troll's tusk!\"" },
      { "emote", "flicks a spark off the nose of the imp, which squeaks and cowers. \"Hey, little burner! Keep your fire off my crest or I will feed you to a raptor!\"" },
      { "say", "Bwonsamdi himself would have turned this one away! I could not! Look at its little face!" },
    },
    mystic = {
      { "emote", "whispers to a flickering imp and tilts an ear toward its cackle. \"Mischief in a tiny skin. The loa find these tricksters hard to forgive.\"" },
      { "emote", "holds a bone out, and the imp sniffs it nervously. \"It is afraid of the bones, {pal}. As it should be.\"" },
      { "say", "A small fire that thinks it is a loa. We all start somewhere, little one." },
    },
    cunning = {
      { "emote", "winks at a small fire imp flitting around the head. \"Even the loa would not bargain with this one. I do. For firebolts and cheap tricks.\"" },
      { "say", "It whines, it steals, it throws fire. A perfect business partner, {pal}." },
      { "emote", "flicks a coin at the imp and it snatches it with a cackle. \"See? A troll knows loyalty is a matter of payment.\"" },
    },
    grim = {
      { "emote", "watches a tiny imp spit sparks. \"Loud. Small. Burns things. Fine. Hir'eek is worse.\"" },
      { "say", "It whines. I tolerate it. Gonk would hunt it for sport." },
      { "emote", "flicks a spark off a tusk as the imp cackles. \"Quiet.\"" },
    },
    jovial = {
      { "emote", "scratches a cackling imp between its tiny horns. \"Look at it go! The smallest fire on the Echo Isles, and the loudest mouth!\"" },
      { "say", "Hir'eek, you have competition for most annoying flyer, and you are a bat!" },
      { "emote", "catches a tiny firebolt in a palm and tosses it back. \"Good shot, little one! Do that to Hakkar's cult next time!\"" },
    },
    spiritual = {
      { "emote", "summons an imp and dabs a loa sign on its forehead. \"Now behave. They are watching.\"" },
      { "say", "The imp asked if it could have a shrine too. I said yes, a very small one, under my boot." },
      { "emote", "offers the imp a single fruit from the loa's basket, then snatches it back when it sneers." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "regards the cackling imp with stern patience. \"You will be useful, imp, and you will be quiet. The Horde has enough noise.\"" },
      { "emote", "flicks a finger and the imp's firebolt veers wide of the clan banner. \"Aim true. A fire loosed in anger is a fire loosed in shame.\"" },
      { "say", "It is tiny and loud and cowardly, but it serves the Horde, and so it is not without honor." },
    },
    boisterous = {
      { "emote", "pokes the imp into the air with a thick, tusked grin. \"Burn something, you tiny pest! Burn the Alliance! Burn the grass! Burn ME, I dare you!\"" },
      { "emote", "holds the imp by the tail like a trophy fish. \"Look at this fiery runt! It has the courage of a peon and the mouth of a grunt!\"" },
      { "say", "It is mine! It is loud! It is on fire! A true Horde companion!" },
    },
    mystic = {
      { "emote", "tilts the head as the imp mutters in a scratchy tongue. \"It says the ancestors fear a fire that talks back. I told it the ancestors are not afraid of much.\"" },
      { "emote", "lets the imp perch on a shoulder and gazes through it at the ancestors beyond. \"Tiny things carry great flames. The old shamans knew that of sparks.\"" },
      { "say", "An imp laughs at the dark so the dark will not notice that it is afraid. An orc knows that trick." },
    },
    cunning = {
      { "emote", "flicks a coin toward a snickering imp that catches it in a fiery claw. \"It tosses firebolts and gossip alike. Both have value in Orgrimmar.\"" },
      { "emote", "dangles a pouch above the imp's grabbing fingers. \"Obedient imp. Disobedient imp. Paid imp. The coin decides, as in any Orgrimmar market.\"" },
      { "say", "The Burning Blade worships its kind. This orc merely rents one." },
    },
    grim = {
      { "emote", "stares at the imp until it stops giggling. \"Fire and cowardice. Useful. Stay behind me, imp. The Horde has no use for a runner.\"" },
      { "emote", "lets the imp's flames light a hard orc face. \"It chatters. I ignore it. We get along.\"" },
      { "say", "Tiny, loud, and wicked. Like every recruit in the old Horde." },
    },
    jovial = {
      { "emote", "lets the imp perch on a shoulder between the tusks, cackling together. \"He is a rude one! And quick with a firebolt, ha!\"" },
      { "emote", "ducks as the imp flings a flame past the orcish ear. \"Careful, tiny pest! Orc ears are for hearing, not roasting!\"" },
      { "say", "Imp! Go on, shout something rude about the Alliance! Lok'tar!" },
    },
    spiritual = {
      { "emote", "summons the imp and gives it a stern look. \"The ancestors are watching. Behave.\"" },
      { "say", "An imp, {pal}! It mocks the spirits and burns my boots. I pray for patience every day." },
      { "emote", "lets the imp sit on a shoulder and murmurs a short prayer for the fire it carries." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "gestures sharply, and a mouthy little imp pops into being. \"Behave, imp. You serve the Forsaken now, and the Dark Lady does not suffer sniveling.\"" },
      { "say", "An imp is small and cowardly, but its fire is honest. I use it as the dead use any tool: with care." },
      { "emote", "gives the imp a stern look as it makes a rude face at the grave-pale warlock. \"I have no patience for insolence, creature. Firebolt the Scarlets, not my robes.\"" },
    },
    boisterous = {
      { "emote", "cuffs a loudmouthed imp on the head as it pops out, still cackling. \"Chatterbox! Fire at THEM, not at the corpse that feeds you!\"" },
      { "say", "MY IMP! Small, loud, cowardly, and still somehow my favorite! It is the only one who laughs at my jokes!" },
      { "emote", "flicks a bony finger at the imp, and it yelps and throws a firebolt. \"That is the spirit! The only spirit! Do not make me find another!\"" },
    },
    mystic = {
      { "emote", "listens to the imp's chatter, nodding gravely. \"It says it knows what you did last night. It is lying. The dead never sleep, so I know.\"" },
      { "say", "Small things carry large fires, and long shadows. The Forsaken remember that." },
      { "emote", "watches the imp's tail curl, and eyes the flame in its hands, warm against the cold bones." },
    },
    cunning = {
      { "emote", "calls up a tiny, spitting imp that settles on the shoulder. \"My imp. Rude, cowardly, and always willing to take the blame, unlike the Apothecaries.\"" },
      { "say", "The imp throws the fire, I throw the responsibility. The Apothecaries taught me everyone has a job." },
      { "emote", "feeds the imp a bit of rot from a pouch, bribing it into obedience." },
    },
    grim = {
      { "emote", "summons an imp, which hisses and sniffs at the smell of the grave. \"It whines. It burns. It works.\"" },
      { "say", "Small, loud, and worthless in a real fight. Good enough for the crypts." },
      { "emote", "flicks a flame from the imp's finger off a dead sleeve, unamused." },
    },
    jovial = {
      { "emote", "summons a squealing imp that lands on a shoulder and cackles. \"My imp! It insults everyone, including my jaw, and I find it adorable!\"" },
      { "say", "Meet the imp! Do not mind the fire, it only burns the things it likes, and I am rather well done already!" },
      { "emote", "scratches the imp behind the horns and gets bitten on a finger bone, laughing." },
    },
    spiritual = {
      { "emote", "summons the imp and glares at it with empty sockets. \"Even you are seen by the Shadow. Behave.\"" },
      { "say", "An imp, {pal}. It mocks my prayers and sets fire to my robes. The Shadow is testing me." },
      { "emote", "lets the imp perch on a bony shoulder and murmurs a prayer for patience." },
    },
  },
}
RL.RACE_LINES.WARLOCK.voidwalker = {
  Troll = {
    honorable = {
      { "emote", "faces the huge, chained shadow with a respectful nod. \"A warden of the void. Stand between the Darkspear and the enemy, and I will honor your service.\"" },
      { "emote", "lays a hand on the thick, cold shoulder of the creature. \"You were bound against your will. I know something of that, Zalazane's slaves taught the Darkspear.\"" },
      { "say", "Silent and loyal. The Darkspear respect both, even in a demon." },
    },
    boisterous = {
      { "emote", "slaps the vast void-form on the arm and wrings a sore hand. \"THIS is my guard! Nothing gets past! Not even a troll's joke!\"" },
      { "emote", "stands on tiptoe to pat the voidwalker's head, shaking the whole ground. \"Big! Gloomy! Perfect! I like him already, {pal}!\"" },
      { "say", "He does not talk, he does not eat, and he hits like a kodo! The best friend a troll could want!" },
    },
    mystic = {
      { "emote", "rattles a bone before the silent shade, and the void stirs. \"It looks like Bwonsamdi's shadow in the night. I try not to think too hard about that.\"" },
      { "emote", "circles the creature once, murmuring to the loa about it. \"It remembers every wrong, {pal}. It guards because it has nothing left but that.\"" },
      { "say", "The void is the hush between two drumbeats. It has chosen to stand beside me." },
    },
    cunning = {
      { "emote", "pats the chained void shape on the shoulder. \"Silent, strong, never asks for wages. The best servant a troll ever bargained for.\"" },
      { "say", "It takes the hits, and I take the credit. Even Bwonsamdi calls that a fair division of labor." },
      { "emote", "tosses a skull fetish to the shadow and watches it vanish. \"A treat. Loyalty is cheap.\"" },
    },
    grim = {
      { "emote", "stands beside a hulking void shape in chains, tusks set. \"It endures. So do I.\"" },
      { "say", "It does not speak. Neither does a Darkspear on watch. We understand each other." },
      { "emote", "rests a hand on the shoulder of the chained void, the other on a juju charm." },
    },
    jovial = {
      { "emote", "leans on a huge, chained void shape and waves. \"This is my big buddy, taller than any troll! It does not talk much, but it is a wonderful listener!\"" },
      { "say", "Even the loa could not hold a door like this fellow! Do not worry, {pal}, it is gentle! Mostly!" },
      { "emote", "stands on tiptoe to pat the void shape on the head. \"Good lad! Take a hit for the Darkspear!\"" },
    },
    spiritual = {
      { "emote", "lays a blessed charm on the voidwalker's chain. \"Guard us well, big one. The loa will not forget.\"" },
      { "say", "Even this sad giant needs something to believe in, {pal}. I told it about the loa. It did not blink." },
      { "emote", "bows to the loa as the voidwalker rises. \"May it shield the Darkspear, and no one else.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "places a hand on the chained shoulder of the voidwalker. \"You stand between the Horde and harm, and no one asked if you wished it. I will not forget that.\"" },
      { "emote", "nods to the hulking shadow and it nods back. \"A shield of the dark, bound by oath. It is the nearest thing to a loyal grunt that a warlock can summon.\"" },
      { "say", "Silent, steady and patient. Orcs have always respected a thing that bears its burden without complaint." },
    },
    boisterous = {
      { "emote", "slaps the voidwalker's huge back with a hand that barely makes a sound. \"THIS is my tank! It hits harder than a Warsong grunt and complains less!\"" },
      { "emote", "leans an elbow on the voidwalker like a gatepost of Orgrimmar. \"Big, dark, quiet and loyal! Finally, someone who listens to my war stories!\"" },
      { "say", "Voidwalker! Stand in front and soak up the blows! The orc will provide the shouting!" },
    },
    mystic = {
      { "emote", "gazes into the voidwalker's hollow face. \"It carries the dark of a world that is gone. Draenor is gone too, in its way.\"" },
      { "emote", "rests a palm on the cold chains and listens. \"It is not angry. It is only very old, and very tired, like the ancestors.\"" },
      { "say", "The void is not an enemy. It is the silence before the first war drum." },
    },
    cunning = {
      { "emote", "pats the chain of the great shadow beast with a thin smile. \"It never asks for pay, never argues, never leaves. Not like a peon.\"" },
      { "emote", "steps behind the hulking voidwalker and peeks around. \"A very large wall with a very sad face. An orc likes that in a bodyguard.\"" },
      { "say", "It takes the blows. I take the credit. We make a clan of two." },
    },
    grim = {
      { "emote", "lays a hand against the cold flank of the hulking voidwalker. \"Silent. Chained. Loyal. Like the grunts of the old Horde.\"" },
      { "emote", "stands behind the voidwalker, shoulders set. \"It bleeds shadows for me. An orc does not take that lightly.\"" },
      { "say", "It does not speak of what it lost. Neither do the orcs of Draenor." },
    },
    jovial = {
      { "emote", "beams up at the towering voidwalker and pats its arm. \"Big, grey and grumpy! Grumpy as an orc before breakfast! Hold the line!\"" },
      { "emote", "tries to hug the voidwalker and gets a very flat stare. \"Do not worry, big fellow. You get the first slice of Horde boar.\"" },
      { "say", "A mountain with chains! The Alliance will bounce right off!" },
    },
    spiritual = {
      { "emote", "calls up the voidwalker and bows to the ancestors. \"Let it shield the clans, and nothing more.\"" },
      { "say", "A creature of the void, {pal}, guarding an orc who prays to the ancestors. The world is strange." },
      { "emote", "lays a hand on the voidwalker's chain. \"Serve the Horde well.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "rests a cold hand on the chained void shape, steady and unafraid. \"Faithful shadow. You carry the blows for us. I will not forget it.\"" },
      { "say", "The voidwalker asks for nothing and bears everything. The dead know that silence, and respect it." },
      { "emote", "nods to the hulking void as it takes up its post at the front. \"Hold the line, old companion. I stood behind many a Lordaeron shield, and I will stand behind you.\"" },
    },
    boisterous = {
      { "emote", "pats the voidwalker's vast shoulder, and a little grave dust puffs out. \"BIG FELLOW! Stand in front! Get hit! Look sad! You are the best at all three!\"" },
      { "say", "MY VOIDWALKER! Chains, silence, and a face like a bad night in Brill! I adore it!" },
      { "emote", "hangs off the voidwalker's arm like a child on a post. \"Do not worry, it only bites enemies! And a rotting corpse, sometimes! It is shy!\"" },
    },
    mystic = {
      { "emote", "stands before the void shape in silence, as though two of the dead were meeting. \"You and I have both been bound. We understand the weight.\"" },
      { "say", "The void has no voice, only a hunger and a loyalty. The Forsaken know both." },
      { "emote", "places a pale, dead palm on the voidwalker's chains, and the metal sings faintly." },
    },
    cunning = {
      { "emote", "draws a hulking void shape from the dark, chains clinking. \"My voidwalker. Silent, loyal, and it never asks about the books.\"" },
      { "say", "It stands between me and everything sharp, even the Scarlet Crusade. I pay in not leaving it behind." },
      { "emote", "rests a bony hand on the void's arm as if on a trusted lieutenant." },
    },
    grim = {
      { "emote", "summons a void-thing, chains rattling, that bows its head. \"It takes the blows. I owe it more than it knows.\"" },
      { "say", "Silent. Loyal. Bound. The Lich King taught me that feeling." },
      { "emote", "stands beside the voidwalker, both unmoving and unspeaking, like two figures in a crypt." },
    },
    jovial = {
      { "emote", "pats the voidwalker on the arm with a bony hand, which echoes. \"Here is my big, sad, lovable companion! We are both a little hollow on the inside, and both once bound!\"" },
      { "say", "Voidwalker! It cannot speak, but it has the best listening face I have met since Deathknell!" },
      { "emote", "stands on tiptoe to straighten the voidwalker's chains with a fond smile." },
    },
    spiritual = {
      { "emote", "calls up the voidwalker and bows to it, one dark thing to another. \"Guard us, and the Shadow will keep you.\"" },
      { "say", "The voidwalker is the closest thing to the Shadow I can summon, {pal}. I treat it with respect." },
      { "emote", "lays a hand on the voidwalker's chain and murmurs a blessing." },
    },
  },
}
RL.RACE_LINES.WARLOCK.succubus = {
  Troll = {
    honorable = {
      { "emote", "stands unmoved before the whip-cracking demon, one hand on the axe. \"Your charm is wasted on a Darkspear. Obey, and we shall get along.\"" },
      { "emote", "regards the demon with level patience and a raised brow. \"I serve the Horde and the loa. You serve me. Is that clear?\"" },
      { "say", "Flattery is the oldest demon trick. I have read it in the bones." },
    },
    boisterous = {
      { "emote", "grins and tosses a coin to the whip-snapping demon. \"A fine, fierce lady! Do not charm a troll, I am too busy flexing my tusks!\"" },
      { "emote", "flexes and winks as the succubus rolls both eyes in the smoke. \"Ha! She loves my tusks, {pal}! Everyone does!\"" },
      { "say", "The loa say she is trouble. The loa have not seen me with a whip!" },
    },
    mystic = {
      { "emote", "regards a purring, sneering demon and murmurs a ward under the breath. \"Sweet words, sharp teeth. The loa warned me of this kind.\"" },
      { "emote", "spins a charm of knucklebones around one finger, unbothered. \"It sees what you want, {pal}. That is what makes a succubus dangerous.\"" },
      { "say", "Pleasure is only another kind of bargain. Bwonsamdi taught me that long ago." },
    },
    cunning = {
      { "emote", "smiles thinly at a whip-wielding demon. \"That demon insults everyone equally, even Bwonsamdi. It is why I trust it.\"" },
      { "say", "A demon with a whip and a sharp tongue. Bwonsamdi would like her, and he is hard to please." },
      { "emote", "wags a finger at the demon's smirk. \"Flirt with the enemy, not a troll. I know the rates.\"" },
    },
    grim = {
      { "emote", "eyes a whip-wielding demon without expression. \"Pretty. Cruel. Useful. Shadra would approve.\"" },
      { "say", "She charms the enemy. Do not let her charm a Darkspear." },
      { "emote", "flicks a hand and the demon steps back from the tusks with a sneer. \"Behave.\"" },
    },
    jovial = {
      { "emote", "bows with a flourish to a smirking demon. \"Ha! She says I am the handsomest troll, but she says that to everyone, and then bites them!\"" },
      { "say", "She is cheeky, she is cruel and she is fabulous! Even the loa blushed, and that never happens!" },
      { "emote", "sidesteps a swing of the demon's whip and chuckles. \"Careful with that, dear! Hir'eek the bat flies slower than that whip!\"" },
    },
    spiritual = {
      { "emote", "wags a finger at the succubus. \"Not near the shrine. The loa have standards.\"" },
      { "say", "I asked the loa to bless the succubus, {pal}. They laughed for an hour." },
      { "emote", "hangs a juju round the succubus's whip and smiles sweetly. \"There. Now you are blessed too.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "regards the whip-wielding demon with a stern, level look. \"Keep your tricks for the enemy. A warrior of the clans is not bought with pretty lies.\"" },
      { "emote", "turns a shoulder as the succubus preens. \"Your charm works on the Alliance. On an orc of the Horde, it is wasted breath.\"" },
      { "say", "Pretty and cruel. I am not fooled, but I will use the cruelty for the Horde." },
    },
    boisterous = {
      { "emote", "grins as the succubus cracks a whip and tosses a mane of hair. \"Ha! You are scarier than an orc mother-in-law, and I like it!\"" },
      { "emote", "holds up an axe as a charming dare. \"Succubus! Charm them all! Make the Alliance hand over their grog and their dignity!\"" },
      { "say", "She smells like roses and trouble! My favorite smell, next to roast boar and Durotar rain!" },
    },
    mystic = {
      { "emote", "meets the succubus's gaze without flinching, tusks gleaming. \"Desire is a fire that eats the one who feeds it. I feed it only when the battle needs it.\"" },
      { "emote", "smiles at the cat-eyed demon as at an old riddle. \"The ancestors are honest. The dark is not. Neither of us believes the other, and that is why we work together.\"" },
      { "say", "Pretty things whisper in the dark so that no one will see the knife. The ancestors saw it first." },
    },
    cunning = {
      { "emote", "tips the head as the succubus coils a whip with a sly smirk. \"She flatters, she lashes, she charms. Perfect for a Cleft of Shadow negotiation.\"" },
      { "emote", "steps out of reach of the whip with practised ease. \"Do not let the charm fool you. It cheats at dice, even against an orc.\"" },
      { "say", "She seduces them, the Horde robs them. A fair split." },
    },
    grim = {
      { "emote", "meets the succubus's smirk with a flat stare. \"Pretty, cruel and vain. An orc of Orgrimmar has faced worse in Ragefire Chasm.\"" },
      { "emote", "keeps the whip hand pinned with a firm orc grip. \"Try no tricks on me. I have heard every promise.\"" },
      { "say", "Keep the leash tight and your guard tighter. The Shadow Council learned that late." },
    },
    jovial = {
      { "emote", "tips a tusky grin and bows to the succubus. \"Ha! Lovely lady, lashing lady! Wipe the Alliance's smiles off for me!\"" },
      { "emote", "flinches as the whip cracks near the orcish ear and cheers anyway. \"Whoo! Orc ears are tough, girl! Now go be mean to the Alliance!\"" },
      { "say", "She winks, she lashes, she dances! The most cheerful torment in Durotar!" },
    },
    spiritual = {
      { "emote", "wags a finger at the succubus. \"Not in front of the ancestors.\"" },
      { "say", "The ancestors are blushing, {pal}. I asked them to look away for this one." },
      { "emote", "summons the succubus and mutters a prayer for patience under the breath." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "regards the succubus with a cool, level gaze as it preens. \"Spare the flirting, demon. I am dead, and you are bound. Neither of us is in the mood.\"" },
      { "say", "I know what you are. Serve the Forsaken, and keep your whip to yourself." },
      { "emote", "steps back from the demon's cracking whip without flinching. \"I have felt worse than that in the Plaguelands. Behave.\"" },
    },
    boisterous = {
      { "emote", "swats the succubus's whip aside and laughs till the jaw rattles. \"Oh, you are a menace! A bound menace! My favorite kind!\"" },
      { "say", "It winks at me! I have no eyelids to wink back! Best day of my death!" },
      { "emote", "strikes a pose beside the succubus, ribs out, and the demon rolls its eyes. \"We make a lovely pair! A corpse and a siren! The Undercity will gossip!\"" },
    },
    mystic = {
      { "emote", "meets the succubus's gaze and does not blink, having nothing to blink with. \"You whisper to the living. The dead only whisper back.\"" },
      { "say", "Beauty and cruelty in one form. The shadows favor such things. So do the Forsaken, a little." },
      { "emote", "walks a slow circle around the demon, as if studying a very old portrait in a Lordaeron manor." },
    },
    cunning = {
      { "emote", "summons the succubus in a swirl of smoke, whip curling. \"My succubus. It flatters, it flirts, and it charges extra. Even the Undercity cannot match those rates.\"" },
      { "say", "She whips, she charms, she betrays. I trust her more than most of the Apothecaries." },
      { "emote", "tips an invisible hat with a bony hand as the succubus saunters up." },
    },
    grim = {
      { "emote", "calls the succubus, which strolls from the smoke with a smirk. \"Vain. Cruel. Useful. Like half the Undercity.\"" },
      { "say", "She smiles when it hurts. The Dark Lady and I have that in common." },
      { "emote", "turns away from the succubus's purr, unmoved, with no heartbeat to quicken." },
    },
    jovial = {
      { "emote", "summons the succubus and bows with a very formal flourish. \"Meet my lovely succubus! It says I am charming, for a corpse, which proves how strong its magic is!\"" },
      { "say", "She whips, I laugh! It is the healthiest relationship I have had since the plague!" },
      { "emote", "fans the face with a bony hand as the succubus sashays by, grinning." },
    },
    spiritual = {
      { "emote", "shakes the head at the succubus. \"Not in front of the Shadow.\"" },
      { "say", "The succubus asked about my faith, {pal}. I told her the Shadow does not blush. She was disappointed." },
      { "emote", "summons the succubus and mutters a short prayer for the Alliance's dignity." },
    },
  },
}
RL.RACE_LINES.WARLOCK.felhunter = {
  Troll = {
    honorable = {
      { "emote", "kneels and lets a tentacled hound sniff a closed fist. \"Hunt well, felhunter. Spell and curse alike are prey, as the Darkspear hunt the Gurubashi.\"" },
      { "emote", "points to the horizon, and the demon bounds toward the scent of magic. \"Find the casters, hound. Sen'jin's people shall see that they pay for their pride.\"" },
      { "say", "A hunter without mercy but with discipline. I know that creed, as a Darkspear." },
    },
    boisterous = {
      { "emote", "scratches a snarling felhunter behind a tentacle, laughing loud. \"GOOD BOY! Eat all the mages! Even the ones who cry! Zalazane's too!\"" },
      { "emote", "throws a hunk of roast boar, and the demon snaps it midair. \"That is for the good work, hound! Raptor jerky, Darkspear style! The magic comes later!\"" },
      { "say", "He hunts spells like a raptor hunts the rest of the jungle! I love this beast!" },
    },
    mystic = {
      { "emote", "holds a feather to the felhunter's nose and lets it sniff the air for magic. \"It smells spells like Gonk smells blood on the wind. It never loses a trail.\"" },
      { "emote", "murmurs an old hunt chant while the hound slinks through the dust. \"Gonk's children and this one share a hunger, {pal}. Not the same kind.\"" },
      { "say", "The thing eats magic. Do not worry. Bwonsamdi eats souls, and it has not yet taken his job." },
    },
    cunning = {
      { "emote", "scratches a tentacled hound behind the ear. \"It hunts casters. A troll hunts casters' pockets. We work well together.\"" },
      { "say", "It eats spells for breakfast. Bwonsamdi would call that a good business model." },
      { "emote", "points at a robed enemy and the hound sniffs eagerly. \"Fetch, like a good raptor. Bring back their mana.\"" },
    },
    grim = {
      { "emote", "stands beside a snarling, tentacled hound. \"It hunts magic. A Darkspear hunts it too. Equal.\"" },
      { "say", "Hungry. Loyal. Dangerous. Like a raptor." },
      { "emote", "holds the leash short, tusks bared, as the hound snarls at a caster. \"Not yet.\"" },
    },
    jovial = {
      { "emote", "rubs the belly of a tentacled hound, grinning. \"Who is a good magic-eater? You are! Gonk would be proud of that appetite!\"" },
      { "say", "It sniffs out mages like a raptor sniffs out dinner! Good boy!" },
      { "emote", "tosses a raptor bone and the hound snaps it from the air. \"Good catch! Now go eat a spell!\"" },
    },
    spiritual = {
      { "emote", "summons the felhunter and points it far away from the loa shrine. \"Eat their magic. Not ours.\"" },
      { "say", "A good hound sniffs out curses, {pal}. Gonk would be proud of this one. A little." },
      { "emote", "scratches the felhunter's ridges and murmurs a blessing. \"Hunt well, and the loa will smile.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "rests a hand on the felhunter's gaunt head. \"Hunt the spellcasters, and no one else. Fel is a hunger the Horde knows too well.\"" },
      { "emote", "meets the felhunter's blank eyes with steady calm. \"You devour magic. The old Horde devoured one another. Remember which of those I asked for.\"" },
      { "say", "A loyal hound, even a cursed one, earns the respect of an orc. Hunt well." },
    },
    boisterous = {
      { "emote", "scratches the felhunter behind a tentacle like a favorite Frostwolf. \"Who is a hungry hound? You are! Go eat a mage! Not the one in our group!\"" },
      { "emote", "slaps the hound's flank and it lunges. \"Fetch the casters! Spells are snacks! Eat them all for the Horde!\"" },
      { "say", "Wolves! Boars! Felhunters! An orc loves anything with teeth!" },
    },
    mystic = {
      { "emote", "listens with closed eyes as the felhunter sniffs the air. \"It tastes magic as a wolf tastes blood. Even the wind over Durotar goes quiet around it.\"" },
      { "emote", "traces a line in the red dust and the felhunter lowers its head to follow. \"The spells you smell are only the shadows of ideas. Eat the shadows, leave the ideas.\"" },
      { "say", "The wolf of the spirit-world and the hound of the fel are cousins who have never spoken." },
    },
    cunning = {
      { "emote", "holds a spell scroll out as the felhunter sniffs and slavers. \"It eats magic like an orc eats boar. Alliance casters, beware.\"" },
      { "emote", "scratches behind the tentacled felhunter's jaw. \"A hound that hunts mages. The Cleft of Shadow will want to hear of this.\"" },
      { "say", "Smell their magic, boy. Then eat it. The Horde owes you a bone." },
    },
    grim = {
      { "emote", "watches the felhunter tear at the air with hungry jaws. \"It devours spells. It would devour an orc, if the leash slipped.\"" },
      { "emote", "stands steady as the felhunter sniffs for casters. \"Find the caster. Silence the caster. For the Horde.\"" },
      { "say", "I have seen what the fel does to a shaman of the clans. Now it works for us." },
    },
    jovial = {
      { "emote", "ruffles the felhunter's tentacles with a loud laugh. \"Who is a hungry hound? Who eats a mage whole? You do! Lok'tar, hungry boy!\"" },
      { "emote", "tosses a scrap of boar, and the felhunter swallows it, tentacles and all. \"Hah! Not the dinner, boy! The Alliance casters!\"" },
      { "say", "Sniff, sniff, sniff! Any Alliance casters about? Find them for the Horde!" },
    },
    spiritual = {
      { "emote", "summons the felhunter and points it at the enemy casters. \"Hunt the dark arts. The spirits will be grateful.\"" },
      { "say", "A felhunter devours fel magic, {pal}. Even the ancestors would approve of that hunger." },
      { "emote", "pats the felhunter's head and murmurs a blessing. \"Good hound. For the clans.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "holds out a firm hand, and the tentacled felhunter settles to heel. \"Hunt the casters, hound. Our enemies hide behind spells, the Scarlet Crusade most of all. Strip them bare.\"" },
      { "say", "The felhunter's hunger is for magic alone. A cleaner appetite than a Forsaken's, as hungers go." },
      { "emote", "scratches under the felhunter's tentacles, and the demon purrs like a stone. \"Steady. The Scarlet casters will be here soon, and you will eat well.\"" },
    },
    boisterous = {
      { "emote", "releases the felhunter with a bellow, and it bounds off, drooling green. \"SIC THEM! Eat every spell in sight! Leave the corpses for me!\"" },
      { "say", "Who is a good demon? You are! You eat magic! Do not eat MY magic, it is all I have left besides the jaw!" },
      { "emote", "wrestles the felhunter in a tangle of tentacles, a dead arm coming loose. \"Down! Down, you glutton! Sit! Enemies later, I promise!\"" },
    },
    mystic = {
      { "emote", "watches the felhunter sniff the air, and the pale eyes narrow as it names each hidden spell. \"It can taste the weave. I wonder what it tastes of me. Rot, I expect.\"" },
      { "say", "Every spell has a scent. Every secret has a trail. The hound follows both, as the dead follow the Dark Lady." },
      { "emote", "draws a small sign in the air, and the felhunter lies down at once, whining at the cold of the grave." },
    },
    cunning = {
      { "emote", "loosens the leash of a snuffling felhunter, which sniffs the air. \"My felhunter. It devours magic, so I do not have to keep Scarlet casters around.\"" },
      { "say", "It hunts casters. The Scarlet Crusade will find it almost as unpleasant as I do." },
      { "emote", "holds out an Apothecary vial to the felhunter, and it snaps at it hungrily." },
    },
    grim = {
      { "emote", "summons a felhunter, tentacles twitching toward every spell nearby. \"It eats magic. I feed it Scarlet casters when I can.\"" },
      { "say", "A hound of the Burning Legion. Bound. Obedient. I know the feeling; the Lich King bound me too." },
      { "emote", "rests a cold hand on the felhunter's head as it growls at the dark of the crypt." },
    },
    jovial = {
      { "emote", "summons a felhunter, which snuffles and wiggles like a tentacled puppy. \"Who is a good hound? You are! You eat spells like a champion, and the Scarlets' most of all!\"" },
      { "say", "This is my felhunter! It only eats magic, so the Apothecaries and their plagues are perfectly safe!" },
      { "emote", "throws a ball of arcane energy with a bony arm and watches the felhunter bound after it." },
    },
    spiritual = {
      { "emote", "summons the felhunter and points it at the enemy casters. \"Hunt the false Light, and leave the Shadow be.\"" },
      { "say", "A felhunter eats magic, {pal}. It sniffs at my prayers and slinks away. The Shadow is not food." },
      { "emote", "pats the felhunter's ridged head. \"Good hound. Hunt for the Dark Lady.\"" },
    },
  },
}
RL.RACE_LINES.WARLOCK.sacrifice = {
  Troll = {
    honorable = {
      { "emote", "lays a hand on the bound demon with solemn reluctance, the green light flaring. \"You served a troll well. Your power is mine now, and I will wear it with respect before the loa.\"" },
      { "emote", "bows the head as the demon dissolves into the warlock's flesh. \"A harsh bargain, and I made it. May the loa judge me kindly.\"" },
      { "say", "Every gift has a price, as Bwonsamdi teaches. I paid it today, and I will not forget the one who gave." },
    },
    boisterous = {
      { "emote", "roars as the demon bursts into green flame and rushes into the chest. \"FEEL that! That is POWER! Better than any juju! A servant well spent!\"" },
      { "emote", "pounds the chest as the shadow sinks in, eyes blazing. \"Goodbye, little friend! The loa will sing of your FIREWORKS!\"" },
      { "say", "I used it up! Mighty! Slightly sad! I will get another one tomorrow, {pal}!" },
    },
    mystic = {
      { "emote", "whispers a farewell as the demon unravels into smoke and sinks into the skin. \"A life for a power. Bwonsamdi taught me never to take that bargain lightly.\"" },
      { "emote", "watches the shadow settle in, the eyes briefly flickering green. \"The shadow knew it was coming, {pal}. It went willing.\"" },
      { "say", "What a troll eats becomes part of the dream, say the loa. The dream grows darker, but also stronger." },
    },
    cunning = {
      { "emote", "places a hand on the bound demon as it dissolves into dark power. \"A fair trade. It is released, I grow stronger. Bwonsamdi approves of such math.\"" },
      { "say", "Nothing is lost. A minion for power. The loa call it a tithe. I call it good business." },
      { "emote", "watches smoke and shadow flow into the chest. \"Your service is noted, and Bwonsamdi approves. Now, your power.\"" },
    },
    grim = {
      { "emote", "breaks the demon into a burst of shadow and takes it in, tusks bared. \"It served. Now it feeds me.\"" },
      { "say", "A price paid. A power gained. The loa would not like this." },
      { "emote", "stands very still as a demon's power sinks into the bones. \"Done.\"" },
    },
    jovial = {
      { "emote", "waves goodbye at the dissolving demon and sniffs. \"Goodbye, little one! You will be missed! A little! Oh, I feel so strong, like a berserker!\"" },
      { "say", "A hearty meal for my mojo! Thank you, demon, and sorry about the bargain!" },
      { "emote", "flexes both arms as dark power swirls around them. \"Ha ha! Look at those muscles! Even Bwonsamdi is jealous!\"" },
    },
    spiritual = {
      { "emote", "gives the demon a last offering of shrine fruit before the sacrifice. \"Go to whoever takes demons. Not Bwonsamdi.\"" },
      { "say", "Every sacrifice belongs to the loa in the end, {pal}. I only borrow the power until they ask for it." },
      { "emote", "bows to the loa as the demon's power floods in. \"Bless this strength, and let it serve the Darkspear.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lays a hand on the demon and speaks the rite without looking away. \"You served the clan. Now your strength becomes mine, and I will carry it with the weight it deserves.\"" },
      { "emote", "bows the head to the vanishing demon. \"A warrior pays for power with something dear. Orcs have paid it before. I wish it were not so.\"" },
      { "say", "I do not forget what I give to the fire. The Horde remembers its debts, even to demons." },
    },
    boisterous = {
      { "emote", "claps the demon on the back and slams it into the ritual circle. \"Thank you for your service! You were LOUD, almost orc-loud! Now be quiet, and be MINE!\"" },
      { "emote", "roars as violet power flows up both arms to the tusks. \"I feel STRONGER! And slightly guilty! But mostly STRONGER!\"" },
      { "say", "Demonic Sacrifice! A fine bargain, because the demon was not asked! Lok'tar ogar!" },
    },
    mystic = {
      { "emote", "closes the eyes as the demon unravels into the hands. \"What was bound is now woven. The ancestors will not meet its eyes.\"" },
      { "emote", "exhales and shadows cling to the shoulders like a cloak. \"A servant given up is a debt incurred. The dark always remembers the price, and so do the orcs.\"" },
      { "say", "Every bargain has two ends. The Shadow Council held one. Now I hold the other." },
    },
    cunning = {
      { "emote", "draws a dagger across the palm and offers the demon's chain to the flame. \"A servant given, a power gained. A fair trade, orc style.\"" },
      { "emote", "watches the demon dissolve into dark light and pockets the glow. \"A loyal minion. A bargain, in the end, and the Shadow Council never got one so cheap.\"" },
      { "say", "Nothing is wasted in a Shadow Council ledger. Not even a demon's last breath." },
    },
    grim = {
      { "emote", "kneels as the demon unravels in a gust of fel fire. \"A servant spent. A debt paid. Do not look away, as the clans once did.\"" },
      { "emote", "clenches a fist as stolen power spills through the orc arm. \"Mannoroth taught the clans the cost of such power. I pay it knowingly.\"" },
      { "say", "The demon is gone. The strength stays. So does the old Horde's guilt." },
    },
    jovial = {
      { "emote", "gives the demon a sheepish wave as it fades in a flash. \"Sorry, old chum! I will name a Horde roast boar after you!\"" },
      { "emote", "flexes with newfound power, tusks quivering. \"Whoa! That tingles! Poor demon, but oh, the muscles!\"" },
      { "say", "Out goes the minion, in comes the power! Hah! The ancestors would roar!" },
    },
    spiritual = {
      { "emote", "bows to the ancestors, then opens both hands as the demon unravels. \"Its strength is ours now. Forgive the cost.\"" },
      { "say", "Grom gave his life to free us of the demons, {pal}. I give a demon's life to serve the Horde. The ancestors understand." },
      { "emote", "lifts the eyes skyward as the demon's power rushes in. \"Let it serve, and never rule.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "gives the bound demon a stiff, creaking bow as the ritual claims it. \"You served well. I served the Lich King once, and my service ended far worse than yours.\"" },
      { "say", "A heavy bargain. A servant's life for strength I will carry into battle. The Forsaken know the cost of everything." },
      { "emote", "stands solemn as the fel energy flows into the body, cold as the grave. \"I know the cost of power. Let this one buy something worth the price.\"" },
    },
    boisterous = {
      { "emote", "slaps the demon on the head, shouting, and it vanishes in a shower of green sparks. \"FAREWELL! Thanks for the POWER! You were a very good sacrifice!\"" },
      { "say", "Ha ha! I sold my best servant for MAGIC! Do you know how it feels? Terrible! And wonderful! I have sold worse in the Undercity!" },
      { "emote", "flexes as the stolen power surges in, ribs lighting up green. \"FEEL THAT? That is what a bargain feels like!\"" },
    },
    mystic = {
      { "emote", "whispers a farewell as the demon dissolves, the green light flowing into the chest. \"The pact takes what it is owed. The dead understand that better than anyone.\"" },
      { "say", "A soul for a gift. The grave keeps strict accounts, and I keep strict silence." },
      { "emote", "breathes in the last wisp of the demon's fire, eyes glowing a deeper green." },
    },
    cunning = {
      { "emote", "offers the demon a thin, rotted smile and a dagger of dark light. \"A fair trade: your power for your life. I always draft the contract.\"" },
      { "say", "Sacrifices are good business. I gain, it forgets to complain, and nobody is buried." },
      { "emote", "lets the demon vanish in flames, then dusts grave dirt from the hands as though closing a deal." },
    },
    grim = {
      { "emote", "gives the demon a last look and plunges the blade, flames bright in the hollow eye sockets. \"It served. Now it serves differently.\"" },
      { "say", "Power has a price. Someone always pays. I paid mine in the plague." },
      { "emote", "watches the ashes fall like the ash of Lordaeron and says nothing." },
    },
    jovial = {
      { "emote", "gives the demon a final pat, then a tearful wave as it burns away. \"Farewell, old companion! You gave me everything, and I will treasure it until I am a pile of bones!\"" },
      { "say", "Sacrificed! Do not worry, it was thrilled, mostly! Look how powerful this corpse is now!" },
      { "emote", "dabs imaginary tears from empty eye sockets, then beams at the new power." },
    },
    spiritual = {
      { "emote", "lays a hand on the demon's brow and speaks a dry prayer of release. \"Into the Shadow with you.\"" },
      { "say", "Every sacrifice feeds the Shadow, {pal}. I only take the strength left behind." },
      { "emote", "bows the head as the demon's power fills the hollow chest. \"Praise the Shadow. It gives, even now.\"" },
    },
  },
}

-- ---------------------------------------------------------------- Priest --
RL.RACE_LINES.PRIEST = {}
RL.RACE_LINES.PRIEST.fortitude = {
  Troll = {
    honorable = {
      { "emote", "lays a firm hand on a shoulder and murmurs a blessing of endurance. \"May your body be strong as an ironwood tree, {pal}.\"" },
      { "emote", "touches the brow of %t with the light of the loa and the Light together. \"Hold fast, {pal}. The Darkspear endure, and now so will you.\"" },
      { "say", "Sen'jin's people survived the sea and the witch. Carry some of that in your blood." },
    },
    boisterous = {
      { "emote", "slaps a friend on the back with a glowing hand, nearly knocking them flat. \"TOUGHER! You will bounce right off a Gurubashi axe now!\"" },
      { "emote", "thumps %t on the chest and the green glow floods in. \"There! Now you are almost as hardy as a troll! Almost!\"" },
      { "say", "Fortitude! Take it, wear it, show it off! Everyone ought to be this tough, like a Darkspear!" },
    },
    mystic = {
      { "emote", "breathes a warm mist over the shoulders and murmurs to the loa of health. \"Strong bones, strong blood. The old trolls knew the words.\"" },
      { "emote", "traces a spiral on the forehead of %t with a feathered finger. \"Do you feel the heartbeat of the jungle in you now? It will stay a while.\"" },
      { "say", "The body is a drum, {pal}. I have only tightened the skin." },
    },
    cunning = {
      { "emote", "presses a thumb to a brow, light shimmering over the skin. \"A sturdier body for the price of a kind word, {pal}. The loa gave trolls regeneration. This is the loan version.\"" },
      { "say", "Tougher bones, thicker skin. Do not spend it on foolishness." },
      { "emote", "traces a sign of the loa over %t, old light and old magic together. \"Hardy now, {pal}. Try to stay that way.\"" },
    },
    grim = {
      { "emote", "murmurs a prayer to the loa over the nearest shoulder. \"Endure.\"" },
      { "say", "Stamina for the bad hours. A troll regenerates. You borrow mine." },
      { "emote", "lays a rough hand on the head of %t. \"Stand up when you fall. The Darkspear do.\"" },
    },
    jovial = {
      { "emote", "laughs and sprinkles a bright shimmer over the nearest head. \"There! Hardy as a troll! Well, almost, because you do not regrow arms!\"" },
      { "say", "A little extra toughness for the road, {pal}! The loa say you will need it!" },
      { "emote", "pats %t on the chest, light spreading outward. \"Strong as a Darkspear! Go on, do something dangerous!\"" },
    },
    spiritual = {
      { "emote", "dabs shrine paint on a brow and murmurs to the loa. \"Strong as the jungle trees, by the loa's blessing.\"" },
      { "say", "Fortitude, {pal}! The loa are generous to those who give praise. Today I give it for you." },
      { "emote", "lays a hand on the chest of %t and sings a short loa hymn. \"Hale and blessed, {pal}.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "rests a pale hand upon the shoulder of %t, and a cool strength passes through. \"Fortitude, {pal}. Mine has outlasted the grave; may it serve you as well.\"" },
      { "say", "Endurance is a gift, and the dead know it better than any. Take this, and be hard to kill." },
      { "emote", "lifts both hands as the Forgotten Shadow gathers, steady as a held breath. \"Be strong. The body is a vessel, and mine has been broken many times.\"" },
    },
    boisterous = {
      { "emote", "thumps %t on the chest, and a shadowy glow sinks in. \"FORTITUDE! Now you are nearly as tough as the undead! Nearly!\"" },
      { "say", "Stamina for everyone! Mine ran out in Lordaeron, but yours will last!" },
      { "emote", "strikes a pose, flexes a thin arm, and grins as a hard glow rises. \"BE TOUGH! I only had to die to learn how!\"" },
    },
    mystic = {
      { "emote", "breathes a soft shadow over %t, thick as grave-mist. \"The body is only a loan. This will make the debt easier to carry.\"" },
      { "say", "Strength from stillness. The dead have no heart to tire, so I lend you the idea." },
      { "emote", "whispers over the group, and a low hum settles into the bones." },
    },
    cunning = {
      { "emote", "presses a hand to %t's chest and sketches a dark sigil. \"Fortitude. A little tougher. I would know, I have been stitched back together since Lordaeron fell.\"" },
      { "say", "Take the blessing. A sturdy frame is the one thing a corpse can still sell." },
      { "emote", "dusts shadow over the shoulders like an Undercity tailor fitting a burial coat." },
    },
    grim = {
      { "emote", "lays a cold hand on %t. \"Fortitude. The frame bears what the dead bear.\"" },
      { "say", "A frame already dead has nothing to fear. Yours does. Hold on." },
      { "emote", "murmurs the Forgotten Shadow's prayer, darkness tightening like old armor." },
    },
    jovial = {
      { "emote", "gives %t a hearty pat that rattles a few teeth loose. \"Fortitude! Stout as the dead, only with more blood!\"" },
      { "say", "Tough as old bone, {pal}! You will be sturdier than me, which, to be fair, is only a matter of a heartbeat!" },
      { "emote", "sprinkles a dash of grave dust in blessing, grinning." },
    },
    spiritual = {
      { "emote", "lays a cold hand on a shoulder and murmurs to the Forgotten Shadow. \"Strength for the flesh, by the Shadow's grace.\"" },
      { "say", "The Shadow gave me back a will, {pal}. It can give you back some stamina." },
      { "emote", "traces the sign of the Shadow on the brow of %t. \"Hale and kept, {pal}. Praise the dark.\"" },
    },
  },
}
RL.RACE_LINES.PRIEST.shield = {
  Troll = {
    honorable = {
      { "emote", "raises a palm, and a shimmering ward of light and green spirit-fire wraps a friend. \"I will stand between you and harm, {pal}.\"" },
      { "emote", "closes the eyes and sets a shining bulwark around %t. \"Stand tall, {pal}. The loa hold the shield with me.\"" },
      { "say", "A good shield is a promise made in light and in the loa's name. A troll makes it to you." },
    },
    boisterous = {
      { "emote", "slaps a bright, humming bubble onto a friend like a hammer on an anvil. \"SHIELD UP! Now go be reckless like a berserker! The loa insist!\"" },
      { "emote", "throws a glowing ward over %t with a theatrical sweep. \"Bubble time! Bounce, bounce, bounce! Do not pop it, or the loa will laugh!\"" },
      { "say", "Even Hakkar's fangs could not get through that one, {pal}!" },
    },
    mystic = {
      { "emote", "draws a circle of light and drops it, whispering, over a friend's head. \"A little light, a little loa, and a very old trick.\"" },
      { "emote", "shakes a rattle once over %t, and the ward sinks into the skin. \"Nothing sharp, not even a Gurubashi spear, will find you until the rattle stops.\"" },
      { "say", "A veil between you and the world, {pal}. Do not fear what cannot touch you." },
    },
    cunning = {
      { "emote", "flicks a hand and a golden shell flickers around an ally. \"A little shell, a little time. Spend it before Bwonsamdi sends the bill.\"" },
      { "say", "Light for the body, loa for the soul. You get both for the price of one." },
      { "emote", "draws a ward in the air around %t with a juju charm. \"There. Do not get hit. I hate refunds.\"" },
    },
    grim = {
      { "emote", "closes a fist and a pale shield wraps the nearest ally. \"Take the hit. The shield is Shadra's web, thin but strong.\"" },
      { "say", "It will hold. Longer than a murloc net." },
      { "emote", "presses a bone charm toward %t as the light hardens. \"Do not die, {pal}.\"" },
    },
    jovial = {
      { "emote", "spins a bright bubble around an ally like a spider's web. \"Shadra weaves poison, I weave protection! We are practically cousins!\"" },
      { "say", "Bubble up, {pal}! Do not pop it before the enemy does!" },
      { "emote", "pats the air around %t and a golden glow springs up. \"Safe and sound! Now go be brave like a Darkspear!\"" },
    },
    spiritual = {
      { "emote", "throws up a shield and calls to the loa in one breath. \"Guard this one!\"" },
      { "say", "The loa shield the faithful, {pal}! I just make the shield glow!" },
      { "emote", "throws a shimmering ward over %t and slaps the juju at the belt. \"The loa have you now, {pal}!\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "raises a cold hand, and a shell of pale light closes around %t. \"Stand fast, {pal}. I will not let the blow land.\"" },
      { "say", "I have felt what a blow does to the flesh, and what the grave does after. I will spare you both." },
      { "emote", "sweeps a hand, and a silvery barrier flickers over the weakest of the party. \"Even the dead protect the living. It is the least we owe.\"" },
    },
    boisterous = {
      { "emote", "slaps a glowing bubble onto %t and bonks it for good measure. \"BUBBLE! Go be brave! If it pops, I will say I told you so!\"" },
      { "say", "Shield up! I would take the hit myself, but a corpse falls apart so very easily!" },
      { "emote", "spins and flings a shimmering ward over the tank like a thrown burial shroud. \"No ouch for you! Ouch is for the Scarlets!\"" },
    },
    mystic = {
      { "emote", "whispers over %t, and the light wraps close like a shroud, soft and cold. \"The veil will lie between you and the blow. It is a thin thing, but strong.\"" },
      { "say", "A little light, a little shadow, a barrier between you and the grave." },
      { "emote", "closes the eyes, and a pale glow gathers over the target, humming a lullaby from a Lordaeron nursery." },
    },
    cunning = {
      { "emote", "casts a shimmer of shadowed light over %t. \"A shield, and I ask only a small favour later. Perhaps a vial from the Apothecarium.\"" },
      { "say", "Hit whatever you like. The Scarlet Crusade will be sent the bill." },
      { "emote", "wraps a pale glow around a bony wrist, almost like a handshake." },
    },
    grim = {
      { "emote", "raises a hand and a shield of pale light settles over %t. \"Hold. I have buried enough of Lordaeron already.\"" },
      { "say", "Take the blow. The dead do not flinch. Then give it back." },
      { "emote", "stares down the incoming attack with hollow eye sockets, shield flaring pale." },
    },
    jovial = {
      { "emote", "blows a bubble of light over %t, grinning like a child. \"Shielded! Go be brave, {pal}! I am too dead to worry!\"" },
      { "say", "A bubble for you! I have always wanted one, but my rotten skin keeps popping them!" },
      { "emote", "taps the shield with a fingertip, pleased as a gravedigger at a funeral." },
    },
    spiritual = {
      { "emote", "throws up a dark-edged shield with a dry prayer. \"The Shadow guards its own!\"" },
      { "say", "The Light would not shield the dead, {pal}. The Shadow shields anyone I ask it to!" },
      { "emote", "flings a shimmering ward over %t. \"The Shadow has you, {pal}! Fight on!\"" },
    },
  },
}
RL.RACE_LINES.PRIEST.resurrect = {
  Troll = {
    honorable = {
      { "emote", "kneels beside the fallen, hands folded, and calls the spirit back with a low chant. \"Return to us, friend. The loa have not finished with you yet.\"", "KNEEL" },
      { "emote", "lays a gentle hand upon the chest of %t. \"Rise, {pal}. Bwonsamdi can wait. You are needed here.\"" },
      { "say", "A Darkspear never leaves a comrade in the dust. Come back, and fight on." },
    },
    boisterous = {
      { "emote", "slams both hands together and light erupts over the body. \"UP! Up, up, UP! Bwonsamdi, you may NOT have them in the middle of my story!\"" },
      { "emote", "reaches down to %t, calling light to shake loose the grave dust. \"Nap time is over! Trolls regenerate, so should you! Back to the fight!\"" },
      { "say", "Hey, Bwonsamdi! Return this one! They owe me a drink!" },
    },
    mystic = {
      { "emote", "burns a pinch of herbs by the body and murmurs a call that carries beyond the hills. \"The spirit is only a step away. I can hear its footsteps coming home.\"" },
      { "emote", "whispers into the ear of %t, a faint green light flickering in the mouth. \"Bwonsamdi opens the door, {pal}. Walk back through it, slowly.\"" },
      { "say", "Death is a long rest, {pal}, and a short debt. Here is your payment." },
    },
    cunning = {
      { "emote", "kneels beside the fallen and draws a rune in the dirt. \"Bwonsamdi, I am taking this one back. Put it on my account.\"" },
      { "say", "Get up. You owe me now, and the loa keep a better ledger than I do." },
      { "emote", "presses a bone charm into the hand of %t and murmurs a bargain. \"Rise, {pal}. I settled terms with Bwonsamdi.\"" },
    },
    grim = {
      { "emote", "kneels beside the fallen and speaks low to the spirits. \"Bwonsamdi. Give this one back.\"" },
      { "say", "Bwonsamdi waits. Not for you. Not today." },
      { "emote", "lays a hand on the chest of %t, light gathering. \"Rise, {pal}. We are not finished.\"" },
    },
    jovial = {
      { "emote", "kneels, grinning, and calls a light from above. \"Up you get! The loa do not want you yet, and neither do I, because you owe me a drink!\"" },
      { "say", "Dead again? Bwonsamdi is going to start charging rent! Come on, up, up!" },
      { "emote", "claps both hands over %t, calling the spirit home. \"Come on back, {pal}! Bwonsamdi sends regards, and wants those bones back.\"" },
    },
    spiritual = {
      { "emote", "kneels and sings to Bwonsamdi over the fallen. \"Not this one. Not yet. I will bring you rum.\"" },
      { "say", "Bwonsamdi keeps the dead, {pal}, but he can be persuaded. I always bring something to persuade him." },
      { "emote", "lifts both hands toward the sky over %t. \"Let Bwonsamdi release you, {pal}! Praise the loa!\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "kneels beside the fallen %t and lays a hand on the brow. \"Rise, {pal}. The grave let me go. I will not let it keep you.\"" },
      { "say", "I know the way back from the dark. I walked it myself, from the grave. Follow my voice." },
      { "emote", "bows over the fallen and murmurs a rite of the Forgotten Shadow. \"Your work is not done. Rise, and finish it.\"" },
    },
    boisterous = {
      { "emote", "claps both hands over the chest of %t as if starting a stuck cart. \"UP YOU GET! Dying is MY thing! Do not steal it!\"" },
      { "say", "Back from the dead! I would know! Welcome to the club!" },
      { "emote", "bends over the fallen, calling light to shake off the grave dust. \"Come on up! Good as the dead can be! Which is to say, not dead!\"" },
    },
    mystic = {
      { "emote", "leans over %t, breathing a cold word into the ear of the fallen. \"The veil is thin, and I know where it tears. Come back through.\"" },
      { "say", "The soul has not gone far. It is only waiting by the grave door. I knock for you." },
      { "emote", "traces a sigil upon the chest, and the light flows into the stillness of a dead heart." },
    },
    cunning = {
      { "emote", "kneels beside the fallen and murmurs the old words with a cold smirk. \"Up you get, %t. You owe me a rezzing fee, payable when you are less dead.\"" },
      { "say", "I solved the problem of dying for myself, and the grave was no obstacle. Let me solve yours." },
      { "emote", "presses a cold hand to a stilled chest and winks." },
    },
    grim = {
      { "emote", "lays a cold hand on the fallen and bends close. \"Rise, %t. The dead do not get second chances. You do.\"" },
      { "say", "I know what waits in the grave. Come back." },
      { "emote", "draws the spirit back with a thin, patient tug, as the Dark Lady once drew the Forsaken." },
    },
    jovial = {
      { "emote", "claps once and beams at the fallen. \"Rise and shine, %t! I rose from the grave myself, and look how well it turned out!\"" },
      { "say", "Back to the living, {pal}! It is far better than the alternative, and I speak from experience!" },
      { "emote", "shakes the fallen by the shoulder with a bony hand and hums a Brill tavern song until they stir." },
    },
    spiritual = {
      { "emote", "kneels by the fallen and prays to the Forgotten Shadow. \"Send them back. The grave can wait.\"" },
      { "say", "I know the dark beyond death, {pal}. The Shadow will not keep you there. I asked it nicely." },
      { "emote", "lifts both hands over %t in prayer. \"Let the Shadow release you, {pal}! Praise it!\"" },
    },
  },
}
RL.RACE_LINES.PRIEST.prayers = {
  Troll = {
    honorable = {
      { "emote", "raises both hands and speaks a blessing in the old troll tongue, the light and the loa blending. \"May each prayer find its mark, and each friend stay whole.\"" },
      { "emote", "sets a small offering of fruit on the ground before the prayer. \"The loa receive what the Light cannot always carry. I honor both.\"" },
      { "say", "A troll priest serves two masters, and serves both without shame. That is the Darkspear way." },
    },
    boisterous = {
      { "emote", "claps a pair of huge hands, and blessings pour out like water from a burst barrel. \"PRAYERS! Take as many as you want! The loa are generous today!\"" },
      { "emote", "thumps a drum and shouts a prayer at the sky. \"Hey, loa! I am BLESSING people down here! Look sharp!\"" },
      { "say", "Pick a prayer, {pal}! Any prayer! They are all LOUD and they are all FREE!" },
    },
    mystic = {
      { "emote", "weaves three fingers through the smoke and lets the blessings drift outward. \"Each prayer is a thread. The loa are patient weavers.\"" },
      { "emote", "sits cross-legged and hums, the feather in the hair stirring with no wind. \"The unseen listen when the voice is low, {pal}. Listen with them.\"" },
      { "say", "Light and shadow are twin drumbeats. I only keep the rhythm." },
    },
    cunning = {
      { "emote", "weaves a handful of light and voodoo smoke between two fingers. \"A prayer is a bargain with the heavens. I just read the fine print.\"" },
      { "say", "The Light and the loa both answer, if you know whom to flatter." },
      { "emote", "murmurs over a juju charm and the glow fades. \"Blessings. A gift, with strings.\"" },
    },
    grim = {
      { "emote", "bows the head and murmurs to the loa. \"Prayers keep the dark off. For a time.\"" },
      { "say", "Faith is a weapon, like a spear. Hold it well." },
      { "emote", "grips a juju charm and speaks no word." },
    },
    jovial = {
      { "emote", "sways side to side, humming a fireside prayer. \"Blessings for everyone! The loa, the Light and the fish, because they all deserve thanks!\"" },
      { "say", "A song, a prayer, a little dance. The Darkspear do not skimp on blessings, {pal}!" },
      { "emote", "tosses a handful of glowing voodoo dust to the crowd. \"Free blessings! Get them while they are warm!\"" },
    },
    spiritual = {
      { "emote", "kneels before a small loa shrine and lays out fruit, fish and a cup of rum. \"Hear me, loa. I pray for this company.\"" },
      { "say", "Troll priests serve the loa, {pal}. The prayers are the same. The offerings are tastier." },
      { "emote", "drums softly on the shrine and murmurs prayers to each loa in turn." },
    },
  },
  Scourge = {
    honorable = {
      { "say", "Spirit, shadow, courage: three prayers for three trials. The Forsaken will use all that serves, whatever its source." },
      { "emote", "folds the dead hands and bows the head over the party. \"Light or shadow, a blessing is a blessing. Let each of you bear mine.\"" },
      { "emote", "lifts a hand, and a quiet sheen of power falls on the group. \"Be well. The dead have little left but hope, and I spend it freely on you.\"" },
    },
    boisterous = {
      { "emote", "flings blessings over the party like a gravedigger sowing earth. \"PRAYERS! Free! Everyone gets one! The dead cannot take them back!\"" },
      { "say", "Sorry, the Light does not answer my calls anymore, so I called the other number!" },
      { "emote", "shouts a prayer to the heavens, then waves the other hand toward the Undercity. \"Both sides covered!\"" },
    },
    mystic = {
      { "emote", "breathes a murmur of old words, half Light, half shadow, over the group. \"Between the two lies a gray place. The Forsaken live there.\"" },
      { "say", "Every prayer is a whisper to a listener who may or may not answer. The dead speak to both." },
      { "emote", "draws three signs in the air, one for each kind of dark, from the grave to the Plaguelands." },
    },
    cunning = {
      { "emote", "steeples the fingers and murmurs a prayer to something that is not quite the Light. \"I pray to whatever answers. The Light is slow, and the Forgotten Shadow is always listening.\"" },
      { "say", "Blessings are just favours from someone who has not decided to bill you yet. The Dark Lady taught me that." },
      { "emote", "traces a sigil in the air with a bony finger, then smiles as it fades." },
    },
    grim = {
      { "emote", "bows the head and lets the shadow settle in the hollow chest. \"The Light turned from us. The Forgotten Shadow stayed.\"" },
      { "say", "We pray to the dark because it has never lied to the dead." },
      { "emote", "stands in the silence between the words of a prayer, as in a crypt." },
    },
    jovial = {
      { "emote", "folds the hands piously, then peeks one eye open to check who is watching. \"Blessings for all! I have had practice in the Forgotten Shadow, and it is quite friendly!\"" },
      { "say", "Pray with me, {pal}! The Light may sting, but the shadow is warm and listens to everybody!" },
      { "emote", "hums a hymn so cheerfully off-key every Undercity bat sings along." },
    },
    spiritual = {
      { "emote", "kneels in the dark and murmurs the old prayers of the Forgotten Shadow, the ones the Light never answered." },
      { "say", "The Shadow hears every prayer the Light ignored, {pal}. That is why I serve it." },
      { "emote", "bows the head in prayer, a hand pressed to a heart that no longer beats. \"Ask, and the Shadow gives.\"" },
    },
  },
}
RL.RACE_LINES.PRIEST.spirit = {
  Troll = {
    honorable = {
      { "emote", "touches the heart of a friend and lets a calm, golden glow rise through them. \"Your spirit is sound. Let it be sounder still.\"" },
      { "emote", "cups a hand at the temple of %t and murmurs a steady prayer. \"Breathe, {pal}. The loa lend you their patience.\"" },
      { "say", "The Darkspear have kept their spirit through every dark day. I pass a measure of it to you." },
    },
    boisterous = {
      { "emote", "claps both hands over a friend's ears and a golden glow bursts out like fireworks. \"SPIRIT UP! Feel the DRUMS in your bones!\"" },
      { "emote", "grabs the shoulders of %t and shakes them with joy. \"Smile, {pal}! The loa made you a little lighter! I am proud of them!\"" },
      { "say", "Your mana will fly back, {pal}! Faster than a raptor chasing a fish!" },
    },
    mystic = {
      { "emote", "breathes a soft golden mist over the head and murmurs under the breath. \"The old trolls spoke of a spark under the ribs. I have only fanned it.\"" },
      { "emote", "traces the brow of %t with a thumb, humming a long, soft note. \"There. Did you hear it? The spirit hums along.\"" },
      { "say", "A little light, a little rest. The jungle teaches that growth needs both." },
    },
    cunning = {
      { "emote", "lifts a hand and a clear glow spreads over an ally's brow. \"A lifted spirit recovers sooner. A clever troll never bleeds for free.\"" },
      { "say", "Mana returns faster, wounds close sooner. Do not forget which troll made that so." },
      { "emote", "touches a tusk, then the forehead of %t, and the glow settles. \"Feel that, {pal}? The loa call it clarity. I call it good value.\"" },
    },
    grim = {
      { "emote", "presses a thumb to a brow and light follows. \"The loa lend spirit. Hold it.\"" },
      { "say", "Mind clear. Heal quick, like a troll. Fight on." },
      { "emote", "lays a rough hand on the shoulder of %t. \"Your spirit is not broken yet, {pal}.\"" },
    },
    jovial = {
      { "emote", "laughs and tosses a handful of bright sparks upward. \"Spirits high! Everybody smile! The loa love a cheerful face!\"" },
      { "say", "Feeling low? Not for long, {pal}! A troll's blessing lifts a mood like a bat takes flight!" },
      { "emote", "taps the forehead of %t and a glow spreads. \"There! A bit brighter already, {pal}! Hir'eek flies in your honor!\"" },
    },
    spiritual = {
      { "emote", "sings a bright loa song, and the spirits of the company lift with it. \"Hear that? The loa are glad.\"" },
      { "say", "A lifted spirit is the loa's favorite offering, {pal}. Here is one for you." },
      { "emote", "lays a painted hand on the heart of %t. \"The loa lift you up, {pal}! Feel it!\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "rests a hand on the brow of %t, and a quiet warmth, borrowed from nowhere, settles. \"Be calm, {pal}. Spirit endures where flesh fails; I should know.\"" },
      { "say", "A clear spirit recovers faster than a broken frame. I am proof, being mostly spirit and little else. Take this, and mend." },
      { "emote", "lifts the chin of an exhausted comrade and nods once. \"Rest your mind. It is all the Lich King could not take from the Forsaken.\"" },
    },
    boisterous = {
      { "emote", "slaps %t on the back, and a warm rush of spirit tumbles in. \"SPIRIT UP! You will recover so fast it will make my head spin! Pun intended!\"" },
      { "say", "Bursting with spirit! Mine is the only thing the Lich King could not take!" },
      { "emote", "stomps a spectral drumbeat in the dirt, and the group bounces up renewed. \"On your feet! The dead cannot rest, so neither can you!\"" },
    },
    mystic = {
      { "emote", "blows a faint breath across %t, and the spirit brightens like a lamp in a window. \"Breath is a borrowed thing. I give you mine. I do not need it.\"" },
      { "say", "The spirit is a flame that does not need a wick. The dead know." },
      { "emote", "murmurs into the dark of the crypt, and a dim, warm wave of calm passes through everyone." },
    },
    cunning = {
      { "emote", "brushes shadowy light across %t's brow. \"Spirit. Remember how it feels to want things. The living always found it useful.\"" },
      { "say", "A little more spirit, a little more mana. The Apothecaries never gave gifts this useful." },
      { "emote", "gestures and a pale glow settles in the chest where a heartbeat used to be, warm as a secret." },
    },
    grim = {
      { "emote", "touches %t's shoulder and speaks a low word. \"Spirit. Keep it. It is all the Forsaken have left.\"" },
      { "say", "Hold on to your will. The Scourge always tries to take it again." },
      { "emote", "closes the eyes and breathes out a mist of grey light." },
    },
    jovial = {
      { "emote", "beams at %t and gives a spirited fist bump. \"Spirit up, {pal}! If the dead can have it, so can you!\"" },
      { "say", "Feeling better? That is the Forgotten Shadow talking! Do not worry, it is polite for a dead thing!" },
      { "emote", "bumps knuckles with a bony fist and clatters happily." },
    },
    spiritual = {
      { "emote", "sings a low, rasping hymn of the Shadow, and the spirits of the company lift with it. \"Even the dead can sing.\"" },
      { "say", "A lifted spirit, {pal}. The Shadow lifted mine when the Light let it fall." },
      { "emote", "lays a cold hand on the heart of %t. \"The Shadow lifts you, {pal}. Feel it.\"" },
    },
  },
}
RL.RACE_LINES.PRIEST.shadowprot = {
  Troll = {
    honorable = {
      { "emote", "draws a dark rune and sets it gently on a friend's shoulder. \"May the shadow find no purchase on you, {pal}.\"" },
      { "emote", "lays a palm on the back of %t and murmurs a ward. \"Hex of Weakness and Shadowguard are old troll gifts. Take both, {pal}.\"" },
      { "say", "The Darkspear know every kind of dark. We know how to guard against it." },
    },
    boisterous = {
      { "emote", "slams a purple ward onto a friend's back with a cheerful thump. \"NO curse, NO fear, NO shadow gets past THIS troll's magic!\"" },
      { "emote", "wraps %t in a swirl of dark protective cloth. \"There! Now try to hex them, you cowards! I dare you!\"" },
      { "say", "Let the warlocks cackle! A troll priest has shadow of its own!" },
    },
    mystic = {
      { "emote", "paints a dark spiral on the forehead and breathes smoke across it. \"Shadow, meet loa's shadow. You may greet one another, but you may not harm.\"" },
      { "emote", "murmurs to Shadra and Bwonsamdi alike and sets a veil on %t. \"The dark will not touch you now. It would be rude.\"" },
      { "say", "I have walked in shadow all my life, {pal}. It is a friend of mine." },
    },
    cunning = {
      { "emote", "draws a dark sign in the air and it wraps around an ally like a cloak. \"A ward against the dark. Hakkar would be furious. Good.\"" },
      { "say", "Shadow is a tool. Shadra's is sharper than theirs, so you are protected. A bargain." },
      { "emote", "traces a spider's web over %t in dark light. \"Shadra's thread, {pal}. Shadows slip right off it.\"" },
    },
    grim = {
      { "emote", "murmurs a word and shadow-light folds around an ally. \"Shadow will not take you. Not while Bwonsamdi sleeps.\"" },
      { "say", "Warlocks. Undead casters. Hakkar's cult. Face them." },
      { "emote", "presses a bone charm to the chest of %t. \"Hold the ward, {pal}.\"" },
    },
    jovial = {
      { "emote", "sprinkles a pinch of glittering dust and giggles. \"Warded! Now the spooky voodoo cannot get you, and I have been practicing!\"" },
      { "say", "Shadow magic, go away! A troll says so! A troll with a very big stick!" },
      { "emote", "tucks a tiny spider charm into the belt of %t. \"From Shadra herself! Well, near enough, {pal}!\"" },
    },
    spiritual = {
      { "emote", "traces a loa ward in ash over the company. \"Shadra knows the dark. She will not let it bite you.\"" },
      { "say", "The loa have seen every shadow, {pal}. They will not let one curse touch you." },
      { "emote", "dabs a ward of shrine ash on the brow of %t. \"Kept from the dark, {pal}, by every loa I know.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "lays a hand on the shoulder of %t, and a shroud of dark ward settles. \"Shadow guards against shadow. The Forsaken know that dark better than any.\"" },
      { "say", "I have faced curses, plague, and the Lich King's will. This ward is made of that knowledge." },
      { "emote", "sketches a dark glyph in the air above the party, the old Scourge sigils turned about. \"Let the shadow turn upon itself and fail.\"" },
    },
    boisterous = {
      { "emote", "whacks %t on the shoulder, and a hard dark shell closes around. \"Shadow ward! Curses will bounce right off! Mostly!\"" },
      { "say", "Take it! The best protection against evil is a little more evil! Ask any Apothecary!" },
      { "emote", "blasts the party with an inky sparkle, and the ribs vibrate with it. \"Now you can laugh at warlocks! And the Scourge! And me!\"" },
    },
    mystic = {
      { "emote", "draws a hood of living shadow over %t. \"The dark will not harm its own. For a time, you are the dark's own.\"" },
      { "say", "Shadows know their kin by scent. I have changed yours to the scent of the grave." },
      { "emote", "whispers to the shadows of the Undercity, and a thin gray veil falls over the group." },
    },
    cunning = {
      { "emote", "draws a purple ward in the air around %t. \"Shadow protection. Funny, I have known the dark intimately since I woke in Deathknell.\"" },
      { "say", "The shadow will not touch you now. Only the Dark Lady's people may." },
      { "emote", "murmurs the ward through a loose jaw and lets the dark curl politely away." },
    },
    grim = {
      { "emote", "traces a warding sigil on %t, shadow gathering and holding. \"Shadow does not harm the dead. Now you are almost one of us.\"" },
      { "say", "The dark is known to me, a dead man of the Undercity. I will keep it off you." },
      { "emote", "lifts a bony hand and the shadows retreat in a ring around the grave-cold ground." },
    },
    jovial = {
      { "emote", "drapes a shimmering ward around %t like a cloak. \"Shadow ward! The dark is only a very large, very shy corpse!\"" },
      { "say", "Warded against shadow! I would know, I live in the Undercity, and the neighbours are charming!" },
      { "emote", "pats the ward into place like tucking a corpse into a coffin." },
    },
    spiritual = {
      { "emote", "traces the sign of the Shadow over the company. \"The Shadow knows its own. It will not harm you.\"" },
      { "say", "Who better to ward you from shadow than one who prays to it, {pal}?" },
      { "emote", "lays a hand on the brow of %t and murmurs a dark ward. \"The Shadow passes over you, {pal}.\"" },
    },
  },
}
RL.RACE_LINES.PRIEST.fearward = {
  Troll = {
    honorable = {
      { "emote", "stands before a friend and sets a hand on the chest, steady as the stone of the Echo Isles. \"Fear will find no door in you. Stand fast.\"" },
      { "emote", "plants the brow against the brow of %t, a quiet blessing. \"Be brave, {pal}. The Darkspear ward you.\"" },
      { "say", "Sen'jin faced the sea and an enemy he could not beat. He did not flinch. Nor shall you." },
    },
    boisterous = {
      { "emote", "bellows a defiant warcry over a friend and a golden shield flashes around them. \"NO FEAR! Not today! Not from THIS troll's friends!\"" },
      { "emote", "pounds the chest of %t with a fist, and a burst of courage follows. \"Hear that roar? Let a Darkspear roar right back!\"" },
      { "say", "Let the boss scream! You are WARDED, {pal}! You do not scare!" },
    },
    mystic = {
      { "emote", "knots a thin cord around the wrist and murmurs a fear-binding charm. \"The cord remembers every terror you have felt, and Shadra eats the next one.\"" },
      { "emote", "blows a soft breath across the face of %t. \"There. Not even Hakkar's shadow will shake you this time.\"" },
      { "say", "Fear is only a loa with no manners. I have introduced you properly." },
    },
    cunning = {
      { "emote", "flicks a hand and a golden ward settles over the brow of an ally. \"No fear for you. The roar will be wasted. Hakkar would weep.\"" },
      { "say", "A loa of courage costs extra. I do it for free. Today." },
      { "emote", "taps the chest of %t twice and the ward hums. \"Nothing frightens you now, {pal}. Except the bill.\"" },
    },
    grim = {
      { "emote", "places a palm on a shoulder and a pale ward settles. \"Fear cannot take you. The Darkspear do not bow to it.\"" },
      { "say", "The roar will come. You will not run, not from Hakkar's kind." },
      { "emote", "stands close behind %t, the ward glowing. \"Hold the line, {pal}.\"" },
    },
    jovial = {
      { "emote", "grins as a golden glow wraps around an ally's head. \"No fear! The Darkspear fear nothing, except maybe a stubborn murloc!\"" },
      { "say", "Go on and be brave, {pal}! I have your back, and the loa have your front!" },
      { "emote", "pats the arm of %t and the ward sparkles. \"Fearless! Now go and smack that thing like a Darkspear berserker!\"" },
    },
    spiritual = {
      { "emote", "lifts the juju high and calls on the loa for courage. \"No fear today!\"" },
      { "say", "Fear belongs to those without loa, {pal}. You have mine now." },
      { "emote", "taps the chest of %t with the juju. \"The loa stand behind you, {pal}. Nothing will make you run.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "touches the brow of %t, and a calm settles like a still pool. \"No terror will take your mind. I know that fear, {pal}, and I have beaten it.\"" },
      { "say", "The Lich King's will once held me like a puppet. I refuse to see another held so. Be fearless." },
      { "emote", "raises a hand, and a ward against terror shimmers in the air. \"Stand tall. The Will of the Forsaken holds in us, and I lend you the thought.\"" },
    },
    boisterous = {
      { "emote", "pokes %t in the chest, and a golden glow sinks in. \"FEAR WARD! No fear! I ought to know, I am already dead and not scared!\"" },
      { "say", "I am immune to fear, and now so are you! The Will of the Forsaken is catching!" },
      { "emote", "flings a shimmering ward onto the tank and shouts at the sky. \"Roar all you like, big thing! We have already died once! We are not afraid of you!\"" },
    },
    mystic = {
      { "emote", "breathes calm over %t, like frost over a pond. \"Fear is only the mind remembering death. I will help you forget.\"" },
      { "say", "The dark is not frightening if you have already walked through the grave." },
      { "emote", "draws a circle of silence around the group, and the whispers of the dead stop." },
    },
    cunning = {
      { "emote", "whispers a ward over %t and taps the brow. \"Fear Ward. Nothing frightens you now, except the Apothecary Society's invoices.\"" },
      { "say", "One of the Dark Lady's banshees taught me this. Not even a scream will make you flinch." },
      { "emote", "smiles slowly as the ward seats itself with a faint banshee whisper." },
    },
    grim = {
      { "emote", "places a hand on %t's brow and the ward settles, cold. \"Fear Ward. We know fear. We learned it from the Lich King.\"" },
      { "say", "No scream will move you now. I have heard the banshees, and I know." },
      { "emote", "stares into the dark and sees only the dead, who cannot be afraid." },
    },
    jovial = {
      { "emote", "gives %t a big fearless thumbs up and a grin. \"Fear Ward on! Nothing can frighten you now, not even a Forsaken, and I have been practising!\"" },
      { "say", "Ward up! Even the Will of the Forsaken would be proud!" },
      { "emote", "wiggles bony fingers in a mock-scary way, then sets the ward with a wink." },
    },
    spiritual = {
      { "emote", "lifts a bony hand in blessing. \"We fear nothing now. The Shadow taught us that.\"" },
      { "say", "Will of the Forsaken, {pal}, and the Shadow's blessing on top. Fear has no hold on us." },
      { "emote", "taps the brow of %t with a cold finger. \"No fear, {pal}. The Shadow stands behind you.\"" },
    },
  },
}

-- ----------------------------------------------------------------- Druid --
RL.RACE_LINES.DRUID = {}
RL.RACE_LINES.DRUID.mark = {
  Tauren = {
    honorable = {
      { "emote", "lays a green-glowing palm upon the earth and traces a paw print in the air. \"By the Earth Mother's grace, be strong, {pal}.\"" },
      { "emote", "touches the brow of %t with a thumb, and a soft green light settles over them. \"May the wild stand with you, as the Runetotem stand with the grove.\"" },
      { "say", "The Earth Mother gives this mark freely. Wear it with respect." },
    },
    boisterous = {
      { "emote", "slaps a green-glowing paw print onto the nearest shoulder with a loud clap. \"MARKED! Nobody will say a Runetotem sent you off unprepared!\"" },
      { "emote", "booms a laugh and thumps the glow into %t. \"There! Now you are tougher than a kodo and twice as handsome!\"" },
      { "say", "Mark of the Wild! Thorns and fur and the Earth Mother's good luck! Go cause trouble!" },
    },
    mystic = {
      { "emote", "breathes a whisper over an open palm, and green motes drift on the wind. \"The grass bends to protect you now. Hear it?\"" },
      { "emote", "paints a slow spiral of green light upon the brow of %t. \"Remember the Emerald Dream of the Cenarion Circle. It will remember you.\"" },
      { "say", "The wild knows its own. I only remind the Earth Mother of your name." },
    },
    cunning = {
      { "emote", "draws a green paw print in the air and lets it settle over the group like a favour with strings. \"Mark of the Wild, {pal}. The Earth Mother gives freely. The Cenarion Circle, however, keeps records.\"" },
      { "emote", "presses a green paw print of light onto %t and taps a horn." },
      { "say", "A thicker hide, a sharper mind, and not one coin charged. Remember that when the Runetotem come asking for a favour." },
    },
    grim = {
      { "emote", "presses a green glow to the shoulders of the party, wordless as the Earth Mother. \"Mark of the Wild. Armor, spirit, strength. It will not stop everything.\"" },
      { "emote", "lays a heavy hand on %t and dips the horned head as green light sinks into the skin." },
      { "say", "Bark and tooth, horn and hoof. The wild wraps us, but the war is ours to finish." },
    },
    jovial = {
      { "emote", "spreads both arms, and a shower of green light drifts down on the group like spring leaves over Mulgore. \"Mark of the Wild for everybody! The Earth Mother loves a crowd, {pal}!\"" },
      { "emote", "taps a glowing paw print onto %t, chuckling. \"Now you smell like Mulgore after the rain! Everyone will want to stand near you!\"" },
      { "say", "A little bark on the skin, a little leaf on the soul! The Earth Mother gives and gives, {pal}!" },
    },
    spiritual = {
      { "emote", "kneels and lays both palms on the earth, and green light rises into them. \"The Earth Mother's blessing, for all.\"" },
      { "say", "Mark of the Wild, {pal}. Every leaf and every hoof belongs to the Earth Mother. Now so does this blessing." },
      { "emote", "rests a broad palm on the brow of %t. \"You are marked as a child of the Earth Mother, {pal}.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "brushes a feather across the brow of %t, and a green paw print of light glows and fades. \"The wild marks you, as the winds once marked us. Wear it with care.\"" },
      { "say", "Leaf, root and feather all stand with you, {pal}. May the lowlands be kind to your steps." },
      { "emote", "lifts a hand to the sky, lowers it, and green light settles over the company like new leaves. \"A blessing of the wild, freely given. Pass it on.\"" },
    },
    boisterous = {
      { "emote", "slaps a glowing green paw onto the shoulder of %t with a ringing clap. \"MARKED! You are now a wingmate of every tree from Shadowgale Forest to Mulgore!\"" },
      { "say", "Armor of bark, hide of roots, feathers by the fistful! Step up for your mark, {pal}!" },
      { "emote", "whirls both arms until green sparks spiral into a storm of leaves over the group. \"Everyone gets one! The wild is better when it is LOUD!\"" },
    },
    mystic = {
      { "emote", "draws a leaf through the air and the green light follows, settling softly on %t. \"The wild knew you before the mark did. I only reminded it.\"" },
      { "say", "Roots reach down, wind reaches up, and you stand between them, {pal}. The mark remembers that." },
    },
    cunning = {
      { "emote", "presses a finger to the brow of %t, and a green light settles there like a feather. \"Mark of the Wild. Consider it a small loan against future favours.\"" },
      { "emote", "slips a glowing green feather into the gear of the group. \"The wild's blessing, free of charge. The wind spirits charged more.\"" },
      { "say", "There. Hardier, tougher, harder to kill. Skyborne druids do not give gifts, only investments." },
    },
    grim = {
      { "emote", "marks %t with a brief, firm green sign between the eyes, the wind tugging at the feathers. \"The wild's mark. It will not stop everything. It will stop something.\"" },
      { "emote", "holds a green-glowing hand at the chest until the light fades like a dying breeze. \"Hardier. The land asks only that you stay alive to use it.\"" },
      { "say", "Take the wild's mark. The land has been scarred enough by ley lines; do not add to it." },
    },
    jovial = {
      { "emote", "taps the shoulder of %t, leaving a feather-shaped glow of green. \"Mark of the Wild! You look better already, {pal}! Sturdier, with a hint of sparkle!\"" },
      { "emote", "sprinkles drifting green light like scattered seed over the group. \"A blessing from the wild! Skyborne druids hand them out like sweets!\"" },
      { "say", "Marked and ready! The wild is on your side, the wind is on your side, and so am I!" },
    },
    spiritual = {
      { "emote", "lifts both hands into the breeze, and green light rides the wind over the company. \"Blessed by the wild and the winds.\"" },
      { "say", "Mark of the Wild, {pal}. Every leaf on Zephras Isle grew in the wind's keeping. Now so do you." },
      { "emote", "lays a light palm on the brow of %t. \"The winds and the wild bless you, {pal}.\"" },
      { "emote", "breathes out slowly, and a small green wind curls round the ankles of the group. \"Shadowgale Forest taught me this blessing. It asks only that you listen.\"" },
    },
  },
}
RL.RACE_LINES.DRUID.innervate = {
  Tauren = {
    honorable = {
      { "emote", "lifts a hand toward the caster, and a clear, bright energy flows across the gap. \"Take this gift of Moonglade, and do not squander it.\"" },
      { "emote", "touches a hoof to the ground and sends a rush of green strength toward %t. \"Your spirit is restored by the Earth Mother. Use it with care.\"" },
      { "say", "The cycle gives, and the cycle takes. Today it gives. Cast well, {pal}." },
    },
    boisterous = {
      { "emote", "slams a fist on the earth, and green energy shoots up like a geyser toward the caster. \"DRINK UP! The Earth Mother's own tankard, and it never runs dry! Well, once every few minutes.\"" },
      { "emote", "winks at %t and flings a sparkling rush of nature's strength. \"Do not waste it! Even a Runetotem has only one of these!\"" },
      { "say", "Innervated! Fill the cup, Mulgore style, and keep casting!" },
    },
    mystic = {
      { "emote", "closes the eyes, and soft light flows through the hands like water through a root. \"The spring of Moonglade flows through me, and now through you.\"" },
      { "emote", "whispers over %t, and moonlight gathers like a halo. \"Take what the dream gives, as the Earth Mother gives. Do not ask where it ends.\"" },
      { "say", "Mu'sha pours her light into an empty vessel. Drink, and be whole." },
    },
    cunning = {
      { "emote", "sends a rush of green and silver energy toward the caster, eyes glinting. \"Innervate. I do not give this away twice a day, {pal}. Spend it wisely, and remember who gave it.\"" },
      { "emote", "breathes a spiral of moonlit green into %t and winks. \"Drink deep. The Earth Mother gives freely, but the bill arrives in the Dream.\"" },
      { "say", "Out of mana, are we? The Earth Mother is generous, and I am a little less so. Spend it well." },
    },
    grim = {
      { "emote", "hurls a rush of green energy toward the caster, a Runetotem silence on the muzzle. \"Innervate. Do not waste it.\"" },
      { "emote", "holds out both hands at %t until the green light of the Earth Mother fades." },
      { "say", "Mana comes back. The fallen go to the ancestors. Make every heal count." },
    },
    jovial = {
      { "emote", "sends a burst of bright green energy to the caster with a mighty grin. \"Innervate! Drink up, {pal}! Nothing makes me happier than a healer with a full cup!\"" },
      { "emote", "pats %t on the back as a swirl of green energy flows in. \"A gift from the Earth Mother! She likes you best of all, I think!\"" },
      { "say", "Out of mana already? That means you worked hard! Here, have some of mine, with a Mulgore smile on top!" },
    },
    spiritual = {
      { "emote", "lifts both arms to An'she, and a rush of green light pours down. \"Earth Mother, renew this one.\"" },
      { "say", "The Earth Mother never runs dry, {pal}. Neither will you, while I am here." },
      { "emote", "lays both hands on the shoulders of %t, and the Earth Mother's strength floods in. \"Be renewed, {pal}.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "cups both hands, and a ribbon of silver-green wind curls into the chest of %t. \"Breathe deeply. Let the wild refill what the battle emptied.\"" },
      { "say", "This is a rare gift, {pal}, and I give it gladly. Use it wisely, as the wind spirits would have wished." },
      { "emote", "touches two fingers to the brow, then opens the hand toward the sky. \"Nature's breath, for the one who carries the rest of us.\"" },
    },
    boisterous = {
      { "emote", "claps both hands against the chest of %t and a gust of silver-green light blasts into them. \"DRINK IT IN! That is a whole hurricane of mana, and I am not asking for it back!\"" },
      { "say", "Out of mana, {pal}? That is only a very quiet spell! Here, have a gale to fill it up!" },
      { "emote", "spins on one heel and flings out an arm, and a rush of green light sweeps through the whole group. \"Nature says: WAKE UP! The wind spirits would say so too, if they were here!\"" },
    },
    mystic = {
      { "emote", "rests a palm on the breast of %t and breathes out, and a still green wind passes between them. \"Emptiness is only room for the wind, nothing more.\"" },
      { "say", "The wind spirits gave freely once, {pal}. I am only passing it on." },
      { "emote", "closes both eyes, and a faint chime of silver wind rings round the head. \"Take it. A little breath is all a spirit needs.\"" },
    },
    cunning = {
      { "emote", "breathes a stream of green wind toward %t as if passing a secret. \"Innervate. Drink deep, and do not mention where you got it.\"" },
      { "emote", "flicks the wrist, and a gust of green light spins into the dry well of mana. \"A rare favour, and I never give those away for free. Pay me in stories.\"" },
      { "say", "Your mana is back. My price is a small mention of the Skyborne when someone asks who saved the fight." },
    },
    grim = {
      { "emote", "channels green wind at %t, jaw tight. \"Innervate. Use every drop. I will not give another soon.\"" },
      { "emote", "breathes out slowly as the gust fades, shoulders sagging. \"That cost me. Make it count.\"" },
      { "say", "Mana back. The wind spirits would have done it better. I do what I can." },
    },
    jovial = {
      { "emote", "blows a big green puff of air at %t with a laugh. \"Innervate! Drink up, {pal}! It is the finest mana in all of Zephras Isle!\"" },
      { "emote", "swirls both hands in a spiral, and the green wind spins around the caster like a happy puppy. \"There! A burst of the wild's best! Now cast something wonderful!\"" },
      { "say", "Back on your feet and brimming like a storm cloud! Cast away, and keep me in mind at supper!" },
    },
    spiritual = {
      { "emote", "lifts both arms to the sky, and a rush of green light pours down on the wind. \"Winds, renew this one.\"" },
      { "say", "The winds never stop, {pal}, and neither will your mana. Praise them." },
      { "emote", "lays both hands on the shoulders of %t, and the wild's strength rushes in. \"Be renewed, {pal}.\"" },
    },
  },
}
RL.RACE_LINES.DRUID.rebirth = {
  Tauren = {
    honorable = {
      { "emote", "kneels beside the fallen and presses both palms to the earth. \"The cycle turns. You are not finished, {pal}. Rise.\"", "KNEEL" },
      { "emote", "bows over %t as green light spills across the body. \"Return to us. The Earth Mother has given you another season.\"" },
      { "say", "The Earth Mother has planted the seed again. Grow, and fight on." },
    },
    boisterous = {
      { "emote", "smashes a hand into the dirt, and a green burst erupts like a kodo stampede. \"UP! Up, up, UP! Nobody dies on my watch!\"" },
      { "emote", "grabs %t by the collar and hauls them upright, roaring. \"Dead? In the middle of the fight? The ancestors can wait! Back to it!\"" },
      { "say", "Rebirth! Round two! The grass grows back, and so do you!" },
    },
    mystic = {
      { "emote", "speaks softly to the earth, and a bloom of green unfurls beside the fallen. \"The grass remembers the shape of the living. I only remind it.\"" },
      { "emote", "breathes into open palms and lets the breath drift toward %t. \"Listen. The Earth Mother calls you home from the dream. Answer.\"" },
      { "say", "The grass dies in autumn and returns in spring. So it is with the shu'halo. Come back to the light." },
    },
    cunning = {
      { "emote", "kneels beside %t and presses a living seedling into the dirt over the heart. \"Rise. Death is only a bargain, and the Earth Mother has just changed the terms.\"" },
      { "emote", "calls up a spiral of green life from the soil beneath the fallen. \"Up you get. I would hate for anyone to say I let a good ally go to waste, {pal}.\"" },
      { "say", "The cycle turns, and I have a thumb on the scale. Rebirth. Get up before the Earth Mother changes her mind." },
    },
    grim = {
      { "emote", "kneels beside %t and presses both hands to the cold earth of the Earth Mother. \"Not yet. Rise.\"" },
      { "emote", "plants a seedling where the fallen lay and drives a hoof down beside it. \"Rebirth. The earth takes. The earth gives back. Get up.\"" },
      { "say", "Death is a door. The Earth Mother lets me wedge it open. Do not make her regret it." },
    },
    jovial = {
      { "emote", "kneels beside %t, plants a seed in the Mulgore soil, and watches the green bloom with a delighted rumble. \"Up! Up, up, up! The flowers are already awake!\"" },
      { "emote", "calls up a burst of green life, flowers springing open round the fallen. \"Rebirth! Welcome back, {pal}! You missed nothing, but I saved you the best seat anyway!\"" },
      { "say", "Fallen? Not on my watch! Rebirth, with an extra flower from the Earth Mother, just because!" },
    },
    spiritual = {
      { "emote", "kneels in the fight and presses a palm to the earth. \"Earth Mother, give this one back to us.\"" },
      { "say", "Every spring the Earth Mother wakes the grass, {pal}. Today she wakes a friend." },
      { "emote", "helps %t up from the grass. \"The Earth Mother gave you back, {pal}. Praise be!\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "kneels beside %t and lays both hands upon the chest, green light pulsing like a heartbeat. \"Not yet, {pal}. The wild is not finished with you, and neither am I.\"" },
      { "say", "By the old cycle of seed and spring, rise. The Skyborne do not leave their own behind." },
      { "emote", "presses one hand to the sky and one to the earth, and a bright green vine winds round the fallen. \"Return, and be whole.\"" },
    },
    boisterous = {
      { "emote", "stomps once, cracking the dirt, and a column of green light roars up around %t. \"UP! Get UP! I did not shout louder than a gale for you to stay down!\"" },
      { "say", "Death? In THIS company? Ha! The wild laughs at it, {pal}, and so do I!" },
      { "emote", "claps both hands over the fallen and a burst of green leaves explodes upward. \"Back from the dead, feathers and all!\"" },
    },
    mystic = {
      { "emote", "traces a spiral over the still form of %t, and a seed of green light sinks into them. \"Every ending is a seed. Remember the sky, and grow.\"" },
      { "say", "The wind spirits are gone, but the wild still answers. Rise, {pal}. It is not yet time." },
      { "emote", "breathes a long, slow breath over the fallen, and a green mist lifts like cloud. \"The leaf falls, the feather falls, and both return. So it has always been.\"" },
    },
    cunning = {
      { "emote", "kneels beside %t and draws a green feather over the still form. \"Not yet, not yet. The cycle owes us one more round.\"" },
      { "emote", "murmurs to the wind as green light lifts out of the dust. \"Up. We have an account to settle, and you cannot settle it from there.\"" },
      { "say", "Rebirth. I know a secret about the wind: nothing is ever lost, only hidden." },
    },
    grim = {
      { "emote", "kneels by %t, one hand on the silent chest, green light gathering. \"Rise. The wind spirits are gone. Do not be next.\"" },
      { "emote", "lowers the head as the green light fades like the last breath of a breeze. \"Back. Do not waste it.\"" },
      { "say", "Rebirth costs. The sky has taken enough. Breathe, and be worth it." },
    },
    jovial = {
      { "emote", "throws open both arms over %t as green light erupts in a swirl of petals. \"Rebirth! Up you get, {pal}! You missed the best part, and I shall tell you all of it!\"" },
      { "emote", "claps the hands and does a happy little spin, feathers whirling. \"The cycle turns again! Wonderful! Welcome back!\"" },
      { "say", "Feels lovely, does it not? New breath, new sky, new day! You are welcome!" },
    },
    spiritual = {
      { "emote", "kneels in the fight and breathes a prayer into the wind. \"Winds, carry this spirit back to us.\"" },
      { "say", "The winds lifted a whole island once, {pal}. They can lift one fallen friend." },
      { "emote", "helps %t up as a soft breeze stirs. \"The winds gave you back, {pal}. Praise them!\"" },
    },
  },
}
RL.RACE_LINES.DRUID.forms = {
  Tauren = {
    honorable = {
      { "emote", "bows the head to the Earth Mother as the body begins to change. \"I wear the shape the wild has taught me. May I wear it well.\"" },
      { "emote", "lays aside the staff, breathes deep, and lets the shape of the Runetotem flow outward. \"The wild is not a mask. It is a kinship.\"" },
      { "say", "Tauren, beast, wind and root are all the Earth Mother's children. I honor each in turn." },
    },
    boisterous = {
      { "emote", "cracks the knuckles and rolls the neck as fur sprouts in a rippling wave. \"Stand back! This shape has an appetite, and it is not for grass!\"" },
      { "emote", "shakes out the whole body like a wet dog, and the shape changes midway. \"Always itchy at first! Cenarion training never mentioned the itching!\"" },
      { "say", "Runetotem tradition: the louder the roar, the better the shift! ROAR!" },
    },
    mystic = {
      { "emote", "closes the eyes, and the form ripples like the surface of a pond. \"Skin is only a story the Earth Mother tells. I choose another chapter.\"" },
      { "emote", "presses both palms to the heart as the outline drifts from tauren to beast. \"The Dream has many shapes. I borrow one today.\"" },
      { "say", "Who is the beast, and who is the dreamer? Even a Runetotem forgets by the end of the night." },
    },
    cunning = {
      { "emote", "rolls the shoulders and the body loosens like a dream being rewritten. \"A druid is whatever the moment needs, {pal}. Usually something nobody expects.\"" },
      { "emote", "lets a hide ripple across the arms, horns shrinking and swelling, then flicks it away with a sly smile." },
      { "say", "The Dream has more shapes than the Cenarion Circle has names for. I take the one nobody looks at twice." },
    },
    grim = {
      { "emote", "closes both eyes, and the horned body bends toward the form the wild demands. \"Flesh is only a coat. The Earth Mother lends me what the day needs.\"" },
      { "emote", "breathes out slowly as the shape shifts, hooves scraping the stone of Moonglade." },
      { "say", "The Dream asks a price for every shape. A Runetotem druid pays it. Always." },
    },
    jovial = {
      { "emote", "spins in a happy circle and a puff of leaf-green light changes the shape. \"Which shape today? Ha! Surprise me, Earth Mother!\"" },
      { "emote", "wiggles both hands as fur and feathers flicker through the arms, horns bobbing, giggling." },
      { "say", "Bear, cat, stag, seal! A tauren druid has more coats than a Thunder Bluff market has stalls!" },
    },
    spiritual = {
      { "emote", "bows the horns to the earth before shifting. \"Earth Mother, lend me another of your children's shapes.\"" },
      { "say", "The Runetotem teach that every beast is the Earth Mother's child, {pal}. I am honored to borrow their shapes." },
      { "emote", "touches the earth with both hands and gives praise as the change begins." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "closes the eyes, and feathers and fur ripple down the arms before the shape settles. \"The wild lends us its shapes. A druid of the Skyborne repays the loan with care.\"" },
      { "say", "Our forms keep the feather of the wind and the heart of the wild. I wear both with respect." },
      { "emote", "breathes in and spreads both arms, and the outline blurs like a mirage over Durotar. \"Change is no shame. Even the sky changes. It is the oldest discipline.\"" },
    },
    boisterous = {
      { "emote", "whoops and shifts in a burst of feathers and fur that sends the whole group sneezing. \"BEHOLD! Do not worry, I am still in here! Mostly!\"" },
      { "say", "No wings for the elf, but the forms have plenty! I am a walking flock of nature, {pal}!" },
      { "emote", "spins in a rising cloud of leaves and emerges in a new shape, preening at once. \"Look at me! Everyone look at me!\"" },
    },
    mystic = {
      { "emote", "lowers into a crouch and the body softens, like a reflection shivering in water. \"Skin is only a coat, and a shape only a season of the wind. I borrow what the wild offers.\"" },
      { "say", "Which of us is the elf, and which is the bird, {pal}? Even the Veiled One wore a mask, and a mask is a form too." },
      { "emote", "lets a feather float up from the nape as the form shifts around it. \"Do not call me by the old shape. It is only resting.\"" },
    },
    cunning = {
      { "emote", "rolls the shoulders, and the shape shifts, feathers rippling through the skin. \"Shapes are only costumes. I own several.\"" },
      { "emote", "blurs for a moment, a beast's outline sliding over the slender elven frame. \"A druid without a disguise is a shen'dorei without a secret.\"" },
      { "say", "Bear, cat, wing and fin. The Skyborne have a few bird-like surprises. Pick the one nobody expects." },
    },
    grim = {
      { "emote", "closes the eyes, and the beast within rises with the wind. \"The form asks only what I am willing to lose.\"" },
      { "emote", "lets the body bend and sharpen, feathers rising along the arms. \"A shape for each need. None for comfort. The wind spirits took that too.\"" },
      { "say", "Many shapes, one purpose. Bring the wind spirits back." },
    },
    jovial = {
      { "emote", "spins in place, feathers fluttering, and shimmers into a new shape. \"Sparkle! Skyborne druids have bird-like shapes, and I look wonderful in all of them!\"" },
      { "emote", "wriggles all over as the body reshapes, feathers poofing, giggling. \"Tickles every time! Hold still, I am about to be enormous!\"" },
      { "say", "Who wants to see me become a bear? It is the most fun anyone can have under the sky!" },
    },
    spiritual = {
      { "emote", "bows to the wind before shifting, feathers ruffling. \"Every shape is a gift. Mine come with feathers.\"" },
      { "say", "The winds gave the Skyborne druids shapes like the birds of Zephras, {pal}. I praise them for every one." },
      { "emote", "spreads both arms to the breeze as the change begins." },
    },
  },
}
RL.RACE_LINES.DRUID.bear = {
  Tauren = {
    honorable = {
      { "emote", "drops to all fours, and a great shaggy bear rises to stand guard. \"I take the shape of the bear, as the Runetotem did, that none may pass.\"" },
      { "emote", "shields the party with a huge shoulder, growling low. \"Stand behind me. Mulgore taught me to protect the herd.\"" },
      { "say", "The bear is patient, the bear is strong, the bear is a wall, like the mesa. Let the enemy come." },
    },
    boisterous = {
      { "emote", "drops to all fours and swells into a shaggy bear, roaring so loudly the grass lies flat. \"BEAR! MOUNTAIN! WALL! COME AT ME!\"" },
      { "emote", "rears up on the hind legs and thumps a massive chest. \"Honey, anyone? The bear wants honey, and a fight, and a kodo-sized nap!\"" },
      { "say", "Fur! Claws! Appetite! The three finest things a tauren druid owns!" },
    },
    mystic = {
      { "emote", "sinks to the earth, and the shape of a bear gathers like shadow around the horns and hooves. \"The Earth Mother's bear sleeps in all of us. I only wake it.\"" },
      { "emote", "breathes a low growl that sounds like thunder across the mesa. \"Cold winter, deep den, long sleep, quick waking. The bear remembers.\"" },
      { "say", "Under the fur is the same heart. Under the heart is the same Earth Mother." },
    },
    cunning = {
      { "emote", "drops to all fours as thick brown fur rolls over the body, and a low rumble starts up. \"Do not mistake a quiet bear for a gentle one. Quiet is how it gets close, {pal}.\"" },
      { "emote", "swings a huge paw, claws catching the light, and flashes a toothy smile between the horns. \"The bear is patient. It lets the foe walk right into its arms.\"" },
      { "say", "Everyone wants the bear for its hide. Few ask what a druid of the Runetotem is thinking. I prefer it that way." },
    },
    grim = {
      { "emote", "drops to all fours as thick fur and heavy bone grow over the horned frame. \"Bear. A wall with claws.\"" },
      { "emote", "lowers a great head and rumbles, a sound like a rockslide off Red Cloud Mesa." },
      { "say", "Come to me. I am the thing between you and the rest of them. The Earth Mother made me wide." },
    },
    jovial = {
      { "emote", "drops to all fours with a happy grunt, shaking out thick fur like a wet hound. \"Bear form! Have you ever seen paws this mighty, {pal}? Look at them!\"" },
      { "emote", "rises on the hind legs, growls, then sniffs the Mulgore air for honey. \"Is that honey? I smell honey! My favourite smell, after the plains in spring!\"" },
      { "say", "Time to be a great shaggy bear! Hug anyone who needs one, and growl at the Venture Company!", "ROAR" },
    },
    spiritual = {
      { "emote", "rises as a great shaggy bear and roars toward An'she. \"Earth Mother, make me strong!\"", "ROAR" },
      { "say", "The bear is the Earth Mother's guardian, {pal}. Today I guard for her." },
      { "emote", "settles into bear form and bows the heavy head to the grass." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "drops to all fours and grows broad and shaggy, a ruff of pale feathers bristling at the neck. \"Stand behind me. The bear does not break.\"" },
      { "say", "Strength is a vow to keep others safe, {pal}. The bear remembers that better than any of us." },
      { "emote", "rears up and plants both massive paws, shielding the company from what comes, feathers bristling on the nape." },
    },
    boisterous = {
      { "emote", "bursts into a huge, hulking bear and thumps both paws on the chest, feathers flying. \"ROAR! Who wants a hug? Nobody? Too bad!\"", "ROAR" },
      { "say", "Fur, claws and a feather behind the ear, {pal}! I am the finest bear that ever fell out of the sky!" },
      { "emote", "shakes the whole body like a wet hound and sprays dust and feathers across the party. \"Honey? Did somebody say honey?\"" },
    },
    mystic = {
      { "emote", "bows low, and the shape deepens into a slow, heavy bear with quiet, ancient eyes. \"The bear sleeps through the winter and rises with the first warm wind. I wear that patience.\"" },
      { "say", "Urs'endris sleeps deep in the roots of the world. I borrow the weight and tread softly, {pal}." },
      { "emote", "settles onto all fours, and a low rumble hums through the stones like thunder in distant Skywall. \"Feel that? The mountain agrees.\"" },
    },
    cunning = {
      { "emote", "drops to all fours, shoulders widening, feathers bristling along the bear's back. \"Do not let the big paws fool you. I planned this.\"" },
      { "emote", "rises to a towering bear's height, feathers fluffed up like a ruff. \"A bear on a sky-island? Nobody expects it. That is the point.\"" },
      { "say", "Thick hide and a thicker bluff. The sky's cunning wrapped in fur. Come hit me, then." },
    },
    grim = {
      { "emote", "sinks into the bear's shape, broad and heavy, and plants both paws, feathers flat. \"Strike me instead. I can bear it.\"" },
      { "emote", "growls low as the thick hide settles over the shoulders. \"Urs'endris, give me your hide. Let me shelter them.\"" },
      { "say", "Hold the line. The sky has no wall but us." },
    },
    jovial = {
      { "emote", "plops down into a great shaggy bear with a happy rumble and a few feathers still sticking out. \"Look at me! The biggest, fluffiest tank on Zephras Isle!\"" },
      { "emote", "stretches both paws overhead and growls cheerfully. \"Hungry! Is there honey in Durotar? Or whatever the dust grows? Zephras Isle never had a hunger like this!\"" },
      { "say", "Big bear, big heart! Hug anyone who needs it, as gently as the wind!" },
    },
    spiritual = {
      { "emote", "rises as a huge feathered bear and roars at the sky. \"Winds, make me strong!\"", "ROAR" },
      { "say", "Even the bear of Zephras has a crest of feathers, {pal}. The winds touch everything they love." },
      { "emote", "settles into bear form and bows the heavy feathered head to the breeze." },
    },
  },
}
RL.RACE_LINES.DRUID.cat = {
  Tauren = {
    honorable = {
      { "emote", "lowers into a crouch, and the sleek shape of a great cat flows out. \"Quiet and measured, like the stalking of the Great Hunt.\"" },
      { "emote", "pads forward soundlessly, eyes bright. \"The Great Hunt takes only what is needed. I stalk with respect.\"" },
      { "say", "The cat is a fine teacher of the Great Hunt: it takes only what it needs and wastes nothing." },
    },
    boisterous = {
      { "emote", "flips into a cat in mid-bound, landing with a thud far too heavy for a cat. \"Sneaky! I am so sneaky! Nobody heard that, right? Not even the plains?\"" },
      { "emote", "stretches luxuriously, claws gouging furrows in the Mulgore dirt. \"Time for a pounce! Somebody throw a plainstrider to pounce on!\"" },
      { "say", "Purr, claw, pounce! The three joys of a Runetotem on a good day!" },
    },
    mystic = {
      { "emote", "melts into the shadows and re-forms as a lithe cat with eyes like twin moons. \"Mu'sha lends me silver eyes for the night hunt.\"" },
      { "emote", "pads in a slow circle, tail drawing signs in the air. \"Silence is a form of speech. The cat is fluent, and the Earth Mother listens.\"" },
      { "say", "I slip between the dreaming and the waking, quiet as a thought on the Spirit Rise, sharp as a claw." },
    },
    cunning = {
      { "emote", "slips into a sleek cat, the huge horned frame turning to liquid and shadow. \"Quiet as the plains at night. The prey never knows it is the prey until I am already behind it.\"" },
      { "emote", "flicks a long tail and pads silently through the Mulgore grass, eyes bright." },
      { "say", "A cat does not roar. It waits. A tauren druid learns that from the cat, {pal}." },
    },
    grim = {
      { "emote", "melts into a lean cat shape, ears flat, eyes narrowed, no horn showing. \"Cat. Quiet. Final.\"" },
      { "emote", "stalks forward low to the ground through the Barrens grass, tail barely moving." },
      { "say", "The centaur will not hear me. They will only know I was there after." },
    },
    jovial = {
      { "emote", "drops to all fours as soft fur sprouts, and leaps in a graceful, giddy circle. \"Look at me! A mighty soft kitty, and still the proudest creature on the plains!\"" },
      { "emote", "stretches long, yawns to show great teeth, and curls up in a warm patch of sunlight. \"Even a cat deserves a nap in the sun, {pal}.\"" },
      { "say", "Meow! Er, I mean, rawr! A mighty stealthy rawr, straight from the Earth Mother!" },
    },
    spiritual = {
      { "emote", "slips into the shape of a great cat and bows low to the grass. \"Quiet feet, Earth Mother. Bless them.\"" },
      { "say", "Even the cat gives praise to the Earth Mother, {pal}. It just does it very quietly." },
      { "emote", "pads softly through the grass, eyes bright under Mu'sha's light." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lowers into a graceful crouch, the form slim and sleek, a crest of soft feathers along the spine. \"Silence is a courtesy. I will guard your flank without a sound.\"" },
      { "say", "The cat hunts by patience, {pal}. I honor that, and the quarry it spares." },
      { "emote", "pads in a slow circle round the company, scanning the shadows with narrowed eyes, feathers flat to the skull." },
    },
    boisterous = {
      { "emote", "leaps into a sleek cat, lands on a rock and stretches with a loud, rumbling yowl. \"PURR-fect! Everyone, meet the finest cat on Zephras Isle!\"" },
      { "say", "Paws, claws and whiskers, {pal}! Silent? Me? Never! I am the loudest cat in Valanaar!" },
      { "emote", "pounces on a drifting feather, rolls twice, and pretends it never happened." },
    },
    mystic = {
      { "emote", "slips into a lean, shadowy cat and blinks slowly at the moon. \"Saeyleenan sleeps in the shadows, {pal}, and I borrow that quiet stride.\"" },
      { "say", "Stalk the breeze, not the prey. Then the prey comes to you, {pal}." },
      { "emote", "fades into a pad of quiet footfalls, eyes glowing in the dim. \"The wind does not hear me. Neither should you.\"" },
    },
    cunning = {
      { "emote", "slinks into a sleek great cat, whiskers twitching, the tail curling like a question. \"Predator, thief, and very good at sitting on the one chair that matters.\"" },
      { "emote", "melts low, feathers sliding into stripes of shadow, eyes bright. \"Saeyleenan teaches us the best hunters are never seen to move.\"" },
      { "say", "Purr, purr. Now you have lost sight of me, and the claws are still on the way, swift as a gust." },
    },
    grim = {
      { "emote", "drops low into the cat's lean form, eyes narrow, claws unsheathed, feathers flat. \"Quiet. Swift. Done.\"" },
      { "emote", "pads forward without a sound, ears flat, as quiet as the wind has become. \"Hunt. Do not play with it.\"" },
      { "say", "Teeth and claws. The sky has none. I will." },
    },
    jovial = {
      { "emote", "leaps into a sleek cat form, stretches with a big yawn, and purrs loudly. \"Meow, as they say! Is there a sunbeam about, or a nice windy ledge?\"" },
      { "emote", "pounces on a drifting feather and rolls over, delighted. \"Got it! The most dangerous thing in all of Zephras Isle!\"" },
      { "say", "Cat form is the best! You get to nap in the sun and be fierce at the same time, like a sky-cat!" },
    },
    spiritual = {
      { "emote", "slips into the shape of a sleek, feathered cat and bows low. \"Quiet paws, blessed by the winds.\"" },
      { "say", "The cat walks softly so it can hear the wind, {pal}. I am listening for the spirits too." },
      { "emote", "pads lightly through the grass, ears turned to the breeze." },
    },
  },
}
RL.RACE_LINES.DRUID.travel = {
  Tauren = {
    honorable = {
      { "emote", "drops to all fours, and the swift, antlered shape of the plains-runner takes hold. \"Swift as the wind over Mulgore. Follow if you can, {pal}.\"" },
      { "emote", "paws the ground once, nostrils flaring at the open road. \"The Earth Mother set no hurry on the road. I run only to arrive with honor.\"" },
      { "say", "A traveller's form for a traveller's duty. I will wait at the next ridge of the Barrens." },
    },
    boisterous = {
      { "emote", "bursts into a galloping stag and kicks up a cloud of dust that coats the nearest bystander. \"Race you to Thunder Bluff! Loser buys the grog!\"" },
      { "emote", "rears, antlers high, and hammers a hoof twice on the ground like a drum. \"Gallop, gallop, gallop! The wind is MY mount today!\"" },
      { "say", "Out of my way, kodo! Stag coming through!" },
    },
    mystic = {
      { "emote", "breathes out slowly, and a silver stag gathers where the body stood. \"The wind runs the plains, so I run with it.\"" },
      { "emote", "steps lightly across the grass, hooves leaving no mark. \"The land is a long song. I only listen swiftly.\"" },
      { "say", "Where I run, the grass makes a path. Where I stop, the Earth Mother rests." },
    },
    cunning = {
      { "emote", "drops into a swift stag shape, hooves drumming a quick rhythm on the dirt. \"The quickest road is the one nobody watches, {pal}. Travel Form takes it.\"" },
      { "emote", "tosses antlers and bounds away over the Mulgore hills, smooth and tireless, leaving only dust." },
      { "say", "A stag does not carry a purse. It carries news from Thunder Bluff, and sells it at the next crossroads." },
    },
    grim = {
      { "emote", "shifts into a long-legged stag form and tests the hooves against the road. \"Travel Form. Distance is just another enemy.\"" },
      { "emote", "sets off at a ground-eating lope across the Barrens, antlers low, without looking back." },
      { "say", "The next battle will not wait. Neither will the plains." },
    },
    jovial = {
      { "emote", "turns into a lanky stag and prances in a happy loop, hooves flashing. \"Travel Form! Catch me if you can, {pal}! I have never lost a race to a kodo!\"" },
      { "emote", "bounds across the grass, ears flapping, whooping with joy." },
      { "say", "Across Mulgore in a single breath! The wind itself is jealous of this form!" },
    },
    spiritual = {
      { "emote", "shifts into a swift-legged travel form and lifts the head to An'she. \"The plains of Mulgore await!\"" },
      { "say", "The Earth Mother made the plains wide, {pal}, and gave her children swift legs to cross them." },
      { "emote", "runs off across the grass with a joyful call to the sky." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "shifts into a long-legged, feathered form, crest streaming back as if in a gale. \"Keep close. I will not outpace the company I swore to protect.\"" },
      { "say", "The sky was our road once, {pal}. The lowlands will serve, if the form is light enough." },
      { "emote", "lowers the head and strides forward, the form lean and steady, plumes lifting in the breeze." },
    },
    boisterous = {
      { "emote", "bursts into a tall, feathered stride that stamps and kicks up a storm of red Durotar dust. \"Race you to Camp Gev'rek! Loser carries the supplies!\"" },
      { "say", "Long legs, fine plumage, and a face made for the wind, {pal}! Try to keep up!" },
      { "emote", "takes off in a sprint, whooping, and circles the whole company twice like a gust before coming back." },
    },
    mystic = {
      { "emote", "slips into a light-footed form, and the feet seem to skim above the earth by a finger's width. \"The wind and I are on speaking terms again today.\"" },
      { "say", "To move through the world swiftly is to leave it barely touched, {pal}. That is the art." },
      { "emote", "breathes, and a gentle gust lifts the plumes before the first step." },
    },
    cunning = {
      { "emote", "drops into a long-legged traveler's form, feathers streaming back like a banner. \"Racing me? Charming. Place your bets.\"" },
      { "emote", "shapes into a swift, bird-limbed beast and tests the stride, air curling round the legs. \"The land is wide, but a clever shortcut is wider.\"" },
      { "say", "Why use a road when the wind has so many back doors?" },
    },
    grim = {
      { "emote", "shifts into the long, light form, feathers laid flat for speed. \"Distance is only time. I mean to spend less of it.\"" },
      { "emote", "leans into the first stride, eyes forward, the wind at the back. \"The spirits are somewhere out there. I will cross every mile to find them.\"" },
      { "say", "Moving. Do not slow me. The wind spirits will not wait." },
    },
    jovial = {
      { "emote", "shimmers into a bird-like traveler's form, flaps happily, and takes off in a bound. \"Wheee! Travel Form, the best way to see Kalimdor without dust in my teeth!\"" },
      { "emote", "stretches the feathered limbs and springs on the spot. \"Catch me if you can! You cannot! I am so swift, I could outpace a skycutter!\"" },
      { "say", "Whoosh! The Horde has roads. I have feathers and the wind. I think I win!" },
    },
    spiritual = {
      { "emote", "shifts into a swift, bird-like form and lifts the head to the sky. \"The winds are calling! Praise them!\"" },
      { "say", "The winds lend me wings for the road, {pal}. I will not waste a single gust." },
      { "emote", "bounds into the breeze with a joyful cry to the sky." },
    },
  },
}
RL.RACE_LINES.DRUID.aquatic = {
  Tauren = {
    honorable = {
      { "emote", "wades to the water, and a sleek seal-like shape takes the place of the tauren. \"The Earth Mother's waters are as dear as the plains of Mulgore. I honor them.\"" },
      { "emote", "bows the sleek head to the waves. \"Rivers feed the grass, and the grass feeds the herd. All is joined.\"" },
      { "say", "Under the water, as above, the Earth Mother watches. I go in peace, though hooves were not made for this." },
    },
    boisterous = {
      { "emote", "cannonballs into the water with an enormous splash and surfaces as a glossy seal. \"WAVES! Wet! Wonderful! The Mulgore river never felt like this!\"" },
      { "emote", "flips twice, slaps the flippers together, and honks. \"Seal! I am a SEAL! Somebody tell Mulgore, and throw me a fish!\"" },
      { "say", "A tauren in a seal! The kodo would be so jealous! Everybody splash!" },
    },
    mystic = {
      { "emote", "steps into the water, and the shape slides like silk into something sleek and silent. \"The deep remembers every river of Mulgore that ever reached it.\"" },
      { "emote", "floats a moment, eyes closed, as the tide shapes the thoughts. \"Above the surface is the story. Below it is the song the Earth Mother hums.\"" },
      { "say", "Water has no hooves, no horns, no name. Today I borrow its shape." },
    },
    cunning = {
      { "emote", "sleeks into a sinuous seal shape and slides into the water without a ripple. \"Rivers have no guards and no gates, {pal}. A sensible person swims where others cannot follow.\"" },
      { "emote", "surfaces briefly, whiskers twitching between two horns, then slips below again like a secret of the Dream." },
      { "say", "Nobody watches the water. Not even the Grimtotem. That is exactly why I do." },
    },
    grim = {
      { "emote", "slips into a dark seal shape and sinks beneath the surface of the Earth Mother's waters. \"Aquatic Form. Cold water. Cold thoughts.\"" },
      { "emote", "surfaces once, eyes flat, a tauren shadow in the water, then dives into the deep." },
      { "say", "The water takes the dead too, and never tells a soul. The Earth Mother keeps it all." },
    },
    jovial = {
      { "emote", "plunges into the water as a sleek seal, whiskers wiggling and flippers clapping. \"Splash! Ha, who says plains-folk cannot swim, {pal}!\"" },
      { "emote", "spins and rolls in a Mulgore river, blowing happy bubbles." },
      { "say", "Aquatic Form! The water is wonderful and the fish are rude! Let us race, {pal}!" },
    },
    spiritual = {
      { "emote", "blesses the water before slipping into it as a sleek seal. \"Earth Mother, hold me in your rivers.\"" },
      { "say", "The rivers are the Earth Mother's veins, {pal}. Swimming them is a kind of prayer." },
      { "emote", "surfaces with a happy splash and bows to Mu'sha's reflection in the water." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "slips into the water and the shape sleeks into a smooth, dark swimmer, feathers pressed flat. \"The sea carried our people west once. I thank it each time I swim.\"" },
      { "say", "Water is only another sky, {pal}. A heavier one, and I treat it with respect." },
      { "emote", "dives beneath the surface in a clean arc, like a diver from a Zephras cliff, untroubled by the depths." },
    },
    boisterous = {
      { "emote", "cannonballs into the water, shifts mid-air and surfaces with a gleeful splash. \"I am a seal! A sky elf seal! The first one in all of Azeroth!\"" },
      { "say", "Hold your breath, {pal}, I am diving without wings and without fear! Possibly without sense!" },
      { "emote", "slaps both flippers on the surface and soaks everyone on the shore, feathers dripping." },
    },
    mystic = {
      { "emote", "slides below the surface and the shape sleeks like a shadow beneath glass. \"The sea is another Skywall, {pal}: a place of currents and old spirits.\"" },
      { "say", "The water remembers the rain, the rain remembers the cloud, and the cloud remembers us." },
      { "emote", "drifts through the deep, a few pale feathers floating on the surface above." },
    },
    cunning = {
      { "emote", "slides into a sleek seal form, dripping, with a knowing glint. \"They always forget that a Skyborne druid can breathe the water. Handy for hiding in it.\"" },
      { "emote", "dives with barely a ripple, feathers sleeked back. \"Zephras Isle has no seas to speak of, so every tide is a surprise I enjoy.\"" },
      { "say", "Down here, the wind cannot carry a word. Wonderful for secrets." },
    },
    grim = {
      { "emote", "sinks into the cold water in a seal's shape, silent as the wind spirits. \"Deep. Dark. A good place to wait.\"" },
      { "emote", "glides beneath the surface, feathers slicked down. \"The wind does not reach here. I feel its absence more.\"" },
      { "say", "Water is not the sky. I will manage." },
    },
    jovial = {
      { "emote", "splashes in as a round, glossy seal and surfaces, grinning. \"Splash! Who knew the Horde had water? I love it! Fish! Wonderful!\"" },
      { "emote", "twirls underwater like a happy seal, bubbles streaming. \"I am the swiftest seal in all of Azeroth, and also the only one with feathers!\"" },
      { "say", "Blub blub! That is how a Skyborne says I am having a lovely time!" },
    },
    spiritual = {
      { "emote", "blesses the water before slipping into it, sleek and swift. \"The winds made the waves. I give them praise.\"" },
      { "say", "Every wave is the wind's footprint, {pal}. I swim in its keeping." },
      { "emote", "surfaces with a happy splash and lifts the face to the breeze." },
    },
  },
}

-- ---------------------------------------------------------------- Shaman --
RL.RACE_LINES.SHAMAN = {}
RL.RACE_LINES.SHAMAN.totems = {
  Troll = {
    honorable = {
      { "emote", "plants a carved totem in the ground and bows to it, a hand on the heart. \"The elements and the loa both lend us strength. I thank them in turn.\"" },
      { "emote", "sets a small offering of fruit at the totem's foot before stepping back. \"A Darkspear shaman asks before taking. Sen'jin taught us that.\"" },
      { "say", "The totem stands where the earth and the old spirits meet. Stand beside it, friends." },
    },
    boisterous = {
      { "emote", "slams a totem into the ground so hard the dust jumps. \"TOTEM! The loa and the elements both want a word! LOUDLY!\"" },
      { "emote", "pounds on the totem like a drum, and the whole thing hums. \"Four elements, one troll, zero patience! Get BEHIND me!\"" },
      { "say", "Bwonsamdi himself nodded at my totems! Well, he blinked. Close enough!" },
    },
    mystic = {
      { "emote", "sinks a feathered totem into the earth and whispers to the ground beneath. \"The stone, the flame, the stream and the wind all know the old drumbeat.\"" },
      { "emote", "listens with an ear against the totem, then smiles. \"The loa are tapping on the other side, {pal}. They are asking after you.\"" },
      { "say", "Totems are only doors, left open a little. Something steps through." },
    },
    cunning = {
      { "emote", "plants a carved totem and taps it three times with a bone. \"The elements listen. The loa listen louder. I only ask which pays better.\"" },
      { "say", "A totem is a promise stuck in the ground. Break it, and Bwonsamdi will know." },
      { "emote", "runs a thumb along the carving of a totem, murmuring. \"Elements and loa are the best allies. They never ask for a cut, except Bwonsamdi.\"" },
    },
    grim = {
      { "emote", "drives a totem into the earth with a heavy hand. \"Stand where I plant it. The loa will mind it.\"" },
      { "say", "The elements are not kind. The loa are not kind. Both are fair. Remember that." },
      { "emote", "stares at the new totem as the air shifts. \"They listen. The loa too.\"" },
    },
    jovial = {
      { "emote", "plants a totem and dances a little circle around it. \"Totems! The fire, the earth, the wind, the water! Even the loa are coming to the party!\"" },
      { "say", "The spirits and the loa get along better than people think! They share rum!" },
      { "emote", "pats a totem like an old ally. \"Good totem! Strong totem! The best totem on the Echo Isles!\"" },
    },
    spiritual = {
      { "emote", "sets down the totems and hangs a loa charm on each one. \"The elements and the loa, side by side.\"" },
      { "say", "The elements speak, and the loa listen, {pal}. A troll shaman praises them both." },
      { "emote", "bows to each totem in turn, humming a shrine song for the loa." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "drives a totem into the ground and bows to it. \"The elements returned to the orcs, and they asked nothing but respect. I give it.\"" },
      { "emote", "steadies the totem with both hands as it takes root. \"The Warchief taught the clans to listen again. I will not be deaf to the world a second time.\"" },
      { "say", "Four elements, four voices, one Horde. Stand near the totem and feel them, {pal}." },
    },
    boisterous = {
      { "emote", "slams a totem into the earth with a crack that shakes the whole Valley of Strength. \"TOTEM! Stand close or stand beaten! It does not care which!\"" },
      { "emote", "roars at the totem and it rumbles back. \"The elements are loud, and so is an orc! We were meant for each other!\"" },
      { "say", "Planting a totem! Orcs have been doing it since before Orgrimmar had walls!" },
    },
    mystic = {
      { "emote", "kneels beside the totem and places an ear to the carved wood. \"It hums a tune the shamans of Draenor taught the wind long ago.\"" },
      { "emote", "brushes the totem with red dust and murmurs. \"The elements waited many years for an orc to speak to them again.\"" },
      { "say", "A totem is a quiet shout. Listen, and the ancestors tell you how loudly the world speaks." },
    },
    cunning = {
      { "emote", "plants a carved totem with a tusky smile and taps its base like a lockbox. \"The elements keep their bargains. Unlike most clans.\"" },
      { "emote", "slides a finger across a totem's carved face. \"A clean trade with the elements. I ask, they answer, nobody gets robbed. The Warchief approves.\"" },
      { "say", "The clans called the old ways dead. Funny how fast the elements returned once the Horde needed them." },
    },
    grim = {
      { "emote", "drives a totem into the red dust with a heavy hand. \"The elements went silent in the camps. They speak again.\"" },
      { "emote", "kneels beside the totem and bows the head. \"The old shamans of Draenor are watching. Do not shame them.\"" },
      { "say", "Stone, flame, water, wind. The orcs lost them once. Never again." },
    },
    jovial = {
      { "emote", "pounds a totem into the ground and dances around it. \"Elements! Ancestors! Come out and play! The Horde has boar!\"" },
      { "emote", "grins at the totem and thumps a war drum rhythm on the thigh. \"Look at that! Wood, paint, and a rumble of thunder! Marvellous!\"" },
      { "say", "The Warchief is a shaman, so this orc keeps fine company!" },
    },
    spiritual = {
      { "emote", "plants the four totems one by one and bows to each element. \"Earth, fire, water, air. The Horde honors you.\"" },
      { "say", "The Warchief brought the spirits back to the orcs, {pal}. Every totem I plant is a prayer of gratitude." },
      { "emote", "touches the earth at the foot of each totem and murmurs to the ancestors." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "plants a carved totem in the earth and bows to it. \"By the Earth Mother and the ancestors, I ask the elements to stand with us.\"" },
      { "emote", "steadies the totem and settles the horns in a respectful nod. \"Each totem carries a tribe's story. This one carries ours.\"" },
      { "say", "The elements are not servants. I ask, as the Earth Mother taught, and they answer because they are kind." },
    },
    boisterous = {
      { "emote", "slams a totem into the ground so hard it quivers, and grins. \"TOTEM! Everybody wave at the totem! The ancestors will wave back, louder!\"" },
      { "emote", "slaps the totem like a drum, and the earth answers. \"Listen! It is humming! Best totem in all of Mulgore!\"" },
      { "say", "The elements love a good show, and the Bloodhoof love giving them one!" },
    },
    mystic = {
      { "emote", "sets down the totem and closes both eyes, as though listening. \"The elements have been waiting since before the tribes. The totem is only a door.\"" },
      { "emote", "draws a circle in the dust around the totem with a hoof. \"Wind, stone, flame, water. They were here before the tribes and will remain.\"" },
      { "say", "Carve the story, and the story will walk. The totem remembers what the tribe forgets." },
    },
    cunning = {
      { "emote", "plants a carved totem and rubs a thumb along its notches as though reading a ledger. \"A totem is a bargain carved in stone, {pal}. The elements keep their end. I make sure of that.\"" },
      { "emote", "taps the totem with a horn and listens, eyes half closed." },
      { "say", "Fire, earth, water, air. I am on friendly terms with all four. Nobody asks what this tauren promised them." },
    },
    grim = {
      { "emote", "sets a carved totem into the earth with one hard blow of a fist, hooves braced. \"Stone remembers, as the shu'halo do. Stand beside it.\"" },
      { "emote", "lays a palm on the totem, listening to the elements murmur, hooves still." },
      { "say", "The elements ask for nothing and give what they can. The Earth Mother's children make it enough." },
    },
    jovial = {
      { "emote", "plants a totem and gives it a friendly pat, humming a kodo-drum tune. \"Here we go! A totem for the road, a song for the heart!\"" },
      { "emote", "spins the totem once like a toy, grinning broad as the plains." },
      { "say", "Elements, assemble! The party is about to start, and the Earth Mother says you are all invited!" },
    },
    spiritual = {
      { "emote", "plants the totems in a circle and kneels in the middle. \"Earth Mother, your elements serve the shu'halo.\"" },
      { "say", "Every totem is carved with the story of the tribe, {pal}, and every story begins with the Earth Mother." },
      { "emote", "bows to each totem in turn, humming a song of the Spirit Rise." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "sets down an ornate brazier-totem and traces its engraved curl of silver with a careful thumb. \"Our totems burn as braziers, in honor of the winds. May they hear us, wherever they are.\"" },
      { "say", "The Earthen Ring taught the Horde its way, and the Windshapers brought a lantern to it, {pal}. Stand near the totem." },
      { "emote", "plants the totem, lays a palm on its carved brim and bows to it. \"The elements are owed their due, and a Windshaper pays in full.\"" },
    },
    boisterous = {
      { "emote", "slams a gleaming brazier-totem into the dirt with a ringing clang that scatters feathers. \"TOTEM! Behold! Is that not the finest metalwork you ever saw?\"" },
      { "say", "Gather round the fire bowl, {pal}! Elegant, yes! Loud, also yes! That is how we make our spirits proud!" },
      { "emote", "juggles a lit totem briefly, catches it with both hands, and grins, feathers singeing." },
    },
    mystic = {
      { "emote", "sets a delicate brazier-totem in the dust and waits as a thin ribbon of smoke curls straight up, untouched by any breeze. \"Hush. It is speaking.\"" },
      { "say", "Fire, stone, water and wind: four small voices in a very old song, {pal}. I only keep the beat." },
      { "emote", "rings a finger against the totem and a faint chime hums across the air." },
    },
    cunning = {
      { "emote", "sets down an ornate brazier-totem with a flourish and a glint in the eye. \"Totems are only receipts. The wind spirits would honour them, if they were listening.\"" },
      { "emote", "taps a silver brazier, and the elements murmur obligingly. \"Four elements, four favours owed. A Windshaper keeps tidy accounts.\"" },
      { "say", "Each totem is a lock on the world. The air, the earth, the fire, the water. I merely turn the key." },
    },
    grim = {
      { "emote", "plants a carved brazier with a heavy hand, eyes on the flame. \"Earth, fire, water, air. The winds stay silent. The rest still answer.\"" },
      { "emote", "kneels beside the totem, a hand on the cold metal, the wind stirring the feathers. \"Stand. Hold. Do not fade as the wind spirits did.\"" },
      { "say", "Totem set. Let it be a small anchor, like the pylons that keep Zephras Isle from drifting." },
    },
    jovial = {
      { "emote", "plants an ornate elven brazier with a flourish and a little bow. \"Behold! The fanciest totem ever to light up the Horde's dust, straight from Zephras Isle!\"" },
      { "emote", "pats the totem fondly as if it were a pet, feathers fluttering. \"Good totem! Very elegant! Do not tell the wind, but you are my favorite.\"" },
      { "say", "Totems! In Valanaar they look like candlesticks and fight like warriors. I adore them!" },
    },
    spiritual = {
      { "emote", "plants the totems like four slender braziers and kneels in the middle. \"Spirits of the elements, the Windshapers honor you.\"" },
      { "say", "Every totem is a prayer for the wind spirits to return, {pal}. I plant them with hope." },
      { "emote", "bows to each totem in turn, longest to the one for the air." },
    },
  },
}
RL.RACE_LINES.SHAMAN.ancestral = {
  Troll = {
    honorable = {
      { "emote", "kneels beside the fallen and calls on the ancestors to carry the spirit back. \"Rise, comrade. The old ones have not finished with you.\"", "KNEEL" },
      { "emote", "lays two hands on the brow of %t and chants quietly. \"Return, {pal}. The Darkspear need you on this side of the veil.\"" },
      { "say", "Sen'jin would have wanted every fallen troll's spirit to return. Do not disappoint the old chief." },
    },
    boisterous = {
      { "emote", "pounds the earth three times, and a gleam of spirit light shoots up from the body. \"UP! Up from the dust! I demand it, and the ancestors agree!\"" },
      { "emote", "grips the shoulders of %t and shakes until the spirit snaps back. \"No napping on the job, {pal}! I need somebody to laugh at my jokes!\"" },
      { "say", "Bwonsamdi can have you when I am DONE with you! Get up!" },
    },
    mystic = {
      { "emote", "traces a circle in the dust around the body and sings softly to the ancestors. \"The ancestors hold the spirit gently. They wish only to give it back.\"" },
      { "emote", "breathes warm smoke across the face of %t. \"Listen for the drums, {pal}. Follow them home.\"" },
      { "say", "A body is only a house. The spirit remembers the road back to it." },
    },
    cunning = {
      { "emote", "kneels beside the fallen and shakes a rattle of knucklebones. \"Ancestors, spirits, whoever is listening: return what is mine. I will make it worth your while.\"" },
      { "say", "You are not finished. Bwonsamdi checked the books." },
      { "emote", "presses a hand to the brow of %t and whispers an old bargain. \"Come back, {pal}. The spirits had a better offer, but I made a counter.\"" },
    },
    grim = {
      { "emote", "kneels and shakes a rattle softly over the fallen. \"Bwonsamdi. Give this one back.\"" },
      { "say", "Not your time. Bwonsamdi can wait. Rise." },
      { "emote", "lays a hand on the chest of %t and speaks low. \"Come back, {pal}. The living need you.\"" },
    },
    jovial = {
      { "emote", "drums gently on the ground and grins at the fallen. \"Up! Up! The ancestors want you at the party, and so do I!\"" },
      { "say", "Dead again? Bwonsamdi knows your name by now! Come on, the fire is warm!" },
      { "emote", "taps a knucklebone to the brow of %t and bounces on both toes. \"Welcome back, {pal}! The spirits missed you, but not as much as I did!\"" },
    },
    spiritual = {
      { "emote", "kneels and calls to the loa and the ancestors together. \"Bring this spirit back across the water.\"" },
      { "say", "Bwonsamdi holds the gate, {pal}, but the ancestors know the way back. I ask them both." },
      { "emote", "lifts %t up by the hands. \"The loa and the ancestors sent you back, {pal}. Praise them!\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "kneels beside the fallen and places a hand on the brow. \"Ancestors, hear me. This warrior is not yet done. Return what is theirs.\"" },
      { "emote", "calls to the ancestors as %t stirs. \"Rise. The ancestors give you back, and the Horde is glad of it.\"" },
      { "say", "I speak for the orcs who came before. Their answer is that you must stand, and finish your work." },
    },
    boisterous = {
      { "emote", "stomps and the air shudders with a spirit drumroll. \"UP! Up, up, up! The ancestors say get up, lazy bones!\"" },
      { "emote", "hauls %t off the ground by the collar. \"Stop sleeping, grunt! There is a battle and you are missing it!\"" },
      { "say", "The ancestors sent you back! They said it is too quiet in the Horde without you!" },
    },
    mystic = {
      { "emote", "whispers into the wind and a faint pale shape moves over the body. \"Come back from the far grass of Draenor. Your clan is waiting.\"" },
      { "emote", "watches the chest of %t rise and nods, as if to an ancestor standing behind them. \"The ancestors are glad you are back. They let go slowly.\"" },
      { "say", "A spirit is a wolf that has strayed, and an orc shaman only whistles." },
    },
    cunning = {
      { "emote", "kneels over %t and calls on the ancestors, drumming softly. \"Come back. The ancestors owe me a favour, and you owe me a story.\"", "KNEEL" },
      { "emote", "draws a circle of tiny stones and whispers a bargain to the ancestors. \"One more breath from the spirits. A fair price, for the right soul.\"" },
      { "say", "Rise. Do not tell the ancestors I called in a favour." },
    },
    grim = {
      { "emote", "kneels beside %t, palm to the cold ground. \"Ancestors, bring them home. Not yet.\"", "KNEEL" },
      { "emote", "lowers the head and calls the spirit home with a murmur. \"You are not done. The Horde is not done with you.\"" },
      { "say", "Death took enough of us in the camps. Take no more." },
    },
    jovial = {
      { "emote", "thumps the ground and beams down at %t. \"Up! Up! The ancestors say you owe them a joke!\"" },
      { "emote", "grins at the sky and waves at the clan spirits. \"Dabu, ancestors! Put them back on their feet!\"" },
      { "say", "Up on your feet! The boar will not eat itself! Lok'tar!" },
    },
    spiritual = {
      { "emote", "kneels by the fallen and calls the ancestors by the old words. \"Send this spirit back to us.\"" },
      { "say", "The ancestors know every warrior who falls, {pal}. I only ask them to send this one back." },
      { "emote", "lifts %t from the ground. \"The ancestors have returned you, {pal}. Praise them, and fight on.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "kneels beside the fallen and lays a palm on the brow, speaking softly to the ancestors. \"Ancestors of the shu'halo, return this one to us. Their work is not done.\"", "KNEEL" },
      { "emote", "bows over %t as a gentle light draws up from the earth. \"Rise, {pal}. The spirits have spoken for you.\"" },
      { "say", "The ancestors look kindly on the faithful. Stand, and thank them." },
    },
    boisterous = {
      { "emote", "thumps the totem and bellows at the sky. \"Ancestors! You have had your fun! Send them back!\"" },
      { "emote", "hauls %t off the ground by one arm, bellowing. \"Up, up! The Spirit Rise is overrated! Come back to the herd!\"" },
      { "say", "They tried to keep you, but the ancestors know a loud voice when they hear it!" },
    },
    mystic = {
      { "emote", "holds out both hands, and the wind sighs through the grass in answer. \"Spirit, follow the thread back to the body. I will hold it taut.\"" },
      { "emote", "draws a spiral of light over %t with a single finger. \"Between the Spirit Rise and the green grass lies a path of ancestors. Walk it.\"" },
      { "say", "The dead are not gone, only on the Spirit Rise. I knock on the door." },
    },
    cunning = {
      { "emote", "kneels beside %t, plants a totem at the head, and murmurs to the old spirits. \"Ancestors, I have a small request. This one is not finished with the plains.\"" },
      { "emote", "calls on the old spirits, and a pale glow of ancestors gathers over the fallen. \"Come now. The ancestors have agreed to let you go early. Do not make them regret the discount, {pal}.\"" },
      { "say", "The ancestors drive hard bargains, but they love the plains too much to refuse me. Rise, {pal}." },
    },
    grim = {
      { "emote", "kneels beside %t and presses a palm to the cold earth. \"Ancestors. Not this one. Not yet.\"" },
      { "emote", "lets a pale spirit glow rise from a carved totem, hooves planted. \"The spirits release you. Rise, and do not waste it.\"" },
      { "say", "The ancestors are patient. I am not. Come back." },
    },
    jovial = {
      { "emote", "kneels beside %t with a gentle rumble, and the ancestors' light glows warm and golden. \"Up you get! The ancestors said it is too early for a nap!\"" },
      { "emote", "dances a slow circle round the fallen as pale spirit-light swirls through the totem. \"Grandmothers and grandfathers of the shu'halo, send this one back, please! They owe me a feast!\"" },
      { "say", "Ancestors, ancestors, we need one back! No take-backs, and certainly no sulking in the afterlife!" },
    },
    spiritual = {
      { "emote", "kneels by the fallen and calls to the ancestors of the Spirit Rise. \"Send this spirit back to the Earth Mother's light.\"" },
      { "say", "The ancestors of the Spirit Rise are kind, {pal}. They will send this one back." },
      { "emote", "lifts %t up by both hands. \"The ancestors heard me, {pal}. Praise the Earth Mother!\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "kneels by the fallen %t, lays a palm upon the brow and bows the head in silence. \"Return, if you are able. The wind and the ancestors keep a place for you.\"" },
      { "say", "The dead of Eldre'Thalas are remembered still, {pal}. You are not forgotten, and you are not finished." },
      { "emote", "touches the totem and then the heart, and a soft silver breeze begins to rise from the fallen." },
    },
    boisterous = {
      { "emote", "slaps both hands on the earth beside %t and sends a ring of gusting light outward. \"UP! The ancestors say you are not allowed to leave before the story is done!\"" },
      { "say", "Ancestors! Spirits! Anyone up there in Skywall! This one is mine and I am taking them back, thank you!" },
      { "emote", "leaps over the fallen with a whoop and slaps the earth in a shower of silver sparks and loose feathers." },
    },
    mystic = {
      { "emote", "sits cross-legged beside %t and whispers into the quiet, a single feather turning above. \"The spirit is not far. The wind only held it a moment.\"" },
      { "say", "Come back, {pal}, the way a gust comes back to the hills after a storm." },
      { "emote", "draws a slow circle in the air above the still body and breathes into it." },
    },
    cunning = {
      { "emote", "kneels by %t and whispers an old bargain into the wind. \"Ancestors, the family business is not finished yet. One more favour, please.\"" },
      { "emote", "draws a spiral in the dust with a feather as the air stirs. \"Come back. You have bills.\"" },
      { "say", "Death is a door, and Windshapers are very good with doors. Up you get." },
    },
    grim = {
      { "emote", "kneels by %t and lowers the head as the wind rises. \"Ancestors, send them back. We have lost enough.\"" },
      { "emote", "presses a hand to the cold brow as the air shivers. \"Breathe. This is not your ending.\"" },
      { "say", "Spirits of the dead and the wind, hear me. Do not take another." },
    },
    jovial = {
      { "emote", "beams at %t and flourishes a feather in a swirl of calling wind. \"Ancestral Spirit! Come on up, {pal}! The sky has missed your face!\"" },
      { "emote", "claps the hands, and the ghost-light swirls into the body on a warm gust. \"Welcome back! You are only a little pale!\"" },
      { "say", "Wake up, wake up! The ancestors of Zephras Isle said you could stay for the party!" },
    },
    spiritual = {
      { "emote", "kneels by the fallen and calls on the winds. \"Spirits of the air, carry this soul back to us.\"" },
      { "say", "The Windshapers give our dead to the winds, {pal}. Today I ask the winds to give one back." },
      { "emote", "lifts %t up by both hands as a breeze stirs. \"The winds returned you, {pal}! Praise them!\"" },
    },
  },
}
RL.RACE_LINES.SHAMAN.ghostwolf = {
  Troll = {
    honorable = {
      { "emote", "closes the eyes, and a pale, spectral wolf form pours over the shoulders. \"I run with the spirit of the wolf. May my hunt be honest.\"" },
      { "emote", "drops to all fours in a haze of grey mist and howls once. \"A troll does not often take the wolf's shape. I do so with respect.\"" },
      { "say", "Sen'jin said every beast carries a loa. The wolf carries a fast one." },
    },
    boisterous = {
      { "emote", "drops onto all fours, tusks becoming fangs, and tears off in a blur of grey. \"WOLF TIME! Catch me if you can, I am a TROLL!\"" },
      { "emote", "howls into the sky and scrapes the ground with both hands like a pup. \"AROO! A troll has always wanted to say that! Gonk is jealous!\"" },
      { "say", "Ghost wolf! I am a spirit! A very hungry, very LOUD spirit!" },
    },
    mystic = {
      { "emote", "sways, then melts into a long, pale silhouette that lopes away. \"The wolf is only a loa's name for the wind between the jungle trees.\"" },
      { "emote", "stands very still, then shivers into grey. \"I walk in the loa's footsteps, {pal}. They smell of moss.\"" },
      { "say", "The wolf and the troll share a hunger for the road ahead." },
    },
    cunning = {
      { "emote", "melts into a ghostly wolf, tail flicking. \"Faster than a bounty hunter. Faster than Bwonsamdi's debt collector.\"" },
      { "say", "A spirit wolf runs where it likes. A troll runs where it pays." },
      { "emote", "lopes off as a pale wolf with a sly look back. \"Catch me if you can. Raptors never did.\"" },
    },
    grim = {
      { "emote", "shifts into a pale spirit wolf and runs. \"Hunt. For Gonk.\"" },
      { "say", "The wolf does not rest. Neither do the Darkspear on the hunt." },
      { "emote", "vanishes down the road as a ghostly shape, tusks still gleaming." },
    },
    jovial = {
      { "emote", "shifts into a ghostly wolf and lopes in a happy circle. \"Awoo! Look at me! Even Gonk would be jealous of these legs!\"" },
      { "say", "Run, run, run! A troll in wolf shape is a very silly sight!" },
      { "emote", "bounds off as a glowing wolf, tongue lolling. \"Race you to Sen'jin Village!\"" },
    },
    spiritual = {
      { "emote", "becomes a ghost wolf and gives a howl like a shrine song. \"The loa run with me!\"" },
      { "say", "Gonk runs fast, {pal}, but the wolf spirit is not bad either. Praise them both!" },
      { "emote", "lopes off as a spirit wolf, a juju still swinging from the neck." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lowers the head and a pale spirit wolf shape flows over the body. \"The Frostwolf clan ran with the spirits of the north. I am honored to run with them now.\"" },
      { "emote", "drops to all fours, spirit-fur shining, and meets the gaze of the group. \"Follow when you can. I will mark the way for the Horde.\"" },
      { "say", "The wolf is old kin to the orcs. When I wear it, I wear a debt of gratitude." },
    },
    boisterous = {
      { "emote", "howls so loud it shakes Orgrimmar, then bounds away on spectral paws. \"AWOOOO! Catch me if you can, slowpokes!\"" },
      { "emote", "shakes out pale ghostly fur and grins with a muzzle of fangs and tusks. \"Look, I am a wolf! A big, angry, fast wolf! Do not pet!\"" },
      { "say", "Fastest orc in Durotar! The boars are jealous and the scorpids cannot catch me!" },
    },
    mystic = {
      { "emote", "closes the eyes and the spirit wolf rises through the skin like mist. \"The wolf and the orc share a name when the moon is high over Nagrand.\"" },
      { "emote", "runs on all fours and the grass of Nagrand ripples briefly under the paws. \"Somewhere far away, a wolf remembers an orc and answers.\"" },
      { "say", "Not a disguise. A remembering of the ancestors' wolves." },
    },
    cunning = {
      { "emote", "shimmers into a pale wolf and slinks into the red rocks. \"Fast, silent, no footprints. A thief's best companion.\"" },
      { "emote", "blurs into a ghostly wolf shape and glances back. \"A spirit wolf is a fine disguise. Nobody suspects the wolf.\"" },
      { "say", "Catch a Frostwolf spirit if you can. Nobody ever has." },
    },
    grim = {
      { "emote", "lets the spirit of the wolf wrap around the body and lowers into a crouch. \"The wolf runs. I follow.\"" },
      { "emote", "vanishes into a silver mist, eyes still glinting. \"Frostwolf blood runs in the old tales. Let it run now.\"" },
      { "say", "Run, as the clans once ran from the dark of Draenor." },
    },
    jovial = {
      { "emote", "drops to all fours and howls with glee. \"Awoooo! Race you to Razor Hill!\"" },
      { "emote", "sprints in a pale wolf blur, tail waving wildly. \"Wolf-shaped orc and loving it!\"" },
      { "say", "Wolves are fine company and fine runners, and now I am both! Lok'tar!" },
    },
    spiritual = {
      { "emote", "becomes a ghost wolf and howls like the Frostwolves of the north. \"The spirit of the wolf runs with me!\"" },
      { "say", "Every orc has a wolf in the heart, {pal}. The spirits just let mine out." },
      { "emote", "lopes away as a spirit wolf, pausing once to bow toward the ancestors." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "bows the head as spectral light wraps the body and shapes it into a pale wolf. \"Spirit of the wolf, carry me across the plains with honor.\"" },
      { "emote", "lowers into a run, the spectral wolf silent over the grass. \"Swift and faithful, the wolf teaches us the pack matters most.\"" },
      { "say", "The wolf is an old ally of the shu'halo. I borrow its legs with thanks." },
    },
    boisterous = {
      { "emote", "leaps and lands as a ghostly wolf with a howl that sets every nearby dog barking. \"AROOOO! Look at me, Mulgore! Spooky wolf! Catch me if you can!\"" },
      { "emote", "bounds in a circle, tongue lolling, chasing the tail. \"Who is a good ghost wolf? ME! The kodo are not impressed, but I AM!\"" },
      { "say", "A tauren as a wolf! The High Chieftain would pay good coin to see this!" },
    },
    mystic = {
      { "emote", "whispers to the wind as pale light coils around the body, and four silent paws touch the grass. \"Between worlds there are only paths. I walk one.\"" },
      { "emote", "lopes across the dust, a shape the color of moonlight. \"Mu'sha's children run beside me, unseen.\"" },
      { "say", "The wolf does not carry me. The wolf and I are one story the Earth Mother tells twice." },
    },
    cunning = {
      { "emote", "bends into a pale spirit wolf shape, a silent shimmer darting between the stones. \"Ghost Wolf. A wolf is never blamed for what the wind carries off, {pal}.\"" },
      { "emote", "pads away on soundless paws, tail low, and merges with the dusk over the Barrens." },
      { "say", "Tauren walk. A ghost wolf slips. Guess which one gets away?" },
    },
    grim = {
      { "emote", "takes the shape of a pale wolf, the ghost-light cold across the grass. \"Ghost Wolf. The dead run quickest.\"" },
      { "emote", "lopes into the dark, silent as breath, leaving no mark of the hooves." },
      { "say", "Follow if you can. The spirits of the shu'halo will not wait." },
    },
    jovial = {
      { "emote", "spins into a shimmering ghost wolf and bounds in a joyful circle, tail wagging. \"Ghost Wolf! Who wants to run with me? Come on, {pal}, the Barrens are waiting!\"" },
      { "emote", "lets out a happy, echoing howl at the sun and the moon alike. \"Awooo! The Earth Mother's two eyes are both open!\"" },
      { "say", "Awooo! Do I look scary? No? Good, I am just here for the run, {pal}!" },
    },
    spiritual = {
      { "emote", "becomes a ghost wolf and gives a howl to Mu'sha. \"Earth Mother, lend me swift feet!\"" },
      { "say", "The wolf spirit runs for the Earth Mother, {pal}. Today it runs for me." },
      { "emote", "lopes off across the grass as a spirit wolf, the horns still faintly showing." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "closes the eyes and a pale, spectral wolf shimmers over the body, ears pinned to the wind. \"This is not a form of my people, but the spirit of the wolf has welcomed me. I am honored.\"" },
      { "say", "A wolf crosses the land as we once crossed the sky. I will respect the pace and keep faith with it, {pal}." },
      { "emote", "drops to all fours, the form shimmering like heat over red Durotar dust, a wisp of wind trailing, and lopes forward." },
    },
    boisterous = {
      { "emote", "whoops, drops onto all fours and bursts into a glowing ghost wolf with a feather still stuck behind one ear. \"AROOOO! Race you to Orgrimmar! I will win, I have the wind behind me!\"" },
      { "say", "No wings, so I am borrowing four legs, {pal}! Look how swiftly they carry me!" },
      { "emote", "chases its own tail twice, then bounds off in a streak of pale light and one loose feather." },
    },
    mystic = {
      { "emote", "breathes out, and the outline of a wolf rises around the body like mist on a lake at dawn. \"The wolf is a wind that learned to walk. We have much to talk about.\"" },
      { "say", "Spirit takes whatever form it needs, {pal}. Today it needs four legs." },
      { "emote", "pads away, silent as a drifting cloud, the faint shape just visible against the sky." },
    },
    cunning = {
      { "emote", "drops into a spectral wolf with a silver-grey ripple of fur, a feather still behind the ear. \"Ghost Wolf. No one suspects the wolf, and no one catches it.\"" },
      { "emote", "flickers in and out of the wind, a pale wolf shape slipping ahead. \"Swift feet, swifter excuses.\"" },
      { "say", "Hunters hunt. The wolf, however, takes shortcuts, as does the wind." },
    },
    grim = {
      { "emote", "sinks into the spectral wolf form, eyes pale and fixed. \"Lend me your pace, spirit. Let the sky wait.\"" },
      { "emote", "lopes forward, silent as breath on cold air. \"The wolf does not mourn. It travels.\"" },
      { "say", "Swift and quiet, like the wind used to be. The dead do not stop me." },
    },
    jovial = {
      { "emote", "shivers into a glowing ghost wolf and howls a long, silly note. \"Awoooo! A wolf! A Windshaper wolf! Is that not splendid?\"" },
      { "emote", "bounds in a circle, chasing the pale tail. \"Wheee! I have never had a tail before! On Zephras Isle we only had feathers! I am doing it wrong and loving it!\"" },
      { "say", "Wolf form! The Horde has wolves, and now so do I! I still have the feathers, too!" },
    },
    spiritual = {
      { "emote", "becomes a ghost wolf and lifts the muzzle to the wind. \"Winds, run with me!\"" },
      { "say", "The wolf runs below and the wind runs above it, {pal}. Together they are very swift." },
      { "emote", "lopes off as a spirit wolf, feathers still drifting where it stood." },
    },
  },
}
RL.RACE_LINES.SHAMAN.waterwalk = {
  Troll = {
    honorable = {
      { "emote", "lays a hand on the shoulder of a friend and murmurs a prayer for the waves. \"Walk the water as the old Darkspear walked the shores of the Echo Isles.\"" },
      { "emote", "traces a blue wave over the boots of %t. \"Cross the sea with dry feet, {pal}. The loa guard you.\"" },
      { "say", "Sen'jin took a people across the water. I am only lifting the soles of one traveler." },
    },
    boisterous = {
      { "emote", "claps a heavy hand on a friend's boots and a blue shimmer pops around them. \"WATER WALKING! Stomp across the lake like a PROPER troll!\"" },
      { "emote", "points %t at the water with a jab of the thumb. \"Go on! The sea will not bite! The Darkspear sailed it, and I told it not to!\"" },
      { "say", "Wet feet are for people with no shaman! Sink? Not today, {pal}!" },
    },
    mystic = {
      { "emote", "breathes a pale blue mist onto a friend's feet and hums. \"The water has agreed to hold you. The loa would like to be thanked.\"" },
      { "emote", "whispers to the waves and lays a hand on the heel of %t. \"Stride lightly, {pal}. The sea is listening.\"" },
      { "say", "The sea is a drum, and we can walk the drum's skin, if we step to its beat." },
    },
    cunning = {
      { "emote", "traces a ripple in the air and the water firms under an ally's feet. \"Walk across the sea and skip the toll. The sea witch never saw this coming.\"" },
      { "say", "Dry feet, no ferry fare. The Darkspear never liked paying the ferryman." },
      { "emote", "presses a hand over the feet of %t and the water firms. \"Dry feet, {pal}. The sea loa will not mind.\"" },
    },
    grim = {
      { "emote", "murmurs a word over the water and it hardens. \"Cross. Do not look down. The sea witch is gone.\"" },
      { "say", "The sea is cold and deep. The Darkspear crossed it once. Not today." },
      { "emote", "stares at the water beneath the boots of %t. \"Do not stop moving, {pal}.\"" },
    },
    jovial = {
      { "emote", "taps the water and it ripples firm under an ally's feet. \"Walk on the waves! The Echo Isles had nothing like this!\"" },
      { "say", "No swimming for you! Though a troll loves a good swim, so I might join you!" },
      { "emote", "splashes lightly beside %t and laughs. \"Look at you! Standing on the sea like a loa, {pal}!\"" },
    },
    spiritual = {
      { "emote", "pours a little rum into the lake as an offering. \"Hold us up, sea loa. We are friends.\"" },
      { "say", "The loa of the waters are kind to the Darkspear, {pal}. Walk on, and give praise." },
      { "emote", "lays a hand on the shoulder of %t and blesses the waves. \"The loa will carry you, {pal}.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "touches the water and it firms like cold stone beneath the boots. \"Step across with confidence. The elements keep faith with the Horde.\"" },
      { "emote", "blesses the boots of %t and nods toward the far shore. \"Cross, and keep the line of the clan steady. The water will carry your weight.\"" },
      { "say", "Orcs do not turn back at a river. We walk upon it." },
    },
    boisterous = {
      { "emote", "slaps the water and it goes flat as a table in an Orgrimmar tavern. \"Walk on water, you grunts! Show the fish who is warlord!\"" },
      { "emote", "shoves %t onto the lake and it holds. \"Go on! Run! Splash! Do not look down, and do not think too hard, orc or not!\"" },
      { "say", "Magic for the soggy! No more swimming! Orcs sink like rocks, so this is a gift from the elements!" },
    },
    mystic = {
      { "emote", "breathes across the water and it stills as if listening to the ancestors. \"The water agrees to be a floor for an hour. It asks only that you do not boast.\"" },
      { "emote", "draws a spiral in the air above the boots of %t. \"The surface is a promise between the water and the wind. Orcs do not break promises.\"" },
      { "say", "Walk gently. The lake has dreams of its own, older than the clans." },
    },
    cunning = {
      { "emote", "touches the boots of %t and the water goes solid for a heartbeat. \"Walk the surface, {pal}. No ferry fee, no boat, no questions.\"" },
      { "emote", "skims a pebble that skips like a stone road. \"Why pay a goblin to ferry an orc when the spirits carry you free?\"" },
      { "say", "A shortcut across the sea. The Horde ferrymen will hate me for this." },
    },
    grim = {
      { "emote", "touches the boots of %t and the water stills. \"The water holds you, by the elements' leave. Do not stop walking, orc.\"" },
      { "emote", "looks over the waves with a flat stare. \"The orcs crossed worse than this to reach Kalimdor.\"" },
      { "say", "Walk. The elements carry you only so long, orc or not." },
    },
    jovial = {
      { "emote", "taps the boots of %t, laughing at the shimmering surface. \"Up you go! Walk on water! Do not tell the fish, they get jealous! Even Horde fish!\"" },
      { "emote", "bounces on the water's surface with a big splash, tusks dripping. \"Boing! Hah! Marvellous! Who needs a boat?\"" },
      { "say", "Walking on water! My orc grandmother would have fainted, and then been proud!" },
    },
    spiritual = {
      { "emote", "blesses the water with a palm laid flat on its surface. \"Spirit of water, carry us across.\"" },
      { "say", "The water spirits are generous to the orcs, {pal}. Walk on, and do not forget to praise them." },
      { "emote", "lays a hand on the shoulder of %t and blesses the waves. \"The water will hold you, {pal}.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lays a palm above the feet of %t, and a faint blue shimmer settles on their ankles. \"The Earth Mother's waters will bear you. Walk with care, and thank the Mother.\"" },
      { "emote", "steps lightly onto the lake and nods. \"The water holds. Trust the ancestors' spirits, and they will hold you.\"" },
      { "say", "Water is the Earth Mother's gift. It carries those who ask." },
    },
    boisterous = {
      { "emote", "shoves %t gently toward the lake edge, grinning. \"Go on, go on! You will not sink! Probably! The Earth Mother's rain says so!\"" },
      { "emote", "stomps across the water in a thunder of splashes, laughing. \"Look! I am walking on the lake! Nobody tell the kodo!\"" },
      { "say", "Dry hooves, wet adventure! The fishes will never know!" },
    },
    mystic = {
      { "emote", "dips two fingers and traces a rune over the feet of %t that fades like mist. \"The surface is only a drum. You will not break the song.\"" },
      { "emote", "whispers to the lake, and ripples fan out in a gentle circle. \"Lake, hold your breath a moment. Children of the Earth Mother are passing.\"" },
      { "say", "Water and air are neighbors, and the rain is their handshake. I remind them of it." },
    },
    cunning = {
      { "emote", "lays a hand over the water as a shimmer spreads, and gestures for %t to step out. \"Water Walking. A bridge only you can see, {pal}. I will accept payment on the far shore.\"" },
      { "emote", "stamps a hoof on the lake, and it holds like stone. \"Do not look down, {pal}, and do not tell the fish I let you.\"" },
      { "say", "Boats cost coin. The Earth Mother does the same trick for free. I only borrow her talent." },
    },
    grim = {
      { "emote", "touches a hand to the water and gestures for %t to cross, hooves dry on the surface. \"Water Walking. Do not stop. Do not look down.\"" },
      { "emote", "stamps a hoof on the water and it holds, grey and cold." },
      { "say", "The Earth Mother will hold you on the lake, but not for long. Cross." },
    },
    jovial = {
      { "emote", "blows on the water and giggles as it hardens, then waves %t across. \"Water Walking! Go on, {pal}, walk on the lake like a swan! A very large swan!\"" },
      { "emote", "stamps a hoof and watches the ripples turn firm, grinning. \"No soggy hooves today, {pal}!\"" },
      { "say", "A bridge made of the Earth Mother's good humour! Step lightly, {pal}!" },
    },
    spiritual = {
      { "emote", "lays a palm flat on the surface of the water. \"Earth Mother, hold my friends up.\"" },
      { "say", "The waters are the Earth Mother's too, {pal}. She will not let you sink." },
      { "emote", "lays a hand on the shoulder of %t and blesses the waves. \"Walk on, {pal}. The Earth Mother carries you.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "touches the brow of %t and a pale, silvery breeze settles beneath their feet. \"The water will bear you. Do not be afraid. I have walked on air all my life.\"" },
      { "say", "A calm surface is only a floor the wind has smoothed, {pal}. Cross it gently, as we do." },
      { "emote", "steps lightly across the surface of a pool to show the way, ripples barely stirring, as if on air." },
    },
    boisterous = {
      { "emote", "slaps %t on the back and sends a gust of cool air rippling down to their feet. \"You are walking on WATER! I have been walking on air my whole life and nobody applauds ME!\"" },
      { "say", "Do not look down, {pal}! Do not look at the fish! They have heard rumors about you!" },
      { "emote", "skips across the water with a whoop, scattering spray and feathers in every direction." },
    },
    mystic = {
      { "emote", "breathes across the water at the feet of %t, and the surface hushes and firms. \"The sea is only a sky lying down. Walk on it as you would on a cloud.\"" },
      { "say", "Water lets a few pass, {pal}, if they do not insist. Do not insist." },
      { "emote", "draws a spiral on the water with one finger, and the ripples hold still like a breath of wind." },
    },
    cunning = {
      { "emote", "touches %t on the boot, and the water holds the foot like solid glass. \"Walk on the water. Do not tell the fish I let you.\"" },
      { "emote", "flicks the wrist, and the lake ripples smooth as a tabletop under the sky. \"Water Walking. Think of the money you save on boats.\"" },
      { "say", "The sea is only a floor if you know the right words, and the wind has taught me a few." },
    },
    grim = {
      { "emote", "touches the shoulder of %t, and the water firms. \"Cross. Do not linger. The deep takes what it likes.\"" },
      { "emote", "stands at the water's edge, a hand raised in warding, wind in the feathers. \"Water Walking. I would rather be above water than under it.\"" },
      { "say", "Quickly, before the spell fades. Not every lake forgives, and the sky will not catch you." },
    },
    jovial = {
      { "emote", "taps the boot of %t and watches the ripples smooth out, delighted. \"Water Walking! You can stroll on the lake! Do a little skip, {pal}!\"" },
      { "emote", "giggles and dips a toe, which stays dry. \"I walk on air, you walk on water! We are practically heroes of the sky and sea!\"" },
      { "say", "Splash? No splash! Marvelous! Even Zephras Isle never had a lake this friendly!" },
    },
    spiritual = {
      { "emote", "lays a palm on the water's surface and breathes a prayer to the wind. \"Hold my friends up.\"" },
      { "say", "The winds lift whole islands, {pal}. Holding you up on a lake is nothing to them." },
      { "emote", "lays a hand on the shoulder of %t and blesses the water. \"Walk on, {pal}. The winds have you.\"" },
    },
  },
}
RL.RACE_LINES.SHAMAN.earthtotem = {
  Troll = {
    honorable = {
      { "emote", "drives a squat stone totem into the dust and lays a palm on it. \"Let the strength of the old mountains rise in you, friends.\"" },
      { "emote", "kneels and presses the brow to the earth, then rises. \"The Darkspear were driven from the jungle, but the earth never left us.\"" },
      { "say", "Durotar's red rock is stubborn. So are the trolls who walk it." },
    },
    boisterous = {
      { "emote", "slams an earthen totem down and the ground shakes. \"STRONGER! Feel that? That is the earth saying you are MIGHTY!\"" },
      { "emote", "thumps a fist on the stone totem and the dust leaps up. \"Crush them like the Gurubashi crushed us, only the other way around!\"" },
      { "say", "Rock! Dirt! Muscle! And a very big troll! What could go wrong, {pal}?" },
    },
    mystic = {
      { "emote", "buries a bone beneath the stone totem and murmurs a thanks. \"The earth has held the ancestors' bones longer than any spell. Listen.\"" },
      { "emote", "traces a slow spiral on the stone with a thumb. \"Strength has a heartbeat, {pal}. This totem keeps it.\"" },
      { "say", "Roots go deep, deeper than the oldest loa remembers. Draw from them." },
    },
    cunning = {
      { "emote", "sets a squat stone totem on the ground and taps it. \"Strength from the earth. Stone does not complain, haggle or run, unlike a murloc. My kind of ally.\"" },
      { "say", "Rocks hold the weight so you can lift more. A fair trade, {pal}." },
      { "emote", "presses a palm to the stone, feeling the pulse. \"Strong. Quiet. Reliable. Unlike a loa. Or most of my clients.\"" },
    },
    grim = {
      { "emote", "slams a stone totem into the dirt. \"Strength. A Darkspear gift. Take it.\"" },
      { "say", "The earth holds. So do the Darkspear." },
      { "emote", "presses a fist to the totem's base. \"Stone endures. So do trolls.\"" },
    },
    jovial = {
      { "emote", "plants a stone totem and pats it like a good dog. \"Rock-solid! The earth lends us muscle, and a troll never says no to muscle!\"" },
      { "say", "Feel that strength, {pal}? That is the earth wishing us a good morning! Mind your toes, it is heavy!" },
      { "emote", "pounds the dirt twice and a low rumble answers. \"Ha! The earth laughs at my jokes, like the loa!\"" },
    },
    spiritual = {
      { "emote", "presses a palm to the earth beside the totem. \"Earth of the Echo Isles, the loa bless your strength.\"" },
      { "say", "The earth holds up the jungle and the shrines both, {pal}. Praise it, and stand strong." },
      { "emote", "taps the earth totem with a painted juju, and strength rises from the ground." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "plants a stone totem and grounds the heel of a fist on the soil. \"The earth gives strength to those who stand upon it with honor.\"" },
      { "emote", "lays a palm on the stone totem as the red earth hums. \"Durotar is hard, so the orcs are hard. Take its strength, {pal}.\"" },
      { "say", "Firm ground, firm hearts. The Horde does not shake." },
    },
    boisterous = {
      { "emote", "stomps the totem into the earth and flexes both arms. \"STRENGTH OF EARTH! Now you can lift a kodo! Or at least a full barrel of grog!\"" },
      { "emote", "slaps the stone totem and it thrums like a war drum. \"Feel that? That is the muscle of Durotar! Borrow some, it has plenty!\"" },
      { "say", "Stone and muscle, muscle and stone! Hit things harder, you grunts!" },
    },
    mystic = {
      { "emote", "presses a finger to the red soil and listens to the deep. \"The mountain has a pulse, slow as an old wolf's. I lend you one beat of it.\"" },
      { "emote", "sets a stone totem and traces the red dust around it. \"The earth remembers every footstep, even those not yet taken by the clans.\"" },
      { "say", "Under the sand is the bedrock of Draenor's memory. It holds you up." },
    },
    cunning = {
      { "emote", "sets a stone totem and leans against it with arms crossed. \"Strength from the earth. The one thing even a Shattered Hand cannot counterfeit.\"" },
      { "emote", "taps the totem and listens to the ground. \"Durotar's bones, lend me your spine. I will repay the favour. Eventually.\"" },
      { "say", "Stone does not lie. It also does not negotiate. A rare virtue in an orc clan." },
    },
    grim = {
      { "emote", "slams a stone totem into the earth and kneels. \"Earth, give the orcs strength. The camps drained us of it.\"" },
      { "emote", "presses a palm to the red rock and breathes slowly. \"Draenor's bones are in this dust. I feel them rise.\"" },
      { "say", "Stone holds. The Horde holds. Let the Alliance break upon us." },
    },
    jovial = {
      { "emote", "stomps the earth and laughs at the shaking totem. \"Strong as the Durotar mountains! Stronger than an orc uncle after boar stew!\"" },
      { "emote", "pats the totem like the head of a faithful wolf. \"Fine rock! Mighty rock! You and I lift the whole clan's spirits!\"" },
      { "say", "Earth spirits, hear this orc! Make the war party strong!" },
    },
    spiritual = {
      { "emote", "presses both palms to the red dust beside the totem. \"Spirit of earth, lend us your strength.\"" },
      { "say", "The earth of Durotar is hard, {pal}, and it makes hard orcs. Praise it." },
      { "emote", "bows to the earth totem as strength rises up from the ground." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "plants a stout totem and lays a palm upon the ground beside it. \"Strength of the earth, lend yourself to my kin. The Earth Mother's bones are ours.\"" },
      { "emote", "touches the brow to the totem, then to the earth. \"Stand firm, {pal}. The mesas stood before us and will stand after.\"" },
      { "say", "The mesa does not boast. It endures. Let us do the same." },
    },
    boisterous = {
      { "emote", "drives the totem down with a hoof-stomp that shakes pebbles loose. \"STRENGTH OF EARTH! You are all about to hit very, very hard!\"" },
      { "emote", "flexes both arms until the fur ripples. \"Look at that! Rock solid! Thunder Bluff solid!\"" },
      { "say", "The Earth Mother called, and said: stomp things! So here we are!" },
    },
    mystic = {
      { "emote", "bows over the totem, and the dust around it swirls upward in slow spirals. \"The mesa remembers. The mesa listens. The mesa lends its patience to you.\"" },
      { "emote", "presses an ear to the ground, eyes closed. \"Far below, the Earth Mother's heart beats slowly. Feel it, and be steady.\"" },
      { "say", "Under the grass is the bone of the world. Today it carries your steps." },
    },
    cunning = {
      { "emote", "drops a totem of stone and the ground hums under the hooves, strength flowing up through the earth. \"Strength of Earth. The mountain lends its might, {pal}. Pay it back by winning.\"" },
      { "emote", "presses a hand to the stone and smiles slowly as the rock of Thunder Bluff seems to pulse." },
      { "say", "A mesa does not argue. It simply stands where the Earth Mother put it, and everyone moves around it." },
    },
    grim = {
      { "emote", "slams a stone totem into the ground, and the earth groans in answer under the hooves. \"Strength of Earth. Dig in, shu'halo.\"" },
      { "emote", "grinds a hoof into the dirt as the stone hums." },
      { "say", "Mesas do not run. They take what falls and stay. Be the mesa." },
    },
    jovial = {
      { "emote", "plants a rock-solid totem and does a happy little stomp, the ground rumbling in time. \"Strength of Earth! Feel that, {pal}? That is the Earth Mother giving you a squeeze!\"" },
      { "emote", "pats the stone totem like the flank of a favourite kodo." },
      { "say", "Strong as the hills, sturdy as a kodo, and twice as handsome! Stand tall, {pal}!" },
    },
    spiritual = {
      { "emote", "presses a palm to the earth beside the totem. \"Earth Mother, lend us your strength.\"" },
      { "say", "The earth is the Earth Mother's own body, {pal}. Stand on her, and be strong." },
      { "emote", "bows the horns as strength rises from the ground." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "sets a totem upon the earth and lays a flat palm against it, as if steadying a great beast. \"Stone holds when wind cannot. Take its strength, and bear it well.\"" },
      { "say", "The Shen'dar Highlands stand because their roots reach deep. Let yours do the same, {pal}." },
      { "emote", "stamps once, calmly, and the totem hums like a deep bell over the Shen'dar Highlands." },
    },
    boisterous = {
      { "emote", "drives a squat, heavy totem into the dust with a single stamp that shakes the whole camp. \"STRENGTH! Real, solid, earthy strength! Come get a handful, {pal}!\"" },
      { "say", "I am a sky elf, but the rock down here has not complained about me yet! Stout stone, stout friends!" },
      { "emote", "knocks twice on the totem, listens, then punches the air in triumph." },
    },
    mystic = {
      { "emote", "kneels and presses an ear to the earth beside the totem. \"The stone has been listening to the wind for ten thousand years. It has opinions.\"" },
      { "say", "Even the lowlands have a heartbeat, {pal}. Strength of Earth is only learning to hear it." },
    },
    cunning = {
      { "emote", "presses a squat stone brazier into the soil, grinning as the stone hums. \"Strength of Earth. Your strength, my little investment.\"" },
      { "emote", "sets the totem with a tap of the toe, a faint rumble running underfoot. \"Earth does not bargain. How restful. After the wind spirits, I will do the bargaining for it.\"" },
      { "say", "Stone is honest. Be strong, and I will keep the rest of the truth to myself, as the shen'dorei do." },
    },
    grim = {
      { "emote", "drives a heavy stone totem into the earth with a grunt, wind pulling at the feathers. \"Earth holds. It does not leave. I trust it for that.\"" },
      { "emote", "rests a palm on the stone as it hums. \"Strength of Earth. The island above drifts, but the earth stays where it is put.\"" },
      { "say", "Stand firm. Even the sky needs something under it." },
    },
    jovial = {
      { "emote", "plants the stone brazier with a happy thump and a wobble. \"Strength of Earth! Feel that? You are mightier already, {pal}!\"" },
      { "emote", "gives the totem a pat as the rocks rumble pleasantly. \"Solid, strong, and very handsome stone! The Shen'dar Highlands have nothing on this!\"" },
      { "say", "I grew up above the clouds, and now the soil is my favorite thing!" },
    },
    spiritual = {
      { "emote", "presses a palm to the solid earth beside the totem. \"Spirits of the earth, lend us your strength.\"" },
      { "say", "Solid earth still feels strange, far from the winds, {pal}. But the earth spirits are kind to strangers. Praise them." },
      { "emote", "bows to the earth totem as strength rises from the soil beneath it." },
      { "emote", "runs the fingers through the dust and lets it fall around the foot of the totem like a quiet blessing, a feather resting atop." },
    },
  },
}
RL.RACE_LINES.SHAMAN.firetotem = {
  Troll = {
    honorable = {
      { "emote", "sets a small, glowing totem and lets the flame catch at its mouth. \"A fire to guard us, as the Darkspear fires guarded the shore at night.\"" },
      { "emote", "holds a hand to the heat and bows to the flame. \"Fire punishes only those who deserve it, as the loa do. Let it burn the right foes.\"" },
      { "say", "The Darkspear have burned many a bridge for the Horde. This fire only guards ours." },
    },
    boisterous = {
      { "emote", "stabs a flaming totem into the ground and it belches a gout of fire. \"BURN! Burn them all! Roast them like a Durotar boar!\"" },
      { "emote", "warms both hands over the searing totem and cackles. \"Hot enough for you? It was hotter on the Echo Isles in a good summer!\"" },
      { "say", "Fire! Fire! FIRE! Why do I love it so much, {pal}? It never argues!" },
    },
    mystic = {
      { "emote", "feeds a pinch of herbs into the totem's flame and watches the smoke take shapes. \"The fire has a voice. It is not unkind, only hungry.\"" },
      { "emote", "stares into the flames until the eyes seem to glow. \"Bwonsamdi walks in the embers, {pal}. He likes the heat.\"" },
      { "say", "A flame is a loa that has not yet learned to stop." },
    },
    cunning = {
      { "emote", "plants a smoldering totem that spits sparks at the enemy. \"A little warmth from the loa for the enemy. Very little. Then a lot.\"" },
      { "say", "Fire has no loyalty, which is why a troll trusts it. It only burns what I point at." },
      { "emote", "warms both hands at the totem and smiles slowly. \"Burn well, little flame. There is a Darkspear price on every enemy here.\"" },
    },
    grim = {
      { "emote", "drives a burning totem into the ground. \"Burn. For Sen'jin.\"" },
      { "say", "Fire takes everything. Even a witch doctor's lies." },
      { "emote", "watches the sparks spit toward the foe, tusks lit red. \"Let it all burn.\"" },
    },
    jovial = {
      { "emote", "plants a crackling totem and holds both palms toward it. \"Warm enough for you? This one spits fire at anyone who looks at the Darkspear funny!\"" },
      { "say", "A cozy fire for a cozy fight! Roast a fish if you must, {pal}!" },
      { "emote", "tosses a berry toward the totem and watches it sizzle. \"Mmm! Sizzles just like Echo Isles fish!\"" },
    },
    spiritual = {
      { "emote", "plants the searing totem and drops a pinch of shrine incense into its flame. \"Burn sweetly, and burn hot.\"" },
      { "say", "Fire is a gift from the loa, {pal}. The Alliance is about to receive it." },
      { "emote", "bows to the crackling totem and drums a short prayer on the chest." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lights a searing totem and holds a hand toward its flame. \"Fire burns, and fire cleanses. Let it burn only what the Horde must burn.\"" },
      { "emote", "watches the totem spit flame at a foe, jaw set. \"Anger kept in a vessel is a weapon. Anger left loose is a plague. The old Horde learned it. I keep mine in the totem.\"" },
      { "say", "The old Horde was consumed by a fire it did not choose. This one, an orc chooses." },
    },
    boisterous = {
      { "emote", "slaps down a searing totem and howls as it spits fire. \"BURN! Burn them all! Burn everything that is not on the side of the Horde!\"" },
      { "emote", "holds a hand over the flames, cheerful and unburnt. \"Warm enough? An orc says it gets hotter!\"" },
      { "say", "One spark, one orc, one mighty bonfire! Come, warm your axe!" },
    },
    mystic = {
      { "emote", "gazes into the flame as into a window. \"The fire speaks of every fire before it: the forge, the hearth, the funeral pyre of the ancestors. It is very old.\"" },
      { "emote", "feeds a pinch of red dust to the totem, and the flames turn briefly blue. \"A spark is a fragment of the first fire. It remembers being a sun over Draenor.\"" },
      { "say", "Fire does not hate. It only hungers, and so do the orcs, {pal}." },
    },
    cunning = {
      { "emote", "drops a glowing totem in the dust with a flick of the wrist. \"A modest warmth for the Alliance. The Burning Blade would call it generous.\"" },
      { "emote", "lights a pipe off the totem's flame. \"Fire is honest. It burns whoever stands near. Even clever orcs appreciate that.\"" },
      { "say", "Let it burn them. The Horde keeps the count." },
    },
    grim = {
      { "emote", "sets the burning totem down and stares into its heart. \"Fire burned the old Horde. Now it burns our enemies.\"" },
      { "emote", "feeds a spark to the totem with a clenched fist. \"Anger is a flame. Control it, or the demon blood wins again.\"" },
      { "say", "Burn them. Do not stop until the Durotar dust is cold." },
    },
    jovial = {
      { "emote", "warms both hands over the totem and whoops. \"Ha ha! Fire! The finest thing since roast boar!\"" },
      { "emote", "roasts a boar leg over the totem, humming an old clan tune. \"The Alliance burns, and the Horde eats well! Everyone wins!\"" },
      { "say", "Burn, burn, burn! Roast those Alliance rascals! Lok'tar!" },
    },
    spiritual = {
      { "emote", "plants the searing totem and feeds its flame a pinch of red dust. \"Spirit of fire, burn for the clans.\"" },
      { "say", "The fire spirits forgave the orcs, {pal}. Now they burn our enemies. Praise them!" },
      { "emote", "bows to the crackling totem with a fist over the heart." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "sets a burning totem upright and lifts a palm to its warmth. \"Fire is the elements' anger and their light. May it burn only where the Earth Mother wills.\"" },
      { "emote", "shields the flame with a broad hand and nods to the totem. \"Spirit of fire, defend the herd's hearth. Strike the foe, and spare the tribe.\"" },
      { "say", "Even An'she's gift can scorch. I wield it with respect." },
    },
    boisterous = {
      { "emote", "slams down a smoldering totem, and a spark lands in the mane. \"FIRE! Hot! Hot! It is working! Somebody fetch rain from the Earth Mother!\"" },
      { "emote", "claps both hands over the totem's flame and laughs when it flares. \"Burn, little fire, burn! Show them what a tauren hearth is for!\"" },
      { "say", "Someone roast something! Not the herd! Probably!" },
    },
    mystic = {
      { "emote", "gazes into the flame of the totem, reflections dancing in dark eyes. \"In the flame I see the first fire, and the first tauren who learned to fear it.\"" },
      { "emote", "passes a hand through the heat and draws it back unharmed. \"Fire is a fierce teacher, but the Earth Mother set it fair. Listen as it burns.\"" },
      { "say", "What is burned is not lost. It turns to smoke, and the smoke walks to An'she." },
    },
    cunning = {
      { "emote", "drops a small, hot totem that spits fire, and warms both hands over it, smiling. \"Searing Totem. It does the burning so I need not be seen doing it, {pal}.\"" },
      { "emote", "flicks a spark off a horn tip as the totem takes aim at the nearest enemy." },
      { "say", "Fire has no friends, only a taste for whatever is closest. A wise tauren shaman plans on being far from the closest." },
    },
    grim = {
      { "emote", "sets a squat fire totem into the ground and the flame flares red between the horns. \"Searing Totem. Burn them for the Earth Mother.\"" },
      { "emote", "holds both hands over the flame, jaw set, horns glowing in the red light." },
      { "say", "Fire takes what it is given and leaves ash. The Barrens remember the Grimtotem fires." },
    },
    jovial = {
      { "emote", "plants a flame totem and dances back from the spark on big hooves with a hoot of laughter. \"Searing Totem! Warm hands, warm hearts, hot enemies, Mulgore style!\"" },
      { "emote", "holds out a hand to warm it, humming an old kodo drum tune." },
      { "say", "Hot enough for you, {pal}? Wait until the enemy tries it!" },
    },
    spiritual = {
      { "emote", "plants the searing totem and bows to the flame. \"An'she's fire, burn for the shu'halo!\"" },
      { "say", "Fire is a piece of An'she's light, {pal}. Let it burn our enemies." },
      { "emote", "lifts both hands to the crackling totem and gives praise." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lights a slender totem and a tongue of flame rises from its brazier. \"Fire is hearth and blade both. I ask that this one guard us under the open sky, and burn only our foes.\"" },
      { "say", "Windshapers have kept fires lit through worse than this, {pal}. Stay close to the flame." },
      { "emote", "bows to the flame, then points a flat hand toward the foe, feathers lifting in the heat." },
    },
    boisterous = {
      { "emote", "slams down a blazing brazier-totem and throws both arms up as the flames leap higher. \"FIRE! Everyone loves fire! Even the ones it is about to burn! Windshapers love it most!\"" },
      { "say", "Burn, my glorious bonfire, BURN! Fan it with a gale and aim for whoever is shouting the most!" },
      { "emote", "warms both hands over the flame of the totem and cackles, feathers singed at the tips." },
    },
    mystic = {
      { "emote", "sets the totem alight and watches the flame lean toward the horizon. \"Fire bows only to the wind. Watch how it leans, {pal}, and you will know where the next gust blows.\"" },
      { "say", "Fire is the wind's loud cousin. They quarrel, but they are always seen together." },
      { "emote", "feeds a pinch of dust to the flame and listens as it crackles back, a gust bowing it low." },
    },
    cunning = {
      { "emote", "sets down a gleaming little brazier that spits a bright, sly flame. \"Searing Totem. It burns what I point at, and never asks why. Unlike the wind, it never wanders.\"" },
      { "emote", "tips a hand at the flame, and it leaps toward the nearest foe, the air hissing. \"Fire is the loudest of the spirits. I let it be loud for me.\"" },
      { "say", "One small flame, one large misunderstanding for them. A Windshaper's idea of subtle." },
    },
    grim = {
      { "emote", "sets the brazier down and watches it flare in the wind. \"Burn. That is all it asks.\"" },
      { "emote", "narrows the eyes as the flame lashes out. \"Fire answers. The wind spirits did not. I am grateful for what remains.\"" },
      { "say", "Searing Totem. Hold the line while it burns under the empty sky." },
    },
    jovial = {
      { "emote", "lights the brazier and claps both hands as it spits fire into the breeze. \"Searing Totem! Does it not sparkle? Look! It sparkles on them!\"" },
      { "emote", "warms both hands over the flame, feathers aglow. \"Cozy, cheerful, and dangerous to the enemy! The finest brazier in the sky!\"" },
      { "say", "Burn, little totem, burn! Make them regret picking on the Windshapers!" },
    },
    spiritual = {
      { "emote", "plants the searing totem, and its flame leans with the breeze. \"Fire, burn bright, and let the wind feed you.\"" },
      { "say", "Fire and wind are old friends, {pal}. Together they burn our enemies. Praise them both." },
      { "emote", "bows to the crackling brazier of a totem and lifts both palms." },
    },
  },
}
RL.RACE_LINES.SHAMAN.watertotem = {
  Troll = {
    honorable = {
      { "emote", "plants a smooth, blue-green totem, and a quiet spring bubbles up at its foot. \"Drink deep of the spring, friends, as we drank from Echo Isles' tide pools.\"" },
      { "emote", "dips two fingers into the water and touches the forehead. \"May your mind be calm as the lagoon of the Echo Isles, and your heart calmer.\"" },
      { "say", "The sea carried the Darkspear to a new home. Its gift is mercy, and I share it." },
    },
    boisterous = {
      { "emote", "slaps a totem down and a geyser of water shoots up and drenches everyone. \"WATER! Everyone WET! You are welcome!\"" },
      { "emote", "scoops up a double handful of spring water and splashes it overhead. \"Mana by the bucket! Drink! Splash! Dive in like a Darkspear fisher!\"" },
      { "say", "A troll shaman near water is a happy troll! Where is the fish?" },
    },
    mystic = {
      { "emote", "kneels at the spring and whispers into the ripples. \"The sea remembers everything, {pal}. It will tell you, if you ask quietly.\"" },
      { "emote", "lets the water run through the fingers and watches the light on it. \"Sen'jin saw the future once in water like this. I only see my face.\"" },
      { "say", "The tide round the Echo Isles pulls in and pulls out. So does the breath. So does the soul." },
    },
    cunning = {
      { "emote", "sets a gurgling totem and splashes a drop onto a tusk. \"Mana flows, coin flows. I see a pattern, {pal}.\"" },
      { "say", "Water finds a way into everything. Much like a Darkspear merchant." },
      { "emote", "trails a finger through the totem's tiny spring and smiles. \"Cool and free. Better than anything sold in Sen'jin Village.\"" },
    },
    grim = {
      { "emote", "sets a trickling totem on the ground. \"Drink. Rest. Then fight for the Darkspear.\"" },
      { "say", "Water heals the mind. Only a troll regenerates everything." },
      { "emote", "stands silent as the spring flows. \"Breathe. The loa hear it.\"" },
    },
    jovial = {
      { "emote", "plants a bubbling totem and splashes a drop on an ally. \"A little spring from the loa for a little cheer! Splash, splash, splash!\"" },
      { "say", "Mana for everyone! Just like the sea breeze at Sen'jin Village, except wetter!" },
      { "emote", "dips both big toes in the totem's tiny pool and sighs happily. \"Ahh! That is much better! Pass the rum!\"" },
    },
    spiritual = {
      { "emote", "sets the water totem down and pours a drop of rum beside it. \"For the loa of the sea.\"" },
      { "say", "The sea fed the Darkspear on the Echo Isles, {pal}. Praise the loa, the waters still keep us." },
      { "emote", "kneels by the bubbling spring and sings softly to the loa." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "sets a spring totem and cups water in both hands. \"Calm water mends what an orc blade cannot. Drink, warrior of the Horde, and carry on.\"" },
      { "emote", "touches water from the totem to the brow. \"The rivers of Nagrand ran clear once. May this one run clear for you.\"" },
      { "say", "Even an orc warrior must rest beside the water. There is no shame in it." },
    },
    boisterous = {
      { "emote", "slaps the totem and a bubbling spring burbles up in the red sand. \"Water! Not grog, but it will do! Drink, you thirsty grunts!\"" },
      { "emote", "splashes a handful over the nearest orc and howls. \"MANA SPRING! Drink up and cast again! And again! And AGAIN!\"" },
      { "say", "A totem that makes water! Imagine what else orcs can do when we ask the elements politely!" },
    },
    mystic = {
      { "emote", "listens to the babble of the totem and nods slowly. \"Water carries every memory it has ever touched. This spring remembers Nagrand.\"" },
      { "emote", "trails a hand through the spring and ripples run in a spiral. \"Rivers go back to the sea, and the ancestors go back to the river. Drink, and be part of it.\"" },
      { "say", "The water-spirits are gentle, which is why the orcs forgot them. Do not." },
    },
    cunning = {
      { "emote", "sets a blue totem and drinks from the spring it makes. \"Mana, free of charge. Let no clan say an orc never gave.\"" },
      { "emote", "skims a coin across the totem's spring and smiles. \"Water remembers every shape. Even a Shattered Hand learns from it.\"" },
      { "say", "Cool mana, flowing mind. Clever orcs refill before they fall." },
    },
    grim = {
      { "emote", "places the totem and watches the spring ripple. \"Water for the weary. Durotar's wells run shallow. We use every drop.\"" },
      { "emote", "kneels and cups a hand in the spring. \"The camps were dry for years. Do not waste this.\"" },
      { "say", "Still waters. Calm the storm inside, and the orc stays honourable, even in battle." },
    },
    jovial = {
      { "emote", "splashes a hand in the spring and flicks drops at the nearest orc. \"Bubbling, babbling, brilliant! Drink up, Horde spellcasters!\"" },
      { "emote", "slurps from the spring with a noise like a thirsty wolf. \"Mmm! No grog, but welcome!\"" },
      { "say", "Spring totem! Free mana! Free splash! Free orc laughter!" },
    },
    spiritual = {
      { "emote", "sets the water totem down and pours a drop of water on the dust. \"Spirit of water, heal us.\"" },
      { "say", "Water is precious in Durotar, {pal}. The spirits share it freely. So should we." },
      { "emote", "kneels by the bubbling spring and murmurs a prayer to the water spirits." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "sets a totem in the dirt, and a clear spring trickles from its base. \"Water is the Earth Mother's patience. Drink, and be refreshed.\"" },
      { "emote", "scoops a handful of the spring and lets it fall over the horns. \"Rest awhile, {pal}. The spring is generous to the weary.\"" },
      { "say", "From river to rain, from rain to grass, from grass to us. All is one circle." },
    },
    boisterous = {
      { "emote", "stomps the totem in, and a fountain erupts, drenching the nearest bystander. \"SPLASH! Mana for all! Drink up, everybody!\"" },
      { "emote", "gulps from the spring with both hands and sprays water in a wide, happy arc. \"Ahh! Fresher than the Mulgore river in spring!\"" },
      { "say", "This totem makes the best bubbling noise in all Mulgore. Listen! Blub blub blub!" },
    },
    mystic = {
      { "emote", "lays the totem by a puddle, and the surface ripples with no wind. \"The water remembers the sky it fell from, and the rain Mu'sha called.\"" },
      { "emote", "dips two fingers into the spring and draws a line over the brow. \"Quiet as a pool on the plains, deep as a well. Let your mind rest there.\"" },
      { "say", "Rain, river, sea, cloud. Round and round the story goes." },
    },
    cunning = {
      { "emote", "sets a rippling totem on the ground and cups a handful of the bubbling water. \"Mana Spring. The water costs nothing, {pal}. What you do with the mana is another matter.\"" },
      { "emote", "lets a cool spray from the spring cross both hands, as though reading a message from the Earth Mother." },
      { "say", "Rivers carry gossip as well as water. The Mulgore streams have been very talkative today." },
    },
    grim = {
      { "emote", "sets a spring totem in the earth and the water bubbles, quiet and cold, around the hooves. \"Mana Spring. Drink, as the Earth Mother intends. Then fight.\"" },
      { "emote", "watches the water run clear and slow across the stone, as it does under Thunder Bluff." },
      { "say", "Rivers outlast kings and wars alike. Draw strength from that, shu'halo or not." },
    },
    jovial = {
      { "emote", "plants a gurgling spring totem and takes a sip with a satisfied sigh. \"Mana Spring! Fresh, cool, and tastes of Mulgore! Drink up, {pal}!\"" },
      { "emote", "splashes a little water at the nearest ally and laughs when it lands, horns dripping." },
      { "say", "The spring is singing! Do you hear it, {pal}? It sounds like a river dancing downhill!" },
    },
    spiritual = {
      { "emote", "sets the water totem down and pours a little water on the grass. \"Earth Mother, bless this spring.\"" },
      { "say", "The springs of Mulgore heal the tribes, {pal}. Here is a little Mulgore for you." },
      { "emote", "kneels by the bubbling totem and murmurs a prayer to the Earth Mother." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "sets a clear, shallow brazier-totem on the earth and a thread of water wells into its basin. \"Drink, and be restored. Water is a gift as plain as the wind, and as deserving of thanks.\"" },
      { "say", "The rivers fall from the clouds and return to them. Drink, {pal}, and be steadied." },
      { "emote", "dips the fingers into the basin of the totem and touches them to the brow, as Valanaar's harbor priests do." },
    },
    boisterous = {
      { "emote", "slams the totem down and a fountain bursts upward, drenching the nearest bystander. \"WATER! Yes, it is wet! Drink up, {pal}, and do not blame me for the splash!\"" },
      { "say", "Rivers! Springs! Rain! I know where the sky keeps all of it, and I am pouring it out for you!" },
      { "emote", "stomps in the new puddle at the foot of the totem and splashes everyone, feathers dripping." },
    },
    mystic = {
      { "emote", "listens to the bubbling of the totem with closed eyes and a tilted head. \"Listen. Water always says the same word as the wind: onward.\"" },
      { "say", "Rain falls, rivers flow, seas rise, clouds climb: one journey, {pal}, with many shapes." },
      { "emote", "lets a drop fall from a fingertip into the basin and watches the ripples spread like a cloud's shadow." },
    },
    cunning = {
      { "emote", "sets a basin-shaped brazier that bubbles over with cool spring light. \"Mana Spring. Drink while it lasts. Tell no one, least of all the High Order.\"" },
      { "emote", "swirls a hand through the water, which murmurs back like a whisper on the wind. \"Water carries secrets. This one carries mana, which is almost as good.\"" },
      { "say", "A spring in the middle of a fight. Everyone wins; the wind spirits could not have arranged it better." },
    },
    grim = {
      { "emote", "kneels by the quiet spring and sets the totem down. \"Water gives. Quietly. Take it, as the wind once gave.\"" },
      { "emote", "lets the cool light wash over a hand, feathers damp. \"Rest while it flows. Do not linger.\"" },
      { "say", "Mana Spring. Fill your cup. The fight is not finished, nor is the debt to the spirits." },
    },
    jovial = {
      { "emote", "plops down a bubbling totem and splashes the nearest ally. \"Mana Spring! Fresh, cool, and not at all dusty! Drink up, {pal}!\"" },
      { "emote", "dips a finger in and sprinkles the group with glittering drops. \"Refreshing! I miss the mist of Zephras Isle, but this is a good second!\"" },
      { "say", "Glug glug glug! That is the sound of a happy Windshaper spellcaster!" },
    },
    spiritual = {
      { "emote", "sets the water totem down and sprinkles a few drops into the breeze. \"Spirits of water, heal us.\"" },
      { "say", "Rain falls from the sky the winds keep, {pal}. Every drop is a gift." },
      { "emote", "kneels by the bubbling spring and murmurs a prayer to the water spirits." },
    },
  },
}
RL.RACE_LINES.SHAMAN.airtotem = {
  Troll = {
    honorable = {
      { "emote", "raises a feathered totem, and a swift wind answers. \"Strike swiftly and strike true. The wind lends its speed to your arm.\"" },
      { "emote", "holds a palm up to feel the breeze and nods slowly. \"The wind has carried the Darkspear voices to the sea and back.\"" },
      { "say", "May your blade fall as lightly as a bat's wing and strike as hard as Hir'eek's dive." },
    },
    boisterous = {
      { "emote", "spins the feathered totem over the head, and a gale tears through the crowd. \"WINDFURY! Two hits! Three! Maybe a hundred!\"" },
      { "emote", "throws up both arms and howls into a sudden storm. \"Fast! Faster! Hit them like a troll berserker, before they know it is a hit!\"" },
      { "say", "Wind in your tusks, {pal}, and death in your axe!" },
    },
    mystic = {
      { "emote", "sets a hollow reed totem to whistle, and the sound curls up into the sky. \"The wind speaks without words. You only have to stop thinking.\"" },
      { "emote", "scatters a handful of feathers and watches how they fall. \"The loa of the air is a bat, {pal}. Hir'eek sees everything in the dark.\"" },
      { "say", "Fast as a thought, quick as the loa behind the thought." },
    },
    cunning = {
      { "emote", "plants a hissing totem and listens to the wind rise. \"Windfury. Two swings for the price of one. A troll loves a bargain.\"" },
      { "say", "The wind is fast, and so is gossip in Sen'jin Village. I keep both on my side." },
      { "emote", "whispers into the totem and a gust answers. \"The Darkspear say quick hands win fights. The wind agrees.\"" },
    },
    grim = {
      { "emote", "drives a feathered totem into the dirt, wind rising. \"Swing fast. Strike twice, like a Darkspear.\"" },
      { "say", "The wind carries spears faster. Use it." },
      { "emote", "tilts the head, listening. \"A storm is coming. Hir'eek flies low.\"" },
    },
    jovial = {
      { "emote", "plants a whistling totem and spins in the rising gust. \"Whee! The wind loves your weapons, {pal}! Give them a quick spin!\"" },
      { "say", "Faster, faster! Even Hir'eek the bat cannot keep up with this wind!" },
      { "emote", "lifts both arms as a gust ruffles the crest. \"Ha! Hold on to your hats, or your tusks!\"" },
    },
    spiritual = {
      { "emote", "raises the air totem, and the wind catches every feather on the juju. \"Hir'eek, lend us your speed!\"" },
      { "say", "The wind is quick and the loa are quicker, {pal}. Strike fast, and give praise." },
      { "emote", "lifts both arms as the gusts swirl round the totem, laughing for joy." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "raises a windfury totem and it hums like a bowstring. \"Swift hands and a steady heart. May the wind lend the Horde both.\"" },
      { "emote", "closes the eyes as the totem begins to sing. \"The wolf riders of the Frostwolf clan are said to ride the wind. Today it rides with you.\"" },
      { "say", "Strike swiftly, strike true, and do not mistake haste for honor." },
    },
    boisterous = {
      { "emote", "drives the totem down and a gale rips through the camp. \"WINDFURY! Hit it twice! Hit it THREE TIMES! Hit it until it apologizes to the Horde!\"" },
      { "emote", "spins in the wind, whooping, axe held high. \"Faster, faster! Even the dust of the Barrens cannot keep up with the Horde!\"" },
      { "say", "Your axe is now twice as angry, orc! Be nice to it and it will be nicer to you!" },
    },
    mystic = {
      { "emote", "tilts the head into the rising wind and listens. \"The wind carries messages from the ancestors. This one says: strike now, and strike twice.\"" },
      { "emote", "lets the wind pull at the hair and sleeves, eyes closed. \"The sky over Durotar is never silent. It only waits for an orc to understand.\"" },
      { "say", "Wind is the breath of the world, and the world is eager for a Horde battle today." },
    },
    cunning = {
      { "emote", "lifts a hand as wind coils around the totem. \"Swift hands, swift axes. A quick orc leaves before the enemy blinks.\"" },
      { "emote", "whispers to the totem and the wind answers. \"Windfury. Two strikes for the price of one. The clans like the maths.\"" },
      { "say", "Wind loves a thief. It never reveals where it has been, like a Shattered Hand rogue." },
    },
    grim = {
      { "emote", "raises the totem against the wind and braces. \"The wind is restless. So are the orcs.\"" },
      { "emote", "narrows the eyes at the storm swirling around the totem. \"Strike fast. Strike twice. End it. Lok'tar.\"" },
      { "say", "Draenor's storms roared for our ancestors. Let them roar for us." },
    },
    jovial = {
      { "emote", "spins in the gust of the totem, tusks flapping. \"Whee! The wind loves my axe! It loves it twice!\"" },
      { "emote", "lets a wild breeze toss the orcish braids about and whoops. \"Faster, faster! Swing twice as hard!\"" },
      { "say", "Windfury! Hit them twice, laugh three times! Lok'tar!" },
    },
    spiritual = {
      { "emote", "raises the air totem high and lets the wind sing through it. \"Spirit of air, quicken our blades!\"" },
      { "say", "The wind blew across the plains of Nagrand when the first shamans prayed, {pal}. It still answers us." },
      { "emote", "lifts both arms into the gusting wind, laughing for joy." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "raises a feathered totem, and the wind stirs around its carved face. \"Winds of Mulgore, lend your swiftness to our weapons. Let the blows fall true.\"" },
      { "emote", "faces the breeze and closes the eyes. \"The wind over Mulgore does not fight. It simply arrives. Let us arrive that way.\"" },
      { "say", "Swift wings and swift blades, all carried by the Earth Mother's own sky." },
    },
    boisterous = {
      { "emote", "slams the totem down, and a gust whips hats off every bystander. \"WINDFURY! Hit twice, hit thrice, hit until the harpies get dizzy!\"" },
      { "emote", "spins in place with arms wide, mane whipping, laughing in the breeze. \"Wheee! Who needs a Thunder Bluff wind rider? I AM the wind rider!\"" },
      { "say", "Again, again! Swing, swing, swing! The plains wind never tires of this!" },
    },
    mystic = {
      { "emote", "listens to the whispering totem and tilts the head toward the distant mesas. \"The wind says a thousand things at once. Today it says: hurry.\"" },
      { "emote", "releases a handful of feathers that never touch the ground. \"Wind has no home, like the old wandering tribes. It is welcome everywhere.\"" },
      { "say", "Where the wind is, the Earth Mother's breath is." },
    },
    cunning = {
      { "emote", "sets a humming totem and the wind swirls around the weapons of the group like a whispered secret. \"Windfury. The wind does the extra work. We take the credit, {pal}.\"" },
      { "emote", "tilts a horned head into the gale and smiles slowly." },
      { "say", "A good wind carries a blade farther than a strong arm. The trick is to stand downwind of the blame, like a Thunder Bluff wind rider." },
    },
    grim = {
      { "emote", "plants a whirring totem and the air screams once across the blades and horns. \"Windfury. Strike twice, shu'halo.\"" },
      { "emote", "stands with eyes closed as the wind of the plains drags at the fur and horns." },
      { "say", "The storm does not care whom it strikes. The Earth Mother lets it strike them." },
    },
    jovial = {
      { "emote", "plants a whistling totem, mane whipping, and whoops into the gale. \"Windfury! Swing hard, swing twice, and let the Mulgore wind do the laughing!\"" },
      { "emote", "spreads both arms wide and lets the wind of Mulgore ruffle everything." },
      { "say", "Hold on to your hats, {pal}! The wind spirits are in a good mood, and that is dangerous!" },
    },
    spiritual = {
      { "emote", "raises the air totem high and lets the wind sing through it. \"Winds of the Earth Mother, quicken us!\"" },
      { "say", "The winds of Thunder Bluff carry the prayers of the shu'halo, {pal}. Today they carry our blades." },
      { "emote", "lifts both arms into the rushing wind, mane blowing, and laughs with joy." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lifts a slim brazier-totem to the sky and a breeze coils round it, stirring every feather near. \"Wind, hear your children. Lend our weapons your speed, and know that we are searching for you.\"" },
      { "say", "The winds lifted our island once, {pal}. We lend their swiftness to your blades in thanks." },
      { "emote", "steps back from the totem in a silent bow, and the breeze circles once about the company." },
    },
    boisterous = {
      { "emote", "bangs a whistling totem into the earth and a roaring gale bursts out, lifting every cloak. \"WINDFURY! Hit them twice, hit them thrice, and make them sorry they were born on a quiet day!\"" },
      { "say", "Faster, faster, FASTER, {pal}! This is what the sky is FOR!" },
      { "emote", "holds out both arms and lets the wind from the totem blow the hair and feathers wild." },
    },
    mystic = {
      { "emote", "tilts the head to the totem as its chimes ring, then closes both eyes in an old, careful greeting. \"You are quiet today, wind. I hear you, even so.\"" },
      { "say", "Where have you gone, old ones? The wind sings, but it sings without its teachers, {pal}." },
      { "emote", "catches a gust in a cupped hand and lets it swirl round the totem before releasing it." },
    },
    cunning = {
      { "emote", "plants a slender, ornate brazier, and the wind curls round it like a trained hawk. \"Windfury. The wind spirits left, but this one still owes me a favour.\"" },
      { "emote", "whistles two notes, the totem hums, and the air answers. \"The air is on retainer. Your weapons will be swifter. You will notice, and so will your enemies.\"" },
      { "say", "Air sees everything. It sees me too, and has agreed to say nothing." },
    },
    grim = {
      { "emote", "sets the air totem and stands very still as the wind stirs. \"The wind spirits are gone. This is only an echo. It will have to do.\"" },
      { "emote", "clenches a fist as the gust curls around the weapons. \"Windfury. Strike twice. The sky has earned it.\"" },
      { "say", "Swift hands, steady hearts. Do not waste the wind." },
    },
    jovial = {
      { "emote", "plants a swirling brazier and whoops as the gale rushes in. \"Windfury Totem! The wind is back, at least a little! Hit them twice, {pal}!\"" },
      { "emote", "spins in the breeze with both arms out and a delighted laugh. \"Wind Blessed and windfuried! Look at us all soar!\"" },
      { "say", "Breeze! Gale! Gust! Oh, I love every word for wind there is!" },
    },
    spiritual = {
      { "emote", "raises the air totem high, and the wind rushes to it like an old friend. \"Wind spirits, are you there? Bless our blades!\"" },
      { "say", "Every Windfury is a prayer that the wind spirits hear us, {pal}. Today, I think they do!" },
      { "emote", "lifts both arms into the gusting wind and laughs with joy and hope." },
    },
  },
}

-- --------------------------------------------------------------- Paladin --
RL.RACE_LINES.PALADIN = {}
RL.RACE_LINES.PALADIN.blessings = {
  Scourge = {
    honorable = {
      { "emote", "raises a pale hand, and a gentle golden light flickers, stinging a little. \"The Light burns the dead, and yet it answers. I will carry the burn for you.\"" },
      { "say", "A blessing from a dead hand is still a blessing, {pal}. Take it, and do not ask how." },
      { "emote", "bows the head over the party, light stinging at the ribs. \"Let it fall on you instead of me. I have felt enough.\"" },
    },
    boisterous = {
      { "emote", "slams a fist to the chest, blazes golden, and yelps happily. \"BLESSINGS! Ow! Blessings! Still ow! Worth it, for a dead paladin!\"" },
      { "say", "The Light and I have an understanding! It burns me, and I bless you anyway! Everyone wins!" },
      { "emote", "bathes the party in golden glow, a corpse smoking a little at the edges. \"Do not worry, the smoke is mine!\"" },
    },
    mystic = {
      { "say", "The Light does not ask what you were. It did not ask me, even dead. It only asks if you will carry it." },
      { "emote", "murmurs into the glow, and a faint golden glitter hangs in the cold air of the crypt." },
    },
    cunning = {
      { "emote", "raises a hand glowing faintly gold, wincing as it stings. \"The Light still answers a dead man. I suspect it is waiting for a better offer.\"" },
      { "say", "Blessings are free to the party. The Light keeps its own ledger, and so does the Royal Apothecary Society." },
      { "emote", "flexes the hand as the glow sputters against dead flesh, then smirks." },
    },
    grim = {
      { "emote", "calls the Light into a bony palm, jaw tight against the burn. \"It hurts. It still answers. That is enough.\"" },
      { "say", "The Light should burn the Forsaken. It does. I bless you anyway." },
      { "emote", "bows the head as the golden glow fades from the hollow eye sockets." },
    },
    jovial = {
      { "emote", "holds up a glowing hand and yelps cheerfully. \"Ow! Blessings for all! Do not mind the smoke, it is only my flesh!\"" },
      { "say", "The Light and a corpse, together at last! Gather round, {pal}, it is a miracle and a bit of a scandal!" },
      { "emote", "blows on a smoking finger bone and beams, jaw swinging." },
    },
    spiritual = {
      { "emote", "bows the head before giving any blessing, and the Light stings the grey skin. \"It burns. I give praise anyway.\"" },
      { "say", "The Light answers the dead, {pal}. I do not understand why, but I am grateful every day." },
      { "emote", "lifts both hands as a golden glow gathers, wincing and smiling at once. \"A faith that hurts is still faith.\"" },
      { "emote", "holds out a hand where Light and Shadow seem to meet, golden and green. \"Even the dead are touched, if the faith runs deep enough. Here is a little.\"" },
    },
  },
}
RL.RACE_LINES.PALADIN.redemption = {
  Scourge = {
    honorable = {
      { "emote", "kneels over the fallen %t, one pale hand laid upon the brow. \"The Light answers even through a dead hand. Rise, {pal}, as I was permitted to.\"" },
      { "say", "I was raised once without being asked. It is a privilege to raise you by choice." },
      { "emote", "bows the head and speaks the rite of Redemption over the fallen, a dead paladin's voice. \"Return. Your service is not ended.\"" },
    },
    boisterous = {
      { "emote", "sits on the chest of %t and thumps the breastbone. \"UP! I am dead and I can do this, so can you!\"" },
      { "say", "Dead things raising dead things! The Light has a sense of humor, and I am the punchline!" },
      { "emote", "reaches for a fallen comrade as golden light gathers with a creak of old bones. \"Come on up! Do not thank me, thank the Light! And me!\"" },
    },
    mystic = {
      { "emote", "lays a hand on the chest of %t, and a golden thread passes from the Light into the stillness. \"You were not gone far, {pal}. I know the way.\"" },
      { "say", "Death is a door that opens both ways. I am proof, and so are you." },
      { "emote", "murmurs over the fallen, and the pale glow warms them as it once warmed a dead paladin." },
    },
    cunning = {
      { "emote", "kneels over the fallen, the Light pricking the dead hand. \"A dead thing raising the dead. Rise, %t, and do not tell the Scarlets.\"" },
      { "say", "Redemption. The Light never mentioned the dead would need it so often." },
      { "emote", "lays a golden hand on a still chest, wincing as the Light burns dead skin." },
    },
    grim = {
      { "emote", "lays a stinging hand on the fallen and bows the head. \"Rise, %t. I would not wish the Scourge's rest on anyone.\"" },
      { "say", "The Light answers the dead, even us. Up." },
      { "emote", "calls the spirit back, pale light running along the ribs." },
    },
    jovial = {
      { "emote", "kneels over the fallen with a theatrical flourish. \"Rise, %t! I am dead, you are dead, and between us we make one very fine almost-living person!\"" },
      { "say", "A dead paladin reviving the dead! If the Scarlets heard, they would fall over, so up you get!" },
      { "emote", "pats the fallen's cheek with a bony hand and beams as they stir." },
    },
    spiritual = {
      { "emote", "kneels by the fallen and prays as the Light gathers, burning the dead hands that call it. \"Come back.\"" },
      { "say", "The Light raises the fallen through dead hands, {pal}. I do not ask why. I only give praise." },
      { "emote", "holds smoking hands over %t in prayer. \"May the Light answer a corpse's prayer, {pal}. Rise and walk.\"" },
    },
  },
}
RL.RACE_LINES.PALADIN.bubble = {
  Scourge = {
    honorable = {
      { "emote", "raises a hand, and a golden dome closes around the body. \"The Light protects those who stand by it, even the dead. I will use the moment to gather my wits.\"" },
      { "say", "I know my limits and the Light's. The Scarlets call us abominations; I call it caution." },
      { "emote", "stands still inside the golden glow, unbowed. \"Forgive me. I step away only to return, as I did from the grave.\"" },
    },
    boisterous = {
      { "emote", "pops a golden bubble around the body and waves from inside. \"Look at me! I am invincible! Come at me, you Scarlet cowards!\"" },
      { "say", "BUBBLE! I am SAFE! I am SMUG! And I am also running away! Dying twice is for amateurs!" },
      { "emote", "presses both hands against the inside of the bubble and sticks out the tongue, which flops out a bit far. \"Hah! Nothing can touch me! Not even a Scarlet torch!\"" },
    },
    mystic = {
      { "emote", "is wrapped in a dome of pale gold, eyes closed, humming. \"For a moment, the world cannot reach me. It is very quiet in here. As quiet as the grave.\"" },
      { "say", "Within the light, there is no dying. The dead remember that, wherever they stand." },
      { "emote", "steps into the glow, and the shadows of the crypt stop at its edge, waiting." },
    },
    cunning = {
      { "emote", "vanishes inside a golden dome, waving two polite fingers from within. \"Bubble up. If you need me, I will be somewhere safe, thoroughly profitable, and quite dead anyway.\"" },
      { "say", "Immune for a moment. Long enough to count everything the Undercity owes me." },
      { "emote", "peers out of the dome and taps the glass with a bony knuckle as though inspecting stock." },
    },
    grim = {
      { "emote", "stands still inside the golden dome, jaw tight against the sting. \"Not today.\"" },
      { "say", "The Light shields even the dead. I do not question it." },
      { "emote", "watches Scarlet blades glance off the glow without blinking." },
    },
    jovial = {
      { "emote", "spins up a golden bubble and waves from inside it. \"Bubble! Come back in a few seconds, I will be right here, unbothered, unbreathing and a little smug!\"" },
      { "say", "Safe in my bubble! Even the Scourge would be impressed, and they are hard to impress!" },
      { "emote", "presses both bony hands to the glow and makes a silly, loose-jawed face at the enemy." },
    },
    spiritual = {
      { "emote", "kneels inside a golden dome that sizzles against the grey skin. \"Kept. It stings, but I am kept.\"" },
      { "say", "Divine Shield, {pal}. The Light wraps me up like a gift. A slightly burnt gift." },
      { "emote", "folds both bony hands in prayer within the golden bubble, unmoved by the blows outside." },
    },
  },
}
RL.RACE_LINES.PALADIN.steed = {
  Scourge = {
    honorable = {
      { "emote", "calls a pale warhorse from thin air, and it paws the ground in answer. \"A steed of the Forsaken: bone, shadow, and loyalty. Ride well.\"" },
      { "say", "The charger asks little and gives much. I wish more of the living were so." },
      { "emote", "mounts with the grace of a Lordaeron knight. \"To the field. Let us ride with purpose.\"" },
    },
    boisterous = {
      { "emote", "whistles, and a skeletal charger bursts from the ground in a spray of dust. \"CHARGER! Fastest dead horse in the whole world!\"" },
      { "say", "Mount up! Hold on to what you have, because the dead horse certainly does not! It lost its tail in Tirisfal!" },
      { "emote", "vaults onto the charger, and the ribs of rider and steed rattle in time with the hoofbeats. \"Faster! Faster! Do not look back!\"" },
    },
    mystic = {
      { "emote", "whispers a name, and a spectral steed gathers from the grave-mist. \"It remembers every rider it ever carried. It carried them all to the end.\"" },
      { "say", "Hooves on stone, breath of fog, eyes that burn. It comes when the dead call." },
      { "emote", "rides off, and the green mist of the charger's passing lingers like a ghost." },
    },
    cunning = {
      { "emote", "whistles and a skeletal charger paces up, hooves clicking like coin. \"My Forsaken Charger. It never eats, never tires, and never asks for wages.\"" },
      { "say", "A warhorse, and dead. Still the best investment I ever made." },
      { "emote", "vaults into the saddle with a creak of old leather and older bone." },
    },
    grim = {
      { "emote", "calls a skeletal charger with a low whistle, embers in its eye sockets. \"Ride. The road to Lordaeron does not end.\"" },
      { "say", "It died once serving a rider. It serves again. I understand the dead." },
      { "emote", "mounts without a sound and stares straight ahead, rider and horse both dead." },
    },
    jovial = {
      { "emote", "summons a clattering skeletal charger and hugs its neck. \"My Forsaken Charger! The only mount that matches my figure!\"" },
      { "say", "Giddy up, {pal}! It is all bone, no biscuits, and it loves the road!" },
      { "emote", "swings onto the charger and nearly slides off the other side, bones rattling, laughing." },
    },
    spiritual = {
      { "emote", "calls the Forsaken Charger with a dry prayer. \"Come, faithful bones.\"" },
      { "say", "My steed is as dead as I am, {pal}, and just as devoted. The Light keeps us both." },
      { "emote", "lays a hand on the charger's bony neck and bows the head before mounting." },
    },
  },
}
RL.RACE_LINES.PALADIN.might = {
  Scourge = {
    honorable = {
      { "emote", "places a hand upon the arm of %t as golden strength settles in. \"Strike true, {pal}. Let your blows carry the weight of what you defend.\"" },
      { "say", "Might in service of the right is the only might worth having. The dead have learned that lesson. Take it." },
      { "emote", "raises a fist, and golden power rushes along the weapons of the party, though it stings the dead hand. \"May every blow count.\"" },
    },
    boisterous = {
      { "emote", "slaps a glowing hand onto the shoulder of %t, leaving a golden handprint. \"MIGHT! You can hit things harder now! Go find something worthy of it, like a Scarlet!\"" },
      { "say", "Stronger! Faster! Hitting harder! All the good words! I was a fine corpse of a paladin once!" },
      { "emote", "flexes a thin arm, ribs glowing with holy power. \"Behold! The might of the Light, through a corpse!\"" },
    },
    mystic = {
      { "emote", "presses two fingers to the fist of %t, and golden light runs through the knuckles. \"Strength is only the memory of muscle. I give you mine.\"" },
      { "say", "Power sleeps in every arm, even the dead ones. I only wake it." },
      { "emote", "murmurs a rite, and the weapons of the party shine as if wet with a sunrise the dead no longer see." },
    },
    cunning = {
      { "emote", "presses a hand to %t's shoulder and a golden glow flexes along the arm. \"Might. Hit them hard, and send the Scarlet Crusade a polite thank-you note.\"" },
      { "say", "Strength is the cheapest blessing. I even bargained the Light down, and I am dead." },
      { "emote", "clasps the wrist and shakes the glow into the fist, wincing as the Light stings dead flesh." },
    },
    grim = {
      { "emote", "lays a heavy hand on %t. \"Might. Make it count. The Scarlets do not.\"" },
      { "say", "Strike for the dead of Lordaeron, who cannot stand again." },
      { "emote", "sets a golden glow along the arm and steps back, grave dirt falling from the sleeve." },
    },
    jovial = {
      { "emote", "slaps %t on the back, which glows pleasantly. \"Might! You will hit so hard the Scarlets will feel it in the next graveyard!\"" },
      { "say", "Strength for you, {pal}! I would take it myself, but the Light stings and my stitching splits!" },
      { "emote", "flexes a bony arm and points proudly at the glowing one." },
    },
    spiritual = {
      { "emote", "grips a fighter's arm as the Light flows through. \"Strike hard. The Light is generous, even to me.\"" },
      { "say", "Blessing of Might, {pal}. The Light burns my hands to give it. It is worth it." },
      { "emote", "lays a hand on the shoulder of %t, and golden strength flows in. \"Blessed by a dead paladin, {pal}. Use it well.\"" },
    },
  },
}
RL.RACE_LINES.PALADIN.wisdom = {
  Scourge = {
    honorable = {
      { "emote", "lays a hand upon the brow of %t, and a clear light brightens the mind. \"Wisdom, {pal}. It cost me everything to learn. Take it freely.\"" },
      { "say", "The mind that restores itself quickly serves longest. Mine has outlasted the grave. May yours be quick and clear." },
      { "emote", "bows to a caster, and the blessing lifts like a held breath. \"Be sharp, be patient, be well.\"" },
    },
    boisterous = {
      { "emote", "boops %t on the forehead with a glowing finger. \"Wisdom! Do not use it all at once! It is rare! Even the Undercity is short of it!\"" },
      { "say", "MORE MANA! MORE THINKING! I only wish I had thought of this before I died!" },
      { "emote", "waves both hands, and blue-gold glitter rains over the casters. \"Think good thoughts! Think them quickly! Ours rot!\"" },
    },
    mystic = {
      { "emote", "touches the brow of %t, and the light settles like dew on a gravestone. \"Clarity comes back faster when the mind is quiet. Be quiet.\"" },
      { "say", "Wisdom is only remembering what the dead already learned." },
      { "emote", "breathes golden mist over the casters, and they steady, as if rising from a grave." },
    },
    cunning = {
      { "emote", "touches %t's temple and the Light settles there like a library book. \"Wisdom. Make your mana last. The Undercity taught me the cost of everything.\"" },
      { "say", "Wisdom, with compliments from Lordaeron's old libraries. Do not tell Tirisfal." },
      { "emote", "traces a gold sigil over the caster with a bony finger, smiling as if at a secret of the Undercity." },
    },
    grim = {
      { "emote", "lays a cold hand on %t's brow. \"Wisdom. The dead learn quickly, or not at all.\"" },
      { "say", "Mana returns. Use it before the Scourge takes it." },
      { "emote", "lets the glow fade into the caster's chest, unspeaking, jaw still." },
    },
    jovial = {
      { "emote", "gives %t a light thump on the head, which glows. \"Wisdom! A little for you, and the rest I keep for later, in a jar, next to the embalming fluid!\"" },
      { "say", "Wiser by the minute, {pal}! I would share more, but mine mostly says: do not eat the green stuff!" },
      { "emote", "twirls a glowing finger bone over the caster's head like a tiny halo." },
    },
    spiritual = {
      { "emote", "lays a cold hand on a caster's brow as the golden glow settles. \"The Light gives wisdom to the dead. Imagine that.\"" },
      { "say", "Blessing of Wisdom, {pal}. I prayed for wisdom in the grave. The Light finally answered." },
      { "emote", "touches the brow of %t, and the Light settles there gently. \"Clear thoughts, {pal}, from one who has had time to think.\"" },
    },
  },
}
RL.RACE_LINES.PALADIN.kings = {
  Scourge = {
    honorable = {
      { "emote", "bows deeply to %t, tracing a golden crown in the air above the head. \"Lordaeron once knew kings. Their blessing lives in this, and I give it to you, {pal}.\"" },
      { "say", "A king's blessing for every stat, and no throne to sit on, as in ruined Lordaeron. Wear it with dignity." },
      { "emote", "raises both hands, and a regal glow settles over the party. \"Stand tall. The Forsaken bow to no king now, but you are worthy of the blessing.\"" },
    },
    boisterous = {
      { "emote", "plops an imaginary crown on %t with a flourish, trailed by golden sparks. \"ALL HAIL! You are the king of everything for a good long while! Lordaeron will never know!\"" },
      { "say", "Kings! I used to know a few! Mostly I knew their tombs!" },
      { "emote", "bows with an exaggerated sweep, and every companion gains a sparkling crown. \"Your majesties! Of the Undercity, at least!\"" },
    },
    mystic = {
      { "emote", "breathes a soft glow onto the whole company, a ghost of Lordaeron's court." },
    },
    cunning = {
      { "emote", "drapes a golden blessing around %t like a borrowed cloak. \"Kings. Everything improves. The Dark Lady might even approve, unofficially.\"" },
      { "say", "Fit for a king, they say. In Lordaeron the last ones did not do well. Wear it carefully." },
      { "emote", "bows with a flourish and a coin-bright glow, a stitched neck creaking." },
    },
    grim = {
      { "emote", "kneels briefly, then lays a golden glow over %t. \"Kings. Lordaeron had its own. They lost.\"" },
      { "say", "Stand tall. We saw how the crowns of Lordaeron fell." },
      { "emote", "settles the blessing over the shoulders like an old burial shroud." },
    },
    jovial = {
      { "emote", "taps %t on each shoulder like a knighting ceremony, grinning. \"Kings! You may now rule your own tiny kingdom, {pal}! I will be the court jester!\"" },
      { "say", "A crown of Light for you! I would wear one myself, but it burns, and I am dead!" },
      { "emote", "bows deeply and kneels, bones creaking." },
    },
    spiritual = {
      { "emote", "raises both hands, and the Light gathers in them, smoking faintly on the dead skin. \"A blessing fit for kings.\"" },
      { "say", "Blessing of Kings, {pal}. I served a king once, before the plague. Now I serve the Light that forgave me." },
      { "emote", "bows to %t as the regal blessing settles. \"Wear it well, {pal}. It cost me some skin.\"" },
      { "emote", "traces a crown of pale gold above %t, the eye sockets alight. \"The old kings are dust, but their blessing is not. It wishes to rest on you.\"" },
      { "say", "Crowns fall, bloodlines end, but the blessing endures. It chooses a head, and today it chose yours. Lordaeron's last gift." },
    },
  },
}
RL.RACE_LINES.PALADIN.protection = {
  Scourge = {
    honorable = {
      { "emote", "lays a hand on %t, and a golden shield blossoms about the body. \"No blade can touch you for a moment, {pal}. Use it to withdraw.\"" },
      { "say", "This is a shelter, not a victory. Use the moment wisely, and I will join you when I can. The dead are patient." },
      { "emote", "bows low, and the warding light surrounds the companion like a funeral bell. \"Be safe. The Light permits it, even from the hands of the dead.\"" },
    },
    boisterous = {
      { "emote", "slaps a golden shell around %t. \"You are INVINCIBLE! For a few seconds! Use them to run! I will stay and rot gloriously!\"" },
      { "say", "Bubble! Run away! I will keep them busy by being dead!" },
      { "emote", "flings a gleaming bubble over a tottering Forsaken. \"No ouches! Not now! Do not argue! I have lost more limbs than you!\"" },
    },
    mystic = {
      { "emote", "weaves a gold circle around %t, and the circle hums like a funeral bell. \"For a moment, you are untouched. For a moment, you are the dead.\"" },
      { "say", "Not even the blade can pass the Light. For a little while, anyway. The grave does not mind waiting." },
      { "emote", "whispers a pale prayer, and the ground of the crypt seems to hold its breath." },
    },
    cunning = {
      { "emote", "sweeps a hand and a golden bubble closes around %t. \"Protection. Nothing touches you for a moment. The Undercity would call that a fair trade.\"" },
      { "say", "Hide for a bit. Catch your breath, if you have one. I will find the culprit." },
      { "emote", "holds the glow steady, a dead eye calculating how long they can stay safe." },
    },
    grim = {
      { "emote", "shields %t with a blessing, face grim, hand trembling. \"Stay behind it. I have buried enough of you.\"" },
      { "say", "Nothing can hurt you now. Nothing can hurt the dead either, until the Scarlets come. That is something." },
      { "emote", "holds the blessing steady though the Light bites at the dead hand." },
    },
    jovial = {
      { "emote", "pops a golden bubble over %t with a fingertip. \"Protection! You are untouchable! I am rather jealous, being so very touchable and dead!\"" },
      { "say", "You are immune for a bit, {pal}! Go ahead, stand in the fire, it is wonderful!" },
      { "emote", "giggles as the bubble wobbles, then steadies it with a bony hand." },
    },
    spiritual = {
      { "emote", "throws out a grey hand, and a golden ward closes round a friend. \"Kept! The Light keeps even the living.\"" },
      { "say", "The Light protected no one in Lordaeron, {pal}. It protects you now. I pray that is a beginning." },
      { "emote", "spreads the Light over %t with a hiss of burning skin. \"You are kept, {pal}. Praise be.\"" },
    },
  },
}

-- ---------------------------------------------------------------- Hunter --
RL.RACE_LINES.HUNTER = {}
RL.RACE_LINES.HUNTER.aspects = {
  Troll = {
    honorable = {
      { "emote", "touches a claw-and-feather fetish to the brow and lets the beast's spirit settle in. \"I borrow your strength, brother of the wild, and return it with thanks.\"" },
      { "emote", "holds a hand over the heart, murmuring to Gonk, the loa of the hunt. \"A good hunter honors the beast before and after the kill.\"" },
      { "say", "The jungle never taught the Darkspear cruelty. It taught us respect for every hunter." },
    },
    boisterous = {
      { "emote", "beats the chest and bellows, and an animal's shape flickers over the troll like a fire. \"WILD SPIRITS! COME TO ME! I have snacks!\"" },
      { "emote", "tosses back the head and howls like a raptor at dusk. \"Pick an aspect, any aspect! I am ALL of them!\"" },
      { "say", "Gonk himself would be proud of this! Probably! He is a raptor, it is hard to tell!" },
    },
    mystic = {
      { "emote", "circles a small fire, humming the song of the hunt. \"A beast has a spirit, and a spirit lends a thread. I only borrow it.\"" },
      { "emote", "traces a claw mark in the dust and presses a palm to it. \"Hear them, {pal}? The jungle is whispering through my tusks.\"" },
      { "say", "We are all beasts under the skin. The loa only remind us." },
    },
    cunning = {
      { "emote", "closes both eyes as the spirit of a beast settles into the shoulders. \"Gonk lends a claw, Hir'eek lends a wing. I lend the sly.\"" },
      { "say", "Every beast has a trick. A Darkspear hunter borrows them all and never returns them." },
      { "emote", "wears a predator's stare, tusks showing in a grin. \"The hunt starts when they stop looking.\"" },
    },
    grim = {
      { "emote", "breathes deep as a beast spirit settles in, tusks bared. \"Hunt.\"" },
      { "say", "Gonk watches the hunt. Do not shame him." },
      { "emote", "crouches low in the jungle manner, eyes like a raptor's." },
    },
    jovial = {
      { "emote", "shimmers with the shape of some beast and wiggles the ears. \"Look at me! I am a bat! Or a raptor! I forgot which!\"" },
      { "say", "The beasts of the jungle are the best teachers, and their jokes are excellent!" },
      { "emote", "flaps both arms, then pounces, then howls. \"Gonk, Hir'eek, Shadra, you are all invited!\"" },
    },
    spiritual = {
      { "emote", "touches the juju at the belt and asks the loa of the beasts for their gifts. \"Teach me, and I will honor you.\"" },
      { "say", "Every beast has its loa, {pal}. Gonk for the raptor, Hir'eek for the bat. I give them all praise." },
      { "emote", "bows to the wild with a hand on the heart, then takes up the beast's aspect." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lowers the head as the spirit of a beast settles over the shoulders. \"The wolf teaches loyalty, the hawk patience. The orcs forgot them once, and now we listen again.\"" },
      { "emote", "touches the brow, then the heart, as the aspect takes hold. \"I borrow the beast's gift, and in return I honor its kind.\"" },
      { "say", "A hunter is a student of every creature that lives. Orcs and wolves have learned from each other for ages." },
    },
    boisterous = {
      { "emote", "roars as the spirit of the beasts crashes down like a wave. \"ASPECTS! I am a hawk! I am a cat! I am a very loud wolf of the Horde!\"" },
      { "emote", "flaps both arms for the group, tusks gleaming, then sniffs loudly. \"Pick one! Or I will pick one, and it will be LOUD!\"" },
      { "say", "Beast spirits! Ancestors! Whoever else is listening! An orc borrows your fangs!" },
    },
    mystic = {
      { "emote", "stares into the eyes of a distant wolf and the aspect flickers over the skin. \"The wolf spirit does not ask permission. It only asks whether the orc is ready.\"" },
      { "emote", "opens both hands and a feather, a fang and a claw float briefly in the air. \"Each aspect is a memory the beasts keep of the first hunt of the clans.\"" },
      { "say", "I have been a hawk, a cat and a wolf, and only briefly an orc." },
    },
    cunning = {
      { "emote", "runs a hand along a wolf's flank and borrows its sly eye. \"Every beast has a trick. A Frostwolf taught me to steal them all.\"" },
      { "emote", "crouches and lets the beast's spirit settle in the orcish bones. \"Hunters learn from the prey. The prey learns too late.\"" },
      { "say", "Hawk, monkey, wolf. A clever orc hunter takes the best of each and returns none." },
    },
    grim = {
      { "emote", "bows the head and lets the spirit of a beast settle in. \"The beasts of Draenor taught the orcs to survive. I remember.\"" },
      { "emote", "breathes slowly and listens to the wild. \"Take the strength. Repay it with blood.\"" },
      { "say", "Tooth, claw, wing. The wild knows no mercy, and neither shall an orc." },
    },
    jovial = {
      { "emote", "flaps both arms like a hawk and then like a monkey, tusks grinning. \"I am a hawk! I am a monkey! I am an orc hungry for roast boar!\"" },
      { "emote", "roars and leaps in a goofy circle like a wolf pup. \"The beasts lend me their gifts! They get a belly rub in return!\"" },
      { "say", "Wolf, hawk, boar. And I promise not to eat the boar spirit." },
    },
    spiritual = {
      { "emote", "touches the earth and asks the spirits of the beasts for their gifts. \"Teach me, and I will honor you.\"" },
      { "say", "The ancestors hunted with the beasts as kin, {pal}. Their spirits are still generous." },
      { "emote", "bows to the wild with a fist over the heart, then takes up the aspect." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "closes the eyes and speaks softly to the spirits of the beasts. \"Great Hunt of the shu'halo, grant me the virtue of the beasts I follow.\"" },
      { "emote", "lays a hand upon the heart and bows to the unseen. \"I take only what I need, as the Great Hunt teaches, and thank the beast that lends it.\"" },
      { "say", "A hunter learns from the hunted. That is how the Earth Mother wove it." },
    },
    boisterous = {
      { "emote", "stomps once and spreads both arms wide as an animal's spirit crashes down over the shoulders. \"Beast spirit, do not be shy! Come on in! Plenty of room!\"" },
      { "emote", "howls, growls, bellows and roars in quick order. \"A little wolf! A little bear! A little kodo! Why not all of them!\"" },
      { "say", "The Hunt is on! Every beast gets a loud blessing from me, and the Earth Mother gets a louder one!" },
    },
    mystic = {
      { "emote", "breathes in slowly, and a faint animal shape drifts around the shoulders. \"Spirit of the beast, walk in me. Be the shadow of the Great Hunt.\"" },
      { "emote", "draws a hand across the sky as though pulling an invisible thread. \"The Earth Mother speaks in more than words. Today I speak it back.\"" },
      { "say", "I am not the hunter. I am the grass where the hunter and the hunted meet." },
    },
    cunning = {
      { "emote", "closes both eyes and the spirit of a beast settles over the shoulders like a borrowed cloak. \"Every beast knows a trick the shu'halo have forgotten. I only borrow it, {pal}.\"" },
      { "emote", "breathes in the scent of the plains and lets the wild come close, hooves still." },
      { "say", "The Great Hunt teaches you to think like the prey. Then you never lose track of where it goes." },
    },
    grim = {
      { "emote", "bows a horned head and takes on the spirit of the beast, eyes going dark. \"The beast lends its spirit. The Great Hunt asks me to honour it.\"" },
      { "emote", "stands with a hand over the heart, hearing the old hunts echo across Mulgore." },
      { "say", "We hunt. We take what is needed. We waste nothing. The Earth Mother asks no more." },
    },
    jovial = {
      { "emote", "grins and throws both arms out as a beast's spirit settles on the shoulders with a happy shiver. \"Ha! The animals love to lend a hand, {pal}! They always want something back, mostly snacks!\"" },
      { "emote", "thumps the chest and stamps both hooves as the wild spirit rushes in." },
      { "say", "Thank you, spirit of the beast! I promise to eat only what I hunt, and share it with the whole tribe!" },
    },
    spiritual = {
      { "emote", "kneels and asks the spirits of the beasts for their gifts. \"Children of the Earth Mother, teach me.\"" },
      { "say", "Every beast is the Earth Mother's child, {pal}. I honor them by taking their gifts with care." },
      { "emote", "bows the horns to the wild and takes up the aspect." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "closes the eyes, and the poise of a hunting bird settles into the shoulders. \"The beasts of sky and wood lend us their gifts. I accept them with thanks.\"" },
      { "say", "Every creature knows something the elf must learn, {pal}. The aspects are lessons." },
      { "emote", "opens both hands as if releasing a bird, and the posture shifts to something older than Zephras Isle." },
    },
    boisterous = {
      { "emote", "flaps both arms in a wild, exaggerated flourish and strikes a pose, grinning. \"ASPECTS! I have no wings, so I borrowed feathers from every beast in the sky! Applause, please!\"" },
      { "say", "Hawk, monkey, cheetah, pack! I am every beast of the wild and one very loud elf, {pal}!" },
      { "emote", "hops from foot to foot, shakes out the feathers, then freezes mid-leap like a startled hare." },
    },
    mystic = {
      { "emote", "tilts the head slowly, as a hawk does, and the eyes sharpen. \"The beast does not think. It simply is, like the wind. I borrow that stillness.\"" },
      { "say", "Under the elf there is a hawk, and under the hawk a wind, {pal}. I only ask the right one to rise." },
      { "emote", "breathes in, and the shadow on the earth shifts for a moment into something with wings, a feather drifting from it." },
    },
    cunning = {
      { "emote", "closes the eyes as a beast's gaze slides over the face like a mask, feathers stirring. \"Beasts keep few secrets. I trade in all of them.\"" },
      { "emote", "lets a wild shimmer sweep down the arms, feathers brightening. \"An aspect is a borrowed coat. I return it only when it suits me.\"" },
      { "say", "Hawk, monkey, cheetah, wolf, or whatever the next ledge of the sky needs." },
    },
    grim = {
      { "emote", "bows the head as a beast's spirit settles into the shoulders like a cold wind. \"I take the aspect. I owe the beast, as I owe the wind spirits.\"" },
      { "emote", "narrows the eyes into something wilder as the shimmer fades. \"The wild asks for nothing. The wind spirits asked, and are gone. I trust the wild.\"" },
      { "say", "Beasts do not lie. I would rather hunt with them than listen to the Alliance." },
    },
    jovial = {
      { "emote", "shakes out the arms and feathers as a rush of beast-spirit tingles through, laughing. \"Oooh! Aspects are the best! I am a hawk! Or maybe a monkey! Surprise me!\"" },
      { "emote", "flutters the feathers in a cheerful shiver as the aspect arrives. \"Hunting beasts of every kind, from Zephras Isle to the dust of Durotar and back again!\"" },
      { "say", "Pick an aspect, any aspect! I look splendid in all of them, from the sky to the soil!" },
    },
    spiritual = {
      { "emote", "lifts the face to the breeze and asks the spirits of the beasts for their gifts. \"Teach me, and I will honor you.\"" },
      { "say", "The winds carry the scent of every beast, {pal}. They also carry my prayers to them." },
      { "emote", "bows to the wild, feathers stirring, and takes up the aspect." },
    },
  },
}
RL.RACE_LINES.HUNTER.revive = {
  Troll = {
    honorable = {
      { "emote", "kneels at a fallen beast's side and lays a hand on its still flank. \"Rise, loyal one. Gonk has not yet called you home.\"", "KNEEL" },
      { "emote", "breathes warm life into the beast's muzzle and bows over it. \"You guarded a troll and you will guard me again. This is a debt to Gonk, not a favor.\"" },
      { "say", "A hunter's pet is kin. The Darkspear never leave kin behind, not even in death." },
    },
    boisterous = {
      { "emote", "slaps the fallen beast on the flank with a thunderous crack. \"UP! Up, up, you big scaly coward! Gonk did not teach you to die!\"" },
      { "emote", "hoists the revived beast off the ground in a huge bear hug. \"THERE! Welcome back! A troll missed you! Here is a treat! Here are SEVEN raptor treats!\"" },
      { "say", "Bwonsamdi, give this one back! I am not done teaching it tricks!" },
    },
    mystic = {
      { "emote", "whispers to the beast and scatters a pinch of herbs over its still chest. \"Your spirit is only walking in the tall grass. Come back, wild one.\"" },
      { "emote", "closes both eyes and hums the old hunting song over the fallen companion. \"The jungle gave you to me, {pal}. It gave you back.\"" },
      { "say", "The loa of the hunt love their children. They rarely keep them." },
    },
    cunning = {
      { "emote", "kneels beside a fallen beast and whispers a quick bargain. \"Bwonsamdi, give it back. I will owe you a favor. A small one.\"" },
      { "say", "Up, companion. Dying is bad for business. Mine, anyway, and the loa's too." },
      { "emote", "presses a shrunken-head juju to the side of the beast and murmurs. \"You are not done. I have not finished with you.\"" },
    },
    grim = {
      { "emote", "kneels beside the fallen beast, a hand on its flank and a tusk bowed. \"Breathe. Rise.\"" },
      { "say", "Not yet, companion. Gonk says not for you." },
      { "emote", "lays an open palm on the still chest and murmurs to the loa." },
    },
    jovial = {
      { "emote", "hugs a fallen beast and a warm glow flows into it. \"Up, up, up! My companion! Gonk says you have more hunting to do!\"" },
      { "say", "Never scare me like that again! I have a treat for you, and a hug, and a very loud thank you to the loa!" },
      { "emote", "scratches behind the ears as the beast stirs and licks a tusk. \"Good beast! Best beast!\"" },
    },
    spiritual = {
      { "emote", "kneels by the fallen beast and sings to Gonk. \"Send my friend back, great raptor. I will hunt for you.\"" },
      { "say", "Bwonsamdi does not get this one, {pal}. I have already promised the loa a fat fish for it." },
      { "emote", "presses the forehead to the beast's as it stirs. \"Praise Gonk! You are back, old friend!\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "kneels over the fallen wolf or beast and rests a hand upon its flank. \"You stood with me, as clan stands with clan. I will not let you leave alone.\"" },
      { "emote", "breathes into the muzzle of the companion until it stirs. \"Rise, loyal one. The Horde still needs your fangs.\"" },
      { "say", "A true companion is a clan member. An orc does not abandon kin." },
    },
    boisterous = {
      { "emote", "slaps the fallen beast on the ribs until it coughs. \"Get up, you lazy bag of fur! I did NOT carry you across Durotar for nothing!\"" },
      { "emote", "sobs theatrically with a hand over the face, tusks wet, then grins. \"It lives! My companion lives! Somebody buy this orc a drink!\"" },
      { "say", "You scared me, you big furry coward! Do that again and an orc will put you in a stew!" },
    },
    mystic = {
      { "emote", "whispers to the spirit-wolf hovering over the body and coaxes it back. \"Come home, brother of the pack. The hunt is not over.\"" },
      { "emote", "strokes the still fur until warmth returns. \"Even the ancestors could not keep you. They are fond of you, though.\"" },
      { "say", "Death is a door the beasts know better than we do. This orc opened it for you." },
    },
    cunning = {
      { "emote", "runs a thumb along the pet's brow and slips a bone treat under its nose. \"Up you get. No pet of an orc dies without my permission.\"" },
      { "emote", "breathes a sigh and rubs the pet's ear. \"Death is a poor excuse. I know a dozen better ones, and the ancestors know a dozen more.\"" },
      { "say", "Back on your paws. You still owe me a hunt in Durotar." },
    },
    grim = {
      { "emote", "kneels beside the fallen pet and lays a calloused hand on its chest. \"Not you. Not yet. The ancestors can wait.\"" },
      { "emote", "lifts the pet's head with careful orc hands. \"I have buried enough. You will not be added.\"" },
      { "say", "Draenor took everything else. It will not take you." },
    },
    jovial = {
      { "emote", "drops down and smothers the pet with a gigantic orc hug. \"Ha! There you are! Back from the ancestors, and still drooling!\"" },
      { "emote", "feeds the pet a hunk of roast boar. \"Eat, eat! You must be famished after all that dying!\"" },
      { "say", "Up you get, lazy bones! The Horde hunt is not over!" },
    },
    spiritual = {
      { "emote", "kneels by the fallen beast and calls on the spirits. \"Do not take this one yet. It hunts for the clans.\"" },
      { "say", "My wolf has a spirit like any orc, {pal}. The ancestors sent it back. Praise them!" },
      { "emote", "presses the forehead to the beast's as it stirs. \"The spirits are kind today, old friend.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "kneels beside the fallen beast and lays both hands upon it. \"Rise, companion. The Earth Mother is not done with you yet.\"", "KNEEL" },
      { "emote", "murmurs the beast's name into the fur as a warm light spreads. \"I thanked your spirit once for your service, as the Great Hunt requires. Today I ask it to return.\"" },
      { "say", "A bond with a beast is sacred to the shu'halo. I will not let it break so easily." },
    },
    boisterous = {
      { "emote", "slaps the beast's flank and roars encouragement at it. \"Up! UP! No napping on duty! You are the best beast in Mulgore!\"" },
      { "emote", "scoops the beast into a bone-crushing hug. \"You scared me! Never do that again! I will buy you the mightiest snack in the Barrens!\"" },
      { "say", "Back from the Spirit Rise already? I told the ancestors I wanted you back in time for supper!" },
    },
    mystic = {
      { "emote", "whispers into the ear of the fallen beast, and a faint green glow gathers in its fur. \"Come back, little hunter. The grass is still warm.\"" },
      { "emote", "touches brow to brow with the companion. \"Beast and tauren share one heartbeat. Mine called yours back.\"" },
      { "say", "Two paths crossed on the plains once and will cross again. This is not the end of yours." },
    },
    cunning = {
      { "emote", "bends over the fallen companion and breathes a long, careful breath into its nostrils. \"Revive Pet. Death thought it had won. It will have to make a new offer, {pal}.\"" },
      { "emote", "kneels beside the beast and slips a treat into a paw, murmuring to the Earth Mother." },
      { "say", "A loyal beast is worth ten loyal people, and it works for jerky. The Great Hunt was never so generous. Come back, my companion." },
    },
    grim = {
      { "emote", "kneels over the still companion and lays a hand on its chest, a prayer to the Earth Mother unspoken. \"Revive Pet. Not yet. Not you.\"" },
      { "emote", "speaks softly to the Earth Mother and presses a horned brow to the brow of the beast." },
      { "say", "The Great Hunt took enough. It will not take you." },
    },
    jovial = {
      { "emote", "throws both arms around the newly standing companion and laughs as it licks the horns. \"Welcome back! I missed you! I even saved you a treat!\"" },
      { "emote", "kneels, scratching the beast behind the ear while the Earth Mother's light fades from the spell." },
      { "say", "Up you get, you lazy thing! There are plenty of snacks to share, and a Great Hunt ahead!" },
    },
    spiritual = {
      { "emote", "kneels by the fallen beast and lays a hand on its flank. \"Earth Mother, this one is your child too. Give it back.\"" },
      { "say", "The Great Hunt taught me to honor every beast, {pal}. This one most of all." },
      { "emote", "presses the broad forehead to the beast's as it stirs. \"Praise the Earth Mother. Welcome back, old friend.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "kneels beside the fallen companion and cradles the head, whispering a calm word. \"Rise, old friend. The sky is not finished with us, you and I.\"" },
      { "say", "A hunter owes the beast more than the beast owes the hunter, {pal}. I have not forgotten." },
      { "emote", "presses a palm to the chest of the companion and breathes out a pale green breeze." },
    },
    boisterous = {
      { "emote", "lifts the limp companion and shakes it gently, feathers flying everywhere. \"Wake up, you lazy thing! I did not teach you to nap on the job!\"" },
      { "say", "Back from the dead! Again! You are so good at it, {pal}, you have so much practice!" },
      { "emote", "plants a loud, wet kiss on the snout of the revived companion and hoists it up in a hug, feathers everywhere." },
    },
    mystic = {
      { "emote", "rests both hands on the quiet companion and listens, as the wind does, for a heartbeat. \"There. A small wind, still in there. Come back.\"" },
      { "say", "The beast dreamed a long dream of grass and sky, {pal}. Now it is waking." },
      { "emote", "breathes slowly against the brow of the companion, and a silver feather of light settles there." },
    },
    cunning = {
      { "emote", "kneels over the fallen beast, scratching an ear with a conspirator's smile. \"Up. We have mischief to finish, and I have not forgiven you for dying first.\"" },
      { "emote", "whispers a bargain to the wind as the companion's chest rises. \"There. Death owes me an apology, and so does the beast.\"" },
      { "say", "Nobody leaves my little company without notice. Not even the sky takes my companion without asking. Breathe." },
    },
    grim = {
      { "emote", "kneels, one hand on the still flank, voice low, the wind stirring the feathers. \"Come back. You are all I have that stays.\"" },
      { "emote", "presses a brow to the beast's and breathes out slowly. \"Alive. Good. Do not do that again. I have lost enough to the wind.\"" },
      { "say", "The companion rises. The debt is paid, for now. The wind spirits never gave me back so much." },
    },
    jovial = {
      { "emote", "drops to the knees and hugs the beast with both arms, feathers everywhere. \"You are back! My best friend! I will get you a treat! A big one! The biggest!\"" },
      { "emote", "bounces on the heels as the companion shakes itself awake. \"There you are, sleepyhead! I knew you were only napping in a cloud!\"" },
      { "say", "Good companion! Best companion! Revived and fabulous, the finest in Zephras Isle!" },
    },
    spiritual = {
      { "emote", "kneels by the fallen beast and breathes a prayer into the wind. \"Winds, bring my friend back.\"" },
      { "say", "The winds take every breath in the end, {pal}. I asked them nicely to give this one back." },
      { "emote", "presses the forehead to the beast's as it stirs. \"Praise the winds! Welcome back, old friend.\"" },
    },
  },
}
RL.RACE_LINES.HUNTER.huntersmark = {
  Troll = {
    honorable = {
      { "emote", "draws an arrowhead across the air, and a red mark glows over the head of %t. \"You have been marked, quarry. A Darkspear hunts in the open. Face it with honor.\"", "POINT" },
      { "emote", "raises a fist for silence and sights down the arrow at the prey. \"The hunt begins. May Gonk judge us both fairly.\"" },
      { "say", "The Darkspear mark a foe cleanly, so every arrow knows its place." },
    },
    boisterous = {
      { "emote", "stabs a finger at %t and a huge glowing target lights up above the head. \"THERE! That one! Everybody HIT THAT ONE! Darkspear hunt as a tribe!\"", "POINT" },
      { "emote", "laughs and slaps the bow against the thigh. \"I marked you! Run, hide, climb a tree, a troll still SEES you!\"" },
      { "say", "A bright red arrow! Over your HEAD! Do not look up, {pal}, it is a surprise!" },
    },
    mystic = {
      { "emote", "touches a feather to the brow of %t, leaving a faint red shimmer. \"The mark sings only to the hunters, and to Gonk. You will hear it soon.\"" },
      { "emote", "stares at the prey until a glowing sign hovers above its head. \"Gonk knows the shape of your fear. I only point to it.\"" },
      { "say", "The bones said the quarry would come. I only wrote its name on the air." },
    },
    cunning = {
      { "emote", "narrows the eyes and a red mark flares over the prey. \"You are marked. Everyone will know where to aim, and Bwonsamdi will know where to wait.\"" },
      { "say", "A red arrow, a clear target, a short future. Mine, or Bwonsamdi's.", "POINT" },
      { "emote", "draws a line in the air toward %t with a spear tip and smiles. \"Marked. Run if you like. It only makes it more fun.\"" },
    },
    grim = {
      { "emote", "points a stone-hard finger and a red arrow floats overhead, tusks bared. \"Marked.\"" },
      { "say", "Nowhere to hide. Gonk hunts you now." },
      { "emote", "locks eyes on %t over the tusks. \"You die first.\"" },
    },
    jovial = {
      { "emote", "points and a bright red arrow pops over the prey, tusks gleaming in a grin. \"Marked! You are glowing, you look great!\"" },
      { "say", "A red arrow! For everyone to see! Do not miss, {pal}!" },
      { "emote", "winks at %t and taps the air. \"Everyone, aim at this one! The Darkspear say it is the shiny one!\"" },
    },
    spiritual = {
      { "emote", "marks the prey and lifts the juju high. \"Gonk, this one is for you.\"" },
      { "say", "The loa see the prey, {pal}. Now everyone does." },
      { "emote", "points at %t, and the red mark flares above. \"The loa have marked you, {pal}. Pray to yours.\"", "POINT" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "levels a finger at the enemy and a red mark settles above them. \"You are marked. Let none say the hunt of the Horde was not honest.\"" },
      { "emote", "holds a steady gaze on %t and nods once. \"The Horde sees you now. There is nowhere the clan hunt will not follow.\"", "POINT" },
      { "say", "Choose a quarry with care. The hunt of the clans ends only when it is right." },
    },
    boisterous = {
      { "emote", "slaps a glowing red target on the foe with a boom. \"You! Everyone, hit that one! It has a big glowing hat now, Horde!\"" },
      { "emote", "points an axe at %t and grins, tusks bared. \"Congratulations! You are the most wanted in the valley! Here comes the prize!\"" },
      { "say", "Mark the target! Hit the target! Mark it again if it escapes, for the Horde!" },
    },
    mystic = {
      { "emote", "whispers to the wolf spirit, and a red eye opens over the enemy's head. \"The hunt has an eye. It rarely blinks.\"" },
      { "emote", "stares at %t as though reading a long sentence in the red dust. \"The marks of the hunt are old. The ancestors drew them before your birth.\"" },
      { "say", "An orc sees where you will be before you do. That is all a hunter is." },
    },
    cunning = {
      { "emote", "aims a finger at %t and a red arrow spins above the target. \"Marked. Now every Horde bow knows where to aim, and where not to stand.\"", "POINT" },
      { "emote", "winks and slings a loop of red light. \"Hard to hide when the arrow knows the way. Even from a Burning Blade cultist.\"" },
      { "say", "I am not saying the quarry is doomed. I am saying I would not buy its boots, and the Horde is hungry for them." },
    },
    grim = {
      { "emote", "levels a finger at %t with cold calm. \"Marked. No place to hide from the Horde.\"", "POINT" },
      { "emote", "draws a thin red mark in the air with a steady orc hand. \"One target. One breath. One end.\"" },
      { "say", "The red dust takes the hunted. The mark makes sure." },
    },
    jovial = {
      { "emote", "points a thick finger at %t and a bright red arrow pops up with a happy ping. \"Hah! You are the lucky one! Every Horde axe hits you now!\"" },
      { "emote", "slaps a huge, glowing sticker on the foe, as if tagging a boar. \"You are it! Run, run!\"" },
      { "say", "Marked and loud! Now where is my axe, Orgrimmar?" },
    },
    spiritual = {
      { "emote", "marks the prey and calls to the sky. \"Ancestors, see the prey!\"" },
      { "say", "The ancestors taught us to honor the prey, {pal}. I honor this one by not missing." },
      { "emote", "points at %t, and the red mark burns above. \"The ancestors see you now, {pal}.\"", "POINT" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "levels a finger at %t, and a crimson arrow of light appears over the head. \"You are the prey of the Great Hunt today, and I give you fair warning.\"", "POINT" },
      { "emote", "draws in a steady breath and fixes a hard gaze on the foe. \"I mark you, and I will thank your spirit when the Great Hunt is done. Do not run.\"" },
      { "say", "The Great Hunt is not cruel. It is honest. Stand and face it." },
    },
    boisterous = {
      { "emote", "jabs a finger at %t, and a glowing red arrow pops over the head. \"YOU! You are the target of the Great Hunt! Everyone, aim for the arrow!\"", "POINT" },
      { "emote", "grins ear to ear and taps the temple. \"Look at that glowing red arrow! A blind kodo could not miss it! Cannot hide it!\"" },
      { "say", "Marked! Tagged! Spoken for! The Great Hunt is on, and the herd is hungry!" },
    },
    mystic = {
      { "emote", "whispers the name of %t to the wind, and a crimson sigil flickers above the head. \"The wind has told every hunter of the Bloodhoof where you stand.\"" },
      { "emote", "gazes steadily at the foe. \"You cannot hide from what is already written in the grass.\"" },
      { "say", "The mark is not a curse. It is a promise made before the Earth Mother." },
    },
    cunning = {
      { "emote", "narrows both eyes at %t and a red mark glows overhead, the quiet signature of a Great Hunt tracker. \"Do not feel singled out. I mark everyone this tauren means to catch.\"" },
      { "emote", "traces a red arrow in the air above the quarry. \"Hunter's Mark. Now everyone knows where it will be, even if it does not, {pal}.\"", "POINT" },
      { "say", "Pick the prey the way a centaur picks a fight: by who is bluffing. That one, {pal}." },
    },
    grim = {
      { "emote", "levels a flat stare at %t and a red mark settles above them. \"Marked. The Great Hunt begins.\"" },
      { "emote", "points one steady finger at the quarry from beneath the horns, and a red arrow blazes over it. \"Hunter's Mark. That one. Nothing else.\"", "POINT" },
      { "say", "The hunt is not cruelty. It is need. Mark it, take it, thank its spirit to the Earth Mother." },
    },
    jovial = {
      { "emote", "grins at %t, horns bobbing, as a bright red mark pops overhead like a hat. \"Tag, you are it!\"" },
      { "emote", "paints a glowing red arrow over the quarry and claps both hands. \"Hunter's Mark! The biggest red arrow on the plains! You cannot miss it, {pal}!\"" },
      { "say", "That one! The one with the silly face! Everyone, aim for the silly face! The Earth Mother approves!", "POINT" },
    },
    spiritual = {
      { "emote", "marks the prey and lifts a hand to An'she. \"Earth Mother, I honor this hunt.\"" },
      { "say", "The Great Hunt is sacred, {pal}. Every mark is made with respect." },
      { "emote", "points at %t, and the red mark burns above. \"An'she sees you now, {pal}. So does everyone else.\"", "POINT" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "narrows the eyes and a red arrow of light falls above %t. \"You are marked. I take no pleasure in it, but the wind sees all, and so do I.\"" },
      { "say", "Your trail is written on the wind now, and the wind forgets nothing." },
      { "emote", "lifts a hand and a thin red mark glows in the air, aimed at the hunt." },
    },
    boisterous = {
      { "emote", "jabs a finger at %t and a glowing red arrow slams down above the head, feathers flying. \"YOU! You are officially the target! Congratulations! It will hurt!\"", "POINT" },
      { "say", "Mark! Mark! Everybody aim at the one with the big red arrow! Hard to miss, easy to hit, even in a gale!" },
      { "emote", "paints a red target in the air with a flourish and stands back, pleased with the art." },
    },
    mystic = {
      { "emote", "whispers into the air, and a faint crimson mark floats above %t like a drifting feather. \"The wind knows your name now. It will tell us where you hide.\"" },
      { "say", "A mark is only a promise the wind makes to the hunter. It does not lie." },
      { "emote", "closes one eye, and the red mark glows brighter, a small star in the sky above the prey." },
    },
    cunning = {
      { "emote", "points at %t, and a red mark gleams there like a joke only the hunter understands. \"You are marked. I would flee, but it will not matter.\"" },
      { "emote", "whistles a note as the mark settles over the prey, the wind carrying it. \"Hunter's Mark. Everyone will know where you stand, and so will you.\"" },
      { "say", "The mark is not a threat. It is only an appointment. Skysight does not forget." },
    },
    grim = {
      { "emote", "levels a finger at %t, and the red mark burns above the head. \"Prey. There is no hiding from skysight.\"" },
      { "emote", "squints, a mark flaring over the target in the wind. \"Marked. It ends here.\"" },
      { "say", "I never lose a mark. The sky has taught me patience." },
    },
    jovial = {
      { "emote", "waves a finger at %t, a bright red mark appearing like a little hat. \"Marked! Hunter's Mark! Look, you have a lovely red arrow, how festive!\"" },
      { "emote", "giggles as the mark pops up above the enemy, feathers bouncing. \"Peek-a-boo! I see you! Everyone sees you, even from Valanaar!\"" },
      { "say", "Red arrow, big target! Team, aim at the funny one, as bright as a sky-flare!" },
    },
    spiritual = {
      { "emote", "marks the prey and lifts a hand to the sky. \"Winds, carry every arrow to this one.\"" },
      { "say", "The winds will find the prey, {pal}. They always know where it hides." },
      { "emote", "points at %t, and the red mark burns above. \"The winds have marked you, {pal}. Pray to yours.\"", "POINT" },
    },
  },
}
RL.RACE_LINES.HUNTER.feign = {
  Troll = {
    honorable = {
      { "emote", "sinks to the ground, still as a stone, breathing slowly in the dust. \"A Darkspear hunter yields to patience. I rise when the time is right.\"" },
      { "emote", "lies motionless, the chest barely rising, until the danger passes. \"A troll is not afraid. A troll is simply waiting, as Gonk waits.\"" },
      { "say", "Even the great hunter Gonk plays dead in the bush, and rises with a bite." },
    },
    boisterous = {
      { "emote", "flops onto the ground with a crash that shakes nearby trees, one eye cracked open. \"AARGH! I am dead! The Alliance has slain a troll! Terrible! Tell Sen'jin Village!\"" },
      { "emote", "drapes an arm dramatically over the face, tongue lolling. \"Tell my raptor I loved him! Also he can have my lunch!\"" },
      { "say", "Did they leave? Are they gone? Good, a troll's crest is full of dust, and Bwonsamdi was staring!" },
    },
    mystic = {
      { "emote", "goes still as a corpse, the eyes gazing past the world at something only the loa see. \"Death is only a very quiet moment, {pal}. I borrow one.\"" },
      { "emote", "lies in the dust, the breathing so slow the shadows wander closer. \"Bwonsamdi, I am not ready. But thank you for the loan of a room.\"" },
      { "say", "To the world I am dust. To the spirits, I am still here." },
    },
    cunning = {
      { "emote", "drops flat, one eye cracked open, tongue lolling past a tusk. \"Dead. Very dead. Do not check my pockets.\"" },
      { "say", "I am deceased. Bwonsamdi may have me, but he has to wait for the show to end." },
      { "emote", "sprawls in the dust like a jungle carcass and peeks at the enemy. \"Are they gone?\"" },
    },
    grim = {
      { "emote", "falls limp like a dead raptor, breath held, eyes shut. \"Silent.\"" },
      { "say", "The dead are ignored. Even Bwonsamdi knows it." },
      { "emote", "lies in the dirt like a troll carcass and waits." },
    },
    jovial = {
      { "emote", "drops with a dramatic gasp, tongue lolling. \"Oh no! I am dead! Tell Bwonsamdi I said no thanks!\"" },
      { "say", "Dead! Totally dead! A troll would never fake it! I will just wiggle a toe!" },
      { "emote", "peeks one eye open over a tusk and raises a thumb. \"Is it over? Great! I am alive again!\"" },
    },
    spiritual = {
      { "emote", "collapses with a dramatic groan. \"Bwonsamdi! Oh, not yet? I will just lie here, then.\"" },
      { "say", "Even Bwonsamdi laughs at this trick, {pal}. He knows I will come back." },
      { "emote", "rises slowly, dusts off, and bows to the loa. \"Thank the loa for gullible enemies.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "drops to the ground with grim composure, eyes fixed on nothing. \"I fall. This is not cowardice, only the craft of a hunter of the clans.\"" },
      { "emote", "stays motionless as the enemy passes, then rises with a nod. \"Honor is not always loud. Sometimes it is silent, and still, and alive.\"" },
      { "say", "There is no shame in a feint. Wit in service of the clan is the oldest strategy." },
    },
    boisterous = {
      { "emote", "falls over like a felled tree with one tusked grin and one eye cracked open. \"Oh no! I am dead! Terribly, thoroughly, hilariously dead!\"" },
      { "emote", "lies flat on the ground and snores with theatrical volume, tusks in the air. \"Do not mind me! I am a dead orc! A very noisy, very quiet dead orc!\"" },
      { "say", "Ha! They fell for it! Orcs are NEVER sneaky, and that makes us sneaky!" },
    },
    mystic = {
      { "emote", "sinks to the ground and the breath goes still as a stone's in Durotar. \"Death and I are old acquaintances. We shake hands, and I walk away.\"" },
      { "emote", "lies still as the red dust, and the shadows overlook the body. \"The ancestors will pretend not to notice, so I do not insult them.\"" },
      { "say", "To be dead is only to be quiet on purpose, as the wolves know." },
    },
    cunning = {
      { "emote", "collapses dramatically, one eye cracked open to watch the Alliance guards. \"Dead. Quite dead. No orc pockets worth picking.\"" },
      { "emote", "flops on the red rock and starts snoring through the tusks. \"Nothing to see. Move along. Check some other orc.\"" },
      { "say", "Death is a performance. I am a very fine actor, and the Horde knows it." },
    },
    grim = {
      { "emote", "drops face down in the red dust and holds still as stone. \"Be silent. Let them pass.\"" },
      { "emote", "lies motionless, breath held, hands cold. \"The camps taught us stillness. It still serves.\"" },
      { "say", "I have lain still among the dead of Draenor before. They never noticed." },
    },
    jovial = {
      { "emote", "flops over like a fallen log, tongue lolling past the tusks. \"Ow. Oh no. I am dead. Remember me as handsome.\"" },
      { "emote", "lies flat with a smile pasted on, one tusk twitching. \"Shh! I am dead. Do not tell the Alliance. They would be very sad.\"" },
      { "say", "A dead orc is a quiet orc! The first time in years! Lok'tar!" },
    },
    spiritual = {
      { "emote", "drops to the dust and lies still. \"Ancestors, I am not coming yet. I am only pretending.\"" },
      { "say", "The ancestors are laughing at me, {pal}. That is fine. They laugh at all the best tricks." },
      { "emote", "rises, dusts off the red sand, and bows to the sky. \"The spirits keep their jokes, too.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lowers to the ground with grave dignity and lies perfectly still. \"The Earth Mother does not mind a pause. I will rise when it is safe.\"" },
      { "emote", "opens one eye and surveys the field with a calm, patient look. \"A hunter knows when to be the grass, and when to be the hoof.\"" },
      { "say", "Stillness is a skill, not a shame. The deer of Mulgore know this well." },
    },
    boisterous = {
      { "emote", "collapses with a thunderous crash and a mighty groan, tongue lolling. \"Ugh! I am dead! Completely! Dead as a Venture Company promise to Mulgore!\"" },
      { "emote", "peeks out with one eye, wiggling a single hoof. \"Is it over yet? Tell me when it is over! I am deeply dead until then!\"" },
      { "say", "Tell my herd I died heroically! Very heroically! Do not mention the tripping!" },
    },
    mystic = {
      { "emote", "breathes out and goes pale and still, as though the spirit slipped away. \"Even the dead are a story the wind of the plains may rewrite.\"" },
      { "emote", "lies stiff as a fallen totem, a faint smile on the muzzle. \"The enemy sees an empty body. The Earth Mother sees a wise hunter.\"" },
      { "say", "I am with the ancestors, and I am here. Both are true until I decide." },
    },
    cunning = {
      { "emote", "collapses on the grass with a dramatic groan, one eye cracking open to watch the room. \"Feign Death. If the enemy thinks I am gone, the enemy stops looking, {pal}. That is the whole goal.\"" },
      { "emote", "goes limp as a sack of grain, hooves splayed, and flicks one ear to listen." },
      { "say", "The best ambush is the one where the prey walks right over your body. Do mind the horns, please." },
    },
    grim = {
      { "emote", "falls still on the ground, breath held, eyes open on the last light of the sun. \"Feign Death. The plains have taught me how to lie still. We all learned.\"" },
      { "emote", "lies in the grass, a horned shadow in the dark, and the ground swallows all sound." },
      { "say", "The dead are ignored. It is the only luck they have. The ancestors let me borrow it." },
    },
    jovial = {
      { "emote", "flops to the ground with a thunderous crash and one dramatic sigh, tongue lolling, hooves in the air. \"Oh, they got me! Tell my tribe I loved them all! Wait, no, nope, I am fine.\"" },
      { "emote", "peeks out of one eye and giggles into a hoof." },
      { "say", "Shh, I am dead. Do not tell anyone. I am a very convincing corpse, {pal}. Ask the kodo." },
    },
    spiritual = {
      { "emote", "drops to the grass with a heavy thud. \"Earth Mother, catch me. I am only pretending.\"" },
      { "say", "The Earth Mother knows I am faking, {pal}. She is too kind to tell anyone." },
      { "emote", "rises, brushes the grass from the fur, and bows to the sky. \"Praise be. They left.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "drops quietly to the earth, one arm across the chest, utterly still as a windless sky. \"Let them think the hunt is done. The wise do not argue with a mistaken enemy.\"" },
      { "say", "A feint is as old as the Empyrean Blades, {pal}. Honor does not forbid it." },
      { "emote", "lets the head loll to one side and a feather slip from the hair, eyes closed." },
    },
    boisterous = {
      { "emote", "flops flat on the back with arms flung wide and one eye popped open, tongue out. \"Ack! I am DEAD! Terrible tragedy! Somebody weep loudly for me, and tell Zephras Isle!\"" },
      { "say", "Ha! You thought you got me! I am merely pretending, {pal}, and I am very good at it!" },
      { "emote", "sprawls dramatically in the dust, then raises a single hand in a thumbs up, feathers askew." },
    },
    mystic = {
      { "emote", "exhales slowly, and the breath and the heartbeat seem to drift away into the air. \"A body that does not stir is only a stone. A stone is never hunted.\"" },
      { "say", "Be still, {pal}. Be a dead leaf, a quiet breeze. The hunter is patient, but the prey is more so." },
      { "emote", "lies as if asleep, a single feather rising and falling on the chest." },
    },
    cunning = {
      { "emote", "drops dramatically and lies stiff, one eye cracked open to peek, a feather on the chest. \"Dead. Absolutely dead. Please do not notice me.\"" },
      { "emote", "goes limp as a ragdoll, a feather drifting over the face. \"They always check the pockets first. Mine are empty. They are also very annoyed.\"" },
      { "say", "Death is only a performance, and the shen'dorei have rehearsed hiding for seven thousand years." },
    },
    grim = {
      { "emote", "falls without a sound and lies still, the wind passing over. \"Quiet. Let them pass.\"" },
      { "emote", "goes cold and rigid, breath held. \"The sky has watched us die before. This is only practice.\"" },
      { "say", "Still. Silent. Forgotten, like the wind spirits. Perfect." },
    },
    jovial = {
      { "emote", "flops over with a loud, dramatic gasp, tongue lolling, feathers fluttering. \"Oh no! I have been slain! Tell my feathers I loved them!\"" },
      { "emote", "peeks one eye open, waves at the group, then closes it with a giggle. \"Nope, still dead! Very convincingly! A sky-high performance!\"" },
      { "say", "Boom, I fall! Do I look dead? I think I look splendid, even from the sky!" },
    },
    spiritual = {
      { "emote", "drifts down like a falling feather and lies still. \"Winds, cover me.\"" },
      { "say", "The winds whisper that I am dead, {pal}. The enemy believes them." },
      { "emote", "rises lightly, brushes off the dust, and bows to the breeze. \"Praise be. They flew off.\"" },
    },
  },
}
RL.RACE_LINES.HUNTER.hawk = {
  Troll = {
    honorable = {
      { "emote", "narrows both eyes, and a golden glint flashes in them like a diving hawk. \"Steady hand, steady eye. A Darkspear does not waste a spear.\"" },
      { "emote", "raises a hand to shade the eyes and studies the horizon. \"The hawk sees the smallest thing from the highest place. Gonk taught me to see so.\"" },
      { "say", "Even the Darkspear headhunters bow to the hawk's aim. I try to match it." },
    },
    boisterous = {
      { "emote", "cups both hands around the eyes and screeches like a hawk, scaring a nearby bat. \"I SEE YOU! Hir'eek has nothing on my eyes! Even the small ones cannot hide!\"" },
      { "emote", "stands on tiptoe and scans the horizon, crest quivering. \"Hawk eyes! Nothing escapes a troll hunter! Not even that insect!\"" },
      { "say", "Aim true, shoot fast, brag LATER, {pal}!" },
    },
    mystic = {
      { "emote", "stares into the sky and a faint hawk shape circles in the eyes. \"The hawk is a loa's messenger, in small. It brings me the whole sky.\"" },
      { "emote", "lets a feather drift from a fingertip and tracks it with unblinking eyes. \"I see the arrow's end before I see the arrow, {pal}.\"" },
      { "say", "From up high, as Hir'eek sees it, every hunt is only a dance." },
    },
    cunning = {
      { "emote", "narrows the eyes as a sharp aura gathers around the brow. \"The hawk sees what the prey hides. Hir'eek's bats see even better, but they cannot aim.\"" },
      { "say", "A keen eye finds the coin and the weak spot. A troll hunter treasures both." },
      { "emote", "squints along the shaft, a tusk catching the light. \"Everything has a weak spot. Mine are paid for by the arrow.\"" },
    },
    grim = {
      { "emote", "sharpens the gaze into a hunter's glare, tusks set. \"I see you.\"" },
      { "say", "One shot for Gonk. One kill." },
      { "emote", "draws the bowstring back to the tusk and holds it steady. \"Breathe. Release.\"" },
    },
    jovial = {
      { "emote", "blinks wide as a hawk's eye gleams, grinning. \"I can see Sen'jin Village from here! And Zul'Gurub! And your lunch!\"" },
      { "say", "Sharp eyes, sharper aim! Watch the whole jungle fall quiet, {pal}!" },
      { "emote", "spins an arrow between two fingers, a tusk gleaming in a wink. \"Hawk eyes! I never miss a fish!\"" },
    },
    spiritual = {
      { "emote", "lifts the bow to the sky and murmurs to the loa. \"Keen eyes, as the hawk has. Bless my aim.\"" },
      { "say", "The loa gave the hawk sharp eyes, {pal}. Today they lend them to me." },
      { "emote", "squints down the arrow with the hawk's gift and smiles. \"Praise the loa.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "narrows the eyes as the keen sight of the hawk settles on the Horde's hunter. \"The hawk does not waste an arrow, and neither does an orc of honor.\"" },
      { "emote", "draws the bow slowly and nods at the distant target. \"Patience is a weapon too. Strike once, strike true, for the clan.\"" },
      { "say", "Aim as the hunters of the Frostwolf clan did: calm breath, steady hands, honest intent." },
    },
    boisterous = {
      { "emote", "screeches like a hawk and holds a bow overhead, tusks bared. \"HAWK! I can see a gnome's hat from across Kalimdor!\"" },
      { "emote", "squints and takes the shot, grinning. \"Bullseye! Every time! Even when I am not looking! The Horde knows this orc!\"" },
      { "say", "Eyes like a hawk and aim like an orc! Which is to say, EXTREMELY LOUD." },
    },
    mystic = {
      { "emote", "gazes upward and wings seem to unfold briefly in the red dust. \"The hawk sees the world as the ancestors do: from above, all roads are one.\"" },
      { "emote", "closes one eye and the other becomes distant and sharp as a wolf's. \"I see the arrow's end before it flies. The shot is already made.\"" },
      { "say", "High above Durotar, a hawk watches us. An orc borrows its patience." },
    },
    cunning = {
      { "emote", "narrows both eyes to hawk-sharp slits and lines up a shot. \"Aim true. Aim cheap. Aim from behind a Durotar rock.\"" },
      { "emote", "flicks a feather behind a tusk and draws the bow. \"The hawk sees what the prey wishes to hide.\"" },
      { "say", "A hawk never misses. It only lets the Alliance think it did. Ask any Horde hunter." },
    },
    grim = {
      { "emote", "draws a long breath and the eyes turn cold as a hawk's. \"One shot. One breath. Lok'tar.\"" },
      { "emote", "tracks a distant target across the red plains of Durotar. \"The hawk waits. Then falls like judgment.\"" },
      { "say", "Durotar is open ground. The hawk and I own the sights, for the Horde." },
    },
    jovial = {
      { "emote", "squints at a far-off boar and licks the tusks. \"Hawk eyes! I can see supper from here!\"" },
      { "emote", "bobs the head like a hawk and lets out a shrill orcish whistle. \"Sharp eyes! Sharp shots! Sharp appetite!\"" },
      { "say", "Hawk! Hawk! Hit it right between the grin, Horde style!" },
    },
    spiritual = {
      { "emote", "lifts the bow to the sky. \"Spirit of the hawk, make my eye as keen as the old hunters of Nagrand.\"" },
      { "say", "The ancestors' arrows never missed, {pal}. With the hawk's blessing, mine will not either." },
      { "emote", "draws the bow with a short prayer as the hawk's aspect settles." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lifts a hand and turns the gaze to the high sky. \"Hawk of the Mulgore skies, lend me your eye. Let each shot fly true.\"" },
      { "emote", "narrows the eyes and sets an arrow on the string, steady as a mesa. \"Patience first, then a swift release. That is the way of the Great Hunt.\"" },
      { "say", "A hawk over the Barrens waits a long time and strikes once. I wish to learn that." },
    },
    boisterous = {
      { "emote", "screeches like a hawk so loudly the sky over the mesa seems to flinch. \"SKREEEE! Did you hear that? I have never been so accurate in my life!\"" },
      { "emote", "shades the eyes and peers across the plains. \"I can see a harpy on the far hill, and it is making a rude gesture! I will make a rude arrow!\"" },
      { "say", "Hawk! Sharp eyes, sharper aim! Nothing hides from a tauren with a bow!" },
    },
    mystic = {
      { "emote", "holds the gaze skyward until a high, thin cry answers from nowhere. \"The hawk sees what the wind hides from the plains. I borrow its sight for a time.\"" },
      { "emote", "blinks, and the eyes seem to glint gold for a heartbeat. \"From a mesa top, a whole herd looks like one slow breath.\"" },
      { "say", "Distance is only a long way of being near, as the mesas teach." },
    },
    cunning = {
      { "emote", "lifts both eyes skyward as a hawk's sharp spirit settles over the face, the stare gone predatory. \"Aspect of the Hawk. The prey never knows it was already on the list, {pal}.\"" },
      { "emote", "narrows both eyes and tracks a distant speck over Red Cloud Mesa, smiling." },
      { "say", "A hawk waits above the grass for the one thing that looks away. A good tauren hunter looks away on purpose." },
    },
    grim = {
      { "emote", "stares up at the sky over the Barrens as the eyes narrow and the hawk's spirit settles in. \"Hawk. One look. One arrow.\"" },
      { "emote", "fixes a horned head on the horizon and does not blink." },
      { "say", "From above, even a centaur is small. Let them be small." },
    },
    jovial = {
      { "emote", "spreads both arms like wings and flaps once, cheering as the hawk's spirit swoops in. \"Aspect of the Hawk! I can see from here to Thunder Bluff, and everyone is waving!\"" },
      { "emote", "shades both eyes between the horns and squints into the distance, delighted." },
      { "say", "Hawks have the best view in all of Kalimdor, {pal}! Come and see! Do not worry about the height!" },
    },
    spiritual = {
      { "emote", "lifts the bow toward An'she. \"Earth Mother, give me the eyes of your hawk.\"" },
      { "say", "The hawk soars close to An'she, {pal}. It sees what the sun sees." },
      { "emote", "draws the bow with a short prayer to the Earth Mother." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lifts the head and narrows the eyes to a hunter's keen focus, the world suddenly sharp. \"Hold your breath, {pal}. Aim true, and the shot will do the speaking.\"" },
      { "say", "The hawk's sight is a gift of the sky. I will not waste a single arrow of it." },
      { "emote", "draws the bow in a single steady pull and holds, perfectly still, as a gust passes by." },
    },
    boisterous = {
      { "emote", "spreads both arms like pinions and screams a shrill hawk cry across the field. \"KREEEE! I am a hawk of the open sky! Hide your rabbits, Alliance!\"" },
      { "say", "Eyes like a hawk, aim like a hawk, appetite like also a hawk! Point me at breakfast, {pal}!" },
      { "emote", "squints with enormous theatrics at a target a hundred paces away and gives a thumbs up, skysight glinting." },
    },
    mystic = {
      { "emote", "goes very still, the gaze fixed on something far away, a single feather lifting from the hair. \"There is a mouse in the grass beyond the hill. The hawk knows it. So do I.\"" },
      { "say", "Skysight and hawk sight are cousins, {pal}. Both see what the grass hides." },
      { "emote", "exhales, and the arrow rests on the string as if it had always been there, light as a feather." },
    },
    cunning = {
      { "emote", "narrows the eyes until the whole sky seems to sit in a neat, countable grid. \"Hawk eyes. I see you, and I see the one behind you.\"" },
      { "emote", "tilts the head like a bird of prey, feathers bristling. \"A hawk never rushes. It waits for the weakest point and lets everyone else panic.\"" },
      { "say", "Skysight is a gift. Hawk eyes make it a weapon." },
    },
    grim = {
      { "emote", "stares down the bow with the hawk's flat, hungry eyes, the wind steady. \"Aim. Breathe. Release.\"" },
      { "emote", "locks onto the distance as the aspect settles. \"Nothing escapes the sky. Not even us.\"" },
      { "say", "One shot. The wind is quiet and I do not intend to need a second." },
    },
    jovial = {
      { "emote", "blinks rapidly as the world sharpens, then grins and waves at something very far away. \"I can see a rock from here! A very good rock! A great rock! A sky-high rock!\"" },
      { "emote", "spreads both arms and swoops in a lazy circle, feathers fluttering, giggling. \"Hawk aspect! Free as the wind, and with excellent aim!\"" },
      { "say", "Watch me! I can hit a feather at a hundred paces, even in a gale! Probably! Let us try!" },
    },
    spiritual = {
      { "emote", "lifts the bow to the sky. \"Winds, give me the eyes of your hawk.\"" },
      { "say", "The hawk rides the wind as the Skyborne once did, {pal}. It sees what the winds see." },
      { "emote", "draws the bow with a short prayer to the winds." },
    },
  },
}
RL.RACE_LINES.HUNTER.monkey = {
  Troll = {
    honorable = {
      { "emote", "shifts the weight onto the toes, light and loose, and nods. \"The jungle monkey is quick because it respects the danger. So must a Darkspear.\"" },
      { "emote", "ducks in a slow, practiced weave like a fighter in the Darkspear camp. \"A hunter who cannot be hit has already won half the fight.\"" },
      { "say", "Jungle trolls swing through the canopy. I only borrow the instinct." },
    },
    boisterous = {
      { "emote", "leaps onto a rock, scratches the chest, and makes an alarming monkey noise. \"OOK! I mean, Darkspear! Try to hit me! You CANNOT!\"" },
      { "emote", "bounces on both big toes, dodging imaginary spears. \"Too slow! Too slow! Too SLOW, Alliance! Even a Gurubashi was quicker!\"" },
      { "say", "I am the sneakiest, bounciest troll in all of Stranglethorn! Do not check!" },
    },
    mystic = {
      { "emote", "sways side to side with a faraway look, easily avoiding a thrown stone. \"The jungle monkey's secret, the loa say, is that it never decides where to be.\"" },
      { "emote", "slips between two shadows and out again, grinning. \"The jungle taught my grandfather's grandfather to dodge, {pal}.\"" },
      { "say", "Be where the blow is not, as the Darkspear learned in the jungle, and the blow will lose heart." },
    },
    cunning = {
      { "emote", "slips sideways like a jungle branch swinging past a thrown spear. \"Hard to hit, hard to catch, harder to cheat. I do all three.\"" },
      { "say", "Dodge first, think later. The Stranglethorn vines taught me that." },
      { "emote", "ducks under an imaginary swing and flashes a tusked grin. \"Too slow.\"" },
    },
    grim = {
      { "emote", "drops low, light on both big toes like a jungle cat. \"Move. Do not stand still.\"" },
      { "say", "The jungle monkey lives because it moves." },
      { "emote", "weaves away from a blow, tusks barely a breath from the blade." },
    },
    jovial = {
      { "emote", "scratches under an arm and hoots like a jungle monkey. \"Oo oo! Dodge, dodge, dodge! The jungle teaches excellent manners!\"" },
      { "say", "Try and hit this troll! I will wait! Over there!" },
      { "emote", "swings from an imaginary vine and cackles. \"Wheee! Stranglethorn style!\"" },
    },
    spiritual = {
      { "emote", "grins and hops onto one foot, then the other. \"The loa of the jungle teach the monkey to dance. I am learning.\"" },
      { "say", "The monkey is the loa's little joke, {pal}. Quick, cheeky and never where the blade is!" },
      { "emote", "dodges a pretend blow and bows to the jungle loa." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "rolls the shoulders loosely and the aspect settles like a cloak. \"Even an orc can be nimble when the Horde demands it. I lend my size to quickness.\"" },
      { "emote", "slips aside from an imagined blow with surprising grace. \"A warrior's pride is useless if it is struck down. Bend, then rise, as the clans taught.\"" },
      { "say", "The monkey is clever as well as quick. An orc will try to be both." },
    },
    boisterous = {
      { "emote", "hops from foot to foot, a hulking green blur. \"Look at me! I am nimble! I am a dainty dancing orc!\"" },
      { "emote", "swings from a tent pole at Razor Hill with great grace and a louder crash. \"The sneakiest orc in the Barrens! Oh, never mind, I broke it.\"" },
      { "say", "Dodge! Duck! Weave! Make the aim of the Alliance as bad as their manners, orc style!" },
    },
    mystic = {
      { "emote", "sways like the grass of Nagrand, unhurried and evasive. \"The monkey does not fight the wind. It only declines to be where the wind is going.\"" },
      { "emote", "lets blows pass through the space where an orc used to be. \"A hit that finds nothing has not been thrown at all.\"" },
      { "say", "Trickster spirit, lend this orc your feet. I will lend you the laughter." },
    },
    cunning = {
      { "emote", "ducks, rolls and pops up three steps to the left. \"Nobody aims at the monkey. They aim at the orc beside it.\"" },
      { "emote", "flicks aside a blow with a cheeky, tusky grin. \"Dodge the first blow. Steal the second. Return the third.\"" },
      { "say", "The monkey is the finest disguise for a Shattered Hand thief. Nobody takes a cheeky ape seriously." },
    },
    grim = {
      { "emote", "slides aside from a blow with barely a motion. \"Duck, weave, endure. The camps taught that.\"" },
      { "emote", "twists the shoulders and lets the world miss. \"Fast hands are alive hands. The Horde needs us alive.\"" },
      { "say", "Sometimes the monkey outlives the wolf." },
    },
    jovial = {
      { "emote", "hops from foot to foot, scratching a pit like a monkey. \"Ook! Ook! Come hit me, you will have to be quick, Alliance! No orc is this nimble, and yet!\"" },
      { "emote", "somersaults awkwardly and lands on the rear with a thud felt in Orgrimmar. \"Ouch! That was graceful! Probably! Hah!\"" },
      { "say", "Nimble as a monkey, loud as an orc! A marvellous mix!" },
    },
    spiritual = {
      { "emote", "hops and dodges, grinning. \"The spirit of the monkey is a strange one, but a blessing all the same.\"" },
      { "say", "Even the ancestors would laugh at this aspect, {pal}. They would also dodge better." },
      { "emote", "ducks a pretend blow and bows to the spirits of the jungle." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "bows the head and takes on a quicker, lighter step. \"Monkey spirit, lend me lightness. A tauren should not always be a mesa.\"" },
      { "emote", "sidesteps a thrown pebble with unexpected grace for a tauren. \"Even a great hoof can learn to dance, if the Earth Mother wills.\"" },
      { "say", "Quick feet, calm mind, steady heart. That is the monkey's teaching, passed to the shu'halo." },
    },
    boisterous = {
      { "emote", "hops from hoof to hoof like a calf on hot sand. \"Look at me! I am nimble! I am a cloud! I am a monkey!\"" },
      { "emote", "ducks, weaves, spins, then bumps horns-first into a tree. \"That was on purpose. I wanted to see if the tree could dodge.\"" },
      { "say", "Monkey! Dodge this, dodge that, dodge the kodo behind you!" },
    },
    mystic = {
      { "emote", "sways from side to side like prairie grass in the wind. \"Hit what is, but do not be where the blow lands.\"" },
      { "emote", "turns slowly, a half smile on the broad muzzle. \"The monkey knows a secret the ancestors never told, about falling: do not be there when it happens.\"" },
      { "say", "Joy and caution are one spirit, which the Earth Mother dressed in two fur coats." },
    },
    cunning = {
      { "emote", "drops into a nimble crouch and a monkey's cheeky spirit lightens every hoof-fall. \"Aspect of the Monkey. The best hit is the one that lands where I was, {pal}.\"" },
      { "emote", "ducks and weaves around an invisible blow, horns whistling past, with surprising grace." },
      { "say", "Mighty tauren are supposed to be clumsy. I let everyone believe it. Then I dodge." },
    },
    grim = {
      { "emote", "shifts the weight lightly onto the hooves, eyes quick. \"Monkey. Slip the blow. Strike back.\"" },
      { "emote", "slides aside an imaginary blow, a horn scything past, without a sound." },
      { "say", "Dodge or die. The beasts have known it longer than the shu'halo have." },
    },
    jovial = {
      { "emote", "hops from hoof to hoof, grinning, and scratches under an arm like a monkey. \"Ooh ooh! Aspect of the Monkey! Come and catch me, {pal}, if you can!\"" },
      { "emote", "cartwheels, nearly flattening a Mulgore bush, and lands with a thud that shakes the hills." },
      { "say", "Light on my hooves! Tauren are graceful, did you not know? Do not look at the bush!" },
    },
    spiritual = {
      { "emote", "hops lightly on both hooves, surprisingly nimble. \"Even the Earth Mother laughs at this one.\"" },
      { "say", "A tauren on the monkey's aspect, {pal}! The Earth Mother has a sense of humor!" },
      { "emote", "dodges a pretend blow and bows to the sky, grinning." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "rolls the shoulders and settles into a light, springing stance, ready to slip any blow. \"A hunter who cannot be struck cannot be stopped. I honor the monkey's lesson, and the wind's.\"" },
      { "say", "Grace and humility are the monkey's gifts, {pal}. A blow that finds nothing hurts no one." },
      { "emote", "sways aside from an unseen strike with the quiet precision of an Empyrean Blade, feathers hardly stirring." },
    },
    boisterous = {
      { "emote", "hops onto a crate, scratches the ribs loudly, and makes a hooting noise at the Alliance. \"Ooh ooh! Try to hit me! I am quicker than a gale! I dare you!\"" },
      { "say", "Duck, dodge and gloat, {pal}! The monkey has no wings either, and look how well it manages!" },
      { "emote", "swings from a low branch by one hand, drops with a flourish, and bows to the applause that is not there, feathers swinging." },
    },
    mystic = {
      { "emote", "slips left, then right, and the shadow lags a half-step behind. \"Blows fall where the body was. I am a breeze, and not where I was.\"" },
      { "say", "Be like the wind through the branches, {pal}: everywhere, and never caught." },
      { "emote", "laughs softly and ducks a drifting feather, as if it were an arrow." },
    },
    cunning = {
      { "emote", "ducks sideways and grins as the aspect twitches through the limbs and feathers. \"Dodge them all. That is not cowardice, that is accounting.\"" },
      { "emote", "flicks a hand and nimbly plucks a feather from the air. \"A monkey's trick: be too silly to hit and too clever to hate.\"" },
      { "say", "Why block when you can simply not be there? Even the wind has to catch me first." },
    },
    grim = {
      { "emote", "slips low under an imagined blow, feathers flat. \"Not the strong one. The one that is not hit.\"" },
      { "emote", "rolls a shoulder as the nimble aspect settles. \"Nimble keeps me breathing. Breathing is enough.\"" },
      { "say", "They will not land a blow. The wind spirits would be ashamed if I fell." },
    },
    jovial = {
      { "emote", "hops on one foot, then the other, making a cheerful monkey noise, feathers bouncing. \"Ooh ooh! Watch me dodge! You cannot touch me! I am a very silly Windshaper!\"" },
      { "emote", "cartwheels in a circle and finishes with a little bow. \"Monkey Aspect! Highly recommended! Great for parties in the sky!\"" },
      { "say", "They swing, I duck, they swing, I duck! This is better than a skycutter ride!" },
    },
    spiritual = {
      { "emote", "hops lightly and dodges, feathers bobbing. \"The winds keep me light on my feet.\"" },
      { "say", "Even the monkey is graceful in the wind, {pal}! Nearly as graceful as me!" },
      { "emote", "ducks a pretend blow and bows to the breeze, grinning." },
    },
  },
}
RL.RACE_LINES.HUNTER.cheetah = {
  Troll = {
    honorable = {
      { "emote", "lowers into a runner's crouch and fixes both eyes on the horizon. \"I run now, comrades, but the Darkspear leave no one behind.\"" },
      { "emote", "sets the feet and draws a long breath of Durotar air. \"The cheetah's gift is swiftness. A troll uses it with care.\"" },
      { "say", "Speed is a tool. A Darkspear uses it to protect, never to flee from honor." },
    },
    boisterous = {
      { "emote", "kicks up a cloud of dust and bursts into a sprint, tusks flashing. \"RUN! RUN! Catch me if you can, {pal}, and you CANNOT!\"" },
      { "emote", "darts left and right in a breathless blur, whooping. \"Faster than a raptor, smarter than a bat, louder than BOTH!\"" },
      { "say", "Race me to Sen'jin Village! I will wait! No I will not! I will be there first!" },
    },
    mystic = {
      { "emote", "closes the eyes and the body ripples with a spotted shimmer. \"The swift cat runs because the wind runs, and Gonk runs with both. They are cousins.\"" },
      { "emote", "murmurs to the loa of the hunt, and the feet blur into a wild gallop. \"Time is a river, {pal}. I merely step across it faster.\"" },
      { "say", "Speed is a spirit that likes to be chased." },
    },
    cunning = {
      { "emote", "blurs into a run, a tusked smile trailing behind. \"Speed is a currency. Spend it before the Alliance spots you.\"" },
      { "say", "A jungle cat runs because it never plans to be caught." },
      { "emote", "dashes away and tosses a skull charm over a shoulder. \"Try and keep up.\"" },
    },
    grim = {
      { "emote", "breaks into a sprint, tusks low, the crest streaming. \"Run. Do not stop.\"" },
      { "say", "Speed first. Then the hunt. Gonk demands it." },
      { "emote", "vanishes in the red dust of Durotar, a raptor on the trail." },
    },
    jovial = {
      { "emote", "takes off like a startled jungle tiger, laughing. \"Whee! Fast as the cats of Stranglethorn! Catch me if you can, {pal}!\"" },
      { "say", "Faster! Faster! The loa could not catch me now! Wait, I forgot my hat!" },
      { "emote", "zips in a happy circle, kicking up dust. \"I could outrun a raptor! Probably! Do not tell Gonk!\"" },
    },
    spiritual = {
      { "emote", "sprints off on the cheetah's aspect with a whoop. \"Gonk, I am faster than your raptors today!\"" },
      { "say", "Swift feet are a blessing, {pal}. Praise the loa, and try to keep up." },
      { "emote", "touches the juju for speed before running." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "sets off at a sprint, boots kicking up red dust. \"Speed in the service of the Horde. I will return when the work is done.\"" },
      { "emote", "bends low as the aspect carries the stride. \"Run as a Frostwolf rides: with the wind, and for the clan.\"" },
      { "say", "The cheetah is quick, but it is also brave. An orc tries to match both." },
    },
    boisterous = {
      { "emote", "blasts across the Barrens with a bellow, leaving a trail of dust and startled boars. \"CATCH ME! Catch me, you slugs! The Horde does not walk!\"" },
      { "emote", "skids to a stop with both arms flung out. \"Fastest orc in Kalimdor! Except for the wolves! And the raptors! But otherwise!\"" },
      { "say", "Run! RUN! Do not look behind you! It is probably only my Durotar dust!" },
    },
    mystic = {
      { "emote", "runs as if pursued by a spirit-wolf, hair streaming. \"Speed is only a way to be elsewhere before the sun notices.\"" },
      { "emote", "leaves a faint streak of pale light across the red earth of Durotar. \"The cheetah remembers the grass of a world where it was never caught.\"" },
      { "say", "Behind me, the dust. Ahead, whatever the ancestors have laid out." },
    },
    cunning = {
      { "emote", "breaks into a smooth, silent sprint across the red dust. \"Speed is a lockpick for distance. Nobody catches the cheetah or the Horde's best scout.\"" },
      { "emote", "vanishes in a streak of Durotar dust and glances back. \"Run now, plan later. The best heists start with a sprint.\"" },
      { "say", "Do not get hit while running. It spoils the effect, and the Horde scouts will laugh." },
    },
    grim = {
      { "emote", "sets the jaw and bolts across Durotar's red rock. \"Run. The dust forgives no stragglers.\"" },
      { "emote", "lowers the head and sprints like a wolf of the Frostwolf clan. \"Speed. One step ahead of the grave.\"" },
      { "say", "We ran from the demons once. We run toward the Horde now." },
    },
    jovial = {
      { "emote", "takes off with a whoop, tusks flapping in the breeze. \"Zoom! Orcs run fast when supper is at stake!\"" },
      { "emote", "leaps over a rock and kicks up a wake of dust. \"Faster than a wolf! Probably! Race me, Durotar!\"" },
      { "say", "Cheetah! Cheetah! Do not touch this orc, or I get all dizzy!" },
    },
    spiritual = {
      { "emote", "takes off on the cheetah's aspect with a roar to the sky. \"Swift feet, blessed by the spirits!\"" },
      { "say", "The wind spirits run with the cheetah, {pal}. Today they run with me." },
      { "emote", "touches the earth for luck before sprinting off." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lowers into a runner's stance as a light, spotted shape of speed enfolds the body. \"Spirit of the cheetah, swift across the plains. Carry me, and I will carry the message.\"" },
      { "emote", "eyes the Barrens road, then the horizon, and settles into a long, easy stride. \"Speed is a loan from the spirits. I repay it by arriving where I am needed.\"" },
      { "say", "The cheetah runs as the grass grows: because it is its nature, and without boasting." },
    },
    boisterous = {
      { "emote", "blasts off across the plains in a cloud of dust and a trail of laughter. \"CHEETAH! Catch me if you can! You cannot! I am too swift!\"" },
      { "emote", "skids to a stop on the hooves, nearly trampling a vendor. \"Sorry! Sorry! Speed is hard to stop! Worth it!\"" },
      { "say", "Run, run, run! The wind of Mulgore will be jealous!" },
    },
    mystic = {
      { "emote", "blurs at the edges, as though the world struggled to keep up. \"Time is a river through the plains. I run along the bank.\"" },
      { "emote", "touches the grass lightly, and the dust dances behind the hooves. \"The cheetah is not swift. The plain is simply late.\"" },
      { "say", "Between one breath and the next, a whole plain of Mulgore crosses by." },
    },
    cunning = {
      { "emote", "drops low as a cheetah's spirit pours through the legs, hooves drumming a quick rhythm. \"Aspect of the Cheetah. The surest way to win a chase is to start it first, {pal}.\"" },
      { "emote", "vanishes across the plains in a blur of dust, leaving only a smile hanging in the air." },
      { "say", "Speed is just distance, spent cheaply. The Barrens are wide, and I prefer to spend it before anyone sees me coming." },
    },
    grim = {
      { "emote", "sets the hooves and the cheetah's spirit hurls the body forward. \"Cheetah. Run, and do not look back.\"" },
      { "emote", "streaks across the Barrens, the dust settling behind like grave dirt." },
      { "say", "Speed will not save you from everything. It saves you from the first thing. The Great Hunt knows this." },
    },
    jovial = {
      { "emote", "takes off at a dead sprint, whooping, the plains of Mulgore blurring into a streak of green. \"Cheetah! Whoo! Try to catch a tauren now, {pal}!\"" },
      { "emote", "skids to a stop in a cloud of dust, laughs, and bolts off again, hooves flying." },
      { "say", "Oh, I love this one! The whole of Mulgore is a racetrack! Race me, {pal}!" },
    },
    spiritual = {
      { "emote", "sprints off across the plains on the cheetah's aspect. \"Swift hooves, by the Earth Mother's grace!\"" },
      { "say", "The Earth Mother made the plains wide, {pal}, and the cheetah to cross them. Praise be!" },
      { "emote", "touches the grass for luck before running." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "takes a long breath and crouches, the legs coiled and wreathed in a warm silver wind. \"Swiftness is a duty when others wait. I will keep pace for all of us.\"" },
      { "say", "The cheetah's gift is distance, {pal}. I mean to cross it quickly and return before the others miss me." },
      { "emote", "sets the feet and bows briefly to the sky before surging forward." },
    },
    boisterous = {
      { "emote", "blasts out of a crouch, kicking up a billow of red Durotar dust, and whoops past everyone, feathers streaming. \"WHEEEE! Too slow, lowlanders! Too slow!\"" },
      { "say", "Cheetah! The swiftest thing on four legs! I only have two, which makes me twice as impressive, {pal}!" },
      { "emote", "darts back and forth in front of the company, flinging feathers in every direction." },
    },
    mystic = {
      { "emote", "stands very still, then seems to blur at the edges, the form lagging behind the wind. \"Swiftness is only a conversation with the air. I am listening.\"" },
      { "say", "Hurry is an illusion, {pal}. The cat does not hurry. It simply arrives." },
      { "emote", "steps forward and the dust around the feet barely stirs, as if the air itself carried the step." },
    },
    cunning = {
      { "emote", "blurs into a sprint, a trail of loose feathers behind. \"Cheetah. If anyone asks, I was always this swift.\"" },
      { "emote", "coils like a spring as the aspect surges, the air parting. \"Speed is only the art of arriving before the argument.\"" },
      { "say", "Do not chase me. If you must, bring a Galestrider." },
    },
    grim = {
      { "emote", "sets the feet as the speed of the aspect seizes the legs. \"Faster. Do not stop.\"" },
      { "emote", "shoots forward with a hard, flat stare, wind howling past. \"Wind Blessed. Cheetah blessed. Nothing left but arrival.\"" },
      { "say", "Cheetah. A blow dazes me. Do not get hit. The sky is watching." },
    },
    jovial = {
      { "emote", "takes off in a streak, whooping, feathers streaming behind. \"Zoooom! I am a cheetah! I am a Galestrider! I am a very swift elf!\"" },
      { "emote", "skids to a stop, spins, and grins, feathers still fluttering. \"Did you see that? I did not! I was too swift!\"" },
      { "say", "Race you to Orgrimmar! Last one there buys the grog, and no gliding!" },
    },
    spiritual = {
      { "emote", "sprints off on the cheetah's aspect with the wind at the back. \"Swift feet, blessed by the winds!\"" },
      { "say", "The winds run beside the cheetah, {pal}. Today they run beside me." },
      { "emote", "lifts a hand to the breeze for luck before sprinting." },
    },
  },
}
RL.RACE_LINES.HUNTER.pack = {
  Troll = {
    honorable = {
      { "emote", "steps to the front and signals the group onward with a raised hand. \"Run with me, and no Darkspear is left behind. The pack stays whole.\"" },
      { "emote", "falls into the lead, glancing back at each companion in turn. \"The Darkspear traveled as one tribe across a sea. The pack will cross the road as one.\"" },
      { "say", "Swift together, strong together. That is how the loa made us." },
    },
    boisterous = {
      { "emote", "whoops a hunting cry and the whole group lurches into a sprint. \"PACK RUN! Everybody go! The slow ones get eaten by raptors!\"" },
      { "emote", "throws both arms in the air and thunders ahead, laughing. \"Follow the loud troll! Follow the LOUD troll!\"" },
      { "say", "Faster, faster! The Alliance will see only dust and tusks!" },
    },
    mystic = {
      { "emote", "sings a low run-song and the whole group seems to glide a hair above the dust. \"One heartbeat, many legs. The jungle's own old trick.\"" },
      { "emote", "touches the ground and lifts a hand as the pack surges. \"We are a drumbeat, {pal}, and the road is the skin we strike.\"" },
      { "say", "Many feet, one road. The loa count every step." },
    },
    cunning = {
      { "emote", "whistles and a swift aura spreads over the group. \"Everyone runs, nobody pays. Even the raptors would call that a fair deal.\"" },
      { "say", "The pack moves as one. The cleverest troll runs in the middle." },
      { "emote", "gestures the group onward, then falls in at the rear, a tusk glinting. \"After you. I like to watch.\"" },
    },
    grim = {
      { "emote", "signals the party forward with a flat hand as a swift aura wraps them. \"Move together. The Darkspear do not break.\"" },
      { "say", "One pack. One road. No stragglers for the raptors." },
      { "emote", "falls in behind, tusks set, eyes on the horizon." },
    },
    jovial = {
      { "emote", "whoops and a swift aura sweeps the whole group. \"We run together! Just like the Darkspear on the Echo Isles when the tide comes in!\"" },
      { "say", "Pack up, everyone! Anyone who is slow gets a nickname from the loa!" },
      { "emote", "sprints ahead, then circles back to herd the group onward. \"Come on, come on! The jungle will not run itself!\"" },
    },
    spiritual = {
      { "emote", "gathers the company and blesses them like a raptor pack. \"Gonk runs with the pack. So do we!\"" },
      { "say", "A troll alone is quick, {pal}. A troll pack blessed by Gonk is quicker!" },
      { "emote", "lifts the juju high as the pack's aspect spreads through the group." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "raises a fist and the aspect of the wolf-pack ripples through the group. \"We run as one clan. If one falls behind, all of us slow to carry them.\"" },
      { "emote", "matches stride with the group and howls once in time. \"A wolf alone is a wolf lost. A pack is a clan. Come, {pal}.\"" },
      { "say", "The Frostwolf clan taught the Horde to run in a pack. I pass the lesson to you." },
    },
    boisterous = {
      { "emote", "howls so loud the whole group joins in. \"PACK! Everybody run! Last orc to Orgrimmar carries the kegs!\"" },
      { "emote", "shoves the nearest ally into a sprint. \"You! Run! And you! And you! The whole Horde!\"" },
      { "say", "AWOOOO! Go, go, go! The boars of Durotar will tell stories about us for years!" },
    },
    mystic = {
      { "emote", "calls softly, and pale wolf shapes appear beside the group, then fade. \"The pack is old, older than the Horde. It remembers us all.\"" },
      { "emote", "runs lightly with the group, steps in perfect rhythm like a war drum. \"When many steps become one step, the road gets shorter.\"" },
      { "say", "We are the same breath, taken many times, like the howl of the wolves." },
    },
    cunning = {
      { "emote", "whistles and a ripple of speed rushes across the group. \"The pack moves together. Make sure you are in it when the Horde guards arrive.\"" },
      { "emote", "glances at the party and smirks. \"A pack of wolves is a gang. The Frostwolf clan taught me to like gangs.\"" },
      { "say", "Do not get hit, or the whole pack stumbles. Keep your orc pride out of the way." },
    },
    grim = {
      { "emote", "raises a fist and speed runs through the party. \"We move as one clan. Together we arrive or fall.\"" },
      { "emote", "calls the wolf's spirit to run with the clan. \"The Frostwolf knew: alone, you die. Together, you hunt.\"" },
      { "say", "Stay close. The Horde leaves no one, but stragglers get lost." },
    },
    jovial = {
      { "emote", "howls like a wolf and pounds both fists on the chest. \"Awoooo! Run with the pack! Last one to Razor Hill buys the grog!\"" },
      { "emote", "spins with arms flung wide and leads the clan in a loud sprint. \"All together, all together! We look ridiculous and I love it!\"" },
      { "say", "One pack, one howl, one very hungry orc stomach!" },
    },
    spiritual = {
      { "emote", "howls to gather the company like a wolf pack. \"The spirit of the pack runs with the clans!\"" },
      { "say", "Orcs hunt as a pack, {pal}, as our ancestors did on Draenor. Stay close!" },
      { "emote", "lifts a fist as the pack's aspect spreads through the group." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lifts both arms, and a ripple of spirit-light spreads over the whole party. \"As one herd, as one pack. Come, we run together.\"" },
      { "emote", "turns to the party and nods toward the open road. \"No one is left behind in the Barrens. That is the way of the shu'halo.\"" },
      { "say", "A pack is stronger than the finest runner. Mulgore taught us that long ago." },
    },
    boisterous = {
      { "emote", "bellows and sweeps both arms forward, herding the whole group. \"Everybody, MOVE! A stampede is behind us and it is HUNGRY!\"" },
      { "emote", "thumps the chest and stamps the ground. \"Pack run! Last one to Thunder Bluff carries the baggage!\"" },
      { "say", "A stampede of heroes is the best stampede, kodo or no kodo! Come on!" },
    },
    mystic = {
      { "emote", "steps lightly, and a faint outline of many hooves seems to move with the party. \"One heartbeat, many legs. The wind notices.\"" },
      { "emote", "gestures, and the grass bends ahead of the group. \"The pack is a single spirit with many bodies.\"" },
      { "say", "Together we are the herd that outlasts winter." },
    },
    cunning = {
      { "emote", "raises a hand and a pack's spirit rushes outward to the whole group, hooves and paws together. \"Aspect of the Pack. We run as one, {pal}. Nobody has to know where we are headed.\"" },
      { "emote", "waves the group forward in a low, quiet gesture, as hunters of the shu'halo have done for generations." },
      { "say", "One wolf is a thief. A pack is a council of elders. Keep moving, and keep quiet, like the tribes did crossing the Barrens." },
    },
    grim = {
      { "emote", "hurls the pack's spirit over the group and takes the lead position at its head, horns low. \"Aspect of the Pack. Stay together. The Barrens do not forgive stragglers.\"" },
      { "emote", "keeps the pace at the rear, watching the dust the herd raises." },
      { "say", "A pack moves as one. A pack dies as one, or it does not die at all. The shu'halo learned that on the road." },
    },
    jovial = {
      { "emote", "raises both hands and the pack's spirit sweeps over everyone with a joyful howl and a stamp of hooves. \"Aspect of the Pack! All together now, stampede! Whoo-hoo!\"" },
      { "emote", "trots in a happy circle around the group like a kodo herd-keeper, urging them on." },
      { "say", "We run, we laugh, we gallop! The whole herd, shoulder to shoulder, {pal}!" },
    },
    spiritual = {
      { "emote", "gathers the company like a kodo herd. \"The Earth Mother keeps the herds together. So do we!\"" },
      { "say", "A herd runs as one, {pal}. Stay close, and let the Earth Mother guide us." },
      { "emote", "lifts a hand as the pack's aspect spreads through the group." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "raises a hand to the company, and a silver wind gathers round each member in turn. \"We move as one, or we do not move. This is the hunter's oldest law.\"" },
      { "say", "The pack looks after its slowest, {pal}. No one is left behind on my watch." },
      { "emote", "sweeps an arm through the air and a gust of light carries the party forward together." },
    },
    boisterous = {
      { "emote", "whistles sharply, flings both arms wide, and a burst of wind lifts everyone's cloaks. \"PACK! Everybody up! The sky's own stampede is departing!\"" },
      { "say", "Stay close, {pal}! If you fall behind, I will shout so loud the whole Barrens will find you!" },
      { "emote", "spins on a heel and howls like a wolf, nudging each companion with an elbow, feathers flying." },
    },
    mystic = {
      { "emote", "closes the eyes, and a small wind passes through the company, binding them lightly. \"The pack breathes as a single lung. Feel it, and follow.\"" },
      { "say", "Many feet, one rhythm, {pal}. That is how the herds cross the plains of Mulgore." },
      { "emote", "draws a hand along the air as if stroking a flock of unseen birds." },
    },
    cunning = {
      { "emote", "gestures at the group, and the aspect ripples out like a rumor on the wind. \"Pack speed for everyone. Tell them I was generous. Or do not. They will assume it.\"" },
      { "emote", "weaves between companions, tapping each as the power spreads, feathers swaying. \"A pack moves as one. A clever pack moves as one, ahead of the plan.\"" },
      { "say", "Together we are swift. Together we are also hard to follow, like a storm on the horizon." },
    },
    grim = {
      { "emote", "signals the group forward with two sharp fingers, a gust at the back. \"Pack aspect. Stay close. Stay swift. Do not get hit.\"" },
      { "emote", "takes the lead, eyes forward, the pack's breath behind. \"No one falls behind. Not again. Not like Anvilas and Siroccas.\"" },
      { "say", "A company moves together, as the Empyrean Blades do. No one is left behind." },
    },
    jovial = {
      { "emote", "waves everyone forward, laughing as the group speeds up together, feathers flying. \"Pack aspect! Everyone, hold hands! Not literally! Actually, a little bit literally!\"" },
      { "emote", "skips ahead with an arm out, urging the party on. \"Come on, come on! A swift pack is a happy pack, and the sky is wide!\"" },
      { "say", "A whole party gliding at once! Valanaar's skycutters have nothing on us!" },
    },
    spiritual = {
      { "emote", "gathers the company with a whistle. \"The winds carry the pack together. Stay close!\"" },
      { "say", "A flock flies as one, {pal}, and so does a pack. The winds bless both." },
      { "emote", "lifts a hand as the pack's aspect spreads through the group." },
    },
  },
}
RL.RACE_LINES.HUNTER.wild = {
  Troll = {
    honorable = {
      { "emote", "kneels to touch the soil, and a green glow spreads out around the group. \"The wild protects its own, and the Darkspear are the jungle's own. Walk with its blessing.\"" },
      { "emote", "raises both hands over the group, murmuring to Gonk and the jungle spirits. \"May nature's own fury pass you by, as it passed us in the Stranglethorn rains.\"" },
      { "say", "The jungle was a troll's home long before the Darkspear had a name. It still remembers us." },
    },
    boisterous = {
      { "emote", "stomps a circle of grass into bloom around the group. \"The WILD is on our side! Hear that? Vines! Raptors! Stranglethorn TIGERS!\"" },
      { "emote", "slaps the nearest tree and a shower of leaves rains down. \"Nature resists! Trolls resist! Even Shadra's venom resists!\"" },
      { "say", "Poison? Thorns? Venom? Shadra's webs? A troll just laughs, {pal}!" },
    },
    mystic = {
      { "emote", "plants a bundle of herbs at the center of the group and hums. \"Shadra's venom and the wild's fury both know your scent now, {pal}.\"" },
      { "say", "Green things whisper, and a troll has listened a long, long time. The loa taught us how." },
    },
    cunning = {
      { "emote", "draws a green aura from the earth and spreads it over the group. \"Nature is kind to those who pay the loa respect. I pay in small favors.\"" },
      { "say", "The wild protects its own. I claim to be its own, and so far no loa has argued." },
      { "emote", "presses a jungle leaf to a fetish and the aura thickens. \"The jungle keeps good company.\"" },
    },
    grim = {
      { "emote", "raises a hand as a green ward settles over the group. \"The jungle harms. This ward holds.\"" },
      { "say", "Poison, thorn, venom. Shadra's gifts will not take you." },
      { "emote", "grips a spider-fang juju and mutters a prayer." },
    },
    jovial = {
      { "emote", "spreads both arms and a green glow rolls over the group. \"The jungle loves you! Even the vines! Especially the vines!\"" },
      { "say", "Nothing in the wild will harm you today! Well, nothing that the loa can stop!" },
      { "emote", "tosses a handful of jungle leaves in the air and beams. \"Free nature! Everybody gets some!\"" },
    },
    spiritual = {
      { "emote", "kneels, touches the jungle earth, and asks the loa to shield the company. \"Kept by the wild, kept by the loa.\"" },
      { "say", "The loa of the jungle have seen every poison and every sting, {pal}. They will keep them off you." },
      { "emote", "bows to the green world as the aspect of the wild settles over everyone." },
      { "emote", "breathes out a gentle green mist, which swirls around the whole group. \"The jungle is a mother, a hunter and a ghost. All three bless you.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "plants a palm on the earth and green strength flows out to the group. \"The wild protects its own. We are part of it, as the orcs of Draenor once were.\"" },
      { "emote", "bows to the grass and the beasts beyond it. \"Honor the land and it returns the gift. I ask the wild to shield the Horde.\"" },
      { "say", "A hunter of the clans owes the wild a debt, and tonight I ask some of it for you." },
    },
    boisterous = {
      { "emote", "stomps three times and shouts at the grass. \"WILD! Lend them your thick skin! It is tough, and so are the orcs!\"" },
      { "emote", "flexes and the group glows green. \"Poison? Ha! Thorns? Ha! Nature itself bounces off the Horde!\"" },
      { "say", "Nature, protect these idiots! They are my Horde idiots!" },
    },
    mystic = {
      { "emote", "breathes in the scent of grass and blood and a green light settles on the group. \"The wild does not choose sides. Today it chooses the clan.\"" },
      { "emote", "murmurs to the roots beneath the stones. \"Even red Durotar has life under its skin. I ask it to wrap you in its shell.\"" },
      { "say", "The earth is gentle with those who listen, as the old orc shamans taught. Be one of them." },
    },
    cunning = {
      { "emote", "spreads a hand over the party as the wild's green warding settles. \"Nature has teeth. An orc hunter's will not bite you today.\"" },
      { "emote", "touches a leaf to the brow beside a tusk. \"Poisons, thorns, rot. The wild's tricks do not work on the Horde.\"" },
      { "say", "The wild looks after those who looked after it. This orc looked after it very quietly." },
    },
    grim = {
      { "emote", "presses a palm to the red earth, and a warding aura shimmers over the clan. \"The wild is harsh. Take its strength, endure its sting.\"" },
      { "emote", "breathes in as the green light settles. \"Nature's rage cannot reach the Horde here. Hold the line.\"" },
      { "say", "Draenor's wild feared the orcs once. Now it guards them." },
    },
    jovial = {
      { "emote", "sniffs a handful of wildflowers and sneezes loudly enough to scatter wolves. \"Aspect of the Wild! Nature is on our side, and so is the boar!\"" },
      { "emote", "fans the war party with a leafy branch. \"Poison ivy? Not today! The wild loves a loud orc!\"" },
      { "say", "Green, growing, glorious! A shield from the wild itself, Horde style!" },
    },
    spiritual = {
      { "emote", "kneels, scoops up a handful of earth and lets it fall. \"Spirits of the wild, keep this band.\"" },
      { "say", "The wild was cruel to the orcs once, {pal}. Now the spirits shield us from it. Praise them." },
      { "emote", "bows the head as the aspect of the wild settles over the company." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lays a hand on the earth and murmurs a blessing to the green things. \"The wild shelters those who respect the Earth Mother. Let it shelter you.\"" },
      { "emote", "stands with the arms spread, and a soft green glow settles on the group. \"Nature's blows are the Earth Mother's lessons. Take them lightly.\"" },
      { "say", "Thorn and venom, root and rot: all belong to the wild, and to the tribes." },
    },
    boisterous = {
      { "emote", "slaps the ground, and a green wave shoots outward. \"WILD! Nothing grows against the Bloodhoof! Let the weeds try!\"" },
      { "emote", "grins through a mouthful of grass. \"Eat your greens, everybody! The wild will not bite! Much!\"" },
      { "say", "Poison? Pah! I have eaten worse at a Bloodhoof banquet!" },
    },
    mystic = {
      { "emote", "breathes out, and green mist coils around the group. \"The wild forgot that we are its kin, children of the Earth Mother. I remind it.\"" },
      { "emote", "listens to the grass as it whispers around the hooves. \"Every leaf knows our names. They do not wish us harm today.\"" },
      { "say", "Nature does not hate. It only is. I ask the Earth Mother to be gentle." },
    },
    cunning = {
      { "emote", "presses a hand to the earth and the green spirit of the wild wraps the group like a cloak. \"Aspect of the Wild. The thorns and the poisons and the lightning are on our side today, {pal}.\"" },
      { "emote", "rubs a herb between two fingers, a tauren's gardening trick, and tucks it into a belt pouch." },
      { "say", "Nature is cruel to the careless. The Earth Mother will be kind to us, and cruel to our enemies instead." },
    },
    grim = {
      { "emote", "raises both palms and the wild closes round the group like a thorn hedge. \"Aspect of the Wild. It shields us from nature. Not from the Grimtotem.\"" },
      { "emote", "kneels and presses a horned head to the earth, listening to the Earth Mother." },
      { "say", "The wild is not kind. It is only fair. The Earth Mother taught us to be fair to it." },
    },
    jovial = {
      { "emote", "sweeps both arms wide as leaves swirl up around the group in a green flurry. \"Aspect of the Wild! Now the thorns cannot touch us, {pal}, and neither can the lightning! Mostly!\"" },
      { "emote", "plucks a daisy from the Mulgore grass and tucks it behind a horn." },
      { "say", "The Earth Mother protects her own! Come, stand under the green!" },
    },
    spiritual = {
      { "emote", "kneels and lays both palms on the earth. \"Earth Mother, keep this company safe from harm.\"" },
      { "say", "The wild is the Earth Mother's own, {pal}. She will not let it hurt her children." },
      { "emote", "bows the horns as the aspect of the wild settles over the company." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lays a palm upon the earth, and a soft green glow flows outward to the company. \"The wild is a shield for those who respect it, like the wind to a feather. Let it guard you.\"" },
      { "say", "Nature gave us the sky and the soil both, {pal}. Let it protect what it raised." },
      { "emote", "bows to the trees and lifts a hand, and a gentle green wind passes among the group." },
    },
    boisterous = {
      { "emote", "stomps once and throws both arms skyward as a green gust whooshes around the party. \"WILD! Nature! All the loudest bits of it, aimed at YOU, {pal}!\"" },
      { "say", "Thorns, roots, leaves and a good strong dose of nonsense! Nothing in the wild or the sky can touch you now!" },
      { "emote", "rubs a handful of leaves into the hair, wiggles the feathers, and whoops." },
    },
    mystic = {
      { "emote", "exhales, and the leaves of the nearest tree turn toward the company as if listening. \"The wild remembers who respects it, as the wind does. Today it remembers you.\"" },
      { "say", "Every blade of grass keeps a secret, {pal}. I asked them to keep you." },
      { "emote", "breathes out, and a pale green cloud wraps around each member of the group." },
    },
    cunning = {
      { "emote", "spreads a palm, and a green shimmer settles over the group like a quiet agreement. \"Aspect of the Wild. Nature will look the other way, if you stand where I tell you.\"" },
      { "emote", "sweeps a feather in an arc, and the whole party glows briefly. \"The wild protects. I merely make the introductions.\"" },
      { "say", "Nature hits hard. I have talked it into hitting someone else, as I once talked a gale out of my hair." },
    },
    grim = {
      { "emote", "raises a hand, and the green ward falls over the group, a gust stirring the feathers. \"Aspect of the Wild. Nature does not choose sides. We must make it.\"" },
      { "emote", "crouches, palm to the earth, as the ward gathers. \"The wild is not kind. It is steady. Hold to it, as the sky never was.\"" },
      { "say", "Take the ward. Nature, wind and ley line have hurt us enough." },
    },
    jovial = {
      { "emote", "twirls and sprinkles a green glimmer over the whole party, feathers fluttering. \"Aspect of the Wild! You are all a little more leafy now, which is lovely!\"" },
      { "emote", "pats the shoulders in turn as a leafy shimmer lands on each. \"Everyone resists nature, which is lucky, since a Skyborne loves it so much!\"" },
      { "say", "Wild aspect! Very nice! Very green! Very protective! Zephras Isle never had so much green!" },
    },
    spiritual = {
      { "emote", "kneels and lets the breeze run through both hands. \"Winds, keep this company safe.\"" },
      { "say", "The winds of Zephras Isle shielded us for thousands of years, {pal}. They can shield us for one fight." },
      { "emote", "bows as the aspect of the wild settles over the company." },
    },
  },
}

-- ----------------------------------------------------------------- Rogue --
RL.RACE_LINES.ROGUE = {}
RL.RACE_LINES.ROGUE.lockpick = {
  Troll = {
    honorable = {
      { "emote", "kneels before the lock with two slim picks, patient as a stalking raptor. \"Hand me the box, {pal}. Not a lock in Azeroth has beaten a Darkspear headhunter yet.\"" },
      { "emote", "listens to the tumblers with a tusk pressed to the cold metal. \"Give me a moment. A lock is only a conversation, and I will be courteous.\"" },
      { "say", "Sen'jin taught that every closed door has an honest way through. I just find it faster." },
    },
    boisterous = {
      { "emote", "cracks the knuckles with a sound like firewood and waggles two thick fingers over a lock. \"Boxes! Chests! Doors! Bring a troll ALL the locked things! Even Zandalar's vaults!\"" },
      { "emote", "picks a strongbox open and tosses the lid over a shoulder. \"Done! A troll's fingers are big, but my hands know their business!\"" },
      { "say", "Tips are welcome and teeth are optional! Open for business, {pal}!" },
    },
    mystic = {
      { "emote", "breathes on the lock and whispers to it, then twists a pick with a thin smile. \"Locks are only little spirits who have forgotten how to open.\"" },
      { "emote", "rattles a bone against the keyhole and listens to the echo. \"Shadra spins every web with patience, {pal}. I borrow a little of it.\"" },
      { "say", "Every lock hides a secret, and the loa know them all. Let me ask, politely." },
    },
    cunning = {
      { "emote", "twirls a bone lockpick, tusks bared in a grin. \"Box? Chest? Door? Any lock, any price. Bwonsamdi himself never kept a thing locked from me.\"" },
      { "say", "Locks are just questions with a metal face. A headhunter answers them for tips." },
      { "emote", "slides a bone pick into a lock and listens for the click. \"Got a box, {pal}? Hand it over and look away. That part is free.\"" },
    },
    grim = {
      { "emote", "kneels at a lock with a bone pick, tusks lowered. \"Give me the box.\"" },
      { "say", "Quiet. A click means open. The loa listen." },
      { "emote", "works a lock without a sound, the bone pick turning like a loa's finger." },
    },
    jovial = {
      { "emote", "wiggles a lockpick between two tusks and winks. \"Boxes! Bring me boxes! Tips are optional, but trolls like them!\"" },
      { "say", "Click, click, open! A headhunter's favorite song, {pal}!" },
      { "emote", "bends over a stubborn lock, tongue out past a tusk. \"Open up, you stubborn thing! I know you have treasure!\"" },
    },
    spiritual = {
      { "emote", "kisses the lockpick and touches it to the juju at the belt. \"Shadra, guide my fingers.\"" },
      { "say", "Every lock has its loa, {pal}. I just ask nicely. And then I pick it." },
      { "emote", "gives the opened box a respectful nod. \"Blessed and open. The loa get a share.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "kneels at the lock and works the picks with a craftsman's care. \"I open what is locked, and only what is offered. The Cleft of Shadow taught an orc that much.\"" },
      { "emote", "turns the lockbox over, listens, and finds the one stubborn pin. \"Honest tools, honest work. Bring me your locked things, {pal}.\"" },
      { "say", "A rogue's craft is respected when it serves the clan. Hand me the box, and I will open it." },
    },
    boisterous = {
      { "emote", "cracks the knuckles and attacks the lock with enormous, surprisingly delicate green fingers. \"Got a box? I open boxes! Boxes are my specialty! Also orcs, but that is a different service!\"" },
      { "emote", "pops a lockbox open with a satisfying CLACK. \"Ha! Too easy! Tips are welcome! Grog is accepted, the Horde way!\"" },
      { "say", "Do not tell the grunts these orc hands can do delicate work! They will ruin my reputation!" },
    },
    mystic = {
      { "emote", "touches a lock and listens as to a sleeping wolf. \"Every lock has a voice. It only needs to be asked kindly.\"" },
      { "emote", "closes the eyes and the pick turns by itself. \"The shadows of the Cleft know where the pins are. I only follow, and so did my ancestors.\"" },
      { "say", "Locks keep out those who doubt themselves. The ancestors left me none of that." },
    },
    cunning = {
      { "emote", "twirls a thin pick between two thick fingers and eyes the lock. \"Strongboxes, junkboxes, chests. The Shattered Hand taught me to open anything. Tips welcome.\"" },
      { "emote", "presses a tusk-framed ear to the lock and listens with a smirk. \"One click. Two clicks. There. The tumblers never stood a chance against an orc.\"" },
      { "say", "Got locked loot? I open it. Do not ask what the Cleft of Shadow taught me." },
    },
    grim = {
      { "emote", "kneels at the lock in the dim of the Cleft of Shadow, pick steady. \"A quiet job. A quick one. Hold the torch.\"" },
      { "emote", "turns the pick with a slow wrist, face blank. \"An orc rogue learns hands that do not shake.\"" },
      { "say", "Locks keep honest orcs out. The camps taught me what honest earns." },
    },
    jovial = {
      { "emote", "jiggles the pick with a clumsy flourish and bursts into laughter. \"Box? Chest? Door? Bring them all! Two big orc hands and one very dainty pick!\"" },
      { "emote", "pops the lock and tosses the pick in the air with a whoop. \"Open sesame, Orgrimmar style! Tips welcome, in coin or in boar!\"" },
      { "say", "Locks are riddles with teeth, and orcs love a riddle! Hah!" },
    },
    spiritual = {
      { "emote", "touches the lockpick to the brow and murmurs to the ancestors. \"Steady hands, by your blessing.\"" },
      { "say", "The Shattered Hand say even a thief can pray, {pal}. I pray I find gold in this box." },
      { "emote", "gives the opened box a respectful nod. \"Open. The spirits approve of patience.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "takes a lockbox in thin, dead fingers and tests the lock. \"Hand it over. A lock is a promise of privacy, and I open only what I am allowed.\"" },
      { "say", "I will open it fairly, and what is inside is yours. Deathstalkers have standards." },
      { "emote", "listens to the tumblers, head tilted, and the lock clicks softly. \"Done. No harm to the box, no harm to you. I have robbed enough graves for one lifetime.\"" },
    },
    boisterous = {
      { "emote", "snaps a lockbox open with a bony thumb. \"Click! Open! Any more boxes? I am HUNGRY for locks!\"" },
      { "say", "Boxes! Boxes! Who has boxes! The more locked, the better! Tips go to the dead!" },
      { "emote", "pokes a lock with a finger bone, and the lid pops with a twang. \"Ha! Is that all? I have broken into worse crypts!\"" },
    },
    mystic = {
      { "emote", "whispers to a lock, and it yields as to an old companion from the grave. \"Everything wishes to be opened. Everything but the grave.\"" },
      { "say", "Locks keep secrets, and a deathstalker keeps the secrets of locks." },
      { "emote", "runs a pale, dead finger over the keyhole, and a green glow sinks in." },
    },
    cunning = {
      { "emote", "produces a pair of picks and a faint smile. \"Got boxes? I open them. Tips welcome, and nothing is stolen from the grave, I merely discover.\"" },
      { "say", "Locks are like the living: they only stay closed until someone is patient with them." },
      { "emote", "slides a bony pick into the lock and listens, head tilted, for the click." },
    },
    grim = {
      { "emote", "bends over the lock, hands steady as the dead. \"Hand it over. I will open it.\"" },
      { "say", "Nothing is hidden from me. I have lived in a tomb." },
      { "emote", "clicks the last tumbler with a bony thumb and sets the box down without a word." },
    },
    jovial = {
      { "emote", "shakes the picks like dice. \"Boxes! Chests! Doors! I love a good lock, it is the only thing that clicks as pleasantly as my dead knees!\"" },
      { "say", "A locked box is just a present that has not been rude yet! Hand it over, {pal}!" },
      { "emote", "clicks a lock open and gives a tiny, rattling cheer, finger bones clacking." },
    },
    spiritual = {
      { "emote", "bends close to the lock and murmurs to the Shadow. \"Guide these stiff fingers.\"" },
      { "say", "The Shadow hides many things, {pal}, and reveals a few. Like what is in this box." },
      { "emote", "gives the opened box a slow, creaking nod. \"Open. Praise the dark.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "turns the lockbox in both hands, studying its latch with careful, patient fingers. \"A lock is only a promise made by a stranger, like a sealed sky-letter. Let us see whether it can be kept honestly.\"" },
      { "say", "The Skyborne hid behind veils for seven thousand years, {pal}. We know a thing or two about what opens them." },
      { "emote", "slides a thin pick into the lock and listens, eyes half closed, for a click as soft as a feather landing." },
    },
    boisterous = {
      { "emote", "cracks the knuckles with a loud pop and slaps the lockbox on a crate. \"BOXES! Give me your boxes! I open them faster than the wind opens a door!\"" },
      { "say", "It clicked! It CLICKED! Hear that, {pal}? That is the sound of a happy elf!" },
      { "emote", "juggles two picks, drops one, catches it with a foot, and starts on the lock again, feathers bobbing." },
    },
    mystic = {
      { "emote", "holds the lockbox to one ear, then the other, as if listening to its secrets. \"It is not asking to be broken. It is asking to be understood, like the wind.\"" },
      { "say", "Every lock hides a small wind, {pal}. Find where it wants to leave, and let it." },
      { "emote", "breathes on the lock and the latch gives way, as a cloud gives way to the wind." },
    },
    cunning = {
      { "emote", "twirls a thin pick between two fingers, eyeing the lockbox. \"Got a locked box? I open them. Tips are not required, only wisely given. Zephras Isle never had thieves, only very curious elves.\"" },
      { "emote", "presses an ear to the lock and hums a note, smiling. \"Click. The wind spirits never taught me that. I learned it much faster.\"" },
      { "say", "Every lock is a conversation. This one has just said something very interesting, and the wind carried it to me." },
    },
    grim = {
      { "emote", "kneels at the lock, pick steady, face blank, a feather drifting down. \"Quiet. Do not breathe on it.\"" },
      { "emote", "turns the pick, and the lock gives up without a sound. \"Open. Take what you need. Ask nothing. The sky owes us more.\"" },
      { "say", "Locks keep out the careless. They have not met a shen'dorei." },
    },
    jovial = {
      { "emote", "spins a pick like a tiny sword and bows to the box, feathers fluttering. \"Lockbox! Chest! Door! Bring them all! I adore a good click!\"" },
      { "emote", "sticks out the tongue in concentration, the pick wriggling. \"Almost... almost... Ta... it popped open! Tips are welcome, {pal}! Even a feather will do!\"" },
      { "say", "Boxes opened here! No lock too fancy, no chest too grumpy, no sky too high!" },
    },
    spiritual = {
      { "emote", "bends close to the lock and feels for the draft through the keyhole. \"Winds, guide my fingers.\"" },
      { "say", "Every lock has a weak spot, {pal}, and the wind can always find it. I just follow the breeze." },
      { "emote", "gives the opened box a light nod. \"Open. Praise the winds.\"" },
    },
  },
}
RL.RACE_LINES.ROGUE.stealth = {
  Troll = {
    honorable = {
      { "emote", "slips into the shadows like a jungle cat, a quiet tusk-lit smile fading to nothing. \"Quiet now. We Darkspear strike only when we must.\"" },
      { "emote", "melts into the dark with a nod to the loa of the night. \"Watch for me when it matters. Not before.\"" },
      { "say", "A headhunter hunts unseen. That is no dishonor, only discipline." },
    },
    boisterous = {
      { "emote", "tiptoes dramatically past, one huge foot at a time, tusks bared in a silent giggle. \"Shhh! I am being SNEAKY! You cannot see me at all!\"" },
      { "emote", "ducks behind a rock a third of the troll's size and vanishes, mostly. \"No troll is stealthier than me! Do not look at my crest!\"" },
      { "say", "Sneaking! The loudest sneak in all of Durotar, {pal}!" },
    },
    mystic = {
      { "emote", "folds into a patch of darkness and the eyes glimmer once, then are gone. \"A troll is only a shadow between two shadows, loa-kissed. Do not mind me.\"" },
      { "emote", "draws the dark around the shoulders like a cloak and slides sideways out of sight. \"Hir'eek the bat teaches silence, {pal}. I listen.\"" },
      { "say", "What cannot be seen cannot be struck. The loa taught that long ago." },
    },
    cunning = {
      { "emote", "melts into the shadows like smoke from a Darkspear drum fire. \"You will never see me. That is how I make my rent.\"" },
      { "say", "Quiet feet, quiet voice, quiet knife. Shadra approves." },
      { "emote", "slides behind a post and grins a tusked grin out of the dark." },
    },
    grim = {
      { "emote", "sinks into the shadows, the white tusks hidden, silent. \"Gone.\"" },
      { "say", "The dark is an ally. A cold one, like the loa of the dead." },
      { "emote", "vanishes, leaving not even a breath, only the smell of the jungle." },
    },
    jovial = {
      { "emote", "tiptoes with great drama into the shadows, tusks first. \"Shh! I am so quiet! You cannot even hear me being quiet!\"" },
      { "say", "Stealthy troll, coming through! Do not tell the loa, they will gossip!" },
      { "emote", "tucks into a corner and tries to look small, which for a troll is very hard. \"Shh! Is this working? Am I invisible yet?\"" },
    },
    spiritual = {
      { "emote", "murmurs a prayer to Hir'eek and fades into the dark. \"Bat of the night, hide me.\"" },
      { "say", "Hir'eek rules the night, {pal}. I just walk in it, very quietly." },
      { "emote", "touches the juju for luck and slips into the shadows." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "draws the cowl and steps into the shadow with a quiet bow. \"Stealth is no dishonor when the life of the Horde depends on it.\"" },
      { "emote", "moves with a hunter's silence, wary of every sound. \"Orcs are not known for quiet. That is why no one expects it.\"" },
      { "say", "A blade in the dark serves the same cause as a blade in the light of Orgrimmar." },
    },
    boisterous = {
      { "emote", "tiptoes with enormous, thumping, completely visible orc effort. \"Shh! I am sneaking! Nobody can see me! Nobody can hear me! Shh!\"" },
      { "emote", "presses against a wall that is much too narrow for the shoulders and tusks. \"They will never find me here! Ha! Do not tell them, ha!\"" },
      { "say", "You cannot see me! I am invisible! I am hiding behind the grog barrel of the Horde!" },
    },
    mystic = {
      { "emote", "steps into the shade, and the shade seems to lean closer. \"The Cleft of Shadow does not hide the rogue. It only forgets to remember.\"" },
      { "emote", "melts into the dark like dye into water in Durotar. \"Be the stone that no one notices, the wind that no one hears.\"" },
      { "say", "Quiet is a spirit, and the orc is its guest." },
    },
    cunning = {
      { "emote", "melts into a patch of Cleft of Shadow gloom, only a gleam of tusk remaining. \"Orcs are loud. That is why nobody checks the quiet ones.\"" },
      { "emote", "steps lightly along the wall, knife already palmed. \"Heavy feet are for the Warsong. I prefer light ones.\"" },
      { "say", "Stealth is patience with a Shattered Hand knife in it." },
    },
    grim = {
      { "emote", "slides into the dark like a Frostwolf stalking the snow, and goes still. \"Silence is a weapon too.\"" },
      { "emote", "moves low through the red dust without a sound. \"The Shattered Hand taught me. The shadows keep me.\"" },
      { "say", "Unseen. Unheard. Unmourned by the clans, if I fail." },
    },
    jovial = {
      { "emote", "tiptoes with giant, comical steps and a finger to the lips, tusks jutting. \"Shh! I am being sneaky! Do you see me? No? Perfect!\"" },
      { "emote", "presses against a wall far too thin to hide an orc. \"Surely no peon can see me! Hah!\"" },
      { "say", "Sneaky orc! Silent orc! Hungry orc! Quiet, quiet, quiet!" },
    },
    spiritual = {
      { "emote", "murmurs a prayer to the spirits of the night and fades into the shadows." },
      { "say", "The ancestors see me even in the Cleft of Shadow, {pal}. I hope no one else does." },
      { "emote", "touches the earth for luck and slips out of sight. \"Quiet, now.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "eases into the shadows, quiet as a sealed crypt. \"I do not hide from fear. I hide because some things are worth guarding by not being seen.\"" },
      { "say", "A deathstalker's art is patience. The dead have plenty of it. Let those who must see me see me; the rest will not." },
      { "emote", "steps back, and the dark folds around like an old grave-shroud." },
    },
    boisterous = {
      { "emote", "slinks off and crunches a twig, wincing loudly. \"Stealth! Nobody heard that! Nobody! Quiet! Corpses are very quiet!\"" },
      { "say", "I am sneaking! You cannot see me! No, I am not a tombstone, you are just confused!" },
      { "emote", "presses against a wall and holds a pose, clattering ribs and all." },
    },
    mystic = {
      { "emote", "fades into a darker patch of dark, and even the grave dust falls silent. \"The shadows know me. They take me in like a lost child of the Undercity.\"" },
      { "say", "To be unseen is to be everywhere. Every shadow in Tirisfal is my doorway." },
      { "emote", "seems to thin into the air, as though the veil between the dead and the living had opened." },
    },
    cunning = {
      { "emote", "slides into the shadow of a doorframe until only a faint smile remains. \"Nobody looks at the dead. It is a wonderful advantage.\"" },
      { "say", "Shh. The Undercity taught me that silence is a currency." },
      { "emote", "slips into stealth like a coin into a purse, a corpse among the shadows of the Undercity." },
    },
    grim = {
      { "emote", "melts into the dark, one more shadow in a ruined land. \"Quiet. The dead make no sound.\"" },
      { "say", "No breath. No heartbeat. Nothing to hear." },
      { "emote", "presses against a crypt wall until it forgets there was anyone there, no breath to give away the dead." },
    },
    jovial = {
      { "emote", "tiptoes theatrically, pressing a finger to the jaw. \"Shhh! I am invisible! Do not tell anyone I am invisible, or I will no longer be!\"" },
      { "say", "Sneaking, sneaking! The best part of being dead is that no one notices me, except the bats!" },
      { "emote", "peeks from behind a crypt pillar, then ducks back with a rattling giggle." },
    },
    spiritual = {
      { "emote", "murmurs a prayer to the Forgotten Shadow and fades into the dark. \"Keep me, as you always have.\"" },
      { "say", "The Shadow hides the faithful, {pal}. I am very faithful." },
      { "emote", "bows the head and is gone into the shadows." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "draws the hood close and steps into the shadow, vanishing like cloud from a hillside. \"Unseen is not unprincipled. I will keep my word in the dark as in the day.\"" },
      { "say", "The shen'dorei were called the hidden people long before I learned to slip a shadow, {pal}. I carry the name with care." },
      { "emote", "lowers the head and the figure fades into the dim, silent as a feather in still air." },
    },
    boisterous = {
      { "emote", "tiptoes very, very loudly past the group with exaggerated care and a stage whisper. \"Shhh! Nobody look! I am a hidden one, a shen'dorei! Is it working?\"" },
      { "say", "Stealth! The fine Skyborne art of being very quiet and very pleased with myself, {pal}!" },
      { "emote", "dives behind a barrel, pops back up with the feathers of the hair stuck out like a disguise, and grins." },
    },
    mystic = {
      { "emote", "folds into the shadow of a rock and the outline blurs, like a cloud passing over a hillside. \"The wind does not announce itself. Neither should I.\"" },
      { "say", "The shen'dorei lived hidden for seven thousand years, {pal}. The shadows know us well." },
      { "emote", "dissolves into the dim with the faintest ripple, like a feather lost in a gale." },
    },
    cunning = {
      { "emote", "steps sideways, and the shadows close like curtains, a breeze stirring the feathers. \"Nobody here but the wind.\"" },
      { "emote", "slips into the shade between one blink and the next. \"Hidden people, hidden ways. It runs in the blood of the shen'dorei.\"" },
      { "say", "Shen'dorei means hidden. I intend to honor the name." },
    },
    grim = {
      { "emote", "melts into the shadow without a sound, like the wind spirits did. \"Gone.\"" },
      { "emote", "crouches low, breath slowed, feathers pressed flat. \"Watch the room. Say nothing. I will do the rest.\"" },
      { "say", "Silence is a weapon. The sky has been silent a long while, and I carry it with me." },
    },
    jovial = {
      { "emote", "tiptoes with exaggerated care, grinning, and vanishes behind a post, feathers poking out. \"Shh! I am hiding! Very quietly! Do not tell anyone!\"" },
      { "emote", "presses a finger to the lips and gives a huge, silly wink before fading. \"Peek-a-boo! You will never find me, not even with the whole sky to search! Unless you look!\"" },
      { "say", "Stealth! Thrilling! I can hear my own feathers!" },
    },
    spiritual = {
      { "emote", "murmurs a prayer to the winds and fades into the shadows. \"Hide my scent, old friends.\"" },
      { "say", "The winds hide the faithful, {pal}. They hid Zephras Isle for thousands of years. They can hide me." },
      { "emote", "bows the head to the breeze and is gone." },
    },
  },
}
RL.RACE_LINES.ROGUE.sap = {
  Troll = {
    honorable = {
      { "emote", "steps out of the dark behind %t and strikes once, precisely, with the butt of a dagger. \"Sleep. A Darkspear headhunter could have been unkind.\"" },
      { "emote", "lowers the unconscious foe gently to the ground. \"No blood today. The Darkspear do not enjoy needless killing.\"" },
      { "say", "A quick headhunter's hand is a mercy. Rest, and wake wiser." },
    },
    boisterous = {
      { "emote", "sneaks up behind %t and whacks them on the head with a loud, hollow DONK. \"NIGHT NIGHT! Sleep tight! Shadra says sweet dreams!\"" },
      { "emote", "props the sleeping foe against a wall and tips an imaginary hat. \"I did warn you, {pal}! Well, I did not, but it would have been fair!\"" },
      { "say", "Sapped! Everybody saw that! It was the best sap in all of Kalimdor! The Darkspear are SO proud!" },
    },
    mystic = {
      { "emote", "touches %t on the temple with a venom-dusted finger, and the world drops softly away. \"Shadra's kiss is gentle, if you do not fight it.\"" },
      { "emote", "lets a sleeping foe's head rest on a stone and whispers a rune over it. \"Dream of the loa, little one. They will be kind to you.\"" },
      { "say", "Sleep is the cousin of death, says Bwonsamdi. I only introduce the two." },
    },
    cunning = {
      { "emote", "creeps from the shadows and raps a bone club on the back of a skull. \"Sleep well. I will keep your things safe. For a while.\"" },
      { "say", "Nighty night. Do not wake up until Shadra's venom and I are done." },
      { "emote", "catches %t from behind and taps a skull with a bone club. \"Rest now, {pal}. You looked tired.\"" },
    },
    grim = {
      { "emote", "strikes from the dark without a sound, a headhunter's club falling. \"Down.\"" },
      { "say", "Sleep. It is mercy. The loa would have been less kind." },
      { "emote", "catches %t unaware and drops them with a headhunter's club. \"Quiet now.\"" },
    },
    jovial = {
      { "emote", "pops out from the shadows and thumps a skull with a bone club, giggling. \"Bonk! Sweet dreams! Do not worry, it only hurts a little!\"" },
      { "say", "Ha! Did not see me coming! Nobody does, because a Darkspear headhunter is wonderful at this!" },
      { "emote", "pats %t gently on the head with a headhunter's club after the bonk. \"There, there. Have a nap.\"" },
    },
    spiritual = {
      { "emote", "murmurs a prayer to Shadra and slips the blade back into its sheath. \"Sleep, but do not die. Not today.\"" },
      { "say", "Shadra taught me patience, {pal}. A quiet tap, and a prayer for the one who naps." },
      { "emote", "saps %t and sets a small fruit offering beside the sleeping body. \"For the loa, {pal}, so you sleep sweetly.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "strikes from the shadows with the flat of a blade and lowers the sleeping foe to the ground. \"You are alive, and you will wake. Remember this mercy of the Horde.\"" },
      { "emote", "ties a calm silence around %t with one swift tap. \"Sleep. We will meet again in the light, and we will settle it fairly, mak'gora if you wish.\"" },
      { "say", "A sap is no mak'gora, and I do not claim it is. It is only prudence." },
    },
    boisterous = {
      { "emote", "bonks the foe over the head with a thud like a dropped Orgrimmar anvil. \"NIGHT NIGHT, runt!\"" },
      { "emote", "tucks %t under an arm like a sack of grain, snickering in tusks. \"Oops! You fell asleep on my club! Several times!\"" },
      { "say", "Sleep tight, you big lump! The Horde will not even take your boots! Much!" },
    },
    mystic = {
      { "emote", "touches the foe and the world goes quiet around them. \"Sleep. The ancestors will watch over you, and they are not kind.\"" },
      { "emote", "whispers a lullaby from the red hills of Durotar at %t, and the eyes close. \"Dream deeply. The shadows make fine blankets.\"" },
      { "say", "Wake with a headache and a memory of nothing, and the wolves will not tell." },
    },
    cunning = {
      { "emote", "slips behind %t and raps a sap across the skull with a muffled thump. \"Sleep tight. The Alliance guards will find you tomorrow. Perhaps. The Shattered Hand never rushes.\"" },
      { "emote", "steps lightly out of the shadow and swings a padded cosh. \"A nap for the loud one. The Shattered Hand sends its regards.\"" },
      { "say", "Do not fret. An orc only borrows your consciousness." },
    },
    grim = {
      { "emote", "slides behind %t and strikes once, precise and quiet. \"Down. Stay down. The clan sends its regards.\"" },
      { "emote", "lowers the cosh and looks at the fallen without feeling. \"No blood. No noise. That is mercy, orc style.\"" },
      { "say", "Sleep. Wake when the Horde is done." },
    },
    jovial = {
      { "emote", "taps %t on the head with a floppy sap and giggles. \"Bonk! Sweet dreams, sleepy one! The Horde sends its love!\"" },
      { "emote", "tiptoes up with a comically large cosh, tusks quivering, and swings. \"Bonk! I told you an orc could be sneaky!\"" },
      { "say", "Nap time! Lok'tar, and sweet dreams to the Alliance!" },
    },
    spiritual = {
      { "emote", "murmurs a short prayer to the ancestors before the blow. \"Sleep, but do not die. Not today.\"" },
      { "say", "Even a sap deserves a prayer, {pal}. The ancestors frown on needless killing." },
      { "emote", "saps %t and lays them down gently. \"Rest, {pal}. The ancestors will watch you sleep.\"" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "steps from the dark and lays a firm blow upon the head of %t. \"Forgive me. A sleeping foe is a foe not killed. I take no pleasure in it.\"" },
      { "say", "I do not strike without cause. Yet cause is plentiful tonight, for those who kill the dead." },
      { "emote", "lowers the sapped foe gently to the ground. \"Sleep. You will wake with a headache and a lesson. Neither the Scarlets nor the Alliance learn it quickly.\"" },
    },
    boisterous = {
      { "emote", "bonks %t on the head with a loud crack, and a bit of the dead hand's finger flies off. \"Nighty-night! Do not worry, I only meant to hit you a LITTLE!\"" },
      { "say", "Sap! Ha! They never see it coming! They never see a dead rogue coming!" },
      { "emote", "grins and catches the falling enemy by the collar, setting them down gently on the grave dust. \"Rest, little one! Sweet dreams! They are better than mine!\"" },
    },
    mystic = {
      { "emote", "whispers into the ear of %t before striking. \"Dream of a quiet place. I will see you there. It is in a crypt.\"" },
      { "say", "Sleep is a small death. A deathstalker only gives a lesson of it." },
      { "emote", "taps the brow of the target with a cold finger, and the eyes roll up to white." },
    },
    cunning = {
      { "emote", "steps from the dark and raps %t smartly on the skull. \"Sleep, you poor fool. I have been dead longer than you have been awake.\"" },
      { "say", "A tap, a nap, a quiet loss of dignity. The Undercity sends its regards." },
      { "emote", "lowers the sapped body to the ground with a polite pat of a bony hand." },
    },
    grim = {
      { "emote", "drops from the shadow of a crypt and brings the cudgel down on %t. \"Quiet now.\"" },
      { "say", "Sleep. The dead never do. You will not see the next blow." },
      { "emote", "steps over the fallen, the dead face unmoved." },
    },
    jovial = {
      { "emote", "taps %t on the head with a cudgel, grinning. \"Nighty-night! I will bring you a Tirisfal pumpkin for the morning!\"" },
      { "say", "Bonk! Rest easy, {pal}! The dead take plenty of naps, and we love every one!" },
      { "emote", "tucks the sapped body into a neat, undignified pose, humming a Brill tavern tune." },
    },
    spiritual = {
      { "emote", "murmurs a dry prayer to the Shadow before the blow. \"Sleep. The dark is kind.\"" },
      { "say", "A deathstalker spares a foe now and then, {pal}. The Shadow likes a little mercy." },
      { "emote", "saps %t and lays them down gently. \"Rest, {pal}. The Shadow will watch over you while you sleep.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "steps silently behind %t and delivers a clean, careful blow to the back of the head. \"Sleep. You will wake with a sore head, an intact life, and a feather in your hand.\"" },
      { "say", "I take no joy in this, only the shortest road to peace. The sky is wide enough for both of us." },
      { "emote", "lowers the sapped body gently to the earth and tucks a feather into the cloak as a courtesy." },
    },
    boisterous = {
      { "emote", "drops from a rock, taps %t on the back of the head with a flourish, and takes a bow. \"Nighty-night! Sweet dreams of Skywall, Alliance!\"" },
      { "say", "Knock knock! Who is there? The wind, and it is holding a very heavy sack!" },
      { "emote", "catches the sapped body, props it against a wall, and drapes a feather on the ear like a hat." },
    },
    mystic = {
      { "emote", "slips unseen behind %t, breathes a hush at the neck, and delivers a quiet tap. \"Rest. The wind is not done with you yet.\"" },
      { "say", "Sleep is only a short death with kinder terms. Take it as a gift from the wind." },
      { "emote", "whispers to the stillness, and the sapped body folds gently to the earth like a falling feather." },
    },
    cunning = {
      { "emote", "steps behind %t, taps once with a gloved fist, and catches the swaying body, feathers brushing. \"Rest now. Everyone is more charming asleep.\"" },
      { "emote", "lets a hush fall as the foe crumples with a soft, soft thud. \"Sap. Do you see? Neat, quiet, profitable. Even the wind did not hear it.\"" },
      { "say", "A good sleep, and a pocket lighter. Everyone wins but you." },
    },
    grim = {
      { "emote", "strikes %t at the base of the skull with one short, exact blow. \"Down. Stay down.\"" },
      { "emote", "lowers the body to the dust, breath even. \"Not dead. Not yet. Count to a hundred, and the wind will keep the rest.\"" },
      { "say", "Sleep. The Horde will do the rest. The sky already has." },
    },
    jovial = {
      { "emote", "taps %t on the head with a quick, gentle bonk, feathers fluttering. \"Bonk! Nighty night! Sweet dreams of floating islands!\"" },
      { "emote", "catches the toppling foe with a gentle hand and props them against a wall. \"There we are! Comfy? Do not move, very important! Windshapers can be gentle!\"" },
      { "say", "Sleepy time! Quietest battle I have ever won, even in the sky!" },
    },
    spiritual = {
      { "emote", "murmurs a prayer to the winds before the blow. \"Sleep. Let the breeze soothe your head.\"" },
      { "say", "A light tap, a long nap, {pal}. The winds approve of quiet work." },
      { "emote", "saps %t and lays them down gently in the grass. \"Rest, {pal}. The winds will fan you while you sleep.\"" },
    },
  },
}
RL.RACE_LINES.ROGUE.vanish = {
  Troll = {
    honorable = {
      { "emote", "drops a pinch of ash, and the smoke takes the headhunter away like a breath. \"A wise Darkspear knows when the fight is lost. We live to return.\"" },
      { "emote", "steps back into the smoke, a hand over the heart in farewell. \"Another day, comrades. The Darkspear hunt is not over.\"" },
      { "say", "Even Sen'jin chose a retreat to save his people. There is no shame in vanishing." },
    },
    boisterous = {
      { "emote", "slams a smoke bomb down and vanishes behind a billowing, coughing cloud. \"BYE! Do not look for me! No troll was ever HERE!\"" },
      { "emote", "winks one eye and fades out of sight, cackling. \"Catch me, Alliance, if you can! You CANNOT, I am a TROLL!\"" },
      { "say", "Smoke! Poof! No one knows where I went! Not even me, {pal}!" },
    },
    mystic = {
      { "emote", "folds into a curl of smoke and is simply, quietly not there. \"A troll was a shadow, and now is a different one. Hir'eek approves.\"" },
      { "emote", "scatters a handful of ashes into the air, and the ashes drift where the troll stood. \"Bwonsamdi's shadow walks beside me, {pal}. He is shy.\"" },
      { "say", "No one is truly seen. Some of us, like Darkspear headhunters, just help the illusion." },
    },
    cunning = {
      { "emote", "drops a smoke pellet and the air curdles like witch doctor smoke. \"I was never here. Ask Bwonsamdi. He does not know either.\"" },
      { "say", "Gone before the bill came due, and the loa did not even see me leave." },
      { "emote", "steps into smoke, leaving a small bone juju behind. \"A souvenir.\"" },
    },
    grim = {
      { "emote", "vanishes in a puff of voodoo smoke. \"Gone.\"" },
      { "say", "They will not find me. Not even a shadow hunter could." },
      { "emote", "slips into the voodoo smoke and does not return." },
    },
    jovial = {
      { "emote", "pops a smoke pellet and fans the cloud with a laugh. \"Poof! Where did I go? A troll never tells!\"" },
      { "say", "Gone like a bat at sunrise! Hir'eek taught me!" },
      { "emote", "vanishes in a puff, then pokes a tusk out of the smoke. \"Boo! Just kidding, I am still gone.\"" },
    },
    spiritual = {
      { "emote", "vanishes in a puff of smoke with a quick cry to Hir'eek. \"Hide me, bat of the night!\"" },
      { "say", "The loa love a clever exit, {pal}. Praise Hir'eek, I am gone." },
      { "emote", "disappears, leaving only a single bat feather drifting to the ground." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "clenches a fist, and the shadows fold around the figure. \"I withdraw. There is no shame in surviving to fight again for the Horde.\"" },
      { "emote", "vanishes in a puff of black smoke. \"The Cleft of Shadow taught an orc this. May it never be needed twice.\"" },
      { "say", "A warrior of the Horde who lives can avenge. One who dies cannot." },
    },
    boisterous = {
      { "emote", "throws down a smoke bomb with a theatrical cough. \"Farewell, fools! Try to catch an orc who is not there!\"" },
      { "emote", "disappears in a bang of Durotar dust and a roar of laughter. \"Magic trick! Now where did I put my axe?\"" },
      { "say", "So long, Alliance! Remember an orc as the one who was never here!" },
    },
    mystic = {
      { "emote", "steps into a fold in the world and the red dust settles over the gap. \"I was never here. The shadows of the Cleft will swear to it.\"" },
      { "emote", "fades like breath on a cold morning in the Valley of Trials. \"Gone is only another word for elsewhere.\"" },
      { "say", "Ask the wind over Durotar where I went, and it will say it does not know." },
    },
    cunning = {
      { "emote", "drops a smoke pellet and fades with a flourish of a bow. \"Do not look for me. The Cleft of Shadow will swear I never left.\"" },
      { "emote", "steps back into a cloud of grey smoke. \"A clean exit is worth ten brawls. Ask any orc who has seen ten.\"" },
      { "say", "Was I here? Ask the red dust of Durotar. It tells nothing." },
    },
    grim = {
      { "emote", "drops smoke at the feet and vanishes without a word. \"Gone. Do not follow. Not even the Horde.\"" },
      { "emote", "turns into a shadow in the swirling grey. \"Today I live. The Horde needs me for the next fight.\"" },
      { "say", "Smoke and silence. The Shattered Hand's oldest escape." },
    },
    jovial = {
      { "emote", "waves a handful of smoke and disappears with a loud orcish cough. \"Abracadabra! Hah! I am not here! Look elsewhere!\"" },
      { "emote", "bursts into a puff and peeks out, tusks first, grinning. \"Boo! Wait. I am meant to be gone! Poof!\"" },
      { "say", "Gone! Back for supper! Do not eat my boar, Orgrimmar!" },
    },
    spiritual = {
      { "emote", "vanishes in a puff of smoke with a quick prayer to the spirits of the air. \"Carry me off!\"" },
      { "say", "The wind spirits owe me a favor, {pal}. I just called it in." },
      { "emote", "disappears, leaving only a swirl of red dust behind." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "bows once, a hand over the chest, and fades into a smoke of grave dust. \"Until we meet again. I withdraw only to return.\"" },
      { "say", "A deathstalker knows when to leave. Remember the retreat, and the return." },
      { "emote", "slips away, leaving only the chill of a crypt door closing." },
    },
    boisterous = {
      { "emote", "drops a smoke bomb, and an unwelcome smell of the Undercity follows. \"Poof! Gone! Did you see that? No? EXACTLY!\"" },
      { "say", "FAREWELL! I was never here! Ask anyone! The dead are very good at being forgotten!" },
      { "emote", "vanishes in a puff, then pops back to grab a dropped finger, and vanishes again." },
    },
    mystic = {
      { "emote", "dissolves into the green gloom of grave-mist. \"I was a rumor. Now I am only a rumor again, a Forsaken's whisper in Brill.\"" },
      { "say", "Where did I go? Everywhere the shadow is, from Tirisfal to Silverpine." },
      { "emote", "steps through a fold in the air, and the cold of the grave lingers a moment after." },
    },
    cunning = {
      { "emote", "drops a vial of smoke and is not there when it clears. \"Forget my face. It is mostly stitches anyway.\"" },
      { "say", "The best exit leaves a bill on the table and an empty chair, like a Scarlet who met the Undercity." },
      { "emote", "tips the head on a stitched neck, steps back, and is simply absent, like a dead man's name." },
    },
    grim = {
      { "emote", "slips into a puff of black smoke, gone. \"Gone. Like the dead.\"" },
      { "say", "Do not look for me. I have already left, as the Dark Lady's agents do." },
      { "emote", "fades into the dark like a name from the family tomb." },
    },
    jovial = {
      { "emote", "bursts in a puff of smoke, then peeks back from behind it. \"Poof! Gone! Did you miss me? I have been dead a lot longer than that!\"" },
      { "say", "Vanished! That is the best trick I know, apart from the one with the jaw!" },
      { "emote", "waves and disappears, leaving only a faint, bony cackle." },
    },
    spiritual = {
      { "emote", "vanishes into the dark with a quick prayer to the Shadow. \"Take me in!\"" },
      { "say", "The Shadow takes in the forgotten, {pal}. Today it took me in. Quickly." },
      { "emote", "disappears, leaving only a faint scent of grave dirt behind." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "bows slightly to the foe, then dissolves into a small puff of silver cloud. \"You will not find what you seek here. I regret the trouble.\"" },
      { "say", "A retreat in good order is no dishonor, {pal}. The Empyrean Blades teach it first." },
      { "emote", "steps backward into the shadow and is gone, a single feather drifting where the figure stood." },
    },
    boisterous = {
      { "emote", "flings down a handful of dust, bellows a farewell, and vanishes in a puff of silver cloud. \"So long, lowlanders! You never saw me, and you never will!\"" },
      { "say", "Poof! Gone with the wind! Where? Not telling! Ha ha ha!" },
      { "emote", "takes a sweeping bow, spins on a heel, and disappears in a gust just as a shout rises from the crowd." },
    },
    mystic = {
      { "emote", "steps sideways, and the world seems to forget where the figure stood. \"Where does a breeze end up when it stops? Ask it, {pal}.\"" },
      { "say", "I was never here. The wind will tell you so, if you ask it nicely." },
      { "emote", "fades into the air like breath on a cold morning, and the silence rushes into the gap." },
    },
    cunning = {
      { "emote", "drops a smoke pellet and is simply not there when it clears, a feather left in the air. \"Odd. I was just here. Perhaps you imagined me.\"" },
      { "emote", "vanishes in a puff of grey smoke, a single feather dancing down. \"Ask the Windshapers where I went. They will not know either.\"" },
      { "say", "Exit, stage nowhere. Hidden people do hate a loud goodbye. Do send my regards to the next one who looks up." },
    },
    grim = {
      { "emote", "melts into grey smoke without a word, a cold gust left behind. \"Not today.\"" },
      { "emote", "slips from sight, a cold breeze left behind. \"Remember me as unseen. Like Zephras Isle.\"" },
      { "say", "They will find only smoke. I will find them first, from above." },
    },
    jovial = {
      { "emote", "tosses a puff of powder, giggles, and pops out of sight. \"Poof! I am a cloud! Bye bye! Do tell the sky I said thank you!\"" },
      { "emote", "spins in the smoke with arms out, then is gone, leaving a feather. \"Magic! Wait, no, not magic! Much better! Air!\"" },
      { "say", "Now you see me, now you do not! Admit it, that was lovely, and swift as a gale!" },
    },
    spiritual = {
      { "emote", "vanishes in a swirl of wind and feathers with a quick prayer. \"Carry me off!\"" },
      { "say", "The winds owe the Skyborne much, {pal}. Today they paid a little back." },
      { "emote", "disappears, leaving only a single feather drifting on the breeze." },
    },
  },
}

-- --------------------------------------------------------------- Warrior --
RL.RACE_LINES.WARRIOR = {}
RL.RACE_LINES.WARRIOR.shouts = {
  Troll = {
    honorable = {
      { "emote", "draws a deep breath into a broad chest and plants both feet. \"Hear me, Darkspear! Stand firm, and the loa stand with you!\"" },
      { "emote", "raises the weapon overhead with a steady, ringing voice. \"A shout is a promise to those beside you. This is the Darkspear's.\"" },
      { "say", "Sen'jin's voice carried across the Echo Isles in the hour of need. May mine carry as far." },
    },
    boisterous = {
      { "emote", "throws back the head and bellows so loud the nearest bat falls out of the sky. \"AAAARGH! DARKSPEAR! DARKSPEAR! DAR-KSPEAR!\"", "ROAR" },
      { "emote", "beats both fists on the chest, and the war beads rattle like hail. \"Hear that? That is the sound of a troll who is READY!\"" },
      { "say", "My lungs are bigger than your entire army, {pal}! Listen to them!" },
    },
    mystic = {
      { "emote", "lets out a low, rolling call that seems to come from far beneath the ground. \"A shout is only a drum beaten by the lungs. Listen to what it says.\"" },
      { "emote", "whispers a single word, and the air itself shudders. \"The loa shout through me, {pal}. I only lend the throat.\"" },
      { "say", "Silence is a kind of scream, the loa say. This is the other kind." },
    },
    cunning = {
      { "emote", "fills the lungs and tilts the head back, tusks bared in a sly smile. \"A well-timed roar can win a fight before it starts. Or win a better price.\"" },
      { "say", "Shouting is cheap, which is why a Darkspear berserker does so much of it." },
      { "emote", "cups both hands around the tusks and smirks. \"Loud enough for the loa to hear. Bwonsamdi too.\"" },
    },
    grim = {
      { "emote", "draws a long breath through the tusks, jaw set. \"Listen.\"" },
      { "say", "A roar says what a blade means. The loa listen to both." },
      { "emote", "stands silent, then lets out one low rumble like a Darkspear drum." },
    },
    jovial = {
      { "emote", "cups both hands at the tusks and bellows with a grin. \"Can you hear me in Sen'jin Village? How about the Echo Isles? Louder!\"", "ROAR" },
      { "say", "A good shout clears the lungs and the enemy! The loa love it!" },
      { "emote", "thumps the chest and hollers at the sky. \"Hir'eek, you hear that? That is a shout!\"" },
    },
    spiritual = {
      { "emote", "fills the lungs and roars a shrine chant loud enough for every loa to hear. \"Hear the Darkspear!\"" },
      { "say", "The loa like a loud prayer, {pal}. That is why trolls shout so much." },
      { "emote", "bows to the sky after every war cry, just to be polite." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "draws in a deep breath that fills the chest and lifts the tusks. \"A shout is a vow made loud. Let each of mine be kept.\"" },
      { "emote", "roars across the field and the clan banners tremble. \"The cry of the Warsong carried over the hills of Draenor. Let ours carry farther.\"" },
      { "say", "The voice is a weapon of the Horde, and an orc does not waste it." },
    },
    boisterous = {
      { "emote", "inhales until the armor creaks and BELLOWS. \"Did you hear that? Orgrimmar heard that! The gnomes of Gnomeregan heard that!\"", "ROAR" },
      { "emote", "cups a hand to an ear, tusks bared in a grin. \"I cannot HEAR you, grunts! Louder! LOUDER!\"" },
      { "say", "Shout it again! Shout it until the walls of Ironforge crack, for the Horde!" },
    },
    mystic = {
      { "emote", "breathes a low note that hums in the bones of the group. \"The voice is a drum. The world dances to it, whether it knows or not.\"" },
      { "emote", "opens the mouth and the sound seems older than the throat. \"The ancestors shout through me. I only lend the breath.\"" },
      { "say", "A shout is a stone thrown into the air over Durotar. Watch where the ripples land." },
    },
    cunning = {
      { "emote", "cups both hands round the tusks and lets out a bellow tuned to carry. \"A shout is a word with a better effect. I say the right ones to the right orcs.\"" },
      { "emote", "draws breath slowly and lets the roar echo off the walls of Orgrimmar. \"A shout wins wars, if the clans hear it at the right time.\"" },
      { "say", "They hear the roar. They never hear the Shattered Hand knife behind it." },
    },
    grim = {
      { "emote", "opens the jaw and lets a roar rumble from the chest. \"The Warsong's cry still rings in my ears. I use it carefully.\"" },
      { "emote", "clenches both fists and bellows once, hard. \"A shout is a weapon. Aim it like an orc axe.\"", "ROAR" },
      { "say", "No song. No speech. Only the Horde war cry, and the silence after. Lok'tar." },
    },
    jovial = {
      { "emote", "takes the deepest breath in Durotar and lets it out in a thundering roar. \"AAAAARGH! Hah! Shouted so loud the scorpids ran away!\"", "ROAR" },
      { "emote", "beats a Warsong rhythm on the chest and howls with laughter. \"Shout! Shout! Let the Alliance hear us in Stormwind!\"" },
      { "say", "I have lungs like a Horde war drum, and I use them!" },
    },
    spiritual = {
      { "emote", "fills the lungs and roars loud enough for every ancestor to hear. \"Hear the clans!\"" },
      { "say", "I shout so the ancestors can hear me, {pal}. They are far away, and very old." },
      { "emote", "bows to the sky after the shout, fist over the heart." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "fills the great chest and lifts the horned head toward the sun. \"Let my voice be the voice of the Bloodhoof. Hear it, and stand tall.\"", "ROAR" },
      { "emote", "sets both hooves and speaks in a deep, steady tone. \"A shout is not for rage, but for courage. Gather it, {pal}.\"" },
      { "say", "The plains carry a voice a long way. Let mine carry honor back to Thunder Bluff." },
    },
    boisterous = {
      { "emote", "inflates the chest like a bellows and bellows loud enough to fold the grass flat. \"HAAAAAH! Did the harpies hear that? Good! Let them tell their kin!\"", "ROAR" },
      { "emote", "cups both hands round the muzzle and booms. \"A tauren's voice reaches Thunder Bluff from Bloodhoof Village! Mine reaches Orgrimmar!\"" },
      { "say", "LOUD! LOUDER! LOUDEST! The kodo ran off and I regret nothing!" },
    },
    mystic = {
      { "emote", "draws a long breath, and the grass of the plains goes quiet as if listening. \"A shout is a message to the world. The Earth Mother answers when the grass stops trembling.\"" },
      { "emote", "lets out a low, rolling note that shivers the grass. \"Not every shout needs to be loud to carry across the mesas.\"" },
      { "say", "Sound is only air remembering a shape. I give it a shape the ancestors would know." },
    },
    cunning = {
      { "emote", "draws a deep breath and a roar rolls across the field from a chest that sounds like a kodo drum. \"A shout is a tool, {pal}. Aim it where the enemy's courage lives.\"" },
      { "emote", "cups a hand to a horned head and bellows across the mesa, then smiles slowly as the echo returns." },
      { "say", "Why chase the enemy when a tauren roar can make them run to you? Use the lungs, spare the hooves." },
    },
    grim = {
      { "emote", "fills the chest and lets out a bellow like a kodo drum struck once. \"Hear it. Remember it.\"", "ROAR" },
      { "emote", "holds a long breath and the plains of Mulgore seem to wait." },
      { "say", "A shout is what a shu'halo does when the words run out." },
    },
    jovial = {
      { "emote", "takes a gigantic breath, chest swelling like a bellows, and lets out a rolling, happy bellow. \"Whoo! Can you hear that, Mulgore? That is a tauren lung!\"", "ROAR" },
      { "emote", "cups both hands round the mouth and shouts down a Thousand Needles canyon, hooves braced, then laughs at the echo." },
      { "say", "Hear me, plains, hear me, sky, hear me, grumpy Grimtotem neighbour!" },
    },
    spiritual = {
      { "emote", "fills the lungs and bellows a war song of the tribes. \"Hear us, Earth Mother!\"" },
      { "say", "The Earth Mother hears every war song of the shu'halo, {pal}. I sing mine loud." },
      { "emote", "bows the horns to the sky after the war cry." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "draws no breath, having none, and lets a hard voice rise from the chest. \"The dead need no air to speak. I speak anyway, and my voice will be heard.\"" },
      { "say", "A soldier's voice is a weapon. Mine has outlasted the grave." },
      { "emote", "stands tall and bellows across the field like a Lordaeron drum. \"Hear me, all of you, living and dead.\"" },
    },
    boisterous = {
      { "emote", "bellows so loud the jaw detaches and flies off. \"HAAAH! I do not even have lungs and I am LOUDER than you!\"" },
      { "say", "I CAN SHOUT ALL DAY! I NEVER GET HOARSE! I HAVE NO THROAT LEFT TO HURT!", "ROAR" },
      { "emote", "thumps the chest, and a hollow boom echoes across Tirisfal. \"Listen up! Everyone! Even the dead!\"" },
    },
    mystic = {
      { "emote", "exhales a long, cold sound that is more wind than breath. \"The voice of the dead is the sound the world makes when it listens.\"" },
      { "say", "Shouts are a spell the throat can cast. Mine casts from somewhere older, beneath Lordaeron." },
      { "emote", "opens the mouth, and a low moan like a far-off crypt gate rolls over the field." },
    },
    cunning = {
      { "emote", "clears a dusty throat that has not breathed in years. \"Shouting is cheap. Not breathing means I never run out.\"" },
      { "say", "A good shout is a message. The Alliance gets it, the Scarlets get it, and I never repeat myself." },
      { "emote", "cups a hand to the jaw and lets rip, the rib cage ringing like a bell." },
    },
    grim = {
      { "emote", "draws no breath and shouts anyway, the sound hollow and flat. \"Hear me.\"" },
      { "say", "I do not need breath to be heard. The grave carries sound." },
      { "emote", "lets the shout echo down the road to Tirisfal and into the silence of the dead." },
    },
    jovial = {
      { "emote", "takes a very deep breath, remembers there is none, and shouts anyway. \"Lungs are optional! Ahhh!\"" },
      { "say", "Shouting is my favourite thing! No breath required, no throat sore, no voice to lose!" },
      { "emote", "bellows until the bats flutter and the pumpkin patch shakes." },
    },
    spiritual = {
      { "emote", "fills a chest with no breath in it and roars anyway. \"Hear the Forsaken!\"" },
      { "say", "I have no lungs to speak of, {pal}, but the Shadow lends me a voice." },
      { "emote", "bows to the dark after the war cry, jaw creaking." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "draws a deep breath and lifts the chin, the chest swelling with a ringing cry. \"Let the whole sky hear it! The Skyborne will not be silenced!\"" },
      { "say", "A shout is a vow made aloud, {pal}. I make mine to everyone who stands beside me." },
      { "emote", "plants both feet and lets out a clear, ringing call that echoes among the Rohashi Spires like a gale." },
    },
    boisterous = {
      { "emote", "cups both hands round the mouth and bellows until the feathers in the hair stand up. \"AAAAAAH! Did that carry? Good! The whole of Valanaar should have heard it!\"", "ROAR" },
      { "say", "Lungs of an eagle, voice of a gale, and zero indoor manners! Shout with me, {pal}!", "CHEER" },
      { "emote", "takes a deep breath, spreads both arms, and lets out a bellow that startles three crows and shakes a feather loose." },
    },
    mystic = {
      { "emote", "stands still and breathes the wind in, then lets it out as a single deep note. \"A shout is only the wind finding a throat. I lend it mine.\"" },
      { "say", "Even a cry has a shape, {pal}. Mine takes the shape of a standing stone." },
      { "emote", "tilts the head up and a clear tone rolls from the chest, rising until the air itself seems to answer." },
    },
    cunning = {
      { "emote", "fills the lungs and lets the roar curl out like a thrown rope, the wind carrying it. \"A shout is just a very loud rumor. Today I started a good one.\"" },
      { "emote", "cups hands to the mouth, grinning sideways. \"Battle, demoralizing, intimidating, challenging. Pick whichever hurts most. The Empyrean Blades pick all four.\"" },
      { "say", "Why argue when the whole sky can hear me? Let them think about it." },
    },
    grim = {
      { "emote", "draws a breath that shakes the ribs and rustles the feathers. \"Hear this. All of you.\"" },
      { "emote", "sets the jaw as the cry rolls out over the field like a gale. \"A shout is a weapon. Mine is not subtle.\"" },
      { "say", "The wind spirits are silent. I will not be." },
    },
    jovial = {
      { "emote", "takes a monstrous breath and bellows a note that wobbles the feathers. \"Can you hear me all the way in Valanaar? I hope so! I did my best!\"" },
      { "emote", "cups both hands and lets out a mighty, wobbly cry. \"A proper Skyborne bellow! Not as loud as an orc, but with better manners!\"" },
      { "say", "Shouts! Loud! Louder! Loudest! I could do this all day, until the wind brings back the echoes!" },
    },
    spiritual = {
      { "emote", "fills the lungs and shouts into the wind. \"Hear the Skyborne!\"" },
      { "say", "The winds carry a shout farther than any prayer, {pal}. So I shout my prayers." },
      { "emote", "bows to the sky after the war cry, feathers settling." },
    },
  },
}
RL.RACE_LINES.WARRIOR.stances = {
  Troll = {
    honorable = {
      { "emote", "draws a slow breath and settles the weight onto the balls of the feet. \"A troll warrior is made by discipline, not berserk rage. Rage is only a part of it.\"" },
      { "emote", "closes the eyes briefly, finding the stance the moment calls for. \"The Darkspear learned long ago that readiness wins more fights than strength.\"" },
      { "say", "Sen'jin said a fighter must know what to be, before the fight begins." },
    },
    boisterous = {
      { "emote", "rolls the shoulders with a sound like cracking boulders and glares at the nearest enemy. \"Stance! Pose! POSE! Tusks up! A troll looks MAGNIFICENT!\"" },
      { "emote", "lunges forward, then back, then sideways, grinning from tusk to tusk. \"You pick, {pal}! I do ALL the stances! Even the silly ones!\"" },
      { "say", "Left foot, right foot, two big toes! A troll is the best at stances!" },
    },
    mystic = {
      { "emote", "shifts a heel and the dust swirls once, then settles. \"I step where the loa step, {pal}. They are very good dancers.\"" },
      { "say", "The fight is a drum, and the stance is the beat I choose to follow." },
    },
    cunning = {
      { "emote", "rolls both shoulders and shifts the weight with a tusked smile. \"A good fighter knows when to show a hand. Shift, then strike.\"" },
      { "say", "A stance is a bargain with the body. A troll gets the better end, thanks to regeneration." },
      { "emote", "tests the grip on a throwing axe and shifts both feet. \"Ready for anything, even Bwonsamdi's mood.\"" },
    },
    grim = {
      { "emote", "sets the feet and the tusked jaw. \"Ready.\"" },
      { "say", "The body fights. The loa choose how." },
      { "emote", "tightens the grip on the axe and goes still as a Darkspear on the hunt." },
    },
    jovial = {
      { "emote", "wiggles both big troll toes and grins. \"Which stance shall it be? I will wiggle all my toes in every one!\"" },
      { "say", "Feet apart, tusks up, grin wide! That is a stance, {pal}!" },
      { "emote", "strikes a ridiculous pose and holds it like a carved totem. \"Behold! The Darkspear Dancer stance!\"" },
    },
    spiritual = {
      { "emote", "touches the juju before every change of stance. \"Loa, steady my feet.\"" },
      { "say", "A berserker keeps the loa close, {pal}. Calm or wild, they are always watching." },
      { "emote", "bows briefly to the loa, then settles into the new stance." },
      { "emote", "stands completely still and the shadows lean in, as if listening. \"A stance is a prayer for the body, to the loa. Some prayers are answered.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "sets the feet and settles the shoulders with a slow, deliberate breath. \"A warrior of the clans chooses a stance as a chieftain chooses a path: carefully, and for the people.\"" },
      { "emote", "rolls the shoulders and the posture changes, firm as a cliff in Durotar. \"Every battle is a different ground. The Horde is ready to meet it.\"" },
      { "say", "Discipline is the first weapon of the clans, and the one that is never taken." },
    },
    boisterous = {
      { "emote", "cracks every joint with a sound like a tree falling in Orgrimmar. \"Stance! Any stance! As long as it is mine, and it is LOUD!\"" },
      { "emote", "strikes a pose and flexes both arms, tusks gleaming. \"Battle, defensive or berserker! All of them make an orc look excellent!\"" },
      { "say", "Change of stance! Change of mood! Same orc, same axe!" },
    },
    mystic = {
      { "emote", "moves from one stance to the next like a dance with an invisible ancestor. \"The body remembers what the mind forgot. The warriors of Draenor danced so.\"" },
      { "emote", "breathes in, and the weight shifts like a tide. \"A stance is only a way to listen with the whole orc.\"" },
      { "say", "Stillness is also a stance, and the oldest of the clans." },
    },
    cunning = {
      { "emote", "rolls the shoulders and picks a stance as carefully as a Shattered Hand card. \"Every stance is a bluff. Pick the one the enemy does not expect.\"" },
      { "emote", "shifts weight and eyes the exits of Grommash Hold. \"Defend, strike or rage. I choose the one that pays.\"" },
      { "say", "A warrior with one stance is an orc with one trick." },
    },
    grim = {
      { "emote", "sinks into a new stance with a creak of old camp scars. \"Discipline keeps the demon blood quiet. Not rage.\"" },
      { "emote", "resets the feet in the red dust. \"Know your stance. Know your enemy. Know your end.\"" },
      { "say", "The Warsong have the fury, the Frostwolf the form. I study both." },
    },
    jovial = {
      { "emote", "wiggles through three poses, then picks the silliest, tusks wobbling. \"Stance! Stance! Which one is my favourite? The one with snacks!\"" },
      { "emote", "flexes in a series of absurd orcish poses. \"Look at me, I am a statue in the Valley of Honor! A very hungry statue!\"" },
      { "say", "Stand, stride, stomp! An orc picks the stance that suits the mood!" },
    },
    spiritual = {
      { "emote", "presses a fist to the heart before every change of stance. \"Ancestors, guide my feet.\"" },
      { "say", "The ancestors taught every stance, {pal}. I honor them by holding each one well." },
      { "emote", "bows briefly to the sky, then settles into the new stance." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "shifts the weight and settles into a measured, deliberate stance on the hooves. \"The warrior who is prepared is the warrior who is patient.\"" },
      { "emote", "breathes deeply and lets the whole body find its place. \"The braves of the tribes learn to stand before they learn to strike.\"" },
      { "say", "Discipline is the rope bridge of Thunder Bluff over the chasm of battle. Hold to it." },
    },
    boisterous = {
      { "emote", "rolls the shoulders and cracks every knuckle, horns gleaming. \"Stance! Position! Pose! Look at me! Do I look scary yet, Thunder Bluff?\"" },
      { "emote", "stomps from one posture to another like a dancer in a very large pair of hooves. \"Left foot! Right foot! Both feet, because I forgot which!\"" },
      { "say", "Battle, defense, rage, whichever! I will take all three before the kodo are fed!" },
    },
    mystic = {
      { "emote", "stands with eyes closed, shifting the weight as the tall grass sways in the breeze. \"A stance is a way of listening with the whole body.\"" },
      { "emote", "moves one hoof, and the whole posture changes like a cloud shifting shape. \"Water takes the shape of its cup. I take the shape of the moment.\"" },
      { "say", "Stillness and motion are two halves of one breath of the Earth Mother." },
    },
    cunning = {
      { "emote", "settles the shoulders and shifts the weight, the stance changing as smoothly as a deal being reworked. \"A good warrior has many stances, {pal}. The best is whichever the enemy did not prepare for.\"" },
      { "emote", "rolls the neck, rocks onto the hooves, and smiles slowly beneath the horns." },
      { "say", "Never fight the same way twice. A centaur who learns your habits has already won." },
    },
    grim = {
      { "emote", "rolls the shoulders and sets the hooves in a new stance, eyes steady. \"Stance. Hold it.\"" },
      { "emote", "shifts the weight and says nothing, a Bloodhoof axe resting at the hip." },
      { "say", "Discipline is what a brave of the Bloodhoof has left when courage runs out. Grimtotem never learned it." },
    },
    jovial = {
      { "emote", "rocks from hoof to hoof in a little wiggle before striking a very serious pose. \"Stance! Look at this stance, {pal}! Tell me that is not the best stance on the plains!\"" },
      { "emote", "shimmies the shoulders and lowers into a crouch, horns bobbing, grinning." },
      { "say", "Left hoof, right hoof, shake the horns! That is how a tauren starts a battle!" },
    },
    spiritual = {
      { "emote", "presses a palm to the earth before every change of stance. \"Earth Mother, steady my hooves.\"" },
      { "say", "The braves of Mulgore learn every stance under An'she's eye, {pal}." },
      { "emote", "bows the horns briefly, then settles into the new stance." },
    },
  },
  Scourge = {
    honorable = {
      { "say", "Discipline is what remained when everything else fell, even Lordaeron. The stance is the discipline made flesh." },
      { "emote", "shifts weight with the precision of a Lordaeron drillmaster. \"Feet, shoulders, blade. In that order, always.\"" },
      { "emote", "settles into a ready stance, the old training returning like muscle memory. \"Some things the grave cannot take.\"" },
    },
    boisterous = {
      { "emote", "switches stances with a flourish and a few creaks. \"BEHOLD! The stance of the DEAD! It is like the living one, but crunchier!\"" },
      { "say", "Stances! I have all of them! I even have a few the Scarlets have not invented yet!" },
      { "emote", "strikes a pose, and a vertebra pops loudly." },
    },
    mystic = {
      { "emote", "eases the dead body into another stillness, as water finds another shape. \"Every stance is a different silence. I choose which.\"" },
      { "say", "The body remembers what the mind has lost. The dead only listen." },
      { "emote", "sinks into position, and the air of the crypt thickens with the shape." },
    },
    cunning = {
      { "emote", "shifts the weight and the blade, adjusting like an Undercity merchant rearranging wares. \"A stance is a posture. Postures are just clever lies, as the Apothecaries prove.\"" },
      { "say", "Every stance fits a different bill. I choose the one that costs a dead man least." },
      { "emote", "rolls the neck and settles into a stance that reeks of grave dust." },
    },
    grim = {
      { "emote", "sets the feet and the old soldier's discipline returns. \"Lordaeron drilled me. Death did not undo it.\"" },
      { "say", "Ready. Always ready. The dead do not sleep." },
      { "emote", "slides into form as if from a Lordaeron drill yard, habit outliving the heartbeat." },
    },
    jovial = {
      { "emote", "strikes a dramatic pose, dead joints creaking. \"Stances! I know three! One of them is just standing, which the dead do well!\"" },
      { "say", "Look at my form! I trained in life, and it remains in death! Mostly in the knees!" },
      { "emote", "wobbles into a stance and clicks every bony vertebra." },
    },
    spiritual = {
      { "emote", "bows the head to the Shadow before every change of stance. \"Steady these old bones.\"" },
      { "say", "I stood in these stances as a soldier of Lordaeron, {pal}. The Shadow kept them in my bones." },
      { "emote", "settles into a new stance with a creak and a short prayer." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "takes a slow breath and settles the weight, the body ready for whatever the sky demands. \"A warrior of the Empyrean Blades is measured by the stance as much as by the strike.\"" },
      { "say", "Even Zephras Isle needs its anchors, {pal}. A stance is mine." },
      { "emote", "sweeps one foot back and lowers the weapon in a slow arc, feathers stirring in the breeze." },
    },
    boisterous = {
      { "emote", "strikes one ridiculous pose after another, grinning wider with each, feathers flapping. \"Stance! Stance! Behold the many glorious shapes of ME!\"" },
      { "say", "Battle, Defensive, Berserker! I have never met a stance I did not like, {pal}! Try them all!" },
      { "emote", "spins, drops into a deep lunge, and sprays dust and feathers in every direction." },
    },
    mystic = {
      { "emote", "settles into stillness, the body balanced like a feather on a fingertip. \"A stance is only a way of standing in the wind. Choose yours.\"" },
      { "say", "Stand like a rock, flow like a gale, burn like a fire, {pal}. Each belongs to its hour." },
      { "emote", "breathes, and the posture shifts as a cloud shifts, without a seam." },
    },
    cunning = {
      { "emote", "shifts the weight with an easy smile, rolling the blade in one hand. \"A stance is only an opinion about where the fight will be. Mine is usually right, like skysight.\"" },
      { "emote", "resets the shoulders, then the feet, then the grin. \"Three stances, three disguises. A shen'dorei chooses the one they will not expect.\"" },
      { "say", "Anyone can stand. The art is in standing where they will not look, like Zephras Isle." },
    },
    grim = {
      { "emote", "sinks into a stance, still as stone, the wind passing around. \"Discipline. It outlasts luck.\"" },
      { "emote", "exhales, and the stance settles, feathers flat. \"Ready, or dead. No third thing.\"" },
      { "say", "Battle, defense, fury. The Empyrean Blades are each when needed." },
    },
    jovial = {
      { "emote", "strikes a series of silly poses before settling into a stance, feathers swaying. \"Stances! Pose, pose, pose! I like the one with the flourish!\"" },
      { "emote", "plants the feet, wobbles like a gust-struck kite, regains balance, and grins. \"Steady! Very steady! Hardly wobbling at all!\"" },
      { "say", "Three stances, three moods! I have not yet decided which is my favorite, sky or soil!" },
    },
    spiritual = {
      { "emote", "lifts a hand to the breeze before every change of stance. \"Winds, steady my feet.\"" },
      { "say", "The Empyrean Blades learn every stance in the wind of Zephras Isle, {pal}. It teaches balance." },
      { "emote", "bows briefly to the sky, then settles into the new stance." },
    },
  },
}
RL.RACE_LINES.WARRIOR.aggro = {
  Troll = {
    honorable = {
      { "emote", "steps between the pack and %t and strikes the shield with a clang that echoes. \"Face a troll, beast! The weak are not your concern today.\"" },
      { "emote", "plants a boot and turns the foe's attention with one cold, level stare. \"It is a Darkspear you want. Come and take one, if you can.\"" },
      { "say", "A Darkspear shields comrades by drawing the blow to self. That is the oldest honor." },
    },
    boisterous = {
      { "emote", "hammers the shield with a fist, spinning to roar into the face of %t. \"HEY! UGLY! OVER HERE! The big troll is the one you WANT!\"", "ROAR" },
      { "emote", "waves both arms and jumps on the spot, tusks wide. \"No, no, not them! ME! I am funnier, tougher, and tastier!\"" },
      { "say", "Look at me, {pal}! I am the BIGGEST target! Try to miss!" },
    },
    mystic = {
      { "emote", "points a bone at %t and speaks a slow, quiet word. \"You will look at the troll now. The loa will make you forget why.\"" },
      { "emote", "raises a hand and every angry glare in the room swings toward the troll. \"I am the shadow you cannot ignore, {pal}.\"" },
      { "say", "The loa weave a thread from my heart to your anger. Follow it." },
    },
    cunning = {
      { "emote", "points a long finger at the foe and bellows, tusked and smiling. \"Over here, ugly. The fine one is on me.\"" },
      { "say", "Look at me. Forget my allies. A troll has tusks, and they are much more interesting.", "POINT" },
      { "emote", "strides toward %t, axe loose and tusks showing in a grin. \"You there. Forget the others. I have a better offer.\"" },
    },
    grim = {
      { "emote", "stamps forward and points the axe at the beast, tusks bared. \"Me. Look at me.\"" },
      { "say", "Not them. Me. The loa watch." },
      { "emote", "steps in front of %t and sneers over the tusks. \"Here. Come on.\"" },
    },
    jovial = {
      { "emote", "waves both arms at the beast, grinning. \"Over here, big fella! Look! A handsome troll! Much tastier than my allies!\"" },
      { "say", "Yoo-hoo! Not them, me! I am the fun troll!" },
      { "emote", "bows at %t and pats the chest. \"Pick on this troll instead! I regenerate!\"" },
    },
    spiritual = {
      { "emote", "bangs the shield and calls to the loa. \"Here! Leave the others alone, beast!\"" },
      { "say", "Nobody falls on my watch, {pal}. The loa and I have an arrangement." },
      { "emote", "points the axe at %t. \"Over here, {pal}! The loa want to see you face a troll!\"", "POINT" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "slams the weapon on the ground and points it at the foe. \"You want a target? I am here. Leave the Horde's weak alone.\"" },
      { "emote", "steps between %t and the group and meets the glare. \"Your quarrel is with this orc now, and I accept it.\"", "POINT" },
      { "say", "Look at me. I am the orc you will remember." },
    },
    boisterous = {
      { "emote", "slaps the foe on the nose with a bang. \"HEY! Ugly! Look at the orc, I am the loud one!\"", "ROAR" },
      { "emote", "bellows an insult at %t and wiggles the fingers. \"Come on! I am the best battle in the room! Look at these orc arms!\"" },
      { "say", "Your mother is a boar! Look at me and say it back!" },
    },
    mystic = {
      { "emote", "stares and a sudden pull draws the foe's eyes toward the orc. \"Not them. Me. You have always meant me.\"" },
      { "emote", "whispers at %t, and the whisper seems to come from the foe's own mind. \"Look here. The ancestors say the only one that matters is standing right here.\"" },
      { "say", "You would rather chase a shadow, but this orc is that shadow." },
    },
    cunning = {
      { "emote", "jabs a finger at %t and bellows to draw the glare. \"You there! Come, hit the orc. The Horde carries the loot.\"", "POINT" },
      { "emote", "steps into the open and spreads both arms, daring. \"I am the tastier target. Every orc says so.\"" },
      { "say", "Look at me. Forget my clan. I will make it worth your while." },
    },
    grim = {
      { "emote", "levels the axe at %t and growls. \"You want a battle? It is me. Lok'tar.\"", "POINT" },
      { "emote", "steps between the foe and the clan, jaw clenched. \"Eyes on me. Not them.\"" },
      { "say", "Come on. I have faced worse than you in the camps." },
    },
    jovial = {
      { "emote", "jabs a thick finger at %t and roars with delight. \"Over here, big fella! I am the funny orc! Hit me!\"", "POINT" },
      { "emote", "waves both arms and does a goofy orc jig. \"Over here, over here! I am the loud one, the big one, the one with the axe!\"" },
      { "say", "Come on, come on! Pick on the orc! I have more to offer!" },
    },
    spiritual = {
      { "emote", "bangs the shield and calls to the ancestors. \"Here! Leave the others alone, beast!\"" },
      { "say", "No one falls on my watch, {pal}. The ancestors would never forgive me." },
      { "emote", "points the axe at %t. \"Over here, {pal}! The ancestors want to see you face an orc!\"", "POINT" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "steps between %t and the others, striking the shield loudly with a hoof beside it. \"Here, brute! Face one who can answer!\"", "POINT" },
      { "emote", "plants a hoof and speaks in a strong, level voice. \"Turn your eyes to me. The fight is mine.\"" },
      { "say", "Leave the weak, and face a tauren who has stood against the centaur.", "ROAR" },
    },
    boisterous = {
      { "emote", "slams the weapon on the shield and bellows at %t, horns lowered. \"HEY! UGLY! OVER HERE! I AM MUCH MORE FUN TO HIT!\"", "ROAR" },
      { "emote", "waves both arms, jumping up and down, mane flailing. \"Look at me! Look at the mighty, tasty tauren! I am right here!\"" },
      { "say", "Oi! You there! Leave the squishy ones alone! Take it up with the horns!" },
    },
    mystic = {
      { "emote", "gazes at %t, calm and unblinking as a carved totem of the tribe, until the foe's eyes lock on. \"You see no one else. Only me. Only me.\"" },
      { "emote", "speaks a low word, and the enemy turns as if the ancestors called its name. \"The wind points here. Follow it.\"" },
      { "say", "I am the thread of the Earth Mother's web that you cannot stop pulling." },
    },
    cunning = {
      { "emote", "steps forward and flicks a taunting finger at %t, smiling slowly beneath the horns. \"Over here. Yes, me. I am the one you actually want.\"" },
      { "emote", "stamps a hoof and holds out an open hand, beckoning the enemy. \"Leave the soft ones. I have the better offer, {pal}.\"", "POINT" },
      { "say", "Look at me. Not them. I will make it worth your while, though not in a way you will enjoy. Ask the centaur." },
    },
    grim = {
      { "emote", "stamps a hoof once and fixes a stare on %t. \"Me. It is me you want.\"" },
      { "emote", "draws the enemy's gaze with a slow, deliberate step forward, hooves heavy. \"Look here.\"", "POINT" },
      { "say", "The others are not for you. Face the horns." },
    },
    jovial = {
      { "emote", "waggles both hands at %t and does a silly little dance on huge hooves. \"Over here! Look at me! I am much more interesting, and I have snacks!\"" },
      { "emote", "whistles and waves, then points proudly at the horns. \"Yoo-hoo! I am the loud one! Come and get me!\"" },
      { "say", "Excuse me! Excuse me! The nice healer is busy! Please talk to the large tauren instead!" },
    },
    spiritual = {
      { "emote", "bangs the shield and bellows. \"Here! Leave the others be, and face a child of the Earth Mother!\"" },
      { "say", "No one falls while I stand, {pal}. The Earth Mother would never forgive me." },
      { "emote", "points the weapon at %t. \"Over here, {pal}! The Earth Mother wants to see you face a tauren!\"", "POINT" },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "steps between %t and the others, tapping the shield. \"Your quarrel is with me. Face me.\"" },
      { "say", "Look to me. The weak are not your concern. I have already died for lesser reasons." },
      { "emote", "beats the sword against the shield with measured force. \"Here I stand. Come and try, if you dare kill the dead.\"" },
    },
    boisterous = {
      { "emote", "bops %t on the snout and hops back, grinning. \"OVER HERE! LOOK AT ME! I AM MUCH MORE DELICIOUS! Freshly dead!\"", "ROAR" },
      { "say", "YOU! Big ugly! You want a fight? I am dead and I am still better than you!" },
      { "emote", "waves both arms over the head and hops on the spot, a rib clacking. \"Look! Here! No! Over here! Yes! Me!\"" },
    },
    mystic = {
      { "emote", "draws the gaze of %t with a slow, cold stare. \"Look at me. See the end. It is not so far away.\"" },
      { "say", "You will forget them. They are only noise. I am the one you came to find, in the grave." },
      { "emote", "tilts the dead head, and the eyes of the enemy follow without will, as the Scourge's once did." },
    },
    cunning = {
      { "emote", "steps in front of the party and flicks %t a lazy, insulting wave. \"Over here. I am the delicious one, the dead one, the one with the bad habits.\"" },
      { "say", "Look at me, not them. A dead man is cheaper to damage." },
      { "emote", "whistles through a gap in the teeth and jerks a thumb at the hollow, heartless chest." },
    },
    grim = {
      { "emote", "steps between the party and %t, blade drawn. \"Me. Face me. I have already died.\"" },
      { "say", "Not them. Me. The dead have the least to lose." },
      { "emote", "stares down the enemy with unblinking dead eyes until it turns." },
    },
    jovial = {
      { "emote", "waves both arms at %t and wiggles bony fingers. \"Yoo-hoo! Over here! The tasty one is the corpse, I swear!\"" },
      { "say", "You there! Leave my friends alone, I am much more fun!", "POINT" },
      { "emote", "sticks out a grey, rotted tongue, which is worrying, and beckons." },
    },
    spiritual = {
      { "emote", "bangs the shield and calls out. \"Here! Leave the living alone and face the dead!\"" },
      { "say", "No one falls on my watch, {pal}. The Shadow keeps the dead busy enough." },
      { "emote", "points the blade at %t. \"Over here, {pal}! The Shadow wants to see you face a Forsaken!\"", "POINT" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "steps between the ally and %t, striking the shield, feathers rattling, and raising the chin. \"Look at me, not at them. I am the one you must get through.\"" },
      { "say", "Your quarrel is with me. Mine is with you, and not even a gale will move me aside." },
      { "emote", "slams the weapon against the shield with a ringing crack and holds the stare, steady as the wind." },
    },
    boisterous = {
      { "emote", "stomps toward %t and points both hands at the chest, feathers waving. \"OI! Over here! The big, loud, gorgeous one! That is ME!\"", "ROAR" },
      { "say", "Pick on someone your own size! Preferably me, because I am taller than I look and louder than a gale!" },
      { "emote", "whistles sharply, windmills both arms, and hops up and down to catch every enemy's attention." },
    },
    mystic = {
      { "emote", "turns a calm gaze toward %t, and the air around them seems to bend toward the warrior. \"You wish to strike someone. I am the someone. Look closely.\"" },
      { "say", "Attention is a wind, and I am its eye. Come closer." },
      { "emote", "raises one hand, and the enemy's stare is dragged across the field like a feather in a current of air." },
    },
    cunning = {
      { "emote", "steps in front of %t with a theatrical sneer, feathers fluttering. \"Over here, brute. I have so much more to offer than your last victim.\"" },
      { "emote", "beckons the foe with two lazy fingers. \"Hit me. I am much more insulting than your friend, and I have the wind at my back.\"" },
      { "say", "Taunt! You will find me irresistible, I promise. Ask the wind spirits, if you can find them." },
    },
    grim = {
      { "emote", "slams the weapon against the shield and faces %t, the wind at the back. \"Me. Not them.\"" },
      { "emote", "steps between the foe and the group. \"You want a target. Here is one that hits back.\"" },
      { "say", "Look at me. Not the others. Me. The sky is empty enough." },
    },
    jovial = {
      { "emote", "shouts at %t and waves both arms with a huge grin. \"Over here! Yes, you! Look at the pretty feathers!\"" },
      { "emote", "bounces forward and smacks the shield, laughing. \"Yoo-hoo, big fellow! Come say it to my face, I can see you from Zephras Isle!\"" },
      { "say", "Taunt! Pick me! Pick me! I am much more fun than a cloud!" },
    },
    spiritual = {
      { "emote", "bangs the shield and calls out. \"Here! Leave the others be!\"" },
      { "say", "No one falls while the wind is at my back, {pal}. I promised the spirits." },
      { "emote", "points the blade at %t. \"Over here, {pal}! The winds want to see you face a Skyborne!\"", "POINT" },
    },
  },
}
RL.RACE_LINES.WARRIOR.charge = {
  Troll = {
    honorable = {
      { "emote", "lowers the weapon and thunders toward %t with a measured, ringing war cry. \"For the Darkspear! Meet me, and meet your end!\"" },
      { "emote", "sets the jaw and bounds forward, never wavering. \"A Darkspear warrior does not hesitate. Neither does a troll's tusk.\"" },
      { "say", "The sea gave us courage and Sen'jin gave us a reason. Charge!", "ROAR" },
    },
    boisterous = {
      { "emote", "bellows and barrels toward %t, shoulders first, dust rising in a wave. \"CHAAAAARGE! DARKSPEAR! Out of my WAY, little one!\"", "ROAR" },
      { "emote", "launches into a stomping sprint, arms pumping, war beads clattering. \"Here comes a troll! Here comes a TROLL! HERE COMES THE DARKSPEAR!\"" },
      { "say", "Surprise, {pal}! A troll! At speed! A very bad idea for you!" },
    },
    mystic = {
      { "emote", "blurs forward in a rush of hot shadow, the eyes burning toward %t. \"The spirits push at my back. They are very impatient.\"" },
      { "emote", "tilts the head, then lunges across the field in a single bound. \"Closer than a heartbeat, {pal}. Farther than a dream.\"" },
      { "say", "Distance is only a thought the troll body can leave behind, say the loa." },
    },
    cunning = {
      { "emote", "bolts forward in a sly rush, axe low and tusks forward. \"Surprise! The best deals start with a good entrance.\"" },
      { "say", "Close the distance, then close the deal. A Darkspear never haggles from afar." },
      { "emote", "sprints at %t with a savage tusked grin. \"Pardon me. I am here for the bounty.\"" },
    },
    grim = {
      { "emote", "lunges forward in a silent rush, tusks leading. \"Down.\"" },
      { "say", "No warning. No mercy. The loa demand speed." },
      { "emote", "slams into %t at full troll speed. \"Fall.\"" },
    },
    jovial = {
      { "emote", "bounds forward like an excited raptor, laughing. \"Chaaarge! Out of my way, little ones! Troll coming through!\"", "ROAR" },
      { "say", "Wheee! This part is my favorite! Hold my rum!" },
      { "emote", "barrels into %t with arms spread. \"Surprise troll hug! With an axe!\"" },
    },
    spiritual = {
      { "emote", "shouts the name of Gonk and charges like a raptor. \"Swift and blessed!\"" },
      { "say", "Run with me, {pal}! The loa love a good charge!", "ROAR" },
      { "emote", "charges at %t with a whoop to the loa. \"Here I come, {pal}! Pray to your gods!\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lowers the shoulder and charges, a banner of dust behind. \"For the Horde! Not one step back!\"", "ROAR" },
      { "emote", "bears down on %t, weapon high. \"I come to you with honor, and I come fast!\"" },
      { "say", "A charge is a promise made with the whole body. An orc keeps it." },
    },
    boisterous = {
      { "emote", "bellows and thunders across the field like a runaway kodo. \"OUT OF THE WAY! ORC COMING THROUGH!\"", "ROAR" },
      { "emote", "plows into %t with a crash that echoes off the walls of Orgrimmar. \"I am here! Did you miss me?! I did not miss you!\"" },
      { "say", "CHAAAAARGE! Last grunt there is a gnome!" },
    },
    mystic = {
      { "emote", "runs and the dust seems to lift into the shape of a wolf at the heels. \"The wolf is in front, and I am only the shadow it casts.\"" },
      { "emote", "closes the distance in a heartbeat, gaze locked on %t. \"The space between us was never real, say the ancestors.\"" },
      { "say", "Fate runs fastest on the feet of the orcs who agree with it." },
    },
    cunning = {
      { "emote", "lowers a shoulder and bolts toward %t, already planning the angle. \"Never an honest rush. A Shattered Hand rush, with a trick tucked in.\"" },
      { "emote", "sprints in a zigzag, axe low. \"Fast, loud, and a step ahead of the Horde.\"" },
      { "say", "Charge! Do keep up. Every orc likes an audience." },
    },
    grim = {
      { "emote", "bolts for %t with a silent, heavy stride. \"No warning. No mercy. Lok'tar ogar.\"" },
      { "emote", "drives forward across the field like a Warsong avalanche. \"The Warsong charged into hell once. I charge into this.\"", "ROAR" },
      { "say", "Close the gap. End it. For the Horde." },
    },
    jovial = {
      { "emote", "takes off at %t with a roar and a jig, tusks flapping. \"LOK'TAR OGAR! Hah, hah, hah! Here I come!\"", "ROAR" },
      { "emote", "gallops across the field, arms pumping and laughing. \"Look out! Orc coming through! Brakes are optional!\"" },
      { "say", "Charge! Charge! Charge! Has anyone seen my brakes? Horde, duck!" },
    },
    spiritual = {
      { "emote", "roars the name of the ancestors and charges across the dust. \"Lok'tar ogar!\"" },
      { "say", "The spirits of the wind run with me, {pal}! Charge!", "ROAR" },
      { "emote", "charges at %t with a roar to the ancestors. \"Face me, {pal}, and pray to yours!\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "lowers the horns and thunders toward %t across the field. \"For the shu'halo! Stand and meet me!\"", "ROAR" },
      { "emote", "runs forward with the plains shuddering at each hoof-fall. \"I give you one chance to yield!\"" },
      { "say", "I charge not in hate but in duty to the Bloodhoof. Meet it well." },
    },
    boisterous = {
      { "emote", "drops the head and barrels toward %t like a runaway kodo. \"OUT OF THE WAY! KODO COMING THROUGH!\"", "ROAR" },
      { "emote", "kicks up a plume of dust and a laugh behind, hooves drumming. \"Look out, look out! This is going to hurt! Maybe me!\"" },
      { "say", "CHAAARGE! Why walk when you can stampede across the Barrens?" },
    },
    mystic = {
      { "emote", "closes the distance to %t in the blink of an eye, a blur like the shadow of a cloud over the plains. \"You looked away for a heartbeat. That was all I needed.\"" },
      { "emote", "treads the earth lightly, then thunderously as the stride grows. \"The ground trembles before the horns arrive.\"" },
    },
    cunning = {
      { "emote", "drops the horns and bolts for %t, a slow smile growing as the distance closes. \"Charge! Notice I did not announce it until now.\"" },
      { "emote", "thunders across the field, hooves drumming, before the enemy can finish a thought. \"The charge is the part they see. The planning is the part they do not, {pal}.\"" },
      { "say", "Straight lines are boring. A tauren only charges in a straight line to be underestimated." },
    },
    grim = {
      { "emote", "drops the horns and charges %t in a single heavy run. \"Charge.\"" },
      { "emote", "thunders across the field, hooves hammering grave-deep prints in the dirt. \"No mercy. No pause.\"" },
      { "say", "They are slow to see a tauren coming. I do not stop to explain." },
    },
    jovial = {
      { "emote", "thunders after %t, horns down, whooping with joy. \"Chaaarge! Hold still, I am coming for a hug!\"" },
      { "emote", "stampedes across the plain like a joyful avalanche, dust flying. \"Hoofbeats! Hoofbeats! Here comes the thunder!\"" },
      { "say", "Clear the road, clear the road! A tauren is coming, and nobody knows how to steer!" },
    },
    spiritual = {
      { "emote", "lowers the horns and charges like a kodo bull. \"For the Earth Mother!\"" },
      { "say", "Run with me, {pal}! An'she lights the way!", "ROAR" },
      { "emote", "charges at %t with a bellow to the Earth Mother. \"Face me, {pal}!\"" },
      { "say", "Every charge is a prayer, and the Earth Mother will catch you." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "levels the weapon at %t and breaks into a measured run. \"Face me, and know what the dead can do!\"" },
      { "say", "I do not ask for mercy, and I will give none. Forward, Forsaken!" },
      { "emote", "surges ahead, boots striking the stone. \"Hold nothing back. The dead have nothing left to save.\"" },
    },
    boisterous = {
      { "emote", "charges at %t, shedding loose parts as it goes. \"CHAAAARGE! I will sort the pieces out later!\"", "ROAR" },
      { "say", "HERE I COME! I AM FAST FOR A CORPSE!" },
      { "emote", "barrels forward like a falling tombstone. \"MAKE WAY!\"" },
    },
    mystic = {
      { "emote", "glides toward %t as if the grave-dust were quicker than it should be. \"It is already done. I am only arriving.\"" },
      { "say", "Between two heartbeats, I cross the field. I have no heartbeat, so I cross it fast." },
      { "emote", "rushes forward, the shadow of the dead following like a banner." },
    },
    cunning = {
      { "emote", "breaks from the line and races at %t, laughing softly. \"Before you can draw a coin, the dead are here.\"" },
      { "say", "Do not run. The dead are patient, and it only makes the distance interesting." },
      { "emote", "lowers a stitched shoulder and barrels in, bones clattering." },
    },
    grim = {
      { "emote", "launches at %t, grave-worn boots hammering the ground. \"Come. The dead do not slow.\"" },
      { "say", "No hesitation. No mercy. The Scarlets showed us none." },
      { "emote", "closes the distance in silence, no breath, steel gleaming." },
    },
    jovial = {
      { "emote", "races at %t with a whoop, arms flailing. \"Chaaarge! I may lose a leg, but I have lost worse in the plague, and will find it on the way back!\"" },
      { "say", "Out of the way! Coming through! Dead man running!" },
      { "emote", "skids to a stop in a cloud of grave dust, grinning." },
    },
    spiritual = {
      { "emote", "charges headlong with a grave cry to the Shadow. \"For the Dark Lady!\"" },
      { "say", "Run with me, {pal}! The dead are faster than you think!", "ROAR" },
      { "emote", "charges at %t with a rattling cry to the Shadow. \"Face me, {pal}!\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lowers the weapon and rushes %t in a single, unwavering line. \"For Zephras Isle! Defend yourself!\"", "ROAR" },
      { "say", "I give you the chance to yield. You have refused it. So be it, and let the wind judge us!" },
      { "emote", "surges across the field, silent and straight as a falling star, and strikes with a stern cry. \"The wind is with me!\"" },
    },
    boisterous = {
      { "emote", "roars and sprints at %t with both arms flailing and feathers streaming behind like a comet's tail. \"INCOMING! Move, or get pancaked! Whichever you prefer!\"", "ROAR" },
      { "say", "Out of my way, Alliance! This elf has a skycutter to catch and a very bad temper!" },
      { "emote", "launches from a rock into a flying charge, shouting into the wind at the top of the lungs." },
    },
    mystic = {
      { "emote", "steps once, and the world blurs as the warrior arrives before %t like a gale before its clouds. \"By the time you hear it, it has already happened.\"" },
      { "say", "Wind does not ask permission. Neither do I." },
      { "emote", "rushes forward in a swift, silent line, the feathers in the hair streaming behind like pale smoke." },
    },
    cunning = {
      { "emote", "darts at %t like a loosed arrow, a feather trailing behind. \"Surprise! Do not worry, it is a good one.\"" },
      { "emote", "launches forward, the wind a step behind. \"Charge! Never walk when you can arrive.\"" },
      { "say", "They watched the sky. I came by the earth. Rude of me." },
    },
    grim = {
      { "emote", "sprints at %t with the weapon low and steady, the wind howling. \"Charge. Hold nothing.\"" },
      { "emote", "drives forward, head down, the wind at the heels. \"Break them.\"" },
      { "say", "No hesitation. No mercy. The sky has none." },
    },
    jovial = {
      { "emote", "whoops and charges at %t with arms wide and a battle cry like a very excited goose. \"Charge! Charge! Charge! Wheeeee! Like a gale in a bottle!\"", "ROAR" },
      { "emote", "bounds forward in great leaps, feathers flying. \"Here I come, ready or not! Like a gale!\"" },
      { "say", "Charge! It is much better than a skycutter!" },
    },
    spiritual = {
      { "emote", "charges headlong with the wind at the back. \"Carry me, winds!\"" },
      { "say", "Ride the gale with me, {pal}! Charge!", "ROAR" },
      { "emote", "charges at %t on a rush of wind. \"Face me, {pal}, and the winds!\"" },
    },
  },
}
RL.RACE_LINES.WARRIOR.battleshout = {
  Troll = {
    honorable = {
      { "emote", "raises the weapon and calls out in a ringing voice, the group straightening at the sound. \"For the Darkspear! For the Horde! Stand ready!\"" },
      { "emote", "strikes the chest with a closed fist and nods to each comrade in turn. \"Sen'jin watches over you all. Fight as he would have wished.\"" },
      { "say", "Our Darkspear tribe was small and the sea was wide, and we still lived. Fight with that in your hearts." },
    },
    boisterous = {
      { "emote", "unleashes a roar that drives every tusk in the group a little higher. \"DARKSPEAR! Break their bones like dry sticks! FOR THE HORDE!\"", "ROAR" },
      { "emote", "jumps onto a rock, both fists in the air, a beaded crest swinging wildly. \"STRONGER! LOUDER! MEANER! Let the Alliance hear the Darkspear from the Barrens!\"" },
      { "say", "Who is ready? ALL of you! I can tell! I can smell it, {pal}!" },
    },
    mystic = {
      { "emote", "chants a low war song in the old tongue, and a faint red glow rises around the group. \"The old drums echo in this voice. They remember how to fight.\"" },
      { "emote", "raises both hands and the shadow of a great raptor passes over the group. \"Gonk watches the hunt, {pal}. He likes what he sees.\"" },
    },
    cunning = {
      { "emote", "raises a throwing axe and bellows a rallying cry, tusks gleaming. \"Fight hard, friends! The winners keep the loot, and a troll counts the loot!\"" },
      { "say", "Shout with me, and I will remember who joined. Bwonsamdi is not the only one keeping a list." },
      { "emote", "roars and the weapons of the group seem to hum like a Darkspear drum. \"Strike true. I hate paying for repairs.\"" },
    },
    grim = {
      { "emote", "roars once, low and hard, tusks flaring. \"For the Darkspear.\"" },
      { "say", "Stand. Fight. The loa watch the wavering." },
      { "emote", "slams the axe on a shield like a war drum." },
    },
    jovial = {
      { "emote", "roars and the axe flashes in the light. \"For the Darkspear! And for second helpings at supper!\"" },
      { "say", "Charge! Smash! Eat dinner, troll style! In that order!" },
      { "emote", "pounds on the chest like a drum by the fire. \"Let us show them what troll drums can do!\"" },
    },
    spiritual = {
      { "emote", "roars a war hymn of the Darkspear, and every arm grows stronger. \"For the loa!\"" },
      { "say", "Shadow hunters and berserkers, all of you! The loa bless your arms today!", "ROAR" },
      { "emote", "beats the shield like a shrine drum. \"Strong arms, blessed arms!\"" },
      { "say", "A war cry is only a prayer to the loa spoken at full speed." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "raises a weapon and shouts the old words across the field. \"Warriors of the Horde, rise! The banner is lifted, and the hour is ours!\"" },
      { "emote", "stands tall and the voice rings across the group. \"Lok'tar ogar! Strike for those behind you!\"", "ROAR" },
      { "say", "Our fathers shouted so on Draenor, and our sons will hear it. Hold fast, {pal}." },
    },
    boisterous = {
      { "emote", "roars with arms thrown wide, the veins in the neck bulging. \"WARRIORS OF THE HORDE! HIT HARDER! THAT IS THE WHOLE PLAN!\"", "ROAR" },
      { "emote", "beats a fist against the chest plate until the plate dents. \"LOK'TAR OGAR! Who is with me? WHO IS WITH ME?!\"" },
      { "say", "Louder than the Warsong! Louder than a war drum! Louder than an orc mother-in-law!" },
    },
    mystic = {
      { "emote", "calls a single word and the clan seems to stand a hand taller. \"Strength is a memory. I am only reminding you of it.\"" },
      { "emote", "shouts, and for a moment the ancestors answer in the same breath. \"Hear them? They are shouting with us.\"" },
      { "say", "Before the demon blood there was only the orc and the cry. I give you the cry." },
    },
    cunning = {
      { "emote", "raises the axe and bellows, quietly signalling the flanks. \"Stronger arms, steadier hands. Now do as told, and I will take the credit, clan or no clan.\"" },
      { "emote", "thumps the chest and flashes a thin grin. \"Battle Shout, free to all. The best deals are the ones the Horde never notices.\"" },
      { "say", "For the Horde! And for the orc who yelled it first. Me." },
    },
    grim = {
      { "emote", "roars with the axe high and the jaw clenched. \"Hold the line. The Horde does not retreat.\"" },
      { "emote", "slaps the axe on the shield, a single grim note. \"For the Horde. For our dead of Draenor.\"" },
      { "say", "Warsong, Frostwolf, Blackrock. One Horde. Strike." },
    },
    jovial = {
      { "emote", "roars at the sky and swings the axe like a banner. \"For the Horde! And for roast boar!\"" },
      { "emote", "grins and thumps the chest like a war drum. \"Louder! Louder! My ancestors cannot hear you!\"" },
      { "say", "Axes up, tusks out, lungs open! Lok'tar ogar!" },
    },
    spiritual = {
      { "emote", "roars a war cry of the old clans, and every arm grows stronger. \"For the ancestors!\"" },
      { "say", "The ancestors fight with us today! Feel their strength in your arms!", "ROAR" },
      { "emote", "beats a fist on the chest like a war drum. \"Strong arms, blessed arms!\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "raises a fist and calls to the party in a deep, ringing voice. \"For the tribes and for the Earth Mother! We stand together!\"", "ROAR" },
      { "emote", "strikes the chest once with the flat of the hand, solemnly. \"Courage, {pal}. The Bloodhoof have never fled, and neither shall we.\"" },
      { "say", "Let none say the Horde's brave hearts were few, nor the herd's spirit frail." },
    },
    boisterous = {
      { "emote", "bellows so loudly that birds scatter from the mesa. \"FOR MULGORE! FOR THUNDER BLUFF! FOR WHATEVER IS FOR SUPPER!\"", "ROAR" },
      { "emote", "pounds a hoof on the ground in rhythm with the words. \"Hit them! Hit them hard! Hit them until the Hunt is satisfied!\"" },
      { "say", "Rally, braves! The plains are ours, the sky is ours, and the snacks are on me!", "CHEER" },
    },
    mystic = {
      { "emote", "calls out a single deep note, and the very earth seems to hum. \"Awake, spirits of the braves. The ancestors are watching the fight.\"" },
      { "emote", "raises the chin, and the wind answers in the old tongue. \"Rise, and let the echoes of Mulgore rise with you.\"" },
      { "say", "Ancestors, watch. Your children are about to sing." },
    },
    cunning = {
      { "emote", "roars a rallying call and everyone straightens, strength surging, as a sly smile crosses the muzzle. \"Battle Shout. A little encouragement, and everyone hits harder. It costs me nothing, {pal}.\"" },
      { "emote", "thumps a chest twice like a kodo drum to drum up the courage of the group." },
      { "say", "Courage is cheap to give away and expensive for the enemy to meet. Take some, {pal}." },
    },
    grim = {
      { "emote", "bellows a battle shout that rolls out over the whole group like a tribal war drum. \"Battle Shout. Stand. Strike. Do not stop.\"", "ROAR" },
      { "emote", "lifts a fist, a low drum-like roar echoing off the mesas." },
      { "say", "For the dead, for the living, for the plains. The ancestors are watching. Fight." },
    },
    jovial = {
      { "emote", "bellows a rallying roar and thumps both fists on the chest. \"Battle Shout! Everyone up! Everyone loud! Let the Earth Mother hear us laugh!\"", "CHEER" },
      { "emote", "leaps in the air with a joyful roar and lands with a hoof-thump that shakes everyone's knees." },
      { "say", "Come on, friends! We are the loudest, happiest war party on the plains!", "CHEER" },
    },
    spiritual = {
      { "emote", "bellows a war song of the shu'halo, and every arm grows stronger. \"For the Earth Mother!\"" },
      { "say", "The Earth Mother lends us strength today! Feel it in your arms!", "ROAR" },
      { "emote", "stamps a hoof and beats the chest like a kodo drum." },
    },
  },
  Scourge = {
    honorable = {
      { "say", "Stand firm, comrades! We did not come back from death to fall at this hour!", "ROAR" },
      { "emote", "lifts a fist, and the war cry rolls through the ranks. \"Forsaken! Hold the line and be proud!\"" },
      { "emote", "stands at the front of the ranks, a Lordaeron soldier once more. \"Fight with honor, and I will fight beside you!\"" },
    },
    boisterous = {
      { "say", "GET UP, YOU MAGNIFICENT CORPSES! TODAY WE FIGHT!", "ROAR" },
      { "emote", "pounds a rusty shield with a rusty sword, shouting. \"LOUDER! LOUDER! I CANNOT HEAR YOU OVER MY OWN ROTTING!\"" },
      { "emote", "throws back the head and howls like a banshee's herald. \"WE ARE THE DEAD AND WE ARE ANGRY!\"" },
    },
    mystic = {
      { "emote", "raises the weapon, and the shouting seems to echo from many throats. \"The ghosts of Lordaeron rise with us. Do you hear them?\"" },
      { "say", "Come, spirits of the grave, lend the arm what the arm lacks." },
      { "emote", "murmurs a rally in a voice that is two voices, living and dead." },
    },
    cunning = {
      { "emote", "raises the weapon and rallies the line with a sly, hoarse cry. \"Remember: win, and we all share the loot. Lose, and I share nothing, being dead.\"" },
      { "say", "Stand firm! The Undercity does not pay deserters!" },
      { "emote", "thumps the breastplate, lacking a heart to pound." },
    },
    grim = {
      { "emote", "lifts the weapon and lets the cry roll over the line. \"Hold. We have been dead before.\"" },
      { "say", "For the Forsaken. For nobody else." },
      { "emote", "strikes the shield once with a bony fist and says nothing." },
    },
    jovial = {
      { "emote", "lifts the weapon and roars, a rib rattling free. \"Come on, friends! They cannot kill us any deader!\"" },
      { "say", "Rally, rally! I have been through death already, so the rest is a party!", "ROAR" },
      { "emote", "pounds a bony fist on the chest, which sounds like knocking on a door." },
    },
    spiritual = {
      { "emote", "roars a battle hymn of the Forsaken, and every arm grows stronger. \"For the Shadow, and the Dark Lady!\"" },
      { "say", "The Shadow lends strength to the faithful! Feel it, all of you!", "ROAR" },
      { "emote", "beats a bony fist on a dented breastplate. \"Strong arms! Blessed arms!\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "raises the weapon high and sounds a bright, ringing call that stiffens every spine. \"Stand tall, Skyborne and Horde! Today we hold!\"" },
      { "say", "Courage is not the absence of fear, {pal}, but the sound we make when we meet it together." },
      { "emote", "strikes a fist against the breastplate and the whole company straightens as one, feathers lifting in the wind." },
    },
    boisterous = {
      { "emote", "bellows a rallying roar that whips the feathers of the whole company straight back. \"FOR ZEPHRAS ISLE! FOR THE HORDE! FOR WHOEVER IS BUYING THE DRINKS!\"", "ROAR" },
      { "say", "Hit them hard, hit them LOUD, and let the wind carry what is left! Lead on, {pal}!" },
      { "emote", "beats a fist on the shield with a thundering clang and screams at the sky." },
    },
    mystic = {
      { "emote", "lifts the voice in a clear, strange note and the air itself seems to answer with a hum. \"The old winds sang before us. We only join the chorus.\"" },
      { "emote", "raises one hand, and a faint breeze rises round the company as the shout fades." },
    },
    cunning = {
      { "emote", "raises a fist, and the cry cracks over the group like a whip of wind. \"Battle Shout! Hit harder, and if anyone asks, it was your idea.\"" },
      { "emote", "turns on a heel, voice booming across the sky. \"Raise your blades! The Empyrean Blades say clever first, loud second, but loud still counts.\"" },
      { "say", "Power to the party! I will take a small commission, paid in feathers." },
    },
    grim = {
      { "emote", "slams a fist against the chest, the shout hard as iron in the wind. \"Battle Shout! Stand. Strike. Stay alive.\"" },
      { "emote", "plants the feet and lets the roar fill the air. \"Fight for the ones who cannot. Now.\"" },
      { "say", "Arms up. This is what the Skyborne came for." },
    },
    jovial = {
      { "emote", "leaps and punches the sky with a happy bellow. \"Battle Shout! Everyone hits harder! Is that not marvelous?\"", "CHEER" },
      { "emote", "thumps both fists on the chest, grinning at the allies, feathers fluttering. \"You are all doing wonderfully! Do it louder!\"" },
      { "say", "Charge, strike, laugh, repeat! That is the Skyborne way, wind at the back!" },
    },
    spiritual = {
      { "emote", "sings out a war cry of the Empyrean Blades, and every arm grows stronger. \"For the winds!\"" },
      { "say", "The winds lend us strength today! Feel them in your arms!", "ROAR" },
      { "emote", "lifts the blade to the sky as a strong gust sweeps over the line." },
      { "say", "Listen, {pal}. Every war cry is a prayer, and every prayer is a kind of wind." },
    },
  },
}
RL.RACE_LINES.WARRIOR.demoshout = {
  Troll = {
    honorable = {
      { "emote", "faces the enemy with open arms and bellows a deep, slow challenge. \"Your will is already broken, Alliance. A Darkspear need only say it aloud.\"" },
      { "emote", "plants the axe in the ground and speaks one cold word across the field. \"Despair is an old friend of those who stand against the Darkspear.\"" },
      { "say", "The Darkspear do not mock a beaten foe. But we do remind them of it." },
    },
    boisterous = {
      { "emote", "roars at the enemy so hard their weapons wilt visibly. \"HA! Look at that! They are SHAKING! Did anyone tell them the trolls are only just beginning?\"", "ROAR" },
      { "emote", "wiggles both big toes and bellows a raspberry at the foe. \"Weak! Weak! WEAK! The sea witch's murlocs hit harder than this!\"" },
      { "say", "Your mothers would be so ashamed, Alliance! Hide behind your shields, {pal}!" },
    },
    mystic = {
      { "emote", "breathes out a low growl, and the foe's courage seems to drain into the dust. \"I gave your name to Bwonsamdi. He seemed very interested.\"" },
      { "emote", "draws a thumbnail across a tusk, the sound alone enough to make the weak shiver. \"The bones are not on your side today, {pal}. They never were.\"" },
      { "say", "Fear is only a loa that has come to collect." },
    },
    cunning = {
      { "emote", "sneers and roars a shout that shrinks the foe, tusks bared. \"Your blows are as weak as a sea witch's smile!\"" },
      { "say", "Small. Tired. Afraid. That is how a Darkspear likes his enemies." },
      { "emote", "laughs as the foes seem to wilt under a hex of a roar. \"Look at their faces. Priceless.\"" },
    },
    grim = {
      { "emote", "roars, the sound heavy with contempt, tusks gleaming. \"You are nothing.\"" },
      { "say", "Weak. All of you. Hakkar would be ashamed." },
      { "emote", "spits at the enemy line and flashes a tusk." },
    },
    jovial = {
      { "emote", "roars, laughs, and points at the foes with a long troll arm. \"You look scared! Are you scared? You should be!\"" },
      { "say", "Is that all you have? Even a baby raptor hits harder!" },
      { "emote", "makes a face at the enemy and wiggles the tusks. \"Boo!\"" },
    },
    spiritual = {
      { "emote", "roars at the enemy with the full fury of the Darkspear. \"The loa turn their faces from you!\"" },
      { "say", "Hear that, weaklings? Not one loa will help you now!", "ROAR" },
      { "emote", "bellows a curse in Zandali, then a quick blessing on the friends behind." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "levels a weapon at the foe and roars a single word of contempt. \"Your courage is smaller than your banner, and a Horde grunt has seen better banners on a latrine.\"" },
      { "emote", "stares the enemy down, jaw set and tusks forward. \"Weak hearts break against the Horde. Let yours crack.\"" },
      { "say", "I do not mock for pleasure. I mock to remind you what you are about to lose to the clans." },
    },
    boisterous = {
      { "emote", "bellows a string of insults in {tongue} until the foe wilts. \"Your mother was a gnome and your father smelled like a week-old boar!\"" },
      { "emote", "mimics the foe's stance with an exaggerated limp. \"Is that how you hold a sword? A Durotar scorpid holds a sword better, and it has claws!\"" },
      { "say", "You are so weak the grunts of Orgrimmar have offered to carry your weapons!" },
    },
    mystic = {
      { "emote", "speaks a low word and the foe's courage seems to leak out through the boots. \"Your fear is the oldest thing in you, and the ancestors say it is waking.\"" },
      { "emote", "stares into the enemy's eyes and does not blink. \"The ancestors have already counted your days. They said it did not take long.\"" },
      { "say", "Doubt is a seed. An orc has only watered it." },
    },
    cunning = {
      { "emote", "steps toward the foe with a mocking bow and a booming, cutting laugh. \"Your armour is stolen. Your courage is borrowed. Your plan is worse than a grunt's.\"" },
      { "emote", "leans in and bellows a catalogue of every flaw. \"Every scar you own was earned running from the Horde.\"" },
      { "say", "Tremble. Doubt. The Warchief's orcs are watching." },
    },
    grim = {
      { "emote", "roars at the enemy, voice cold as Frostwolf iron. \"You will not leave this field.\"" },
      { "emote", "stands with the axe lowered and lets a low growl drain the foe's courage. \"Fear the Horde. You were already afraid.\"" },
      { "say", "Hear that? That is the sound of your regiment losing to orcs." },
    },
    jovial = {
      { "emote", "booms a belly laugh at the foe and points a thick finger. \"Look at their faces! Drooping like old boar jowls!\"" },
      { "emote", "roars out a rude Horde drinking song and wags a finger. \"Your boots are too big! Your sword is too tiny! Go home, cub!\"" },
      { "say", "Ha! Alliance cowards! Does your mother know you are out of Stormwind? Lok'tar!" },
    },
    spiritual = {
      { "emote", "roars at the enemy, a sound like the earth breaking. \"The spirits turn from you!\"" },
      { "say", "Hear that, cowards? Not one ancestor will stand with you!", "ROAR" },
      { "emote", "bellows at the foes until their arms sag, then bows briefly to the sky." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "fixes the enemy with a hard stare and speaks in a voice like grinding stone. \"Your courage withers. Remember what you have done to the plains.\"" },
      { "emote", "takes a single heavy step forward, hooves ringing on the ground. \"A cruel heart is a hollow one, like the Grimtotem's. Yours rattles.\"" },
      { "say", "You raised a hand against the Earth Mother's children. Know shame." },
    },
    boisterous = {
      { "emote", "bellows right into the enemy's face, horns lowered, spit flying. \"HA! You are tiny! You are a pebble! You are a sad little pebble!\"" },
      { "emote", "flexes both arms and growls in a rumbling bass. \"Is that all the strength you brought? A Bloodhoof calf hits harder!\"" },
      { "say", "Look at you, shaking like a plainstrider! Hold on, I have more insults!", "ROAR" },
    },
    mystic = {
      { "emote", "speaks in a low, almost gentle voice that makes the enemy's hands shake. \"The winds of the plains have forgotten your courage. I saw where it went.\"" },
      { "emote", "lets a shadow pass across the face as a cloud crosses the plains. \"You carry so much fear already, and An'she sees it. I only open the lid.\"" },
      { "say", "Every bully is a frightened thing in a loud coat. The Earth Mother sees the coat." },
    },
    cunning = {
      { "emote", "roars a withering call and the enemy shrinks, as the muzzle curls in a mean smile. \"Demoralizing Shout. Nobody fights well when they are wondering if they should be here, {pal}.\"" },
      { "emote", "bellows across the line, then adds a single sly wink between the horns." },
      { "say", "The best blow is the one the enemy never lands. Make them doubt, and they swing like quilboar piglets." },
    },
    grim = {
      { "emote", "lets out a harsh bellow and the enemy line shudders before the horns. \"Demoralizing Shout. They know they will lose. I only reminded them.\"" },
      { "emote", "stares across the field as the foe falters, hooves planted like stones." },
      { "say", "Fear hits harder than iron. The centaur learned it. Let them feel it again." },
    },
    jovial = {
      { "emote", "bellows a ridiculous, wobbly roar, horns waggling, that makes the enemy droop like wilted flowers. \"Demoralizing Shout! Boo! Your boots are ugly and your mothers are disappointed!\"" },
      { "emote", "lets out a long, mournful bellow like a lost kodo calf, and grins." },
      { "say", "Hear that, Alliance? That is the sound of all your plans going wrong! The plains are laughing!" },
    },
    spiritual = {
      { "emote", "bellows at the enemy like a thundering herd. \"The Earth Mother turns from you!\"" },
      { "say", "Hear that? The Earth Mother does not bless the wicked!", "ROAR" },
      { "emote", "roars until the foes' arms sag, then bows the horns briefly to the sky." },
    },
  },
  Scourge = {
    honorable = {
      { "say", "Your will is already weaker than ours, and our hearts do not even beat. Falter." },
      { "emote", "levels the blade at the foe and speaks a flat, cold judgment. \"You have done nothing worthy of this fight. Go.\"" },
      { "emote", "stares down the foe, steady and unimpressed. \"Is this all the Alliance sent? The Scourge sent more, and we beat them.\"" },
    },
    boisterous = {
      { "say", "HA! LOOK AT YOU! I HAVE SEEN BETTER ARMIES IN A CRYPT!", "ROAR" },
      { "emote", "mocks the enemy with a rattling laugh, bones clapping. \"YOU HIT LIKE A DEAD THING! AND I SHOULD KNOW!\"" },
      { "emote", "points at the foe and shakes with silent, hollow laughter. \"Look at those arms! Skeleton hands do better work!\"" },
    },
    mystic = {
      { "emote", "whispers the foe's fears back to them, lazily. \"You are afraid because you know how this ends. I have seen the end already.\"" },
      { "say", "Your strength is a candle at the mouth of a crypt. Watch it gutter." },
      { "emote", "breathes a gray chill over the enemy, who shrinks a little." },
    },
    cunning = {
      { "emote", "cups a hand to the jaw and leans toward the enemy. \"I have met the Scarlet Crusade. Better armor, but they always end up in the same ground.\"" },
      { "say", "Is that a sword? How charming. The Scarlet Crusade had one just like it. Bring it closer so I can admire the rust." },
      { "emote", "sneers with a rotted lip and points at the enemy's weapon, then shakes the head slowly." },
    },
    grim = {
      { "emote", "stares down the enemy line with hollow eye sockets. \"You will die. We already did. We know the way.\"" },
      { "say", "Your fear is honest. The dead respect it. Keep it." },
      { "emote", "lowers a grave-cold voice, and the enemy flinches." },
    },
    jovial = {
      { "emote", "points and laughs at the enemy, rattling. \"Is that all you have? My grandmother hits harder, and she is in a crypt!\"" },
      { "say", "You look terrified! I would offer you a blanket, but the Undercity ones are mostly mold!" },
      { "emote", "makes a silly face at the enemy and wiggles a rotted ear, which promptly drops off." },
    },
    spiritual = {
      { "emote", "roars at the enemy with a voice like a crypt door. \"The Shadow sees your fear!\"" },
      { "say", "Hear that? The Shadow does not bless the Alliance!", "ROAR" },
      { "emote", "rattles a roar at the foes until their arms sag, then bows the head to the dark." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "levels a cold, steady stare at the foe and calls out in a voice as hard as a Skywall gale. \"Your strength is borrowed, and so is your courage. Both are already gone.\"" },
      { "say", "You fight for ley lines and stolen power. We fight for a debt we owe. Judge which is stronger." },
      { "emote", "lowers the weapon, points it at the foe, and calls out one slow word on the wind." },
    },
    boisterous = {
      { "emote", "cups the mouth and bellows at the foe in a voice that cracks the very rock. \"Is THAT all you have? My grandmother's skycutter hits harder than you!\"" },
      { "say", "Your weapons are rusty, your armor is dented, and your feathers are on backward! Shout it with me!", "ROAR" },
      { "emote", "mocks a feeble swing with a limp wrist, then bursts out laughing like a storm breaking." },
    },
    mystic = {
      { "emote", "lowers the voice to a hushed, carrying whisper that curls round the foe like cold air. \"The wind has told me how this ends. You will not enjoy it.\"" },
      { "say", "Do you hear that? That is the sound of courage leaking out like air from a torn sail." },
      { "emote", "tilts the head and watches the foe with pitying eyes, as though already mourning, a breeze stirring the feathers." },
    },
    cunning = {
      { "emote", "cups a hand to the mouth and loudly stage-whispers at the foes, a feather in the air. \"You are rather smaller than I was told. Disappointing.\"" },
      { "emote", "sneers across the field as the enemies' spirits sag. \"Your plan was bad, your armor worse, and word of both has spread on the wind.\"" },
      { "say", "Demoralizing Shout. I have read your reports. The wind carries them, and they are very sad." },
    },
    grim = {
      { "emote", "levels a cold stare across the enemy ranks, the wind howling behind. \"You will not win. You already know it.\"" },
      { "emote", "speaks flat and heavy, the sound thudding like a stone. \"Look at the sky. It does not fear you.\"" },
      { "say", "Weak. Slow. Doomed. The wind spirits would laugh, if they were here." },
    },
    jovial = {
      { "emote", "bellows in mock sorrow and waggles a finger at the foes. \"Oh dear! Oh dear! Is that really all you brought? Even a Zephras Isle sparrow has more bite!\"" },
      { "emote", "clutches the chest, pretending to weep for them. \"Poor things! Tiny blades! Tiny hearts! Off with you and rethink, or I will tell Valanaar!\"" },
      { "say", "I have seen braver feathers on a molting gull in the sky!" },
    },
    spiritual = {
      { "emote", "shouts at the enemy, and a cold wind follows the words. \"The winds turn from you!\"" },
      { "say", "Hear that? The winds do not carry the Alliance!", "ROAR" },
      { "emote", "shouts until the foes' arms sag, then bows briefly to the breeze." },
    },
  },
}
RL.RACE_LINES.WARRIOR.intimidating = {
  Troll = {
    honorable = {
      { "emote", "draws up to full height and bares the tusks, silent and enormous. \"Run, if you wish. The Darkspear do not chase the broken.\"" },
      { "emote", "lets out a bellow so deep the ground trembles, and the enemies scatter. \"Remember this sound. It is the sound of the Darkspear, who lost the Echo Isles and kept their tusks.\"" },
      { "say", "Fear is no dishonor. Facing a troll is a very reasonable reason for it." },
    },
    boisterous = {
      { "emote", "roars with both arms outstretched, tusks gleaming, and the enemy runs screaming. \"RUN! RUN! I LOVE it when they RUN!\"", "ROAR" },
      { "emote", "stomps once, hard, and the enemy bolts for the hills. \"Hah! Did you see that? A troll hardly TRIES!\"" },
      { "say", "Scared of a troll? You ought to be, {pal}! We are the scariest thing in the jungle!" },
    },
    mystic = {
      { "emote", "stares into the foe until the eyes seem to burn with an old green fire. \"Bwonsamdi is standing behind you. Do not turn around.\"" },
      { "emote", "lets out a low hiss like a serpent in the reeds, and the foe stumbles backward. \"Shadra's whisper is in your ear, {pal}. She is not kind.\"" },
      { "say", "What you fear stands just behind your shoulder. Bwonsamdi has always been there." },
    },
    cunning = {
      { "emote", "lets out a roar that sends the nearest foes scurrying. \"Run along. I will collect your things after, and the loa will not mind.\"" },
      { "say", "Fear is a currency too. And a troll is very rich." },
      { "emote", "shows every tusk in a smile and the enemies back away." },
    },
    grim = {
      { "emote", "roars with the voice of a dying Darkspear drum. \"Run.\"" },
      { "say", "The loa hear fear. So do I." },
      { "emote", "stares them down over the tusks until they flee." },
    },
    jovial = {
      { "emote", "roars with tusks wide and laughs as the foes scatter. \"Boo! Run, little ones! The big scary troll is coming!\"" },
      { "say", "Ha! Look at them go! Like murlocs from the tide, back on the Echo Isles!" },
      { "emote", "flexes both arms and stomps once, tusks gleaming. \"Is the scary face working? Tell me it is working!\"" },
    },
    spiritual = {
      { "emote", "lets out a roar that shakes the leaves of the jungle. \"Run! The loa ride with me!\"" },
      { "say", "Flee, all of you! Bwonsamdi is behind me, and he is hungry!", "ROAR" },
      { "emote", "bellows like an angry loa, tusks bared, and the enemies scatter." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lifts the head and lets out a roar the foes can feel in their chests. \"Run, if you wish. The Horde will remember your back.\"" },
      { "emote", "steps forward and the enemy steps back from the tusks. \"Cowards flee, and an orc does not fault them for knowing it.\"" },
      { "say", "An orc came for a battle, not a chase. Let them run." },
    },
    boisterous = {
      { "emote", "inflates the orc chest and releases a roar that scatters the nearest chickens and two gnomes. \"BOO! Run, you cowards! RUN!\"", "ROAR" },
      { "emote", "bares the tusks and jumps forward with a thud. \"HA! Look at them go! The Horde chases!\"" },
      { "say", "Scream! Flee! An orc loves a chase! Wait, an orc loves it more when you stay." },
    },
    mystic = {
      { "emote", "releases a low cry that echoes as if from the walls of a long-dead valley on Draenor. \"The ancestors wail with me. Few foes can bear the sound.\"" },
      { "emote", "stares down the enemy and something behind the eyes seems to growl. \"Run now. The dead wolves are hungry.\"" },
      { "say", "Fear is a door. The orcs have only held it open." },
    },
    cunning = {
      { "emote", "lets out a sudden orcish roar that sends enemies skittering. \"Run. It will only take five seconds. Longer, if you are clever.\"" },
      { "emote", "bares the tusks in a smile that is all threat. \"I would stay, but you look like you have somewhere else to be.\"" },
      { "say", "Terror is cheaper than steel, and an orc has plenty of both." },
    },
    grim = {
      { "emote", "roars with full lungs and a face of stone. \"Flee. Or die where you stand. Lok'tar ogar.\"" },
      { "emote", "stamps once and the foes scatter. \"Fear was the demon blood's gift. Today the Horde uses it.\"", "ROAR" },
      { "say", "Run, whelps. Run, before the Warsong changes my mind." },
    },
    jovial = {
      { "emote", "screws a tusky face into the scariest grimace and roars. \"BOO! Ha! Look at them run! Hah, hah, hah!\"" },
      { "emote", "flexes and lets out a bellow like Durotar thunder. \"Run, run, run! I will wave to you as you go!\"" },
      { "say", "They fled! They fled! Shall we chase them? Eh, the boar is nearly roasted." },
    },
    spiritual = {
      { "emote", "lets out a roar that shakes the dust from the rocks. \"Run! The ancestors are with me!\"" },
      { "say", "Flee, all of you! The spirits of the clans are angry!", "ROAR" },
      { "emote", "roars like the earth splitting open, and the enemies scatter." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "draws up to full height, horns high, and roars with the weight of the whole tribe behind it. \"Run, and live! I will not chase the fleeing.\"", "ROAR" },
      { "emote", "stamps a hoof, and the ground trembles in warning. \"This is the voice of Mulgore! Leave, while the Mother is merciful!\"" },
      { "say", "I do not wish to spill your blood on the Earth Mother's grass. But I will not stand aside." },
    },
    boisterous = {
      { "emote", "roars so loudly the nearest foes drop their weapons and bolt. \"BOO! Ha ha! Did you see them run? Like harpies from a kodo drum!\"" },
      { "emote", "stomps three times, each louder than the last. \"I AM THE BIGGEST THING YOU WILL SEE TODAY! RUN!\"" },
      { "say", "Scatter! Scatter, little ones! I am hungry for a good chase across the Barrens!", "ROAR" },
    },
    mystic = {
      { "emote", "closes the eyes, and a deep, hollow bellow rolls from the chest like thunder over a distant mesa. \"Hear the storm that waits in every tauren. Flee before it breaks.\"" },
      { "emote", "whispers a word from the old tongue, and the air goes cold. \"The ancestors stand behind me. Count them, and flee.\"" },
      { "say", "Even a still lake in Mulgore holds a storm. You have woken mine." },
    },
    cunning = {
      { "emote", "draws up to full height, horns glinting, and lets out a terrifying roar that sends the foe scattering. \"Intimidating Shout. Notice how they run before I ask them anything, {pal}.\"" },
      { "emote", "smiles slowly as the enemy bolts, then lifts a hoof and holds up one finger as if to say wait for it." },
      { "say", "Fear is a currency, and a tauren never runs low. Spend it on the right people." },
    },
    grim = {
      { "emote", "rises to full height, horns black against the sun, and lets out a roar that tears the courage from the foe. \"Intimidating Shout. Run.\"", "ROAR" },
      { "emote", "stands silent as the enemy scatters, staring flatly down the length of the horns." },
      { "say", "They run because they understand. The shu'halo are slow to anger. Good. Let them." },
    },
    jovial = {
      { "emote", "puffs up like a thundercloud over Thunder Bluff and lets out a booming roar, giggling as the enemies scatter. \"Intimidating Shout! Boo! Run, little ones! Run to your mothers!\"" },
      { "emote", "stamps a hoof and watches the enemy dash for cover, chuckling." },
      { "say", "Did you see them go? It is the best part of being a tauren! Run, you silly things!" },
    },
    spiritual = {
      { "emote", "lets out a bellow like a stampede, and the ground trembles. \"Run! The Earth Mother shakes!\"" },
      { "say", "Flee, all of you! The shu'halo are angry!", "ROAR" },
      { "emote", "roars and stamps both hooves, and the enemies scatter like quilboar." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "steps forward and speaks a terrible, even word. \"Flee while the grave still has no room for you.\"" },
      { "say", "I have returned from death itself. What do you imagine you can do to me?" },
      { "emote", "straightens, and the glowing eyes brighten in the pale skull. \"Leave this place, or be added to the Undercity's dead.\"" },
    },
    boisterous = {
      { "emote", "unhinges the jaw to a horrifying width and roars. \"BOOOO! RUN, LITTLE LIVING ONES!\"", "ROAR" },
      { "say", "LOOK AT ME! I AM THE LAST THING YOU WILL SEE! OR THE FIRST! DEPENDS ON YOUR LUCK AND THE PLAGUE!" },
      { "emote", "stomps, and a rib falls out, but it only makes things scarier. \"That was on purpose!\"" },
    },
    mystic = {
      { "emote", "breathes out cold, and the whispers of the dead rise with it. \"They are watching you. They have been watching since the grave.\"" },
      { "say", "You hear them, do you not? The ones behind you. They are always behind you." },
      { "emote", "opens the arms, and the shadows of the dead reach for the foe." },
    },
    cunning = {
      { "emote", "steps toward the enemy, jaw hanging open in a slow, unnatural smile. \"Run. It will only make me more patient.\"" },
      { "say", "You may leave. I will remember your face, and so will the Undercity." },
      { "emote", "slowly turns the stitched head a full half circle too far, grinning like a dead thing." },
    },
    grim = {
      { "emote", "roars through a dead throat, and the sound is dry as grave ash. \"Flee. It will not save you.\"" },
      { "say", "I do not breathe. I do not tire. I do not stop." },
      { "emote", "steps forward with hollow eye sockets fixed on the line." },
    },
    jovial = {
      { "emote", "opens the jaw wider than anyone's and lets out a delighted shriek. \"Boo! Did it work? It always works on the living!\"" },
      { "say", "Run away, run away! I am a corpse and I am proud of it!" },
      { "emote", "rolls the dead eyes back until only the whites show and cackles through a loose jaw." },
    },
    spiritual = {
      { "emote", "lets out a shriek like a banshee, and the enemies scatter. \"Run! The Shadow is coming!\"" },
      { "say", "Flee, all of you! Death walks with me, and it is in a terrible mood!", "ROAR" },
      { "emote", "roars with a jaw hanging loose, and the foes break and run." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "strides forward with the weapon lowered and lets out a roar that shakes loose every feather. \"Flee, if you have any wisdom. I do not wish to do what comes next.\"" },
      { "say", "Hear me! The Windshapers are patient, but we are not endless. Stand aside!", "ROAR" },
      { "emote", "draws to full height, the feathers in the hair bristling like a hawk's, and glowers." },
    },
    boisterous = {
      { "emote", "roars so loudly the nearby crows abandon the whole valley. \"BOO! Ha! I do not have to say it twice, do I? SCRAM before I call down a gale!\"", "ROAR" },
      { "say", "Everything within earshot is about to wish it had stayed in Valanaar! Raaagh!" },
      { "emote", "stomps toward the foes with a wide, terrifying grin and a very loud, very bad growl, every feather bristling." },
    },
    mystic = {
      { "emote", "opens the mouth and a cold, rising wind howls out, as if the sky itself had learned to scream. \"Hear it? That is the wind that was lost. It is not pleased.\"" },
      { "say", "Tremble, or do not. The wind does not care which." },
      { "emote", "stares down the foe with eyes gone pale as a winter sky." },
    },
    cunning = {
      { "emote", "steps forward, and the shadow of the body stretches long over the enemies, the wind lifting the feathers. \"Boo. You may flee now. I will pretend not to enjoy it.\"" },
      { "emote", "lets a wicked grin spread slowly. \"The sky has teeth. I introduced it.\"" },
      { "say", "Flee, little ones. Flee, and tell the whole sky what you saw." },
    },
    grim = {
      { "emote", "roars long and low, rattling stones loose underfoot as the wind howls. \"Flee. This is your only warning.\"" },
      { "emote", "draws up to full height as the foes scatter. \"The sky does not forgive. Neither do I.\"" },
      { "say", "Scatter like clouds before a gale. The ones who stay will not rise again." },
    },
    jovial = {
      { "emote", "puffs out the chest and feathers and tries the fiercest face possible, wobbling. \"Rawr! Did it work? Are you scared? A little? Please?\"", "ROAR" },
      { "emote", "spreads both arms wide and stomps loudly, feathers flaring. \"Scatter, scatter! I am enormous and slightly terrifying, like a storm!\"" },
      { "say", "Boo! Get it? Boo! They fled! It works every time, even in the sky!" },
    },
    spiritual = {
      { "emote", "lets out a cry like a storm, and the enemies scatter. \"Flee! The storm is coming!\"" },
      { "say", "Flee, all of you! The winds are angry today!", "ROAR" },
      { "emote", "roars as a fierce gust whips across the field, and the foes break and flee." },
    },
  },
}
RL.RACE_LINES.WARRIOR.challenging = {
  Troll = {
    honorable = {
      { "emote", "steps forward alone into the open and strikes the shield with a rolling clang. \"All of you, come at me! The Darkspear will hold the line!\"" },
      { "emote", "plants both feet and spreads the arms to the whole enemy host. \"Face me, not the weak behind me. That is the Darkspear challenge.\"" },
      { "say", "I drew the sea witch's gaze once, to save my tribe. I will draw yours." },
    },
    boisterous = {
      { "emote", "beats the chest and bellows at every foe at once, tusks wide. \"ALL OF YOU! COME HERE! I AM THE BIGGEST TARGET IN THE WORLD!\"", "ROAR" },
      { "emote", "waves both arms over the head like a madman at a feast. \"Hey! Hey! Over here! A troll is much tastier than the soft ones!\"" },
      { "say", "Line up, line up! The troll takes all comers, and the troll is NOT shy, {pal}!" },
    },
    mystic = {
      { "emote", "raises a hand, and every shadow on the field bends toward the troll. \"Look at me. Only at me. The others are not worth your eyes.\"" },
      { "emote", "shakes a rattle, and the enemy forgets everything but the sound. \"You will remember this day, {pal}. Hakkar himself would not.\"" },
      { "say", "A drum draws every ear in the room, whether it wants to or not." },
    },
    cunning = {
      { "emote", "bellows a challenge and every foe turns toward the tusks. \"All of you, look at me. Look closely. Now ignore my friends.\"" },
      { "say", "One troll, many foes. Seems like a fair deal for the others, and Bwonsamdi is patient." },
      { "emote", "spreads both arms wide like a Darkspear drumhead, inviting every blow. \"Bring your best. I regenerate.\"" },
    },
    grim = {
      { "emote", "roars a challenge that fills the field, tusks flared. \"Come to me.\"" },
      { "say", "Every blade. Every spell. Here. A troll mends." },
      { "emote", "plants both big troll toes in the dirt, axe at the side." },
    },
    jovial = {
      { "emote", "roars and beats the chest, beckoning every foe. \"All of you! Over here! I have snacks! And a tusk to spare!\"" },
      { "say", "Look at me! Look at me! I am the best troll to hit! Honest!" },
      { "emote", "waves both arms like a deranged bat. \"Yoo-hoo! The big troll! Over here!\"" },
    },
    spiritual = {
      { "emote", "spreads both arms and roars at every foe. \"Come to me! The loa want to see you try!\"" },
      { "say", "All of you! Face a troll blessed by the loa!", "ROAR" },
      { "emote", "plants both feet and calls every enemy near, a juju swinging at the neck." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "slams a weapon on the ground and calls to every foe in range. \"Face me, all of you! I will not have the weak of the Horde struck!\"" },
      { "emote", "stands with feet planted and a voice like the wall of Orgrimmar. \"Mak'gora for every one of you, if you dare. I accept them all.\"", "ROAR" },
      { "say", "Come at me. The ones behind me have done nothing, and by the Warchief it will stay so." },
    },
    boisterous = {
      { "emote", "stomps and the earth shudders, tusks bared at the whole enemy line. \"ALL OF YOU! COME ON! I have room for everyone!\"", "ROAR" },
      { "emote", "spreads both arms wide and beckons with all ten fingers. \"Come on, come on, I cannot hit you if you do not come! The Horde is waiting!\"" },
      { "say", "Orgrimmar has bigger walls than you, and I am bigger than Orgrimmar's walls!" },
    },
    mystic = {
      { "emote", "calls a name to the enemies, and the name is the spirit of the wolf. \"Look here. Look only here. The rest of the world is a dream of the ancestors.\"" },
      { "emote", "holds the gaze of every foe at once, tusks glinting. \"You will not see the others. They have become shadow.\"" },
      { "say", "Attention is a rope. An orc has thrown it, and you have caught it." },
    },
    cunning = {
      { "emote", "roars and smacks a shield with an axe, drawing every glare in the room. \"All of you, over here. This orc carries the loot.\"" },
      { "emote", "waves both arms like a tavern showman at Orgrimmar's Valley of Strength. \"Look at me! I am the juiciest target. Do not be shy.\"" },
      { "say", "Come, come! Stab me, not my clan! I have more armour." },
    },
    grim = {
      { "emote", "slams the axe to the ground and roars at every foe. \"Me. Come for me. The clan stays behind.\"" },
      { "emote", "plants both feet and glares down the field. \"They have to go through an orc of the Horde. They will not.\"" },
      { "say", "Draenor's dead are watching. I do not fall." },
    },
    jovial = {
      { "emote", "booms at the entire battlefield and thumps a fist on the orcish chest. \"You lot! Over here! I am the loudest target!\"", "ROAR" },
      { "emote", "laughs and holds both arms open, tusks bared. \"Come at me, all of you! There is plenty of orc to go round!\"" },
      { "say", "Who wants an orc hug? Who wants a Horde axe? I have both!" },
    },
    spiritual = {
      { "emote", "spreads both arms and roars at every foe. \"Come to me! The ancestors are watching!\"" },
      { "say", "All of you! Face an orc with the ancestors at the back!", "ROAR" },
      { "emote", "plants both feet in the dust and calls every enemy near with a single roar." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "plants both hooves and spreads the arms wide before the party. \"All of you! Come to me! Let none touch those behind me!\"", "ROAR" },
      { "emote", "raises a heavy fist and calls out across the field. \"I am the Bloodhoof's wall! Strike here if you must strike!\"" },
      { "say", "Face me and not the weak. That is the honor of a Mulgore brave." },
    },
    boisterous = {
      { "emote", "stamps and bellows with the horns lowered and both arms thrown wide. \"ALL OF YOU! HERE! NOW! I HAVE ROOM FOR EVERYONE!\"", "ROAR" },
      { "emote", "thumps the chest in a rhythm like a kodo drum. \"You want a fight? I am the fight! Come and get it, one and all!\"" },
      { "say", "Line up! Take a number! Do not push! Everyone gets a turn at the hoof!" },
    },
    mystic = {
      { "emote", "stands utterly still like a totem while the air bends around the horns. \"Every eye, every blade, every wish for violence. Turn it toward me.\"" },
      { "emote", "speaks a single word of the old tongue that rings like a bell off the mesa. \"Come. I am the still place in the storm.\"" },
      { "say", "They will break on me as the tribes' enemies broke on the Thousand Needles." },
    },
    cunning = {
      { "emote", "plants both hooves and bellows a challenge no enemy within earshot can ignore. \"Challenging Shout. All of you, over here. The rest of the party has important work, and so do I, {pal}.\"" },
      { "emote", "beckons the whole enemy line with a slow, curled finger and an unhurried smile, horns glinting." },
      { "say", "Why chase them one by one? Let them all come to me. It saves on hoof leather." },
    },
    grim = {
      { "emote", "stamps a hoof once and every enemy turns, drawn to the sound like moths to a lantern. \"Challenging Shout. Look at me. Only me.\"", "POINT" },
      { "emote", "plants both hooves and spreads the arms wide, a wall of horn and muscle." },
      { "say", "Come at me, all of you. The Earth Mother made me wide enough. The others are not yours to have." },
    },
    jovial = {
      { "emote", "stands up on both hooves and bellows an invitation, arms spread wide as if for a hug. \"Challenging Shout! Come on, everybody, line up! There is plenty of tauren to go round!\"" },
      { "emote", "waggles a finger at the gathering enemy, horns bobbing, beaming." },
      { "say", "Everybody look at me! Do not look at the nice healer, look at the very large, very handsome tauren!" },
    },
    spiritual = {
      { "emote", "spreads both arms and bellows at every foe. \"Come to me! The Earth Mother wants to see you try!\"" },
      { "say", "All of you! Face a brave of the shu'halo!", "ROAR" },
      { "emote", "plants both hooves and calls every enemy near with a single bellow." },
    },
  },
  Scourge = {
    honorable = {
      { "say", "All of you! Come at me! None shall pass to the weak behind me!", "ROAR" },
      { "emote", "stands in the center, fists up, as foes turn and swarm. \"Look at me! I am the one you wish to break! Many have tried, and I am still dead.\"" },
      { "emote", "draws every glare with a slow beat of a weapon on a shield. \"I will not fall. I have fallen before, and it did not take.\"" },
    },
    boisterous = {
      { "say", "COME AND GET ME! ALL OF YOU! I HAVE NOTHING TO LOSE BUT MY JAW!", "ROAR" },
      { "emote", "dances in the midst of the foes, ribs and all. \"HERE! HERE! I AM THE FUNNIEST CORPSE! HIT ME!\"" },
      { "emote", "bangs a dented helm on a gravestone. \"YOU LOT! OVER HERE! I AM THE TASTY ONE! A Forsaken cannot be eaten twice!\"" },
    },
    mystic = {
      { "emote", "calls every shadow on the field toward the warrior with a slow, outstretched palm. \"Come. I am the door you wished to walk through, from the grave.\"" },
      { "say", "All eyes upon me, and mine upon none. I am the quiet center, dead and still." },
      { "emote", "stands motionless as a tomb statue, and every enemy cannot help but look." },
    },
    cunning = {
      { "emote", "spreads both arms and calls every enemy near. \"All of you. Come. A crowd keeps the Apothecary books balanced.\"" },
      { "say", "Look at me. Do not look at the living ones. I am the better target, being dead, and for a price." },
      { "emote", "knocks a weapon against the shield with a bony hand, twice, like an Undercity dealer shuffling cards." },
    },
    grim = {
      { "emote", "plants both feet and beats the shield once, grave dust rising. \"Here. All of you.\"" },
      { "say", "I am what is left of Lordaeron. Take it from me." },
      { "emote", "stands alone in the open ground and waits, unflinching, a risen soldier of Lordaeron." },
    },
    jovial = {
      { "emote", "spreads both arms wide and grins at the crowd. \"Everybody! Over here! I have snacks! They are mostly bone!\"" },
      { "say", "Come at me, everyone! I have all the time in the grave and none of the common sense!" },
      { "emote", "does a little come-hither wave with all ten finger bones." },
    },
    spiritual = {
      { "emote", "spreads both arms wide and rattles a roar at every foe. \"Come to me! The Shadow wants to see you try!\"" },
      { "say", "All of you! Face the Forsaken!", "ROAR" },
      { "emote", "plants both feet and calls every enemy near with a single grave cry." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "strikes the shield with the weapon in three clear blows and raises the voice. \"Come to me, all of you. Let the others be, and face a Windshaper!\"" },
      { "say", "Honor demands a worthy foe. Here I stand, under the open sky. Be worthy." },
      { "emote", "steps forward alone, arms spread and chin up, offering the whole chest as a mark, feathers lifting in the wind." },
    },
    boisterous = {
      { "emote", "leaps onto a rock, slaps the chest with both hands, and bellows into the wind at every enemy within range. \"ALL OF YOU! HERE! ME! I AM THE BIGGEST ELF YOU WILL EVER SEE!\"", "ROAR" },
      { "say", "Come at me, all at once, in a pile, like storm clouds, with your friends and your cousins and your cousins' friends!" },
      { "emote", "whistles a long, high note and waves to the whole enemy line like a traveler on the pier at Valanaar." },
    },
    mystic = {
      { "emote", "plants the feet and speaks into the air, and every head in earshot turns to face the warrior. \"Look at me. Only me. The wind has set this stage.\"" },
      { "say", "Leave the others be. I am the quietest thing under this sky, and the only thing you will remember." },
      { "emote", "raises one hand, and a gentle breeze draws every enemy gaze toward the lone figure." },
    },
    cunning = {
      { "emote", "smacks a shield and calls to every foe nearby, smiling. \"Come one, come all. I am the best target in the room, and I have only one rule: keep looking at me, not the sky.\"" },
      { "emote", "spreads both arms like a welcoming host, feathers swaying. \"You are all invited. I am the entertainment.\"" },
      { "say", "Challenging Shout. Everyone attack me. My plan depends on it, and the wind." },
    },
    grim = {
      { "emote", "slams the weapon on the shield, once, hard, the wind answering. \"All of you. Here. Now.\"" },
      { "emote", "stands alone at the front, feet braced like a stone of the Shen'dar Highlands. \"Come. Break on me.\"" },
      { "say", "Let none touch the others. The sky took enough. Take me." },
    },
    jovial = {
      { "emote", "beats a happy rhythm on the shield and shouts to every foe, feathers bouncing. \"Come on, everyone! Party at me! Bring your swords, your hats, your hopes!\"" },
      { "emote", "hops forward and waves both arms like a fool in a crowd. \"Over here! Look at me! I am extremely hittable, from the sky down!\"" },
      { "say", "Challenging Shout! I will hold you all, if you promise to be fun!" },
    },
    spiritual = {
      { "emote", "spreads both arms and calls every foe like a gathering storm. \"Come to me! The winds want to see you try!\"" },
      { "say", "All of you! Face a Skyborne with the wind at the back!", "ROAR" },
      { "emote", "plants both feet as the wind rises, and calls every enemy near." },
    },
  },
}
RL.RACE_LINES.WARRIOR.battlestance = {
  Troll = {
    honorable = {
      { "emote", "squares up with the axe held easy and eyes level, the old Darkspear battle line. \"Balanced and steady. Let them come.\"" },
      { "emote", "plants the feet in the ancient posture, a hand resting on the weapon. \"A troll in battle stance is calm as the sea before a storm.\"" },
      { "say", "This is the stance of the Echo Isles' defenders. I hold it with their memory." },
    },
    boisterous = {
      { "emote", "slaps the axe against an open palm and bounces on the toes. \"BATTLE STANCE! The Darkspear classic! Never goes out of fashion!\"" },
      { "emote", "thumps the chest and bares both tusks at the enemy line. \"I am ready! Come get me! I have been ready since BREAKFAST!\"" },
      { "say", "Swing hard, swing true, swing OFTEN, {pal}!" },
    },
    mystic = {
      { "emote", "balances on the big toes and watches the enemy with half-closed eyes. \"All fights are the same fight, {pal}. Only the faces change.\"" },
      { "say", "Battle is a river. A troll chooses to stand in it, as Sen'jin did." },
    },
    cunning = {
      { "emote", "steps forward with a balanced, tusked grin. \"Balanced. Ready. Every swing counts, and so does every coin.\"" },
      { "say", "Charge, strike, retreat. The old Darkspear plan is the best plan." },
      { "emote", "spins a throwing axe in a lazy circle. \"Plenty of room for a Darkspear to work.\"" },
    },
    grim = {
      { "emote", "sets a steady stance, throwing axe level, tusks bared. \"Forward.\"" },
      { "say", "Battle. Plain and simple. The Darkspear way." },
      { "emote", "breathes out and steadies the grip on a troll axe." },
    },
    jovial = {
      { "emote", "plants both feet and grins, axe on a shoulder. \"Balanced, ready, and very handsome! Battle stance, {pal}!\"" },
      { "say", "Not too fancy, not too plain! Just right, like a good Echo Isles fish stew!" },
      { "emote", "bounces on both big troll toes and swings an axe. \"Ready when you are!\"" },
    },
    spiritual = {
      { "emote", "lifts the axe to the sky in salute to the loa, then sets the feet. \"Ready, and blessed.\"" },
      { "say", "Battle Stance, {pal}. The loa like a troll who is ready for anything." },
      { "emote", "rolls the shoulders and hums a short shrine song." },
      { "emote", "settles into a stance and murmurs a prayer to Gonk under the breath. \"The hunt begins with the first careful step. This is mine.\"" },
    },
  },
  Orc = {
    honorable = {
      { "emote", "takes a balanced stance, weapon held ready and gaze unwavering. \"Ready. The Horde shall not say an orc hesitated.\"" },
      { "emote", "plants both feet in the red dust and raises the weapon. \"Balance first, then the blow. That is the way of the Warsong.\"" },
      { "say", "A steady stance makes a steady heart. I am ready for what the clans face." },
    },
    boisterous = {
      { "emote", "slaps both fists together and grins like a hungry wolf. \"Battle stance! The one that says: I am an orc, I am here, and I am angry!\"" },
      { "emote", "spins the axe once in a flashy circle and drops it into place. \"Look at that form! The Warchief would weep!\"" },
      { "say", "Ready for anything! Especially the fun parts! For the Horde!" },
    },
    mystic = {
      { "emote", "finds the point of balance as if the red earth were tilting toward it. \"Battle is a river. The orc is the stone it turns around.\"" },
      { "emote", "breathes out and the axe settles as though it had never moved. \"The first stance is the one the ancestors taught: simple, open, ready.\"" },
      { "say", "Nothing in my hands but the moment, and the axe of my clan fathers." },
    },
    cunning = {
      { "emote", "falls into a balanced stance, one hand free for a trick. \"The classic. Boring. Exactly what the Alliance expects of an orc.\"" },
      { "emote", "rolls the neck and cracks a tusk-rattling knuckle. \"A balanced stance and a balanced ledger. Both end in my favour.\"" },
      { "say", "Not too reckless. Not too careful. Clever enough for a Warsong." },
    },
    grim = {
      { "emote", "settles into the old, familiar stance of the clans. \"Steady. Ready. The way the elders taught.\"" },
      { "emote", "plants the feet and levels the axe. \"Neither fury nor fear. Only the work, and honour.\"" },
      { "say", "Draw, strike, breathe. The first lesson of the Horde never leaves." },
    },
    jovial = {
      { "emote", "grins and puts up both orc fists like a brawler. \"Come on then! A fair brawl! Probably!\"" },
      { "emote", "bounces on the toes and tosses the axe overhead. \"Battle stance! Nice and cosy! Mind the tusks!\"" },
      { "say", "Shoulders back, tusks forward, mouth open for Orgrimmar supper!" },
    },
    spiritual = {
      { "emote", "lifts the axe to the sky in salute to the ancestors, then sets the feet. \"Ready, and blessed.\"" },
      { "say", "Battle Stance, {pal}. The ancestors stood just like this on the plains of Nagrand." },
      { "emote", "rolls the shoulders and murmurs an old war prayer." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "sets both hooves apart and lifts the guard with a steady, level gaze. \"Balanced, prepared, honest. This is how the plains-folk stand to a fight.\"" },
      { "emote", "draws an even breath, one hand resting on the weapon. \"Neither rage nor fear, as the elders of the Bloodhoof taught. Only the next step.\"" },
      { "say", "Balance is the first lesson of the tribes, and the last." },
    },
    boisterous = {
      { "emote", "slams the weapon into a palm with a satisfying smack, horns lowered. \"Prepared for anything! Especially anything that is not too clever!\"" },
      { "emote", "rolls the neck, lowers the horns, and pounds the earth. \"Come on then! I have been training with a sack of rocks!\"" },
      { "say", "Charge, strike, laugh! That is the whole stance, Mulgore style!" },
    },
    mystic = {
      { "emote", "breathes out until the very air seems to settle around the horns. \"Between attack and defense is a quiet place. The Earth Mother stands there too.\"" },
      { "emote", "traces a small circle in the dust with a hoof. \"A circle has no weak side. I try to be one.\"" },
      { "say", "The warrior is the wind before the storm: calm, and full of rain to come." },
    },
    cunning = {
      { "emote", "settles into a balanced stance, hooves wide, eyes bright and calculating. \"Battle Stance. A little of everything, and a plan behind each part, {pal}.\"" },
      { "emote", "rolls the shoulders and stretches the neck, horns tilting, as if a charge were already half remembered." },
      { "say", "A balanced warrior is a patient one. The shu'halo call balance a nicer word for waiting." },
    },
    grim = {
      { "emote", "sets the hooves wide and lifts a weapon, level and steady. \"Battle Stance. Hold the line.\"" },
      { "emote", "breathes out slowly, shoulders squared, a hoof dug in like a tribal brave." },
      { "say", "We take the field in good order. We leave it in whatever order we can. Thunder Bluff will still stand." },
    },
    jovial = {
      { "emote", "plants both hooves, raises a weapon, and beams like a sunrise. \"Battle Stance! The classic! The best! The one the elders of Thunder Bluff used!\"" },
      { "emote", "bounces on the hooves, itching to charge, grinning." },
      { "say", "Right! Let us have a good battle, {pal}! A clean one, with a feast after!" },
    },
    spiritual = {
      { "emote", "lifts the weapon toward An'she, then sets both hooves. \"Ready, and blessed.\"" },
      { "say", "Battle Stance, {pal}. The Earth Mother likes a brave who is ready for anything." },
      { "emote", "rolls the great shoulders and murmurs a war prayer of the tribes." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "settles into the balanced stance, blade at ready. \"Ready. Balanced. Unafraid. The dead have no more to lose.\"" },
      { "say", "A fair fight asks for a fair stance. This is the Lordaeron guard, and mine." },
      { "emote", "plants both feet and lifts the weapon in the old Lordaeron guard. \"Come as you will.\"" },
    },
    boisterous = {
      { "emote", "drops into a battle stance and spins the sword with a bone-rattling swing. \"Ready to charge! Ready to fight! Ready to fall apart!\"" },
      { "say", "BATTLE STANCE! Everything forward, nothing behind, no regrets, no heartbeat!" },
      { "emote", "hops from foot to foot like a prizefighter, a skull-grin showing. \"Who is first?\"" },
    },
    mystic = {
      { "emote", "settles into a ready stillness, hands loose and the dead eyes elsewhere. \"Balance is the space between two ends. I stand in it, between the living and the dead.\"" },
      { "say", "The sword knows the way. I merely hold it, as the grave holds me." },
      { "emote", "breathes out, though there is no breath to give, and the weapon stills in the hand." },
    },
    cunning = {
      { "emote", "settles into a balanced stance, blade low and smile high. \"Battle stance. Balanced, like the Apothecary Society's accounts. Well, mostly.\"" },
      { "say", "Not too aggressive, not too safe. The profitable middle, as the Undercity likes it." },
      { "emote", "lifts the weapon and lowers rotted eyelids, calculating." },
    },
    grim = {
      { "emote", "rolls dead shoulders and steps into stance, steady. \"Battle stance. Ready. The Dark Lady's dead do not tire.\"" },
      { "say", "No haste. No fear. The dead have time. Strike when ready." },
      { "emote", "stands, weapon up, still as a gravestone in Tirisfal." },
    },
    jovial = {
      { "emote", "plants both feet, grinning. \"Battle stance! Balanced, ready, and a little bit crunchy, being mostly bone!\"" },
      { "say", "Ready for anything, {pal}! Short of a good night's sleep!" },
      { "emote", "spins the weapon in a flourish and nearly drops it with a loose finger bone, catching it laughing." },
    },
    spiritual = {
      { "emote", "lifts the blade in salute to the dark, then sets the feet. \"Ready, and kept.\"" },
      { "say", "Battle Stance, {pal}. The dead never tire. The Shadow made sure of that." },
      { "emote", "rolls the shoulders with a crack and murmurs an old soldier's prayer." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "squares the shoulders and lifts the weapon, the poise as balanced as a gull on the wind. \"Ready to strike, ready to guard. We take the field together.\"" },
      { "say", "The classic form, {pal}. The old drills of the Empyrean Blades never fail a patient student." },
      { "emote", "steps forward into a clean, even stance and meets the foe's gaze beneath the open sky." },
    },
    boisterous = {
      { "emote", "slams the weapon on the earth, thumps the chest, and pulls an enormous grin as the feathers fly. \"BATTLE STANCE! The finest stance of all, and I invented it! Not really! But I like it!\"" },
      { "say", "Weapons up, chins up, voices UP! Charge on my signal, {pal}! Actually, charge whenever you like!" },
      { "emote", "flexes both arms, kisses each bicep in turn, and winks at the company, a feather in the hair bobbing." },
    },
    mystic = {
      { "emote", "eases into a balanced stance, the weapon lifted lightly, as if held up by the wind. \"Between attack and defense there is a quiet. Here I stand.\"" },
      { "say", "Balance is the secret, {pal}. Everything else is the wind's idea." },
      { "emote", "breathes in, and the posture finds its own balance as a feather finds the air." },
    },
    cunning = {
      { "emote", "drops into an easy, balanced stance, blade slung casually, feathers loose. \"Battle Stance. It looks like nothing, and that is the trick.\"" },
      { "emote", "rolls the neck and bounces once on the toes. \"Balanced, ready, polite. The charge comes after the smile, swift as a gust.\"" },
      { "say", "A fair fight is an unfair fight with better manners." },
    },
    grim = {
      { "emote", "settles into the plain, balanced stance, blade low, the wind quiet. \"Battle Stance. Straight, simple, true.\"" },
      { "emote", "sets the weight forward, eyes locked on the front. \"No tricks. Only the next step.\"" },
      { "say", "Ready. The sky is waiting. Say when." },
    },
    jovial = {
      { "emote", "plants both feet and gives a jaunty salute, feathers aflutter. \"Battle Stance! Feels right! Like a warm gust, but with more swords!\"" },
      { "emote", "shifts side to side, grinning, ready to dance. \"Light on the feet, light as a feather! Let us begin!\"" },
      { "say", "Balanced! Poised! Fabulous! Come, who is first, high or low?" },
    },
    spiritual = {
      { "emote", "lifts the blade in salute to the winds, then sets the feet. \"Ready, and blessed.\"" },
      { "say", "Battle Stance, {pal}. Light as the wind, and just as sudden." },
      { "emote", "rolls the shoulders as the breeze stirs the feathers in the hair." },
    },
  },
}
RL.RACE_LINES.WARRIOR.defensivestance = {
  Troll = {
    honorable = {
      { "emote", "sets the shield and plants both feet, immovable as the stone of the Echo Isles. \"Behind me, friends. Nothing passes.\"" },
      { "emote", "drops into a low, rooted stance, the shield held high. \"A Darkspear wall is the oldest wall there is, and the proudest.\"" },
      { "say", "We held the Echo Isles in our hearts for years. We can hold a doorway for an hour." },
    },
    boisterous = {
      { "emote", "slams the shield into the ground and sets both fists on top, grinning. \"Come on, then! Hit me! HIT ME! I have regenerated worse!\"" },
      { "emote", "plants the feet like twin boulders and thumps the shield with the knuckles. \"Do you hear that? That is the sound of a troll NOT moving!\"" },
      { "say", "I am a wall! A big, loud, green-ish wall! Try to climb me, {pal}!" },
    },
    mystic = {
      { "emote", "lowers the head behind the shield and murmurs to the loa of the earth. \"A wall is only patience made into stone.\"" },
      { "emote", "stands very still, the shield a moon of dull iron against the dark. \"I will outlast the spear and the arrow, {pal}. Hir'eek keeps watch for me.\"" },
      { "say", "What cannot be moved is already a kind of loa." },
    },
    cunning = {
      { "emote", "plants both feet and raises a shield, a slow tusked smile spreading. \"Let them hit the shield. A troll collects later.\"" },
      { "say", "A good wall is paid for in patience. The loa taught me plenty." },
      { "emote", "knocks on the shield like a Darkspear drum and listens. \"Solid. Just how I like deals.\"" },
    },
    grim = {
      { "emote", "plants both feet behind a raised shield, tusks showing. \"Behind me.\"" },
      { "say", "The line holds. A troll is the line." },
      { "emote", "sets the tusked jaw and does not move." },
    },
    jovial = {
      { "emote", "plants both feet behind the shield and laughs. \"Try to hit me, {pal}! Everyone has tried, and look, I am still handsome!\"" },
      { "say", "A good shield, a good grin, and the best tusks in Durotar! Behind me, friends!" },
      { "emote", "taps the shield and listens to it ring like a drum. \"Ding! Fantastic!\"" },
    },
    spiritual = {
      { "emote", "raises the shield and taps a loa charm hung on its rim. \"Behind me. The loa have made this a wall.\"" },
      { "say", "The Darkspear protect their own, {pal}, and the loa protect the Darkspear. Stay behind me." },
      { "emote", "plants both feet with the shield up and murmurs a prayer for the weak." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "raises the shield and sets the feet like roots. \"Hold the line. Not one of the Horde will fall while I stand.\"" },
      { "emote", "bows the head behind the shield, steady as the gates of Orgrimmar. \"A wall of the Horde does not break. I am that wall.\"" },
      { "say", "Guarding is no lesser work than the blow. It is the harder work, ask any clan elder." },
    },
    boisterous = {
      { "emote", "slams the shield on the ground so hard the red dust flattens. \"DEFENSIVE STANCE! Hit me! HIT ME! An orc dares you!\"" },
      { "emote", "knocks on the shield with a knuckle and grins. \"Solid! Like Orgrimmar! Like an orc's head!\"" },
      { "say", "Behind me, you soft ones! An orc will take the beating, and brag about it for the whole Horde!" },
    },
    mystic = {
      { "emote", "settles behind the shield and goes very still, like stone remembering mountains. \"A wall does not strike. It decides what may pass, as the gate of Orgrimmar does.\"" },
      { "emote", "lowers the head and the shield seems to hum. \"The ancestors stand behind me. Behind them, the world.\"" },
      { "say", "Patience is armor, and an orc wears it often." },
    },
    cunning = {
      { "emote", "drops behind the shield and peeks out with a slow, tusky smile. \"I do not run. I let the Alliance tire themselves on an orc wall.\"" },
      { "emote", "braces the shield with a knee and winks. \"Defence is a patient offence, {pal}. Ask any Frostwolf.\"" },
      { "say", "They swing. The orc smiles. They bleed from their own mistakes." },
    },
    grim = {
      { "emote", "sets the shield and plants the boots in the red dust of Durotar. \"They will not pass.\"" },
      { "emote", "lowers the head behind the iron. \"Behind me, the Horde stands. In front, only me.\"" },
      { "say", "I have been a wall before. Draenor taught me that." },
    },
    jovial = {
      { "emote", "bangs the shield with a cheery clang. \"Behind me, {pal}! The wall of orc is up!\"" },
      { "emote", "ducks behind the shield and sticks out a tongue between the tusks. \"Hah! Missed me! Missed me!\"" },
      { "say", "Orcs are tougher than boar jerky! Hit me again!" },
    },
    spiritual = {
      { "emote", "raises the shield and plants both feet in the dust. \"Behind me. The earth spirits will hold this line.\"" },
      { "say", "An orc protects the clan, {pal}. The ancestors demand it, and I agree." },
      { "emote", "digs both heels into the red dust behind the shield. \"The ancestors hold this line with me.\"" },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "plants both hooves and raises the shield like a mesa wall. \"Behind me, {pal}. I am the shield of the herd, as my father was.\"" },
      { "emote", "lowers the horns slightly and sets the jaw. \"A tauren who stands is not easily moved. Let them try.\"" },
      { "say", "To protect the herd is the oldest honor of the shu'halo. I take it up again today." },
    },
    boisterous = {
      { "emote", "thumps the shield with a clang that rings off the mesas. \"Come on! Hit me! I have a shield and a skull thick as a kodo's!\"" },
      { "emote", "plants the hooves so firmly the ground cracks. \"You shall not pass! Unless you ask nicely, and then still no!\"" },
      { "say", "I am a wall with horns! A wall with HORNS!" },
    },
    mystic = {
      { "emote", "stands very still while the shadow of a great mesa seems to fall across the shield. \"The mountain does not move to meet the storm. It waits, and the storm tires.\"" },
      { "emote", "lowers the horned head and breathes slow and deep. \"I am the root of the grass. Pull as you will.\"" },
      { "say", "Hold the line, and the line will hold the world. So the ancestors say." },
    },
    cunning = {
      { "emote", "raises a shield and lowers the horned head, and the foe's blows slide away. \"Defensive Stance. They tire themselves out on me, {pal}. I only have to stand there. And smile.\"" },
      { "emote", "plants both hooves and settles in like a Mulgore boulder that has not decided to move yet." },
      { "say", "The best defence is a wall that looks like a door. The centaur kept trying to open it." },
    },
    grim = {
      { "emote", "raises the shield and plants both hooves in the dirt. \"Defensive Stance. They will not pass.\"" },
      { "emote", "sinks low behind the shield, horns lowered, jaw tight." },
      { "say", "Someone must stand between them and Bloodhoof Village. It is me." },
    },
    jovial = {
      { "emote", "holds up the shield and peeks over the top, horns and all, grinning. \"Defensive Stance! Come on, hit me! I dare you! I am a wall with a smile!\"" },
      { "emote", "knocks twice on the shield like a door and chuckles, hooves shuffling." },
      { "say", "Nobody gets past this wall, {pal}, not even the Venture Company!" },
    },
    spiritual = {
      { "emote", "raises the shield and plants both hooves. \"Behind me. The Earth Mother made me broad for a reason.\"" },
      { "say", "The shu'halo protect the weak, {pal}. The Earth Mother asks it of us." },
      { "emote", "sets the shield like a standing stone and murmurs a prayer to the Earth Mother." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "raises the shield and plants the feet. \"Behind me, all of you. The line holds. We have held it since Lordaeron.\"" },
      { "say", "I have already died once. The shield is the least I can offer." },
      { "emote", "digs in, and the old Lordaeron discipline hardens the bones. \"I will not yield. Try to move me.\"" },
    },
    boisterous = {
      { "emote", "slams the shield down in front and hides behind it, peeking over. \"SHIELD UP! Hit me! I have done this before! It does not hurt much! Dead, you see!\"" },
      { "say", "TANK STANCE! I HAVE LOTS OF HIT POINTS AND NO NERVES! THANKS, PLAGUE!" },
      { "emote", "thuds the shield onto the ground, and a chunk of it breaks away. \"Fine! I have another! Also another arm!\"" },
    },
    mystic = {
      { "emote", "sinks behind the shield, and the dark seems to pool there like a crypt well. \"The wall is not made of iron. It is made of what refuses to fall.\"" },
      { "say", "Stillness, and the long patience of the dead. I will outlast what comes." },
      { "emote", "lowers the head, and every blow seems to fall on the distant stone of a tomb." },
    },
    cunning = {
      { "emote", "raises the shield with a calculated shrug. \"Defensive stance. I only get hit when the pay is good, since the dead feel little.\"" },
      { "say", "Hold the line. The Undercity pays for survivors." },
      { "emote", "angles the shield and glances at the Undercity exits." },
    },
    grim = {
      { "emote", "sets the shield and plants the feet, immovable as a tomb. \"Behind me. The dead hold the line.\"" },
      { "say", "I have nothing left to lose but a grave. Stand behind me and be safe." },
      { "emote", "braces and says nothing, a wall of old bone and iron." },
    },
    jovial = {
      { "emote", "raises the shield and peeks over it with a grin. \"Defensive stance! Hit me all you like, I already have a few holes from the plague!\"" },
      { "say", "Safe behind the shield, {pal}! I will take the dents, a dead man has plenty of room!" },
      { "emote", "taps on the shield with a bony knuckle and sticks out a grey tongue." },
    },
    spiritual = {
      { "emote", "raises the shield and plants both feet. \"Behind me. The Shadow keeps this wall standing.\"" },
      { "say", "The Forsaken protect their own, {pal}. The Shadow asks it of us." },
      { "emote", "braces the shield with both bony arms. \"Nothing passes. The Shadow holds this line.\"" },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "lifts the shield, plants both feet, and fixes a hawk's stare on the sky ahead. \"No blow reaches the company while I stand. That is my promise.\"" },
      { "say", "A wall is only as strong as the one who holds it, {pal}. I intend to hold." },
      { "emote", "drops into a low, solid crouch behind the shield and does not move, a statue in the wind." },
    },
    boisterous = {
      { "emote", "slams the shield to the earth and roars from behind it, only the eyes showing. \"HIT ME! Come on! I have a shield the size of Zephras Isle! Try me!\"" },
      { "say", "Defense! The art of being in front and loud about it! Stay behind me, {pal}!" },
      { "emote", "raps the knuckles on the shield, grins, and does a tiny shield dance, feathers swaying." },
    },
    mystic = {
      { "emote", "settles behind the shield and the air around the warrior grows strangely still. \"The eye of the storm is the calmest place. I have learned to stand there.\"" },
      { "say", "A wall is only wind that has decided to stay, {pal}." },
      { "emote", "lowers the head, and the shield hums faintly with a trapped breeze." },
    },
    cunning = {
      { "emote", "raises the shield and ducks behind it with a smirk, a feather poking out. \"Defensive Stance. They hit my shield; I hit them with the idea of consequences.\"" },
      { "emote", "angles the shield and cocks an eyebrow, the wind sliding past. \"A good wall is a clever wall. I do not break. I redirect.\"" },
      { "say", "I do not block hits. I invite them to waste their time, as the Veiled One taught us." },
    },
    grim = {
      { "emote", "plants the feet and braces behind the shield, the wind howling. \"Defensive Stance. They pass me or they die.\"" },
      { "emote", "sets the shoulder to the shield, as immovable as the standing stones of the Shen'dar Highlands. \"I hold. That is all.\"" },
      { "say", "Behind me. Quickly. The sky will not hold them." },
    },
    jovial = {
      { "emote", "hunkers down behind the shield and peeks out, feathers sticking over the rim. \"Defensive Stance! Safe! Cozy! Nothing gets past me, including snacks!\"" },
      { "emote", "knocks twice on the shield, listening, grinning. \"Solid! Strong! Like a very polite wall, with a pretty view of the sky!\"" },
      { "say", "Hit me! I do not mind! Much! Very much, actually, but I will manage! The wind helps!" },
    },
    spiritual = {
      { "emote", "raises the shield and plants both feet as the wind rises. \"Behind me. The winds will break against this wall.\"" },
      { "say", "The Windshapers shelter the weak, {pal}, as the winds once sheltered us." },
      { "emote", "braces behind the shield, feathers flat in the gale. \"Shelter here, all of you. The winds will pass us by.\"" },
    },
  },
}
RL.RACE_LINES.WARRIOR.berserkerstance = {
  Troll = {
    honorable = {
      { "emote", "breathes out slowly as the red haze creeps in at the edges of sight. \"The berserk stirs. Hold a Darkspear to the word, comrades, even then.\"" },
      { "emote", "grips the weapon with both hands and lets the old troll rage rise, but only to the shoulders. \"A berserker with honor is still a berserker. I will remember who my friends are.\"" },
      { "say", "The Darkspear berserkers served their tribe. Let me serve mine." },
    },
    boisterous = {
      { "emote", "goes red-eyed, foam at the tusk, and swings a weapon above the head with a wild shriek. \"BERSERK! The best stance! The ONLY stance! AAAARGH!\"", "ROAR" },
      { "emote", "tears the sleeves off with a single flex and screams for the Alliance. \"The berserk is coming! Get back! Get BACK! Or do not, trolls love company!\"" },
      { "say", "Rage! Fury! Rum! Hit things! The Darkspear way, {pal}!" },
    },
    mystic = {
      { "emote", "goes completely still, then the eyes flash a hot, unnatural red. \"Something older than me is in the room, {pal}. It wants out.\"" },
      { "emote", "mutters to Hakkar's enemies and the loa of rage, and the air grows thick and hot. \"The berserk is a loa, too, {pal}. I only lend it a body.\"" },
      { "say", "The red tide rises, and the troll becomes the tide." },
    },
    cunning = {
      { "emote", "lets a feral glint into the eyes as the crest bristles, tusks bared. \"Berserk. Not my usual style, but the price is right.\"" },
      { "say", "Rage is expensive, so a troll spends it carefully." },
      { "emote", "grins crookedly as the troll muscles tighten. \"Do not let me get too excited.\"" },
    },
    grim = {
      { "emote", "breathes slow as red berserker fury rises in the eyes. \"Let it come.\"" },
      { "say", "Berserker. No more thought. Only blood." },
      { "emote", "lets the crest bristle and the lip curl back from a tusk." },
    },
    jovial = {
      { "emote", "whoops as the eyes glow red and the crest bristles. \"Berserk! Wheee! A troll gets a little silly when angry! Stand back!\"", "ROAR" },
      { "say", "Rage! Rage! Rage! Is it troll dinner time yet?" },
      { "emote", "stomps on the ground and roars, tusks gleaming. \"I am a very grumpy troll now!\"" },
    },
    spiritual = {
      { "emote", "lets the berserker fury rise, eyes wide, and roars to the loa. \"Give me your strength!\"" },
      { "say", "The loa love a berserker, {pal}! Watch what they gave me!", "ROAR" },
      { "emote", "howls a jungle cry and drops into a wild, furious stance." },
    },
  },
  Orc = {
    honorable = {
      { "emote", "lets out a slow breath, eyes narrowing as the old Warsong fury rises. \"I set it free, and I will rein it in. The fury must serve, and not rule.\"" },
      { "emote", "grips the weapon with both hands until the knuckles whiten. \"The demon blood is gone. The rage I keep, and I choose where it goes.\"" },
      { "say", "Rage is a river. An orc of honor will not drown in it." },
    },
    boisterous = {
      { "emote", "roars as the eyes go red and the muscles swell. \"BERSERKER! MORE HITTING! LESS THINKING! LOK'TAR!\"", "ROAR" },
      { "emote", "tears off a sleeve, because it was in the way, and grins. \"Even Hellscream would say that is a bit much!\"" },
      { "say", "Anger is a gift, and the Horde gave me a large one!" },
    },
    mystic = {
      { "emote", "falls into red-edged silence, then explodes into motion. \"Rage is only a spirit, and it has been waiting in the orcs a long time.\"" },
      { "emote", "lets the eyes burn like embers while the voice drops very low. \"The old blood sings in me, and I sing back.\"" },
      { "say", "Do not fear the fury. Fear the orc who forgot how to hold it." },
    },
    cunning = {
      { "emote", "narrows the eyes and lets a controlled rage seep through the orcish limbs. \"Rage, but with a plan. Mostly.\"" },
      { "emote", "rolls the shoulders and lets the eyes flare red, barely. \"Fury is useful, if it is on a leash. The old Horde never learned that.\"" },
      { "say", "Everyone fears the berserker. Few see the bookkeeper beneath the tusks." },
    },
    grim = {
      { "emote", "lets the eyes burn and the breath turn ragged. \"Demon blood once drove the clans this way. Now I choose.\"" },
      { "emote", "clenches both fists as red fury wells up. \"Rage. Controlled. Barely. The demon blood is gone.\"", "ROAR" },
      { "say", "Grom's last cry lives in this chest. Do not stand in front." },
    },
    jovial = {
      { "emote", "roars, tusks bared, rolls the eyes as if losing control, then winks. \"RAAAAGH! Hah! Do not worry. I am only half mad!\"", "ROAR" },
      { "emote", "stomps in a red-faced, giggling fury. \"Warsong berserker! Ha ha! Somebody stop me! Or do not!\"" },
      { "say", "An orc gets a bit mad when hungry. And tonight, I am very hungry!" },
    },
    spiritual = {
      { "emote", "lets the fury rise and roars to the ancestors. \"Give me the strength of the Warsong!\"" },
      { "say", "The ancestors love a warrior's fury, {pal}! Watch them guide it!", "ROAR" },
      { "emote", "howls a war cry of the old clans and drops into a wild stance." },
    },
  },
  Tauren = {
    honorable = {
      { "emote", "grips the weapon with white knuckles and takes a long, shaking breath. \"Rage is a river. The Earth Mother taught me not to drown in it. Not today.\"" },
      { "emote", "lowers the head, and the horns shine in the light. \"I do not like this stance. But sometimes the Mother's children must be fierce.\"" },
      { "say", "Slow to anger, terrible when roused, say the Bloodhoof. Let none test the second half." },
    },
    boisterous = {
      { "emote", "snorts steam, paws the ground, and sets the horns toward the horizon. \"RRRAAAH! Now I am angry! Everyone get out of the way!\"", "ROAR" },
      { "emote", "throws the head back and bellows at the clouds. \"No more shield! No more patience! Only fury! And maybe a snack from the Bloodhoof!\"" },
      { "say", "Berserker! Where is the nearest harpy, quilboar, or centaur I can break?" },
    },
    mystic = {
      { "emote", "lets the eyes burn red and the breath come out in clouds. \"A storm lives in the chest of every tauren. Today I open the door.\"" },
      { "emote", "stomps once, and the plains answer with a low rumble. \"Fury is only fear that has found its voice.\"" },
      { "say", "Beware the quiet ones, for they have thunder saved up like the plains before rain." },
    },
    cunning = {
      { "emote", "lets the stance slide into a lean, wild lunge, a smile too wide for the muzzle. \"Berserker Stance. They think I have lost control. Let them think it, {pal}.\"" },
      { "emote", "rolls the shoulders and lets the eyes burn red with calculated fury, horns lowered." },
      { "say", "Rage is a tool. A tauren holds it by the handle and lets the enemy have the blade." },
    },
    grim = {
      { "emote", "lets the stance fall away and a red fury take the eyes, the horns lowering. \"Berserker Stance. Stay out of the way.\"" },
      { "emote", "grinds both hooves into the dirt, nostrils flaring." },
      { "say", "The shu'halo are slow to anger. When the rage takes me, I stop being kind. Be glad you are not on the other side." },
    },
    jovial = {
      { "emote", "shakes all over, puffs both cheeks, stamps a hoof, and bellows with a giant happy snarl. \"Berserker Stance! Rrrrr! I am fierce! Look how fierce I am! Rrrrr!\"" },
      { "emote", "whirls a weapon and whoops in sheer, delighted fury, horns waggling." },
      { "say", "Time to see a tauren in a rage! It is a lot like a tauren in a good mood, only with more flailing!" },
    },
    spiritual = {
      { "emote", "lets the fury rise like a summer storm and bellows to the sky. \"Earth Mother, forgive what comes next!\"" },
      { "say", "Even the Earth Mother has storms, {pal}! I am one of them!", "ROAR" },
      { "emote", "stamps both hooves and drops into a wild, furious stance." },
    },
  },
  Scourge = {
    honorable = {
      { "emote", "lets the old cold rage rise, and the stance sharpens. \"I do not enjoy this. I do it because I must, and I do it well. The Lich King taught me the rest.\"" },
      { "say", "Fury is a weapon like any other. I hold it, rather than it holding me. The Scourge held me once." },
      { "emote", "squares up, grim, and the eyes flare green in the dead face. \"Stand clear. I will answer for what comes.\"" },
    },
    boisterous = {
      { "emote", "whoops, flips the jaw up in a skull-grin, and spins in a whirl of rust. \"BERSERKER! I AM ANGRY AND ALSO VERY LOUD!\"", "ROAR" },
      { "say", "Reckless! Furious! Several bones loose! Perfect!" },
      { "emote", "froths at the jaw, which produces nothing but dust, and keeps swinging. \"RAAAH!\"" },
    },
    mystic = {
      { "emote", "lets the green glow in the eyes boil, as though a hundred dead voices were shouting at once. \"I hear them all. They want only one thing. I give it.\"" },
      { "say", "Rage is only grief with its eyes open. The Forsaken have a full measure of both." },
      { "emote", "trembles, the shadow around the dead body flaring red at the edges." },
    },
    cunning = {
      { "emote", "loosens the grip and the smile turns feral. \"Berserker. The Apothecary accountants will complain about the damage later.\"" },
      { "say", "A little recklessness, a lot of profit. I cannot die twice, so do not stand near me." },
      { "emote", "rolls the stitched head and lets dead eyes flicker red." },
    },
    grim = {
      { "emote", "drops the guard and lets the fury take the hollow chest. \"No fear. No pain. No heartbeat. Come.\"" },
      { "say", "Rage is all that is left of the living. I keep it." },
      { "emote", "grinds the teeth and the jaw clicks, savage and silent." },
    },
    jovial = {
      { "emote", "bursts into a wild, whooping rage, ribs rattling. \"BERSERK! Whee! Hit me, I do not feel a thing!\"" },
      { "say", "Rage mode! I will get so mad my grave bandages will come loose!", "ROAR" },
      { "emote", "stomps and beats the hollow ribs, which gong like a drum." },
    },
    spiritual = {
      { "emote", "lets the cold fury rise and bows once to the dark. \"Shadow, forgive what comes next.\"" },
      { "say", "The Shadow lends me fury, {pal}! I have nothing left to lose!", "ROAR" },
      { "emote", "rattles a wild cry and drops into a furious stance." },
    },
  },
  Skyborne = {
    honorable = {
      { "emote", "breathes out a long, trembling breath and lets the rage rise, held on a short leash like a storm in a jar. \"I keep the fury on a chain. Today I loosen it, and I will answer for it.\"" },
      { "say", "There is a gale in every Skyborne heart, {pal}. This is the one I do not often let out." },
      { "emote", "sets the jaw, tightens both fists, and the eyes brighten like lightning in a storm cloud." },
    },
    boisterous = {
      { "emote", "lets out a wordless roar and punches the sky, feathers flying like a hurricane. \"RAAAAAH! This is the part where I stop being polite!\"", "ROAR" },
      { "say", "FURY! RAGE! OTHER LOUD WORDS! Stand back, {pal}, I am about to become a weather event!", "FLEX" },
      { "emote", "stomps in a circle, snorting, and tears a small tree from the earth for no reason, and a cloud of feathers rises." },
    },
    mystic = {
      { "emote", "closes the eyes, and a sharp wind rises around the warrior, crackling with something old. \"The wind spirits are lost, and the wind in me is furious. Hear it.\"" },
      { "say", "Rage is only grief with a sharper edge, {pal}. Today I let it cut." },
      { "emote", "opens the eyes, and they burn like dawn through storm clouds." },
    },
    cunning = {
      { "emote", "lets the rage show, sudden and bright, like a mask dropping. \"Berserker Stance. I was being polite, but I ran out. Even the wind has a limit.\"" },
      { "emote", "grins wide, eyes gleaming, and rolls both shoulders, feathers bristling. \"Reckless is just a plan with fewer details.\"" },
      { "say", "They expected a scholar of the High Order. Now they see the other side of the bill." },
    },
    grim = {
      { "emote", "grits the teeth as the red fury rises, feathers bristling in the wind. \"Berserker Stance. No defense. Only the kill.\"" },
      { "emote", "roars once, low and raw, the feathers bristling. \"Let it burn. Let it end.\"" },
      { "say", "Rage is all I have left since the wind spirits fell silent. I will spend it well." },
    },
    jovial = {
      { "emote", "whoops and starts swinging wildly, laughing the whole time, feathers flying. \"Berserker Stance! Whee! I cannot stop! Please clear a path!\"", "ROAR" },
      { "emote", "stomps and spins, red-faced and delighted. \"Fury! Marvelous fury! Even a gale cannot match it! Anybody want to dance?\"" },
      { "say", "Smash, smash, smash! I do apologize in advance, as a Skyborne guest of the Horde!" },
    },
    spiritual = {
      { "emote", "lets the fury rise like a storm over Skywall. \"Winds, forgive what comes next!\"" },
      { "say", "Even the gentlest wind can become a storm, {pal}! Watch!", "ROAR" },
      { "emote", "cries out like a gale and drops into a wild, furious stance." },
    },
  },
}

-- --------------------------------------------------------- Cross-Race Banter --
-- Optional ~35% chance cross-race RP banter (RpLines.BANTER_CHANCE) on social situations, taunt, water and buffs.
-- Keyed by speakerRace ("troll", "orc", "tauren", "undead", "skyborne", "any") -> targetRace -> banter kind
-- ("hello", "bye", "thanks", "yw", "sorry", "laugh", "yes", "no", "grats", "taunt", "buff", "water"). Written in plain words with
-- {tokens} and %t so RpVoices.make shapes each line in the speaker's own race words and accent strength.
RL.BANTER = {
  troll = {
    undead = {
      hello = {
        { "say", "Still holding all those bones together, %t? Good to see you!", "WAVE" },
        { "emote", "taps a tusk and grins at %t. \"Ah, my favorite walking skeleton! Keeping the jaw wired on tight, {pal}?\"", "CHUCKLE" },
        { "say", "Hey %t! Looking remarkably fresh for someone who crawled out of a crypt!", "WAVE" },
      },
      bye = {
        { "say", "Walk careful, %t! Try not to leave a kneecap on the road!", "WAVE" },
        { "emote", "waves a long arm at %t, grinning. \"Stay out of the graveyards, {pal} -- Bwonsamdi is still looking for you!\"", "CHUCKLE" },
      },
      thanks = {
        { "say", "Many thanks, %t! For someone with no pulse, you have got a real good heart!", "THANK" },
        { "emote", "claps %t gently on the shoulder, careful not to rattle a rib. \"I owe you one, {pal}. Solid work!\"", "NOD" },
      },
      yw = {
        { "say", "No problem at all, %t! Keep those bones moving and we are even!", "CHUCKLE" },
        { "say", "Anytime, %t! A troll always looks out for a dry-boned guildmate!", "WAVE" },
      },
      sorry = {
        { "say", "My bad, %t! Hope I did not knock a rib loose there!" },
        { "emote", "winces and pats %t on the arm. \"Ah, tough break, {pal}. At least you cannot die twice!\"", "NO" },
      },
      laugh = {
        { "say", "Careful, %t! Laugh too hard and that jaw is going to drop right off!", "LAUGH" },
        { "emote", "cackles and points at %t. \"Ha! Even the Undercity has a sense of humor!\"", "LAUGH" },
      },
      yes = {
        { "say", "Yes, %t! Just keep all your bones moving the same direction, {pal}!", "NOD" },
        { "say", "Aye, %t! Deal -- as long as no plague flasks are involved!", "NOD" },
      },
      no = {
        { "say", "No way, %t! Even Bwonsamdi is shaking the head at that one!", "NO" },
        { "say", "Nope, %t! That sounds like an Undercity trap if I ever heard one!", "NO" },
      },
      grats = {
        { "say", "Grats, %t! Not bad at all for a pile of bones and attitude!", "CHEER" },
        { "say", "Way to go, %t! Making the Dark Lady and {folk} proud today!", "APPLAUD" },
      },
      buff = {
        { "say", "A little magic to keep those bones rattling right, %t!", "CHUCKLE" },
        { "emote", "weaves a bright blessing over %t. \"There you go, {pal} -- should keep the dust off your skull!\"", "NOD" },
        { "say", "Fresh arcane for a cold skull, %t! Think sharp!", "CHUCKLE", "mage" },
      },
      water = {
        { "say", "Cold water for you, %t -- though I have no idea where it goes with no stomach!", "LAUGH" },
        { "say", "Drink up, %t! Try not to let it leak right through those ribs!", "CHUCKLE" },
      },
    },
    tauren = {
      hello = {
        { "say", "Walking tall as ever, %t -- watch those horns in the doorway!", "WAVE" },
        { "emote", "tilts the head way back to grin up at %t. \"Hey there, {pal}! How is the weather up by those horns?\"", "WAVE" },
        { "say", "Good to see you, %t! Always feels safer with a walking mountain on our side!", "CHEER" },
      },
      bye = {
        { "say", "Easy on the rope bridges, %t! Walk with the Earth Mother and {spirits}!", "WAVE" },
        { "say", "Later, %t! Keep those hooves out of trouble till next time!", "SALUTE" },
      },
      thanks = {
        { "say", "Big thanks for a big friend, %t! You are worth a whole herd of kodo!", "THANK" },
        { "emote", "beams up at %t and bows the tusks. \"Appreciate it, {pal}! Just do not hug me too hard!\"", "BOW" },
      },
      yw = {
        { "say", "No worries, %t! Happy to help out the tallest {pal} in the room!", "WAVE" },
        { "say", "Anytime, %t! Consider it thanks for blocking the wind for the rest of us!", "CHUCKLE" },
      },
      sorry = {
        { "say", "My bad, %t! Good thing it takes a lot more than that to rattle a tauren!" },
        { "say", "Ah, rough break, %t! May the Earth Mother send kinder grass your way!", "BOW" },
      },
      laugh = {
        { "say", "Haha! Careful laughing like that, %t, you are going to start a stampede!", "LAUGH" },
        { "emote", "grins up at %t, chuckling. \"Nothing shakes the dust off Durotar like a tauren belly laugh!\"", "LAUGH" },
      },
      yes = {
        { "say", "Aye, %t! Who am I to argue with horns that big?", "NOD" },
        { "say", "Yes indeed, %t! Lead on, my tall {pal}!", "NOD" },
      },
      no = {
        { "say", "Nope, %t! Not even a whole herd of kodo could push me into that!", "NO" },
        { "say", "Nah, %t! Keep those hooves pointed somewhere safer, {pal}!", "NO" },
      },
      grats = {
        { "say", "Grats, %t! Thunder Bluff is going to need a bigger totem for that one!", "CHEER" },
        { "say", "Well earned, %t! A proud day for the tribes and the whole guild!", "APPLAUD" },
      },
      buff = {
        { "say", "Big head means more room for the arcane, %t!", "CHUCKLE", "mage" },
        { "say", "Takes extra magic to cover shoulders that wide, %t! Enjoy!", "CHUCKLE" },
        { "emote", "reaches up high to drape a shimmering blessing over %t. \"There you go, {pal} -- shiny from hoof to horn!\"", "NOD" },
      },
      water = {
        { "say", "Conjured a whole barrel for you, %t -- a cup is barely a sip for a tauren!", "LAUGH" },
        { "say", "Drink up, %t! Cold water straight from the arcane, Thunder Bluff sized!", "CHEER" },
      },
    },
    orc = {
      hello = {
        { "say", "Throm-Ka, %t! Looking ready to smash something before breakfast!", "WAVE" },
        { "emote", "grins, tusks gleaming, and nods to %t. \"Hey %t! Good tusks, {pal}, though mine are still longer!\"", "CHUCKLE" },
        { "say", "Well met, %t! Keeping Orgrimmar loud as ever?", "SALUTE" },
      },
      bye = {
        { "say", "Lok'tar, %t! Leave a few Alliance standing for the rest of us!", "SALUTE" },
        { "say", "Later, %t! Do not let the peons talk you into extra shifts!", "WAVE" },
      },
      thanks = {
        { "say", "Dabu, %t! Orcs and trolls together, nothing stops us!", "THANK" },
        { "say", "Much obliged, %t! Next round of grog at the Broken Tusk is on me!", "CHEER" },
      },
      yw = {
        { "say", "No problem, %t! Just remember who had your back when the loot drops!", "CHUCKLE" },
        { "say", "Zug zug, %t! Happy to lend a hand to a proper orc!", "NOD" },
      },
      sorry = {
        { "say", "My bad, %t! Easy on the axe, {pal}, I am on your side!" },
        { "say", "Rough break, %t! Shake it off -- nothing keeps an orc down for long!", "NOD" },
      },
      laugh = {
        { "say", "Careful, %t, laugh any harder and you are going to scare the peons!", "LAUGH" },
        { "emote", "laughs along with %t, tusks flashing. \"Ha! Now THAT is an Orgrimmar-sized laugh!\"", "LAUGH" },
      },
      yes = {
        { "say", "Zug zug, %t! Count this troll right in!", "NOD" },
        { "say", "Aye, %t! Orc plan, troll style -- let us roll!", "NOD" },
      },
      no = {
        { "say", "Nope, %t! That sounds like a great way to get flattened in Durotar!", "NO" },
        { "say", "No way, %t! Even an orc has to admit that is wild!", "NO" },
      },
      grats = {
        { "say", "Lok'tar, %t! Now that is a victory worth roaring about in Grommash Hold!", "CHEER" },
        { "say", "Grats, %t! Strength, honor, and shiny new bragging rights!", "APPLAUD" },
      },
      buff = {
        { "say", "A little brains to go with all that orc brawn, %t!", "CHUCKLE", "mage" },
        { "say", "Got you covered, %t! Go out there and hit something twice as hard!", "FLEX" },
        { "emote", "flicks a bright spark of magic onto %t. \"There, {pal} -- shiny enough for the Warchief!\"", "NOD" },
      },
      water = {
        { "say", "It is not grog, %t, but this cold water keeps you fighting longer!", "CHUCKLE" },
        { "say", "Drink up, %t! Clear water to wash down all that Durotar dust!", "WAVE" },
      },
    },
    troll = {
      hello = {
        { "say", "Hey %t! Always good to see proper Darkspear tusks on the road!", "WAVE" },
        { "emote", "touches two fingers to a tusk and beams at %t. \"Look at those fine tusks, {pal}! Da loa sent good company!\"", "WAVE" },
      },
      bye = {
        { "say", "Stay away from the voodoo, %t -- well, most of it anyway!", "CHUCKLE" },
        { "say", "Walk with {spirits}, %t! Save me a spot by the fire in Sen'jin!", "WAVE" },
      },
      thanks = {
        { "say", "Big thanks, %t! Darkspear always have each other's backs!", "THANK" },
        { "say", "Appreciate it, %t! Da loa smile when trolls help trolls!", "BOW" },
      },
      yw = {
        { "say", "No worries, %t! That is just the Darkspear way, {pal}!", "WAVE" },
        { "say", "Anytime, %t! Us trolls have to stick together out here!", "CHUCKLE" },
      },
      sorry = {
        { "say", "My bad, %t! Blame it on bad juju, {pal}!" },
        { "say", "Ah, rough break, %t! Da loa owe you a lucky roll after that one!", "NO" },
      },
      laugh = {
        { "say", "Hahaha! Nobody laughs like a troll, %t! They heard us back on the Echo Isles!", "LAUGH" },
        { "emote", "cackles with %t, tusks gleaming. \"Too good, {pal}! Best juju is a good laugh!\"", "LAUGH" },
      },
      yes = {
        { "say", "Aye, %t! Da loa and I are both nodding yes on that one!", "NOD" },
        { "say", "Yes, %t! Darkspear minds think alike, {pal}!", "NOD" },
      },
      no = {
        { "say", "Nah, %t! Bad juju all over that idea, {pal}!", "NO" },
        { "say", "Nope, %t! Even Sen'jin would tell us to skip that one!", "NO" },
      },
      grats = {
        { "say", "Grats, %t! Da loa are grinning wide at you today, {pal}!", "CHEER" },
        { "say", "Way to go, %t! Finest troll in the guild, right after me!", "LAUGH" },
      },
      buff = {
        { "say", "Fresh juju for a fellow troll, %t! Da loa approve!", "CHUCKLE" },
        { "say", "Got your back, %t! Nothing beats good Darkspear magic!", "NOD" },
      },
      water = {
        { "say", "Cold water for a fellow troll, %t! Almost as refreshing as Echo Isles rain!", "WAVE" },
        { "say", "Drink up, %t! Keep that mojo flowing!", "CHUCKLE" },
      },
    },
    skyborne = {
      hello = {
        { "say", "Nice landing, %t! Good to see you down on solid dirt with the rest of us!", "WAVE" },
        { "emote", "glances skyward, then grins at %t. \"Hey %t! Keep those feathers dry down here in Durotar!\"", "WAVE" },
      },
      bye = {
        { "say", "Fair winds, %t! Try not to drop any feathers on my head on the way up!", "WAVE" },
        { "say", "Fly safe, %t! Come visit us ground-walkers again soon!", "CHUCKLE" },
      },
      thanks = {
        { "say", "Many thanks, %t! That Skyborne breeze came right on time!", "THANK" },
        { "say", "Appreciate it, %t! Worth your weight in sky-feathers!", "BOW" },
      },
      yw = {
        { "say", "No problem, %t! Anytime a Skyborne needs a hand down in the dust!", "WAVE" },
        { "say", "Happy to help, %t! Keep soaring high for the guild!", "NOD" },
      },
      sorry = {
        { "say", "My bad, %t! Hope I did not ruffle any feathers there!" },
        { "say", "Tough break, %t! Better winds ahead, {pal}!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Careful, %t, laugh any harder and you are going to shed half your feathers!", "LAUGH" },
        { "say", "Good one, %t! Even up on Zephras Isle they do not joke that sharp!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Fair winds and a solid plan, {pal}!", "NOD" },
        { "say", "Aye, %t! You take the sky, I will hold the ground!", "NOD" },
      },
      no = {
        { "say", "Nope, %t! I do not have wings to bail out of that one!", "NO" },
        { "say", "Nah, %t! That idea does not fly down here in the dust!", "NO" },
      },
      grats = {
        { "say", "Grats, %t! Sky-high work, {pal}!", "CHEER" },
        { "say", "Well earned, %t! Making Zephras Isle and the Horde proud!", "APPLAUD" },
      },
      buff = {
        { "say", "A little extra wind under those wings, %t!", "CHUCKLE" },
        { "say", "Got you buffed, %t! Should keep your feathers glowing bright!", "NOD" },
      },
      water = {
        { "say", "Fresh water, %t! Straight from the clouds, practically!", "CHUCKLE" },
        { "say", "Drink up, %t! Flying works up a thirst, right?", "WAVE" },
      },
    },
  },

  orc = {
    troll = {
      hello = {
        { "say", "Throm-Ka, %t! Good to see a Darkspear with tusks sharp and ready!", "SALUTE" },
        { "emote", "claps %t on the arm with a grin. \"Well met, {pal}! Keep that voodoo pointed at the enemy!\"", "WAVE" },
      },
      bye = {
        { "say", "Strength and honor, %t! Walk with your loa and come back swinging!", "SALUTE" },
        { "say", "Lok'tar, %t! Do not let the jungle keep you away from the fight!", "WAVE" },
      },
      thanks = {
        { "say", "Dabu, %t! The Darkspear never let the clans down!", "THANK" },
        { "say", "Well done, %t! Orcs and trolls make the finest warband in Azeroth!", "CHEER" },
      },
      yw = {
        { "say", "Think nothing of it, %t! Darkspear kin always get first help!", "NOD" },
        { "say", "Anytime, %t! Just save some of that good juju for the next brawl!", "CHUCKLE" },
      },
      sorry = {
        { "say", "My fault, %t! An orc owns a mistake, even to a cheeky troll!", "NOD" },
        { "say", "Rough blow, %t! Shake it off -- Darkspear are tougher than that!", "SALUTE" },
      },
      laugh = {
        { "say", "Haha! Careful, %t, grin any wider and those tusks will poke somebody's eye out!", "LAUGH" },
        { "say", "Ha! A troll's laugh could wake the ancestors in Nagrand, %t!", "LAUGH" },
      },
      yes = {
        { "say", "Zug zug, %t! Good thinking for a Darkspear!", "NOD" },
        { "say", "Aye, %t! Point that voodoo forward and let us go!", "NOD" },
      },
      no = {
        { "say", "No, %t! Keep that wild jungle idea to yourself!", "NO" },
        { "say", "Not happening, %t! Even a cheeky troll cannot talk me into that!", "NO" },
      },
      grats = {
        { "say", "Lok'tar, %t! A proud haul for the Darkspear!", "CHEER" },
        { "say", "Well earned, %t! That deserves a drumbeat in Sen'jin and Orgrimmar alike!", "APPLAUD" },
      },
      buff = {
        { "say", "Take this blessing, %t -- goes well with your Darkspear juju!", "NOD" },
        { "say", "Fortified and ready, %t! Show them what a troll can do!", "FLEX" },
      },
      water = {
        { "say", "Cold water, %t! Not quite rum from the Isles, but it fills the mana!", "CHUCKLE" },
        { "say", "Drink up, %t! Stay sharp for the fight!", "NOD" },
      },
    },
    tauren = {
      hello = {
        { "say", "Throm-Ka, %t! Nothing steadies a warband like a tauren at the front!", "SALUTE" },
        { "say", "Well met, %t! Your horns still cast the biggest shadow in Durotar!", "WAVE" },
      },
      bye = {
        { "say", "Walk with honor, %t! May the plains stay green under your hooves!", "SALUTE" },
        { "say", "Lok'tar, %t! Watch the low doorways on your way out!", "CHUCKLE" },
      },
      thanks = {
        { "say", "Dabu, %t! You hit like a charging kodo and help like true kin!", "THANK" },
        { "say", "My thanks, %t! Orgrimmar stands taller with the shu'halo beside us!", "BOW" },
      },
      yw = {
        { "say", "Nothing to it, %t! Glad to have a mountain watching my flank!", "NOD" },
        { "say", "Anytime, %t! Between us, the Alliance does not stand a chance!", "FLEX" },
      },
      sorry = {
        { "say", "My bad, %t! Even an orc has to step careful around hooves that size!" },
        { "say", "Hard luck, %t! Stand firm like the mesas of Mulgore!", "NOD" },
      },
      laugh = {
        { "say", "BWAHA! Careful, %t, you laugh any louder and the roofs in Orgrimmar will rattle!", "LAUGH" },
        { "say", "Ha! Good to hear a tauren bellowing with mirth instead of war, %t!", "LAUGH" },
      },
      yes = {
        { "say", "Aye, %t! Solid as a Thunder Bluff mesa!", "NOD" },
        { "say", "Yes, %t! When a tauren nods, an orc charges!", "NOD" },
      },
      no = {
        { "say", "No, %t! Even your broad shoulders cannot carry that plan!", "NO" },
        { "say", "Not this time, %t! Pick a fight we can win cleanly!", "NO" },
      },
      grats = {
        { "say", "Lok'tar, %t! A mighty triumph for Thunder Bluff!", "CHEER" },
        { "say", "Well earned, %t! Worthy of the Great Hunt!", "APPLAUD" },
      },
      buff = {
        { "say", "Extra power for a mighty tauren, %t! Go flatten something!", "FLEX" },
        { "say", "Blessing on you, %t! As if you were not tough enough already!", "CHUCKLE" },
      },
      water = {
        { "say", "Here is a bucket of cold water, %t -- a flask seemed insulting!", "LAUGH" },
        { "say", "Drink deep, %t! Ready for the next charge!", "NOD" },
      },
    },
    undead = {
      hello = {
        { "say", "Throm-Ka, %t! Still standing without a heartbeat -- I respect the grit!", "SALUTE" },
        { "say", "Well met, %t! Just keep the plague flasks corked near my boar roast!", "CHUCKLE" },
      },
      bye = {
        { "say", "Lok'tar, %t! Keep those bones intact till the next battle!", "SALUTE" },
        { "say", "Go well, %t! Give the Scarlets hell for me!", "WAVE" },
      },
      thanks = {
        { "say", "Dabu, %t! Cold hands, fierce ally -- I will fight beside you any day!", "THANK" },
        { "say", "My thanks, %t! The Forsaken know how to get things done!", "NOD" },
      },
      yw = {
        { "say", "No need for thanks, %t! Horde stands together, living or dead!", "SALUTE" },
        { "say", "Anytime, %t! Just do not try any apothecary tonics on me in return!", "CHUCKLE" },
      },
      sorry = {
        { "say", "My bad, %t! Did not mean to chip an elbow there!" },
        { "say", "Tough break, %t! Good thing the Forsaken are too stubborn to stay down!", "NOD" },
      },
      laugh = {
        { "say", "Ha! That rattling Forsaken laugh gets me every time, %t!", "LAUGH" },
        { "say", "BWAHA! Careful, %t, do not shake a jawbone loose!", "LAUGH" },
      },
      yes = {
        { "say", "Aye, %t! Cold plan, sharp edge -- I am in!", "NOD" },
        { "say", "Yes, %t! Just keep the blight downwind of me!", "NOD" },
      },
      no = {
        { "say", "No, %t! That sounds like apothecary trouble!", "NO" },
        { "say", "Not a chance, %t! Orcs still need our pulse!", "NO" },
      },
      grats = {
        { "say", "Lok'tar, %t! Victory for the Forsaken and the Horde!", "CHEER" },
        { "say", "Well done, %t! Even the dead earn glory today!", "APPLAUD" },
      },
      buff = {
        { "say", "A blessing to stiffen those bones for battle, %t!", "NOD" },
        { "say", "Power to you, %t! Go show them what the Forsaken can do!", "FLEX" },
      },
      water = {
        { "say", "Cold water, %t! No clue how a Forsaken drinks it, so I will not ask!", "CHUCKLE" },
        { "say", "Here you go, %t! Wash down that grave dust!", "WAVE" },
      },
    },
    orc = {
      hello = {
        { "say", "Throm-Ka, %t! Now there is a proper orc face I can trust in a brawl!", "SALUTE" },
        { "say", "Lok'tar, %t! Ready to earn some scars today?", "FLEX" },
      },
      bye = {
        { "say", "Strength and honor, %t! May the ancestors guard your axe!", "SALUTE" },
        { "say", "Lok'tar ogar, %t! Save me the biggest boar leg at the fire!", "WAVE" },
      },
      thanks = {
        { "say", "Dabu, %t! Blood and thunder, that was clean work!", "THANK" },
        { "say", "My thanks, %t! True honor of the clans right there!", "SALUTE" },
      },
      yw = {
        { "say", "Zug zug, %t! Clans look after their own!", "NOD" },
        { "say", "Think nothing of it, %t! Just hit the next enemy twice as hard!", "FLEX" },
      },
      sorry = {
        { "say", "My fault, %t! Next mug of grog is on me!", "NOD" },
        { "say", "Hard break, %t! Orcs do not fold -- we swing harder!", "SALUTE" },
      },
      laugh = {
        { "say", "BWAHAHA! That is how an orc laughs, %t! Shake the dust off Durotar!", "LAUGH" },
        { "say", "Ha! Good one, %t! Even Grommash Hold would crack a grin at that!", "LAUGH" },
      },
      yes = {
        { "say", "Zug zug, %t! Spoken like a true warrior of Orgrimmar!", "NOD" },
        { "say", "Aye, %t! Lok'tar -- count my axe in!", "NOD" },
      },
      no = {
        { "say", "No, %t! Not even a peon would sign up for that!", "NO" },
        { "say", "Hard no, %t! Save that stubbornness for the Alliance!", "NO" },
      },
      grats = {
        { "say", "Lok'tar ogar, %t! Glory to your name and your clan!", "CHEER" },
        { "say", "Well earned, %t! Raise a mug for a true warrior of Orgrimmar!", "APPLAUD" },
      },
      buff = {
        { "say", "Strength on top of orc strength, %t! Unstoppable!", "FLEX" },
        { "say", "Here is a blessing for a fellow orc, %t! Go smash them!", "NOD" },
      },
      water = {
        { "say", "Water for now, %t -- grog comes after the boss falls!", "CHUCKLE" },
        { "say", "Drink up, %t! Durotar heat dries out even the toughest orc!", "WAVE" },
      },
    },
    skyborne = {
      hello = {
        { "say", "Throm-Ka, %t! Good to see the sky folk landing with the warband!", "SALUTE" },
        { "say", "Well met, %t! Got a good view of the Alliance from up there?", "WAVE" },
      },
      bye = {
        { "say", "Fair winds and sharp strikes, %t!", "SALUTE" },
        { "say", "Lok'tar, %t! Watch the wind currents over Orgrimmar!", "WAVE" },
      },
      thanks = {
        { "say", "Dabu, %t! Fast as a storm wind, as always!", "THANK" },
        { "say", "My thanks, %t! The Horde is stronger with the Skyborne in it!", "NOD" },
      },
      yw = {
        { "say", "Zug zug, %t! Anytime a wingmate needs solid ground!", "NOD" },
        { "say", "Happy to help, %t! Keep those winds at our back!", "WAVE" },
      },
      sorry = {
        { "say", "My bad, %t! Orcs are heavy-footed, did not mean to scatter your feathers!" },
        { "say", "Tough break, %t! Even a storm clears eventually!", "NOD" },
      },
      laugh = {
        { "say", "Ha! You Skyborne have sharper jokes than I expected, %t!", "LAUGH" },
        { "say", "BWAHA! Careful, %t, my laugh might blow you right back to Zephras Isle!", "LAUGH" },
      },
      yes = {
        { "say", "Aye, %t! Good eye from up in the clouds!", "NOD" },
        { "say", "Zug zug, %t! You scout the sky, I will smash the gate!", "NOD" },
      },
      no = {
        { "say", "No, %t! Orcs do not glide out of bad ideas!", "NO" },
        { "say", "Not happening, %t! Keep your feet on the ground for this one!", "NO" },
      },
      grats = {
        { "say", "Lok'tar, %t! A high-flying victory!", "CHEER" },
        { "say", "Well earned, %t! Even the warriors of Orgrimmar salute that!", "APPLAUD" },
      },
      buff = {
        { "say", "A little iron to go with those swift feathers, %t!", "FLEX" },
        { "say", "Blessed and battle-ready, %t! Strike like lightning!", "NOD" },
      },
      water = {
        { "say", "Cold water, %t! Good for a long glide across the Barrens!", "WAVE" },
        { "say", "Drink up, %t! Keep that wind magic flowing!", "CHUCKLE" },
      },
    },
  },

  tauren = {
    troll = {
      hello = {
        { "say", "Greetings, %t! Walk easy down there, my swift Darkspear friend!", "WAVE" },
        { "emote", "lowers the horned head with a warm grin at %t. \"An'she shines on you, {pal}! How are the loa treating you?\"", "BOW" },
      },
      bye = {
        { "say", "Walk with the Earth Mother and your loa, %t!", "WAVE" },
        { "say", "Go gently, %t! Try not to outrun your own shadow!", "CHUCKLE" },
      },
      thanks = {
        { "say", "My deepest thanks, %t! Swift hands and a generous spirit!", "THANK" },
        { "say", "Bless you, %t! The Darkspear are always welcome at our fire!", "BOW" },
      },
      yw = {
        { "say", "You are most welcome, %t! Always glad to lend a broad shoulder!", "NOD" },
        { "say", "Think nothing of it, %t! The Earth Mother smiles on friends who share!", "WAVE" },
      },
      sorry = {
        { "say", "Forgive me, %t! A tauren forgets how much room hooves take!", "BOW" },
        { "say", "My apologies, %t. May the loa bring kinder fortune next turn!", "NO" },
      },
      laugh = {
        { "say", "Haha! Your laugh is bright as a jungle drum, %t!", "LAUGH" },
        { "emote", "chuckles deeply, horns bobbing at %t. \"Always a joy to share a jest with a Darkspear!\"", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Wise words from a swift Darkspear friend!", "NOD" },
        { "say", "Aye, %t! My hooves and your loa agree!", "NOD" },
      },
      no = {
        { "say", "No, %t. Slow down, my nimble friend -- that trail is too steep!", "NO" },
        { "say", "I must say no, %t. Even good juju cannot save that plan!", "NO" },
      },
      grats = {
        { "say", "Blessings and grats, %t! The Echo Isles would sing for that!", "CHEER" },
        { "say", "Well earned, %t! Your loa must be proud today!", "APPLAUD" },
      },
      buff = {
        { "say", "May this blessing walk lightly with you, %t!", "NOD" },
        { "say", "A sturdy ward for a nimble troll, %t! Stay safe out there!", "BOW" },
      },
      water = {
        { "say", "Cool water for the road, %t! Pure as Mulgore spring rain!", "WAVE" },
        { "say", "Drink well, %t! Keeps the spirit calm and the magic strong!", "NOD" },
      },
    },
    orc = {
      hello = {
        { "say", "Greetings, %t! May the plains lend calm to your fierce orc heart!", "BOW" },
        { "say", "Well met, %t! Always good to stand beside a steadfast clan warrior!", "WAVE" },
      },
      bye = {
        { "say", "Strength and peace to you, %t! Walk with the Earth Mother!", "BOW" },
        { "say", "Go well, %t! Do not pick a fight with every rock on the road!", "CHUCKLE" },
      },
      thanks = {
        { "say", "My warm thanks, %t! The bond of orcs and tauren holds true!", "THANK" },
        { "say", "I am in your debt, %t! A worthy deed of honor!", "BOW" },
      },
      yw = {
        { "say", "Freely given, %t! What are horns and hooves for if not helping kin?", "NOD" },
        { "say", "You are welcome, %t! Stand strong for the Horde!", "SALUTE" },
      },
      sorry = {
        { "say", "Forgive me, %t! No offense meant to a proud warrior of Orgrimmar!", "BOW" },
        { "say", "A hard turn, %t. Breathe deep -- the storm always passes!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Nothing shakes the Barrens like an orc and a tauren laughing together, %t!", "LAUGH" },
        { "say", "Heh! Good to hear that fierce voice turned to laughter, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! A bold orc call, and I stand beside you!", "NOD" },
        { "say", "Agreed, %t! May the plains and Orgrimmar march as one!", "NOD" },
      },
      no = {
        { "say", "No, %t. Breathe deep -- not every wall needs an orc forehead!", "NO" },
        { "say", "I decline, %t. Even a tauren knows when to step around a boulder!", "NO" },
      },
      grats = {
        { "say", "Well earned, %t! A deed worthy of song in Grommash Hold!", "CHEER" },
        { "say", "Blessings on your triumph, %t! Honor to your clan!", "APPLAUD" },
      },
      buff = {
        { "say", "May the Earth Mother steady your arm, %t!", "NOD" },
        { "say", "A strong blessing for an orc who never backs down, %t!", "BOW" },
      },
      water = {
        { "say", "Cool water, %t! Even the fiercest orc needs more than grog!", "CHUCKLE" },
        { "say", "Drink freely, %t! May it cool the heat of Durotar!", "WAVE" },
      },
    },
    undead = {
      hello = {
        { "say", "Greetings, %t! Even beneath a cold moon, you are welcome at my fire!", "BOW" },
        { "say", "Well met, %t! Walk carefully -- I promise to watch where my hooves fall!", "CHUCKLE" },
      },
      bye = {
        { "say", "Go gently into the shadows, %t! May peace find you on the road!", "WAVE" },
        { "say", "Farewell, %t! Keep those bones safe from the Scarlets!", "BOW" },
      },
      thanks = {
        { "say", "My gratitude, %t! The Forsaken show more kindness than the world believes!", "THANK" },
        { "say", "Thank you, %t! The Earth Mother remembers every good deed!", "BOW" },
      },
      yw = {
        { "say", "Gladly done, %t! Every ally in the Horde deserves care!", "NOD" },
        { "say", "You are welcome, %t! Just keep your bones out from under my hooves!", "CHUCKLE" },
      },
      sorry = {
        { "say", "Forgive me, %t! I hope I did not jostle anything loose!", "BOW" },
        { "say", "I am sorry, %t. Even a long road takes a kinder turn in time.", "NO" },
      },
      laugh = {
        { "say", "Haha! Dry as autumn leaves, %t, and twice as sharp!", "LAUGH" },
        { "say", "Heh! A Forsaken jest always catches me off guard, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t. Sharp counsel from the Undercity -- I agree!", "NOD" },
        { "say", "Aye, %t! Just keep your bones clear while I charge in!", "NOD" },
      },
      no = {
        { "say", "No, %t. The Earth Mother whispers caution on that one!", "NO" },
        { "say", "I must decline, %t. That path smells too much of the crypt!", "NO" },
      },
      grats = {
        { "say", "Well earned, %t! Even the Undercity has reason to cheer today!", "CHEER" },
        { "say", "Blessings on your victory, %t! Unbroken as ever!", "APPLAUD" },
      },
      buff = {
        { "say", "A gentle blessing for weary bones, %t! Stand strong!", "BOW" },
        { "say", "May this magic guard you well, %t -- even the Forsaken deserve warmth!", "NOD" },
      },
      water = {
        { "say", "Fresh water, %t! Take it for the magic, even if you never feel thirst!", "CHUCKLE" },
        { "say", "Cool water for you, %t! Better than Undercity slime, I promise!", "LAUGH" },
      },
    },
    tauren = {
      hello = {
        { "say", "An'she shine upon you, %t! Always peace in seeing another shu'halo!", "BOW" },
        { "emote", "dips the horns respectfully to %t. \"Well met, kindred! Two tauren means twice the calm -- and half the doorway!\"", "CHUCKLE" },
      },
      bye = {
        { "say", "Walk with the Earth Mother, %t! May the wind carry you back to Thunder Bluff!", "WAVE" },
        { "say", "Go gently, %t! Save a quiet bench on Spirit Rise for me!", "BOW" },
      },
      thanks = {
        { "say", "My deepest gratitude, %t! True heart of the tribes!", "THANK" },
        { "say", "Bless you, %t! The Earth Mother smiles on kindred who help each other!", "BOW" },
      },
      yw = {
        { "say", "Freely given, %t! Between shu'halo, no debt is ever heavy!", "NOD" },
        { "say", "You are welcome, %t! May the grass stay sweet beneath your hooves!", "BOW" },
      },
      sorry = {
        { "say", "Forgive me, %t! Too many horns in one narrow trail!" },
        { "say", "My apologies, %t. May Mu'sha bring calmer skies tonight!", "BOW" },
      },
      laugh = {
        { "say", "Haha! A proper Mulgore belly laugh, %t! The mesas are echoing!", "LAUGH" },
        { "say", "Heh! Nothing warmer than sharing mirth with kindred, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Two shu'halo agreeing means the road is true!", "NOD" },
        { "say", "Aye, %t! May the Earth Mother bless our accord!", "NOD" },
      },
      no = {
        { "say", "No, %t. Calm skies call for a wiser turn, kindred.", "NO" },
        { "say", "Not today, %t. Even Thunder Bluff's elders would shake their horns at that!", "NO" },
      },
      grats = {
        { "say", "Blessings on you, %t! A proud hour for the Bloodhoof and all tribes!", "CHEER" },
        { "say", "Well earned, %t! Worthy of a new carving on the totem!", "APPLAUD" },
      },
      buff = {
        { "say", "May the Earth Mother's strength walk with you, %t!", "BOW" },
        { "say", "A stout blessing for stout horns, %t!", "NOD" },
      },
      water = {
        { "say", "Cool spring water for kindred, %t! Drink your fill!", "WAVE" },
        { "say", "Fresh water, %t! Plenty enough for a proper tauren thirst!", "CHUCKLE" },
      },
    },
    skyborne = {
      hello = {
        { "say", "Greetings, %t! Thunder Bluff's mesas welcome those who ride the high wind!", "BOW" },
        { "say", "Well met, %t! Earth and sky meet nicely when we travel together!", "WAVE" },
      },
      bye = {
        { "say", "Fair winds carry you home, %t! Visit Thunder Bluff's bridges anytime!", "WAVE" },
        { "say", "Walk -- or glide -- with the Earth Mother, %t!", "CHUCKLE" },
      },
      thanks = {
        { "say", "My warm thanks, %t! Gentle as a breeze over Mulgore!", "THANK" },
        { "say", "Bless you, %t! The wind spirits sent a fine ally!", "BOW" },
      },
      yw = {
        { "say", "Gladly given, %t! May the wind stay kind beneath your feet!", "NOD" },
        { "say", "You are welcome, %t! Always a perch for you on Thunder Bluff!", "WAVE" },
      },
      sorry = {
        { "say", "Forgive me, %t! I move like a boulder beside one who moves like the wind!", "BOW" },
        { "say", "A rough gust, %t. Calmer skies will find you soon!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Light as a feather and twice as clever, %t!", "LAUGH" },
        { "say", "Heh! Even the wind over the mesas carries your mirth, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Earth and sky agree on this one!", "NOD" },
        { "say", "Aye, %t! Clear sight from the high wind -- lead on!", "NOD" },
      },
      no = {
        { "say", "No, %t. Hooves do not land as softly as feathers!", "NO" },
        { "say", "I must say no, %t. Let us wait for calmer winds!", "NO" },
      },
      grats = {
        { "say", "Blessings and grats, %t! Soaring higher every day!", "CHEER" },
        { "say", "Well earned, %t! The sky and plains both celebrate you!", "APPLAUD" },
      },
      buff = {
        { "say", "The steady earth to anchor your swift winds, %t!", "BOW" },
        { "say", "May this blessing keep your wings light and your heart steady, %t!", "NOD" },
      },
      water = {
        { "say", "Clear water from the high springs, %t! Refreshing as cloud-mist!", "WAVE" },
        { "say", "Drink up, %t! Good for long flights over the plains!", "NOD" },
      },
    },
  },

  undead = {
    tauren = {
      hello = {
        { "say", "Greetings, %t. Do kindly watch where you put those hooves -- my ribs are fragile.", "WAVE" },
        { "emote", "tilts a pale jaw way up at %t. \"Well met, {pal}. Always reassuring to have a walking fortress nearby.\"", "NOD" },
      },
      bye = {
        { "say", "Until next time, %t. Do try not to flatten anyone on the way back to the Bluff.", "WAVE" },
        { "say", "Farewell, %t. Mind the bridges -- and the ceilings.", "CHUCKLE" },
      },
      thanks = {
        { "say", "Appreciate the help, %t -- and thank you for not stepping on me.", "THANK" },
        { "say", "My gratitude, %t. You are surprisingly gentle for someone the size of a crypt door.", "BOW" },
      },
      yw = {
        { "say", "Think nothing of it, %t. Just keep standing between me and the big cleaves.", "CHUCKLE" },
        { "say", "You are welcome, %t. Even a mountain needs a quiet favor now and then.", "NOD" },
      },
      sorry = {
        { "say", "My apologies, %t. I would offer you my heart in remorse, if I still had one.", "BOW" },
        { "say", "Unfortunate, %t. Still, you have far more hide to shrug it off than I do." },
      },
      laugh = {
        { "say", "Heh! Careful with that thunderous laugh, %t -- you are rattling my fillings!", "CHUCKLE" },
        { "say", "Hah! A genuinely good joke, %t. Nearly shook a shoulder blade loose!", "LAUGH" },
      },
      yes = {
        { "say", "Yes, %t. Hard to argue with a walking fortress.", "NOD" },
        { "say", "Agreed, %t. Lead on -- I will stay well clear of your hooves.", "NOD" },
      },
      no = {
        { "say", "No, %t. My ribs will not survive that particular plan.", "NO" },
        { "say", "I decline, %t. Try pitching that to someone with thicker hide.", "NO" },
      },
      grats = {
        { "say", "My grim congratulations, %t. Thunder Bluff can carve another giant stick for that.", "APPLAUD" },
        { "say", "Well earned, %t. Impressive, even to one who has seen the grave.", "CHEER" },
      },
      buff = {
        { "say", "A touch of magic for those massive shoulders, %t. Takes twice the effort, you know.", "CHUCKLE" },
        { "say", "There, %t -- fortified from horns to hooves. Do put it to bloody use.", "NOD" },
      },
      water = {
        { "say", "Fresh water, %t. I conjured extra -- you look like you drink by the trough.", "CHUCKLE" },
        { "say", "Drink up, %t. Guaranteed free of Undercity alchemy.", "LAUGH" },
      },
    },
    troll = {
      hello = {
        { "say", "Greetings, %t. Bwonsamdi and I still have an understanding -- no need to introduce us.", "WAVE" },
        { "say", "Well met, %t. Good posture, sharp tusks, lively pulse. Quite refreshing.", "NOD" },
      },
      bye = {
        { "say", "Until the grave, %t -- which for you is hopefully a long while off.", "WAVE" },
        { "say", "Farewell, %t. Keep your voodoo clear of my stitches.", "CHUCKLE" },
      },
      thanks = {
        { "say", "My thanks, %t. Darkspear resourcefulness never disappoints.", "THANK" },
        { "say", "Much obliged, %t. I will leave a good word in the Undercity ledger for you.", "BOW" },
      },
      yw = {
        { "say", "You are welcome, %t. Do not mention it to the loa -- they keep tabs.", "CHUCKLE" },
        { "say", "Gladly done, %t. A dry favor for a lively friend.", "NOD" },
      },
      sorry = {
        { "say", "My apologies, %t. Blame the cold fingers.", "BOW" },
        { "say", "Rough break, %t. Still breathing, though, which puts you ahead of me." },
      },
      laugh = {
        { "say", "Heh! That troll cackle is almost as eerie as Tirisfal at midnight, %t.", "CHUCKLE" },
        { "say", "Hah! Well played, %t. Even a dead throat had to laugh at that.", "LAUGH" },
      },
      yes = {
        { "say", "Yes, %t. Clever enough, even for a Darkspear.", "NOD" },
        { "say", "Agreed, %t. Just leave the voodoo out of my stitches.", "NOD" },
      },
      no = {
        { "say", "No, %t. Bwonsamdi can keep waiting -- I am not walking into that.", "NO" },
        { "say", "Hard pass, %t. Too reckless even for someone already dead.", "NO" },
      },
      grats = {
        { "say", "My congratulations, %t. Clearly the loa favor you today.", "APPLAUD" },
        { "say", "Well done, %t. Worthy of a feast -- though I will skip the fish.", "CHEER" },
      },
      buff = {
        { "say", "A fresh enchantment, %t. Cleaner than voodoo, I promise.", "CHUCKLE" },
        { "say", "There you go, %t. Keep that lively pulse beating a while longer.", "NOD" },
      },
      water = {
        { "say", "Cold water, %t. No plague, no juju, just frost.", "CHUCKLE" },
        { "say", "Drink up, %t. Living folk seem terribly fond of staying hydrated.", "WAVE" },
      },
    },
    orc = {
      hello = {
        { "say", "Greetings, %t. Still all muscle and shouting, I see. Good.", "WAVE" },
        { "say", "Well met, %t. Try not to clap me on the back -- I just had the spine stitched.", "CHUCKLE" },
      },
      bye = {
        { "say", "Strength and honor, %t. Try not to join the Forsaken ahead of schedule.", "SALUTE" },
        { "say", "Until next time, %t. Leave a few corpses intact for the apothecaries.", "CHUCKLE" },
      },
      thanks = {
        { "say", "My thanks, %t. Blunt, effective, and thoroughly orcish.", "THANK" },
        { "say", "Appreciate it, %t. You make a fine shield wall for the rest of us.", "BOW" },
      },
      yw = {
        { "say", "You are welcome, %t. Consider it an investment in our survival.", "NOD" },
        { "say", "Think nothing of it, %t. Just point that axe at someone deserving.", "CHUCKLE" },
      },
      sorry = {
        { "say", "My apologies, %t. Keep the axe holstered, please.", "BOW" },
        { "say", "Tough turn, %t. Fortunately, orcs heal better than I do.", "NOD" },
      },
      laugh = {
        { "say", "Heh! Easy with that roar, %t -- you nearly shook dust out of my ribs.", "CHUCKLE" },
        { "say", "Hah! Sharp wit for a green brute, %t. I approve.", "LAUGH" },
      },
      yes = {
        { "say", "Yes, %t. Direct, brutal, and effective. I am in.", "NOD" },
        { "say", "Agreed, %t. You smash the front, I will handle the ugly part.", "NOD" },
      },
      no = {
        { "say", "No, %t. Pure orcish impulse -- let us try thinking first.", "NO" },
        { "say", "I must decline, %t. I like my spine intact.", "NO" },
      },
      grats = {
        { "say", "My grim congratulations, %t. Orgrimmar will hear of that.", "APPLAUD" },
        { "say", "Well earned, %t. Victory suits the Horde.", "CHEER" },
      },
      buff = {
        { "say", "A little arcane edge for all that orcish fury, %t.", "CHUCKLE" },
        { "say", "Fortified, %t. Go break something expensive.", "NOD" },
      },
      water = {
        { "say", "Cold water, %t. Slightly less lethal than orcish grog.", "CHUCKLE" },
        { "say", "Drink up, %t. You living types dry out so easily in Durotar.", "WAVE" },
      },
    },
    undead = {
      hello = {
        { "say", "Greetings, %t. Looking wonderfully pale today -- new embalming oil?", "WAVE" },
        { "say", "Well met, %t. Always a pleasure to meet someone else who appreciates quiet crypts.", "BOW" },
      },
      bye = {
        { "say", "Dark Lady watch over you, %t. Keep the stitches tight.", "SALUTE" },
        { "say", "Until the next waking, %t. Mind the Scarlets.", "WAVE" },
      },
      thanks = {
        { "say", "My thanks, %t. Trust a fellow Forsaken to get the job done cleanly.", "THANK" },
        { "say", "Much obliged, %t. I owe you a fresh spool of suture thread.", "CHUCKLE" },
      },
      yw = {
        { "say", "Of course, %t. The dead must look after their own.", "NOD" },
        { "say", "Think nothing of it, %t. What is a favor among corpses?", "CHUCKLE" },
      },
      sorry = {
        { "say", "My apologies, %t. Happens to the stiffest joints.", "BOW" },
        { "say", "Rough turn, %t. Still, we have survived far worse than this.", "NOD" },
      },
      laugh = {
        { "say", "Heh! Mind your jaw, %t -- I am barely holding mine on!", "CHUCKLE" },
        { "say", "Hah! Gallows humor at its finest, %t.", "LAUGH" },
      },
      yes = {
        { "say", "Yes, %t. Dark Lady knows we see eye to eye on this.", "NOD" },
        { "say", "Agreed, %t. Nothing beats proper Forsaken pragmatism.", "NOD" },
      },
      no = {
        { "say", "No, %t. Even the Royal Apothecary Society would reject that draft.", "NO" },
        { "say", "I think not, %t. We did not climb out of the grave for bad ideas.", "NO" },
      },
      grats = {
        { "say", "Victory for the Forsaken, %t! Splendid work.", "CHEER" },
        { "say", "Well earned, %t. The Dark Lady would nod at that.", "APPLAUD" },
      },
      buff = {
        { "say", "A little Shadow-friendly reinforcement for those bones, %t.", "NOD" },
        { "say", "There you go, %t. Should keep you in one piece all raid.", "CHUCKLE" },
      },
      water = {
        { "say", "Cold water, %t. No idea why we still drink it, yet here we are.", "CHUCKLE" },
        { "say", "Pure conjured water, %t -- tastes far better than Tirisfal rain.", "WAVE" },
      },
    },
    skyborne = {
      hello = {
        { "say", "Greetings, %t. You look awfully breezy for someone standing next to a corpse.", "WAVE" },
        { "say", "Well met, %t. Do try not to blow my loose bits away when you land.", "CHUCKLE" },
      },
      bye = {
        { "say", "Fair winds, %t. Try to stay downwind of me next time.", "WAVE" },
        { "say", "Farewell, %t. Enjoy the thin air up there.", "NOD" },
      },
      thanks = {
        { "say", "My thanks, %t. Swift as a draft through a crypt.", "THANK" },
        { "say", "Appreciate it, %t. Clean, quiet, and graceful work.", "BOW" },
      },
      yw = {
        { "say", "You are welcome, %t. Consider it a gift from the grounded to the airborne.", "CHUCKLE" },
        { "say", "Think nothing of it, %t. Keep those wings sharp.", "NOD" },
      },
      sorry = {
        { "say", "My apologies, %t. I hope the grave dust did not dull your feathers.", "BOW" },
        { "say", "Unfortunate, %t. Even the best gliders hit a downdraft.", "NOD" },
      },
      laugh = {
        { "say", "Heh! Quite the breeze of wit you carry, %t.", "CHUCKLE" },
        { "say", "Hah! Almost makes me wish I still had lungs to laugh properly, %t.", "LAUGH" },
      },
      yes = {
        { "say", "Yes, %t. Crisp and sensible -- very unlike the usual windbags.", "NOD" },
        { "say", "Agreed, %t. You take the high road, I will take the quiet one.", "NOD" },
      },
      no = {
        { "say", "No, %t. Sounds like a lovely plan for someone who can fly away.", "NO" },
        { "say", "I decline, %t. Too airy for my taste.", "NO" },
      },
      grats = {
        { "say", "My congratulations, %t. Sky-high results, as you folk say.", "APPLAUD" },
        { "say", "Well done, %t. Even from down here, that looked impressive.", "CHEER" },
      },
      buff = {
        { "say", "A ward to keep the wind at your back and arrows out of your feathers, %t.", "NOD" },
        { "say", "There, %t. Fly smart out there.", "CHUCKLE" },
      },
      water = {
        { "say", "Fresh water, %t. Light as cloud-dew, zero alchemy.", "WAVE" },
        { "say", "Drink up, %t. Long flights dry out the living.", "CHUCKLE" },
      },
    },
  },

  skyborne = {
    troll = {
      hello = {
        { "say", "Fair winds, %t! Always a delight to land beside a Darkspear grin!", "WAVE" },
        { "say", "Greetings, %t! Your tusks are almost as striking as Valanaar's spires!", "CHUCKLE" },
      },
      bye = {
        { "say", "May the loa and the winds keep your road light, %t!", "WAVE" },
        { "say", "Until we meet again, %t! Stay clear of bad juju!", "BOW" },
      },
      thanks = {
        { "say", "Many thanks, %t! Darkspear hospitality is second to none!", "THANK" },
        { "say", "I owe you a tailwind, %t! Fine work!", "BOW" },
      },
      yw = {
        { "say", "Gladly done, %t! Anytime a troll needs a breeze of help!", "WAVE" },
        { "say", "Think nothing of it, %t! Friends of the Horde share the sky!", "NOD" },
      },
      sorry = {
        { "say", "Forgive me, %t! I am still learning how to walk instead of glide!" },
        { "say", "Tough break, %t! May kinder winds carry your next roll!", "NOD" },
      },
      laugh = {
        { "say", "Haha! That Darkspear laugh could lift a skycutter, %t!", "LAUGH" },
        { "say", "Hehe! Good one, %t! Even the standing stones would chuckle at that!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Clear as dawn over the Echo Isles!", "NOD" },
        { "say", "Aye, %t! The winds and the loa both say go!", "NOD" },
      },
      no = {
        { "say", "No, %t! That juju feels like a nasty headwind!", "NO" },
        { "say", "I must pass, %t! Better wait for calmer skies!", "NO" },
      },
      grats = {
        { "say", "Well flown, %t! Da loa and the winds both applaud you!", "CHEER" },
        { "say", "Grats, %t! Bright work for the Darkspear!", "APPLAUD" },
      },
      buff = {
        { "say", "A crisp gust of magic to pair with your voodoo, %t!", "NOD" },
        { "say", "May this blessing keep your steps swift as the wind, %t!", "WAVE" },
      },
      water = {
        { "say", "Cool water, %t! Fresh as mountain rain!", "WAVE" },
        { "say", "Drink up, %t! Keeps the Darkspear spirit soaring!", "CHUCKLE" },
      },
    },
    orc = {
      hello = {
        { "say", "Fair winds, %t! I can hear an orc greeting from three clouds up!", "WAVE" },
        { "say", "Greetings, %t! Good to have Orgrimmar's finest anchored right beside me!", "SALUTE" },
      },
      bye = {
        { "say", "Strength, honor, and clear skies, %t!", "SALUTE" },
        { "say", "Ride the wind, %t -- or charge straight through it, orc style!", "CHUCKLE" },
      },
      thanks = {
        { "say", "My warm thanks, %t! Sturdy as the walls of Orgrimmar!", "THANK" },
        { "say", "Well struck, %t! Glad you are on our side of the storm!", "BOW" },
      },
      yw = {
        { "say", "You are welcome, %t! The sky always watches over the front line!", "NOD" },
        { "say", "Anytime, %t! Just spare my feathers on the celebratory shoulder-claps!", "CHUCKLE" },
      },
      sorry = {
        { "say", "Forgive me, %t! Caught an awkward crosswind there!" },
        { "say", "Rough break, %t! Stand strong -- no gale bends an orc!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Careful, %t, an orc laugh like that could scatter my feathers!", "LAUGH" },
        { "say", "Heh! Bold as thunder, %t! Love it!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Bold as Orgrimmar -- I am right behind you!", "NOD" },
        { "say", "Aye, %t! Storm and steel together!", "NOD" },
      },
      no = {
        { "say", "No, %t! That looks like a head-on collision with a cliff!", "NO" },
        { "say", "Not today, %t! Let us try a smarter angle of attack!", "NO" },
      },
      grats = {
        { "say", "Well flown and well fought, %t! Glory to Orgrimmar!", "CHEER" },
        { "say", "Grats, %t! Even from Zephras Isle we can admire that feat!", "APPLAUD" },
      },
      buff = {
        { "say", "Swift winds to sharpen your strike, %t!", "NOD" },
        { "say", "Blessed and light on your feet, %t -- go shatter their line!", "CHEER" },
      },
      water = {
        { "say", "Fresh conjured water, %t! Cooler than the red sands of Durotar!", "WAVE" },
        { "say", "Drink up, %t! Even thunder needs rain!", "CHUCKLE" },
      },
    },
    tauren = {
      hello = {
        { "say", "Fair winds, %t! You are practically tall enough to visit Zephras without a skycutter!", "WAVE" },
        { "say", "Greetings, %t! Thunder Bluff always feels closest to home!", "BOW" },
      },
      bye = {
        { "say", "Walk with the Earth Mother and gentle breezes, %t!", "WAVE" },
        { "say", "Farewell, %t! Give the high mesas my regards!", "BOW" },
      },
      thanks = {
        { "say", "My gratitude, %t! Steady as the great mesas of Mulgore!", "THANK" },
        { "say", "Bless you, %t! Earth and sky work best together!", "BOW" },
      },
      yw = {
        { "say", "Gladly done, %t! Always an honor to aid the shu'halo!", "NOD" },
        { "say", "You are welcome, %t! May An'she warm every step!", "WAVE" },
      },
      sorry = {
        { "say", "My apologies, %t! Even the wind bumps into a mountain now and then!" },
        { "say", "A hard gust, %t. Calmer skies ahead!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Your laugh rolls like warm summer thunder over the plains, %t!", "LAUGH" },
        { "say", "Heh! Always a gentle joy to laugh with a tauren, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Steady as Thunder Bluff itself!", "NOD" },
        { "say", "Aye, %t! Earth and sky in full agreement!", "NOD" },
      },
      no = {
        { "say", "No, %t. Even from up here, that trail looks rocky!", "NO" },
        { "say", "I decline, %t. Let us find a smoother crossing!", "NO" },
      },
      grats = {
        { "say", "Well flown, %t! Thunder Bluff shines brighter for it!", "CHEER" },
        { "say", "Grats, %t! A tall triumph for a tall friend!", "APPLAUD" },
      },
      buff = {
        { "say", "High-altitude magic for the tallest ally in the Horde, %t!", "CHUCKLE" },
        { "say", "May the four winds guard every horn and hoof, %t!", "BOW" },
      },
      water = {
        { "say", "Plenty of cool water for you, %t! Fresh as Thunder Bluff mist!", "WAVE" },
        { "say", "Drink deep, %t! Worthy of the plains!", "NOD" },
      },
    },
    undead = {
      hello = {
        { "say", "Fair winds, %t! I promise not to glide too close and knock anything loose!", "WAVE" },
        { "say", "Greetings, %t! You Forsaken have a chill sharper than the high peaks!", "CHUCKLE" },
      },
      bye = {
        { "say", "Go safely, %t! May the shadows stay calm around you!", "WAVE" },
        { "say", "Farewell, %t! Keep those bones dry till next we meet!", "NOD" },
      },
      thanks = {
        { "say", "My thanks, %t! Crisp, clever, and right on cue!", "THANK" },
        { "say", "Appreciate it, %t! The Forsaken are far better company than rumor claims!", "BOW" },
      },
      yw = {
        { "say", "You are welcome, %t! A breath of fresh air, literally!", "CHUCKLE" },
        { "say", "Gladly done, %t! Anytime you need a tailwind!", "NOD" },
      },
      sorry = {
        { "say", "My apologies, %t! Did not mean to blow dust into those sockets!" },
        { "say", "Tough break, %t. Better skies -- or quieter crypts -- ahead!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Dry as winter wind, %t! You got me!", "LAUGH" },
        { "say", "Hehe! A Forsaken wit cuts cleaner than a gale, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Sharp call from the shadows -- count me in!", "NOD" },
        { "say", "Agreed, %t! Just keep your potions sealed while we move!", "NOD" },
      },
      no = {
        { "say", "No, %t! That plan smells far too much like Undercity alchemy!", "NO" },
        { "say", "Hard pass, %t! I prefer my air fresh and my pulse steady!", "NO" },
      },
      grats = {
        { "say", "Well flown, %t! Even the Undercity deserves a cheer today!", "CHEER" },
        { "say", "Grats, %t! Unbroken and unstoppable!", "APPLAUD" },
      },
      buff = {
        { "say", "A crisp blessing to brace those bones against the storm, %t!", "NOD" },
        { "say", "Winds at your back, %t -- gently, so nothing rattles off!", "CHUCKLE" },
      },
      water = {
        { "say", "Pure cloud-water, %t! No strange Undercity aftertaste!", "CHUCKLE" },
        { "say", "Here you go, %t! Refreshing, pulse or no pulse!", "WAVE" },
      },
    },
    skyborne = {
      hello = {
        { "say", "Fair winds, %t! Nothing beats spotting familiar feathers below the clouds!", "WAVE" },
        { "say", "Greetings, %t! How is the air treating you down in the lowlands?", "CHUCKLE" },
      },
      bye = {
        { "say", "Ride the storm, %t! Meet you above the clouds!", "WAVE" },
        { "say", "Fair winds, %t! Save a perch at Valanaar!", "BOW" },
      },
      thanks = {
        { "say", "Many thanks, %t! True grace of Zephras Isle!", "THANK" },
        { "say", "Blessed be the winds for a wingmate like you, %t!", "BOW" },
      },
      yw = {
        { "say", "Always, %t! Skyborne watch each other's wings!", "NOD" },
        { "say", "Think nothing of it, %t! Smooth gliding ahead!", "WAVE" },
      },
      sorry = {
        { "say", "My apologies, %t! Crossed our wingtips there!" },
        { "say", "Rough downdraft, %t. We will catch the next thermal!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Bright as dawn over Skywall, %t!", "LAUGH" },
        { "say", "Hehe! Careful, %t, you will have us both laughing right off the ledge!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Fair winds and true aim, wingmate!", "NOD" },
        { "say", "Aye, %t! Zephras Isle could not have said it better!", "NOD" },
      },
      no = {
        { "say", "No, %t! That looks like a downdraft waiting to happen!", "NO" },
        { "say", "Nope, %t! Let us circle back and pick a cleaner thermal!", "NO" },
      },
      grats = {
        { "say", "Well flown, %t! Valanaar would raise a banner for that!", "CHEER" },
        { "say", "Grats, %t! Soaring above the rest!", "APPLAUD" },
      },
      buff = {
        { "say", "Tailwinds and bright magic for a fellow Skyborne, %t!", "NOD" },
        { "say", "There you go, %t! Keep the storm singing!", "WAVE" },
      },
      water = {
        { "say", "Dew from the high clouds, %t! Drink up!", "WAVE" },
        { "say", "Fresh water for a fellow wingmate, %t!", "CHUCKLE" },
      },
    },
  },

  -- Universal fallbacks: Horde -> Alliance (taunt + fun cross-faction social) and plain-race speakers -> Horde.
  any = {
    gnome = {
      taunt = {
        { "say", "Down here, %t! Almost tripped over you!", "LAUGH" },
        { "emote", "squints hard at the grass around %t. \"Wait -- is that a gnome, or did a squirrel steal a dagger?\"", "POINT" },
        { "say", "Careful waving that toothpick, %t, you might nick my ankle!", "CHICKEN" },
      },
      hello = {
        { "say", "Whoa, almost stepped on you, %t! Greetings down there!", "WAVE" },
        { "say", "Hello, %t! Do not worry, I have sharp eyes for ankle-high company!", "CHUCKLE" },
      },
      laugh = {
        { "say", "Haha! Big laugh for such a tiny package, %t!", "LAUGH" },
        { "say", "Hehe! Care to repeat that from a step-stool, %t?", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Big nod for a tiny tinker!", "NOD" },
        { "say", "Aye, %t! Even down there, you make good sense!", "NOD" },
      },
      no = {
        { "say", "No, %t! Not even if you build a clockwork gizmo for it!", "NO" },
        { "say", "Nope, %t! That plan sounds half-pint at best!", "NO" },
      },
      bye = {
        { "say", "Watch the tall grass on your way out, %t!", "WAVE" },
        { "say", "So long, %t! Do not get lost under a pebble!", "CHUCKLE" },
      },
    },
    human = {
      taunt = {
        { "say", "Still polishing that Stormwind tin can, %t? Let me dent it for you!", "FLEX" },
        { "emote", "yawns dramatically at %t. \"Oh look, another Stormwind hero. How original.\"", "LAUGH" },
        { "say", "Run back to Goldshire, %t, before you scratch that shiny armor!", "CHICKEN" },
      },
      hello = {
        { "say", "Well met, %t! A long way from Stormwind's cobblestones, are you not?", "WAVE" },
        { "say", "Greetings, %t! Keep your sword sheathed and we might get along!", "NOD" },
      },
      laugh = {
        { "say", "Ha! Did not know Stormwind taught jokes that good, %t!", "LAUGH" },
        { "say", "Heh! Not bad for a human, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Fair enough, even for a Stormwind banner!", "NOD" },
        { "say", "Aye, %t! We can agree on that much!", "NOD" },
      },
      no = {
        { "say", "No, %t! Save that pitch for the Stormwind keeps!", "NO" },
        { "say", "Nope, %t! Not buying what Goldshire is selling!", "NO" },
      },
      bye = {
        { "say", "Safe road back to Stormwind, %t!", "WAVE" },
        { "say", "Farewell, %t! Try not to trip over your own cape!", "CHUCKLE" },
      },
    },
    dwarf = {
      taunt = {
        { "say", "Careful, %t, if I knock you down you will roll all the way back to Ironforge!", "LAUGH" },
        { "emote", "points at %t and grins wide. \"Nice beard, {pal} -- makes a great handle!\"", "POINT" },
        { "say", "Put down the ale mug and swing, %t -- if you can reach!", "FLEX" },
      },
      hello = {
        { "say", "Greetings, %t! Smells like Ironforge ale and gunpowder -- I respect it!", "WAVE" },
        { "say", "Well met, %t! That is a mighty fine beard you are hauling around!", "NOD" },
      },
      laugh = {
        { "say", "Haha! Even a dwarf belly laugh is hard to beat, %t!", "LAUGH" },
        { "say", "Heh! Careful, %t, you are going to spill your stout!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Solid as Ironforge stone!", "NOD" },
        { "say", "Aye, %t! Raise an ale mug to that!", "NOD" },
      },
      no = {
        { "say", "No, %t! Not for all the stout in Dun Morogh!", "NO" },
        { "say", "Nope, %t! That idea is stubbier than your boots!", "NO" },
      },
      bye = {
        { "say", "Keep your feet on the ground -- not that you have much choice, %t!", "WAVE" },
        { "say", "Farewell, %t! Save a barrel of Ironforge stout for a truce!", "CHUCKLE" },
      },
    },
    nightelf = {
      taunt = {
        { "say", "Ten thousand years of brooding, %t, and THAT is your stance?", "LAUGH" },
        { "emote", "does a mocking little spin in front of %t. \"Ooh, look at me, I am doing a front-flip in the bushes!\"", "CHICKEN" },
        { "say", "Step out of the shadows, %t -- those ears give you away from a mile off!", "POINT" },
      },
      hello = {
        { "say", "Greetings, %t! Came down from the trees to see how the rest of us live?", "WAVE" },
        { "say", "Well met, %t! Careful those long ears do not catch on a branch!", "CHUCKLE" },
      },
      laugh = {
        { "say", "Ha! Wait -- did a night elf just crack a smile, %t? Mark the calendar!", "LAUGH" },
        { "say", "Heh! Ten thousand years and you still know a good jest, %t!", "CHUCKLE" },
      },
      yes = {
        { "say", "Yes, %t! Even under the moon, that makes plain sense!", "NOD" },
        { "say", "Aye, %t! Wise words from the high boughs!", "NOD" },
      },
      no = {
        { "say", "No, %t! Ten thousand years and still no on that one!", "NO" },
        { "say", "Nope, %t! Leave that plan back in the dark woods!", "NO" },
      },
      bye = {
        { "say", "Back to the moonlit woods with you, %t!", "WAVE" },
        { "say", "Farewell, %t! Try not to flip over any low ceilings!", "CHUCKLE" },
      },
    },
    troll = {
      hello = { { "say", "Well met, %t! Good to see Darkspear tusks on the road!", "WAVE" }, { "say", "Greetings, %t! May the loa keep you sharp!", "NOD" } },
      bye = { { "say", "Walk well, %t! Stay away from the bad voodoo!", "WAVE" }, { "say", "Until next time, %t!", "SALUTE" } },
      thanks = { { "say", "Many thanks, %t! Fine Darkspear work!", "THANK" }, { "say", "Appreciate it, %t!", "BOW" } },
      yw = { { "say", "No problem at all, %t!", "WAVE" }, { "say", "Anytime, %t! Good company deserves good aid!", "NOD" } },
      sorry = { { "say", "My bad, %t! Better juju next round!" }, { "say", "Forgive me, %t!", "BOW" } },
      laugh = { { "say", "Haha! Good one, %t! That troll wit never misses!", "LAUGH" }, { "say", "Heh! Classic Darkspear humor, %t!", "CHUCKLE" } },
      yes = { { "say", "Yes, %t! Good juju on that call!", "NOD" }, { "say", "Aye, %t! The Darkspear know their craft!", "NOD" } },
      no = { { "say", "No, %t! That smells like bad voodoo!", "NO" }, { "say", "Nope, %t! Count me out of that hex!", "NO" } },
      grats = { { "say", "Grats, %t! Da loa smile on you today!", "CHEER" }, { "say", "Well earned, %t!", "APPLAUD" } },
      taunt = { { "say", "All tusks and no bite, %t? Show me what the Darkspear got!", "FLEX" }, { "say", "Careful, %t, or I will tie those tusks in a bow!", "LAUGH" } },
      buff = { { "say", "A fresh blessing for a sharp troll, %t!", "NOD" }, { "say", "Got you covered, %t! Keep that mojo rolling!", "CHUCKLE" } },
      water = { { "say", "Cold water for you, %t! Stay refreshed!", "WAVE" }, { "say", "Drink up, %t!", "NOD" } },
    },
    orc = {
      hello = { { "say", "Throm-Ka, %t! Looking ready for a proper fight!", "SALUTE" }, { "say", "Well met, %t! Strength and honor!", "WAVE" } },
      bye = { { "say", "Lok'tar, %t! Safe roads and sharp blades!", "SALUTE" }, { "say", "Until the next brawl, %t!", "WAVE" } },
      thanks = { { "say", "Dabu, %t! Solid work!", "THANK" }, { "say", "My thanks, %t! True Horde grit!", "BOW" } },
      yw = { { "say", "Zug zug, %t! Happy to help!", "NOD" }, { "say", "Anytime, %t!", "WAVE" } },
      sorry = { { "say", "My apologies, %t! Put the axe down, friend!" }, { "say", "Rough break, %t! Shake it off!", "NOD" } },
      laugh = { { "say", "Haha! That orc laugh could wake Orgrimmar, %t!", "LAUGH" }, { "say", "Heh! Good one, %t!", "CHUCKLE" } },
      yes = { { "say", "Yes, %t! Zug zug -- I am with you!", "NOD" }, { "say", "Aye, %t! Spoken with true Horde grit!", "NOD" } },
      no = { { "say", "No, %t! Put that axe down and rethink it!", "NO" }, { "say", "Nope, %t! Even Orgrimmar's peons would pass on that!", "NO" } },
      grats = { { "say", "Lok'tar, %t! Well earned!", "CHEER" }, { "say", "Grats, %t! Honor to your name!", "APPLAUD" } },
      taunt = { { "say", "All roaring and no aim, %t? Come try me!", "FLEX" }, { "say", "Is that an orc warcry or did you stub a toe, %t?", "LAUGH" } },
      buff = { { "say", "Extra power for a fierce orc, %t!", "FLEX" }, { "say", "Got you buffed, %t! Go smash them!", "NOD" } },
      water = { { "say", "Cold water, %t -- save the grog for after!", "CHUCKLE" }, { "say", "Drink up, %t!", "WAVE" } },
    },
    tauren = {
      hello = { { "say", "Greetings, %t! Watch those horns in the doorway!", "WAVE" }, { "say", "Well met, %t! Always good to stand by a tauren!", "BOW" } },
      bye = { { "say", "Walk with the Earth Mother, %t!", "WAVE" }, { "say", "Easy on the rope bridges, %t!", "CHUCKLE" } },
      thanks = { { "say", "Big thanks for a big ally, %t!", "THANK" }, { "say", "My gratitude, %t!", "BOW" } },
      yw = { { "say", "You are welcome, %t!", "NOD" }, { "say", "Glad to help, %t!", "WAVE" } },
      sorry = { { "say", "My apologies, %t!", "BOW" }, { "say", "Tough break, %t! Stand tall as the mesas!", "NOD" } },
      laugh = { { "say", "Haha! Careful not to start a stampede with that laugh, %t!", "LAUGH" }, { "say", "Heh! Good humor, %t!", "CHUCKLE" } },
      yes = { { "say", "Yes, %t! Steady as Thunder Bluff's mesas!", "NOD" }, { "say", "Aye, %t! Wise counsel from a true tauren!", "NOD" } },
      no = { { "say", "No, %t! Even a kodo would balk at that!", "NO" }, { "say", "Nope, %t! Let us find steadier ground first!", "NO" } },
      grats = { { "say", "Grats, %t! Thunder Bluff will sing of it!", "CHEER" }, { "say", "Well earned, %t!", "APPLAUD" } },
      taunt = { { "say", "Big horns, slow swing -- come on then, %t!", "FLEX" }, { "say", "Watch those hooves, %t, I am faster than I look!", "LAUGH" } },
      buff = { { "say", "Takes extra magic for shoulders that wide, %t!", "CHUCKLE" }, { "say", "Blessed from hoof to horn, %t!", "NOD" } },
      water = { { "say", "A whole barrel of cold water for you, %t!", "LAUGH" }, { "say", "Drink deep, %t!", "WAVE" } },
    },
    undead = {
      hello = { { "say", "Still holding all those bones together, %t? Good to see you!", "WAVE" }, { "say", "Greetings, %t! Looking fresh out of the crypt!", "CHUCKLE" } },
      bye = { { "say", "Keep those bones intact, %t!", "WAVE" }, { "say", "Until next time, %t!", "NOD" } },
      thanks = { { "say", "Many thanks, %t! Sharp work!", "THANK" }, { "say", "Appreciate it, %t -- cold hands, warm help!", "BOW" } },
      yw = { { "say", "No problem, %t! Keep rattling on!", "CHUCKLE" }, { "say", "Anytime, %t!", "NOD" } },
      sorry = { { "say", "My bad, %t! Hope nothing rattled loose!" }, { "say", "Rough break, %t!", "NOD" } },
      laugh = { { "say", "Haha! Watch that jawbone, %t!", "LAUGH" }, { "say", "Heh! Dry as grave dust, %t!", "CHUCKLE" } },
      yes = { { "say", "Yes, %t! Sharp thinking from the Undercity!", "NOD" }, { "say", "Aye, %t! Dead certain on that one!", "NOD" } },
      no = { { "say", "No, %t! Keep that scheme in the crypt!", "NO" }, { "say", "Nope, %t! Not touching that brew with a ten-foot pole!", "NO" } },
      grats = { { "say", "Grats, %t! Victory for the Forsaken!", "CHEER" }, { "say", "Well earned, %t!", "APPLAUD" } },
      taunt = { { "say", "Careful swinging, %t, your arm might fly off!", "LAUGH" }, { "say", "Time to send those bones back to the dirt, %t!", "POINT" } },
      buff = { { "say", "A little magic to hold those bones together, %t!", "CHUCKLE" }, { "say", "Blessed and braced, %t!", "NOD" } },
      water = { { "say", "Cold water, %t -- no clue where it goes, though!", "CHUCKLE" }, { "say", "Drink up, %t!", "WAVE" } },
    },
    skyborne = {
      hello = { { "say", "Fair winds, %t! Good to see you on solid ground!", "WAVE" }, { "say", "Greetings, %t! Keep those feathers bright!", "NOD" } },
      bye = { { "say", "Fair winds and smooth skies, %t!", "WAVE" }, { "say", "Fly safe, %t!", "BOW" } },
      thanks = { { "say", "Many thanks, %t! Swift as the wind!", "THANK" }, { "say", "Appreciate it, %t!", "BOW" } },
      yw = { { "say", "You are welcome, %t! Keep soaring!", "WAVE" }, { "say", "Gladly done, %t!", "NOD" } },
      sorry = { { "say", "My bad, %t! Hope I did not ruffle any feathers!" }, { "say", "Better winds ahead, %t!", "NOD" } },
      laugh = { { "say", "Haha! Careful not to shed a feather laughing, %t!", "LAUGH" }, { "say", "Heh! Sharp as a high wind, %t!", "CHUCKLE" } },
      yes = { { "say", "Yes, %t! Fair winds and true sight!", "NOD" }, { "say", "Aye, %t! That plan will fly!", "NOD" } },
      no = { { "say", "No, %t! That plan will never get off the ground!", "NO" }, { "say", "Nope, %t! Better wait for calmer skies!", "NO" } },
      grats = { { "say", "Grats, %t! Sky-high work!", "CHEER" }, { "say", "Well flown, %t!", "APPLAUD" } },
      taunt = { { "say", "Time to clip those fancy feathers, %t!", "FLEX" }, { "say", "All wind and no thunder, %t? Let us see!", "LAUGH" } },
      buff = { { "say", "Extra tailwinds for you, %t!", "NOD" }, { "say", "Blessed and ready to soar, %t!", "WAVE" } },
      water = { { "say", "Cloud-fresh water for you, %t!", "WAVE" }, { "say", "Drink up, %t!", "CHUCKLE" } },
    },
  },
}

-- --------------------------------------------------- Shapeshift Form Banter --
-- RL.FORM_BANTER[formKey][kind] = { { "say" or "emote", text, anim }, ... }
-- Active animal/special form banter (~35% chance via R.next when targeting or smart-buffing a shifted Druid, Shaman,
-- or Shadow Priest), shaped in the speaker's own race words and accent via V.make. Takes priority over generic race
-- banter when shifted. Every line holds %t, is strictly gender-neutral, plain ASCII, valid R.ANIMS only, <= 253 bytes.
RL.FORM_BANTER = {
  bear = {
    hello = {
      { "say", "Easy with those claws, %t -- good to see a big fuzzy friend!", "WAVE" },
      { "say", "Greetings, %t! Looking mighty furry and ready to soak some hits!", "SALUTE" },
      { "emote", "reaches out carefully toward %t's big bear nose. \"Well met, {pal} -- no biting the casters!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Lumber on safely, %t -- save a nap for after the raid!", "WAVE" },
      { "say", "Farewell, %t! Watch out for honey traps on the road!", "CHUCKLE" },
    },
    thanks = {
      { "say", "Many thanks, %t! Nothing steadier than a bear holding the line!", "THANK" },
      { "say", "Appreciate it, %t! Thick fur and an even thicker heart!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Anything for our favorite overgrown furball!", "CHUCKLE" },
      { "say", "Gladly done, %t! Keep those paws swinging!", "NOD" },
    },
    sorry = {
      { "say", "My apologies, %t! Did not mean to poke the bear!" },
      { "say", "Rough turn, %t! Shake it off -- bears take hits harder than that!", "NOD" },
    },
    laugh = {
      { "say", "Haha! That bear growl almost sounded like a chuckle, %t!", "LAUGH" },
      { "say", "Heh! Careful laughing in bear form, %t, you are scaring the critters!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Solid as a charging bear -- I am right behind you!", "NOD" },
      { "say", "Agreed, %t! You take the first swipe, we follow!", "NOD" },
    },
    no = {
      { "say", "No, %t! Even thick bear hide will not save us from that!", "NO" },
      { "say", "I must decline, %t! Go hibernate on that idea first!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Worthy of the fiercest bear in Azeroth!", "CHEER" },
      { "say", "Well earned, %t! Let out a proper roar for that one!", "APPLAUD" },
    },
    taunt = {
      { "say", "Nice fur coat, %t! Going to look even better as a rug!", "LAUGH" },
      { "say", "All growl and clumsy paws, %t? Come swipe at me!", "FLEX" },
      { "emote", "waves a hand at %t like shooing a cub. \"Back to the woods, bear!\"", "CHICKEN" },
    },
    buff = {
      { "say", "Even a big bear needs a sharp head on those shoulders, %t!", "CHUCKLE" },
      { "say", "Extra magic under all that fur, %t -- go hold the line!", "NOD" },
      { "say", "Blessed from nose to claws, %t! Nothing gets past this bear!", "SALUTE" },
    },
    water = {
      { "say", "Cold water for a thirsty bear, %t -- no river-splashing needed!", "WAVE" },
      { "say", "Drink up, %t! Hard work being a wall of fur all day!", "CHUCKLE" },
    },
  },

  cat = {
    hello = {
      { "say", "Quiet paws, %t -- almost did not hear you sneaking up!", "WAVE" },
      { "say", "Greetings, %t! Claws sharp and whiskers twitching today?", "CHUCKLE" },
      { "emote", "jumps half a step as %t pads into view. \"Well met, {pal} -- try wearing a bell next time!\"", "LAUGH" },
    },
    bye = {
      { "say", "Prowl safely, %t -- land on all four paws!", "WAVE" },
      { "say", "Until next time, %t! Try not to nap in the sunbeams too long!", "CHUCKLE" },
    },
    thanks = {
      { "say", "Many thanks, %t! Quick as a pounce and twice as clean!", "THANK" },
      { "say", "Appreciate it, %t! Never underestimate sharp claws!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Keep those claws keen!", "NOD" },
      { "say", "Think nothing of it, %t! Good cats earn good favors!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apologies, %t! Did not mean to step on your tail!" },
      { "say", "Tough break, %t! Cats always land on their feet next round!", "NOD" },
    },
    laugh = {
      { "say", "Careful, %t, you are going to cough up a furball laughing like that!", "LAUGH" },
      { "say", "Haha! Never heard a cat purr and cackle at the same time, %t!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Sharp instincts -- lead the prowl!", "NOD" },
      { "say", "Agreed, %t! Swift, quiet, and right on target!", "NOD" },
    },
    no = {
      { "say", "No, %t! Curiosity gets even clever cats in trouble!", "NO" },
      { "say", "Pass, %t! That plan smells like a trap with catnip in it!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Cat got the cream -- well earned!", "CHEER" },
      { "say", "Clean pounce, %t! Worthy of a proud stretch!", "APPLAUD" },
    },
    taunt = {
      { "say", "Here kitty, kitty -- %t, come show me those little claws!", "CHICKEN" },
      { "say", "All hiss and no bite, %t? Wait till I pull out a ball of yarn!", "LAUGH" },
      { "emote", "points at %t and grins wide. \"Better sprint back into the bushes, little cat!\"", "POINT" },
    },
    buff = {
      { "say", "A quick blessing for quick paws, %t -- go shred them!", "NOD" },
      { "say", "Extra edge for those claws, %t! Pounce smart!", "CHUCKLE" },
      { "say", "Fortified and sleek, %t -- best cat in the pack!", "WAVE" },
    },
    water = {
      { "say", "Fresh cold water, %t -- promise I will not splash your fur!", "CHUCKLE" },
      { "say", "Drink up, %t! Even a sleek cat needs water between sprints!", "WAVE" },
    },
  },

  travel = {
    hello = {
      { "say", "Slow down, %t, you are kicking up dust in cheetah form!", "WAVE" },
      { "say", "Greetings, %t! Running late, or just showing off those fast legs?", "CHUCKLE" },
      { "emote", "blinks as %t skids to a halt nearby. \"Well met, {pal} -- nice spots!\"", "WAVE" },
    },
    bye = {
      { "say", "Run like the wind, %t -- try not to outrun the whole group!", "WAVE" },
      { "say", "Off you sprint, %t! Leave some road for the rest of us!", "CHUCKLE" },
    },
    thanks = {
      { "say", "Many thanks, %t! Fast on your feet and faster to help!", "THANK" },
      { "say", "Appreciate it, %t! You got here quicker than a wind rider!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Now dash on ahead!", "WAVE" },
      { "say", "Gladly done, %t! Keep those paws flying!", "NOD" },
    },
    sorry = {
      { "say", "My apologies, %t! Hard to keep up with cheetah speed!" },
      { "say", "Rough tumble, %t! Shake off the dust and keep running!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Careful laughing at a full sprint, %t, you will trip over a root!", "LAUGH" },
      { "say", "Heh! Fast joke for a fast cheetah, %t!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Lead the sprint -- I will try to keep up!", "NOD" },
      { "say", "Agreed, %t! Full speed ahead!", "NOD" },
    },
    no = {
      { "say", "No, %t! Slow those paws down and think it over first!", "NO" },
      { "say", "Pass, %t! Even cheetah speed cannot outrun that mess!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! First across the finish line by a mile!", "CHEER" },
      { "say", "Well earned, %t! Swift work as always!", "APPLAUD" },
    },
    taunt = {
      { "say", "Already in travel form, %t? Planning to run away that soon?", "CHICKEN" },
      { "say", "Fast paws will not save you, %t -- stand and fight!", "LAUGH" },
      { "emote", "points down the road past %t. \"Go on, cheetah, keep sprinting!\"", "POINT" },
    },
    buff = {
      { "say", "Caught you mid-stride, %t! Fresh magic for the road!", "CHUCKLE" },
      { "say", "A quick buff before you vanish over the hill, %t!", "WAVE" },
      { "say", "Blessed on the run, %t! Keep those spots moving!", "NOD" },
    },
    water = {
      { "say", "Grab a drink before you dash off again, %t!", "WAVE" },
      { "say", "Cold water for a long sprint, %t -- stay hydrated!", "CHUCKLE" },
    },
  },

  aquatic = {
    hello = {
      { "say", "Splashing around again, %t? Fine form for a swim!", "WAVE" },
      { "say", "Greetings, %t! Looking remarkably sleek and waterproof today!", "CHUCKLE" },
      { "emote", "shields the eyes from a spray of water around %t. \"Well met, {pal} -- nice flippers!\"", "LAUGH" },
    },
    bye = {
      { "say", "Smooth swimming, %t -- watch out for threshers!", "WAVE" },
      { "say", "Dive safe, %t! Save some fish for the rest of us!", "CHUCKLE" },
    },
    thanks = {
      { "say", "Many thanks, %t! Smooth as a dolphin in deep water!", "THANK" },
      { "say", "Appreciate it, %t! Best swimmer in Azeroth!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Dive right back in!", "WAVE" },
      { "say", "Gladly done, %t! Stay afloat out there!", "NOD" },
    },
    sorry = {
      { "say", "My apologies, %t! Did not mean to make waves!" },
      { "say", "Rough current, %t! Smoother waters ahead!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Careful laughing underwater, %t -- all bubbles!", "LAUGH" },
      { "say", "Heh! Making a big splash with that wit, %t!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Go with the tide -- I am in!", "NOD" },
      { "say", "Agreed, %t! Smooth sailing from here!", "NOD" },
    },
    no = {
      { "say", "No, %t! That plan is already taking on water!", "NO" },
      { "say", "I must decline, %t! Way too deep for my boots!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Swimming straight to victory!", "CHEER" },
      { "say", "Well earned, %t! Worthy of a celebratory belly-flop!", "APPLAUD" },
    },
    taunt = {
      { "say", "Hiding in the pond like a sea lion, %t? Come dry off and fight!", "LAUGH" },
      { "say", "All flippers and no bite, %t! Splash away while you can!", "CHICKEN" },
      { "emote", "points at %t in the water. \"Careful, fish -- you are swimming right into trouble!\"", "POINT" },
    },
    buff = {
      { "say", "Waterproof magic for you, %t -- should hold even in the deep!", "CHUCKLE" },
      { "say", "A fresh blessing for those flippers, %t!", "WAVE" },
      { "say", "Got you buffed before you dive under, %t!", "NOD" },
    },
    water = {
      { "say", "Conjured water for a sea-beast, %t -- irony tastes refreshing!", "LAUGH" },
      { "say", "Drink up, %t! Better than swallowing lake water!", "CHUCKLE" },
    },
  },

  moonkin = {
    hello = {
      { "say", "Looking mighty feathery today, %t! Watch the wings!", "WAVE" },
      { "say", "Greetings, %t! Always brighter when a glowing owl-beast wanders in!", "CHUCKLE" },
      { "emote", "ducks playfully away from %t's sweeping feathers. \"Well met, {pal} -- nice antlers!\"", "WAVE" },
    },
    bye = {
      { "say", "Flap safely, %t! May the stars light your trail!", "WAVE" },
      { "say", "Until next time, %t! Keep those feathers out of the campfire!", "CHUCKLE" },
    },
    thanks = {
      { "say", "Many thanks, %t! Starfire, feathers, and fine timing!", "THANK" },
      { "say", "Appreciate it, %t! Wisdom of the moonkin never misses!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Anything for our favorite dancing owl!", "CHUCKLE" },
      { "say", "Gladly done, %t! Keep the moonfire raining!", "NOD" },
    },
    sorry = {
      { "say", "My apologies, %t! Hope I did not ruffle any moonkin feathers!" },
      { "say", "Tough break, %t! Shake those wings out and try again!", "NOD" },
    },
    laugh = {
      { "say", "Haha! A laughing moonkin is the finest sight in Azeroth, %t!", "LAUGH" },
      { "say", "Heh! Careful, %t, you are shedding feathers laughing that hard!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Clear as starlight -- count me in!", "NOD" },
      { "say", "Agreed, %t! Wise call from the owl-beast!", "NOD" },
    },
    no = {
      { "say", "No, %t! Not even a full moon could make that plan look smart!", "NO" },
      { "say", "Pass, %t! Even a moonkin knows better than to poke that!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Time for the famous moonkin victory dance!", "CHEER" },
      { "say", "Well earned, %t! Shining brighter than Starfire!", "APPLAUD" },
    },
    taunt = {
      { "say", "Come on, %t -- oversized laser chicken, show me what you got!", "CHICKEN" },
      { "say", "Nice antlers and feathers, %t! Ready to get plucked?", "LAUGH" },
      { "emote", "flaps both elbows mockingly at %t. \"Hoot all you like, owl-beast!\"", "POINT" },
    },
    buff = {
      { "say", "Extra arcane sparkle for those feathers, %t -- go melt them!", "CHUCKLE" },
      { "say", "Sharp mind, brighter Starfire, %t! Let it fly!", "NOD" },
      { "say", "Blessed from beak to tailfeathers, %t!", "WAVE" },
    },
    water = {
      { "say", "Wash down those feathers with something cold, %t!", "WAVE" },
      { "say", "Cold conjured water, %t -- moonfire works up a wicked thirst!", "CHUCKLE" },
    },
  },

  tree = {
    hello = {
      { "say", "Looking leafy today, %t! Watch the low branches!", "WAVE" },
      { "say", "Greetings, %t! Always soothing to have a walking sapling nearby!", "CHUCKLE" },
      { "emote", "admires %t's swaying twigs with a grin. \"Well met, {pal} -- fresh bark?\"", "BOW" },
    },
    bye = {
      { "say", "Leaf safely, %t -- watch out for stray fireballs!", "WAVE" },
      { "say", "Until next time, %t! Keep those roots moving!", "CHUCKLE" },
    },
    thanks = {
      { "say", "Do not go taking root on us now, %t -- appreciate the help!", "THANK" },
      { "say", "Many thanks, %t! Best walking grove a group could ask for!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Keep those blossoms blooming!", "NOD" },
      { "say", "Gladly done, %t! Always happy to tend the tree!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apologies, %t! Did not mean to step on your roots!" },
      { "say", "Rough storm, %t! Strong bark bends and never breaks!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Careful shaking like that, %t, you are dropping acorns everywhere!", "LAUGH" },
      { "say", "Heh! Good humor keeps the leaves green, %t!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Deep roots and sound sense -- I am with you!", "NOD" },
      { "say", "Agreed, %t! Solid as ancient oak!", "NOD" },
    },
    no = {
      { "say", "No, %t! I am not barking up that tree!", "NO" },
      { "say", "Pass, %t! Better leave that branch alone!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Full bloom and well earned!", "CHEER" },
      { "say", "Well done, %t! Standing tall above the whole canopy!", "APPLAUD" },
    },
    taunt = {
      { "say", "A walking bush, %t? Hope you brought water -- I brought fire!", "LAUGH" },
      { "say", "Careful waving those twigs, %t, you look like firewood!", "FLEX" },
      { "emote", "points at %t and chuckles. \"Better run before someone brings an axe, sapling!\"", "POINT" },
    },
    buff = {
      { "say", "A little extra sunlight and magic for those branches, %t!", "CHUCKLE" },
      { "say", "Strong bark and steady mana, %t -- keep us standing!", "NOD" },
      { "say", "Blessed from root to crown, %t!", "BOW" },
    },
    water = {
      { "say", "Fresh water for a thirsty tree, %t -- pour it right on the roots!", "CHUCKLE" },
      { "say", "Cold conjured water, %t! Keeps those leaves bright all fight!", "WAVE" },
    },
  },

  wolf = {
    hello = {
      { "say", "Good wolf, %t -- four paws beat two boots any day!", "WAVE" },
      { "say", "Greetings, %t! Looking ghostly and fast as the plains wind!", "CHUCKLE" },
      { "emote", "gives a friendly whistle toward %t. \"Well met, {pal} -- nice ears!\"", "WAVE" },
    },
    bye = {
      { "say", "Run fast, %t -- try not to chase any squirrels on the road!", "WAVE" },
      { "say", "Happy hunting, %t! Howl if you need backup!", "SALUTE" },
    },
    thanks = {
      { "say", "Many thanks, %t! Loyal as a spirit wolf and twice as quick!", "THANK" },
      { "say", "Appreciate it, %t! The pack always comes through!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Good wolves look out for the pack!", "NOD" },
      { "say", "Think nothing of it, %t! Run wild!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apologies, %t! Did not mean to tangle the pack!" },
      { "say", "Rough trail, %t! Shake out that spirit fur and trot on!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Careful, %t, that laugh is turning into a full-moon howl!", "LAUGH" },
      { "say", "Heh! Sharp wit for a spirit wolf, %t!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Nose to the wind -- lead the pack!", "NOD" },
      { "say", "Agreed, %t! The wolf knows the trail!", "NOD" },
    },
    no = {
      { "say", "No, %t! Even a ghost wolf would steer clear of that scent!", "NO" },
      { "say", "Pass, %t! That trail leads straight into a trap!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Let out a howl -- you earned that one!", "CHEER" },
      { "say", "Well hunted, %t! Pride of the whole pack!", "APPLAUD" },
    },
    taunt = {
      { "say", "Turning tail in ghost wolf already, %t? Sit, stay, and fight!", "LAUGH" },
      { "say", "All howl and no bite, %t! Bad dog!", "POINT" },
      { "emote", "snaps fingers at %t with a grin. \"Run back to your totems, little pup!\"", "CHICKEN" },
    },
    buff = {
      { "say", "A fresh blessing for our favorite spirit wolf, %t!", "CHUCKLE" },
      { "say", "Swift paws and sharp magic, %t -- run the pack proud!", "NOD" },
      { "say", "Got you covered, %t! Even ghosts love a good buff!", "WAVE" },
    },
    water = {
      { "say", "Cold water for a running wolf, %t -- no puddle drinking needed!", "WAVE" },
      { "say", "Drink up, %t! Long miles on four paws make anyone thirsty!", "CHUCKLE" },
    },
  },

  shadow = {
    hello = {
      { "say", "Looking a little shadowy there, %t -- still in one piece under that purple glow?", "WAVE" },
      { "say", "Greetings, %t! Hard to miss a walking purple storm cloud!", "CHUCKLE" },
      { "emote", "squints into the violet haze around %t. \"Well met, {pal} -- spooky look suits you!\"", "WAVE" },
    },
    bye = {
      { "say", "Drift safely, %t -- try not to spook the innkeeper on your way out!", "WAVE" },
      { "say", "Farewell, %t! Keep the whispers on our side!", "NOD" },
    },
    thanks = {
      { "say", "Many thanks, %t! Dark magic, bright timing!", "THANK" },
      { "say", "Appreciate it, %t! Glad those purple shadows are on our team!", "BOW" },
    },
    yw = {
      { "say", "You are welcome, %t! Happy to keep the void well-supplied!", "CHUCKLE" },
      { "say", "Gladly done, %t! Keep melting faces!", "NOD" },
    },
    sorry = {
      { "say", "My apologies, %t! Hard to see where you end and the shadow begins!" },
      { "say", "Rough turn, %t! Even the darkest shadow hits a bright patch!", "NOD" },
    },
    laugh = {
      { "say", "Haha! A chuckle echoing out of pure shadow -- chilling and classic, %t!", "LAUGH" },
      { "say", "Heh! Glad you still keep a sense of humor under all that gloom, %t!", "CHUCKLE" },
    },
    yes = {
      { "say", "Yes, %t! Clear as day, even wrapped in purple shadow!", "NOD" },
      { "say", "Agreed, %t! The shadows call it right!", "NOD" },
    },
    no = {
      { "say", "No, %t! Even the void whispers that is a terrible idea!", "NO" },
      { "say", "Pass, %t! Too shadowy for my taste!", "NO" },
    },
    grats = {
      { "say", "Grats, %t! Shining dark and bright at the same time!", "CHEER" },
      { "say", "Well earned, %t! Mastery of the shadow!", "APPLAUD" },
    },
    taunt = {
      { "say", "Ooh, glowing purple, %t -- should I be scared or bring a lantern?", "LAUGH" },
      { "say", "All brooding gloom and no punch, %t! Step into the light!", "FLEX" },
      { "emote", "waves a hand through the air at %t. \"Nice purple smoke -- now let us see you fight!\"", "POINT" },
    },
    buff = {
      { "say", "Extra arcane spark for that purple haze, %t -- melt them down!", "CHUCKLE" },
      { "say", "Blessed through the shadows, %t! Watch that threat!", "NOD" },
      { "say", "A bright buff for a dark form, %t -- go wreck them!", "SALUTE" },
    },
    water = {
      { "say", "Cold conjured water, %t -- shadow weaving burns mana fast!", "WAVE" },
      { "say", "Drink up, %t! Do not let that purple glow run dry!", "CHUCKLE" },
    },
  },
}

return RL
