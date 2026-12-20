-- FantasyForce spec-flavored RP voice lines: Melee & Tank specs (WARRIOR, PALADIN, ROGUE).
-- Plain Lua 5.1 data, no game API calls. Preserves any existing ns.RpSpecLines.SPEC_LINES entries.
--
-- SL.SPEC_LINES[CLASS][spec][situation][voice] = { { "say" or "emote", text [, anim] }, ... }
--   WARRIOR: arms, fury, protection
--   PALADIN: holy, protection, retribution
--   ROGUE:   assassination, combat, subtlety
--   9 situations x 7 voices = 91 lines per spec (819 lines total).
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

return SL
