-- FantasyForce spec-flavored RP voice lines: Melee & Tank specs (WARRIOR, PALADIN, ROGUE).
-- Plain Lua 5.1 data, no game API calls. Preserves any existing ns.RpSpecLines.SPEC_LINES entries.
--
-- SL.SPEC_LINES[CLASS][spec][situation][voice] = { { "say" or "emote", text [, anim] }, ... }
--   WARRIOR: arms, fury, protection
--   PALADIN: holy, protection, retribution
--   ROGUE:   assassination, combat, subtlety
--   9 situations x 13 voices = 169 lines per spec (1,521 lines total).
--   Optional 3rd field ONLY: WAVE (hello/bye), CHEER (victory/grats), ROAR (fight/taunt).

local _, ns = ...
if type(ns) ~= "table" then return end
local SL = ns.RpSpecLines or {}
SL.SPEC_LINES = SL.SPEC_LINES or {}
ns.RpSpecLines = SL

-- ================================================================ WARRIOR ==
SL.SPEC_LINES.WARRIOR = {
  -- --------------------------------------------------------- Warrior: Arms --
  -- Heavy two-hander precision, sweeping strikes, martial discipline.
  arms = {
    hello = {
      honorable = {
        { "emote", "rests the heavy greatsword upright and inclines the head. \"Well met, {pal}. Steel and discipline hold steady.\"", "WAVE" },
        { "say", "Greetings, {pal}. My two-hander is balanced and my oath is firm." },
      },
      boisterous = {
        { "emote", "hefts an oversized blade onto one shoulder with a loud grin. \"Look who showed up! Ready to watch steel cleave clean in two?\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! One heavy swing from this edge and the road clears itself!" },
      },
      mystic = {
        { "emote", "traces a calm finger along the fuller of the heavy blade. \"The edge hummed before you arrived, {pal}. Balance greets balance.\"" },
        { "say", "Peace to you, {pal}. Every arc of heavy steel begins in stillness.", "WAVE" },
      },
      cunning = {
        { "emote", "tilts a gleaming two-hander to catch the light and smirks. \"Greetings, {pal}. Long reach keeps trouble at a polite distance.\"", "WAVE" },
        { "say", "Well met, {pal}. Why swing ten times when one measured strike settles the bill?" },
      },
      grim = {
        { "emote", "plants the heavy pommel against the dirt and gives a terse nod. \"Still breathing, {pal}. Blade is sharp.\"" },
        { "say", "Greetings. One heavy blade, no wasted motion.", "WAVE" },
      },
      jovial = {
        { "emote", "waves with one hand while casually balancing a massive greatsword on the other shoulder. \"Good to see you, {pal}!\"", "WAVE" },
        { "say", "Pull up beside me, {pal}! Heavy steel looks fierce, but the company is warm." },
      },
      spiritual = {
        { "emote", "touches brow to the crossguard of the two-hander in reverence. \"May {spirits} steady your step today, {pal}.\"", "WAVE" },
        { "say", "Blessings on your road, {pal}. I carry this heavy blade in service to {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Keep your guard high and your stance unbroken.", "WAVE" },
      },
      boisterous = {
        { "emote", "hoists the two-hander in a sweeping salute. \"Save the biggest brute for next time, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Go in balance, {pal}. The arc of our paths will cross again.", "WAVE" },
      },
      cunning = {
        { "say", "Keep your reach long and your pockets guarded, {pal}. Until next clash.", "WAVE" },
      },
      grim = {
        { "emote", "shoulders the heavy blade and turns toward the road. \"Stay in one piece.\"" },
      },
      jovial = {
        { "say", "Off I march, {pal}! Next time we meet, the drinks are on the heavy hitter!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} guide your stride as surely as a honed edge, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold your line, {pal}! One clean, sweeping strike breaks their formation!", "ROAR" },
        { "emote", "sets both boots wide and brings the heavy two-hander into a disciplined high guard. \"Strike true!\"" },
      },
      boisterous = {
        { "say", "Stand back or catch the sweep! This blade splits armor like dry kindling!", "ROAR" },
        { "emote", "swings the massive weapon in a whistling practice arc, {feature} bared wide. \"Line them up two at a time!\"" },
      },
      mystic = {
        { "emote", "breathes out once and lowers the heavy blade into a measured cutting stance. \"Watch the seam. The strike is already written.\"" },
        { "say", "One breath, one sweeping arc, and their stance unravels.", "ROAR" },
      },
      cunning = {
        { "say", "Crowd together, fools! Sweeping steel loves a bargain!", "ROAR" },
        { "emote", "shifts grip along the long hilt with a sharp grin. \"Wait for their parry to slip, then break them clean.\"" },
      },
      grim = {
        { "say", "Step in. One mortal blow ends the talk.", "ROAR" },
        { "emote", "grips the greatsword with both gauntlets and advances without a wasted step. \"Cut them down.\"" },
      },
      jovial = {
        { "say", "Make room, {pal}! Time to give this big blade some proper exercise!", "ROAR" },
        { "emote", "spins the heavy hilt once and flashes a grin. \"Two foes for the price of one swing - my favorite deal!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, let every disciplined strike defend {folk}!", "ROAR" },
        { "emote", "whispers a brief oath over the steel and steps into battle stance. \"Guide this heavy edge true.\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "flicks the greatsword clean and salutes the company. \"Discipline carried the day, {pal}. Well fought.\"", "CHEER" },
        { "say", "Clean arcs, steady footing, and an honorable finish. Well done, all of you." },
      },
      boisterous = {
        { "say", "Hah! Did you see that sweeping cleave? Cut right through the middle of them!", "CHEER" },
        { "emote", "drives the point of the heavy blade into the dirt and laughs aloud. \"Not a dent in the edge, {pal}!\"" },
      },
      mystic = {
        { "emote", "sheathes the two-hander in one smooth motion. \"The pattern closed where the blade fell. Peace returns.\"" },
        { "say", "Precision over noise, {pal}. The field grew quiet right on cue.", "CHEER" },
      },
      cunning = {
        { "say", "One mortal strike where it hurt most. Economy of effort, {pal}.", "CHEER" },
        { "emote", "wipes the heavy blade on a cloth and grins. \"They swung wild. We swung smart. Guess who is standing.\"" },
      },
      grim = {
        { "emote", "cleans the greatsword with one slow wipe and straps it across the back. \"Done. Next.\"" },
        { "say", "Clean cut. Short fight. The way steel should work." },
      },
      jovial = {
        { "say", "What a finish, {pal}! That sweeping swing deserves a round at the inn!", "CHEER" },
        { "emote", "pats the flat of the heavy blade like an old friend. \"Still got the touch! Great work, everyone!\"" },
      },
      spiritual = {
        { "emote", "bows over the grounded pommel in quiet gratitude. \"Thanks to {spirits}, our discipline held true.\"", "CHEER" },
        { "say", "Praise {spirits} for steady hands and clean steel. We stand whole, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "levels the point of the heavy two-hander squarely forward. \"Step up and test your guard against true steel!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "slams the flat of the greatsword against the chestplate with a booming clang. \"Come try this reach, coward!\"", "ROAR" },
      },
      mystic = {
        { "emote", "draws a slow line in the dust with the heavy blade tip, eyes unblinking. \"Cross it and meet the edge.\"" },
      },
      cunning = {
        { "emote", "taps the two-hander lightly against one shoulder with a mocking smirk. \"Go on, swing first. I love an easy overpower.\"" },
      },
      grim = {
        { "emote", "lowers the heavy blade to a dead-still ready line and stares without blinking.", "ROAR" },
      },
      jovial = {
        { "emote", "waves a beckoning hand over the hilt of an enormous greatsword. \"Step right up! Fresh cleaves, hot off the iron!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "plants the greatsword upright like a boundary marker before the foe. \"By {spirits}, your arrogance ends at this edge.\"" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring heavy steel and measured form to your flank, {pal}. Point the way." },
      },
      boisterous = {
        { "say", "Pack them tight and point me at the front row, {pal}! My sweeping strikes will do the rest!" },
      },
      mystic = {
        { "say", "Every formation needs a sharp center. My blade joins your rhythm, {pal}." },
      },
      cunning = {
        { "say", "You keep them bunched up, {pal}, and my two-hander will harvest them two by two." },
      },
      grim = {
        { "say", "Give me targets in reach. I will break their guard." },
      },
      jovial = {
        { "say", "Count me and my big stick of iron in, {pal}! Nothing bonds a party like a good cleave!" },
      },
      spiritual = {
        { "say", "I pledge this blade and my discipline to our company, {pal}. May {spirits} keep our line strong." },
      },
    },
    rest = {
      honorable = {
        { "emote", "kneels with a whetstone and draws slow, even passes along the two-hander. \"Rest easy, {pal}. A blade deserves care.\"" },
        { "say", "Take your breather and top off, {pal}. I will hone this edge while we wait." },
      },
      boisterous = {
        { "emote", "plants the heavy greatsword in the ground as a leaning post and stretches wide. \"Drink up, {pal}! Even legends catch a breath!\"" },
        { "say", "Take five, everyone! Need to wipe the notches off this beauty before the next big sweep!" },
      },
      mystic = {
        { "emote", "lays the heavy blade flat across the knees and closes the eyes in quiet focus. \"Stillness sharpens steel as much as stone.\"" },
        { "say", "Pause and gather your calm, {pal}. The next strike waits for no haste." },
      },
      cunning = {
        { "emote", "runs a thumb carefully along the greatsword edge, inspecting every nick. \"Take your break, {pal}. Sharp steel saves repair coin.\"" },
        { "say", "Drink while you can, {pal}. A dull edge and a tired caster make a pricey pull." },
      },
      grim = {
        { "emote", "works a coarse whetstone down the blade in steady, metallic rasps. \"Rest. Then we cut again.\"" },
        { "say", "Catch your breath. I have steel to hone." },
      },
      jovial = {
        { "emote", "sets the big two-hander beside a pack and grins around the group. \"Snack break, {pal}! Swinging iron works up an appetite!\"" },
        { "say", "No rush at all, {pal}! Drink up while I check if my arms still belong to me!" },
      },
      spiritual = {
        { "emote", "oils the greatsword calmly while murmuring thanks to {spirits}. \"Rest in peace, {pal}. I hold watch.\"" },
        { "say", "Take a gentle pause, {pal}. Even disciplined steel must rest between trials." },
      },
    },
    grats = {
      honorable = {
        { "say", "A sharp triumph, {pal}! Earned with true grit and clean form!", "CHEER" },
      },
      boisterous = {
        { "say", "Now THAT is how you cleave through a milestone, {pal}! Hats off!", "CHEER" },
      },
      mystic = {
        { "say", "Your discipline found its mark, {pal}. Well earned indeed.", "CHEER" },
      },
      cunning = {
        { "say", "Clean execution and a crisp reward, {pal}. Well played!", "CHEER" },
      },
      grim = {
        { "say", "Solid work, {pal}. You earned that edge." },
      },
      jovial = {
        { "say", "Big congrats, {pal}! That cuts straight to the top of the list!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for your hard-won honor, {pal}! Well deserved!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My stance broke, not my resolve. I will pick up the greatsword and stand again." },
      },
      boisterous = {
        { "say", "Hey! They only got me because my backswing hit the ceiling! Wait till I am back up!" },
      },
      mystic = {
        { "say", "Even the sharpest arc meets the earth at last. I return steadier than before." },
      },
      cunning = {
        { "say", "Misjudged the reach by half a pace. Expensive lesson - will not repeat it." },
      },
      grim = {
        { "say", "Overextended. Paid in iron. Moving on." },
      },
      jovial = {
        { "say", "Well, that blade was heavier on the way down! Dust me off, {pal}!" },
      },
      spiritual = {
        { "say", "My hand faltered, yet {spirits} gave me breath to lift this blade anew." },
      },
    },
  },

  -- --------------------------------------------------------- Warrior: Fury --
  -- Twin weapons, relentless rage, berserker joy.
  fury = {
    hello = {
      honorable = {
        { "emote", "crosses twin weapons over the chest in a brisk warrior salute. \"Well met, {pal}. My blood runs hot and ready.\"", "WAVE" },
        { "say", "Greetings, {pal}. Two blades, one fearless heart - at your side." },
      },
      boisterous = {
        { "emote", "clashes twin weapons together with a shower of sparks and laughs loud. \"Hey, {pal}! Point me at something huge!\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! Both arms are itching for a proper whirlwind!" },
      },
      mystic = {
        { "emote", "spins twin blades in slow, hypnotic circles before resting them low. \"The storm inside recognizes you, {pal}.\"" },
        { "say", "Greetings, {pal}. Fury is only a wild wind wearing iron.", "WAVE" },
      },
      cunning = {
        { "emote", "twirls a pair of notched weapons with an eager smirk. \"Well met, {pal}. Two blades mean twice the profit and half the waiting.\"", "WAVE" },
        { "say", "Hello there, {pal}. Keep pace with me and you will never be bored." },
      },
      grim = {
        { "emote", "rolls the shoulders until armor plates clank, fists tight on twin hilts. \"Still here, {pal}. Still angry.\"" },
        { "say", "Greetings. Two blades ready. Save the long speeches.", "WAVE" },
      },
      jovial = {
        { "emote", "grins ear to ear, {feature} flashing, and waves with a weapon in each hand. \"Hey, {pal}! Ready to raise a ruckus?\"", "WAVE" },
        { "say", "Always brighter when you show up, {pal}! Twice the steel, twice the fun!" },
      },
      spiritual = {
        { "emote", "lifts twin blades briefly toward the sky in fiery devotion. \"May {spirits} kindle courage in your blood, {pal}!\"", "WAVE" },
        { "say", "Blessings to you, {pal}. The fire in my chest burns for {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. May your blood stay fierce and your road clear.", "WAVE" },
      },
      boisterous = {
        { "emote", "bangs twin weapons together over the head as a parting salute. \"Try not to miss the noise while I am gone, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "The storm moves on, {pal}. Listen for the thunder when we meet again.", "WAVE" },
      },
      cunning = {
        { "say", "Off to turn some rage into coin, {pal}. Stay sharp.", "WAVE" },
      },
      grim = {
        { "emote", "sheathes twin blades with twin dry clicks and strides off. \"Keep your blood inside.\"" },
      },
      jovial = {
        { "say", "Catch you at the next brawl, {pal}! Keep a mug cold for both my hands!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} guard your fire until our blades cross paths again, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "{Warcry} Twin steel forward - follow my charge, {pal}!", "ROAR" },
        { "emote", "draws twin blades with a fierce gleam and surges forward. \"Give them everything we have!\"" },
      },
      boisterous = {
        { "say", "HAH! Two hands, two weapons, ZERO brakes! Out of the way, {pal}!", "ROAR" },
        { "emote", "lets out a wild berserker laugh and whips both blades into a blur. \"Whirlwind time!\"" },
      },
      mystic = {
        { "emote", "lets the eyes flare as twin weapons hum into motion. \"The tempest wakes. Do not stand in its eye.\"" },
        { "say", "Let the storm of twin steel sweep the field clean!", "ROAR" },
      },
      cunning = {
        { "say", "Hit fast, hit twice, and never give them time to think!", "ROAR" },
        { "emote", "flashes a wicked grin as both weapons spin into grip. \"First flurry is free - the bloodthirst costs extra!\"" },
      },
      grim = {
        { "say", "Rage up. Both blades in. Do not stop swinging.", "ROAR" },
        { "emote", "drops into a low berserker crouch, knuckles white on twin grips. \"Tear through them.\"" },
      },
      jovial = {
        { "say", "Last one into the scrap buys dinner, {pal}! Let us spin!", "ROAR" },
        { "emote", "grins wildly and clacks twin blades together like dinner bells. \"Come get a double helping!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, let this berserker fire shield {folk} and shatter the foe!", "ROAR" },
        { "emote", "raises both weapons in a blazing battle prayer before charging. \"Lend speed to these twin hands!\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "slows from a blur of steel, chest heaving, and salutes with crossed blades. \"A fierce, worthy clash, {pal}!\"", "CHEER" },
        { "say", "Our fury broke their ranks clean! Proud to charge beside you, {pal}." },
      },
      boisterous = {
        { "say", "WHOA! Did you feel that flurry?! I barely even broke a sweat - bring out the next wave!", "CHEER" },
        { "emote", "throws both arms wide with weapons still humming and bellows a laugh. \"Unstoppable, {pal}!\"" },
      },
      mystic = {
        { "emote", "exhales slowly as the storm in the blood settles to a low ember. \"The whirlwind passes. Only stillness stays.\"" },
        { "say", "The storm has spent its wrath, {pal}. The field is clear.", "CHEER" },
      },
      cunning = {
        { "say", "Fast, loud, and finished before their healer blinked. Nice work, {pal}!", "CHEER" },
        { "emote", "flicks twin blades dry with a satisfied smirk. \"Double steel cuts the workday in half.\"" },
      },
      grim = {
        { "emote", "stands breathing hard over the field, twin edges dark and smoking. \"Still standing. Rage fades.\"" },
        { "say", "They fell. My pulse is still up. Keep moving." },
      },
      jovial = {
        { "say", "Haha! What a whirlwind of a fight, {pal}! Who is ready for round two?!", "CHEER" },
        { "emote", "does a quick victory spin with both weapons and grins wide. \"Nothing beats a good scrap with good friends!\"" },
      },
      spiritual = {
        { "emote", "lowers both blades and bows, chest still rising from the rush. \"Thanks to {spirits} for the fire that carried us!\"", "CHEER" },
        { "say", "Praise {spirits}! The berserker storm raged and left our company standing!" },
      },
    },
    taunt = {
      honorable = {
        { "emote", "clashes twin weapons once in a ringing spark and glares forward. \"Bring your best steel!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "beats both weapon hafts against the chest and laughs loud enough to rattle helmets. \"Hit me harder! I need the rage!\"", "ROAR" },
      },
      mystic = {
        { "emote", "whirls twin blades in silent, tightening rings, eyes glowing with bottled storm. \"Step into the gale.\"" },
      },
      cunning = {
        { "emote", "taps both blades together in a mocking drumbeat. \"Go ahead, poke me - you are only filling my rage bar.\"", "ROAR" },
      },
      grim = {
        { "emote", "bares {feature} in a cold snarl and scrapes both edges together with a harsh screech.", "ROAR" },
      },
      jovial = {
        { "emote", "juggles twin weapons once and points both hilts at the foe. \"Pick a blade, any blade! Both hit hard!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "lifts crossed blades in a fierce challenge. \"By {spirits}, come taste the storm!\"" },
      },
    },
    group = {
      honorable = {
        { "say", "Twin blades and an unyielding heart join your ranks, {pal}. Let us charge together." },
      },
      boisterous = {
        { "say", "Point me at the biggest pile of trouble, {pal}, and try to keep up with the whirlwind!" },
      },
      mystic = {
        { "say", "Unleash me when the tide swells, {pal}. Every storm serves the company." },
      },
      cunning = {
        { "say", "Keep my rage fed and my back patched, {pal}, and I will shred everything in sight." },
      },
      grim = {
        { "say", "I hit fast and I do not stop. Just keep the path clear." },
      },
      jovial = {
        { "say", "Double the steel, double the cheer! Glad to run wild with this crew, {pal}!" },
      },
      spiritual = {
        { "say", "May {spirits} channel this berserker flame for the good of our party, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "sheathes both weapons and takes a long, steadying breath to let the battle heat cool. \"Drink up, {pal}. Take your time.\"" },
        { "say", "Even a berserker knows when to pause for allies. Catch your breath, {pal}." },
      },
      boisterous = {
        { "emote", "paces in restless circles, bouncing on the heels while grinning at the casters. \"Drink fast, {pal} - my rage is leaking away!\"" },
        { "say", "Take a breather, crew! I will just sit here vibrating until we pull again!" },
      },
      mystic = {
        { "emote", "sits cross-legged between twin grounded blades, calming the thunder in the pulse. \"Rest while the wind sleeps, {pal}.\"" },
        { "say", "Let the storm settle a moment, {pal}. Quiet breath feeds the next surge." },
      },
      cunning = {
        { "emote", "checks the straps on both gauntlets and takes a quick swig of water. \"Top off, {pal}. Dying on low mana is bad business.\"" },
        { "say", "Grab a quick break, {pal}. Give me a minute to stop twitching and sharpen both edges." },
      },
      grim = {
        { "emote", "sits on a rock, letting the rage drain out of white-knuckled hands. \"Drink. I can wait.\"" },
        { "say", "Short pause. Let the pulse drop, then back in." },
      },
      jovial = {
        { "emote", "flops back with twin weapons tucked under the arms and laughs. \"Break time! Somebody toss me a snack before I chew my hilt!\"" },
        { "say", "No hurry, {pal}! Rest up while I shake the sparks out of my wrists!" },
      },
      spiritual = {
        { "emote", "lays twin blades side by side and breathes a grateful prayer. \"Rest easy, {pal}. May {spirits} restore our strength.\"" },
        { "say", "Take a calm moment, {pal}. The fire inside will wait patiently for our friends." },
      },
    },
    grats = {
      honorable = {
        { "say", "Fiercely earned, {pal}! A triumph worth shouting across {home}!", "CHEER" },
      },
      boisterous = {
        { "say", "YES! Smash right through that milestone, {pal}! Raise both hands and roar!", "CHEER" },
      },
      mystic = {
        { "say", "Your fire burned brightest today, {pal}. Well earned!", "CHEER" },
      },
      cunning = {
        { "say", "Fast climb and a sweet prize, {pal}! That is how you keep momentum!", "CHEER" },
      },
      grim = {
        { "say", "Good blood, good finish, {pal}. Well earned." },
      },
      jovial = {
        { "say", "Woohoo! Huge grats, {pal}! That gets my pulse racing just hearing it!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for your fiery triumph, {pal}! Rejoice!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "I charged too deep into the storm, yet I rise with both blades ready." },
      },
      boisterous = {
        { "say", "Hah! Pulled threat again, did I?! Worth every second - patch me up and let me back in!" },
      },
      mystic = {
        { "say", "A wildfire burns bright and briefly, then sparks anew from the ash." },
      },
      cunning = {
        { "say", "Note to self: twin blades do not parry from behind. Back on my feet." },
      },
      grim = {
        { "say", "Too much rage, not enough armor. Up again." },
      },
      jovial = {
        { "say", "Oops, spun a little too hard there! Somebody hand me back my other axe, {pal}!" },
      },
      spiritual = {
        { "say", "My fury ran ahead of wisdom, {pal}. Thanks to {spirits}, I stand once more." },
      },
    },
  },

  -- --------------------------------------------------- Warrior: Protection --
  -- Unbreakable shield wall, holding the line, protecting allies.
  protection = {
    hello = {
      honorable = {
        { "emote", "brings a battered tower shield upright and taps a fist over the heart. \"Well met, {pal}. You are safe beside this wall.\"", "WAVE" },
        { "say", "Greetings, {pal}. While my shield stands, no blow reaches my friends." },
      },
      boisterous = {
        { "emote", "raps a gauntleted fist against a massive shield with a booming ring. \"Hey, {pal}! Hide behind this slab of iron if things get loud!\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! Built like a fortress and twice as stubborn!" },
      },
      mystic = {
        { "emote", "rests a calm hand on the scarred face of the shield. \"Every dent tells a fate turned aside. Peace to you, {pal}.\"" },
        { "say", "Greetings, {pal}. The stone does not move, and the river parts around it.", "WAVE" },
      },
      cunning = {
        { "emote", "taps the rim of a heavy shield with a dry grin. \"Well met, {pal}. Smart folk stand behind the one wearing the thickest plate.\"", "WAVE" },
        { "say", "Hello, {pal}. I take the punches so you keep your repair bill low." },
      },
      grim = {
        { "emote", "shifts a scarred tower shield into an easy carry and gives a curt nod. \"Still holding the line, {pal}.\"" },
        { "say", "Greetings. Stay behind the shield and stay alive.", "WAVE" },
      },
      jovial = {
        { "emote", "gives a cheerful wave from behind a shield wide enough to serve dinner on. \"Good to see you, {pal}!\"", "WAVE" },
        { "say", "Welcome, {pal}! Plenty of room behind this shield wall for a friend!" },
      },
      spiritual = {
        { "emote", "presses a palm to the shield face and bows warmly. \"May {spirits} shelter you as firmly as iron, {pal}.\"", "WAVE" },
        { "say", "Blessings on you, {pal}. I lift this shield in humble guard of {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Keep your shield raised and your back to solid ground.", "WAVE" },
      },
      boisterous = {
        { "emote", "hoists the heavy shield in a clanging wave. \"Call me next time you need a wall with legs, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Walk unshaken, {pal}. The bulwark remembers every ally it guarded.", "WAVE" },
      },
      cunning = {
        { "say", "Do not go tanking with your face while I am away, {pal}. Farewell.", "WAVE" },
      },
      grim = {
        { "emote", "slings the tower shield across the back with a dull thud. \"Hold your ground.\"" },
      },
      jovial = {
        { "say", "See you soon, {pal}! Try not to let anyone dent you before I get back!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} be a steadfast wall around your path, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Behind my shield, {pal}! Nothing passes this wall!", "ROAR" },
        { "emote", "locks the tower shield forward and slams a boot into the dirt. \"Hold the line! Every blow falls on me!\"" },
      },
      boisterous = {
        { "say", "Come on, hit the shield! Give me a brand-new dent to brag about!", "ROAR" },
        { "emote", "bangs weapon against tower shield like a war gong. \"All eyes on the iron wall, ugly!\"" },
      },
      mystic = {
        { "emote", "roots both feet into the earth and raises the scarred shield like a mountain cliff. \"Break upon the stone.\"" },
        { "say", "Let the tide crash here. My stance will not shift.", "ROAR" },
      },
      cunning = {
        { "say", "Give me two seconds to sunder their pride, {pal}, then let loose!", "ROAR" },
        { "emote", "angles the heavy shield rim for a nasty slam. \"Right here, you brute - pay attention to the shiny metal!\"" },
      },
      grim = {
        { "say", "Shield wall up. All of them on me.", "ROAR" },
        { "emote", "hunkers behind the battered tower shield, jaw set like granite. \"Come break your teeth on iron.\"" },
      },
      jovial = {
        { "say", "Everyone cozy behind me, {pal}? Great - time to introduce them to my shield!", "ROAR" },
        { "emote", "grins over the top rim of the shield and taps it twice. \"Knock, knock! Who wants a shield slam?\"" },
      },
      spiritual = {
        { "say", "By {spirits}, I stand as the bulwark for {folk}! None shall fall behind me!", "ROAR" },
        { "emote", "raises the shield with quiet devotion and plants the stance. \"Grant me strength to bear every strike.\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "lowers the smoking tower shield and checks every ally with a steady gaze. \"The wall held, and every friend stands. Well fought.\"", "CHEER" },
        { "say", "Not a single ally lost behind the line. That is the finest victory, {pal}." },
      },
      boisterous = {
        { "say", "Hah! Bounced right off my shield like rain off a tavern roof! Great work, {pal}!", "CHEER" },
        { "emote", "inspects a fresh scratch on the shield face with pride. \"Look at that beauty! Worth every bruise!\"" },
      },
      mystic = {
        { "emote", "lowers the shield as the dust settles around unmoved boots. \"The storm broke; the cliff remains.\"" },
        { "say", "Unshaken from first blow to last, {pal}. Well held.", "CHEER" },
      },
      cunning = {
        { "say", "Kept them glued to my shield while you cleaned house, {pal}. Textbook work.", "CHEER" },
        { "emote", "brushes dust off the gauntlets with a smirk. \"Not one scratch on the cloth wearers. You owe me a drink.\"" },
      },
      grim = {
        { "emote", "eases the strapped shield arm and exhales slowly. \"Line held. Still upright.\"" },
        { "say", "A few more dents in the iron. Everybody lives. Good enough." },
      },
      jovial = {
        { "say", "Zero friends squished and a fresh shine on my shield bash! Awesome job, {pal}!", "CHEER" },
        { "emote", "pats the dented tower shield happily. \"Good old slab of iron never lets us down!\"" },
      },
      spiritual = {
        { "emote", "bows the head behind the grounded shield in heartfelt thanks. \"Praise {spirits} - every soul in our care is safe!\"", "CHEER" },
        { "say", "Thanks to {spirits} for unyielding strength. Our company stands whole, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "strikes the face of the tower shield twice and steps directly between foe and ally. \"Your quarrel is with me!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "pounds a fist against the iron shield loud enough to echo. \"Hey! Over here! Stop picking on the squishy ones!\"", "ROAR" },
      },
      mystic = {
        { "emote", "plants the tower shield firmly in the enemy's path, eyes calm as bedrock. \"Turn your gaze to the mountain.\"" },
      },
      cunning = {
        { "emote", "raps the steel rim of the shield in a mocking knock. \"Eyes over here, genius - I am the one insulting your mother!\"", "ROAR" },
      },
      grim = {
        { "emote", "steps forward with shield raised, blocking the entire sightline without a word.", "ROAR" },
      },
      jovial = {
        { "emote", "waves cheerfully over the heavy shield rim. \"Yoo-hoo! Big shiny target right here - come try to dent it!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "plants the shield firmly before the foe. \"By {spirits}, you will answer to me before you touch another!\"" },
      },
    },
    group = {
      honorable = {
        { "say", "My shield stands at the front of your line, {pal}. Let me take the weight of the battle." },
      },
      boisterous = {
        { "say", "Put me out front, {pal}! If anything swings at this party, it hits my shield first!" },
      },
      mystic = {
        { "say", "Every company needs an anchor in the storm. I will hold your ground, {pal}." },
      },
      cunning = {
        { "say", "I hold the monsters, you melt them down, {pal}. Cleanest division of labor in {land}." },
      },
      grim = {
        { "say", "I go first. You stay behind the iron. Simple." },
      },
      jovial = {
        { "say", "Your walking fortress has arrived, {pal}! Let us keep everyone upright and smiling!" },
      },
      spiritual = {
        { "say", "By {spirits}, I pledge my shield to keep every soul in this party safe, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "sets the heavy tower shield upright against a knee and keeps steady watch. \"Drink and mend, {pal}. The line is guarded.\"" },
        { "say", "Take all the time you need, {pal}. A fresh healer makes an unbreakable tank." },
      },
      boisterous = {
        { "emote", "hammers a small dent back out of the shield rim with a pommel and grins. \"Drink up, {pal}! Let me straighten my front door!\"" },
        { "say", "Take five, crew! Even a walking fortress likes a sip of cold water between pulls!" },
      },
      mystic = {
        { "emote", "leans calmly upon the grounded shield, listening to the quiet road ahead. \"Breathe deep, {pal}. The stone waits in peace.\"" },
        { "say", "Gather your strength in stillness, {pal}. No threat slips past my watch." },
      },
      cunning = {
        { "emote", "checks the leather arm-straps on the shield and nods toward the casters. \"Fill those mana bars, {pal}. I like staying alive.\"" },
        { "say", "Take your break, {pal}. Tightening shield straps now beats dropping one mid-boss." },
      },
      grim = {
        { "emote", "rests the heavy shield against a shin and rolls a bruised shoulder. \"Drink. I hold watch.\"" },
        { "say", "Rest now. Armor holds better when the healer has mana." },
      },
      jovial = {
        { "emote", "lays the big shield flat like a picnic table and grins at the group. \"Break time, {pal}! Plenty of room for mugs right here!\"" },
        { "say", "No rush at all, {pal}! Sit down, top off, and let me rest this shield arm!" },
      },
      spiritual = {
        { "emote", "kneels beside the shield and offers quiet thanks to {spirits}. \"Rest in safety, {pal}. I watch the road.\"" },
        { "say", "Take a peaceful pause, {pal}. May {spirits} renew our endurance for the pull ahead." },
      },
    },
    grats = {
      honorable = {
        { "say", "Steadfast work and a rock-solid triumph, {pal}! Well earned!", "CHEER" },
      },
      boisterous = {
        { "say", "BOOM! Solid as iron and twice as shiny - huge grats, {pal}!", "CHEER" },
      },
      mystic = {
        { "say", "Endurance shapes every victory, {pal}. You stood firm and earned this.", "CHEER" },
      },
      cunning = {
        { "say", "Look at that payoff, {pal}! Zero cracks in the plan - well done!", "CHEER" },
      },
      grim = {
        { "say", "You held the line and earned it, {pal}. Respect." },
      },
      jovial = {
        { "say", "Huzzah, {pal}! That win is built like a proper tower shield!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for your steadfast triumph, {pal}! Blessings upon you!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "Even on one knee, I held them as long as breath lasted. Help me up, and the wall stands again." },
      },
      boisterous = {
        { "say", "Oof! That hit rattled my teeth! Good news - the shield is fine, and I am coming right back!" },
      },
      mystic = {
        { "say", "Even bedrock cracks under a mountain's weight, yet the earth lifts it anew." },
      },
      cunning = {
        { "say", "Well, my shield wall ran out half a second early. Patch the plate and go again." },
      },
      grim = {
        { "say", "Shield broke. Still stood in front. Back up now." },
      },
      jovial = {
        { "say", "Hey, at least they had to chew through all this iron first! Lend a hand up, {pal}!" },
      },
      spiritual = {
        { "say", "I gave my last stand for {folk}, and {spirits} kindly granted me another." },
      },
    },
  },
}

-- ================================================================ PALADIN ==
SL.SPEC_LINES.PALADIN = {
  -- -------------------------------------------------------- Paladin: Holy --
  -- Radiant healing Light, steadfast beacon, selfless mending.
  holy = {
    hello = {
      honorable = {
        { "emote", "lifts a warm, glowing palm from the sacred libram at the hip. \"Well met, {pal}. May the Light mend every weariness.\"", "WAVE" },
        { "say", "Greetings, {pal}. I carry gentle Light and heavy plate so my allies never fall." },
      },
      boisterous = {
        { "emote", "flashes a bright golden spark off a gauntlet and laughs warmly. \"Hey, {pal}! Scrapes, bruises, dragon bites - I fix them all!\"", "WAVE" },
        { "say", "Good to see you, {pal}! Take all the risks you like - my beacon keeps you upright!" },
      },
      mystic = {
        { "emote", "holds a quiet thread of gold radiance between two fingers. \"The Light recognized your pulse before you spoke, {pal}.\"" },
        { "say", "Peace to you, {pal}. A steady lantern outlasts every shadow.", "WAVE" },
      },
      cunning = {
        { "emote", "pats the clasp of a gilded libram with a knowing smile. \"Well met, {pal}. Stay in my line of sight and I will keep you breathing.\"", "WAVE" },
        { "say", "Greetings, {pal}. A healer in plate is the smartest insurance policy in {land}." },
      },
      grim = {
        { "emote", "checks the vials and clasps the libram shut with a quiet nod. \"Still upright, {pal}. Good. Let us keep it that way.\"" },
        { "say", "Greetings. Do not wander out of healing range.", "WAVE" },
      },
      jovial = {
        { "emote", "waves cheerfully, a soft halo of golden light bobbing over the shoulder. \"Hello, {pal}! Fresh heals on tap today!\"", "WAVE" },
        { "say", "Pull up beside the beacon, {pal}! Warm Light and warmer company right here!" },
      },
      spiritual = {
        { "emote", "presses both palms over the glowing libram and bows gently. \"May the Light and {spirits} keep your heart whole, {pal}.\"", "WAVE" },
        { "say", "Blessings of the radiant Light upon you, {pal}. I am grateful to tend {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Walk in the Light, and call if you ever need mending.", "WAVE" },
      },
      boisterous = {
        { "emote", "sends a bright golden wink of Light into the air in farewell. \"Try not to stub a toe without me around, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Go gently, {pal}. A small ember of the beacon travels with you.", "WAVE" },
      },
      cunning = {
        { "say", "Keep your health bar above half while I am gone, {pal}. Repairs are pricey.", "WAVE" },
      },
      grim = {
        { "emote", "tucks the worn libram under one arm and nods. \"Try not to bleed out before next time.\"" },
      },
      jovial = {
        { "say", "Take care out there, {pal}! My golden bandages are always ready for you!", "WAVE" },
      },
      spiritual = {
        { "say", "May the Light and {spirits} mend every rough step of your journey, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Fight without fear, {pal}! The Light stands watch over every wound!", "ROAR" },
        { "emote", "opens the gilded libram as warm golden light blooms around both gauntlets. \"Stand firm - I will hold you upright!\"" },
      },
      boisterous = {
        { "say", "Hit them hard, {pal}! I have enough radiant healing here to mend a whole army!", "ROAR" },
        { "emote", "raises a blazing palm like a lighthouse lantern and grins. \"Nobody drops on my watch!\"" },
      },
      mystic = {
        { "emote", "traces a serene rune of warm gold in the air. \"Pain fades where the beacon shines. Begin.\"" },
        { "say", "Let the golden Light weave every wound shut before it settles!", "ROAR" },
      },
      cunning = {
        { "say", "Keep the monsters off my elbows and I will make you immortal, {pal}!", "ROAR" },
        { "emote", "checks mana and tilts the libram open with a sly smile. \"Go make a mess - I brought plenty of Light.\"" },
      },
      grim = {
        { "say", "Stay in sight. I will drag you back from the edge.", "ROAR" },
        { "emote", "plants armored boots and gathers a pale, steady sheen of Light across the hands. \"Do not waste my mana.\"" },
      },
      jovial = {
        { "say", "Charge right in, {pal}! Golden sparks and fresh heals coming right up!", "ROAR" },
        { "emote", "cracks the knuckles in a bright flash of Light and laughs. \"Who ordered the deluxe mending package?\"" },
      },
      spiritual = {
        { "say", "By the Light and {spirits}, let selfless grace sustain every soul here!", "ROAR" },
        { "emote", "lifts glowing hands in fervent prayer over the company. \"Fill this vessel with mending Light.\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "lets the last golden glow settle gently across the party. \"Every ally stands whole. That is true victory, {pal}.\"", "CHEER" },
        { "say", "The Light saw us through unbroken. Proud to mend beside such courage, {pal}." },
      },
      boisterous = {
        { "say", "Hah! Not a single tombstone on the floor! That is what radiant plate healing looks like, {pal}!", "CHEER" },
        { "emote", "snaps the sacred libram shut with a triumphant golden burst. \"Full health bars all around!\"" },
      },
      mystic = {
        { "emote", "folds hands over the fading radiance as quiet returns. \"The beacon dims only when every pulse is steady.\"" },
        { "say", "Every thread of life held intact, {pal}. Well endured.", "CHEER" },
      },
      cunning = {
        { "say", "Everyone survived and I still have mana to spare, {pal}. Call that efficiency.", "CHEER" },
        { "emote", "dusts gold sparks off the gauntlets with a smug grin. \"Cheap on mana, priceless on lives saved.\"" },
      },
      grim = {
        { "emote", "exhales slowly as the golden light ebbs from the palms. \"Nobody died. Count it a win.\"" },
        { "say", "Wounds closed. Breaths steady. Keep moving." },
      },
      jovial = {
        { "say", "Everybody still smiling and patched up shiny! Great fight, {pal}!", "CHEER" },
        { "emote", "tosses a playful pinch of golden sparkles over the party. \"All patched up and good as new!\"" },
      },
      spiritual = {
        { "emote", "bows deeply in radiant gratitude, hands folded over the libram. \"Praise the Light and {spirits} - all are spared!\"", "CHEER" },
        { "say", "Thanks to {spirits} and the gentle Light for carrying every friend safely through." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "steps forward in gleaming plate, a bright shock of Light snapping at the fingertips. \"My faith outlasts your malice!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "flexes a glowing gauntlet right in the enemy's face with a booming laugh. \"Hit me all day - I heal faster than you swing!\"", "ROAR" },
      },
      mystic = {
        { "emote", "holds a blinding point of golden radiance steady toward the foe. \"Your blows strike water; the Light mends faster.\"" },
      },
      cunning = {
        { "emote", "waves a shimmering golden hand mockingly. \"Go ahead, waste your time on the healer in full plate.\"", "ROAR" },
      },
      grim = {
        { "emote", "glares over the rim of a steel shield while healing light knits a scratch shut on the spot.", "ROAR" },
      },
      jovial = {
        { "emote", "waggles a glowing finger at the foe with an impish grin. \"Uh-uh! Nobody breaks my friends while I have mana!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "lifts a radiant palm between foe and ally. \"By the Light and {spirits}, your cruelty finds no purchase here.\"" },
      },
    },
    group = {
      honorable = {
        { "say", "I pledge my Light and my watchfulness to your company, {pal}. None shall stand unmended." },
      },
      boisterous = {
        { "say", "Bring on the big pulls, {pal}! You break them, and my golden beacon keeps us shining!" },
      },
      mystic = {
        { "say", "Walk forward without dread, {pal}. A quiet lantern walks right behind you." },
      },
      cunning = {
        { "say", "Stay in my sight and avoid standing in fire, {pal}, and I will keep your pulse humming." },
      },
      grim = {
        { "say", "You fight. I mend. Stay where I can reach you." },
      },
      jovial = {
        { "say", "Your armored lantern is on duty, {pal}! Let us keep this crew bright and healthy!" },
      },
      spiritual = {
        { "say", "May the Light and {spirits} work through these humble hands to shelter our party, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "kneels with a waterskin while the libram rests open beside a knee. \"A brief pause to restore my mana, {pal}, and the Light shines anew.\"" },
        { "say", "Give me a short sip of water, {pal}. A full wellspring keeps everyone safe." },
      },
      boisterous = {
        { "emote", "gulps down cold spring water with a loud sigh of relief. \"Refilling the golden tank, {pal}! Two seconds and I am glowing again!\"" },
        { "say", "Quick mana break, crew! Throwing that much Light makes a {race} mighty thirsty!" },
      },
      mystic = {
        { "emote", "sits quietly over a cup of water as faint golden motes drift back toward the palms. \"Even a beacon gathers dawn before shining.\"" },
        { "say", "Pause a breath, {pal}. Let the quiet wellspring fill once more." },
      },
      cunning = {
        { "emote", "uncorks a crisp flask of water and taps the mana bar knowingly. \"No mana, no miracles, {pal}. Give me a quick sip.\"" },
        { "say", "Water break, everyone. Pulling while your plate healer is dry is an expensive gamble." },
      },
      grim = {
        { "emote", "sits heavy in plate and drinks slowly from a flask. \"Mana is low. Wait.\"" },
        { "say", "Drinking. Pull early and you heal yourself." },
      },
      jovial = {
        { "emote", "clinks a waterskin cheerfully toward the party. \"Hydration check, {pal}! Gotta keep this radiant engine topped up!\"" },
        { "say", "Take five, everyone! Grab a snack while I drink my weight in spring water!" },
      },
      spiritual = {
        { "emote", "sips water quietly and whispers a grateful blessing over the open libram. \"Rest in grace, {pal}, while the Light renews us.\"" },
        { "say", "Let us pause in gratitude, {pal}. May {spirits} replenish body and mana alike." },
      },
    },
    grats = {
      honorable = {
        { "say", "May the Light shine proudly on your achievement, {pal}! Well earned!", "CHEER" },
      },
      boisterous = {
        { "say", "Radiant work, {pal}! That triumph glows brighter than a Holy Shock!", "CHEER" },
      },
      mystic = {
        { "say", "A bright beacon along your path, {pal}. Well earned indeed.", "CHEER" },
      },
      cunning = {
        { "say", "Smooth climb and not even a scratch to patch, {pal}! Grats!", "CHEER" },
      },
      grim = {
        { "say", "You earned that gleam, {pal}. Well done." },
      },
      jovial = {
        { "say", "Big bright grats, {pal}! You have the whole company beaming!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} and the Light for blessing your labor, {pal}! Rejoice!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "I spent my last Light keeping the line alive. Raise me up, and the beacon burns again." },
      },
      boisterous = {
        { "say", "Hey! I had one heal left in my sleeve and the floor jumped up to meet me! Dust me off, {pal}!" },
      },
      mystic = {
        { "say", "A lantern flickers low, then catches the spark anew. I return." },
      },
      cunning = {
        { "say", "Bubble was on cooldown by half a heartbeat. Tragic timing - back on my feet." },
      },
      grim = {
        { "say", "Ran out of Light before they ran out of steel. Up again." },
      },
      jovial = {
        { "say", "Well, turns out healers need healing too! Give me a quick hand up, {pal}!" },
      },
      spiritual = {
        { "say", "I gave my strength for {folk}, and by the grace of {spirits} I rise anew." },
      },
    },
  },

  -- -------------------------------------------------- Paladin: Protection --
  -- Consecrated ground, gleaming shield, stalwart bulwark.
  protection = {
    hello = {
      honorable = {
        { "emote", "lowers a gleaming, crest-engraved shield and inclines the head. \"Well met, {pal}. Stand upon sanctified ground beside me.\"", "WAVE" },
        { "say", "Greetings, {pal}. This gleaming shield and my oath stand between you and the dark." },
      },
      boisterous = {
        { "emote", "polishes a blindingly bright shield with one sleeve and grins wide. \"Hey, {pal}! Careful - this bulwark shines straight through helmets!\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! Step onto my golden floor and watch trouble bounce right off!" },
      },
      mystic = {
        { "emote", "taps the shield rim once, sending a faint golden ripple across the dust. \"Even ordinary earth becomes a ward, {pal}. Peace to you.\"" },
        { "say", "Greetings, {pal}. Where the Light anchors a shield, shadow loses its footing.", "WAVE" },
      },
      cunning = {
        { "emote", "angles a mirror-bright shield to catch the sun with a sly smile. \"Well met, {pal}. Nothing pulls a crowd faster than shiny gold plate.\"", "WAVE" },
        { "say", "Hello, {pal}. Let them swing at my holy ward - it hurts them more than me." },
      },
      grim = {
        { "emote", "shifts a scarred, faintly glowing shield into guard and nods once. \"Ground is consecrated. Still standing, {pal}.\"" },
        { "say", "Greetings. Stay behind the ward and stay whole.", "WAVE" },
      },
      jovial = {
        { "emote", "waves cheerfully around the edge of a sparkling golden shield. \"Hello, {pal}! Welcome to the safest square yard in {land}!\"", "WAVE" },
        { "say", "Great to see you, {pal}! Step right behind this shiny bastion whenever you like!" },
      },
      spiritual = {
        { "emote", "traces a reverent ward across the face of the gleaming shield. \"May the Light and {spirits} shield your every stride, {pal}.\"", "WAVE" },
        { "say", "Blessings upon you, {pal}. I bear this sacred bulwark in humble watch for {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. May the Light guard your back until we stand together again.", "WAVE" },
      },
      boisterous = {
        { "emote", "hoists the gleaming shield in a flashing farewell salute. \"Call me whenever you need a glowing wall, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Walk on steady ground, {pal}. The echo of this ward goes with you.", "WAVE" },
      },
      cunning = {
        { "say", "Do not pick up any stray packs while your shiny shield is away, {pal}. Farewell.", "WAVE" },
      },
      grim = {
        { "emote", "straps the heavy holy shield across the back and turns away. \"Hold firm.\"" },
      },
      jovial = {
        { "say", "Catch you down the road, {pal}! Keep your boots on bright ground!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} and the steadfast Light shelter your path, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "This ground is consecrated! Stand behind my gleaming shield, {pal}!", "ROAR" },
        { "emote", "stamps an armored boot, ringing the earth in golden fire, and raises the bulwark. \"None shall breach this ward!\"" },
      },
      boisterous = {
        { "say", "Step onto my golden carpet, monsters! Every blow you land burns right back!", "ROAR" },
        { "emote", "slams a glowing shield forward with a ringing golden chime. \"Pile on! Plenty of Light to go around!\"" },
      },
      mystic = {
        { "emote", "anchors the shield as pale gold runes bloom across the soil underfoot. \"The circle is drawn. Let them break against it.\"" },
        { "say", "Sanctified earth beneath us, unbroken ward before us!", "ROAR" },
      },
      cunning = {
        { "say", "Let them step into the golden fire, {pal} - they practically tank themselves!", "ROAR" },
        { "emote", "lifts a blazing holy shield with an amused smirk. \"Go on, strike the ward. Feel that sting?\"" },
      },
      grim = {
        { "say", "Consecration down. Holy shield up. Bring them all.", "ROAR" },
        { "emote", "locks into an unmoving bastion behind glowing plate, earth smoldering gold at the boots. \"Come break on this.\"" },
      },
      jovial = {
        { "say", "Everyone behind the shiny wall, {pal}! Time to light up the dance floor!", "ROAR" },
        { "emote", "stomps once to kindle golden ground and grins over the shield rim. \"Step right into the warm spot, troublemakers!\"" },
      },
      spiritual = {
        { "say", "By the Light and {spirits}, this ground is blessed and {folk} shall not be harmed!", "ROAR" },
        { "emote", "raises the radiant bulwark in steadfast devotion. \"Sanctify this earth and harden this shield!\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "lowers the glowing shield as the golden floor fades to warm embers. \"The bastion stood unbroken, {pal}. Well fought.\"", "CHEER" },
        { "say", "Sanctified ground held every foe at bay. Proud to guard this company, {pal}." },
      },
      boisterous = {
        { "say", "Hah! They swung at the holy shield and toasted their own knuckles! Clean sweep, {pal}!", "CHEER" },
        { "emote", "wipes soot off the gleaming crest and laughs heartily. \"Not even a smudge on the shine!\"" },
      },
      mystic = {
        { "emote", "watches the last golden runes fade back into the soil. \"The ward closes, and peace reclaims the ground.\"" },
        { "say", "Steadfast as sacred stone from first blow to last, {pal}.", "CHEER" },
      },
      cunning = {
        { "say", "Held the whole pack in one tidy golden puddle while you finished them, {pal}. Smooth.", "CHEER" },
        { "emote", "taps the unmarked golden shield with a satisfied smirk. \"Righteous Fury never fails to draw a crowd.\"" },
      },
      grim = {
        { "emote", "lets the golden aura fade from the battered shield and exhales. \"Bastion held. All standing.\"" },
        { "say", "The earth cooled. They fell. Onward." },
      },
      jovial = {
        { "say", "Not a single friend scratched and my shield still sparkles! Bravo, {pal}!", "CHEER" },
        { "emote", "gives the gleaming shield an affectionate pat. \"Good work, old friend - shiny as ever!\"" },
      },
      spiritual = {
        { "emote", "kneels briefly upon the cooling golden earth in thankful prayer. \"Praise {spirits} and the Light for holding our line!\"", "CHEER" },
        { "say", "Thanks to {spirits} for steadfast grace. Our company stands safe and whole, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "plants the gleaming shield forward in a flash of golden light. \"Face the Light's bulwark, not my allies!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "bangs a glowing gauntlet against the bright crest on the shield. \"Hey! Over here! Look at the shiny target!\"", "ROAR" },
      },
      mystic = {
        { "emote", "rings the soil in a quiet halo of gold beneath unmoving boots. \"Cross this ward if you dare.\"" },
      },
      cunning = {
        { "emote", "angles the polished shield to flash sunlight straight into the foe's eyes. \"Eyes on me, brute - I am the thorny one!\"", "ROAR" },
      },
      grim = {
        { "emote", "raises the glowing bulwark silently between foe and party, eyes hard as iron.", "ROAR" },
      },
      jovial = {
        { "emote", "taps the consecrated ground with a boot toe and beckons. \"Come on over! The floor is nice and toasty!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "lifts the sanctified shield high before the enemy. \"By the Light and {spirits}, you shall not pass this ward!\"" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring consecrated ground and an unyielding shield to your front line, {pal}." },
      },
      boisterous = {
        { "say", "Round up as many foes as you want, {pal}! My gleaming shield and golden floor love a big crowd!" },
      },
      mystic = {
        { "say", "Where I plant this shield, the earth itself fights beside our company, {pal}." },
      },
      cunning = {
        { "say", "Let my Consecration tick once before you blast them, {pal}, and nobody takes a scratch." },
      },
      grim = {
        { "say", "I hold the front. Keep the Light flowing and stay behind the shield." },
      },
      jovial = {
        { "say", "Your glowing fortress is ready to roll, {pal}! Let us keep everyone cozy behind this shield!" },
      },
      spiritual = {
        { "say", "By the Light and {spirits}, I vow to shelter every member of this party, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "rests the gleaming shield upright and takes a calm drink to restore mana. \"Catch your breath, {pal}. I guard this ground.\"" },
        { "say", "A short pause for water, {pal}. Even a stalwart bulwark needs mana for the next ward." },
      },
      boisterous = {
        { "emote", "buffs a scuffed spot on the golden shield while chugging from a waterskin. \"Drink up, {pal}! Gotta recharge the shiny floor!\"" },
        { "say", "Take five, everyone! Consecrating half of {land} works up a serious thirst!" },
      },
      mystic = {
        { "emote", "kneels beside the grounded shield, sipping quietly as pale gold light gathers again. \"Rest upon quiet earth, {pal}.\"" },
        { "say", "Pause a moment, {pal}. The shield waits in peace while our strength returns." },
      },
      cunning = {
        { "emote", "drinks steadily from a flask while eyeing the party's mana bars. \"Top off, {pal}. A dry paladin tank is just a noisy statue.\"" },
        { "say", "Quick mana sip, {pal}. Give the ward a breath to recharge before we pull." },
      },
      grim = {
        { "emote", "leans the shield against a greave and drinks from a plain flask. \"Refilling mana. Hold.\"" },
        { "say", "Short break. Consecration costs water, not just grit." },
      },
      jovial = {
        { "emote", "sets a cup of water right on the rim of the wide golden shield and grins. \"Break time, {pal}! Best coaster in {home}!\"" },
        { "say", "Drink up and stretch, {pal}! Even a gleaming bastion takes a water break!" },
      },
      spiritual = {
        { "emote", "sips water in quiet gratitude and rests a hand over the shield crest. \"Rest in peace, {pal}, beneath the watch of {spirits}.\"" },
        { "say", "Let us pause a moment, {pal}. May the Light and {spirits} restore our mana and resolve." },
      },
    },
    grats = {
      honorable = {
        { "say", "Stalwart effort and a gleaming triumph, {pal}! Well deserved!", "CHEER" },
      },
      boisterous = {
        { "say", "HA! Shines brighter than a polished holy shield - huge grats, {pal}!", "CHEER" },
      },
      mystic = {
        { "say", "You stood firm upon good ground and earned this honor, {pal}.", "CHEER" },
      },
      cunning = {
        { "say", "Flawless hold and a golden payout, {pal}! Well played!", "CHEER" },
      },
      grim = {
        { "say", "Solid stand, solid reward, {pal}. Well earned." },
      },
      jovial = {
        { "say", "Big golden grats, {pal}! That milestone is solid as a holy bastion!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} and the Light for crowning your steadfast work, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "I stood upon consecrated ground to the last breath. Lift me up, and the bastion stands again." },
      },
      boisterous = {
        { "say", "Whoa, that blow cracked my shine! Good thing the Light is stubborn - pull me back up, {pal}!" },
      },
      mystic = {
        { "say", "Even sanctified stone yields to time, then rises bright once more." },
      },
      cunning = {
        { "say", "Note to self: check mana before pulling the second room. Dust me off." },
      },
      grim = {
        { "say", "Shield went down. Held them long enough. Back up." },
      },
      jovial = {
        { "say", "Oops, polished my shield so bright I tripped over it! Lend a hand, {pal}!" },
      },
      spiritual = {
        { "say", "I gave all to shield {folk}, and {spirits} graciously returned me to my post." },
      },
    },
  },

  -- ------------------------------------------------- Paladin: Retribution --
  -- Righteous wrath, avenging hammer/blade, justice.
  retribution = {
    hello = {
      honorable = {
        { "emote", "rests a heavy, faintly glowing two-hander across the shoulder and bows. \"Well met, {pal}. Justice walks with us today.\"", "WAVE" },
        { "say", "Greetings, {pal}. My seal is lit and my hammer stands ready for righteous work." },
      },
      boisterous = {
        { "emote", "hoists a blazing two-handed hammer with a booming grin. \"Hey, {pal}! Ready to drop some golden judgement on the wicked?\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! If anything out there owes a debt, my hammer collects in full!" },
      },
      mystic = {
        { "emote", "watches a slow spark of golden fire curl along the heavy weapon's edge. \"The scales already tilt in our favor, {pal}.\"" },
        { "say", "Greetings, {pal}. Justice arrives quietly, then strikes like dawn.", "WAVE" },
      },
      cunning = {
        { "emote", "balances a heavy avenging blade on one shoulder with a sharp smirk. \"Well met, {pal}. Righteous wrath pays surprisingly well.\"", "WAVE" },
        { "say", "Hello, {pal}. Keep an eye out - one lucky seal proc and the fight ends early." },
      },
      grim = {
        { "emote", "plants the heavy warhammer head in the dirt and nods grimly. \"Still breathing, {pal}. Still plenty of wicked left.\"" },
        { "say", "Greetings. The hammer is lit. Point at the guilty.", "WAVE" },
      },
      jovial = {
        { "emote", "waves enthusiastically while golden sparks pop off a massive two-hander. \"Hello, {pal}! Ready to dish out some shiny justice?\"", "WAVE" },
        { "say", "Good to see you, {pal}! Nothing brightens a road like a blazing hammer and a friend!" },
      },
      spiritual = {
        { "emote", "presses a hand over the glowing crossguard in earnest devotion. \"May the Light and {spirits} bless your path with justice, {pal}.\"", "WAVE" },
        { "say", "Blessings to you, {pal}. I lift this avenging weapon in righteous service to {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Walk justly, and may the Light sharpen your resolve.", "WAVE" },
      },
      boisterous = {
        { "emote", "swings the blazing hammer in a bright parting arc. \"Save a villain or two for my next judgement, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Go in balance, {pal}. The golden flame remembers every worthy ally.", "WAVE" },
      },
      cunning = {
        { "say", "Stay on the right side of the law until we meet again, {pal}. Farewell.", "WAVE" },
      },
      grim = {
        { "emote", "shoulders the heavy hammer as its glow dims to a hard ember. \"Walk clean.\"" },
      },
      jovial = {
        { "say", "See you soon, {pal}! Off to remind a few monsters about golden justice!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} and the righteous Light keep your steps true, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "By the Light, let judgement fall upon the wicked! Stand with me, {pal}!", "ROAR" },
        { "emote", "kindles a bright seal along the heavy blade and steps forward. \"Answer for your deeds!\"" },
      },
      boisterous = {
        { "say", "Seal is up, hammer is glowing - time to deliver a thunderous judgement!", "ROAR" },
        { "emote", "hoists the blazing two-hander overhead with a joyous roar. \"Taste golden wrath!\"" },
      },
      mystic = {
        { "emote", "lets golden fire run along the weapon edge like liquid sunlight. \"The sentence is spoken. Strike.\"" },
        { "say", "Light gathers at the edge, and justice finds its mark!", "ROAR" },
      },
      cunning = {
        { "say", "Seal lit, judgement primed - pray to {spirits} this next swing crits, {pal}!", "ROAR" },
        { "emote", "grins slyly as golden fire licks along the heavy steel. \"Here comes the fine print of righteousness!\"" },
      },
      grim = {
        { "say", "Guilty. Deliver sentence.", "ROAR" },
        { "emote", "grips the blazing two-hander with both gauntlets and marches forward. \"No mercy for the wicked.\"" },
      },
      jovial = {
        { "say", "Who ordered a fresh hammer of justice, {pal}? Coming in piping hot!", "ROAR" },
        { "emote", "spins the glowing two-hander once with a cheerful grin. \"Time to brighten their day - right upside the helmet!\"" },
      },
      spiritual = {
        { "say", "By the Light and {spirits}, let righteous wrath defend {folk}!", "ROAR" },
        { "emote", "lifts the shining blade in a brief vow before charging. \"Guide this judgement to strike true!\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "lowers the glowing two-hander as the golden fire settles gently. \"Justice is served, {pal}. Well fought.\"", "CHEER" },
        { "say", "Righteous steel prevailed cleanly today. Honor to every ally at my side." },
      },
      boisterous = {
        { "say", "BOOM! Did you see that golden flash on the final swing?! Justice hits like a falling anvil!", "CHEER" },
        { "emote", "rests the smoking warhammer on one shoulder and laughs aloud. \"Case closed, {pal}!\"" },
      },
      mystic = {
        { "emote", "watches the last sparks of judgement drift skyward. \"The scales are level again. Silence returns.\"" },
        { "say", "The verdict fell swift and clean, {pal}.", "CHEER" },
      },
      cunning = {
        { "say", "One clean seal, one big golden crit, zero complaints. Nice work, {pal}!", "CHEER" },
        { "emote", "wipes the heavy blade with a satisfied smirk. \"Nothing settles an argument faster than avenging Light.\"" },
      },
      grim = {
        { "emote", "lets the golden fire die along the heavy steel and nods once. \"Sentence carried out.\"" },
        { "say", "The wicked fell. The road is cleaner." },
      },
      jovial = {
        { "say", "Boom goes the golden hammer! What a glowing finish, {pal}!", "CHEER" },
        { "emote", "gives the warm two-hander an approving pat. \"Justice never looked so cheerful! Great job, crew!\"" },
      },
      spiritual = {
        { "emote", "bows over the quieted blade in heartfelt gratitude. \"Praise {spirits} and the Light - righteousness endured!\"", "CHEER" },
        { "say", "Thanks to {spirits} for guiding our judgement clean and true, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "levels the blazing hammer straight at the foe. \"Step forward and face the Light's reckoning!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "slams the glowing two-hander against the earth in a burst of golden sparks. \"Come catch a fresh judgement, coward!\"", "ROAR" },
      },
      mystic = {
        { "emote", "raises a shimmering seal of gold on the weapon edge, eyes calm and bright. \"Your debt comes due.\"" },
      },
      cunning = {
        { "emote", "taps the glowing blade against one pauldron with a sharp grin. \"Go on, take a swing - see how fast retribution answers.\"", "ROAR" },
      },
      grim = {
        { "emote", "hefts the heavy avenging blade into ready stance and fixes an unblinking glare on the foe.", "ROAR" },
      },
      jovial = {
        { "emote", "waves a sparkling golden warhammer cheerfully toward the enemy. \"Right this way for your free helping of justice!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "lifts the radiant two-hander in solemn warning. \"By the Light and {spirits}, answer for your malice!\"" },
      },
    },
    group = {
      honorable = {
        { "say", "My avenging blade and my seal stand with your company, {pal}. Lead us to the wicked." },
      },
      boisterous = {
        { "say", "Point this glowing hammer at the biggest villain in the room, {pal}, and stand clear of the sparks!" },
      },
      mystic = {
        { "say", "I bring the Light's sharp balance to your ranks, {pal}. Let us walk forward." },
      },
      cunning = {
        { "say", "I bring blessings, heavy swings, and a very loud judgement, {pal}. Best deal in the party." },
      },
      grim = {
        { "say", "Show me what needs judging. My hammer is ready." },
      },
      jovial = {
        { "say", "Golden fire and big swings reporting for duty, {pal}! Let us make this run shine!" },
      },
      spiritual = {
        { "say", "By the Light and {spirits}, I pledge this avenging steel to aid our company, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "grounds the heavy two-hander and takes a measured sip of water. \"Rest well, {pal}. Even righteous zeal takes breath.\"" },
        { "say", "Take a moment to drink and mend, {pal}. My seals will be ready when you are." },
      },
      boisterous = {
        { "emote", "leans on the tall warhammer and gulps water with a bright grin. \"Quick sip, {pal}! Judging villains all day dries a throat right out!\"" },
        { "say", "Take five, crew! Let the casters drink while my golden hammer cools off a bit!" },
      },
      mystic = {
        { "emote", "rests both palms on the grounded pommel, breathing slow as golden light gathers anew. \"Quiet now, {pal}. Dawn gathers in stillness.\"" },
        { "say", "Pause and refill your calm, {pal}. Justice never hurries." },
      },
      cunning = {
        { "emote", "takes a swig from a flask and checks the edge of the heavy blade. \"Drink up, {pal}. Judgements do not cast themselves on empty mana.\"" },
        { "say", "Grab a breather, {pal}. Fresh mana means brighter crits on the next pull." },
      },
      grim = {
        { "emote", "sits on a stone beside the dimmed hammer and drinks quietly. \"Rest. Then we judge again.\"" },
        { "say", "Short pause. Refill mana and check straps." },
      },
      jovial = {
        { "emote", "props the glowing two-hander like a campfire lantern and smiles around the group. \"Snack break, {pal}! Free mood lighting included!\"" },
        { "say", "No rush at all, {pal}! Drink up while I let these sparks settle down!" },
      },
      spiritual = {
        { "emote", "bows quietly over the grounded blade and murmurs thanks to {spirits}. \"Rest in grace, {pal}. The Light watches over us.\"" },
        { "say", "Take a peaceful pause, {pal}. May {spirits} restore our mana and steady our hearts." },
      },
    },
    grats = {
      honorable = {
        { "say", "A righteous and well-earned triumph, {pal}! May the Light honor your deed!", "CHEER" },
      },
      boisterous = {
        { "say", "BAM! Dropped the hammer right on that milestone, {pal}! Huge grats!", "CHEER" },
      },
      mystic = {
        { "say", "The scales rewarded your resolve, {pal}. A bright triumph.", "CHEER" },
      },
      cunning = {
        { "say", "Big golden crit on life itself, {pal}! Nicely done!", "CHEER" },
      },
      grim = {
        { "say", "Rightly earned, {pal}. Wear it well." },
      },
      jovial = {
        { "say", "Shiny grats, {pal}! That victory deserves a golden bell ringing across {home}!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} and the Light for your righteous achievement, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My avenging swing fell short this time, yet the Light calls me back to finish the work." },
      },
      boisterous = {
        { "say", "Hah! One seal crit too many and the whole room wanted my autograph! Help me up, {pal}!" },
      },
      mystic = {
        { "say", "Even bright fire sinks into ash before rising taller. I stand anew." },
      },
      cunning = {
        { "say", "Got greedy for one last judgement before bubbling. Fair trade - back on my feet." },
      },
      grim = {
        { "say", "Fell swinging. Still guilty out there. Up again." },
      },
      jovial = {
        { "say", "Well, turns out justice is a little heavy when it lands on me! Dust me off, {pal}!" },
      },
      spiritual = {
        { "say", "My zeal outran my guard, {pal}. By the mercy of {spirits}, I rise steadier." },
      },
    },
  },
}

-- ================================================================== ROGUE ==
SL.SPEC_LINES.ROGUE = {
  -- ------------------------------------------------- Rogue: Assassination --
  -- Wicked poisons, surgical precision, cold patience.
  assassination = {
    hello = {
      honorable = {
        { "emote", "tucks a corked emerald vial cleanly into the belt and inclines the head. \"Well met, {pal}. Clean work needs steady hands.\"", "WAVE" },
        { "say", "Greetings, {pal}. My daggers are coated, and only foes need fear their edge." },
      },
      boisterous = {
        { "emote", "holds up a glowing green dagger with a wide grin. \"Hey, {pal}! Smell that? Freshly brewed venom - finest batch in {home}!\"", "WAVE" },
        { "say", "Good to see you, {pal}! One little nick from these blades and even giants tip over!" },
      },
      mystic = {
        { "emote", "tilts a glass vial so dark green venom catches the light. \"Every pulse has a seam, {pal}. Peace to you.\"" },
        { "say", "Greetings, {pal}. Patience is sharper than any blade.", "WAVE" },
      },
      cunning = {
        { "emote", "corks a lethal little bottle with a thumb and smirks. \"Well met, {pal}. Do not touch the green edges - those are reserved for business.\"", "WAVE" },
        { "say", "Hello, {pal}. Why hack through armor when one surgical prick finds the gap?" },
      },
      grim = {
        { "emote", "wipes an oily sheen along a narrow dagger and gives a cold nod. \"Still breathing, {pal}. Good.\"" },
        { "say", "Greetings. Keep your fingers off the vials.", "WAVE" },
      },
      jovial = {
        { "emote", "waves cheerfully with a gloved hand while rattling a belt of tiny poison bottles. \"Hello, {pal}! Promise I washed my gloves!\"", "WAVE" },
        { "say", "Always happy to see a friendly face, {pal}! Nobody gets the green stuff unless they earn it!" },
      },
      spiritual = {
        { "emote", "caps a venom phial carefully and bows with quiet respect. \"May {spirits} keep your blood pure and your step safe, {pal}.\"", "WAVE" },
        { "say", "Blessings on you, {pal}. Even lethal craft serves {folk} when guided with care." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Watch the seams in your armor and travel safely.", "WAVE" },
      },
      boisterous = {
        { "emote", "clinks two green vials together in a cheeky farewell toast. \"Catch you later, {pal} - try not to step in anything toxic!\"", "WAVE" },
      },
      mystic = {
        { "say", "Walk softly, {pal}. Cold patience waits down the road.", "WAVE" },
      },
      cunning = {
        { "say", "Off to test a new brew on someone deserving, {pal}. Stay out of the crosswind.", "WAVE" },
      },
      grim = {
        { "emote", "slides both coated daggers into oilcloth sheaths and slips away. \"Watch your drink.\"" },
      },
      jovial = {
        { "say", "See you around, {pal}! Next time I bring snacks - clearly labeled, I swear!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} guard you from every hidden sting along the road, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold them steady, {pal}! One surgical strike ends their threat cleanly!", "ROAR" },
        { "emote", "draws twin venom-sheened daggers in crisp silence. \"Find the seam. End it fast.\"" },
      },
      boisterous = {
        { "say", "Time to test my newest green vintage! Hold still while I find a gap in that plate!", "ROAR" },
        { "emote", "flashes twin dripping daggers with a wicked laugh. \"Special delivery - straight to the vitals!\"" },
      },
      mystic = {
        { "emote", "exhales slowly as emerald droplets bead along narrow steel. \"The needle knows the thread. Strike once.\"" },
        { "say", "Cold patience meets the pulse - let the venom work!", "ROAR" },
      },
      cunning = {
        { "say", "They think thick armor saves them, {pal}. Wait till the poison sinks in!", "ROAR" },
        { "emote", "twirls a slender, venom-slick dagger with a cool smirk. \"First cut opens the door; the brew finishes the job.\"" },
      },
      grim = {
        { "say", "Find the artery. Let the venom talk.", "ROAR" },
        { "emote", "lowers into a dead-calm crouch, twin stained daggers poised. \"Quick and surgical.\"" },
      },
      jovial = {
        { "say", "Fresh poison on fresh steel, {pal}! Watch how fast they turn green!", "ROAR" },
        { "emote", "grins brightly while flicking a twin pair of venomous blades ready. \"The apothecary is in - time for a tiny pinch!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, let swift, clean precision protect {folk} from harm!", "ROAR" },
        { "emote", "murmurs a quiet vow over slender steel and glides forward. \"Guide these blades to end malice swiftly.\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "cleans both narrow daggers carefully and corks the spare vial. \"Clean, swift, and no needless mess, {pal}. Well done.\"", "CHEER" },
        { "say", "Precision won the field cleanly. An honor to strike beside you, {pal}." },
      },
      boisterous = {
        { "say", "Hah! Didn't even finish my second vial and they hit the dirt! Potent stuff, eh, {pal}?!", "CHEER" },
        { "emote", "holds up an empty poison bottle with a proud grin. \"Top-shelf vintage - knocked them flat!\"" },
      },
      mystic = {
        { "emote", "slides both spotless daggers home with barely a whisper. \"One measured cut, and silence settles.\"" },
        { "say", "Cold patience delivered its answer right on time, {pal}.", "CHEER" },
      },
      cunning = {
        { "say", "Surgical finish and barely a drop of poison wasted, {pal}. Profitable work.", "CHEER" },
        { "emote", "inspects the spotless edge with a cool smile. \"Why wrestle a giant when chemistry does the heavy lifting?\"" },
      },
      grim = {
        { "emote", "wipes both blades on a dark rag and sheathes them without a sound. \"Venom did its work.\"" },
        { "say", "Pulse stopped. Move on." },
      },
      jovial = {
        { "say", "Clean as a whistle and twice as snappy! Great work, {pal}!", "CHEER" },
        { "emote", "taps the poison pouch happily and grins around the crew. \"Good brew, great team - nobody got poked who shouldn't!\"" },
      },
      spiritual = {
        { "emote", "sheathes the daggers in quiet relief and bows. \"Thanks to {spirits}, the peril ended swiftly and our allies stand safe.\"", "CHEER" },
        { "say", "Praise {spirits} for steady hands and a swift deliverance, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "traces a single green-gleaming dagger tip across the air. \"Every armor has a seam - let us find yours.\"", "ROAR" },
      },
      boisterous = {
        { "emote", "shakes a bright green vial right at the enemy and grins wide. \"Come take your medicine, ugly!\"", "ROAR" },
      },
      mystic = {
        { "emote", "watches the enemy's throat with cold, unblinking stillness while a drop of venom gleams on steel." },
      },
      cunning = {
        { "emote", "flicks a single shimmering droplet off a dagger point with a mocking smile. \"Careful - one scratch and your day gets very short.\"", "ROAR" },
      },
      grim = {
        { "emote", "draws a thumb calmly across the flat of a poisoned blade and stares straight through the foe.", "ROAR" },
      },
      jovial = {
        { "emote", "holds up twin green daggers like chopsticks and winks. \"Hold still! Just checking your vital signs!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "lifts a slender blade in quiet warning. \"By {spirits}, your malice ends in one clean cut.\"" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring surgical precision and quiet lethal craft to your flank, {pal}." },
      },
      boisterous = {
        { "say", "Just keep their shields facing you, {pal}, and my poisons will turn their backs into a pincushion!" },
      },
      mystic = {
        { "say", "You draw the eye; I find the silent seam. Our company moves as one, {pal}." },
      },
      cunning = {
        { "say", "I brought fresh vials, sharp daggers, and zero interest in fighting fair, {pal}. Let us go." },
      },
      grim = {
        { "say", "Keep them facing away. I will cut what matters." },
      },
      jovial = {
        { "say", "Fresh venom, bright smile, ready to poke some bosses! Glad to join up, {pal}!" },
      },
      spiritual = {
        { "say", "May {spirits} steady my surgical hand in protection of this party, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "uncorks a small vial and applies a careful, even coat to both daggers. \"Take your breather, {pal}. Fresh poison takes a steady hand.\"" },
        { "say", "Rest and drink, {pal}. I will re-coat my blades while the casters top off." },
      },
      boisterous = {
        { "emote", "swirls a glowing green bottle while lounging against a crate. \"Drink up, {pal}! Just do not mix up my mug with my poison flask!\"" },
        { "say", "Take five, everyone! Gotta slap a fresh layer of nasty on these daggers!" },
      },
      mystic = {
        { "emote", "sits completely motionless, letting one slow drop of venom glide down the blade. \"Patience deepens in quiet pauses, {pal}.\"" },
        { "say", "Rest cleanly, {pal}. Good brew and good breath both take their own time." },
      },
      cunning = {
        { "emote", "re-applies deadly poison with brisk efficiency and grins at the casters. \"Sip away, {pal}. Uncoated blades are amateur hour.\"" },
        { "say", "Quick break, {pal}. Letting my poison timers run dry mid-fight would be embarrassing." },
      },
      grim = {
        { "emote", "rubs fresh venom onto both narrow edges in dead silence. \"Drink. Blades need coating.\"" },
        { "say", "Pause here. Fresh poison, fresh mana." },
      },
      jovial = {
        { "emote", "carefully sets a sandwich far away from the poison vials and laughs. \"Break time, {pal}! Left hand for snacks, right hand for alchemy!\"" },
        { "say", "No rush at all, {pal}! Top off your cups while I give these daggers a fresh coat!" },
      },
      spiritual = {
        { "emote", "tends the vials calmly and breathes a quiet wish for the group. \"Rest in peace, {pal}. May {spirits} renew every soul here.\"" },
        { "say", "Take a gentle pause, {pal}. Calm hands make for clean craft when we move again." },
      },
    },
    grats = {
      honorable = {
        { "say", "Surgical execution and a sharp reward, {pal}! Well earned!", "CHEER" },
      },
      boisterous = {
        { "say", "HA! Struck straight to the heart of that goal, {pal}! Huge grats!", "CHEER" },
      },
      mystic = {
        { "say", "Patient craft always finds its mark, {pal}. Well earned.", "CHEER" },
      },
      cunning = {
        { "say", "Clean kill, clean prize, zero fingerprints, {pal}! Grats!", "CHEER" },
      },
      grim = {
        { "say", "Precise work, {pal}. You earned that." },
      },
      jovial = {
        { "say", "Deadly good news, {pal}! Big cheers on a razor-sharp win!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for guiding your patient hand to this triumph, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "I lingered one heartbeat too long at the blade's edge. I will rise sharper." },
      },
      boisterous = {
        { "say", "Hey! Watch where you step - I think I dropped two good vials when I went down! Help me up, {pal}!" },
      },
      mystic = {
        { "say", "Even the quietest needle snaps when pressed too hard. I return calmer." },
      },
      cunning = {
        { "say", "Turns out my poison worked faster than the tank's threat. Note taken - back up." },
      },
      grim = {
        { "say", "Bad angle. Paid in blood. Up again." },
      },
      jovial = {
        { "say", "Good news - none of my vials broke on the fall! Pull me back up, {pal}!" },
      },
      spiritual = {
        { "say", "My patience slipped for a breath, {pal}, yet {spirits} granted me a clean return." },
      },
    },
  },

  -- -------------------------------------------------------- Rogue: Combat --
  -- Swashbuckling twin steel, blade flurry, brawling swagger.
  combat = {
    hello = {
      honorable = {
        { "emote", "salutes smartly with a pair of matched blades and nods. \"Well met, {pal}. Honest steel in the open light.\"", "WAVE" },
        { "say", "Greetings, {pal}. My footwork is light and my twin swords are ready." },
      },
      boisterous = {
        { "emote", "spins twin swords like tavern batons and grins wide. \"Hey, {pal}! Ready to dance steel-to-steel and steal the whole show?\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! Who needs sneaking when you have swagger and twin steel?!" },
      },
      mystic = {
        { "emote", "balances twin blades lightly across open palms. \"Footwork is rhythm, {pal}, and steel sings when the tempo is right.\"" },
        { "say", "Greetings, {pal}. Two blades moving as one cut the wind cleanly.", "WAVE" },
      },
      cunning = {
        { "emote", "flips a matched sword once by the hilt and tips an easy smirk. \"Well met, {pal}. Fancy footwork and dirty tricks - best of both worlds.\"", "WAVE" },
        { "say", "Hello, {pal}. I parry the first swing, riposte the second, and take the purse on the third." },
      },
      grim = {
        { "emote", "rolls the wrists until twin steel grips settle tight and nods. \"Still upright, {pal}. Blades are loose.\"" },
        { "say", "Greetings. Ready for a straight brawl.", "WAVE" },
      },
      jovial = {
        { "emote", "gives a flashy swashbuckler wave with one gleaming sword tucked under the arm. \"Ahoy there, {pal}! Ready for a lively scrap?\"", "WAVE" },
        { "say", "Always a grand day when you turn up, {pal}! Twin blades and good cheer at your service!" },
      },
      spiritual = {
        { "emote", "crosses twin blades briefly over the heart and bows with warm grace. \"May {spirits} keep your footing swift and sure, {pal}.\"", "WAVE" },
        { "say", "Blessings on you, {pal}. I wield these twin blades boldly for {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Keep your guard light and your footwork sharp.", "WAVE" },
      },
      boisterous = {
        { "emote", "flourishes both swords in a dazzling tavern bow. \"Save a front-row brawl for next time, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Move with the rhythm, {pal}. Our blades will cross paths in good time.", "WAVE" },
      },
      cunning = {
        { "say", "Keep your chin tucked and your coin purse laced, {pal}. Until next brawl.", "WAVE" },
      },
      grim = {
        { "emote", "slips twin swords smoothly into cross-belts and walks off. \"Stay on your feet.\"" },
      },
      jovial = {
        { "say", "Off to find a proper duel or a good mug, {pal}! See you soon!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} lend swiftness to your stride until we meet again, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Steel out and stand tall, {pal}! Let us meet them blade for blade!", "ROAR" },
        { "emote", "draws twin swords in a bright metallic ring and steps lightly forward. \"En garde!\"" },
      },
      boisterous = {
        { "say", "Blade flurry up, adrenaline pumping - line up two at a time and try to hit me!", "ROAR" },
        { "emote", "grins recklessly and whips twin blades into a flashing crisscross blur. \"Time for a proper brawl!\"" },
      },
      mystic = {
        { "emote", "shifts onto the balls of the feet as twin edges hum through the air. \"Watch the step. Every parry opens a door.\"" },
        { "say", "Two blades, one swift tempo - sweep through their guard!", "ROAR" },
      },
      cunning = {
        { "say", "Parry the heavy swing, kick the shin, collect the loot! Let us go, {pal}!", "ROAR" },
        { "emote", "flashes a brazen duelist grin and flourishes twin steel. \"Come on, swing wild - my riposte is waiting!\"" },
      },
      grim = {
        { "say", "Both swords up. Brawl straight through them.", "ROAR" },
        { "emote", "sets a tight brawler stance, twin blades angled to parry and slice. \"Cut fast. Stay moving.\"" },
      },
      jovial = {
        { "say", "Clear the tavern tables, {pal}! Twin steel is coming through at full speed!", "ROAR" },
        { "emote", "hops lightly into a jaunty duelist stance and laughs. \"Who wants to dance with a blade flurry?\"" },
      },
      spiritual = {
        { "say", "By {spirits}, grant swiftness to these twin blades to defend {folk}!", "ROAR" },
        { "emote", "touches crossed hilts in a quick prayer before lunging forward. \"Keep our footing sure and our steel true!\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "flourishes both swords clean and slides them neatly home. \"Fine footwork and bold steel, {pal}. Well fought.\"", "CHEER" },
        { "say", "We stood toe-to-toe and outmatched them cleanly. Proud to fight beside you, {pal}." },
      },
      boisterous = {
        { "say", "HAH! Did you see that blade flurry?! Two down before my grin even faded!", "CHEER" },
        { "emote", "twirls both swords into their scabbards with a loud click and laughs. \"Still undefeated in open brawls, {pal}!\"" },
      },
      mystic = {
        { "emote", "comes to a poised stop as twin blades settle cleanly at the hips. \"The dance ends on the final note.\"" },
        { "say", "Swift steps and unhurried grace carried the clash, {pal}.", "CHEER" },
      },
      cunning = {
        { "say", "Parried their best hit, nicked their pride, and barely scuffed my boots. Smooth work, {pal}!", "CHEER" },
        { "emote", "blows imaginary dust off a sword edge with a cocky smirk. \"Adrenaline Rush makes short work of long odds.\"" },
      },
      grim = {
        { "emote", "sheathes twin scarred blades and rolls a sore wrist. \"Good scrap. Still breathing.\"" },
        { "say", "Stood in front. Left standing. Next." },
      },
      jovial = {
        { "say", "Now THAT was a proper swashbuckling finish, {pal}! Encore at the tavern!", "CHEER" },
        { "emote", "tips an imaginary feathered hat and grins wide. \"Barely even broke a lace on my boots! Great work, crew!\"" },
      },
      spiritual = {
        { "emote", "sheathes both swords and bows warmly in gratitude. \"Thanks to {spirits} for nimble steps and steadfast allies!\"", "CHEER" },
        { "say", "Praise {spirits} - our bold company came through smiling and whole, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "taps twin blades together in a ringing duelist salute. \"Step into the open and test your steel!\"", "ROAR" },
      },
      boisterous = {
        { "emote", "swaggers right up and waves a flashing sword under the enemy's nose. \"Come on, swing! Bet you miss twice!\"", "ROAR" },
      },
      mystic = {
        { "emote", "traces twin silver arcs through the air in effortless balance. \"Try to catch the wind with heavy iron.\"" },
      },
      cunning = {
        { "emote", "flicks a mocking wrist and grins across crossed swords. \"Nice weapon - shame you swing it like a broom.\"", "ROAR" },
      },
      grim = {
        { "emote", "clacks twin blades once and jerks the chin forward in a cold brawler's dare.", "ROAR" },
      },
      jovial = {
        { "emote", "does a jaunty two-step and flourishes both swords. \"Step right up for a free parry lesson!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "crosses twin blades boldly in the enemy's path. \"By {spirits}, your bluster breaks on nimble steel!\"" },
      },
    },
    group = {
      honorable = {
        { "say", "Twin blades and bold footwork stand with your line, {pal}. Let us carve a path." },
      },
      boisterous = {
        { "say", "Stack two foes side by side, {pal}, and watch my blade flurry turn them into confetti!" },
      },
      mystic = {
        { "say", "Every formation needs swift tempo beside steady strength. My twin steel joins you, {pal}." },
      },
      cunning = {
        { "say", "I bring relentless twin steel, a sharp kick for enemy casters, and plenty of swagger, {pal}." },
      },
      grim = {
        { "say", "Put them in sword reach. I will keep the pressure on." },
      },
      jovial = {
        { "say", "Your resident swashbuckler is aboard, {pal}! Let us make some sparks and grab some loot!" },
      },
      spiritual = {
        { "say", "May {spirits} bless our steps and sharpen these twin blades for the company, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "wipes twin swords dry with a clean cloth and eases out of stance. \"Catch your breath, {pal}. Good footwork needs fresh legs.\"" },
        { "say", "Take a moment to drink and mend, {pal}. I will check my hilts and watch the hall." },
      },
      boisterous = {
        { "emote", "stretches both arms wide after an adrenaline sprint and laughs. \"Whew! Drink up, {pal} - even a whirlwind duelist needs a breather!\"" },
        { "say", "Take five, crew! Gotta let my adrenaline rush cool off before I start dueling furniture!" },
      },
      mystic = {
        { "emote", "lays twin blades across the lap and slows the breath to a calm cadence. \"Rest in the quiet beat between dances, {pal}.\"" },
        { "say", "Pause and steady your pulse, {pal}. The next flurry starts from calm ground." },
      },
      cunning = {
        { "emote", "checks bootlaces and blade balance while nodding to the casters. \"Top off, {pal}. Loose boots ruin good ripostes.\"" },
        { "say", "Drink up while we have a breather, {pal}. My cooldowns appreciate the pause too." },
      },
      grim = {
        { "emote", "tightens leather wraps around both hilts and sits back. \"Catch breath. Then back in.\"" },
        { "say", "Short pause. Let the wrists rest." },
      },
      jovial = {
        { "emote", "props both boots up on a rock and flashes an easy grin. \"Snack break, {pal}! Somebody pass the cider while the casters drink!\"" },
        { "say", "No rush at all, {pal}! Catch your wind while I practice my victory bow!" },
      },
      spiritual = {
        { "emote", "sheathes twin blades and breathes a quiet word of thanks to {spirits}. \"Rest easy, {pal}. Let every tired step recover.\"" },
        { "say", "Take a peaceful breather, {pal}. May {spirits} restore our energy for the road ahead." },
      },
    },
    grats = {
      honorable = {
        { "say", "A bold flourish and a richly earned win, {pal}! Well done!", "CHEER" },
      },
      boisterous = {
        { "say", "BRAVO! That win had pure swashbuckler style, {pal}! Raise a mug!", "CHEER" },
      },
      mystic = {
        { "say", "Your tempo never faltered, {pal}. A well-earned triumph!", "CHEER" },
      },
      cunning = {
        { "say", "Slick footwork and a shiny prize, {pal}! That is how you steal the show!", "CHEER" },
      },
      grim = {
        { "say", "Good brawl, good payoff, {pal}. Earned it." },
      },
      jovial = {
        { "say", "Huzzah, {pal}! Flashing blades and big cheers for that milestone!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for your bold and joyful triumph, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My parry came a breath too late, yet I rise ready for the rematch." },
      },
      boisterous = {
        { "say", "Hey! Evasion ran out right when I was mid-spin! Not fair - pull me up for round two, {pal}!" },
      },
      mystic = {
        { "say", "Even the nimblest dancer misses a step once. I find the rhythm again." },
      },
      cunning = {
        { "say", "Swaggered a little too close to the big cleave. Expensive ego - back on my feet." },
      },
      grim = {
        { "say", "Missed the parry. Ate the blow. Up again." },
      },
      jovial = {
        { "say", "Well, that ruined my grand exit! Somebody toss me my boots and pull me up, {pal}!" },
      },
      spiritual = {
        { "say", "I stumbled in the rush of battle, {pal}. Thanks to {spirits}, I stand upright once more." },
      },
    },
  },

  -- ------------------------------------------------------ Rogue: Subtlety --
  -- Unseen shadows, smoke & vanishing tricks, silent ambush.
  subtlety = {
    hello = {
      honorable = {
        { "emote", "steps smoothly out of a quiet shadow and inclines the head. \"Well met, {pal}. Forgive the silent arrival.\"", "WAVE" },
        { "say", "Greetings, {pal}. I walk unseen so danger never catches my friends off guard." },
      },
      boisterous = {
        { "emote", "pops out of thin air right beside a corner with a huge grin. \"Boo! Ha - got you, {pal}! Good to see you!\"", "WAVE" },
        { "say", "Hey, {pal}! Been standing right behind you for ten seconds - best trick in {home}!" },
      },
      mystic = {
        { "emote", "coils a wisp of pale smoke around gloved fingers before letting it vanish. \"Shadow greets shadow, {pal}. We walked beside each other already.\"" },
        { "say", "Peace to you, {pal}. The unseen path is always the calmest.", "WAVE" },
      },
      cunning = {
        { "emote", "materializes from a blind spot, tossing a pinch of flash powder in one palm. \"Well met, {pal}. Relax - if I meant trouble, you would not have heard me.\"", "WAVE" },
        { "say", "Hello, {pal}. You spotted me right on schedule - mostly because I let you." },
      },
      grim = {
        { "emote", "detaches from the dark wall without a whisper and nods once. \"Here, {pal}. Keep your voice low.\"" },
        { "say", "Greetings. I was already watching the door.", "WAVE" },
      },
      jovial = {
        { "emote", "appears in a playful puff of smoke and waves cheerfully. \"Ta-da! Hello, {pal}! Did I make you jump?\"", "WAVE" },
        { "say", "Surprise, {pal}! Always a treat stepping out of the shadows for a friendly face!" },
      },
      spiritual = {
        { "emote", "emerges gently from stillness with a respectful bow. \"May {spirits} shelter your road as softly as twilight, {pal}.\"", "WAVE" },
        { "say", "Blessings on you, {pal}. I walk quietly in the dark to watch over {folk}." },
      },
    },
    bye = {
      honorable = {
        { "say", "{Farewell}, {pal}. Walk safely - I will vanish back into the watch.", "WAVE" },
      },
      boisterous = {
        { "emote", "tosses a bright snap of smoke powder at the boots and grins as it clears. \"Now you see me - catch you later, {pal}!\"", "WAVE" },
      },
      mystic = {
        { "say", "Step lightly, {pal}. The dusk keeps our footprints safe until we meet again.", "WAVE" },
      },
      cunning = {
        { "say", "Do not bother looking over your shoulder, {pal} - I will already be gone.", "WAVE" },
      },
      grim = {
        { "emote", "steps one pace backward into the shade and goes completely silent. \"Stay unseen.\"" },
      },
      jovial = {
        { "say", "Poof! Off into the shadows I go, {pal} - see you before you see me!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} cloak your path in gentle peace until we meet again, {pal}. {Farewell}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Keep their eyes on the front, {pal}! I strike from the silent shadow behind them!", "ROAR" },
        { "emote", "fades low into the dusk, twin dark daggers sliding clear without a whisper. \"From the unseen flank!\"" },
      },
      boisterous = {
        { "say", "Watch them jump out of their boots when I drop out of nowhere, {pal}!", "ROAR" },
        { "emote", "cracks a flash powder pouch in one palm and grins mischievously. \"Ambush time - nobody look behind them!\"" },
      },
      mystic = {
        { "emote", "slips sideways until outline blurs into twilight. \"Before the shadow turns, the ambush has landed.\"" },
        { "say", "Silent as dusk, sudden as thunder - strike from nowhere!", "ROAR" },
      },
      cunning = {
        { "say", "Keep them chatting out front, {pal} - I am already picking their back pocket!", "ROAR" },
        { "emote", "melts into the blind spot with a sly grin and a quiet gleam of steel. \"Never fight anyone who knows you are there.\"" },
      },
      grim = {
        { "say", "Eyes forward. I take the dark angle.", "ROAR" },
        { "emote", "drops into a ghost-quiet stalk, flash powder ready at the belt. \"Silent ambush. Clean finish.\"" },
      },
      jovial = {
        { "say", "Count to three, {pal}, and watch the surprise party start right behind them!", "ROAR" },
        { "emote", "winks once and slips out of sight like smoke up a chimney. \"Peek-a-boo from the shadows!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, let silent vigilance turn this ambush into safety for {folk}!", "ROAR" },
        { "emote", "breathes a quiet prayer before dissolving into shadow. \"Veil my steps so our allies stand unharmed.\"" },
      },
    },
    victory = {
      honorable = {
        { "emote", "reappears silently beside the group and tucks away a spare smoke pouch. \"They never saw the shadow fall, {pal}. Well done.\"", "CHEER" },
        { "say", "Quiet craft and clean timing carried the field. Well fought, {pal}." },
      },
      boisterous = {
        { "say", "Hah! They were still spinning around looking for me when they hit the floor! Classic, {pal}!", "CHEER" },
        { "emote", "does a cheerful bow out of a drifting curl of smoke. \"Best vanishing act in {land}!\"" },
      },
      mystic = {
        { "emote", "steps smoothly back into the light as the last smoke ribbon fades. \"Unseen in entry, unmarked in leaving.\"" },
        { "say", "The shadow came, struck once, and returned to silence, {pal}.", "CHEER" },
      },
      cunning = {
        { "say", "Ambushed clean, vanished once, and didn't even get dust on my cloak, {pal}. Textbook.", "CHEER" },
        { "emote", "shakes a pinch of spare flash powder off the fingers with a smug smirk. \"Hard to hit a ghost.\"" },
      },
      grim = {
        { "emote", "emerges from the corner, wiping a dark blade clean without a sound. \"Never saw it coming.\"" },
        { "say", "Quiet ambush. Short fight. Move." },
      },
      jovial = {
        { "say", "Smoke, mirrors, and a shiny pile of loot! What a trick, {pal}!", "CHEER" },
        { "emote", "pops up from behind a crate laughing softly. \"Still got the magic touch! Great job, everyone!\"" },
      },
      spiritual = {
        { "emote", "steps gently into view and bows in quiet gratitude. \"Thanks to {spirits} for veiling our steps and sparing our friends!\"", "CHEER" },
        { "say", "Praise {spirits} - quiet vigilance brought our whole company safely through, {pal}." },
      },
    },
    taunt = {
      honorable = {
        { "emote", "steps out of a blind angle and taps a silent blade tip once. \"You guard your front and forget your own shadow.\"", "ROAR" },
      },
      boisterous = {
        { "emote", "waves cheerfully from right behind the foe's blind side before darting clear. \"Over here! Nope - over there!\"", "ROAR" },
      },
      mystic = {
        { "emote", "lets a thin curl of smoke drift past the enemy's eyes without making a sound. \"Look closely at empty air.\"" },
      },
      cunning = {
        { "emote", "tosses a tiny pebble past the enemy's ear and smirks from the dark corner. \"Keep spinning - my ambush loves a dizzy target.\"", "ROAR" },
      },
      grim = {
        { "emote", "vanishes a half-step into shadow, leaving only a cold glint of eyes in the dark.", "ROAR" },
      },
      jovial = {
        { "emote", "pops up with a mischievous grin and wiggles two fingers in a smoke puff. \"Guess which shadow I am in next!\"", "ROAR" },
      },
      spiritual = {
        { "emote", "emerges silently like dusk settling over stone. \"By {spirits}, no dark corner hides your deeds from watchful eyes.\"" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring silent scouting, unseen watch, and sudden ambush to your party, {pal}." },
      },
      boisterous = {
        { "say", "Don't worry if you lose sight of me, {pal} - that just means the shadows are working!" },
      },
      mystic = {
        { "say", "Walk in the open light, {pal}. I will move in the dusk beside you." },
      },
      cunning = {
        { "say", "I scout ahead, sap the loud one, and vanish before anyone takes my name, {pal}. Deal?" },
      },
      grim = {
        { "say", "I go ahead in the dark. Follow when I signal." },
      },
      jovial = {
        { "say", "Your friendly neighborhood ghost reporting for duty, {pal}! Try not to lose track of me!" },
      },
      spiritual = {
        { "say", "May {spirits} cloak my quiet scouting so every step our party takes is safe, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "checks the flash powder pouches and slips quietly to the edge of the room. \"Rest safely, {pal}. I will watch from the shadows.\"" },
        { "say", "Drink and catch your breath, {pal}. Nothing approaches unseen while I keep watch." },
      },
      boisterous = {
        { "emote", "repacks tiny smoke pellets into a belt pouch with a sly grin. \"Take five, {pal}! Gotta restock my disappearing dust!\"" },
        { "say", "Break time, crew! Give me a second to shake the flash powder out of my boots!" },
      },
      mystic = {
        { "emote", "melts half into a quiet corner, breathing so softly not a mote of dust stirs. \"Rest in stillness, {pal}. Shadow keeps watch.\"" },
        { "say", "Pause quietly, {pal}. Unseen vigilance asks for no hurry." },
      },
      cunning = {
        { "emote", "counts flash powder charges and nods toward the drinking casters. \"Fill up, {pal}. Good vanish tricks are not cheap.\"" },
        { "say", "Take your break, {pal}. Checking my smoke pockets now saves a long corpse run later." },
      },
      grim = {
        { "emote", "crouches in the darkest corner by the exit, silent and watchful. \"Drink. I watch the hall.\"" },
        { "say", "Short pause. Repacking smoke powder." },
      },
      jovial = {
        { "emote", "sits comfortably in a shady spot and waves a snack from the dim light. \"Break time, {pal}! Best seats in the house are always in the shadows!\"" },
        { "say", "No rush at all, {pal}! Rest up while I polish my disappearing act!" },
      },
      spiritual = {
        { "emote", "rests quietly in twilight stillness, murmuring gratitude to {spirits}. \"Take peace, {pal}. Silent watch shelters our rest.\"" },
        { "say", "Pause gently, {pal}. May {spirits} renew our strength while shadow guards the door." },
      },
    },
    grats = {
      honorable = {
        { "say", "Stealthy grace and a well-earned triumph, {pal}! Well done!", "CHEER" },
      },
      boisterous = {
        { "say", "POOF! Out of nowhere with a massive win, {pal}! Huge grats!", "CHEER" },
      },
      mystic = {
        { "say", "Quiet paths lead to bright rewards, {pal}. Well earned.", "CHEER" },
      },
      cunning = {
        { "say", "Pulled off clean without a single alarm tripped, {pal}! Grats!", "CHEER" },
      },
      grim = {
        { "say", "Clean execution, {pal}. Respect." },
      },
      jovial = {
        { "say", "Surprise cheers from the shadows, {pal}! Huge grats on that win!", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for guiding your quiet craft to this blessing, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The shadows thinned before I could slip clear. I rise ready to walk unseen again." },
      },
      boisterous = {
        { "say", "Hey! My smoke bomb was a dud! Somebody grab a broom and help me out of this ash pile, {pal}!" },
      },
      mystic = {
        { "say", "Even smoke scatters in a sudden gust, only to gather again in the dusk." },
      },
      cunning = {
        { "say", "Vanish resisted by a stray sneeze. Humiliating - patch me up and forget you saw that." },
      },
      grim = {
        { "say", "Out of flash powder. Caught in the open. Up again." },
      },
      jovial = {
        { "say", "Well, my vanishing act vanished me straight to the floor! Lend a hand, {pal}!" },
      },
      spiritual = {
        { "say", "The veil parted for a moment, {pal}, yet {spirits} gently brought me back to the watch." },
      },
    },
  },
}

local function addSpecVoices(cls, spec, sits)
  local bySpec = SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec]
  if type(bySpec) ~= "table" then return end
  for sitKey, byVoice in pairs(sits) do
    local dst = bySpec[sitKey]
    if type(dst) == "table" then
      for voiceKey, lines in pairs(byVoice) do
        dst[voiceKey] = lines
      end
    end
  end
end

-- ========================================== WARRIOR: 6 new voices (v46) ==
addSpecVoices("WARRIOR", "arms", {
  hello = {
    explorer = {
      { "emote", "rests a travel-notched greatsword across one shoulder and grins. \"Well met, {pal}! Ready to test this long reach out in the wilds?\"", "WAVE" },
      { "say", "Greetings, {pal}! Fresh whetstone, sturdy boots, and a big two-hander for the road ahead!" },
    },
    refined = {
      { "emote", "salutes smoothly with a mirror-polished greatsword, posture immaculate. \"Good day, {pal}. True swordsmanship is architecture in motion.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Wild flailing is for rabble; one measured Mortal Strike is civilised." },
    },
    eccentric = {
      { "emote", "balances an enormous two-hander vertically on one palm and beams. \"Hi, {pal}! Guess how far the balance point shifts after ten whetstone passes!\"", "WAVE" },
      { "say", "Hello, {pal}! I named my greatsword's sweeping arc after a hawk I saw turn midair!" },
    },
    zealous = {
      { "emote", "lifts a gleaming greatsword high in a ringing battle salute. \"Hail, {pal}! By unyielding steel and righteous discipline we cleave our path!\"", "WAVE" },
      { "say", "Stand firm, {pal}! One mighty two-handed stroke breaks the mightiest tyrant!" },
    },
    grizzled = {
      { "emote", "runs a scarred thumb along a pitted greatsword fuller and grunts. \"Morning, {pal}. Keep clear of my backswing.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Heavy steel does not care how loud they shout." },
    },
    humble = {
      { "emote", "lowers a heavy greatsword politely to the side with a warm nod. \"Hello, {pal}. This blade is big, yet I only swing it to keep our party safe.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will step up front and clear a wide lane for everyone." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to test this greatsword along the border trails, {pal}! See you at the next post!", "WAVE" },
    },
    refined = {
      { "emote", "returns the greatsword cleanly across the back with unhurried poise. \"{Farewell}, {pal}. Mind your footwork.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I march, {pal} - I want to check if my sweeping swing echoes differently in canyons!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unbreakable steel clear every obstacle on your crusade!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the scarred two-hander over one shoulder and heads off. \"Keep your guard up, kid. Stay alive.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for letting me carry the heavy steel beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Field-testing Sweeping Strikes right here, {pal}! Line them up in the clearing!", "ROAR" },
      { "emote", "plants trail-worn boots wide and swings the heavy blade into a keen high guard. \"Let us see how their armor handles real reach!\"" },
    },
    refined = {
      { "say", "Such appalling posture. Allow me to demonstrate a proper Mortal Strike." },
      { "emote", "glides forward in a textbook two-handed guard, blade gleaming. \"One crisp cleave, zero wasted elegance.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! Let us see if Overpower rings louder on bronze or iron shields!", "ROAR" },
      { "emote", "grins wildly while twirling a massive greatsword like a conductor's baton. \"Watch the geometry of this sweeping arc!\"" },
    },
    zealous = {
      { "say", "Raise heavy iron and shatter their ranks! Let Mortal Strike ring like thunder!", "ROAR" },
      { "emote", "steps into the vanguard with a fierce roar, greatsword held high. \"No shield endures our righteous cleave!\"" },
    },
    grizzled = {
      { "say", "Bunch them up and stay behind my steel! Sweeping Strikes incoming!", "ROAR" },
      { "emote", "sets a weathered jaw and drives a heavy two-handed cut straight at the front line. \"Same old drill - cleave and advance.\"" },
    },
    humble = {
      { "say", "Stay right behind my reach, {pal} - I will try to keep their front row busy!" },
      { "emote", "grips the greatsword firmly with quiet determination and steps forward. \"I will hold this line as best I can.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "wipes the heavy blade clean and taps a trail map proudly. \"Cleanest sweeping cleave of the trek, {pal}! Trail is wide open!\"", "CHEER" },
      { "say", "Two foes down on one measured arc! Logging that technique, {pal}!" },
    },
    refined = {
      { "say", "Crisp angles, flawless timing, and scarcely a scuff on my gauntlets. Well fought, {pal}.", "CHEER" },
      { "emote", "flicks the greatsword dry in one poised stroke and sheathes it smoothly. \"Form always outclasses brute noise.\"" },
    },
    eccentric = {
      { "say", "Did you hear that Overpower clang?! Pure metallic poetry, {pal}!", "CHEER" },
      { "emote", "examines a tiny nick on the blade with delighted fascination. \"Ooh, that strike left a perfect crescent mark!\"" },
    },
    zealous = {
      { "say", "Our disciplined steel has hewn down every foe! Glory to the vanguard!", "CHEER" },
      { "emote", "plants the greatsword upright in triumph, chin raised high. \"So breaks every enemy before true Arms!\"" },
    },
    grizzled = {
      { "emote", "checks the blade edge for chips before glancing over the party. \"All clear. Everybody still wearing their own ears?\"" },
      { "say", "Clean cleave, short scrap, zero fuss. Good work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "You all kept me upright through that brawl - thank you so much, {pal}!", "CHEER" },
      { "emote", "rests the greatsword calmly and gives the group a grateful nod. \"I am just glad my swings helped clear the way.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "points the tip of a long two-hander squarely at the foe with a grin. \"Step into my reach - I want to measure your parry!\"", "ROAR" },
    },
    refined = {
      { "say", "Dodge all you like; it only invites a rather devastating Overpower." },
    },
    eccentric = {
      { "emote", "taps the flat of the greatsword eagerly against one boot. \"Ooh, please block this swing - I have a special follow-up ready!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step forth and test your brittle shield against true heavy steel!", "ROAR" },
    },
    grizzled = {
      { "say", "Come try my reach, loudmouth. One Mortal Strike cures bragging fast.", "ROAR" },
    },
    humble = {
      { "emote", "plants the heavy greatsword squarely between a wounded ally and the enemy. \"Face my blade instead - leave my friends be.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Freshly honed two-hander and ready to clear any trail ahead!" },
    },
    refined = {
      { "emote", "inclines the head with crisp martial grace. \"A distinguished company. My greatsword shall keep the front line tidy.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Give me two yards of elbow room - my sweeping arcs get enthusiastic!" },
    },
    zealous = {
      { "say", "I pledge my heavy steel and unwavering stance to this fellowship, {pal}! Forward!" },
    },
    grizzled = {
      { "emote", "slaps the flat of a battered greatsword and falls into step. \"Point out the tough ones. I will split their guard.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will watch the flanks and do my best up front." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a stump, running an oiled rag down the heavy blade between swallows of water. \"Quick breather, {pal} - keeping the edge trail-ready!\"" },
      { "say", "Good spot to catch our breath and check the leather straps, {pal}!" },
    },
    refined = {
      { "emote", "polishes the greatsword fuller with serene precision while resting on one knee. \"A brief intermission, {pal}. Fine steel deserves care.\"" },
      { "say", "Do take a composed pause, {pal}. Rushing in with a dull edge is dreadfully sloppy." },
    },
    eccentric = {
      { "emote", "listens closely to the whetstone scraping along steel while nibbling jerky. \"Break time! Hear that pitch? That means it is razor-happy!\"" },
      { "say", "Pause a tick, {pal}! I need to oil this hilt before my gauntlets squeak again!" },
    },
    zealous = {
      { "say", "Hone your resolve and restore your breath, {pal}, before we cleave anew!" },
      { "emote", "kneels upright with the greatsword laid across both knees in focused calm. \"Stillness before the decisive blow.\"" },
    },
    grizzled = {
      { "emote", "works a coarse stone down a notched edge and tosses a canteen over. \"Sit, eat, drink. Casters need mana and my blade needs stone.\"" },
      { "say", "Take two, {pal}. Patch your scrapes and let the healers refill." },
    },
    humble = {
      { "emote", "sets the big blade carefully aside and checks if anyone needs bandages. \"Please rest as long as you need, {pal} - I can keep watch.\"" },
      { "say", "No rush at all, {pal}. I will quietly oil my steel while everyone catches a breath." },
    },
  },
  grats = {
    explorer = {
      { "say", "What a sweeping milestone, {pal}! That triumph carves your name right onto the map!", "CHEER" },
    },
    refined = {
      { "emote", "offers a crisp two-handed salute of genuine admiration. \"Masterfully accomplished, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hurrah, {pal}! That victory rings cleaner than a freshly tempered greatsword!", "CHEER" },
    },
    zealous = {
      { "say", "A mighty triumph forged in steel and grit, {pal}! Stand tall!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod with a rare, proud grunt. \"Solid work, kid. You earned that edge.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! Watching you achieve that makes me so genuinely happy!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - swung straight into a canyon-sized parry! Hiking right back, {pal}!" },
    },
    refined = {
      { "emote", "exhales dryly from beside the fallen greatsword. \"A regrettable slip of footing. I shall return composed.\"" },
    },
    eccentric = {
      { "say", "Aha! Note to self: do NOT test Sweeping Strikes on four elites at once! Back soon!" },
    },
    zealous = {
      { "say", "My knee hit the stone, not my spirit! Keep cleaving until I rise, {pal}!" },
    },
    grizzled = {
      { "emote", "spits grit and nods toward the foe from the dirt. \"Took a heavy one. Finish them, then grab me.\"" },
    },
    humble = {
      { "say", "I am so sorry I went down up front, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("WARRIOR", "fury", {
  hello = {
    explorer = {
      { "emote", "clacks twin notched blades together with a bright, restless grin. \"Well met, {pal}! Ready to tear up some uncharted trails?\"", "WAVE" },
      { "say", "Greetings, {pal}! Two blades, light packs, and plenty of ground to cover!" },
    },
    refined = {
      { "emote", "balances twin matched sabers with effortless grace and tilts the chin. \"Good day, {pal}. Ferocity is far sharper when properly tailored.\"", "WAVE" },
      { "say", "A pleasure, {pal}. A whirlwind of twin blades can still possess impeccable rhythm." },
    },
    eccentric = {
      { "emote", "spins both axes in opposite directions while humming a fast reel. \"Hi, {pal}! Guess how fast Flurry gets when both arms disagree on tempo!\"", "WAVE" },
      { "say", "Hello, {pal}! My twin blades just sparked a brand-new rhythm on my belt buckle!" },
    },
    zealous = {
      { "emote", "crosses twin gleaming weapons overhead with fierce battle-ardor. \"Hail, {pal}! Unstoppable fury breaks every wall before our march!\"", "WAVE" },
      { "say", "Rise with thunder, {pal}! Relentless rage and righteous grit carry this day!" },
    },
    grizzled = {
      { "emote", "taps two scarred axes together once and grunts through a weathered frown. \"Morning, {pal}. Do not stand in my whirlwind lane.\"", "WAVE" },
      { "say", "Still breathing, {pal}? Good. Keep bandages close - Bloodthirst gets messy." },
    },
    humble = {
      { "emote", "sheathes twin blades politely and offers a warm, earnest wave. \"Hello, {pal}. I fight fast, yet I promise to watch out for everyone.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep my whirlwind tidy so I do not wake extra trouble." },
    },
  },
  bye = {
    explorer = {
      { "say", "Sprinting ahead to scout the next pass, {pal}! Try to keep up on the trail!", "WAVE" },
    },
    refined = {
      { "emote", "slides twin blades home in perfect unison with a cultured nod. \"{Farewell}, {pal}. Keep your pulse elegant.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Gotta dash, {pal} - my battle-tempo is still humming and my boots refuse to walk slow!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unquenchable fury shatter every foe on your road!", "WAVE" },
    },
    grizzled = {
      { "emote", "hooks twin scarred hatchets onto the belt and turns off. \"Watch your ribs, kid. Swing first.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for letting me run alongside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Twin blades out, {pal}! Let us test this Whirlwind speed in live terrain!", "ROAR" },
      { "emote", "leaps forward eagerly, both weapons flashing in crisp crisscrossing arcs. \"Full tempo - charging right through!\"" },
    },
    refined = {
      { "say", "How dreadfully slow they are. Let us introduce them to a proper Flurry." },
      { "emote", "flourishes twin blades in a dazzling, razor-neat cadence. \"Keep pace if you can manage it.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Death Wish active! Let us see how fast two axes can spin before they whistle!", "ROAR" },
      { "emote", "grins wildly while twin blades blur into bright silver circles. \"Double tempo, triple sparks!\"" },
    },
    zealous = {
      { "say", "Unleash the storm of twin steel! Tear their lines apart with righteous fury!", "ROAR" },
      { "emote", "roars into the vanguard, both blades blazing with fierce momentum. \"Bloodthirst and victory - forward!\"" },
    },
    grizzled = {
      { "say", "Quit talking and swing! Whirlwind on three!", "ROAR" },
      { "emote", "plants scarred boots and drives twin notched blades straight into the brawl. \"Fast, loud, ugly - my kind of shift.\"" },
    },
    humble = {
      { "say", "I will dive in beside the tank and help whittle them down fast, {pal}!" },
      { "emote", "grips both hilts tight with earnest focus and rushes in. \"Watch my back and I will watch yours!\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "catches breath with a wide grin while wiping twin blades clean. \"Record time on that clear, {pal}! What a rush!\"", "CHEER" },
      { "say", "Whirlwind hit every target on the ridge! That is one for the trail log, {pal}!" },
    },
    refined = {
      { "say", "Swift, rhythmic, and over before my heartbeat even grew uncouth. Well played, {pal}.", "CHEER" },
      { "emote", "twirls both blades cleanly back into their scabbards with dry composure. \"Tempo decides every duel.\"" },
    },
    eccentric = {
      { "say", "Whew! My Flurry went so fast I think I saw yesterday's wind go by, {pal}!", "CHEER" },
      { "emote", "shakes dizzy fingers while laughing happily. \"Best double-axe tornado all week!\"" },
    },
    zealous = {
      { "say", "Our roaring whirlwind swept them clean from the field! Glory to relentless fury!", "CHEER" },
      { "emote", "crosses both weapons overhead in blazing triumph. \"Nothing halts the storm of steel!\"" },
    },
    grizzled = {
      { "emote", "wipes sweat from a scarred brow and eyes the fallen foes. \"Still standing. Blades still sharp. Next.\"" },
      { "say", "Hard brawl, quick finish, nobody left behind. Good hustle, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you to our healers for keeping up with my reckless pace! Great work, {pal}!", "CHEER" },
      { "emote", "offers a grateful smile while catching a steady breath. \"I am so glad we pulled through together.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "clacks twin blades together with a bright challenge. \"Come try to block two angles at once, tough guy!\"", "ROAR" },
    },
    refined = {
      { "say", "One sword against two? How terribly underdressed you are for this dance." },
    },
    eccentric = {
      { "emote", "grins excitedly while rattling twin hilts. \"Ooh, yell louder - it gets my rage bar bubbling!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step into the tempest of twin steel, coward, and be swept away!", "ROAR" },
    },
    grizzled = {
      { "say", "Go ahead and swing. Every hit just feeds my rage faster.", "ROAR" },
    },
    humble = {
      { "emote", "steps quickly between a friend and the foe, twin blades raised firm. \"Look over here - leave my allies alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Twin blades sharpened and ready to blaze through any gauntlet!" },
    },
    refined = {
      { "emote", "offers a poised salute with matched hilts. \"Every fine company deserves swift steel. Lead on, {pal}.\"" },
    },
    eccentric = {
      { "say", "Hooray, a squad! Fair warning: once Flurry starts, my elbows are a hazard zone!" },
    },
    zealous = {
      { "say", "I bring relentless storm and twin-blade fury to this company, {pal}! Charge!" },
    },
    grizzled = {
      { "emote", "checks both weapon straps and nods gruffly at the tank. \"Give me two seconds to let you grab threat, then I shred them.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will try hard not to steal aggro during my Whirlwind." },
    },
  },
  rest = {
    explorer = {
      { "emote", "plops onto a boulder, drinking deep while checking twin belt sheaths. \"Quick breather, {pal} - cooling the wrists after that sprint!\"" },
      { "say", "Good spot to catch our wind and eat up before the next rush, {pal}!" },
    },
    refined = {
      { "emote", "sits composedly, dabbing a sleeve while letting the pulse steady. \"A brief repose, {pal}. Even a whirlwind pauses to breathe.\"" },
      { "say", "Take a measured moment to refresh, {pal}. Haste without stamina is terribly dull." },
    },
    eccentric = {
      { "emote", "drums a lively rhythm on a waterskin with both hilts while grinning. \"Break time! Gotta let my rage bar cool down from boiling!\"" },
      { "say", "Hold a beat, {pal}! My arms are still vibrating from that last Flurry!" },
    },
    zealous = {
      { "say", "Draw deep breath and stoke the fire within, {pal}! Soon we charge anew!" },
      { "emote", "kneels with both weapons planted upright in fierce, waiting stillness. \"A brief calm before the storm breaks again.\"" },
    },
    grizzled = {
      { "emote", "wraps a fresh cloth around bruised knuckles and uncorks a canteen. \"Sit down, eat your meat. Healers need a minute.\"" },
      { "say", "Two minutes to patch up and let the casters drink, {pal}. Easy now." },
    },
    humble = {
      { "emote", "sits quietly with bandages and food so the healer can rest too. \"Please take all the time you need, {pal} - I will mend myself.\"" },
      { "say", "No hurry at all, {pal}. Catch your breath and I will keep an eye on the corridor." },
    },
  },
  grats = {
    explorer = {
      { "say", "Blistering milestone, {pal}! You tore straight past that goal!", "CHEER" },
    },
    refined = {
      { "emote", "clicks twin hilts together in crisp, appreciative applause. \"Dazzlingly achieved, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Woohoo, {pal}! That victory has my rage bar cheering at a hundred percent!", "CHEER" },
    },
    zealous = {
      { "say", "A ferocious triumph worthy of every warrior in {land}, {pal}! Well won!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a gruff nod and a rare crooked grin. \"Damn fine work, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am cheering so loud for your wonderful win!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - popped Death Wish right before a boss cleave! Hiking back soon, {pal}!" },
    },
    refined = {
      { "emote", "sighs dryly from the dirt between twin blades. \"A shade too eager on the downbeat. Back shortly.\"" },
    },
    eccentric = {
      { "say", "Haha! Turns out spinning faster than the tank pulls ALL the monsters! Patch me up!" },
    },
    zealous = {
      { "say", "Fury fell swinging, never kneeling! Crush the rest for me, {pal}!" },
    },
    grizzled = {
      { "emote", "spits dust from the floor. \"Pulled aggro with Bloodthirst. My bad - finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry I swung too hard and pulled them, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("WARRIOR", "protection", {
  hello = {
    explorer = {
      { "emote", "raps knuckles cheerily against a travel-dented tower shield. \"Well met, {pal}! Ready to lead the way into rough territory?\"", "WAVE" },
      { "say", "Greetings, {pal}! Heavy plate, solid shield, and eager to chart whatever lurks ahead!" },
    },
    refined = {
      { "emote", "raises a gleaming kite shield with aristocratic poise and inclines the head. \"Good day, {pal}. True leadership absorbs every shock gracefully.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Stand behind my shield; I have no patience for ruffians bothering my guests." },
    },
    eccentric = {
      { "emote", "taps different spots on a thick iron shield and listens intently. \"Hi, {pal}! Hear that? The left dent rings a whole half-step sharper!\"", "WAVE" },
      { "say", "Hello, {pal}! I polished my tower shield so bright the kobolds keep blinking at themselves!" },
    },
    zealous = {
      { "emote", "slams a gleaming gauntlet against a mighty shield with ringing fervor. \"Hail, {pal}! No darkness breaks the iron bulwark of our cause!\"", "WAVE" },
      { "say", "Stand behind my steel, {pal}! Together we form an unyielding fortress!" },
    },
    grizzled = {
      { "emote", "shifts a scarred, battered tower shield onto the forearm and grunts. \"Morning, {pal}. Stay behind me and keep your feet clean.\"", "WAVE" },
      { "say", "Still upright, {pal}? Good. Shield straps are tight and I am ready to soak hits." },
    },
    humble = {
      { "emote", "steps warmly forward with a sturdy, well-cared-for shield lowered politely. \"Hello, {pal}. Please let me take the hard blows for you today.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will do everything I can to keep trouble firmly glued to my shield." },
    },
  },
  bye = {
    explorer = {
      { "say", "Marching ahead to scout the tough bridges, {pal}! Stay safe on your trail!", "WAVE" },
    },
    refined = {
      { "emote", "offers a crisp shield-salute with unhurried dignity. \"{Farewell}, {pal}. Remain well guarded.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I clank, {pal} - I want to test if this shield slides well down a grassy hill!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unbreakable fortitude guard every league you travel!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the dented tower shield across the back and trudges off. \"Keep your flanks covered, kid. Watch the patrols.\"" },
    },
    humble = {
      { "say", "Safe journey, {pal}. It was a true privilege holding the line for you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Shield up, {pal}! Let us field-test how much bite these brutes actually pack!", "ROAR" },
      { "emote", "charges eagerly to the front with tower shield braced squarely. \"I have their eyes - unload everything you have!\"" },
    },
    refined = {
      { "say", "Kindly allow me to handle the introductions. Shield Slam will teach them manners." },
      { "emote", "sets a gleaming iron shield forward in poised defensive stance. \"Step behind my guard, {pal}; let them break upon my steel.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, line up and bang on my shield! Let us count how many Sunder Armors stack!", "ROAR" },
      { "emote", "grins brightly behind a thick iron wall while rattling a sword against the rim. \"Come give my Last Stand a workout!\"" },
    },
    zealous = {
      { "say", "Hold the bulwark! I am the anvil upon which every foe shall shatter!", "ROAR" },
      { "emote", "slams shield and blade together with thunderous conviction. \"None pass this wall of iron and oath!\"" },
    },
    grizzled = {
      { "say", "Behind me! Give me two Sunders, then burn them down!", "ROAR" },
      { "emote", "locks weathered boots into the dirt behind a scarred tower shield. \"Hit me all day. You are not touching my crew.\"" },
    },
    humble = {
      { "say", "Stay safely behind my shield, {pal} - I will pull every last one onto me!" },
      { "emote", "braces both shoulders firmly behind the heavy shield with quiet resolve. \"Let me take the hits so you do not have to.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "inspects a fresh claw-mark on the tower shield with a delighted grin. \"New souvenir dent, {pal}! Line held solid!\"", "CHEER" },
      { "say", "Not one foe slipped past the front! Ready to chart the next chamber, {pal}!" },
    },
    refined = {
      { "say", "Every blow met with steel, every companion untouched. Precisely as a bulwark should perform.", "CHEER" },
      { "emote", "brushes dust off the shield boss with calm pride. \"Impeccable discipline from start to finish.\"" },
    },
    eccentric = {
      { "say", "Did you hear that Shield Slam ring?! Like an orchestra of cast-iron skillets, {pal}!", "CHEER" },
      { "emote", "peers happily at the shiny surface of the shield. \"Not even a wobble! Best wall in town!\"" },
    },
    zealous = {
      { "say", "The iron wall held unbroken, and our foes lie shattered! Victory is ours!", "CHEER" },
      { "emote", "raises blade and shield high in ringing triumph. \"Glory to the steadfast vanguard!\"" },
    },
    grizzled = {
      { "emote", "checks the healers and casters before lowering the heavy shield. \"Everybody whole? Good. Just another shift.\"" },
      { "say", "Shield took the beating, crew stayed standing. That is a win, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you so much to our healers and damage-dealers - you made holding the line easy, {pal}!", "CHEER" },
      { "emote", "lowers the heavy shield with a gentle, grateful smile. \"I am just glad nobody got hurt behind me.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "clangs steel sharply against the tower shield and grins. \"Hey, big ugly! Come test my new block rating!\"", "ROAR" },
    },
    refined = {
      { "say", "Eyes on me, you uncouth brute. You have no business troubling my companions." },
    },
    eccentric = {
      { "emote", "waves cheerfully over the rim of a massive shield. \"Yoo-hoo! Hit the shiny iron door instead - it makes a great noise!\"", "ROAR" },
    },
    zealous = {
      { "say", "Turn your wrath upon my shield, villain! Not one step closer to my allies!", "ROAR" },
    },
    grizzled = {
      { "say", "Over here, ugly! Touch my healer and I will feed you this shield rim.", "ROAR" },
    },
    humble = {
      { "emote", "steps quickly into the foe's path, raising a steady shield. \"Please hit me instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Happy to take point, {pal}! Shield straps checked and ready to lead this expedition!" },
    },
    refined = {
      { "emote", "lowers a polished shield in a dignified salute to the party. \"You shall have an unshakable front line. Lead the way, {pal}.\"" },
    },
    eccentric = {
      { "say", "Ooh, a group! Everybody tuck behind my iron door - I promise to catch all the teeth!" },
    },
    zealous = {
      { "say", "I pledge my shield, my plate, and my Last Stand to this noble company, {pal}!" },
    },
    grizzled = {
      { "emote", "adjusts a dented pauldron and looks the healer in the eye. \"Keep me upright and I will keep them glued to my face. Ready?\"" },
    },
    humble = {
      { "say", "Thank you for trusting me to tank, {pal}. Tell me your pace and I will pull gently." },
    },
  },
  rest = {
    explorer = {
      { "emote", "props the tower shield against a rock and snacks while checking trail marks. \"Quick tank breather, {pal} - drink up, casters!\"" },
      { "say", "Good spot to pause while our healers refill and I tighten a loose buckle, {pal}!" },
    },
    refined = {
      { "emote", "rests one gauntlet on the grounded shield while taking a calm sip. \"A brief recess, {pal}. Do refresh yourselves thoroughly.\"" },
      { "say", "Take all the time you require to restore mana, {pal}. I shall stand ready." },
    },
    eccentric = {
      { "emote", "uses the broad flat shield as a tiny picnic table for bread and cheese. \"Break time! Look how handy a tower shield is for snacks!\"" },
      { "say", "Pause a blink, {pal}! Let the healers drink while I count my new shield dents!" },
    },
    zealous = {
      { "say", "Restore your strength behind my watch, {pal}! Soon we march through the next gate!" },
      { "emote", "stands calmly with shield planted before the group like a sentinel. \"Rest secure; the bulwark never sleeps.\"" },
    },
    grizzled = {
      { "emote", "sits on a stump, hammering one small dent straight while watching the healer's bar. \"Drink up, folks. Nobody pulls till I say move.\"" },
      { "say", "Two minutes to eat and drink, {pal}. Call out when you are full." },
    },
    humble = {
      { "emote", "keeps shield poised toward the corridor while smiling back at the party. \"Please take your time resting, {pal} - I will wait until everyone is ready.\"" },
      { "say", "No rush on my account, {pal}. Let our healers drink all they need." },
    },
  },
  grats = {
    explorer = {
      { "say", "Rock-solid milestone, {pal}! Sturdier than a freshly forged tower shield!", "CHEER" },
    },
    refined = {
      { "emote", "raps one gauntlet neatly against the shield in salute. \"Splendidly earned, {pal}. Most impressive.\"", "CHEER" },
    },
    eccentric = {
      { "say", "CLANG-CLANG! That is my shield applauding your awesome achievement, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "An unshakable victory to stand proud across {land}, {pal}! Well won!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a gruff, approving nod over the shield rim. \"Good work, kid. You held steady and earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am so proud and happy to celebrate beside you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Shield Wall ran out one heartbeat before the finish! Running back, {pal}!" },
    },
    refined = {
      { "emote", "sighs from beneath the fallen tower shield. \"A momentary collapse of the bulwark. Pray finish tidily.\"" },
    },
    eccentric = {
      { "say", "Whoa! Turns out Last Stand really meant LAST stand! Grab me a bandage, {pal}!" },
    },
    zealous = {
      { "say", "The shield fell facing the enemy! Avenge the line and claim the field, {pal}!" },
    },
    grizzled = {
      { "emote", "grunts from beneath heavy plate. \"Tank down. Kite the last one, then pick me up.\"" },
    },
    humble = {
      { "say", "I am so sorry I could not hold on one second longer, {pal} - stay safe!" },
    },
  },
})

-- ========================================== PALADIN: 6 new voices (v46) ==
addSpecVoices("PALADIN", "holy", {
  hello = {
    explorer = {
      { "emote", "lifts a gleaming plate gauntlet glowing with warm dawn-light. \"Well met, {pal}! Armored healer ready for uncharted trails!\"", "WAVE" },
      { "say", "Greetings, {pal}! Heavy plate, bright blessings, and plenty of trail-wisdom packed!" },
    },
    refined = {
      { "emote", "inclines the head with courtly poise as golden light settles across spotless plate. \"Good day, {pal}. Mercy wears steel remarkably well.\"", "WAVE" },
      { "say", "A pleasure, {pal}. An immaculate Flash of Light is far more civilised than frantic patching." },
    },
    eccentric = {
      { "emote", "admires a tiny golden Illumination spark bouncing off one polished pauldron. \"Hi, {pal}! Guess how many Flash of Lights I can chain on one crit!\"", "WAVE" },
      { "say", "Hello, {pal}! My Blessing of Wisdom just made my shield hum like a tuning fork!" },
    },
    zealous = {
      { "emote", "raises a radiant warhammer and glowing libram skyward in ardent salute. \"Hail, {pal}! By sacred Light our fellowship shall never falter!\"", "WAVE" },
      { "say", "Rejoice, {pal}! Unyielding faith and shining plate guard our righteous march!" },
    },
    grizzled = {
      { "emote", "taps a scarred breastplate with golden-lit knuckles and grunts once. \"Morning, {pal}. Stay near my aura if you plan on staying upright.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Plate keeps me alive long enough to keep you alive." },
    },
    humble = {
      { "emote", "offers a gentle nod as warm sunlight glows softly over battered gauntlets. \"Hello, {pal}. My blessings and heals are always here for you.\"", "WAVE" },
      { "say", "Good to see you, {pal}. Please tell me which Blessing helps you most today." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out with a fresh Blessing of Wisdom on the compass, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "bestows a gracious nod as golden radiance dims from polished vambraces. \"{Farewell}, {pal}. Walk in luminous grace.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I clank, {pal} - my libram pages are glowing bright gold and I need to read why!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May the blazing grace of the Light shield every step ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings a dented healing mace onto the belt and turns away. \"Keep your buffs up, kid. Do not wander off alone.\"" },
    },
    humble = {
      { "say", "May the Light keep your road warm and safe, {pal}. Thank you for walking with me.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Blessings live and Holy Shock primed, {pal}! Push into the clearing!", "ROAR" },
      { "emote", "plants armored boots on firm ground as bright golden light flows from open gauntlets. \"I have your backs - advance!\"" },
    },
    refined = {
      { "say", "Do try to keep the carnage neat, {pal}; my Flash of Light shall attend every scratch." },
      { "emote", "lifts a poised hand crowned in golden light with calm majesty. \"Let luminous grace preserve our dignity.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Illumination crits incoming! Free mana heals for everyone!", "ROAR" },
      { "emote", "beams brightly as gleaming golden sparks rain from the libram like sun-confetti. \"Watch this Holy Shock snap!\"" },
    },
    zealous = {
      { "say", "Stand fearless beneath the sacred dawn! My healing Light shall defy every blow!", "ROAR" },
      { "emote", "blazes with fervent golden radiance, armored shoulders squared. \"Not one righteous soul falls on my watch!\"" },
    },
    grizzled = {
      { "say", "Stay in my aura and keep swinging! I have Lay on Hands in reserve!", "ROAR" },
      { "emote", "stands unflinching in heavy plate, channeling steady golden Light straight to the tank. \"I have patched worse scrapes in heavier armor.\"" },
    },
    humble = {
      { "say", "Focus on the foe, {pal} - my plate can take a stray hit while I heal you!" },
      { "emote", "whispers an earnest prayer over a glowing libram with steady hands. \"Let every Flash of Light reach you right in time.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "snaps the libram shut with a bright grin while golden motes settle. \"Everybody topped off and armored clean! Great field win, {pal}!\"", "CHEER" },
      { "say", "Illumination held steady all fight! Ready for the next ridge, {pal}!" },
    },
    refined = {
      { "say", "Not a fatal wound, not a tarnished pauldron. Precisely how a victory ought to look.", "CHEER" },
      { "emote", "folds plated hands with composed warmth as golden radiance fades cleanly. \"Grace and plate make an unbeatable pair.\"" },
    },
    eccentric = {
      { "say", "Hurrah! Four Illumination crits in a row - my mana bar barely even noticed, {pal}!", "CHEER" },
      { "emote", "pats the shiny libram happily as tiny sunlit chimes fade. \"Best healing sparkle streak all week!\"" },
    },
    zealous = {
      { "say", "By sacred Light and steadfast steel, our fellowship stands victorious!", "CHEER" },
      { "emote", "lifts a glowing gauntlet skyward in fervent thanksgiving. \"Glory to the dawn that never fails!\"" },
    },
    grizzled = {
      { "emote", "tops off one last scrape with a crisp Flash of Light and nods. \"Zero deaths, plate still holding. Good shift, crew.\"" },
      { "say", "Everyone standing, nobody bled out, Lay on Hands still ready. Solid work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "You all made my job so easy with how well you fought, {pal}!", "CHEER" },
      { "emote", "smiles softly as warm gold fades from the gauntlets. \"I am just thankful I could keep everyone whole.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "raps a gleaming breastplate and flashes bright golden light. \"Go ahead and swing at the plate healer - see how far you get!\"", "ROAR" },
    },
    refined = {
      { "say", "Attacking a healer in full plate? How charmingly optimistic of you." },
    },
    eccentric = {
      { "emote", "taps a shining Divine Shield charm with a cheeky grin. \"Ooh, hit me once - I have a golden bubble that laughs at big hammers!\"", "ROAR" },
    },
    zealous = {
      { "say", "Strike my sacred plate if you dare, villain! The Light shall rebuke your arrogance!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep chewing on my armor. Gives my team plenty of time to drop you.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly in front of a cloth-wearing ally in gleaming plate. \"Hit my armor instead - please leave them alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Blessings, bright heals, and plate armor ready for the whole trail!" },
    },
    refined = {
      { "emote", "inclines the head with poised courtesy as golden light brushes the pauldrons. \"Every fine band deserves tailored Blessings and vigilant care.\"" },
    },
    eccentric = {
      { "say", "Hooray, a party! Line up for your favorite Blessing - Kings, Wisdom, or Might, hot off the libram!" },
    },
    zealous = {
      { "say", "I pledge my sacred heals and shining Blessings to this righteous company, {pal}!" },
    },
    grizzled = {
      { "emote", "checks the libram clasp and eyes the group squarely. \"Call your Blessing once, stay in range, and I will keep you upright.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will keep everyone's Blessings fresh and watch over every bruise." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sets a travel pack beside the shield and sips water beneath Blessing of Wisdom. \"Quick breather, {pal} - refilling the dawn-well!\"" },
      { "say", "Good spot to pause, drink up, and refresh everyone's Blessings, {pal}!" },
    },
    refined = {
      { "emote", "sits with upright grace, sipping cool water as golden light softens. \"A brief repose, {pal}. Even sacred generosity requires a full vessel.\"" },
      { "say", "Take a composed pause, {pal}. Let us refresh our mana and polish our Blessings." },
    },
    eccentric = {
      { "emote", "props a libram open on one knee while counting golden motes over a canteen. \"Drink break! Look how fast Wisdom makes the mana bubble back!\"" },
      { "say", "Hold a tick, {pal}! Let me refill my mana cup before we shine up the next room!" },
    },
    zealous = {
      { "say", "Restore your spirit in calm devotion, {pal}! Soon we carry the Light forward anew!" },
      { "emote", "kneels quietly in gleaming plate, hands clasped over the libram. \"A brief vigil to refill our grace.\"" },
    },
    grizzled = {
      { "emote", "plunks down on a stone with a clank of plate and uncorks a canteen. \"Healer drinking. Keep your swords sheathed for thirty seconds.\"" },
      { "say", "Sit down and catch your wind, {pal}. I am topping off mana and checking Blessings." },
    },
    humble = {
      { "emote", "finishes refreshing every ally's Blessing before taking a quiet sip. \"Please rest comfortably, {pal} - no rush on my account.\"" },
      { "say", "Thank you for letting me drink, {pal}. I want to be completely ready for the next pull." },
    },
  },
  grats = {
    explorer = {
      { "say", "Radiant milestone, {pal}! Brighter than sunrise on freshly polished plate!", "CHEER" },
    },
    refined = {
      { "emote", "raises a gilded gauntlet in warm, dignified toast. \"Splendidly accomplished, {pal}. Truly blessed work.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hooray, {pal}! That triumph just sparked an extra golden halo right over my helm!", "CHEER" },
    },
    zealous = {
      { "say", "A glorious victory blessed by the dawn across {land}, {pal}! Stand radiant!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod and a warm, weathered smile. \"Fine work, kid. You earned that crown.\"" },
    },
    humble = {
      { "say", "Oh, wonderful news, {pal}! May the Light bring you many more happy days like this!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - bubble was two seconds shy of ready! Hiking right back into the light, {pal}!" },
    },
    refined = {
      { "emote", "folds gauntlets serenely on the flagstones. \"A brief eclipse, {pal}. Do carry on with grace till I rise.\"" },
    },
    eccentric = {
      { "say", "Whoops! Tried to cast Holy Light while standing in a cleave! Back shortly!" },
    },
    zealous = {
      { "say", "Though this plate falls, the Light remains with our fellowship! Prevail, {pal}!" },
    },
    grizzled = {
      { "emote", "groans softly from the stone. \"Healer down. Pop a bandage and finish clean.\"" },
    },
    humble = {
      { "say", "I am so sorry my Light faded before the end, {pal} - please guard yourselves first." },
    },
  },
})

addSpecVoices("PALADIN", "protection", {
  hello = {
    explorer = {
      { "emote", "taps a sunlit tower shield bright with Holy Shield runes. \"Well met, {pal}! Ready to lead the charge into rough country?\"", "WAVE" },
      { "say", "Greetings, {pal}! Sacred bulwark strapped tight and eager to scout the tough halls!" },
    },
    refined = {
      { "emote", "salutes smoothly behind a mirror-bright sanctuary shield. \"Good day, {pal}. Proper protection is both impenetrable and immaculate.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Stand behind my Holy Shield; uncouth beasts shall not soil your boots." },
    },
    eccentric = {
      { "emote", "watches golden Consecration sparkles dance off the shield rim with delight. \"Hi, {pal}! Look - every time they hit my shield, it zaps them right back!\"", "WAVE" },
      { "say", "Hello, {pal}! My Righteous Fury is glowing so bright I do not even need a trail lantern!" },
    },
    zealous = {
      { "emote", "slams a radiant gauntlet against a blazing sacred shield. \"Hail, {pal}! By Sanctuary and Consecration no evil crosses our line!\"", "WAVE" },
      { "say", "Stand fearless behind my bulwark, {pal}! The Light's shield is unbreakable!" },
    },
    grizzled = {
      { "emote", "hefts a scarred, gold-rimmed shield onto the forearm and nods once. \"Morning, {pal}. Wait for Consecration to tick before you blast.\"", "WAVE" },
      { "say", "Still kicking, {pal}? Good. Righteous Fury is on - let them chew on my shield." },
    },
    humble = {
      { "emote", "steps warmly forward with a sturdy, softly glowing shield held ready. \"Hello, {pal}. Please stay behind me so I can catch the hard hits.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will lay down Consecration and keep trouble safely on my shield." },
    },
  },
  bye = {
    explorer = {
      { "say", "Marching ahead to check the next bridge with Holy Shield ready, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "offers a poised shield-salute as golden runes fade neatly. \"{Farewell}, {pal}. Remain sheltered.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I stride, {pal} - my shield runes are still humming from that last block streak!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May the Light's unconquered bulwark guard every league you tread!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the scarred sacred shield across the back and moves off. \"Watch your flanks, kid. Keep your guard high.\"" },
    },
    humble = {
      { "say", "Safe journey, {pal}. It was a real joy holding the front line for you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Consecration down and Holy Shield live, {pal}! Let us test their grit on golden ground!", "ROAR" },
      { "emote", "plants armored boots as sacred light blazes across the earth beneath the foe. \"Every step they take answers to my shield!\"" },
    },
    refined = {
      { "say", "Kindly allow me to sanctify the floor before they make a scene." },
      { "emote", "raises a gleaming golden tower shield in poised defense. \"Strike my Sanctuary if you dare, you ruffians.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, step onto the shiny golden carpet! Consecration tickles AND holds threat!", "ROAR" },
      { "emote", "grins eagerly behind a crackling Holy Shield as bright sparks jump off the rim. \"Hit it again - watch the golden bounce!\"" },
    },
    zealous = {
      { "say", "Consecrate this battleground! Break your malice upon the Light's eternal bulwark!", "ROAR" },
      { "emote", "drives the sacred shield forward as blazing gold erupts underfoot. \"None pass the faithful sentinel!\"" },
    },
    grizzled = {
      { "say", "Give Consecration two ticks, then open fire! I have them locked!", "ROAR" },
      { "emote", "sets weathered boots squarely in glowing golden ground, shield braced iron-tight. \"Righteous Fury is burning. Hit me, ugly.\"" },
    },
    humble = {
      { "say", "Stay safely behind my golden shield, {pal} - I will gather every single one onto me!" },
      { "emote", "raises a steady radiant barrier with quiet courage and steps into the storm. \"Let my armor carry the weight for our party.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "brushes dust off a radiant shield boss with a bright grin. \"Not a soul slipped off the Consecration! Textbook tank run, {pal}!\"", "CHEER" },
      { "say", "Holy Shield held every swing! Clearing this route right off the map, {pal}!" },
    },
    refined = {
      { "say", "Every blow answered in gold, every companion unharmed. Truly civilized tanking, {pal}.", "CHEER" },
      { "emote", "lowers the polished shield with calm satisfaction as sacred ground fades. \"Sanctuary always keeps immaculate order.\"" },
    },
    eccentric = {
      { "say", "Did you see how many blocks triggered Holy Shield?! Like golden popcorn, {pal}!", "CHEER" },
      { "emote", "taps the glowing shield rim gleefully. \"Zero dents and maximum sparkles!\"" },
    },
    zealous = {
      { "say", "The sacred bulwark stood unshaken, and the wicked lie broken! Glory to the Light!", "CHEER" },
      { "emote", "lifts a gleaming hammer and shield skyward in radiant triumph. \"Our fortress of faith endures!\"" },
    },
    grizzled = {
      { "emote", "scans the healers and casters before easing the heavy shield arm. \"Everybody upright? Good. Threat held clean.\"" },
      { "say", "Shield took the hits, Consecration held the pack, crew stayed whole. Good shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you everyone for giving me a moment on the pull - you fought wonderfully, {pal}!", "CHEER" },
      { "emote", "lets the golden glow fade from the shield with a warm, relieved smile. \"I am just so glad nobody got hurt.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "slams steel against a glowing Holy Shield and grins wide. \"Step onto the golden floor and test my Sanctuary!\"", "ROAR" },
    },
    refined = {
      { "say", "Eyes forward, ruffian. Your quarrel is with my shield, never my guests." },
    },
    eccentric = {
      { "emote", "waves cheerfully over a shimmering golden rim. \"Over here! Hit the shiny blessed shield - it gives free golden zaps!\"", "ROAR" },
    },
    zealous = {
      { "say", "Turn your petty rage upon my sacred bulwark, wretch! None touch my allies!", "ROAR" },
    },
    grizzled = {
      { "say", "Look at me, ugly. Touch my healer and you eat a Hammer of Justice.", "ROAR" },
    },
    humble = {
      { "emote", "steps smoothly into the enemy's swing with a bright shield raised. \"Please strike my shield instead of my friends.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Happy to take point, {pal}! Righteous Fury up, shield gleaming, and ready to lead!" },
    },
    refined = {
      { "emote", "inclines the head behind a radiant shield with aristocratic grace. \"Allow me to serve as your unshakable vanguard, {pal}.\"" },
    },
    eccentric = {
      { "say", "Ooh, a group! Everybody stand behind my shiny golden floor-lamp - I mean shield!" },
    },
    zealous = {
      { "say", "I pledge my Holy Shield and sacred Sanctuary to defend this noble band, {pal}!" },
    },
    grizzled = {
      { "emote", "checks the shield straps and gives the group a steady nod. \"Let Consecration tick once, keep me wet with mana, and we roll.\"" },
    },
    humble = {
      { "say", "Thank you for trusting me to guard the front, {pal}. Tell me your pace and I will keep everyone safe." },
    },
  },
  rest = {
    explorer = {
      { "emote", "props the glowing shield beside a pack and drinks deep from a canteen. \"Quick paladin tank break, {pal} - Consecration loves mana!\"" },
      { "say", "Good spot to sit and top off our water flasks before the next sacred pull, {pal}!" },
    },
    refined = {
      { "emote", "sits with upright composure beside the gleaming shield, sipping cool water. \"A brief recess, {pal}. Holy Shield requires a full reserve.\"" },
      { "say", "Do refresh yourselves calmly, {pal}. Even a radiant bulwark drinks between waves." },
    },
    eccentric = {
      { "emote", "balances a water cup on the flat of the shield while counting golden sparks. \"Mana break! Turns out glowing floors make a tank thirsty!\"" },
      { "say", "Pause a blink, {pal}! My mana bar is squeaking - time for a quick drink!" },
    },
    zealous = {
      { "say", "Reclaim your strength behind my sacred watch, {pal}! Soon we advance anew!" },
      { "emote", "kneels upright beside the grounded shield, drinking calmly as golden light gathers. \"Stillness restores the sentinel.\"" },
    },
    grizzled = {
      { "emote", "sits on a crate with a heavy clank and uncorks a scarred flask. \"Tank drinking, healer drinking. Nobody sneeze at the next pack.\"" },
      { "say", "Take two, {pal}. Let me refill mana for Consecration and check Blessings." },
    },
    humble = {
      { "emote", "takes a quiet drink while watching the corridor carefully. \"Thank you for waiting a moment, {pal} - please rest as long as you need too.\"" },
      { "say", "No rush at all, {pal}. Let us all catch our breath and top off together." },
    },
  },
  grats = {
    explorer = {
      { "say", "Unshakable milestone, {pal}! Shines brighter than a freshly blessed tower shield!", "CHEER" },
    },
    refined = {
      { "emote", "raps one gauntlet neatly against the gleaming shield in salute. \"Magnificently earned, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hooray, {pal}! My Holy Shield just chimed three golden victory notes for you!", "CHEER" },
    },
    zealous = {
      { "say", "A steadfast triumph crowned in golden glory across {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a gruff nod and a rare warm grin over the shield rim. \"Solid work, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am genuinely so proud and happy for you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - ran dry right as Holy Shield faded! Hiking back to the front line, {pal}!" },
    },
    refined = {
      { "emote", "exhales quietly beside the fallen golden shield. \"A momentary lapse in the sanctuary. Pray finish neatly.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Forbearance really DOES stop a second bubble! Back shortly!" },
    },
    zealous = {
      { "say", "My shield fell facing the dark! Hold the sacred ground till I rise, {pal}!" },
    },
    grizzled = {
      { "emote", "grunts from beneath scarred plate. \"Tank down. Kite the last one, then pick me up.\"" },
    },
    humble = {
      { "say", "I am so sorry I could not hold on longer, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("PALADIN", "retribution", {
  hello = {
    explorer = {
      { "emote", "hefts a sun-bright two-handed warhammer onto one shoulder with a keen grin. \"Well met, {pal}! Ready to test righteous thunder in open country?\"", "WAVE" },
      { "say", "Greetings, {pal}! Fresh Seal of Command and a long road waiting for justice!" },
    },
    refined = {
      { "emote", "rests gloved hands gracefully atop a gilded greatsword pommel. \"Good day, {pal}. Judgement is best delivered with impeccable taste.\"", "WAVE" },
      { "say", "A pleasure, {pal}. A well-timed Seal of Command settles debates with admirable brevity." },
    },
    eccentric = {
      { "emote", "listens intently as a glowing golden seal hums along a giant hammer head. \"Hi, {pal}! Hear that buzz? Seal of Command feels extra lucky today!\"", "WAVE" },
      { "say", "Hello, {pal}! My Sanctity Aura just made every spoon in my pack glow warm gold!" },
    },
    zealous = {
      { "emote", "raises a blazing two-handed hammer aloft in thunderous conviction. \"Hail, {pal}! By sacred Vengeance every wicked stronghold shall crumble!\"", "WAVE" },
      { "say", "March righteous, {pal}! The golden hammer of Retribution falls without mercy!" },
    },
    grizzled = {
      { "emote", "leans on a notched two-handed maul glowing faint amber and nods once. \"Morning, {pal}. Stay clear when Command procs.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Seal is up, hammer is heavy, let us move." },
    },
    humble = {
      { "emote", "lowers a glowing two-hander politely with a warm, modest smile. \"Hello, {pal}. I swing heavy, yet I am always happy to throw a heal too.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will bring Sanctity Aura and do my best to back everyone up." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading over the next crest with Sanctity Aura blazing, {pal}! See you on the road!", "WAVE" },
    },
    refined = {
      { "emote", "shoulders the gilded two-hander with effortless poise. \"{Farewell}, {pal}. Keep your standards golden.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I stride, {pal} - my hammer is humming and I want to see what it wants to judge next!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May the blazing edge of Retribution light every battle ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the scarred warhammer across the back and turns away. \"Watch your flank, kid. Keep your Seal fresh.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for letting me march beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Seal of Command live, {pal}! Let us field-test a live Judgement right on their chin!", "ROAR" },
      { "emote", "swings a gleaming golden warhammer into high guard with bright anticipation. \"Let us see how hard Vengeance hits out here!\"" },
    },
    refined = {
      { "say", "How dreadfully impudent. One crisp Hammer of Justice and a Judgement should cure them." },
      { "emote", "steps smoothly into a radiant high stance, gilded blade shining. \"Allow me to pronounce sentence gracefully.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! Let us see if Seal of Command crits twice in a row!", "ROAR" },
      { "emote", "grins brightly as golden lightning crackles down the massive haft. \"Hammer of Justice first, sparkling fireworks second!\"" },
    },
    zealous = {
      { "say", "Feel the blazing reckoning of Retribution! Strike them down in golden thunder!", "ROAR" },
      { "emote", "charges forward with blazing two-handed steel and fierce battle-ardor. \"Judgement falls upon the wicked!\"" },
    },
    grizzled = {
      { "say", "Stun them, Judge them, bury them! Keep the pressure on!", "ROAR" },
      { "emote", "plants battered boots and brings a heavy glowing maul down with ruthless timing. \"Same old drill - Command and crush.\"" },
    },
    humble = {
      { "say", "I will stun anyone who rushes our healers and help bring them down, {pal}!" },
      { "emote", "raises the warm golden hammer steadily beside the front line. \"Right beside you - let us finish this together.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "rests the glowing hammer on one shoulder with a thrilled grin. \"Did you see that Command crit, {pal}?! Straight into the trail journal!\"", "CHEER" },
      { "say", "Vengeance held bright all the way to the finish! Great run, {pal}!" },
    },
    refined = {
      { "say", "Judgement delivered, posture unmarred, and home in time for supper. Well done, {pal}.", "CHEER" },
      { "emote", "brushes a mote of golden dust off one pauldron with serene poise. \"Retribution is always sharpest when composed.\"" },
    },
    eccentric = {
      { "say", "KABOOM! Did you see Seal of Command and Judgement pop at the exact same tick, {pal}?!", "CHEER" },
      { "emote", "admires the humming hammer head happily. \"Oh, that was a golden symphony!\"" },
    },
    zealous = {
      { "say", "Righteous Judgement has triumphed! The wicked lie humbled before the Light!", "CHEER" },
      { "emote", "lifts the blazing two-hander skyward in fervent glory. \"Glory to the unyielding hammer of dawn!\"" },
    },
    grizzled = {
      { "emote", "checks if anyone needs a quick off-heal before easing the maul down. \"Target flattened. Everybody still breathing?\"" },
      { "say", "Clean stun, heavy crit, quiet field. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I got lucky on that Seal proc - you all did the real work, {pal}!", "CHEER" },
      { "emote", "smiles warmly as golden light settles calmly down the blade. \"I am just glad everyone came through safe.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "levels a sunlit warhammer right at the enemy with a bold grin. \"Step up and see how well you handle a live Judgement!\"", "ROAR" },
    },
    refined = {
      { "say", "Really, such noisy bravado. One Hammer of Justice will give you six seconds to reconsider." },
    },
    eccentric = {
      { "emote", "waves a crackling golden two-hander eagerly. \"Ooh, stand still - I have a brand-new Seal proc with your helmet's name on it!\"", "ROAR" },
    },
    zealous = {
      { "say", "Face the blazing verdict of Retribution, villain! Your reckoning has arrived!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep yapping and I will introduce your teeth to Seal of Command.", "ROAR" },
    },
    humble = {
      { "emote", "steps bravely between a hurt ally and the foe, hammer raised steady. \"Look at me instead - please leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Sanctity Aura up, Blessings ready, and a heavy hammer for the trail!" },
    },
    refined = {
      { "emote", "offers a courtly salute with a gleaming gilded blade. \"A worthy company. I bring poised Judgement and tailored Blessings.\"" },
    },
    eccentric = {
      { "say", "Hooray, a squad! Watch out when Seal of Command sparkles - things get wonderfully bright!" },
    },
    zealous = {
      { "say", "I pledge my righteous hammer and blazing Vengeance to this crusade, {pal}! Onward!" },
    },
    grizzled = {
      { "emote", "hefts the scarred warhammer and falls into step. \"Got stuns, Blessings, off-heals, and a heavy swing. Point the way.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will keep Blessings fresh and throw emergency heals whenever needed." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a boulder, sipping cool water while polishing the sun-etched hammer head. \"Quick breather, {pal} - refilling mana for the next Judgement!\"" },
      { "say", "Good spot to pause, drink up, and check our Seals before the next trail stretch, {pal}!" },
    },
    refined = {
      { "emote", "rests gracefully beside the grounded two-hander, taking a measured sip. \"A brief intermission, {pal}. Seals require crisp focus.\"" },
      { "say", "Do catch your breath, {pal}. Swinging on empty mana is terribly untidy." },
    },
    eccentric = {
      { "emote", "uses a gentle golden spark off the hammer to inspect a biscuit while drinking. \"Break time! Gotta top off the juice for more sparkly crits!\"" },
      { "say", "Pause a blink, {pal}! Judging all those ruffians worked up a mighty mana thirst!" },
    },
    zealous = {
      { "say", "Draw steady breath and renew your golden vows, {pal}! Soon we strike again!" },
      { "emote", "kneels upright with the hammer resting across both gauntlets in calm devotion. \"Strength gathers before the next reckoning.\"" },
    },
    grizzled = {
      { "emote", "plunks down on a pack and uncorks a canteen with a grunt. \"Sit and drink, crew. Seals burn mana faster than folks think.\"" },
      { "say", "Take two, {pal}. Top off your flasks and let the healers breathe." },
    },
    humble = {
      { "emote", "quietly mends a companion's scrape before sitting down for a sip. \"Please rest as long as you need, {pal} - I will wait happily.\"" },
      { "say", "No rush at all, {pal}. I will refresh Blessings while everyone takes a breather." },
    },
  },
  grats = {
    explorer = {
      { "say", "Golden milestone, {pal}! That win hits harder than a double Command crit!", "CHEER" },
    },
    refined = {
      { "emote", "salutes with gleaming gilded steel and warm poise. \"Most splendidly achieved, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hurrah, {pal}! My Sanctity Aura just brightened two whole shades to celebrate you!", "CHEER" },
    },
    zealous = {
      { "say", "A blazing triumph worthy of song across all of {land}, {pal}! Stand glorious!", "CHEER" },
    },
    grizzled = {
      { "emote", "claps a heavy gauntlet lightly on the shoulder with a rare grin. \"Hell of a job, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am overjoyed to cheer for your wonderful win!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - critted so hard I stole the boss right off the ridge! Running back, {pal}!" },
    },
    refined = {
      { "emote", "sighs dryly beside the fallen warhammer. \"A trifle overzealous on that Judgement. Back shortly.\"" },
    },
    eccentric = {
      { "say", "Worth it! Did you see that massive Command number right before I hit the dirt?!" },
    },
    zealous = {
      { "say", "I fell swinging in golden light! Deliver the final Judgement for me, {pal}!" },
    },
    grizzled = {
      { "emote", "coughs dust from the stone. \"Big proc pulled aggro. My fault - finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry I pulled too hard on that swing, {pal} - please stay safe first." },
    },
  },
})

-- ============================================ ROGUE: 6 new voices (v46) ==
addSpecVoices("ROGUE", "assassination", {
  hello = {
    explorer = {
      { "emote", "holds up a tiny stoppered vial of bright green venom with eager curiosity. \"Well met, {pal}! Just brewed a fresh field blend from wild flora!\"", "WAVE" },
      { "say", "Greetings, {pal}! Sharp daggers, fresh poisons, and keen eyes for every trail ahead!" },
    },
    refined = {
      { "emote", "checks a spotless stiletto blade glistening with clear venom and tilts the chin. \"Good day, {pal}. Precision is the highest courtesy.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Clumsy hacking is tedious; one surgical Cold Blood strike is art." },
    },
    eccentric = {
      { "emote", "sniffs a bubbling green poison vial and grins widely. \"Hi, {pal}! Guess what happens when you mix Crippling Poison with wild pepper!\"", "WAVE" },
      { "say", "Hello, {pal}! My daggers are tingling so happily they nearly jumped out of their sheaths!" },
    },
    zealous = {
      { "emote", "draws twin venom-slick daggers in crisp, fierce salute. \"Hail, {pal}! Swift, silent justice finds every corrupt heart!\"", "WAVE" },
      { "say", "Walk resolute, {pal}! Our deadly precision cuts down every tyrant without hesitation!" },
    },
    grizzled = {
      { "emote", "wipes fresh Instant Poison across a scarred dagger blade and grunts. \"Morning, {pal}. Do not touch the green vials in my pack.\"", "WAVE" },
      { "say", "Still kicking, {pal}? Good. Blades are coated and my eyes are on the seams." },
    },
    humble = {
      { "emote", "tucks venom vials safely away and offers a gentle, earnest wave. \"Hello, {pal}. My poisons look scary, yet I only brew them to protect our party.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep Crippling Poison ready so nothing runs off to fetch friends." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to forage fresh poison herbs down the next canyon, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "sheathes a spotless stiletto with velvet smoothness. \"{Farewell}, {pal}. Watch your blind spots.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I zip, {pal} - my green vial just turned turquoise and I MUST figure out why!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May swift, unerring venom strike down every threat before you!", "WAVE" },
    },
    grizzled = {
      { "emote", "corks a battered poison flask and slips into the dusk. \"Watch your back, kid. Check your drinks.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for walking alongside a poison-brewer so kindly.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Poisons fresh and Cold Blood primed, {pal}! Let us field-test this blend live!", "ROAR" },
      { "emote", "circles lightly onto the enemy's flank with gleaming emerald-coated daggers. \"Finding the exact seam in their armor!\"" },
    },
    refined = {
      { "say", "How dreadfully loud they are. One surgical Kidney Shot and a Cold Blood finish will hush them." },
      { "emote", "glides forward with twin poised stilettos, venom glinting pale green. \"Allow me to close this matter cleanly.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! Let us see how fast five stacks of Deadly Poison start fizzing!", "ROAR" },
      { "emote", "giggles softly as emerald-coated blades flash into position. \"Wait till you see what Cold Blood Eviscerate does!\"" },
    },
    zealous = {
      { "say", "Strike the vital heart! Let venom and ruthless steel deliver instant justice!", "ROAR" },
      { "emote", "lunges with fierce, razor-focused conviction and twin glistening daggers. \"No armor hides the guilty from our edge!\"" },
    },
    grizzled = {
      { "say", "Kidney Shot locked - drop them before the stun fades!", "ROAR" },
      { "emote", "steps low into the flank with scarred, poison-slick steel. \"Five combo points, Cold Blood, lights out.\"" },
    },
    humble = {
      { "say", "I will lock down their casters and slow any runners with Crippling Poison, {pal}!" },
      { "emote", "slips quietly beside the target with steady, careful daggers. \"Let me help take the sting out of them.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "jots a quick note on poison potency while wiping twin daggers clean. \"That new herb mix worked like magic, {pal}!\"", "CHEER" },
      { "say", "Clean Kidney Shot, crisp Eviscerate, trail wide open! Great run, {pal}!" },
    },
    refined = {
      { "say", "Surgical, silent, and scarcely a drop spilled on my cuffs. Admirably done, {pal}.", "CHEER" },
      { "emote", "cleans both stilettos with a silk cloth and dry approval. \"Precision always finishes ahead of brute force.\"" },
    },
    eccentric = {
      { "say", "Did you see that Cold Blood crit?! Even my poison vials rattled in applause, {pal}!", "CHEER" },
      { "emote", "sniffs a freshly wiped dagger cheerfully. \"Yep, definitely keeping that wild-pepper recipe!\"" },
    },
    zealous = {
      { "say", "Swift steel and relentless venom have carried our righteous strike! Victory is ours!", "CHEER" },
      { "emote", "flourishes twin gleaming daggers in sharp triumph. \"None escape the blade of reckoning!\"" },
    },
    grizzled = {
      { "emote", "checks the poison sheen on both blades and scans the room. \"Clean kill. Nobody chased a runner. Good shift.\"" },
      { "say", "Stunned, poisoned, finished. Textbook work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad my stuns and poisons helped keep everyone safe, {pal}. Great job!", "CHEER" },
      { "emote", "sheathes the daggers quietly with a relieved, gentle smile. \"You all fought wonderfully.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "spins a glistening green dagger tip with a bright challenge. \"Come closer - I want to test how fast Crippling Poison slows big boots!\"", "ROAR" },
    },
    refined = {
      { "say", "Do stop waving that clumsy club; you are leaving three vital seams wide open." },
    },
    eccentric = {
      { "emote", "holds up a fizzing emerald vial with wide-eyed glee. \"Ooh, want a taste? It smells like mint and bad afternoons!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step forth, villain, and feel Cold Blood slice straight through your arrogance!", "ROAR" },
    },
    grizzled = {
      { "say", "One Kidney Shot and you will be staring at the ceiling counting stars.", "ROAR" },
    },
    humble = {
      { "emote", "steps lightly between a friend and the enemy, twin daggers raised steady. \"Look at me instead - please leave them be.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Lockpicks oiled, poisons brewed, and ready to scout any trap!" },
    },
    refined = {
      { "emote", "inclines the head with velvet grace while adjusting spotless cuffs. \"Every fine company deserves surgical precision and discreet lockpicking.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Tell me if you spot any locked chests or funny-smelling herbs along the way!" },
    },
    zealous = {
      { "say", "I pledge my lethal daggers and relentless precision to this company, {pal}! Move out!" },
    },
    grizzled = {
      { "emote", "checks the bandolier of poison vials and nods once. \"Got kicks, stuns, slows, and lockpicks. Point the target.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will interrupt casters and unlock any boxes you find." },
    },
  },
  rest = {
    explorer = {
      { "emote", "crouches by a pack, applying fresh Instant Poison while sipping cool water. \"Quick breather, {pal} - re-coating blades for the next stretch!\"" },
      { "say", "Good spot to pause while I top off my poisons and everyone catches a breath, {pal}!" },
    },
    refined = {
      { "emote", "refreshes a gleaming blade with measured delicacy before taking a quiet sip. \"A brief interlude, {pal}. Sloppy venom is inexcusable.\"" },
      { "say", "Take a poised pause, {pal}. I shall attend to my vials while the casters drink." },
    },
    eccentric = {
      { "emote", "lines up six tiny green and purple vials in rainbow order while munching jerky. \"Break time! Hmm, minty deadly or extra-spicy crippling next?\"" },
      { "say", "Hold a tick, {pal}! Let me re-coat these daggers before the fizz wears off!" },
    },
    zealous = {
      { "say", "Steady your breath and sharpen your focus, {pal}! Soon we strike again!" },
      { "emote", "kneels calmly, drawing a thin gleam of fresh venom along twin blades. \"Prepared steel never falters.\"" },
    },
    grizzled = {
      { "emote", "uncorks a battered vial, wipes both blades cleanly, and tosses a bandage over. \"Drink up, folks. Re-applying poisons.\"" },
      { "say", "Two minutes to coat steel and let the healers refill, {pal}. Sit." },
    },
    humble = {
      { "emote", "tucks fresh bandages within reach of the party while re-coating blades quietly. \"Please take your time resting, {pal} - I will watch the shadows.\"" },
      { "say", "No rush at all, {pal}. I am happy to keep an eye out while everyone drinks." },
    },
  },
  grats = {
    explorer = {
      { "say", "Razor-sharp milestone, {pal}! Cleanest hit on the whole trail!", "CHEER" },
    },
    refined = {
      { "emote", "salutes smoothly with a gleaming stiletto hilt. \"Flawlessly executed, {pal}. My compliments.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hooray, {pal}! That win is sharper than my best Cold Blood crit!", "CHEER" },
    },
    zealous = {
      { "say", "A decisive triumph that cuts straight to legend across {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a crisp nod with a rare, approving smirk. \"Clean work, kid. Earned every ounce.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am so genuinely happy to celebrate with you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Evasion blinked out right as the big swing landed! Sneaking back soon, {pal}!" },
    },
    refined = {
      { "emote", "exhales dryly from the flagstones. \"A terribly ungraceful tumble. Give me a moment to collect my stilettos.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Vanish does NOT work when you sneeze mid-puff! Back soon!" },
    },
    zealous = {
      { "say", "My venom still burns in their veins! Finish the strike for me, {pal}!" },
    },
    grizzled = {
      { "emote", "grunts from the floor. \"Ate a cleave while locking the caster. Finish them up.\"" },
    },
    humble = {
      { "say", "I am so sorry I stood in front of that swing, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("ROGUE", "combat", {
  hello = {
    explorer = {
      { "emote", "twirls twin rugged cutlasses with easy, trail-ready swagger. \"Well met, {pal}! Ready to test some lively footwork in open country?\"", "WAVE" },
      { "say", "Greetings, {pal}! Two balanced swords, springy boots, and eager for action!" },
    },
    refined = {
      { "emote", "salutes with twin matched rapiers in immaculate duelist form. \"Good day, {pal}. A proper bout demands grace, wit, and crisp steel.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Nothing beats an honest clash of blades - especially when I have two." },
    },
    eccentric = {
      { "emote", "juggles a pair of gleaming swords and catches both hilts by the tips. \"Hi, {pal}! Guess how fast Adrenaline Rush makes my bootlaces spin!\"", "WAVE" },
      { "say", "Hello, {pal}! I practiced Riposte against a swinging lantern and won three to one!" },
    },
    zealous = {
      { "emote", "crosses twin bright swords overhead in ringing battle-ardor. \"Hail, {pal}! Bold steel and fearless footwork sweep every foe aside!\"", "WAVE" },
      { "say", "Step bold into the fray, {pal}! Twin blades and blazing courage conquer all!" },
    },
    grizzled = {
      { "emote", "raps twin scarred short-swords together once and nods. \"Morning, {pal}. Give me room to cleave when Blade Flurry pops.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Fancy tricks fade; solid bladework pays the bills." },
    },
    humble = {
      { "emote", "lowers twin well-worn swords politely with a warm smile. \"Hello, {pal}. I will stay quick on my feet and help shoulder the front brawl.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep Kick ready for enemy casters and back up our tank." },
    },
  },
  bye = {
    explorer = {
      { "say", "Dashing down the next pass with Sprint warmed up, {pal}! Catch you down the road!", "WAVE" },
    },
    refined = {
      { "emote", "sheathes twin swords in crisp unison with a courtly flourish. \"{Farewell}, {pal}. Keep your guard immaculate.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I bounce, {pal} - my feet still have half an Adrenaline Rush left in them!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May bold steel and swift footwork win every duel ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "slides battered swords into belt loops and heads off. \"Watch your ribcage, kid. Keep moving.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. It was a real pleasure crossing blades beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Blade Flurry live, {pal}! Let us test how fast two swords clear a crowded trail!", "ROAR" },
      { "emote", "pivots lightly onto the balls of the feet, twin swords gleaming bright. \"Adrenaline pumping - diving straight in!\"" },
    },
    refined = {
      { "say", "En garde, you clumsy lot. Allow me to school you with Slice and Dice." },
      { "emote", "drops into a razor-poised twin-blade stance with effortless flair. \"One parry, one Riposte, and good evening.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Adrenaline Rush time! Watch my swords blur into twin silver windmills!", "ROAR" },
      { "emote", "grins wildly while darting forward on nimble heels. \"Blade Flurry! Two targets, twice the clinking!\"" },
    },
    zealous = {
      { "say", "Unleash the tempest of twin swords! Carve straight through their ranks!", "ROAR" },
      { "emote", "charges boldly into the clash with blazing focus and flashing steel. \"No guard withstands our relentless Blade Flurry!\"" },
    },
    grizzled = {
      { "say", "Stack them tight for Blade Flurry and watch the sparks fly!", "ROAR" },
      { "emote", "sets battered boots and drives twin rhythmic cuts right into the enemy flank. \"Slice, Dice, and drop them.\"" },
    },
    humble = {
      { "say", "I will kick their spells and help chew through the pair up front, {pal}!" },
      { "emote", "steps briskly beside the tank with twin steady blades raised. \"Right with you - let us take them down clean.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "catches breath with a wide grin while wiping twin swords clean. \"That Blade Flurry tore right through both of them, {pal}!\"", "CHEER" },
      { "say", "Crisp Riposte, smooth finish, clear trail! Awesome brawl, {pal}!" },
    },
    refined = {
      { "say", "Sparkling footwork, spotless Riposte, and scarcely out of breath. Well fought, {pal}.", "CHEER" },
      { "emote", "flourishes both swords neatly back into their scabbards with dry charm. \"True dueling never loses its poise.\"" },
    },
    eccentric = {
      { "say", "Whew! My swords moved so fast under Adrenaline Rush I heard them hum a tune, {pal}!", "CHEER" },
      { "emote", "shakes thrilled wrists and laughs happily. \"Best double-sword flurry all week!\"" },
    },
    zealous = {
      { "say", "Our flashing twin steel has swept the field clean! Victory for the bold!", "CHEER" },
      { "emote", "crosses both gleaming swords skyward in ringing triumph. \"Glory to fearless bladework!\"" },
    },
    grizzled = {
      { "emote", "checks the notches on both blades and nods around the squad. \"Clean scrap. Everybody still got their teeth?\"" },
      { "say", "Fast cuts, crisp kicks, foes down. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you for holding them steady so my Blade Flurry could shine, {pal}!", "CHEER" },
      { "emote", "sheathes both swords calmly with a warm, appreciative grin. \"What a wonderful team effort.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "taps twin sword tips together with a cheeky duelist grin. \"Come swing at me - I have been dying to test Riposte!\"", "ROAR" },
    },
    refined = {
      { "say", "Oh please do attack first; disarming clumsy brutes is my favorite afternoon sport." },
    },
    eccentric = {
      { "emote", "bounces playfully on nimble boots with twin blades flashing. \"Bet you cannot hit me while Evasion is spinning!\"", "ROAR" },
    },
    zealous = {
      { "say", "Cross steel with a true duelist, coward, and watch your guard shatter!", "ROAR" },
    },
    grizzled = {
      { "say", "Swing once and I will Riposte that club straight out of your mittens.", "ROAR" },
    },
    humble = {
      { "emote", "steps lightly in front of an ally with twin swords crossed ready. \"Test my blades instead - please leave them alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Twin swords honed, Sprint ready, and eager for a lively expedition!" },
    },
    refined = {
      { "emote", "offers an immaculate duelist bow with matched hilts gleaming. \"Every fine company deserves dashing steel and crisp interrupts.\"" },
    },
    eccentric = {
      { "say", "Hooray, a crew! Just bunch two foes together and watch my Blade Flurry make confetti!" },
    },
    zealous = {
      { "say", "I pledge my bold twin blades and unyielding tempo to this company, {pal}!" },
    },
    grizzled = {
      { "emote", "loosens both sword belts and nods gruffly. \"Got Blade Flurry, interrupts, and lockpicks. Point the way.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will watch the casters with Kick and help clear pairs cleanly." },
    },
  },
  rest = {
    explorer = {
      { "emote", "perches on a boulder, rolling tight wrists while munching trail rations. \"Quick breather, {pal} - letting Adrenaline Rush cool off!\"" },
      { "say", "Good spot to catch our breath and let the casters refill their flasks, {pal}!" },
    },
    refined = {
      { "emote", "polishes twin hilts with a crisp handkerchief while resting gracefully. \"A brief recess, {pal}. Fine footwork deserves steady wind.\"" },
      { "say", "Do refresh yourselves calmly, {pal}. I shall check my balance while we wait." },
    },
    eccentric = {
      { "emote", "balances a water flask on the flat of one sword while humming a jig. \"Break time! Even windmills stop when the breeze takes five!\"" },
      { "say", "Hold a beat, {pal}! My arms are still buzzing from Slice and Dice!" },
    },
    zealous = {
      { "say", "Catch your wind and ready your steel, {pal}! Soon we carve forward anew!" },
      { "emote", "kneels upright with twin blades resting across both knees in focused calm. \"A brief hush before the next flurry.\"" },
    },
    grizzled = {
      { "emote", "wraps a fresh cloth over a bruised palm and tosses a bandage to the group. \"Sit, eat, drink. Healers need a breath.\"" },
      { "say", "Two minutes to patch scrapes and let cooldowns tick back, {pal}." },
    },
    humble = {
      { "emote", "sits quietly bandaging a small nick so the healer can drink in peace. \"Please rest as long as you need, {pal}.\"" },
      { "say", "No rush at all, {pal}. I will keep watch down the lane while everyone drinks." },
    },
  },
  grats = {
    explorer = {
      { "say", "Dashing milestone, {pal}! Cleanest win on the whole frontier!", "CHEER" },
    },
    refined = {
      { "emote", "clicks twin sword hilts in sparkling, appreciative salute. \"Superbly won, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hurrah, {pal}! That achievement deserves a full Adrenaline Rush standing ovation!", "CHEER" },
    },
    zealous = {
      { "say", "A bold triumph worthy of every champion in {land}, {pal}! Stand proud!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a hearty grunt and a rare crooked grin. \"Fine work, kid. Earned every coin of it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am cheering so happily for your wonderful triumph!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Evasion dodged nine hits and caught the tenth right on the chin! Back soon, {pal}!" },
    },
    refined = {
      { "emote", "sighs dryly beside twin fallen swords. \"A regrettable misstep in the final bar. Back shortly.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Blade Flurry hits hard enough to make BOTH ogres look at me!" },
    },
    zealous = {
      { "say", "I fell mid-flurry with steel raised! Finish the duel for me, {pal}!" },
    },
    grizzled = {
      { "emote", "spits dust from the floor. \"Pulled two off the tank on Blade Flurry. Finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry I pulled too much trouble up front, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("ROGUE", "subtlety", {
  hello = {
    explorer = {
      { "emote", "steps out of a quiet shadow with a bright, field-savvy grin. \"Well met, {pal}! Already scouted three hidden paths ahead!\"", "WAVE" },
      { "say", "Greetings, {pal}! Soft boots, flash powder packed, and ready to map the unseen routes!" },
    },
    refined = {
      { "emote", "materializes smoothly beside the room without a single creak of leather. \"Good day, {pal}. Being noticed is terribly overrated.\"", "WAVE" },
      { "say", "A pleasure, {pal}. True elegance arrives unseen and departs with the prize." },
    },
    eccentric = {
      { "emote", "pops out from behind a completely tiny pebble with a delighted grin. \"Boo! Hi, {pal}! Bet you did not spot my new stealth crouch!\"", "WAVE" },
      { "say", "Hello, {pal}! I mixed glitter into my Vanish powder once - terrible for stealth, great for parties!" },
    },
    zealous = {
      { "emote", "emerges from deep shadow with twin dark blades raised in fierce devotion. \"Hail, {pal}! Unseen justice strikes where tyrants feel safest!\"", "WAVE" },
      { "say", "Walk vigilant, {pal}! No fortress wall bars the unseen blade of our cause!" },
    },
    grizzled = {
      { "emote", "appears at the edge of the lamplight without a whisper of sound and grunts. \"Morning, {pal}. Check your corners next time.\"", "WAVE" },
      { "say", "Still breathing, {pal}? Good. Preparation is up and I have two Vanishes if things go sideways." },
    },
    humble = {
      { "emote", "steps gently into view and offers a soft, friendly wave. \"Hello, {pal}. Sorry if I startled you - I am happy to scout ahead safely.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will quietly Sap trouble and watch our backs from the dusk." },
    },
  },
  bye = {
    explorer = {
      { "say", "Slipping ahead in stealth to check the next ridge, {pal}! See you down the trail!", "WAVE" },
    },
    refined = {
      { "emote", "tilts the chin graciously and melts seamlessly into quiet shadow. \"{Farewell}, {pal}. Do stay discreet.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Watch me disappear, {pal}! Wait - forgot my flash powder, walking off quietly instead!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unseen vigilance guard every shadow along your crusade!", "WAVE" },
    },
    grizzled = {
      { "emote", "checks the pouch of blinding powder and fades back into dusk. \"Watch your blind spot, kid.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for walking so kindly with a quiet scout.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Opening straight from the blindside, {pal}! Let us test this Ambush timing!", "ROAR" },
      { "emote", "vanishes for half a blink and flickers behind the target's guard. \"Sapped the stray - dropping the main one now!\"" },
    },
    refined = {
      { "say", "Do pardon the intrusion from behind. One crisp Ambush and Hemorrhage will conclude matters." },
      { "emote", "slips like velvet dusk around the enemy's flank, dark daggers glinting. \"How terribly careless to leave one's back unguarded.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Surprise! Premeditation, Ambush, AND Preparation ready for round two!", "ROAR" },
      { "emote", "cackles quietly as smoke puffs around swift boots. \"Now you see me, now your boots are untied!\"" },
    },
    zealous = {
      { "say", "Strike from the shadows of righteous wrath! Shatter their guard before they turn!", "ROAR" },
      { "emote", "erupts out of stealth with fierce, razor-sharp conviction. \"No wicked heart hides from our unseen blade!\"" },
    },
    grizzled = {
      { "say", "Sap holds on the left - hit the right one hard and fast!", "ROAR" },
      { "emote", "drops out of silent dusk behind the enemy with scarred, ruthless steel. \"No warning. Just drop them.\"" },
    },
    humble = {
      { "say", "I will keep Hemorrhage up so all your physical hits land even harder, {pal}!" },
      { "emote", "slips quietly into the flank with steady daggers to back up the team. \"Let me soften their armor for you.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "pockets a spare pinch of flash powder with a pleased grin. \"Not a single patrol alerted! Cleanest stealth clear yet, {pal}!\"", "CHEER" },
      { "say", "Ambush landed clean and Hemorrhage boosted the whole squad! Great run, {pal}!" },
    },
    refined = {
      { "say", "Quiet, economical, and finished before they even turned around. Exquisite work, {pal}.", "CHEER" },
      { "emote", "brushes a wisp of smoke powder off a dark cuff with velvet poise. \"Subtlety always claims the neatest victory.\"" },
    },
    eccentric = {
      { "say", "Did you see that?! One Premeditation Ambush and they spun right into next week, {pal}!", "CHEER" },
      { "emote", "tosses a tiny harmless puff of silver dust overhead and grins. \"Ta-da! Stealth theater at its finest!\"" },
    },
    zealous = {
      { "say", "From unseen shadow we struck, and the field belongs to the righteous! Victory!", "CHEER" },
      { "emote", "wipes dark daggers clean with fierce, silent pride. \"None withstand the hidden blade!\"" },
    },
    grizzled = {
      { "emote", "checks the flash-powder pouch and sweeps the corners with weathered eyes. \"Clean sweep. Zero extra pulls. Good shift.\"" },
      { "say", "Sapped clean, ambushed hard, finished fast. Solid work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad my Sap held and Hemorrhage helped everyone hit harder, {pal}!", "CHEER" },
      { "emote", "steps gently back into the lamplight with a warm smile. \"You all made that fight look effortless.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "flickers into view behind a boulder and grins wide. \"Looking for me? You are facing the wrong direction!\"", "ROAR" },
    },
    refined = {
      { "say", "How quaint - swinging wildly at empty shadows while I inspect your coin purse." },
    },
    eccentric = {
      { "emote", "taps the air cheerfully from just out of reach. \"Over here! No, over THERE! Better check behind your ears!\"", "ROAR" },
    },
    zealous = {
      { "say", "Tremble in the dusk, villain - my shadow blade already knows your doom!", "ROAR" },
    },
    grizzled = {
      { "say", "Turn around slow, tough guy. You will not like what is waiting behind you.", "ROAR" },
    },
    humble = {
      { "emote", "steps swiftly out of dusk between an ally and the foe, blades ready. \"Eyes on me instead - leave my friends out of this.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I will scout ahead in stealth, disarm traps, and Sap any nasty patrols!" },
    },
    refined = {
      { "emote", "inclines the head quietly from the edge of the circle. \"Every wise company retains an unseen scout. Lead on, {pal}.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! If you think I wandered off, do not worry - I am probably standing right beside you!" },
    },
    zealous = {
      { "say", "I pledge my unseen daggers, Preparation, and fearless watch to this company, {pal}!" },
    },
    grizzled = {
      { "emote", "checks blinding powder and lockpicks with a quiet nod. \"I scout, I Sap, I Blind the strays. Let us move.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will quietly Sap trouble and keep Hemorrhage up for the team." },
    },
  },
  rest = {
    explorer = {
      { "emote", "crouches calmly in a shady nook, checking flash powder while sipping water. \"Quick breather, {pal} - mapping the next corridor!\"" },
      { "say", "Good spot to pause while I repack my smoke pouches and the casters drink, {pal}!" },
    },
    refined = {
      { "emote", "rests gracefully in hushed shadow, taking a calm sip without a sound. \"A brief quiet, {pal}. Discretion rewards patience.\"" },
      { "say", "Take a serene pause, {pal}. I shall keep silent watch over the doorway." },
    },
    eccentric = {
      { "emote", "sits cross-legged measuring tiny scoops of flash powder while nibbling bread. \"Break time! Hmm, two pinches of soot, one pinch of drama!\"" },
      { "say", "Pause a tick, {pal}! Let me wait for Preparation to settle while everyone drinks!" },
    },
    zealous = {
      { "say", "Gather stillness in the dusk, {pal}! Soon we strike unseen once more!" },
      { "emote", "kneels silent and alert in the dim corner, daggers poised. \"Vigilance even at rest.\"" },
    },
    grizzled = {
      { "emote", "leans against the shadow of a pillar, checking bandages and powder. \"Drink up, crew. I have eyes on the patrol.\"" },
      { "say", "Two minutes to eat, drink, and let cooldowns cool off, {pal}. Stay quiet." },
    },
    humble = {
      { "emote", "watches the hallway quietly from dusk while the group rests. \"Please take all the time you need, {pal} - I will warn you if anything stirs.\"" },
      { "say", "No rush at all, {pal}. Rest easy while I keep an eye on the corners." },
    },
  },
  grats = {
    explorer = {
      { "say", "Sneakily brilliant milestone, {pal}! Nobody even saw that win coming!", "CHEER" },
    },
    refined = {
      { "emote", "emerges briefly from shadow to offer a sleek, approving bow. \"Impeccably achieved, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "POOF! Popped right out of stealth just to cheer your awesome triumph, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A sharp victory that whispers legend across {land}, {pal}! Well won!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a quiet nod and a rare warm grin from the lamplight edge. \"Good work, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am smiling so wide over your wonderful news!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - stepped right on a squeaky pebble mid-stealth! Sneaking back soon, {pal}!" },
    },
    refined = {
      { "emote", "sighs quietly through thinning smoke powder. \"How dreadfully conspicuous. Give me a moment to vanish properly next time.\"" },
    },
    eccentric = {
      { "say", "Aha! Turns out a giant cleave still finds you inside a smoke puff! Back soon!" },
    },
    zealous = {
      { "say", "Even in the dust, my shadow watch endures! Finish the ambush, {pal}!" },
    },
    grizzled = {
      { "emote", "coughs smoke dust from the stone. \"Vanish broke on a bleed tick. Finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry I got spotted out ahead, {pal} - please stay safe first." },
    },
  },
})

return SL
