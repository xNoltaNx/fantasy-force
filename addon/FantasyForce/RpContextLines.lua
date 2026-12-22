-- FantasyForce RP lines, contextual pools: Target Player Level-Tier RP lines (rookie, veteran, hero), Custom
-- Vendor / Merchant NPC RP lines, and Target Player Title-Respect RP lines (warlord, soldier, craft, general)
-- across all 7 voices (honorable, boisterous, mystic, cunning, grim, jovial, spiritual). Plain Lua 5.1 data with
-- no game API calls; RpVoices.lua shapes them in the speaker's race words and accent, and RpLines.lua / RpChat.lua
-- select them from dedicated shuffle bags.
--
--   CL.LEVEL_LINES[tier][kind][voice]   = { { "say" or "emote", text, anim }, ... } (2 %t lines each = 420 lines)
--   CL.VENDOR_LINES[kind][voice]        = { { "say" or "emote", text, anim }, ... } (2 %t + 2 plain = 140 lines)
--   CL.TITLE_LINES[bucket][kind][voice] = { { "say" or "emote", text, anim }, ... } (2 titled lines each = 560 lines)

local _, ns = ...
local CL = (type(ns) == "table" and ns.RpContextLines) or {}
if type(ns) == "table" then ns.RpContextLines = CL end

CL.LEVEL_LINES = {}

-- ================================================================= ROOKIE ==
-- Higher-level adventurer speaking to a lower-level up-and-comer: warm mentoring, road advice, proud encouragement.
CL.LEVEL_LINES.rookie = {
  hello = {
    honorable = {
      { "emote", "inclines the head with a proud nod toward %t. \"Well met, young adventurer. Walk tall on the road ahead.\"", "WAVE" },
      { "say", "Greetings, %t. Every champion of {folk} began right where your boots stand today.", "SALUTE" },
    },
    boisterous = {
      { "emote", "claps %t heartily on the shoulder and grins. \"Ha! Look at this rising star! Ready to tear up {land}, {pal}?\"", "WAVE" },
      { "say", "Hail, %t! Keep swinging hard and soon enough the tavern bards will be shouting your name!", "CHEER" },
    },
    mystic = {
      { "emote", "tilts the head as faint sparks drift past %t. \"Well met, young traveler. Your thread in the tapestry has only begun to glow.\"", "WAVE" },
      { "say", "Greetings, %t. Even the oldest runes started as a single steady stroke." },
    },
    cunning = {
      { "emote", "gives %t a sharp, approving wink. \"Hey there, %t. Keep your coin purse tight and your eyes on the treeline.\"", "WAVE" },
      { "say", "Look alive, %t. Learn the angles early and you will outlast half the veterans in {home}.", "CHUCKLE" },
    },
    grim = {
      { "emote", "studies %t with a weathered nod. \"Still breathing on these roads, %t. Good start. Keep your guard up.\"", "NOD" },
      { "say", "Well met, %t. Learn fast out here; {land} does not forgive slow learners." },
    },
    jovial = {
      { "emote", "waves cheerfully to %t with a bright grin. \"Hey there, %t! Fresh boots on the road - how is the climb treating you?\"", "WAVE" },
      { "say", "Good to see you, %t! Shout if the road gets bumpy, {pal}; we all needed a hand on our way up!" },
    },
    spiritual = {
      { "emote", "raises an open palm in gentle blessing toward %t. \"Peace to you, %t. May {spirits} guide every mile of your climb.\"", "WAVE" },
      { "say", "Greetings, %t. Walk with patience and gratitude, and {spirits} will carry you far.", "BOW" },
    },
    explorer = {
      { "emote", "checks the trail map and greets %t warmly. \"Well met, %t! Fresh boots on {land} - enjoy every discovery ahead!\"", "WAVE" },
      { "say", "Greetings, %t! Every great expedition starts with those first bold miles.", "SALUTE" },
    },
    refined = {
      { "emote", "offers %t a gracious nod of encouragement. \"Good day, %t. Promising poise for a rising adventurer.\"", "NOD" },
      { "say", "Well met, %t. Cultivate good habits early and you will go remarkably far.", "BOW" },
    },
    eccentric = {
      { "emote", "waves enthusiastically at %t with sparkling eyes. \"Ooh, a rising adventurer! Hi %t - ready to discover wild new tricks?\"", "WAVE" },
      { "say", "Hey there, %t! Every veteran started with mismatched boots and big curiosity!", "CHEER" },
    },
    zealous = {
      { "emote", "salutes %t with fiery pride. \"Hail, %t! Rise strong for {folk} - great battles await your steel!\"", "SALUTE" },
      { "say", "Well met, %t! Train with fierce purpose and claim your place among champions!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives %t a brief, steady nod. \"Fresh recruit, %t. Watch patrols, learn fast, stay standing.\"", "NOD" },
      { "say", "Well met, %t. Keep your guard up and your flasks handy out here." },
    },
    humble = {
      { "emote", "smiles warmly and waves to %t. \"Hello, %t! So glad to see new faces on the trail - let me know if you ever need a hand!\"", "WAVE" },
      { "say", "Greetings, %t! Wishing you a gentle climb and wonderful adventures ahead.", "BOW" },
    },
  },
  bye = {
    honorable = {
      { "emote", "offers %t a crisp parting salute. \"Ride safe, %t. Keep your shield up and your word true.\"", "SALUTE" },
      { "say", "{Farewell}, %t. Make {home} proud out there on the frontier.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves a big farewell to %t. \"Go knock some skulls, %t! Come back with trophies and tall tales!\"", "WAVE" },
      { "say", "Off with you, %t! Next time we cross paths I expect you twice as fierce!", "WAVE" },
    },
    mystic = {
      { "emote", "traces a quiet ward in the air for %t. \"Go lightly, %t. Watch the omens along the crossroads.\"", "WAVE" },
      { "say", "{Farewell}, %t. The roads you walk now will shape the power you wield tomorrow." },
    },
    cunning = {
      { "emote", "taps two fingers to the brow toward %t. \"Stay sharp, %t. Check corners before you loot and never pull two camps at once.\"", "WAVE" },
      { "say", "See you down the trail, %t. Keep your repair bill low and your pockets heavy.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a curt parting nod. \"Keep moving, %t. Do not wander into red camps alone.\"", "NOD" },
      { "say", "{Farewell}, %t. Come back in one piece." },
    },
    jovial = {
      { "emote", "waves enthusiastically to %t. \"Safe travels, %t! Save a campfire seat for me when you hit the big leagues!\"", "WAVE" },
      { "say", "Catch you soon, %t! Enjoy every quest and grab all the shiny loot along the way!" },
    },
    spiritual = {
      { "emote", "bows softly toward %t. \"Walk gently, %t. May {spirits} shelter your camp until we meet again.\"", "BOW" },
      { "say", "{Farewell}, %t. Every step of the climb is sacred; trust the path ahead.", "WAVE" },
    },
    explorer = {
      { "emote", "points down the open road for %t. \"Happy trails, %t! Chart every corner and watch out for hidden caves!\"", "WAVE" },
      { "say", "{Farewell}, %t! Next time our paths cross, show me what rare finds you discovered!", "SALUTE" },
    },
    refined = {
      { "emote", "offers %t a graceful parting bow. \"Safe travels, %t. Keep your posture tall and your ledger tidy.\"", "BOW" },
      { "say", "{Farewell}, %t. Return to {home} with polished skills and fine stories.", "WAVE" },
    },
    eccentric = {
      { "emote", "waves both arms wildly after %t. \"Off into the wilds, %t! Poke shiny rocks carefully and come back taller!\"", "WAVE" },
      { "say", "Catch you down the trail, %t! Watch out for sneaky patrol critters!", "WAVE" },
    },
    zealous = {
      { "emote", "raises a bold salute to %t. \"March proud, %t! Prove your mettle out on {land}!\"", "SALUTE" },
      { "say", "{Farewell}, %t! Strike true and bring honor back to {home}!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives %t a curt parting nod. \"Stay alive, %t. Check behind you before pulling.\"", "NOD" },
      { "say", "{Farewell}, %t. Keep your potions close and your eyes open." },
    },
    humble = {
      { "emote", "waves warmly after %t. \"Safe travels on the road ahead, %t! Take good care of yourself out there!\"", "WAVE" },
      { "say", "{Farewell}, %t! Whisper anytime if a tricky quest ever needs backup.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows with genuine respect to %t. \"My thanks, %t. A noble heart matters more than seasoned steel.\"", "BOW" },
      { "say", "Well done and thank you, %t. You carry yourself like a true champion already.", "THANK" },
    },
    boisterous = {
      { "emote", "lets out a warm laugh and pats %t on the back. \"Now THAT is how you pitch in, %t! Thanks a heap!\"", "THANK" },
      { "say", "Ha! Look at %t pulling weight like a seasoned brawler! Much obliged, {pal}!", "CHEER" },
    },
    mystic = {
      { "emote", "nods thoughtfully to %t. \"My gratitude, %t. Even a young spark can steady an ancient flame.\"", "THANK" },
      { "say", "Thank you, %t. Wise hands are measured by timing, not by years." },
    },
    cunning = {
      { "emote", "flashes %t a quick, impressed smirk. \"Sharp move, %t. Thanks - you have better instincts than half the old guard.\"", "CHUCKLE" },
      { "say", "Much appreciated, %t. Keep playing it that smart and you will go far.", "THANK" },
    },
    grim = {
      { "emote", "gives %t a rare approving nod. \"Solid work, %t. You held your end. Thanks.\"", "NOD" },
      { "say", "Appreciate that, %t. You have grit; hold on to it.", "THANK" },
    },
    jovial = {
      { "emote", "beams warmly at %t. \"Thank you kindly, %t! You are a natural out here, {pal}!\"", "THANK" },
      { "say", "You are a lifesaver, %t! Keep that generous streak all the way to the top!" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart toward %t. \"Blessings on you, %t. Your kindness honors {spirits} and {folk}.\"", "BOW" },
      { "say", "Thank you, %t. A willing spirit shines brighter than the finest armor.", "THANK" },
    },
    explorer = {
      { "emote", "jots a proud note and grins at %t. \"Much obliged, %t! That was real trailblazer instinct right there!\"", "THANK" },
      { "say", "Thank you, %t! You already handle the road like a seasoned scout!", "SALUTE" },
    },
    refined = {
      { "emote", "inclines the head with warm approval toward %t. \"Most gracious, %t. Impeccable timing for a rising traveler.\"", "BOW" },
      { "say", "My sincere thanks, %t. Such courtesy and poise will carry you far.", "THANK" },
    },
    eccentric = {
      { "emote", "claps brightly in delight at %t. \"Ooh, slick assist, %t! You are learning the good tricks fast!\"", "APPLAUD" },
      { "say", "Big thanks, %t! That move belonged in a veteran playbook!", "CHEER" },
    },
    zealous = {
      { "emote", "salutes %t with fierce approval. \"Well done, %t! That brave hand honors {folk}!\"", "SALUTE" },
      { "say", "My thanks, %t! Stand with heart like that and no foe will break you!", "THANK" },
    },
    grizzled = {
      { "emote", "gives %t a crisp nod of respect. \"Good assist, %t. Kept your head. Thanks.\"", "NOD" },
      { "say", "Thanks, %t. Solid instincts - hold onto them.", "THANK" },
    },
    humble = {
      { "emote", "smiles gratefully and bows to %t. \"Thank you so much, %t! That was wonderfully kind and helpful of you!\"", "BOW" },
      { "say", "I really appreciate that, %t! You are going to be an amazing champion!", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "inclines the head warmly to %t. \"Think nothing of it, %t. Pass the favor down the road when your turn comes.\"", "NOD" },
      { "say", "You are welcome, %t. Helping the next wave rise is a veteran's duty.", "BOW" },
    },
    boisterous = {
      { "emote", "waves off %t with a hearty grin. \"Anytime, %t! Just remember my name when you are famous!\"", "LAUGH" },
      { "say", "No sweat, %t! Us big shots have to look out for the up-and-comers!" },
    },
    mystic = {
      { "emote", "offers %t a serene nod. \"No thanks needed, %t. Knowledge and aid are meant to flow onward.\"", "NOD" },
      { "say", "Gladly given, %t. One day another traveler will lean on your strength in turn." },
    },
    cunning = {
      { "emote", "winks at %t. \"Do not mention it, %t. Consider it an early investment in a future ally.\"", "CHUCKLE" },
      { "say", "Anytime, %t. Just pay it forward - or owe me a cold drink in {home} later." },
    },
    grim = {
      { "emote", "gives %t a brief nod. \"Forget it, %t. Stay alive out there; that is payment enough.\"", "NOD" },
      { "say", "No need for thanks, %t. Keep your head down and keep climbing." },
    },
    jovial = {
      { "emote", "grins brightly at %t. \"Happy to help, %t! Watching new heroes get rolling is half the fun!\"", "CHEER" },
      { "say", "Anytime at all, %t! You have got this road beat, {pal}!" },
    },
    spiritual = {
      { "emote", "bows gently toward %t. \"Be at peace, %t. What {spirits} gave to me, I gladly share with you.\"", "BOW" },
      { "say", "You are most welcome, %t. May the blessing carry you safely forward." },
    },
    explorer = {
      { "emote", "grins warmly and waves off %t. \"Anytime, %t! Good scouts always share tips with the next wave!\"", "NOD" },
      { "say", "You are welcome, %t! Pass the trail wisdom on when you reach the peaks!" },
    },
    refined = {
      { "emote", "offers %t a smooth nod. \"Think nothing of it, %t. Guiding promising talent is a pleasure.\"", "NOD" },
      { "say", "Quite welcome, %t. Merely proper hospitality for an ascending peer." },
    },
    eccentric = {
      { "emote", "waves cheerfully at %t. \"No problem at all, %t! Helping new adventurers power up is super fun!\"", "CHEER" },
      { "say", "Anytime, %t! Go out there and try something delightfully bold!" },
    },
    zealous = {
      { "emote", "salutes %t firmly. \"Gladly given, %t! Grow strong and carry the torch for {folk}!\"", "SALUTE" },
      { "say", "You are welcome, %t! One day you will stand at the vanguard beside us!" },
    },
    grizzled = {
      { "emote", "shrugs lightly and nods to %t. \"Don't mention it, %t. Stay upright and pay it forward.\"", "NOD" },
      { "say", "No thanks needed, %t. Just keep learning the ropes." },
    },
    humble = {
      { "emote", "smiles warmly at %t. \"Oh, you are so welcome, %t! Folks helped me plenty on my climb too.\"", "BOW" },
      { "say", "Always happy to help, %t! Wishing you smooth roads every step up!" },
    },
  },
  grats = {
    honorable = {
      { "emote", "salutes %t proudly. \"Well earned, %t! Every step brings you closer to true mastery.\"", "SALUTE" },
      { "say", "Congratulations, %t! Wear that milestone with pride and press onward!", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "lets out a thunderous cheer for %t. \"WOOHOO! Look at %t climbing the ranks! First round is on me!\"", "CHEER" },
      { "say", "Way to go, %t! Keep tearing up those milestones and you will pass me before long!", "APPLAUD" },
    },
    mystic = {
      { "emote", "applauds softly as sparks shimmer around %t. \"A bright turning in your path, %t. Well achieved.\"", "APPLAUD" },
      { "say", "Congratulations, %t. Your aura grows steadier with every trial you clear.", "CONGRATULATE" },
    },
    cunning = {
      { "emote", "claps twice with a sly grin at %t. \"Nice climb, %t. Keep stacking wins like that and the big bosses are in trouble.\"", "APPLAUD" },
      { "say", "Grats, %t! Smarter, faster, sharper - that is how you level up right.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a firm, approving nod. \"Stronger than yesterday, %t. Good. You will need every bit of it.\"", "NOD" },
      { "say", "Well earned, %t. Keep pushing; the hard fights are still ahead.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "cheers happily and beams at %t. \"Hooray for %t! That climb is looking awesome, {pal}!\"", "CHEER" },
      { "say", "Big grats, %t! Every ding is a reason to grin - keep on shining!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "raises both hands in joyful praise for %t. \"Praise {spirits} for your growth, %t! Well done!\"", "CHEER" },
      { "say", "Congratulations, %t. May every new lesson deepen your wisdom and grace.", "CONGRATULATE" },
    },
    explorer = {
      { "emote", "cheers and raises the compass for %t. \"New milestone unlocked, %t! Way to blaze up the trail!\"", "CHEER" },
      { "say", "Big grats, %t! Fresh horizons open up with every climb like that!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds crisply for %t. \"Splendid progress, %t. You are advancing with admirable polish.\"", "APPLAUD" },
      { "say", "Congratulations, %t. A most handsome milestone on your ascent.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "jumps up and claps fast for %t. \"DING-A-LING! Awesome milestone, %t - new spells and shinier hats ahead!\"", "CHEER" },
      { "say", "Woohoo, grats %t! Keep zooming up those levels!", "APPLAUD" },
    },
    zealous = {
      { "emote", "salutes proudly toward %t. \"Glorious progress, %t! You grow fiercer with every trial!\"", "SALUTE" },
      { "say", "Well earned, %t! Press onward until every boss knows your name!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "gives %t a solid nod of approval. \"Good milestone, %t. Earned every step. Keep moving.\"", "NOD" },
      { "say", "Grats, %t. You're getting tougher - good.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "claps warmly and beams at %t. \"Congratulations, %t! You worked so hard for that milestone - well done!\"", "APPLAUD" },
      { "say", "Hooray for you, %t! So happy to see your journey shining bright!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "rests a steady hand over the heart for %t. \"Fortune and courage to you, %t. May your blade and resolve stay true.\"", "SALUTE" },
      { "say", "Good luck out there, %t. Fight smart, trust your instincts, and win the day.", "NOD" },
    },
    boisterous = {
      { "emote", "pumps a fist toward %t. \"Give them a proper walloping, %t! Luck favors the bold!\"", "CHEER" },
      { "say", "Go get the good drops, %t! May every chest burst open with upgrades!", "FLEX" },
    },
    mystic = {
      { "emote", "murmurs a quick charm of fortune for %t. \"May the threads bend kindly around your steps, %t.\"", "NOD" },
      { "say", "Good fortune, %t. Keep your eyes open and the hidden paths will show themselves.", "NOD" },
    },
    cunning = {
      { "emote", "flips a lucky copper toward %t with a grin. \"Heads you win, tails they drop purple gear, %t. Good hunting.\"", "CHUCKLE" },
      { "say", "Best of luck, %t. Pull clean, loot fast, and leave no silver behind.", "NOD" },
    },
    grim = {
      { "emote", "nods once to %t. \"May your heals land and your blade hold, %t. Do not get cocky.\"", "NOD" },
      { "say", "Good luck, %t. Watch the patrols and keep an escape route clear.", "NOD" },
    },
    jovial = {
      { "emote", "wishes %t well with a big cheerful wave. \"Fingers crossed for you, %t! May the dice roll sky-high!\"", "CHEER" },
      { "say", "Best of luck on the climb, %t! Go snag a shiny new upgrade, {pal}!", "NOD" },
    },
    spiritual = {
      { "emote", "lifts a quiet prayer toward %t. \"May {spirits} watch over your road and bless your pack, %t.\"", "BOW" },
      { "say", "Go with the blessing of {spirits}, %t. Fortune walks beside a humble heart.", "NOD" },
    },
    explorer = {
      { "emote", "salutes brightly toward %t. \"Fair winds and rich trails, %t! May every chest hold an upgrade!\"", "SALUTE" },
      { "say", "Good luck out there, %t! Keep your eyes peeled for hidden treasures!", "NOD" },
    },
    refined = {
      { "emote", "offers %t a graceful nod of fortune. \"Best of fortune on the road, %t. May the dice treat you kindly.\"", "NOD" },
      { "say", "Wishing you smooth engagements and refined spoils, %t.", "NOD" },
    },
    eccentric = {
      { "emote", "wiggles lucky fingers toward %t. \"Sending turbocharged drop luck your way, %t! Go find something sparkly!\"", "CHEER" },
      { "say", "Good luck, %t! May your crits fly high and your bags stay bursting!", "NOD" },
    },
    zealous = {
      { "emote", "raises a bold fist for %t. \"Fortune and triumph to you, %t! Strike fierce and claim the day!\"", "CHEER" },
      { "say", "May victory crown your quest, %t! Fight with fire and fear nothing!", "NOD" },
    },
    grizzled = {
      { "emote", "nods once to %t. \"Good luck, %t. Pull one camp at a time and stay alive.\"", "NOD" },
      { "say", "Good hunting, %t. Watch your mana and keep an exit clear.", "NOD" },
    },
    humble = {
      { "emote", "waves warmly for luck toward %t. \"Wishing you the very best luck out there, %t! Stay safe and enjoy the road!\"", "WAVE" },
      { "say", "Good luck on your climb, %t! Hoping wonderful upgrades find your pack!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "gestures toward the campfire for %t. \"Catch your breath, %t. Wise warriors pace themselves on a long march.\"", "NOD" },
      { "say", "Take a moment to mend and eat, %t. There is no honor in marching on an empty pack." },
    },
    boisterous = {
      { "emote", "drops onto a log and waves %t over. \"Pull up a stump, %t! Even rising legends need a snack break!\"", "LAUGH" },
      { "say", "Take five, %t! Rest those boots now so you can sprint through the next camp!" },
    },
    mystic = {
      { "emote", "folds both hands calmly beside %t. \"Pause and breathe, %t. Power settles deepest in quiet moments.\"" },
      { "say", "Rest a spell, %t. Listen to the calm before the next storm gathers." },
    },
    cunning = {
      { "emote", "leans back against a pack and grins at %t. \"Smart move taking a breather, %t. Hungry adventurers make sloppy pulls.\"", "CHUCKLE" },
      { "say", "Top off and sharpen up, %t. A minute of rest saves ten minutes of corpse running." },
    },
    grim = {
      { "emote", "checks the horizon while nodding to %t. \"Eat, drink, bandage up, %t. I will keep watch.\"", "NOD" },
      { "say", "Take your breather now, %t. You will not get one once the ambush starts." },
    },
    jovial = {
      { "emote", "stretches and grins warmly at %t. \"Time for a cozy campfire pause, %t! Snack up and recharge!\"", "CHEER" },
      { "say", "Kick your feet up a minute, %t! Fresh roads feel twice as easy on a full stomach!" },
    },
    spiritual = {
      { "emote", "sits quietly and nods to %t. \"Rest in peace a moment, %t. {Spirits} renew those who pause to breathe.\"", "NOD" },
      { "say", "Take quiet shelter here, %t. Strength returns gently when we let it." },
    },
    explorer = {
      { "emote", "unrolls a camp map beside %t. \"Smart breather, %t! Rest those boots, snack up, and plot the next leg!\"", "NOD" },
      { "say", "Take a good campfire pause, %t! Long expeditions reward steady pacing." },
    },
    refined = {
      { "emote", "gestures toward a clean seat for %t. \"Do pause for refreshment, %t. Rushing in fatigued is dreadfully sloppy.\"", "NOD" },
      { "say", "Take a composed breather, %t; good preparation shows in every battle." },
    },
    eccentric = {
      { "emote", "perches happily beside %t. \"Snack and sparkle recharge time, %t! Refuel that brain before the next pull!\"", "CHEER" },
      { "say", "Rest up a minute, %t! Even zooming adventurers need campfire snacks!" },
    },
    zealous = {
      { "emote", "nods firmly toward the fire for %t. \"Mend and sharpen, %t! Then we rise refreshed to conquer the trail!\"", "NOD" },
      { "say", "Catch your breath, %t! True warriors rest briefly so they strike twice as hard!" },
    },
    grizzled = {
      { "emote", "scans the perimeter while nodding to %t. \"Eat, drink, top off, %t. I've got watch.\"", "NOD" },
      { "say", "Take five, %t. Never start a pull half-empty." },
    },
    humble = {
      { "emote", "smiles gently beside the campfire for %t. \"Take all the time you need to rest and eat, %t - no rush at all!\"", "NOD" },
      { "say", "Have a cozy breather, %t! Fresh bread and water make the climb feel light." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "extends a steadfast hand to %t. \"Welcome to our banner, %t. You will find staunch mentors at every table here.\"", "SALUTE" },
      { "say", "Welcome aboard, %t! Stand with {folk} and we will help forge you into a hero.", "CHEER" },
    },
    boisterous = {
      { "emote", "raises a mug high toward %t. \"A fresh ally! Welcome to the loud table, %t - we will have you raid-ready in no time!\"", "CHEER" },
      { "say", "Welcome in, %t! Ask anything, grab a seat, and let us get you geared and roaring!", "LAUGH" },
    },
    mystic = {
      { "emote", "inclines the head as warm candlelight flickers around %t. \"Welcome to our circle, %t. Your journey finds a true hearth here.\"", "BOW" },
      { "say", "Well come, %t. Many wise voices wait here to guide your rising star." },
    },
    cunning = {
      { "emote", "grins approvingly at %t. \"Smartest group to join, %t. Welcome in - ask before you overpay on the auction house.\"", "CHUCKLE" },
      { "say", "Welcome to the crew, %t. Stick close and we will teach you every shortcut worth knowing." },
    },
    grim = {
      { "emote", "gives %t a firm nod of acceptance. \"Welcome to the party, %t. Speak up when you need backup; we do not leave allies behind.\"", "NOD" },
      { "say", "You are one of ours now, %t. Train hard and we will have your back." },
    },
    jovial = {
      { "emote", "claps excitedly and waves %t in. \"Welcome to the family, %t! Yell whenever you want a dungeon run or a bag tip!\"", "CHEER" },
      { "say", "So glad to have you with us, %t! The climb is ten times more fun with friends!" },
    },
    spiritual = {
      { "emote", "bows with warm grace to %t. \"Welcome home, %t. May {spirits} bless your new chapter among friends.\"", "BOW" },
      { "say", "Welcome to our hearth, %t. You walk among kin who will gladly light your way." },
    },
    explorer = {
      { "emote", "waves a rolled map in greeting to %t. \"Welcome to the group, %t! Grab a pack - plenty of new trails to chart together!\"", "WAVE" },
      { "say", "Welcome aboard, %t! Shout anytime you want dungeon tips or a scout along!", "CHEER" },
    },
    refined = {
      { "emote", "offers %t a gracious welcoming bow. \"Welcome to our hall, %t. You will find fine mentors and high standards here.\"", "BOW" },
      { "say", "Delighted to welcome you, %t. Make yourself comfortably at home among us." },
    },
    eccentric = {
      { "emote", "cheers and tosses imaginary confetti for %t. \"NEW ADVENTURER IN THE PARTY! Welcome, %t - ask anything, we love helping!\"", "CHEER" },
      { "say", "Welcome in, %t! Ready for dungeon adventures, silly stories, and bag upgrades?", "APPLAUD" },
    },
    zealous = {
      { "emote", "salutes %t proudly. \"Welcome beneath our banner, %t! Together we will forge you into a fierce champion!\"", "SALUTE" },
      { "say", "Welcome to our ranks, %t! Call on us whenever a tough quest stands in your way!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives %t a sturdy welcome nod. \"Welcome in, %t. Ask when you need help - we watch out for our own.\"", "NOD" },
      { "say", "Good to have you, %t. Train steady and we'll back you up." },
    },
    humble = {
      { "emote", "waves warmly and smiles at %t. \"Welcome home, %t! We are so glad you joined us - never hesitate to ask for a hand!\"", "WAVE" },
      { "say", "Warmest welcome to you, %t! Hope you have the happiest climb with us!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "places a protective blessing upon %t. \"Carry this ward with you, %t. Let it keep the wilds at bay.\"", "SALUTE" },
      { "say", "Take this aid for the road ahead, %t. Fight cleanly and stand tall." },
    },
    boisterous = {
      { "emote", "slaps a roaring boost onto %t and laughs. \"There you go, %t! Go out there and feel ten feet tall!\"", "CHEER" },
      { "say", "Powered up and ready to smash, %t! Go show those boars who runs {land}!" },
    },
    mystic = {
      { "emote", "weaves a bright thread of magic around %t. \"A small gift of elder power, %t. Let it sharpen your steps.\"" },
      { "say", "Bear this enchantment lightly, %t; it will serve you well until your own power crests." },
    },
    cunning = {
      { "emote", "slips a helpful boost onto %t with a wink. \"Here is an edge for the road, %t. Never take a fair fight when you can tilt it.\"", "CHUCKLE" },
      { "say", "Take that little upgrade, %t. Makes those tough quests go down twice as smooth." },
    },
    grim = {
      { "emote", "sets a sturdy ward over %t with a nod. \"Take it, %t. Better to wear a blessing than a bandage.\"", "NOD" },
      { "say", "That will keep the bite off you out there, %t. Put it to good use." },
    },
    jovial = {
      { "emote", "sparkles a cheerful boost onto %t. \"Fresh magic for the climb, %t! Go breeze through those quests!\"", "WAVE" },
      { "say", "Here is a shiny little boost for you, %t! Have fun out there, {pal}!" },
    },
    spiritual = {
      { "emote", "calls a gentle blessing down onto %t. \"May {spirits} walk closely beside you, %t, and shield your steps.\"", "BOW" },
      { "say", "Receive this grace for your journey, %t. You do not walk {land} alone." },
    },
    explorer = {
      { "emote", "layers a crisp trail ward onto %t. \"Trail blessing for the climb, %t! Should keep the road smooth!\"", "SALUTE" },
      { "say", "Carry that fresh boost down the path, %t! Go explore safely!" },
    },
    refined = {
      { "emote", "bestows a polished enchantment upon %t. \"A little extra refinement for your travels, %t. Wear it well.\"", "BOW" },
      { "say", "Accept this crisp ward, %t; good preparation always elevates a journey." },
    },
    eccentric = {
      { "emote", "zaps a sparkly boost onto %t with a grin. \"SUPER-CHARGED FOR QUESTING! Go zip through those mobs, %t!\"", "CHEER" },
      { "say", "Fresh magic fizz for you, %t! Watch how fast those quests melt now!" },
    },
    zealous = {
      { "emote", "seals a fierce protective ward over %t. \"Bear this strength into battle, %t! Let no beast slow your climb!\"", "SALUTE" },
      { "say", "Rise fortified, %t! Strike bold across {land}!" },
    },
    grizzled = {
      { "emote", "drops a practical ward over %t with a nod. \"There, %t. Keeps the hits softer.\"", "NOD" },
      { "say", "Take that buff, %t. Makes the grind cleaner." },
    },
    humble = {
      { "emote", "places a warm blessing gently onto %t. \"Here is a little extra protection for your climb, %t - stay safe out there!\"", "WAVE" },
      { "say", "Hope this modest blessing makes your quests feel nice and easy, %t!" },
    },
  },
  water = {
    honorable = {
      { "emote", "hands fresh provisions to %t with a warm nod. \"Take these supplies, %t. A well-provisioned traveler endures twice as far.\"" },
      { "say", "Keep your canteen full on the trail, %t. Fresh water and bread for the climb." },
    },
    boisterous = {
      { "emote", "tosses a cold flask toward %t with a grin. \"Drink up, %t! Growing heroes need plenty of fuel!\"", "LAUGH" },
      { "say", "Free refills for the rising star! Pack those flasks deep, %t!" },
    },
    mystic = {
      { "emote", "offers shimmering conjured refreshment to %t. \"Drink of clear spring mana, %t; it steadies a growing mind.\"" },
      { "say", "Take these conjured stores, %t. Hunger dulls the keenest focus on the road." },
    },
    cunning = {
      { "emote", "slides free rations into %t's pack with a wink. \"Save your silver at the inn, %t. Smart adventurers never pay for water.\"", "CHUCKLE" },
      { "say", "Take these on the house, %t. Spend that copper on training and better gear instead." },
    },
    grim = {
      { "emote", "hands a cold canteen straight to %t. \"Drink up, %t. Running dry mid-pull gets people buried.\"", "NOD" },
      { "say", "Pack these rations, %t. You will thank me when the road runs long." },
    },
    jovial = {
      { "emote", "passes a frosty stack of refreshments to %t with a grin. \"Snack delivery for the road, %t! Stay cool and hydrated, {pal}!\"", "CHEER" },
      { "say", "Fresh off the frost, %t! Keep those pockets stuffed so the climb stays breezy!" },
    },
    spiritual = {
      { "emote", "offers clear water and bread to %t with bowed head. \"Share of this bounty, %t. May it nourish your spirit on the climb.\"", "BOW" },
      { "say", "Take this cool drink with gratitude, %t. {Spirits} provide for every traveler." },
    },
    explorer = {
      { "emote", "hands fresh trail canteens over to %t. \"Trail rations for the climb, %t! Never explore {land} on a dry flask!\"", "NOD" },
      { "say", "Pack these cool supplies, %t - keeps any expedition moving smoothly!" },
    },
    refined = {
      { "emote", "presents crisp conjured refreshments to %t. \"Proper provisions for a rising traveler, %t. Do stay well supplied.\"", "BOW" },
      { "say", "Accept these clean refreshments, %t; save your silver for finer gear." },
    },
    eccentric = {
      { "emote", "juggles frosty conjured snacks over to %t. \"FREE MAGIC FUEL! Stuff those pockets, %t, and zoom onward!\"", "CHEER" },
      { "say", "Ice-cold mana juice on the house, %t! No innkeeper silver needed!" },
    },
    zealous = {
      { "emote", "passes sturdy rations firmly to %t. \"Keep your stamina full, %t! A fed warrior never falters on the march!\"", "SALUTE" },
      { "say", "Take these stores, %t! Let neither thirst nor hunger slow your rise!" },
    },
    grizzled = {
      { "emote", "hands a cold flask to %t with a nod. \"Drink up, %t. Empty mana gets people killed.\"", "NOD" },
      { "say", "Keep these rations handy, %t. Saves coin and saves lives." },
    },
    humble = {
      { "emote", "offers warm bread and cool water gently to %t. \"Please take plenty for the road, %t - happy to keep your pack full!\"", "BOW" },
      { "say", "Here are some fresh supplies for your climb, %t! Ask anytime you run low!" },
    },
  },
}

-- ================================================================ VETERAN ==
-- Seasoned / max-level hero speaking to a max-level peer: raid-hardened mutual respect, summit camaraderie.
CL.LEVEL_LINES.veteran = {
  hello = {
    honorable = {
      { "emote", "offers %t a crisp veteran's salute. \"Well met, %t. Always an honor to stand beside battle-tested steel.\"", "SALUTE" },
      { "say", "Greetings, %t. Few survive the climb to the summit; fewer still hold it with grace.", "BOW" },
    },
    boisterous = {
      { "emote", "clashes forearms with %t and roars with laughter. \"HA! Look who survived another raid week - good to see you, %t!\"", "LAUGH" },
      { "say", "Hail, %t! Two titans walking into the same camp - somebody warn the bosses!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head in quiet recognition toward %t. \"Well met, %t. Our ley lines have crossed through fire and shadow alike.\"", "BOW" },
      { "say", "Greetings, %t. Only those who have stared down ancient horrors wear that calm." },
    },
    cunning = {
      { "emote", "tips a knowing nod to %t. \"Well met, %t. Nice to spot someone around here who actually knows the boss mechanics.\"", "CHUCKLE" },
      { "say", "Hello there, %t. Still collecting purple trophies and dodging repair bills, I see.", "WAVE" },
    },
    grim = {
      { "emote", "meets %t's gaze with a silent, heavy nod. \"Still standing, %t. After everything we buried, that says enough.\"", "NOD" },
      { "say", "Well met, %t. Good to have another scarred veteran in the line." },
    },
    jovial = {
      { "emote", "grins wide and waves over %t. \"Hey there, %t! Another seasoned legend in town - ready for trouble or tea?\"", "WAVE" },
      { "say", "Good to see a fellow summit-walker, %t! Nothing beats adventuring with folks who know the ropes!" },
    },
    spiritual = {
      { "emote", "bows deeply in shared reverence to %t. \"Peace to you, %t. {Spirits} know the weight we have both carried to this height.\"", "BOW" },
      { "say", "Greetings, %t. It steadies the heart to meet an equal forged by long trials.", "SALUTE" },
    },
    explorer = {
      { "emote", "salutes %t with a bright trail-worn grin. \"Well met, %t! Good running into a fellow summit scout!\"", "SALUTE" },
      { "say", "Greetings, %t! Few folks have mapped as many dangerous corners as we have.", "WAVE" },
    },
    refined = {
      { "emote", "inclines the head with peer-to-peer poise toward %t. \"Good day, %t. Refreshing to encounter a seasoned equal.\"", "BOW" },
      { "say", "Well met, %t. Experience lends an unmistakable elegance to one's bearing.", "SALUTE" },
    },
    eccentric = {
      { "emote", "waves eagerly at %t with a wide grin. \"Hey, fellow endgame survivor! Ready for another wild boss night, %t?\"", "WAVE" },
      { "say", "Hail, %t! Always fun comparing shiny trophies with a seasoned peer!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a fiery salute to %t. \"Hail, %t! Battle-forged champions stand tall together!\"", "SALUTE" },
      { "say", "Well met, %t! With seasoned steel like ours side by side, no citadel endures!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives %t a slow, knowing nod. \"Still kicking, %t. Good to see another veteran on deck.\"", "NOD" },
      { "say", "Well met, %t. Glad someone else here remembers the hard wipes." },
    },
    humble = {
      { "emote", "smiles warmly and salutes %t. \"Good to see you again, %t! Always reassuring sharing the road with a seasoned friend.\"", "WAVE" },
      { "say", "Greetings, %t! Hope the endgame trails have been treating you kindly.", "BOW" },
    },
  },
  bye = {
    honorable = {
      { "emote", "raises a fist to the chest in parting salute to %t. \"Until the next campaign, %t. Hold the line.\"", "SALUTE" },
      { "say", "{Farewell}, %t. May your blade stay keen until the war horns call us together again.", "WAVE" },
    },
    boisterous = {
      { "emote", "raises a parting mug toward %t. \"Catch you at the next boss kill, %t! Do not hog all the glory!\"", "WAVE" },
      { "say", "Later, %t! Save a dragon head or two for when we group up next!", "WAVE" },
    },
    mystic = {
      { "emote", "folds the hands in calm farewell toward %t. \"Walk in balance, %t. The great weaves will draw us back when needed.\"", "BOW" },
      { "say", "{Farewell}, %t. Few minds can keep pace at these heights; until our next crossing." },
    },
    cunning = {
      { "emote", "gives %t a crisp two-finger salute. \"See you around, %t. Do not let the auction sharks fleece you while I am gone.\"", "WAVE" },
      { "say", "Catch you later, %t. Keep your cooldowns fresh and your gold stack tall.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a curt nod and turns toward the gate. \"Stay upright, %t. See you at the next bloodbath.\"", "NOD" },
      { "say", "{Farewell}, %t. Keep your potions stocked." },
    },
    jovial = {
      { "emote", "waves cheerfully to %t. \"See you soon, %t! Next tavern round after raid night is on the loser of the loot roll!\"", "WAVE" },
      { "say", "Take care out there, %t! Always a blast trading stories with a fellow veteran!" },
    },
    spiritual = {
      { "emote", "bows serenely toward %t. \"Walk with {spirits}, %t. May peace guard your hearth between battles.\"", "BOW" },
      { "say", "{Farewell}, %t. Until {spirits} call our banners side by side once more.", "WAVE" },
    },
    explorer = {
      { "emote", "salutes %t and gestures toward the horizon. \"Safe expeditions, %t! Let us trade raid maps next time we meet!\"", "SALUTE" },
      { "say", "{Farewell}, %t! Save a spot on the next big expedition!", "WAVE" },
    },
    refined = {
      { "emote", "offers %t a crisp parting bow. \"Until the next grand campaign, %t. Do keep your standards spotless.\"", "BOW" },
      { "say", "{Farewell}, %t. Always a pleasure conversing with a true veteran.", "WAVE" },
    },
    eccentric = {
      { "emote", "waves happily after %t. \"See you next boss reset, %t! Don't drop any legendary luck without me!\"", "WAVE" },
      { "say", "Catch you later, %t! Go stir up some endgame fireworks!", "WAVE" },
    },
    zealous = {
      { "emote", "raises a bold farewell salute to %t. \"Until the next clash, %t! Hold your steel ready!\"", "SALUTE" },
      { "say", "{Farewell}, %t! May every raid hall tremble when we march again!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives %t a curt parting nod. \"Stay standing, %t. See you at the next raid gate.\"", "NOD" },
      { "say", "{Farewell}, %t. Keep your flasks topped and repair bills low." },
    },
    humble = {
      { "emote", "waves warmly to %t. \"Take good care out there, %t! Always a treat crossing paths with a fellow veteran!\"", "WAVE" },
      { "say", "{Farewell}, %t! Looking forward to our next run together.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "salutes %t with deep regard. \"My thanks, %t. That was the touch of a true master.\"", "SALUTE" },
      { "say", "Thank you, %t. It is a privilege to rely on hands as steady as yours.", "THANK" },
    },
    boisterous = {
      { "emote", "claps %t on the shoulder with a wide grin. \"Smooth as polished steel, %t! That is why veterans get it done!\"", "THANK" },
      { "say", "Much obliged, %t! Nothing beats having a heavyweight champ in your corner!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head gratefully to %t. \"My thanks, %t. Precision like yours needs no loud fanfare.\"", "BOW" },
      { "say", "Thank you, %t. Rare is the ally who reads the moment before a word is spoken.", "THANK" },
    },
    cunning = {
      { "emote", "raises a brow in genuine respect at %t. \"Clean play, %t. Thanks - I knew you had it handled.\"", "CHUCKLE" },
      { "say", "Appreciate that, %t. Working with a pro saves everyone a pile of grief.", "THANK" },
    },
    grim = {
      { "emote", "gives %t a solid, understated nod. \"Clean work, %t. You saved us a mess. Thanks.\"", "NOD" },
      { "say", "Much obliged, %t. Good to know someone here still knows their craft.", "THANK" },
    },
    jovial = {
      { "emote", "grins brightly and tips a bow to %t. \"Thank you kindly, %t! Veteran teamwork makes everything look easy!\"", "THANK" },
      { "say", "You are a gem, %t! Effortless as always, {pal}!" },
    },
    spiritual = {
      { "emote", "places both palms together in thanks toward %t. \"My gratitude, %t. Your mastery is a gift to all of {folk}.\"", "BOW" },
      { "say", "Thank you, %t. May {spirits} return your generosity tenfold.", "THANK" },
    },
    explorer = {
      { "emote", "salutes %t with bright admiration. \"Much obliged, %t! Veteran instinct like that saves whole runs!\"", "SALUTE" },
      { "say", "Thank you, %t! Always a joy running beside someone who reads the room so fast!", "THANK" },
    },
    refined = {
      { "emote", "bows crisply in gratitude to %t. \"Impeccable execution, %t. My sincere thanks for the poised assist.\"", "BOW" },
      { "say", "Thank you, %t. True mastery makes even a crisis appear effortless.", "THANK" },
    },
    eccentric = {
      { "emote", "applauds brightly for %t. \"WHOA, slick veteran save, %t! Thanks a bunch - textbook magic!\"", "APPLAUD" },
      { "say", "Big thanks, %t! Endgame pros really do make it look easy!", "CHEER" },
    },
    zealous = {
      { "emote", "salutes %t with fierce gratitude. \"Stalwart work, %t! That is how battle-tested champions hold the line!\"", "SALUTE" },
      { "say", "My thanks, %t! Your steadfast hand honors our whole warband!", "THANK" },
    },
    grizzled = {
      { "emote", "gives %t a solid nod of respect. \"Tight save, %t. Saved us a repair bill. Thanks.\"", "NOD" },
      { "say", "Thanks, %t. Good having a real veteran watching the flanks.", "THANK" },
    },
    humble = {
      { "emote", "bows gratefully to %t with a warm smile. \"Thank you so much, %t! Working with a seasoned friend makes every pull feel safe!\"", "BOW" },
      { "say", "I truly appreciate that, %t! Your steady hand is a gift to any group.", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "returns %t's gratitude with a firm nod. \"Between seasoned allies, %t, no debt needs counting.\"", "NOD" },
      { "say", "Think nothing of it, %t. I know you would do the same without blinking.", "SALUTE" },
    },
    boisterous = {
      { "emote", "waves it off with a hearty chuckle toward %t. \"Hah! Please, %t - we veterans look after our own!\"", "LAUGH" },
      { "say", "Anytime, %t! Just buy the next round when the dragon finally falls!" },
    },
    mystic = {
      { "emote", "inclines the head calmly to %t. \"No thanks required, %t. Equals share strength as easily as breath.\"", "NOD" },
      { "say", "Gladly done, %t. Our paths have balanced far heavier scales than this." },
    },
    cunning = {
      { "emote", "smirks knowingly at %t. \"All part of the veteran courtesy rate, %t. You can cover me on the next ugly pull.\"", "CHUCKLE" },
      { "say", "No trouble at all, %t. Call us even until the next raid night." },
    },
    grim = {
      { "emote", "gives %t a terse nod. \"Forget it, %t. Just return the favor when the ceiling drops.\"", "NOD" },
      { "say", "Nothing to thank, %t. Veterans keep each other breathing." },
    },
    jovial = {
      { "emote", "laughs warmly and waves to %t. \"Anytime, %t! What are fellow raid-hardened pals for?\"", "LAUGH" },
      { "say", "Always happy to help a legend, %t! Keep being awesome!" },
    },
    spiritual = {
      { "emote", "bows softly toward %t. \"Peace, %t. Serving a steadfast companion is its own reward.\"", "BOW" },
      { "say", "You are welcome, %t. Shared strength honors {spirits} and keeps our line unbroken." },
    },
    explorer = {
      { "emote", "grins and waves off %t. \"Anytime, %t! Seasoned trail partners always cover each other's flanks!\"", "NOD" },
      { "say", "You are welcome, %t! We veterans keep the expedition rolling!" },
    },
    refined = {
      { "emote", "inclines the head gracefully toward %t. \"Think nothing of it, %t. Mutual excellence requires no ledger.\"", "NOD" },
      { "say", "Quite welcome, %t. Merely standard courtesy between seasoned peers." },
    },
    eccentric = {
      { "emote", "laughs cheerfully and waves to %t. \"Anytime, %t! Us endgame tinkerers stick together!\"", "LAUGH" },
      { "say", "No problem at all, %t! You can catch me on the next wild boss mechanic!" },
    },
    zealous = {
      { "emote", "salutes %t firmly. \"No thanks needed, %t! Veterans stand shoulder to shoulder till the end!\"", "SALUTE" },
      { "say", "Gladly done, %t! May our steel never falter!" },
    },
    grizzled = {
      { "emote", "gives %t a brief nod. \"Forget it, %t. Just have my back on the next bad pull.\"", "NOD" },
      { "say", "Don't mention it, %t. Veterans keep each other breathing." },
    },
    humble = {
      { "emote", "smiles warmly at %t. \"Oh, think nothing of it, %t! You have looked out for us plenty of times too.\"", "BOW" },
      { "say", "Always my pleasure, %t! Teamwork is what carries us through the summit." },
    },
  },
  grats = {
    honorable = {
      { "emote", "salutes %t crisply. \"A triumph worthy of your name, %t! Even at the summit, you still reach higher.\"", "SALUTE" },
      { "say", "Well earned, %t! Few legends can claim a prize like that!", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "bellows a mighty cheer for %t. \"BOOM! Look at %t still racking up epic spoils! Raise the horns!\"", "CHEER" },
      { "say", "HUGE grats, %t! That belongs in a song sung loud in {home}!", "APPLAUD" },
    },
    mystic = {
      { "emote", "applauds with measured admiration for %t. \"Magnificent, %t. Rare power finds the hands forged to wield it.\"", "APPLAUD" },
      { "say", "Congratulations, %t. Even seasoned stars burn brighter when a true prize lands.", "CONGRATULATE" },
    },
    cunning = {
      { "emote", "whistles low and claps for %t. \"Now THAT is an endgame score, %t. Half of {home} is going to be green with envy.\"", "APPLAUD" },
      { "say", "Big grats, %t! Worth every wipe and every gold piece of repairs.", "CHUCKLE" },
    },
    grim = {
      { "emote", "nods slowly with genuine respect toward %t. \"Hard won and well deserved, %t. Put it to bloody good use.\"", "NOD" },
      { "say", "Grats, %t. You paid the iron price for that one.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "cheers and claps warmly for %t. \"YES! Huge grats, %t - could not have gone to a finer veteran!\"", "CHEER" },
      { "say", "Woohoo, %t! Wear it proudly and let us go test it on a raid boss!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "raises open hands in joyful blessing for %t. \"Blessed triumph, %t! {Spirits} smile upon a veteran's perseverance.\"", "CHEER" },
      { "say", "Congratulations, %t. May that hard-earned honor serve {folk} for seasons to come.", "CONGRATULATE" },
    },
    explorer = {
      { "emote", "cheers and salutes %t. \"What a peak find, %t! Even veterans rarely claim a prize like that!\"", "CHEER" },
      { "say", "Huge grats, %t! Worth every mile of the raid grind!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds with poised admiration for %t. \"Exquisite achievement, %t. Truly worthy of a veteran of your caliber.\"", "APPLAUD" },
      { "say", "Congratulations, %t. A rare triumph worn with effortless grace.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "cheers wildly and claps for %t. \"OH YES! Mega endgame score, %t! Let's go test it on a dragon!\"", "CHEER" },
      { "say", "Massive grats, %t! That trophy practically sparkles from across {home}!", "APPLAUD" },
    },
    zealous = {
      { "emote", "snaps a triumphant salute to %t. \"Glorious victory, %t! That trophy crowns a true champion's grit!\"", "SALUTE" },
      { "say", "Well earned, %t! Carry that triumph into our next raid!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "gives %t a firm, approving nod. \"Earned the hard way, %t. Put it to work.\"", "NOD" },
      { "say", "Grats, %t. Worth every wipe it took to get.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "beams and claps warmly for %t. \"Huge congratulations, %t! Nobody deserves a milestone like that more than you!\"", "APPLAUD" },
      { "say", "So thrilled for you, %t! Wear that hard-earned prize with joy!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "salutes %t solemnly. \"May fortune match your steel today, %t. Bring home the victory.\"", "SALUTE" },
      { "say", "Fair winds and high rolls to you, %t. Show those raid halls how veterans fight.", "NOD" },
    },
    boisterous = {
      { "emote", "pounds the chest and grins at %t. \"Go crack some endgame skulls, %t! May the loot table shower you in purple!\"", "CHEER" },
      { "say", "Good luck in there, %t! Roll a hundred and leave no boss standing!", "FLEX" },
    },
    mystic = {
      { "emote", "traces a sigil of fortune toward %t. \"May the dice of fate fall cleanly in your favor, %t.\"", "NOD" },
      { "say", "Good fortune, %t. Even veterans welcome a kindly omen before the gates open.", "NOD" },
    },
    cunning = {
      { "emote", "taps a lucky coin toward %t. \"May your drops be rare, your wipes zero, and your rolls ninety-nine, %t.\"", "CHUCKLE" },
      { "say", "Best of luck, %t. Grab the good loot before the other rollers wake up.", "NOD" },
    },
    grim = {
      { "emote", "gives %t a grave nod. \"May your flasks hold and the boss drop what you bled for, %t.\"", "NOD" },
      { "say", "Good luck, %t. Come back with spoils, not repair bills.", "NOD" },
    },
    jovial = {
      { "emote", "gives %t a cheerful thumbs-up wave. \"Sending maximum loot luck your way, %t! Go snag that dream drop!\"", "CHEER" },
      { "say", "Good luck out there, %t! May every boss tonight feel extra generous!", "NOD" },
    },
    spiritual = {
      { "emote", "bows in quiet blessing toward %t. \"May {spirits} steady your hand and crown your labor with joy, %t.\"", "BOW" },
      { "say", "Go with the favor of {spirits}, %t. Fortune rewards a steadfast soul.", "NOD" },
    },
    explorer = {
      { "emote", "salutes %t with a lucky grin. \"Fair rolls and rich boss chests, %t! Go claim that dream drop!\"", "SALUTE" },
      { "say", "Best of luck on the run, %t! May every lockout treat you right!", "NOD" },
    },
    refined = {
      { "emote", "offers %t a graceful nod of fortune. \"May your drops be rare and your pulls unblemished, %t.\"", "NOD" },
      { "say", "Wishing you pristine execution and enviable loot rolls, %t.", "NOD" },
    },
    eccentric = {
      { "emote", "waves lucky sparkles toward %t. \"Maximum purple-drop energy to you, %t! Roll a crisp hundred!\"", "CHEER" },
      { "say", "Good luck in there, %t! Tell the loot table I said be extra generous!", "NOD" },
    },
    zealous = {
      { "emote", "salutes %t fiercely. \"Fortune and thunder to you, %t! Crush every raid boss in your path!\"", "SALUTE" },
      { "say", "May glory and great spoils reward your steel today, %t!", "NOD" },
    },
    grizzled = {
      { "emote", "nods once to %t. \"May the boss drop your piece and the healers stay awake, %t.\"", "NOD" },
      { "say", "Good luck, %t. Bring back loot, not repairs.", "NOD" },
    },
    humble = {
      { "emote", "crosses fingers warmly for %t. \"Wishing you the luckiest raid rolls today, %t - hope your dream item drops!\"", "CHEER" },
      { "say", "Best of luck out there, %t! Cheering for a smooth, rewarding run!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "inclines the head toward %t. \"A brief halt before the next clash, %t. Even iron needs time at the forge.\"", "NOD" },
      { "say", "Catch your breath, %t. The strongest veterans know when to pause and reset." },
    },
    boisterous = {
      { "emote", "stretches both arms wide beside %t. \"Quick breather, %t! Refill the mugs and check the flasks before we charge!\"", "LAUGH" },
      { "say", "Pause the carnage a minute, %t - even legends have to stretch their legs!" },
    },
    mystic = {
      { "emote", "settles into a calm breath beside %t. \"Stillness between storms, %t. Let the ley lines settle.\"" },
      { "say", "Take a quiet minute, %t. Mastery is as much patience as thunder." },
    },
    cunning = {
      { "emote", "checks the pocket watch and smirks at %t. \"Tactical coffee break, %t. Let the cooldowns tick back while we rest.\"", "CHUCKLE" },
      { "say", "Good call pausing, %t. Never pull a boss while half the veterans are still sipping." },
    },
    grim = {
      { "emote", "leans on a weapon and nods to %t. \"Take two minutes, %t. Check bandages, check elixirs, then back to work.\"", "NOD" },
      { "say", "Breathe while you can, %t. The next pull will not wait politely." },
    },
    jovial = {
      { "emote", "kicks back with a relaxed grin at %t. \"Veteran snack break, %t! Raid food tastes better when nobody is swinging at us!\"", "CHEER" },
      { "say", "Grab a quick breather, %t! We earned five minutes off our feet!" },
    },
    spiritual = {
      { "emote", "closes the eyes for a quiet breath beside %t. \"Rest in peace a moment, %t. {Spirits} honor calm before duty.\"", "NOD" },
      { "say", "Pause and renew your spirit, %t. The summit asks much of us." },
    },
    explorer = {
      { "emote", "checks the camp ledger beside %t. \"Good breather before the next wing, %t! Top off flasks and review the route!\"", "NOD" },
      { "say", "Smart pause, %t! Even summit veterans pace their big pulls." },
    },
    refined = {
      { "emote", "sits with unhurried poise beside %t. \"A civilized pause between engagements, %t. Refresh your reagents at leisure.\"", "NOD" },
      { "say", "Take a composed moment, %t; rushing a raid pull is dreadfully amateur." },
    },
    eccentric = {
      { "emote", "stretches cheerfully next to %t. \"Endgame snack intermission, %t! Let the cooldowns tick while we munch!\"", "CHEER" },
      { "say", "Take five, %t! Raid stew tastes way better when no boss is roaring!" },
    },
    zealous = {
      { "emote", "nods firmly beside the fire to %t. \"Gather breath and check elixirs, %t! Then we strike the next hall hard!\"", "NOD" },
      { "say", "Brief halt, %t! Let every cooldown shine before the charge resumes!" },
    },
    grizzled = {
      { "emote", "checks bandages and nods to %t. \"Two-minute breather, %t. Check flasks, then back to work.\"", "NOD" },
      { "say", "Rest while we can, %t. Next wing hits harder." },
    },
    humble = {
      { "emote", "smiles comfortably beside %t. \"Nice little breather, %t - plenty of time to top off and check buffs before the pull!\"", "NOD" },
      { "say", "Glad to share a calm pause with you, %t! No rush till everyone is ready." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "salutes %t with proud formality. \"Welcome to our banner, %t. A veteran of your caliber strengthens every shield in our hall.\"", "SALUTE" },
      { "say", "Well met and welcome, %t! Our party grows prouder with your name beside ours.", "CHEER" },
    },
    boisterous = {
      { "emote", "raises a frothy mug toward %t. \"NOW we are talking! Welcome to the party, %t - the raid bosses just started sweating!\"", "CHEER" },
      { "say", "Welcome aboard, %t! Grab a war horn and pull up a chair with the heavy hitters!", "LAUGH" },
    },
    mystic = {
      { "emote", "bows warmly to %t. \"Welcome to our circle, %t. Wise hands and seasoned power are always cherished here.\"", "BOW" },
      { "say", "Well come, %t. Our banners shine brighter when experienced stars align." },
    },
    cunning = {
      { "emote", "grins broadly at %t. \"Welcome in, %t. Always nice grouping with someone who already knows not to stand in the fire.\"", "CHUCKLE" },
      { "say", "Glad to have another pro on the run, %t. Welcome to the crew!" },
    },
    grim = {
      { "emote", "offers %t a firm, battle-hardened nod. \"Welcome to the line, %t. We need veterans who do not flinch.\"", "NOD" },
      { "say", "Good to have seasoned steel in the ranks, %t. Welcome aboard." },
    },
    jovial = {
      { "emote", "claps happily and welcomes %t in. \"Welcome to the squad, %t! Can not wait to run dungeons and raids with you!\"", "CHEER" },
      { "say", "Hooray, another legend joins the hearth! Welcome home, %t!" },
    },
    spiritual = {
      { "emote", "bows with serene joy to %t. \"Welcome to our hearth, %t. May {spirits} bless the seasoned wisdom you bring us.\"", "BOW" },
      { "say", "Welcome among kin, %t. Your steady spirit is a gift to our whole hall." },
    },
    explorer = {
      { "emote", "salutes %t with a huge grin. \"Welcome to our expedition, %t! Always thrilled to run with another seasoned veteran!\"", "SALUTE" },
      { "say", "Welcome aboard, %t! Can not wait to chart new raid halls together!", "CHEER" },
    },
    refined = {
      { "emote", "offers %t a distinguished welcoming bow. \"Welcome to our hall, %t. A veteran of your caliber elevates the entire company.\"", "BOW" },
      { "say", "Splendid to welcome you, %t. Our lineup is noticeably finer already." },
    },
    eccentric = {
      { "emote", "claps eagerly welcoming %t. \"WOO! Another endgame powerhouse joined us! Welcome home, %t!\"", "APPLAUD" },
      { "say", "Welcome in, %t! Raid night just got twice as shiny and chaotic!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a proud salute to %t. \"Welcome beneath our banner, %t! Together our veteran steel will shake Azeroth!\"", "SALUTE" },
      { "say", "Welcome to the warband, %t! Ready your blade for glorious campaigns!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives %t a firm, approving nod. \"Welcome to the line, %t. Always room for another steady veteran.\"", "NOD" },
      { "say", "Glad to have you on the run, %t. Grab a spot at the front." },
    },
    humble = {
      { "emote", "waves warmly and smiles at %t. \"Welcome to our group, %t! We are so lucky to have a kind veteran like you join us!\"", "WAVE" },
      { "say", "Warmest welcome, %t! Make yourself right at home with the crew!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "bestows a crisp blessing upon %t. \"Iron sharpens iron, %t. Bear this ward into the fray.\"", "SALUTE" },
      { "say", "My aid to yours, %t. Together no bastion can hold against us." },
    },
    boisterous = {
      { "emote", "slaps a full-strength boost onto %t and laughs. \"Topped off for maximum mayhem, %t! Let us wreck this place!\"", "CHEER" },
      { "say", "Powered to the brim, %t! Go show them what endgame fury looks like!" },
    },
    mystic = {
      { "emote", "aligns a refined arcane ward around %t. \"A seasoned vessel holds refined magic well, %t. Wear it cleanly.\"" },
      { "say", "Take this refinement, %t; precision at the summit makes all the difference." },
    },
    cunning = {
      { "emote", "layers a crisp buff onto %t with a smirk. \"Every extra percent counts on boss night, %t. You are all set.\"", "CHUCKLE" },
      { "say", "Freshly tuned and ready to parse, %t. Go make the meters weep." },
    },
    grim = {
      { "emote", "places a grim, steady ward over %t. \"There, %t. One less excuse for the boss to drop us.\"", "NOD" },
      { "say", "Warded and ready, %t. Do not waste it." },
    },
    jovial = {
      { "emote", "sparkles a gleaming boost onto %t. \"Top-shelf magic for a top-shelf legend, %t! Looking sharp!\"", "CHEER" },
      { "say", "All buffed up and glowing, %t! Ready to roll, {pal}!" },
    },
    spiritual = {
      { "emote", "invokes a steady blessing over %t. \"May {spirits} fortify your seasoned strength, %t.\"", "BOW" },
      { "say", "Receive this blessing, %t; even the mightiest oak welcomes the rain." },
    },
    explorer = {
      { "emote", "places a crisp full-rank ward onto %t. \"Topped up for the next boss, %t! Let us roll!\"", "SALUTE" },
      { "say", "Fresh veteran ward on you, %t - ready for whatever waits around the bend!" },
    },
    refined = {
      { "emote", "layers a polished enchantment smoothly onto %t. \"Finest finish for a seasoned peer, %t. Do put it to elegant use.\"", "BOW" },
      { "say", "Your ward is refreshed, %t; precision at the summit matters." },
    },
    eccentric = {
      { "emote", "zaps a crackling raid boost onto %t. \"MAXIMUM SPARKLE MODE! All topped off for boss night, %t!\"", "CHEER" },
      { "say", "Freshly supercharged, %t! Go make those raid meters sing!" },
    },
    zealous = {
      { "emote", "seals a resolute battle ward over %t. \"Fortified for glory, %t! Go shatter the enemy line!\"", "SALUTE" },
      { "say", "Bear this fierce blessing, %t! Let no raid terror stand against us!" },
    },
    grizzled = {
      { "emote", "drops a sturdy ward onto %t with a nod. \"Buff is up, %t. One less reason to wipe.\"", "NOD" },
      { "say", "Topped off, %t. Put it to work." },
    },
    humble = {
      { "emote", "sets a warm blessing gently onto %t. \"All refreshed and ready for you, %t - let us have a smooth pull!\"", "WAVE" },
      { "say", "Here is a fresh ward for the fight ahead, %t! Glad to keep you covered." },
    },
  },
  water = {
    honorable = {
      { "emote", "passes crisp raid provisions to %t. \"Fresh supplies for a seasoned campaigner, %t. Keep your reserves full.\"" },
      { "say", "Top-shelf refreshment for the long haul, %t. Stay sharp out there." },
    },
    boisterous = {
      { "emote", "slides a frosty stack of flasks to %t. \"Only the coldest vintage for a fellow champ, %t! Drink up!\"", "LAUGH" },
      { "say", "Endgame hydration coming through, %t! Keep that bar full for the next boss!" },
    },
    mystic = {
      { "emote", "hands crystal-clear conjured stores to %t. \"Pure distilled resonance, %t - worthy of a seasoned focus.\"" },
      { "say", "Take these finest conjurations, %t; long campaigns demand clear reserves." },
    },
    cunning = {
      { "emote", "slips a neat stack of conjured goods to %t. \"Free raid consumables, %t - saves your gold for the real enchants.\"", "CHUCKLE" },
      { "say", "Fresh off the conjurer's tab, %t. Keep your coin purse heavy." },
    },
    grim = {
      { "emote", "hands cold rations straight to %t. \"Drink between pulls, %t. You know how ugly long fights get.\"", "NOD" },
      { "say", "Provisions for the grind, %t. Keep them handy." },
    },
    jovial = {
      { "emote", "hands over a frosty bundle with a cheerful grin to %t. \"VIP refreshment service for %t! Chilled to perfection!\"", "CHEER" },
      { "say", "Fresh raid snacks and ice-cold water, %t! On the house for a legend!" },
    },
    spiritual = {
      { "emote", "shares clear water and warm bread with %t. \"Partake in peace, %t. May {spirits} restore your strength.\"", "BOW" },
      { "say", "Take this cool draught, %t; even seasoned travelers drink deep at the well." },
    },
    explorer = {
      { "emote", "passes top-tier raid provisions to %t. \"Expedition-grade supplies for a veteran, %t! Keep those reserves brimming!\"", "NOD" },
      { "say", "Fresh cold stacks for the boss gauntlet, %t! Stay hydrated!" },
    },
    refined = {
      { "emote", "presents crystal-clear vintage refreshments to %t. \"Only the finest conjured vintage for a seasoned equal, %t.\"", "BOW" },
      { "say", "Accept these pristine provisions, %t; endurance demands proper care." },
    },
    eccentric = {
      { "emote", "slides frosty stacks with a grin to %t. \"TOP-SHELF BOSS-FIGHT JUICE! Chilled to sparkly perfection, %t!\"", "CHEER" },
      { "say", "VIP endgame hydration delivery for %t! Drink up between pulls!" },
    },
    zealous = {
      { "emote", "hands sturdy raid rations firmly to %t. \"Fuel for our finest campaigner, %t! Keep your strength unyielding!\"", "SALUTE" },
      { "say", "Take these fresh stores, %t! Long sieges belong to the well-prepared!" },
    },
    grizzled = {
      { "emote", "passes cold flasks to %t with a nod. \"Drink between bosses, %t. Saves gold and saves wipes.\"", "NOD" },
      { "say", "Top-rank rations, %t. Keep them handy." },
    },
    humble = {
      { "emote", "offers crisp water and warm bread kindly to %t. \"Fresh supplies for a fellow veteran, %t - happy to keep your bags stocked!\"", "BOW" },
      { "say", "Please take all the cold water you need for tonight's run, %t!" },
    },
  },
}

-- =================================================================== HERO ==
-- Lower-level adventurer speaking UP to a much higher-level / max-level hero: awed respect, rookie-to-legend admiration.
CL.LEVEL_LINES.hero = {
  hello = {
    honorable = {
      { "emote", "snaps to attention and offers %t a respectful salute. \"Hail, %t! It is an honor to cross paths with a true hero of {folk}.\"", "SALUTE" },
      { "say", "Greetings, %t. Seeing a champion like you inspires every mile of my climb.", "BOW" },
    },
    boisterous = {
      { "emote", "gawks at %t's gleaming gear and grins ear to ear. \"WHOA! Look at that armor, %t! One day I am hitting as hard as you!\"", "CHEER" },
      { "say", "Hail, mighty %t! Save a couple of dragons for me by the time I catch up!", "WAVE" },
    },
    mystic = {
      { "emote", "inclines the head slowly before %t. \"Well met, %t. Even from afar, the air hums with the battles you have survived.\"", "BOW" },
      { "say", "Greetings, %t. Walking near such seasoned power teaches more than a dozen scrolls." },
    },
    cunning = {
      { "emote", "eyes %t's trophies with an appreciative whistle. \"Hey there, %t. Got any secrets for getting gear like that without dying twice?\"", "CHUCKLE" },
      { "say", "Greetings, big shot %t! Always smart to stay on the good side of a legend.", "WAVE" },
    },
    grim = {
      { "emote", "gives %t a slow, respectful nod. \"Still standing at the top, %t. Hope I earn scars like yours before I am done.\"", "NOD" },
      { "say", "Well met, %t. Good to see what surviving {land} actually looks like." },
    },
    jovial = {
      { "emote", "waves eagerly at %t with star-struck cheer. \"Whoa, hi %t! A real live legend right here on the road!\"", "WAVE" },
      { "say", "Greetings, %t! I am still climbing the ladder, {pal}, so watch out - I am chasing your footsteps!" },
    },
    spiritual = {
      { "emote", "bows deeply with reverent grace before %t. \"Blessings upon you, %t. {Spirits} surely walk close to one so seasoned.\"", "BOW" },
      { "say", "Peace to you, %t. It humbles the heart to stand beside an elder champion of {folk}.", "WAVE" },
    },
    explorer = {
      { "emote", "looks up in wonder at %t's battle-worn gear. \"Whoa, well met %t! Got any trail tips for someone still climbing?\"", "SALUTE" },
      { "say", "Greetings, %t! Crossing paths with a true legend makes the road twice as exciting!", "WAVE" },
    },
    refined = {
      { "emote", "offers %t a deeply polished bow. \"An honor, %t. One learns much merely observing a champion of your stature.\"", "BOW" },
      { "say", "Good day, %t. I aspire to carry myself with half your poise once I reach the summit.", "SALUTE" },
    },
    eccentric = {
      { "emote", "gawks happily at %t's glowing armor. \"WHOA! A real max-level hero! Hi %t - do raid bosses drop snacks too?\"", "WAVE" },
      { "say", "Hail, %t! My boots are still dusty from leveling, so seeing your gear is amazing!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a fervent salute to %t. \"Hail, mighty %t! Your deeds blaze like a beacon for every rising warrior!\"", "SALUTE" },
      { "say", "Greetings, %t! I train every day to stand beside champions of your fire!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives %t a slow, respectful nod. \"Still standing at the peak, %t. Respect.\"", "NOD" },
      { "say", "Well met, %t. Good seeing what surviving all the way up looks like." },
    },
    humble = {
      { "emote", "bows warmly with shy admiration toward %t. \"Hello, %t! What a treat to meet a real hero of {folk} along my climb!\"", "BOW" },
      { "say", "Greetings, %t! Wishing you peaceful roads - I hope to reach your heights someday.", "WAVE" },
    },
  },
  bye = {
    honorable = {
      { "emote", "offers %t a crisp parting bow. \"Safe roads, %t. I will train hard to stand beside you one day.\"", "BOW" },
      { "say", "{Farewell}, %t! May your legend grow brighter with every campaign.", "SALUTE" },
    },
    boisterous = {
      { "emote", "waves furiously after %t. \"Catch you later, %t! Next time we meet, I am bringing twice the muscle!\"", "WAVE" },
      { "say", "Go crush a raid boss for me, %t! I will be up there soon enough!", "WAVE" },
    },
    mystic = {
      { "emote", "bows softly as %t departs. \"Walk well, %t. May our threads meet again when my own craft is whole.\"", "BOW" },
      { "say", "{Farewell}, %t. I will remember the poise you carried today.", "WAVE" },
    },
    cunning = {
      { "emote", "tips a playful salute to %t. \"See you at the top, %t. Keep a warm seat open in the high-end taverns!\"", "WAVE" },
      { "say", "Later, %t! Try not to leave too much dust for us climbers to eat.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a sharp parting nod. \"Walk tough, %t. Maybe I will share a front line with you someday.\"", "NOD" },
      { "say", "{Farewell}, %t. Stay undefeated." },
    },
    jovial = {
      { "emote", "waves goodbye to %t with a big grin. \"Bye, %t! Save me an autograph when I hit max level!\"", "WAVE" },
      { "say", "Safe travels, %t! Crossing paths with a real hero just made my whole day!" },
    },
    spiritual = {
      { "emote", "presses both hands together in parting blessing for %t. \"May {spirits} guard your mighty steps, %t.\"", "BOW" },
      { "say", "{Farewell}, %t. Your example lights the road for every traveler behind you.", "WAVE" },
    },
    explorer = {
      { "emote", "waves eagerly after %t. \"Safe expeditions, %t! I am charting my way right up behind your footsteps!\"", "WAVE" },
      { "say", "{Farewell}, %t! Save a legendary tale for when I finally reach the summit!", "SALUTE" },
    },
    refined = {
      { "emote", "renders %t a graceful parting bow. \"Safe travels, %t. May we meet again once my own craft reaches its peak.\"", "BOW" },
      { "say", "{Farewell}, %t. Crossing paths with a true hero is a rare privilege.", "WAVE" },
    },
    eccentric = {
      { "emote", "waves both hands sky-high after %t. \"Bye, mighty %t! Leave a couple raid dragons un-bonked for me!\"", "WAVE" },
      { "say", "Catch you at max level, %t! Watch out, I am climbing fast!", "WAVE" },
    },
    zealous = {
      { "emote", "salutes %t with blazing resolve. \"Ride victorious, %t! I will train relentlessly until I march beside you!\"", "SALUTE" },
      { "say", "{Farewell}, %t! Carry glory into every hall until we stand as equals!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives %t a sharp, respectful nod. \"Walk strong, %t. Hope to share a front line someday.\"", "NOD" },
      { "say", "{Farewell}, %t. Keep winning out there." },
    },
    humble = {
      { "emote", "waves kindly after %t. \"Safe journeys ahead, %t! Thank you for inspiring us climbers along the trail!\"", "WAVE" },
      { "say", "{Farewell}, %t! May every road ahead be kind to you.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows low with heartfelt gratitude to %t. \"My deepest thanks, %t. True heroes lift those still climbing.\"", "BOW" },
      { "say", "Thank you, %t! I will remember your generosity long after I reach the summit.", "THANK" },
    },
    boisterous = {
      { "emote", "whoops loudly and salutes %t. \"NOW THAT is how a legend lends a hand! Thanks a million, %t!\"", "CHEER" },
      { "say", "You are the absolute best, %t! Telling the whole tavern about this one!", "THANK" },
    },
    mystic = {
      { "emote", "bows quietly in gratitude to %t. \"Thank you, %t. A single gesture from a master reshapes a long road.\"", "BOW" },
      { "say", "My sincere thanks, %t. Your aid shines like a lantern across dark paths.", "THANK" },
    },
    cunning = {
      { "emote", "grins wide and tips a bow to %t. \"Much obliged, %t! Having a heavyweight champion in my corner beats luck any day.\"", "CHUCKLE" },
      { "say", "Big thanks, %t! You just saved me half a level of headaches.", "THANK" },
    },
    grim = {
      { "emote", "gives %t a grave, appreciative nod. \"You did not have to stop for a climber, %t. Respect. Thank you.\"", "NOD" },
      { "say", "Appreciate the assist, %t. Won't forget who lent a hand on the way up.", "THANK" },
    },
    jovial = {
      { "emote", "beams gratefully at %t. \"Thank you so much, %t! Getting help from a hero like you feels like winning the lottery!\"", "THANK" },
      { "say", "You rock, %t! When I grow up to max level I am paying this right back!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows warmly with hands at the heart toward %t. \"May {spirits} bless you richly, %t, for your kindness to a traveler.\"", "BOW" },
      { "say", "Deepest thanks, %t. Mercy from the mighty is the sweetest grace of {spirits}.", "THANK" },
    },
    explorer = {
      { "emote", "salutes %t with wide-eyed gratitude. \"Whoa, thank you %t! Getting a hand from a summit legend makes my whole trip!\"", "SALUTE" },
      { "say", "Huge thanks, %t! I am writing that rescue straight into my trail journal!", "THANK" },
    },
    refined = {
      { "emote", "bows deeply in sincere gratitude to %t. \"Most gracious, %t. True nobility shines when the mighty aid a climber.\"", "BOW" },
      { "say", "My heartfelt thanks, %t. I shall remember your generosity when I reach the summit.", "THANK" },
    },
    eccentric = {
      { "emote", "bounces with delight saluting %t. \"HERO RESCUE! Thank you a gazillion, %t - that was awesome!\"", "CHEER" },
      { "say", "Big thanks, %t! Telling every innkeeper in {land} a real legend helped me!", "THANK" },
    },
    zealous = {
      { "emote", "salutes %t fiercely. \"My deepest thanks, %t! You show us climbers what true heroism looks like!\"", "SALUTE" },
      { "say", "Thank you, %t! I swear to repay such noble aid once my blade reaches full strength!", "THANK" },
    },
    grizzled = {
      { "emote", "gives %t a firm, grateful nod. \"Didn't have to stop for a lower level, %t. Respect. Thanks.\"", "NOD" },
      { "say", "Much obliged, %t. I'll remember that favor at max level.", "THANK" },
    },
    humble = {
      { "emote", "bows warmly with heartfelt gratitude to %t. \"Thank you so very much, %t! It means the world when a hero pauses to help!\"", "BOW" },
      { "say", "I am truly grateful, %t! I promise to pass your kindness on to new travelers too!", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "inclines the head modestly to %t. \"It was my honor to assist a hero like you, %t.\"", "BOW" },
      { "say", "Glad to be of service, %t! Even humble hands can steady a champion's banner.", "SALUTE" },
    },
    boisterous = {
      { "emote", "puffs out the chest proudly beside %t. \"Hah! Anytime, %t! Did you see me helping out a real legend?!\"", "FLEX" },
      { "say", "No problem at all, %t! Put that in my future biography!" },
    },
    mystic = {
      { "emote", "bows serenely to %t. \"Gladly offered, %t. Even small streams feed the mighty river.\"", "BOW" },
      { "say", "You are most welcome, %t. Every hand has its place in the pattern." },
    },
    cunning = {
      { "emote", "winks playfully at %t. \"Anytime, %t. Does this mean I get a veteran favor later when I hit endgame?\"", "CHUCKLE" },
      { "say", "Happy to help, %t - even legends need backup now and then." },
    },
    grim = {
      { "emote", "gives %t a crisp nod. \"Anytime, %t. Might be lower level, still know how to pull my weight.\"", "NOD" },
      { "say", "No trouble, %t. Happy to hold a corner for a veteran." },
    },
    jovial = {
      { "emote", "grins proudly at %t. \"Aww, shucks, %t - anytime! Helping a hero just earned me bragging rights all week!\"", "CHEER" },
      { "say", "You are super welcome, %t! Always happy to pitch in for a legend!" },
    },
    spiritual = {
      { "emote", "bows gently toward %t. \"It is a joy to serve you, %t. {Spirits} honor every small offering.\"", "BOW" },
      { "say", "You are welcome, %t. Even the quietest candle shares its light gladly." },
    },
    explorer = {
      { "emote", "grins proudly saluting %t. \"Anytime, %t! Thrilled a climber could pitch in for a legend!\"", "SALUTE" },
      { "say", "You are welcome, %t! Going straight in my journal: assisted a real hero!" },
    },
    refined = {
      { "emote", "bows modestly toward %t. \"My pleasure, %t. Even modest hands are honored to assist a champion.\"", "BOW" },
      { "say", "Quite welcome, %t. Glad my small effort proved useful to you." },
    },
    eccentric = {
      { "emote", "beams proudly beside %t. \"YAY! I actually helped a max-level legend! Anytime at all, %t!\"", "CHEER" },
      { "say", "You bet, %t! Even rookie sparks can help a giant bonfire!" },
    },
    zealous = {
      { "emote", "salutes %t eagerly. \"It was my honor to aid you, %t! Even a rising blade stands ready!\"", "SALUTE" },
      { "say", "Gladly done, %t! Proud to serve beside a champion of {folk}!" },
    },
    grizzled = {
      { "emote", "gives %t a crisp nod. \"Anytime, %t. Lower level doesn't mean useless.\"", "NOD" },
      { "say", "No trouble, %t. Happy to pull my weight." },
    },
    humble = {
      { "emote", "smiles shyly and bows to %t. \"Oh, you are so welcome, %t! Just happy a small hand could help a hero like you!\"", "BOW" },
      { "say", "Always glad to pitch in however I can, %t!" },
    },
  },
  grats = {
    honorable = {
      { "emote", "salutes %t in sheer awe. \"Glorious triumph, %t! Stories of that deed will echo through {home}!\"", "SALUTE" },
      { "say", "Congratulations, %t! You set the standard we all strive to reach!", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "cheers at the top of the lungs for %t. \"WHOA! BIG GRATS, %t! That is peak legend stuff right there!\"", "CHEER" },
      { "say", "Unbelievable, %t! Leave some epic glory for the rest of us climbing up!", "APPLAUD" },
    },
    mystic = {
      { "emote", "applauds softly in wonder at %t. \"A radiant feat, %t. Truly the mark of a seasoned master.\"", "APPLAUD" },
      { "say", "Congratulations, %t. Even distant stars bow to such accomplishment.", "CONGRATULATE" },
    },
    cunning = {
      { "emote", "whistles in admiration and claps for %t. \"Look at that trophy, %t! Save a guide on how you pulled that off!\"", "APPLAUD" },
      { "say", "Huge grats, %t! Now that is what endgame living looks like!", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a slow, awed nod. \"Serious milestone, %t. Respect.\"", "NOD" },
      { "say", "Well earned, %t. Gives the rest of us something worth climbing toward.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "jumps up and cheers wildly for %t. \"WOOHOO! Way to go, %t! Our resident legend strikes again!\"", "CHEER" },
      { "say", "Massive grats, %t! Can I touch it for good luck?!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "raises both hands in joyful tribute to %t. \"Praise {spirits} for your mighty victory, %t!\"", "CHEER" },
      { "say", "Congratulations, %t! May your triumph bring light and pride to all of {folk}.", "CONGRATULATE" },
    },
    explorer = {
      { "emote", "cheers in amazement for %t. \"Whoa, huge milestone, %t! That is true summit-legend territory!\"", "CHEER" },
      { "say", "Big grats, %t! Gives us climbers a peak to dream about!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds with genuine awe for %t. \"A truly magnificent accomplishment, %t. You set a splendid example.\"", "APPLAUD" },
      { "say", "Congratulations, %t! Such mastery inspires everyone following behind you.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "jumps sky-high cheering for %t. \"WOAH! MEGA LEGEND MILESTONE! Grats, %t - is it as shiny as it looks?!\"", "CHEER" },
      { "say", "Huge grats, %t! Save a blueprint on how you pulled that off!", "APPLAUD" },
    },
    zealous = {
      { "emote", "salutes %t with fierce pride. \"A glorious feat, %t! Every climber looks up to triumph like yours!\"", "SALUTE" },
      { "say", "Congratulations, %t! Your legend lifts the hearts of all {folk}!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "gives %t a slow, admiring nod. \"Serious win, %t. Gives us climbers a target to chase.\"", "NOD" },
      { "say", "Well earned, %t. Respect.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "claps warmly with shining eyes for %t. \"Congratulations, %t! Seeing a hero achieve something so grand is inspiring!\"", "APPLAUD" },
      { "say", "Big joyful grats to you, %t! So happy to cheer you on from the trail!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "salutes %t earnestly. \"May victory crown your banner today, %t! Fight gloriously!\"", "SALUTE" },
      { "say", "Good fortune to you, %t. May the toughest bosses fall before your stride.", "NOD" },
    },
    boisterous = {
      { "emote", "pumps both fists cheering on %t. \"Go smash those endgame monsters, %t! Show them who rules Azeroth!\"", "CHEER" },
      { "say", "Good luck out there, %t! Bring back a trophy bigger than my whole pack!", "ROAR" },
    },
    mystic = {
      { "emote", "sends a bright spark of fortune toward %t. \"May ancient luck bend around your blade today, %t.\"", "NOD" },
      { "say", "May the omens shine warmly on your quest, %t. Even heroes deserve fair winds.", "NOD" },
    },
    cunning = {
      { "emote", "flips a lucky coin for %t with a grin. \"May every boss drop its rarest shiny for you today, %t!\"", "CHUCKLE" },
      { "say", "Best of luck, %t! Roll high and dodge the big repair bills!", "NOD" },
    },
    grim = {
      { "emote", "gives %t a respectful nod. \"Good hunting out there, %t. Give those raid beasts hell.\"", "NOD" },
      { "say", "May your strikes land clean and true, %t. Come back loaded with spoils.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerily and crosses fingers for %t. \"Sending all my rookie luck your way, %t! Go get the epic loot!\"", "CHEER" },
      { "say", "Best of luck, %t! Rooting for our champion from down here on the climb!", "NOD" },
    },
    spiritual = {
      { "emote", "bows in sincere blessing toward %t. \"May {spirits} shield your mighty path and reward your courage, %t.\"", "BOW" },
      { "say", "Go blessed by {spirits}, %t. May good fortune follow every step you take.", "NOD" },
    },
    explorer = {
      { "emote", "salutes enthusiastically toward %t. \"Fair winds on the raid trail, %t! Go claim the rarest trophy out there!\"", "SALUTE" },
      { "say", "Best of luck, %t! Cheering for epic discoveries from down here on the climb!", "NOD" },
    },
    refined = {
      { "emote", "offers %t a graceful bow of goodwill. \"May fortune attend your high endeavors, %t. Bring home splendid spoils.\"", "BOW" },
      { "say", "Wishing you effortless victories and rare treasures, %t.", "NOD" },
    },
    eccentric = {
      { "emote", "waves lucky sparkles after %t. \"Sending all my rookie crit-luck your way, %t! Go bonk a mega-boss!\"", "CHEER" },
      { "say", "Good luck, %t! Bring back a shiny trophy bigger than my backpack!", "NOD" },
    },
    zealous = {
      { "emote", "salutes %t boldly. \"May victory thunder behind your blade today, %t! Crush the mightiest foes!\"", "SALUTE" },
      { "say", "Fortune and glory to you, %t! Show the raid halls our finest steel!", "NOD" },
    },
    grizzled = {
      { "emote", "gives %t a steady nod. \"Good hunting out there, %t. Drop the big ones.\"", "NOD" },
      { "say", "Best of luck, %t. Come back loaded with spoils.", "NOD" },
    },
    humble = {
      { "emote", "waves warmly for luck toward %t. \"Wishing you the very best fortune today, %t! Cheering for you on every roll!\"", "WAVE" },
      { "say", "Good luck out there, %t! Hope every chest opens bright for you!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "pauses respectfully beside %t. \"I am glad to share a campfire halt with a champion like you, %t.\"", "NOD" },
      { "say", "Take your rest, %t. Got any war stories from the high roads while we catch our breath?" },
    },
    boisterous = {
      { "emote", "plops down excitedly near %t. \"Break time! Tell me a dragon-slaying story while we eat, %t!\"", "LAUGH" },
      { "say", "Even mighty %t stops for snacks! Makes me feel better about my own lunch breaks!" },
    },
    mystic = {
      { "emote", "sits quietly a respectful pace from %t. \"A calm pause beside seasoned power, %t. Peace to your breath.\"" },
      { "say", "Rest well, %t. Watching how a master rests teaches as much as watching a duel." },
    },
    cunning = {
      { "emote", "leans back and grins at %t. \"Good time for a breather, %t. Mind if I take notes while we rest?\"", "CHUCKLE" },
      { "say", "Catching my breath beside a legend like %t - safest campfire in {land}." },
    },
    grim = {
      { "emote", "checks straps and nods toward %t. \"Good ground to rest on when %t is sitting nearby.\"", "NOD" },
      { "say", "Taking five here, %t. Doubt anything foolish enough to jump us will try while you are watching." },
    },
    jovial = {
      { "emote", "grins happily and settles down near %t. \"Campfire break with %t! Do heroes eat regular bread or fancy raid stew?\"", "CHEER" },
      { "say", "Quick breather, %t! Always fun catching my breath in legendary company!" },
    },
    spiritual = {
      { "emote", "folds the hands peacefully beside %t. \"Rest gently, %t. {Spirits} bless a shared moment of quiet.\"", "NOD" },
      { "say", "Take ease here, %t. Peace restores rookie and hero alike." },
    },
    explorer = {
      { "emote", "settles eagerly by the fire near %t. \"Campfire pause with a real summit scout! Got any dungeon stories while we rest, %t?\"", "NOD" },
      { "say", "Good breather, %t! Safest camp in {land} with a hero sitting right here!" },
    },
    refined = {
      { "emote", "pauses respectfully beside %t. \"A pleasant respite in distinguished company, %t. Do enjoy the hearth.\"", "BOW" },
      { "say", "Rest comfortably, %t; even observing how a master paces a break is instructive." },
    },
    eccentric = {
      { "emote", "plops happily beside the embers near %t. \"Snack break with a real legend! Do endgame heroes eat fancy glowing stew, %t?\"", "CHEER" },
      { "say", "Catching my breath next to %t - bet no sneaky wolf dares bother this fire!" },
    },
    zealous = {
      { "emote", "nods respectfully toward %t by the campfire. \"Rest well, %t! Sharing a quiet halt beside a champion fires the spirit!\"", "NOD" },
      { "say", "Take your ease, %t; tell us of the great battles waiting at the summit!" },
    },
    grizzled = {
      { "emote", "checks straps and nods toward %t. \"Safest fire on the map while %t sits here.\"", "NOD" },
      { "say", "Taking a breather, %t. Good company for a quiet camp." },
    },
    humble = {
      { "emote", "smiles warmly beside the fire near %t. \"So nice sharing a peaceful breather with you, %t - please rest comfortable!\"", "NOD" },
      { "say", "Glad to pause beside the hearth with you, %t! Hope your journey has been good." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "salutes %t with wide-eyed pride. \"Welcome to our banner, %t! Having a hero of your stature join us is an honor!\"", "SALUTE" },
      { "say", "Welcome aboard, %t! Every climber in the party just stood a little taller!", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers loudly and waves %t in. \"WHOA! We just teamed up with a REAL champion! Welcome to the party, %t!\"", "CHEER" },
      { "say", "Welcome in, %t! Save a spot in your future dungeon runs for us up-and-comers!", "LAUGH" },
    },
    mystic = {
      { "emote", "bows deeply to %t. \"Welcome to our circle, %t. Your seasoned light enriches every apprentice among us.\"", "BOW" },
      { "say", "Well come, %t. Our hearth grows wiser with your arrival." },
    },
    cunning = {
      { "emote", "grins wide and claps for %t. \"Now THAT is a heavyweight signing! Welcome to the crew, %t!\"", "APPLAUD" },
      { "say", "Welcome aboard, %t! Always good having a max-level powerhouse on speed dial.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives %t a firm, respectful nod. \"Welcome to the party, %t. Glad to have a real veteran on our side.\"", "NOD" },
      { "say", "Good to have heavy steel joining the ranks, %t. Welcome." },
    },
    jovial = {
      { "emote", "waves enthusiastically and beams at %t. \"Yay! A real hero joined our group! Welcome aboard, %t!\"", "CHEER" },
      { "say", "Welcome to the family, %t! Hope you do not mind us rookies admiring your shiny gear!" },
    },
    spiritual = {
      { "emote", "bows warmly in blessing to %t. \"Welcome to our hearth, %t. {Spirits} have sent a true guardian to our hall.\"", "BOW" },
      { "say", "Welcome among friends, %t. May your wisdom bless everyone climbing behind you." },
    },
    explorer = {
      { "emote", "cheers and salutes %t. \"Whoa, a real summit veteran joined us! Welcome aboard, %t!\"", "CHEER" },
      { "say", "Welcome to the run, %t! Us climbers are stoked to learn your best trails!", "SALUTE" },
    },
    refined = {
      { "emote", "bows gracefully welcoming %t. \"What an honor to welcome you, %t. A champion of your stature brightens our whole hall.\"", "BOW" },
      { "say", "Welcome among us, %t! We climbers look forward to learning from your poise." },
    },
    eccentric = {
      { "emote", "claps wildly welcoming %t. \"HOLD EVERYTHING - A REAL HERO JOINED! Welcome home, %t!\"", "APPLAUD" },
      { "say", "Welcome in, %t! Promise not to mind us rookies admiring your shiny armor?", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a fiery salute to %t. \"Welcome beneath our banner, %t! Every rising warrior here just grew ten times bolder!\"", "SALUTE" },
      { "say", "Welcome to our ranks, %t! Lead us by bold example!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives %t a firm, respectful nod. \"Welcome in, %t. Good to have real firepower on our side.\"", "NOD" },
      { "say", "Glad a seasoned fighter joined the lineup, %t. Welcome." },
    },
    humble = {
      { "emote", "waves warmly and beams at %t. \"Welcome to our party, %t! It is such a joy having a true hero join our run!\"", "WAVE" },
      { "say", "Warmest welcome, %t! So happy to have you among friends here!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "offers a humble blessing to %t. \"My small magic may be modest beside your might, %t, yet I give it gladly!\"", "BOW" },
      { "say", "Every bit of aid counts, %t - bear my humble ward into battle!", "SALUTE" },
    },
    boisterous = {
      { "emote", "slaps an eager boost onto %t and laughs. \"Not max rank yet, %t, but it is packed with pure heart!\"", "LAUGH" },
      { "say", "There you go, %t! Rookie-crafted magic for a heavyweight hero!" },
    },
    mystic = {
      { "emote", "weaves a careful, earnest charm onto %t. \"A modest enchantment for a great champion, %t - woven with my best focus.\"" },
      { "say", "Accept this humble blessing, %t; even an apprentice's spark honors the flame." },
    },
    cunning = {
      { "emote", "tosses a helpful boost onto %t with a cheeky grin. \"Free buff from a climber, %t - hey, stats are stats!\"", "CHUCKLE" },
      { "say", "Doing my part for the big leagues, %t! Put that little boost to work." },
    },
    grim = {
      { "emote", "places a quick ward over %t with a nod. \"Not the biggest spell in town, %t, but it is clean and free.\"", "NOD" },
      { "say", "Take what aid I can cast, %t. Every edge helps." },
    },
    jovial = {
      { "emote", "sparkles an enthusiastic boost onto %t. \"Freshly cast with extra cheer for a real legend, %t!\"", "CHEER" },
      { "say", "Hope my modest little buff still helps a hero like you, %t!" },
    },
    spiritual = {
      { "emote", "calls down a sincere blessing upon %t. \"May {spirits} multiply my humble prayer over you, %t.\"", "BOW" },
      { "say", "A small blessing given with a full heart, %t. Walk shielded." },
    },
    explorer = {
      { "emote", "casts an eager little trail ward onto %t. \"Not max rank yet, %t, but fresh trail magic all the same!\"", "SALUTE" },
      { "say", "Hope my modest climb-rank buff still helps a legend like you, %t!" },
    },
    refined = {
      { "emote", "offers a neat, earnest enchantment to %t. \"A modest charm beside your grand gear, %t, yet cast with best form.\"", "BOW" },
      { "say", "Please accept my humble ward, %t; every small courtesy adds polish." },
    },
    eccentric = {
      { "emote", "zaps a tiny sparkly boost onto %t with pride. \"Apprentice-grade fizz for a real hero, %t - brewed with extra cheer!\"", "CHEER" },
      { "say", "Not full raid rank yet, %t, but hey - free magic sparkles are free!" },
    },
    zealous = {
      { "emote", "salutes and places an earnest ward onto %t. \"My humble magic may be young, %t, yet it carries full battle-fire!\"", "SALUTE" },
      { "say", "Bear my small ward proudly, %t! Every spark strengthens the champion!" },
    },
    grizzled = {
      { "emote", "drops a modest ward onto %t with a nod. \"Lower rank, %t, still better than bare skin.\"", "NOD" },
      { "say", "Take what buff I can throw, %t. Every edge helps." },
    },
    humble = {
      { "emote", "bows shyly placing a warm blessing onto %t. \"It is only a small blessing compared to your strength, %t, yet given gladly!\"", "BOW" },
      { "say", "Hope this modest little ward helps keep you comfortable on the road, %t!" },
    },
  },
  water = {
    honorable = {
      { "emote", "offers simple rations respectfully to %t. \"Humble fare beside a hero's feasts, %t, yet offered with honor.\"", "BOW" },
      { "say", "Please take what refreshment I can conjure, %t - glad to share." },
    },
    boisterous = {
      { "emote", "holds up a modest flask with a big grin for %t. \"Not the fancy raid vintage yet, %t, but it is ice cold!\"", "LAUGH" },
      { "say", "Rookie-conjured snacks coming right up for a legend, %t! Drink hearty!" },
    },
    mystic = {
      { "emote", "presents freshly conjured water humbly to %t. \"Simple spring magic, %t, yet drawn clean and clear for you.\"" },
      { "say", "Accept this modest draught, %t; one day I will conjure the finest crystal vintage too." },
    },
    cunning = {
      { "emote", "hands a few flasks over to %t with a cheeky wink. \"Budget vintage from a climber, %t - hey, free mana is free mana!\"", "CHUCKLE" },
      { "say", "Might take two sips instead of one, %t, but you can not beat the price!" },
    },
    grim = {
      { "emote", "hands a canteen toward %t. \"Plain rations, %t. Nothing fancy, still beats going dry.\"", "NOD" },
      { "say", "Take these flasks, %t. Best vintage I can make so far." },
    },
    jovial = {
      { "emote", "hands over a cheerful bundle of snacks to %t. \"Fresh from my training spellbook, %t - made with extra hero-respect!\"", "CHEER" },
      { "say", "Here is a cold drink for the trail, %t! Sorry it is not raid-grade yet, {pal}!" },
    },
    spiritual = {
      { "emote", "offers clear water with both hands to %t. \"A humble cup for a great traveler, %t. May {spirits} sweeten it.\"", "BOW" },
      { "say", "Please share of my simple stores, %t; gratitude fills every cup." },
    },
    explorer = {
      { "emote", "hands modest canteens cheerfully to %t. \"Simple climb rations, %t - not summit vintage yet, still crisp and cold!\"", "NOD" },
      { "say", "Take what water I can conjure so far, %t! Always happy to share!" },
    },
    refined = {
      { "emote", "presents simple conjured stores politely to %t. \"Humble fare beside a hero's table, %t, yet poured clean and fresh.\"", "BOW" },
      { "say", "Do accept these modest refreshments, %t; one day I shall conjure the grand vintage too." },
    },
    eccentric = {
      { "emote", "holds up chilly rookie flasks with a wide grin for %t. \"Training-rank frost juice for a legend, %t - extra frosty!\"", "CHEER" },
      { "say", "Sorry it is not top-shelf raid water yet, %t, still beats dry pockets!" },
    },
    zealous = {
      { "emote", "offers plain provisions proudly to %t. \"Simple rations for a mighty champion, %t - offered with fierce respect!\"", "SALUTE" },
      { "say", "Share my stores, %t! Even modest water sustains a bold march!" },
    },
    grizzled = {
      { "emote", "hands a plain canteen to %t with a nod. \"Low-rank water, %t. Plain, cold, free.\"", "NOD" },
      { "say", "Best vintage I can make right now, %t. Take what you need." },
    },
    humble = {
      { "emote", "offers bread and clear water gently to %t. \"It is only humble training fare, %t, yet I am so happy to share with a hero!\"", "BOW" },
      { "say", "Please help yourself to my simple rations, %t - wish I could conjure finer ones for you!" },
    },
  },
}

-- ================================================================= VENDOR ==
-- Custom Vendor / Merchant NPC RP lines, 5 buttons x 13 voices: 4 lines each (2 named %t + 2 untargeted), and 6 on the
-- Vendor button = 286 lines.
-- vendorKind: the shop a line suits, so a butcher is never asked to mend armor: "food", "repair", "reagent", "gear", or
-- "any" (every shop: greetings, browsing, selling junk). A named field, not e[4]: RpVoices' made() reads e[4] as a class
-- or side and drops the line. Hello is all "any"; Vendor has 2 "any" and one of each other kind in every voice.
CL.VENDOR_KINDS = { "food", "repair", "reagent", "gear", "any" }
CL.VENDOR_LINES = {
  hello = {
    honorable = {
      { "emote", "inclines the head courteously to %t across the counter. \"Good day, %t. Show me your finest wares.\"", "BOW", vendorKind = "any" },
      { "say", "Well met, %t. Honest coin for honest wares - let us do business.", "WAVE", vendorKind = "any" },
      { "emote", "sets a heavy pack squarely by the counter. \"Good day, merchant. I come to trade fairly.\"", "NOD", vendorKind = "any" },
      { "say", "Greetings, shopkeep. Fair silver waits for good stock and an honest scale.", "WAVE", vendorKind = "any" },
    },
    boisterous = {
      { "emote", "slams a bulging sack of dungeon loot onto %t's counter. \"HA! Good day, %t! Hope your strongbox is deep today!\"", "WAVE", vendorKind = "any" },
      { "say", "Hail, %t! Clear the shelves - I have silver to spend and bags bursting with junk!", "LAUGH", vendorKind = "any" },
      { "emote", "grins wide and thumps a heavy coin pouch on the counter. \"Shopkeep! Show me the good stuff!\"", "CHEER", vendorKind = "any" },
      { "say", "Good day, merchant! Fresh off the road and ready to trade - what is hot on the shelf today?", "WAVE", vendorKind = "any" },
    },
    mystic = {
      { "emote", "steps quietly before %t's stall and studies the shelves. \"Well met, %t. What waits here for me today?\"", "BOW", vendorKind = "any" },
      { "say", "Greetings, %t. Show me what fate has placed in your stock.", "WAVE", vendorKind = "any" },
      { "emote", "traces a glance over the cluttered counter. \"Peace to this shop. I seek quiet trade and a fair price.\"", "NOD", vendorKind = "any" },
      { "say", "Well met, keeper of wares. Let us see what rests upon your shelves.", "NOD", vendorKind = "any" },
    },
    cunning = {
      { "emote", "leans an elbow on %t's counter with a sly grin. \"Hello, %t. Show me the real stock - not the tourist prices.\"", "CHUCKLE", vendorKind = "any" },
      { "say", "Good to see you, %t. Ready to buy my finest grey dungeon rocks for top silver?", "WAVE", vendorKind = "any" },
      { "emote", "flips a shiny silver piece across the knuckles at the counter. \"Hey there, shopkeep. Let us talk bargains.\"", "CHUCKLE", vendorKind = "any" },
      { "say", "Greetings, merchant. Bring out the good stock and put away the marked-up ledger.", "NOD", vendorKind = "any" },
    },
    grim = {
      { "emote", "drops a dust-caked pack by %t's counter with a dull thud. \"Good day, %t. Bags are full. Let us trade.\"", "NOD", vendorKind = "any" },
      { "say", "Well met, %t. Take this dungeon scrap and show me what you sell.", "NOD", vendorKind = "any" },
      { "emote", "sets a road-worn pack onto the counter without ceremony. \"Merchant. Let us trade quick; the road is waiting.\"", "NOD", vendorKind = "any" },
      { "say", "Good day, shopkeep. Show me what keeps a traveler going out in {land}.", vendorKind = "any" },
    },
    jovial = {
      { "emote", "grins cheerfully across the counter at %t. \"Hiya, %t! My bags are bursting - ready for a friendly trade?\"", "WAVE", vendorKind = "any" },
      { "say", "Good day, %t! Always love stopping by your stall between adventures!", "CHEER", vendorKind = "any" },
      { "emote", "beams at the neatly stacked shelves. \"Hello there, shopkeep! What is good in here today?\"", "WAVE", vendorKind = "any" },
      { "say", "Hey there, merchant! I brought a whole pile of mystery monster bits and a smile!", "WAVE", vendorKind = "any" },
    },
    spiritual = {
      { "emote", "pauses peacefully before %t's stall. \"Peace to your trade, %t. May {spirits} bless the goods passing between us.\"", "BOW", vendorKind = "any" },
      { "say", "Greetings, %t. I come with humble gratitude to restock for the road ahead.", "WAVE", vendorKind = "any" },
      { "emote", "inclines the head respectfully at the counter. \"Blessings on your shop and craft. Let us trade fairly.\"", "BOW", vendorKind = "any" },
      { "say", "Peace to you, merchant. May honest exchange bring comfort to both our hearths.", "BOW", vendorKind = "any" },
    },
    explorer = {
      { "emote", "unbuckles a travel-dusted pack before %t's stall. \"Good day, %t! Fresh off the trail and ready to restock!\"", "WAVE", vendorKind = "any" },
      { "say", "Well met, %t! Let us trade dungeon curios for a lighter pack.", "BOW", vendorKind = "any" },
      { "emote", "checks a weathered shopping list at the counter. \"Hello, shopkeep! What is new on the shelves since my last trip?\"", "NOD", vendorKind = "any" },
      { "say", "Greetings, merchant! My bags are overflowing with odd relics from {land}.", "WAVE", vendorKind = "any" },
    },
    refined = {
      { "emote", "offers %t a crisp greeting across the polished counter. \"Good day, %t. Kindly present your finest wares.\"", "BOW", vendorKind = "any" },
      { "say", "Greetings, %t. I trust your stock meets proper standards today.", "WAVE", vendorKind = "any" },
      { "emote", "lays a tidy pouch of silver upon the counter. \"Good day, shopkeep. I require quality and prompt service.\"", "NOD", vendorKind = "any" },
      { "say", "Well met, merchant. Let us settle my salvage briskly and see what else you keep.", "NOD", vendorKind = "any" },
    },
    eccentric = {
      { "emote", "dumps a rattling bag of shiny trinkets onto %t's table. \"Hiya, %t! Wanna buy forty mysterious dungeon gizmos?!\"", "WAVE", vendorKind = "any" },
      { "say", "Hey there, %t! Show me the weirdest thing on your shelves!", "CHEER", vendorKind = "any" },
      { "emote", "peers excitedly along every shelf in the shop. \"Hello, shopkeep! Got anything sparkly hiding back there?\"", "WAVE", vendorKind = "any" },
      { "say", "Greetings, merchant! One overflowing sack of bizarre monster loot coming right up!", "CHEER", vendorKind = "any" },
    },
    zealous = {
      { "emote", "stands proudly before %t with a full pack. \"Hail, %t! Open your stores to a loyal champion of the campaign!\"", "SALUTE", vendorKind = "any" },
      { "say", "Good day, %t! Honest coin for honest goods, and glory to us both!", "WAVE", vendorKind = "any" },
      { "emote", "stands tall beside the merchant's counter. \"Greetings, shopkeep! Ready my pack for the battles ahead!\"", "NOD", vendorKind = "any" },
      { "say", "Well met, merchant! Take these war spoils and keep our vanguard supplied!", "SALUTE", vendorKind = "any" },
    },
    grizzled = {
      { "emote", "drops a heavy pack onto %t's counter. \"Good day, %t. Sell the junk, count the coin, move along.\"", "NOD", vendorKind = "any" },
      { "say", "Well met, %t. Show me what you have. Skip the speech.", "NOD", vendorKind = "any" },
      { "emote", "leans on the counter and works a stiff shoulder. \"Shopkeep. Quick trade today.\"", "NOD", vendorKind = "any" },
      { "say", "Good day, merchant. Empty my bags and name your price.", "NOD", vendorKind = "any" },
    },
    humble = {
      { "emote", "smiles warmly across the counter to %t. \"Hello, %t! Hope business is going smoothly - mind if I clear my bags?\"", "WAVE", vendorKind = "any" },
      { "say", "Good day, %t! Thank you for keeping such a tidy, welcoming shop.", "BOW", vendorKind = "any" },
      { "emote", "gently sets a neat bundle of salvage on the wood. \"Greetings, shopkeep! Whenever you have a moment, I need a quick restock.\"", "BOW", vendorKind = "any" },
      { "say", "Hello there, merchant! Always grateful to find a friendly counter between journeys.", "WAVE", vendorKind = "any" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows gratefully to %t and clasps the coin pouch shut. \"My thanks, %t. Fair trade and fine service.\"", "BOW", vendorKind = "any" },
      { "say", "Thank you, %t. Honest merchants like you keep every campaign supplied.", "THANK", vendorKind = "any" },
      { "emote", "gives a crisp nod across the counter. \"A fair bargain, merchant. My gratitude for sturdy wares.\"", "THANK", vendorKind = "any" },
      { "say", "Thank you kindly, shopkeep. Good steel and honest scales deserve every copper.", vendorKind = "gear" },
    },
    boisterous = {
      { "emote", "claps a hand on %t's counter with a booming grin. \"Keep the change, %t! Best shop in town!\"", "THANK", vendorKind = "any" },
      { "say", "Much obliged, %t! My pack is lighter and my coin purse is singing!", "THANK", vendorKind = "any" },
      { "emote", "hoists the freshly stocked pack with a cheer. \"Now THAT is service, shopkeep! Thanks a heap!\"", "CHEER", vendorKind = "any" },
      { "say", "Ha! Fair coin and crisp gear - you are a lifesaver, merchant!", "THANK", vendorKind = "gear" },
    },
    mystic = {
      { "emote", "inclines the head softly to %t. \"My thanks, %t. These stores will serve well when the veil grows thin.\"", "BOW", vendorKind = "any" },
      { "say", "Thank you, %t. A tidy exchange leaves both sides in clean balance.", "THANK", vendorKind = "any" },
      { "emote", "tucks the fresh reagents neatly into a satchel. \"My gratitude, merchant. Well weighed and well met.\"", "THANK", vendorKind = "reagent" },
      { "say", "Thank you, keeper of wares. Every reagent accounted for, every copper balanced.", vendorKind = "reagent" },
    },
    cunning = {
      { "emote", "pockets the silver with a satisfied wink at %t. \"Pleasure doing business, %t - we both walk away grinning.\"", "CHUCKLE", vendorKind = "any" },
      { "say", "Thanks, %t! Keep the change and remember my face next time a rare bargain rolls in.", "THANK", vendorKind = "any" },
      { "emote", "counts the fresh coin swiftly and smirks. \"Smooth trade, shopkeep. Much appreciated.\"", "CHUCKLE", vendorKind = "any" },
      { "say", "Thanks for the quick deal, merchant. Clean copper, zero fuss.", "THANK", vendorKind = "any" },
    },
    grim = {
      { "emote", "tests the freshly mended straps and nods to %t. \"Solid work, %t. Worth the coin. Thanks.\"", "NOD", vendorKind = "repair" },
      { "say", "Much obliged, %t. Bags empty, armor patched - that is all I needed.", "THANK", vendorKind = "repair" },
      { "emote", "slings the pack back over one shoulder with a terse nod. \"Fair price, merchant. Thanks.\"", "NOD", vendorKind = "any" },
      { "say", "Appreciate the quick repairs and supplies, shopkeep.", "THANK", vendorKind = "repair" },
    },
    jovial = {
      { "emote", "beams warmly and waves thanks to %t. \"Thank you so much, %t! Keep the extra copper for a hot cider!\"", "THANK", vendorKind = "any" },
      { "say", "You are the best, %t! Nothing beats fresh bags and a friendly shopkeep!", "CHEER", vendorKind = "any" },
      { "emote", "pats the newly organized pack happily. \"Thanks a bunch, merchant! You always take great care of travelers!\"", "THANK", vendorKind = "any" },
      { "say", "Thank you kindly, shopkeep! Everything fits neatly and smells brand new!", vendorKind = "any" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart before %t. \"May {spirits} prosper your stall, %t. My deepest thanks.\"", "BOW", vendorKind = "any" },
      { "say", "Thank you, %t. May every coin spent here bring warmth to your hearth.", "THANK", vendorKind = "any" },
      { "emote", "bows serenely across the counter. \"Gratitude for your labor and honest wares, merchant.\"", "BOW", vendorKind = "any" },
      { "say", "Thank you, shopkeep. {Spirits} bless hands that keep travelers provisioned.", "THANK", vendorKind = "any" },
    },
    explorer = {
      { "emote", "buckles the freshly stocked pack and salutes %t. \"Much obliged, %t! Ready for another hundred miles!\"", "SALUTE", vendorKind = "any" },
      { "say", "Thank you, %t! Lighter bags and fresh rations make every trail brighter!", "THANK", vendorKind = "food" },
      { "emote", "pats the neatly stowed canteen with a grin. \"Thanks, shopkeep! Fair silver and sturdy supplies!\"", "THANK", vendorKind = "food" },
      { "say", "Appreciate the quick restock, merchant - the wilds will not slow me down now.", vendorKind = "any" },
    },
    refined = {
      { "emote", "inclines the head graciously to %t. \"My thanks, %t. Prompt service and spotless ledgers as always.\"", "BOW", vendorKind = "any" },
      { "say", "Thank you, %t. An altogether civilized transaction.", "THANK", vendorKind = "any" },
      { "emote", "closes a neat coin purse with a poised nod. \"My gratitude, shopkeep. Well priced and impeccably packed.\"", "BOW", vendorKind = "any" },
      { "say", "Thank you kindly, merchant; fine craftsmanship deserves fair coin.", vendorKind = "gear" },
    },
    eccentric = {
      { "emote", "claps brightly and beams at %t. \"Woohoo, fresh bag space! Thanks a heap, %t!\"", "CHEER", vendorKind = "any" },
      { "say", "Big thanks, %t! Trading weird grey monster rocks for real silver never gets old!", "THANK", vendorKind = "any" },
      { "emote", "jingles freshly earned copper coins joyfully. \"Thanks, shopkeep! Everything fits and nothing is sticky anymore!\"", "THANK", vendorKind = "any" },
      { "say", "Much obliged, merchant! You are an honorary wizard of bag-sorting!", vendorKind = "any" },
    },
    zealous = {
      { "emote", "snaps a sharp salute to %t. \"My thanks, %t! Your sturdy craft sends me back into the fray unbroken!\"", "SALUTE", vendorKind = "repair" },
      { "say", "Thank you, %t! Fair merchants are the backbone of every victorious campaign!", "THANK", vendorKind = "any" },
      { "emote", "tests freshly mended steel with a resolute nod. \"Well forged and fairly traded, shopkeep - my thanks!\"", "NOD", vendorKind = "repair" },
      { "say", "My gratitude, merchant! With full stores, no frontier stands in my path!", vendorKind = "any" },
    },
    grizzled = {
      { "emote", "checks the mended straps and nods to %t. \"Good work, %t. Bags light, armor whole. Thanks.\"", "NOD", vendorKind = "repair" },
      { "say", "Thanks, %t. Worth every copper.", "THANK", vendorKind = "any" },
      { "emote", "slings the pack back on with a curt nod. \"Quick and clean, shopkeep. Thanks.\"", "NOD", vendorKind = "any" },
      { "say", "Much obliged, merchant. Back to the road.", "THANK", vendorKind = "any" },
    },
    humble = {
      { "emote", "bows gratefully across the counter to %t. \"Thank you so much, %t! Keep the extra copper for your kindness!\"", "BOW", vendorKind = "any" },
      { "say", "I really appreciate your help, %t - my bags feel brand new again!", "THANK", vendorKind = "any" },
      { "emote", "smiles warmly tucking supplies away. \"Thank you kindly, shopkeep! Wishing you a lovely, busy day!\"", "THANK", vendorKind = "any" },
      { "say", "Thanks ever so much, merchant! So grateful for honest scales and warm service.", vendorKind = "any" },
    },
  },
  bye = {
    honorable = {
      { "emote", "offers %t a respectful parting salute. \"Farewell, %t. May brisk trade fill your ledger until my return.\"", "SALUTE", vendorKind = "any" },
      { "say", "{Farewell}, %t. I will return after the next campaign with fresh spoils to trade.", "WAVE", vendorKind = "any" },
      { "emote", "inclines the head and turns toward the doorway. \"Good day, merchant. Keep your shelves well guarded.\"", "BOW", vendorKind = "any" },
      { "say", "{Farewell}, shopkeep. Until the road brings me back to your counter.", "WAVE", vendorKind = "any" },
    },
    boisterous = {
      { "emote", "waves a big goodbye to %t from the shop door. \"See you after the next dungeon run, %t - start counting silver!\"", "WAVE", vendorKind = "any" },
      { "say", "Catch you later, %t! Next haul is going to be twice as heavy!", "WAVE", vendorKind = "any" },
      { "emote", "hefts the pack with a grin and heads out. \"Stay busy, shopkeep! I will be back with more monster loot soon!\"", "WAVE", vendorKind = "any" },
      { "say", "Off to bash more monsters, merchant! Keep the forge hot for my return!", "LAUGH", vendorKind = "repair" },
    },
    mystic = {
      { "emote", "bows quietly in parting toward %t. \"Walk in steady fortune, %t. I shall return when my pouches empty.\"", "BOW", vendorKind = "any" },
      { "say", "{Farewell}, %t. May quiet prosperity linger within your walls.", "WAVE", vendorKind = "any" },
      { "emote", "turns softly away from the counter. \"Peace to this stall until our next exchange.\"", "WAVE", vendorKind = "any" },
      { "say", "{Farewell}, merchant. Keep a few rare curios tucked aside for my next visit.", vendorKind = "any" },
    },
    cunning = {
      { "emote", "tips two fingers to the brow toward %t. \"See you soon, %t. Keep my regular discount warmed up!\"", "WAVE", vendorKind = "any" },
      { "say", "Later, %t! Do not spend all my repair gold in one tavern!", "CHUCKLE", vendorKind = "repair" },
      { "emote", "steps back from the counter with a playful wink. \"Stay sharp, shopkeep - I will be back after the next loot run.\"", "WAVE", vendorKind = "any" },
      { "say", "Catch you next haul, merchant. Keep the good stock under the counter for me.", vendorKind = "any" },
    },
    grim = {
      { "emote", "gives %t a curt parting nod. \"Until the next wipe, %t. Keep the anvil ready.\"", "NOD", vendorKind = "repair" },
      { "say", "{Farewell}, %t. Back to the grind.", "WAVE", vendorKind = "any" },
      { "emote", "turns sharply toward the road outside. \"Good trade, shopkeep. I will be back with more dents soon enough.\"", "NOD", vendorKind = "repair" },
      { "say", "Stay safe behind the counter, merchant. Out there is rougher.", vendorKind = "any" },
    },
    jovial = {
      { "emote", "waves enthusiastically back at %t. \"Bye, %t! Save me a smile and a stack of snacks for next trip!\"", "WAVE", vendorKind = "food" },
      { "say", "See you after the next dungeon, %t! Wishing you tons of happy customers!", "WAVE", vendorKind = "any" },
      { "emote", "skips toward the door with a cheerful wave. \"Take care, shopkeep! Always fun stopping in!\"", "WAVE", vendorKind = "any" },
      { "say", "Bye for now, merchant! I will bring back even weirder grey loot next time!", vendorKind = "any" },
    },
    spiritual = {
      { "emote", "bows warmly in parting to %t. \"May {spirits} bless your house and ledger, %t. {Farewell}.\"", "BOW", vendorKind = "any" },
      { "say", "{Farewell}, %t. May peace and abundance fill your shop each day.", "WAVE", vendorKind = "any" },
      { "emote", "raises a gentle parting hand at the doorway. \"Walk in grace, merchant. Until our paths cross again.\"", "BOW", vendorKind = "any" },
      { "say", "{Farewell}, shopkeep. May {spirits} reward your steady craft.", vendorKind = "any" },
    },
    explorer = {
      { "emote", "waves from the shop doorway back to %t. \"See you after the next expedition, %t! Keep the shelves stocked!\"", "WAVE", vendorKind = "any" },
      { "say", "{Farewell}, %t! Next haul should have even stranger relics for your counter!", "SALUTE", vendorKind = "any" },
      { "emote", "adjusts the pack straps and heads outside. \"Take care, shopkeep! The open road is calling!\"", "WAVE", vendorKind = "any" },
      { "say", "{Farewell}, merchant! Until my bags fill up again out in {land}!", vendorKind = "any" },
    },
    refined = {
      { "emote", "offers %t a poised parting bow. \"Good day, %t. May brisk, orderly trade fill your afternoon.\"", "BOW", vendorKind = "any" },
      { "say", "{Farewell}, %t. I shall return when my supplies require replenishment.", "WAVE", vendorKind = "any" },
      { "emote", "turns smoothly toward the doorway. \"Until our next transaction, shopkeep. Do stay well.\"", "BOW", vendorKind = "any" },
      { "say", "{Farewell}, merchant. Keep your finest stock ready for my next visit.", vendorKind = "any" },
    },
    eccentric = {
      { "emote", "skips backward out the door waving at %t. \"Bye, %t! I'll be back with twice as many shiny cave rocks!\"", "WAVE", vendorKind = "any" },
      { "say", "Catch you next loot pile, %t! Don't let those potions wiggle off the shelf!", "WAVE", vendorKind = "reagent" },
      { "emote", "waves cheerfully from the threshold. \"See ya soon, shopkeep! Off to find more baffling monster drops!\"", "WAVE", vendorKind = "any" },
      { "say", "Bye for now, merchant! Keep the strongbox oiled for my return!", vendorKind = "any" },
    },
    zealous = {
      { "emote", "snaps a crisp farewell salute to %t. \"Farewell, %t! Hold your counter strong while we claim the wilds!\"", "SALUTE", vendorKind = "any" },
      { "say", "{Farewell}, %t! I return soon with grand spoils of battle!", "WAVE", vendorKind = "any" },
      { "emote", "marches briskly toward the shop gate. \"Stay stalwart, shopkeep - back to the front!\"", "SALUTE", vendorKind = "any" },
      { "say", "{Farewell}, merchant! Keep the forge warm until the next victory!", vendorKind = "repair" },
    },
    grizzled = {
      { "emote", "gives %t a brief parting nod. \"See you after the next run, %t. Keep the hammer ready.\"", "NOD", vendorKind = "repair" },
      { "say", "{Farewell}, %t. Back to work.", "WAVE", vendorKind = "any" },
      { "emote", "steps into the street with a curt nod. \"Stay safe, shopkeep. Next load will be heavier.\"", "NOD", vendorKind = "any" },
      { "say", "Later, merchant. Keep the anvil hot.", vendorKind = "repair" },
    },
    humble = {
      { "emote", "waves gently from the doorway to %t. \"Goodbye for now, %t! Wishing you lots of friendly travelers today!\"", "WAVE", vendorKind = "any" },
      { "say", "{Farewell}, %t! Always a pleasure stopping by your stall.", "BOW", vendorKind = "any" },
      { "emote", "offers a warm parting smile at the door. \"Take good care, shopkeep - see you next trip through town!\"", "WAVE", vendorKind = "any" },
      { "say", "Bye for now, merchant! Thank you again for everything!", vendorKind = "any" },
    },
  },
  sorry = {
    honorable = {
      { "emote", "bows apologetically to %t and wipes dungeon mud from the counter. \"My apologies, %t, for bringing road grime into your shop.\"", "BOW", vendorKind = "any" },
      { "say", "Forgive me, %t - I seem to have tracked dust and chipped teeth all over your fine table.", "SHY", vendorKind = "any" },
      { "emote", "steps back politely from the counter. \"Pardon the mess, merchant. Dungeon spoils rarely travel clean.\"", "BOW", vendorKind = "any" },
      { "say", "My apologies, shopkeep - I miscounted my silver and held up your counter.", "SHY", vendorKind = "any" },
    },
    boisterous = {
      { "emote", "winces and sweeps a heap of broken bones aside on %t's counter. \"Whoops! Sorry about the slime, %t - fresh out of the cave!\"", "SHY", vendorKind = "any" },
      { "say", "My bad, %t! Didn't mean to dump half a swamp onto your clean table!", "SHY", vendorKind = "any" },
      { "emote", "rubs the back of the neck with a sheepish grin. \"Sorry, shopkeep! Forgot my coin pouch was lighter than my appetite!\"", "SHY", vendorKind = "food" },
      { "say", "Oops, pardon the mud, merchant - I ran straight here from a very messy brawl!", "SHY", vendorKind = "any" },
    },
    mystic = {
      { "emote", "inclines the head apologetically toward %t. \"Pardon me, %t; stray ash and cavern dust clung to my wares.\"", "BOW", vendorKind = "any" },
      { "say", "Forgive the clutter, %t - these odd relics rarely arrive tidy.", "SHY", vendorKind = "any" },
      { "emote", "gathers an unruly bundle of trinkets neatly off the wood. \"My apologies, merchant, for testing your patience.\"", "BOW", vendorKind = "any" },
      { "say", "Pardon the delay, shopkeep; my mind wandered across distant runes.", "SHY", vendorKind = "any" },
    },
    cunning = {
      { "emote", "gives %t a sheepish half-grin. \"Alright, alright, sorry %t - maybe that broken fang was pushing the bargain a bit.\"", "SHY", vendorKind = "any" },
      { "say", "My mistake, %t - thought I had another gold piece tucked in my boot.", "SHY", vendorKind = "any" },
      { "emote", "sweeps a pile of questionable junk back off the counter. \"Sorry, shopkeep - forgot you do not buy literal pocket lint.\"", "SHY", vendorKind = "any" },
      { "say", "Pardon the haggling, merchant - old habit from the markets of {home}.", "SHY", vendorKind = "any" },
    },
    grim = {
      { "emote", "wipes a dark smear off %t's counter with a rag. \"Sorry, %t. Didn't notice the bag was still dripping.\"", "NOD", vendorKind = "any" },
      { "say", "My fault, %t. Forgot how heavy that repair bill hits after a bad wipe.", "SHY", vendorKind = "repair" },
      { "emote", "gives the counter a quick brush and nods curtly. \"Sorry for the mess, shopkeep. Rough road back.\"", "NOD", vendorKind = "any" },
      { "say", "Short on coin this trip, merchant. My mistake.", "SHY", vendorKind = "any" },
    },
    jovial = {
      { "emote", "blushes brightly and tidies the counter for %t. \"Oops, so sorry %t! I spilled spider legs all over your nice cloth!\"", "SHY", vendorKind = "any" },
      { "say", "Sorry about the wait, %t - my bags are basically a bottomless junk drawer!", "SHY", vendorKind = "any" },
      { "emote", "giggles sheepishly and straightens a stack of flasks. \"Whoops, my bad, shopkeep! Clumsy boots today!\"", "SHY", vendorKind = "food" },
      { "say", "So sorry, merchant - I swore I had enough silver for that a second ago!", "SHY", vendorKind = "any" },
    },
    spiritual = {
      { "emote", "bows humbly before %t. \"Forgive my haste and muddied boots, %t. I meant no disrespect to your clean hall.\"", "BOW", vendorKind = "any" },
      { "say", "My apologies, %t; I brought the dust of {land} onto your tidy counter.", "SHY", vendorKind = "any" },
      { "emote", "inclines the head gently at the stall. \"Pardon my fumble, merchant. Patience is a grace I am still learning.\"", "BOW", vendorKind = "any" },
      { "say", "Forgive the delay, shopkeep - may {spirits} grant you calm through a busy day.", "SHY", vendorKind = "any" },
    },
    explorer = {
      { "emote", "brushes trail mud quickly off %t's counter. \"Whoops, sorry %t - forgot half a swamp came back on my pack!\"", "SHY", vendorKind = "any" },
      { "say", "My apologies, %t! Field salvage never arrives as neat as I hope.", "SHY", vendorKind = "any" },
      { "emote", "steps back sheepishly tidying a messy stack of relics. \"Sorry about the dust, shopkeep!\"", "BOW", vendorKind = "any" },
      { "say", "Pardon me, merchant - miscounted my trail silver for a second there!", "SHY", vendorKind = "any" },
    },
    refined = {
      { "emote", "dabbing a speck of soot off %t's counter, bows politely. \"My sincerest apologies, %t; dungeon dust is dreadfully uncivilized.\"", "BOW", vendorKind = "any" },
      { "say", "Pardon the untidy salvage, %t - I do hate tracking grime into a proper shop.", "SHY", vendorKind = "any" },
      { "emote", "inclines the head with crisp contrition. \"Forgive the brief delay, shopkeep; let me square the ledger properly.\"", "BOW", vendorKind = "any" },
      { "say", "My apologies, merchant; I appear to have miscalculated my silver pouch.", "SHY", vendorKind = "any" },
    },
    eccentric = {
      { "emote", "scrambles after rolling spider eyes on %t's table. \"Oopsie! Sorry %t - my junk bag exploded everywhere!\"", "SHY", vendorKind = "any" },
      { "say", "My bad, %t! Swore those glowing cave mushrooms stopped wiggling ten minutes ago!", "SHY", vendorKind = "any" },
      { "emote", "giggles sheepishly while sweeping pebbles off the counter. \"So sorry, shopkeep! Clumsy pockets today!\"", "SHY", vendorKind = "any" },
      { "say", "Whoops, pardon me, merchant - forgot half my coin was in my other boot!", "SHY", vendorKind = "any" },
    },
    zealous = {
      { "emote", "bows sharply to %t and wipes battle ash from the counter. \"My apologies, %t - I brought the battlefield right onto your clean wood!\"", "BOW", vendorKind = "any" },
      { "say", "Forgive the rough state of this salvage, %t; the clash ran fierce today.", "SHY", vendorKind = "any" },
      { "emote", "straightens an uneven stack of armor scraps cleanly. \"Pardon the mess, shopkeep - no disrespect intended!\"", "NOD", vendorKind = "any" },
      { "say", "My apologies, merchant! Short a few silver this round - I shall return promptly!", "SHY", vendorKind = "any" },
    },
    grizzled = {
      { "emote", "wipes grime off %t's counter with a rag. \"Sorry, %t. Didn't see the pack leaking.\"", "NOD", vendorKind = "any" },
      { "say", "My mistake, %t. Short on coin after repairs.", "SHY", vendorKind = "repair" },
      { "emote", "brushes mud off the bench with a curt nod. \"Sorry for the mess, shopkeep.\"", "NOD", vendorKind = "any" },
      { "say", "Pardon the wait, merchant. Rough trip back.", "SHY", vendorKind = "any" },
    },
    humble = {
      { "emote", "blushes and tidies the counter gently for %t. \"Oh, I am so sorry, %t! Let me wipe up all this trail dust right away!\"", "SHY", vendorKind = "any" },
      { "say", "Please forgive the mess, %t - I hated holding up your nice clean stall.", "SHY", vendorKind = "any" },
      { "emote", "bows apologetically across the counter. \"So sorry about that, shopkeep! Let me organize my bags better next time.\"", "BOW", vendorKind = "any" },
      { "say", "Pardon the fumble, merchant - thought I had enough silver tucked right here!", "SHY", vendorKind = "any" },
    },
  },
  vendor = {
    honorable = {
      { "emote", "lays a neat row of dungeon spoils before %t. \"A fair price for honest salvage, %t. I ask no more than that.\"", "NOD", vendorKind = "any" },
      { "say", "Good trade deserves fair gold. Weigh this salvage and let us settle accounts.", "NOD", vendorKind = "any" },
      { "say", "A long march ahead, %t, and a loyal company to feed. Your freshest food, if you please.", "BOW", vendorKind = "food" },
      { "say", "Tell me straight, shopkeep - how steep is the repair bill after today's battle?", "NOD", vendorKind = "repair" },
      { "emote", "checks every pouch before the counter. \"My reagents run low, merchant. Fill them, and the coin is yours.\"", "NOD", vendorKind = "reagent" },
      { "emote", "studies the gear on %t's racks with care. \"Sound work, %t. Show me a piece worthy of a sworn duty.\"", "NOD", vendorKind = "gear" },
    },
    boisterous = {
      { "emote", "empties an absurd mountain of chipped tusks and cracked bones before %t. \"What will you give me for this masterpiece, %t?!\"", "LAUGH", vendorKind = "any" },
      { "say", "How much for forty slightly chewed monster bits and one dented boot? Be generous, merchant!", "LAUGH", vendorKind = "any" },
      { "emote", "slaps a fistful of silver onto the counter with a booming grin. \"Load me up on food, shopkeep! The whole shelf if it fits!\"", "LAUGH", vendorKind = "food" },
      { "say", "Whoa, %t - that repair bill nearly knocked my boots off! Did I fight a dragon or buy your whole shop?!", "CHEER", vendorKind = "repair" },
      { "say", "Reagents, %t! Powders, dusts, the stuff that fizzes! Fill the pouch till the seams beg for mercy!", "CHEER", vendorKind = "reagent" },
      { "emote", "taps every single piece of gear on the wall. \"That one! No, THAT one! Which one looks the most heroic, shopkeep?\"", "POINT", vendorKind = "gear" },
    },
    mystic = {
      { "emote", "sets a strange assortment of cavern relics before %t. \"Junk to common eyes, %t, yet surely worth a handful of silver.\"", "NOD", vendorKind = "any" },
      { "emote", "lets a coin turn slowly on the counter. \"Gold changes hands, wares change packs, and the journey turns onward.\"", "NOD", vendorKind = "any" },
      { "say", "Take these mundane trophies off my hands, merchant, and trade me fresh food for the night watch.", "NOD", vendorKind = "food" },
      { "say", "Every mended seam remembers the blow that tore it. Repair my gear, %t, and let it forget.", "NOD", vendorKind = "repair" },
      { "say", "Restock my candles and reagents, %t; the ley lines consume supplies faster than fire.", "NOD", vendorKind = "reagent" },
      { "emote", "passes a slow hand above the gear on display. \"One of these already knows its owner, shopkeep. Let us learn which.\"", "POINT", vendorKind = "gear" },
    },
    cunning = {
      { "emote", "squints at %t's ledger with a playful grin. \"Come on, %t - I buy half your weekly stock. Where is the regulars' discount?\"", "CHUCKLE", vendorKind = "any" },
      { "emote", "slides a stack of grey vendor trash smoothly across the counter. \"Give me silver for the junk and let us pretend we are both winning.\"", "CHUCKLE", vendorKind = "any" },
      { "say", "Yesterday's food at yesterday's price, %t? No? Then make today's worth the coin.", "CHUCKLE", vendorKind = "food" },
      { "say", "Funny how a repair bill costs more than the armor did new. Let us haggle, shopkeep.", "CHUCKLE", vendorKind = "repair" },
      { "emote", "weighs a reagent pouch in one palm and raises an eyebrow. \"Light by a pinch, merchant. I count these for a living.\"", "NO", vendorKind = "reagent" },
      { "say", "Nice gear, %t. Now show me the piece you keep under the counter for people who tip.", "POINT", vendorKind = "gear" },
    },
    grim = {
      { "say", "Buy this pile of dungeon scrap, %t, before my back gives out carrying it.", "NOD", vendorKind = "any" },
      { "emote", "shoves a sack of salvage across the counter. \"Junk for coin. Keep the chatter short.\"", "NOD", vendorKind = "any" },
      { "say", "Food that keeps, merchant. It does not have to taste like anything.", "NOD", vendorKind = "food" },
      { "emote", "winces faintly at %t's repair tally and counts out gold. \"Another wipe, another fortune in repairs, %t. Just hammer the dents flat.\"", "NOD", vendorKind = "repair" },
      { "say", "Reagents, %t. All you have. Last time I ran short, somebody paid for it.", "NOD", vendorKind = "reagent" },
      { "emote", "tests the stitching on a piece of gear and grunts. \"This might outlast me, shopkeep. Good enough.\"", "NOD", vendorKind = "gear" },
    },
    jovial = {
      { "emote", "grins sheepishly while piling grey dungeon junk onto %t's counter. \"Here is today's weird treasure haul, %t - enjoy!\"", "LAUGH", vendorKind = "any" },
      { "say", "My favorite part of finishing a dungeon is turning twenty pounds of grey junk into sweet, shiny gold!", "CHEER", vendorKind = "any" },
      { "say", "Ooh, is that fresh, %t? One for the road, one for a friend, and one for the walk to the door!", "CHEER", vendorKind = "food" },
      { "emote", "pokes a finger through a hole in one sleeve. \"Good news, shopkeep! I found the leak! Can you patch me up?\"", "LAUGH", vendorKind = "repair" },
      { "say", "Time to refill the reagent pouch, %t! It is mostly lint and good intentions in there!", "CHUCKLE", vendorKind = "reagent" },
      { "emote", "holds a new piece of gear up and turns side to side. \"Be honest, shopkeep! Hero, or scarecrow?\"", "LAUGH", vendorKind = "gear" },
    },
    spiritual = {
      { "emote", "places the road's salvage gently before %t. \"Nothing wasted, %t - even humble scraps find new use in your shop.\"", "BOW", vendorKind = "any" },
      { "emote", "counts out fair coin with calm care at the counter. \"May this gold serve your hearth as your wares serve my road.\"", "BOW", vendorKind = "any" },
      { "say", "Bless the hands that made this food, %t. It will be shared before it is eaten.", "BOW", vendorKind = "food" },
      { "say", "Please mend what battle wore thin, shopkeep. {Spirits} look kindly on careful hands.", "BOW", vendorKind = "repair" },
      { "emote", "opens an empty reagent pouch upon the counter. \"Each pinch becomes a prayer, merchant. Fill it with care.\"", "BOW", vendorKind = "reagent" },
      { "say", "May this gear shelter more than one life, %t. I will wear it with gratitude.", "BOW", vendorKind = "gear" },
    },
    explorer = {
      { "emote", "sorts odd dungeon curios across %t's counter. \"What are these trail relics worth today, %t? That one hums at night!\"", "NOD", vendorKind = "any" },
      { "say", "Nothing beats turning a pack full of cracked relics into clean gold and an empty bag!", "CHEER", vendorKind = "any" },
      { "say", "Trail food for a week, shopkeep! Anything that survives a river crossing!", "CHEER", vendorKind = "food" },
      { "say", "Three cliffs and one very rude bear, %t. Can you repair all of that before sunset?", "CHUCKLE", vendorKind = "repair" },
      { "emote", "ticks a field list beside the reagent shelf. \"Two pouches of each, %t. The map says I will need them.\"", "NOD", vendorKind = "reagent" },
      { "emote", "tugs at the buckles on a piece of gear. \"Will this hold up past the last signpost, shopkeep? Then wrap it up!\"", "NOD", vendorKind = "gear" },
    },
    refined = {
      { "emote", "places salvage in a neat row before %t. \"Kindly appraise these remnants, %t. I shall trust your eye once.\"", "NOD", vendorKind = "any" },
      { "say", "Do clear away these mundane spoils, merchant. One cannot arrive anywhere with a clattering bag.", "NOD", vendorKind = "any" },
      { "say", "Your freshest selection, %t, wrapped properly. One does not dine out of a sack.", "BOW", vendorKind = "food" },
      { "say", "Good heavens, shopkeep - even dungeon repairs demand a considerable fortune these days.", "NO", vendorKind = "repair" },
      { "emote", "examines a row of reagent jars with poised scrutiny. \"Top shelf only, shopkeep. Inferior powder ruins a good evening.\"", "NOD", vendorKind = "reagent" },
      { "say", "The cut is respectable and the finish is clean. I shall take the finest gear you have, %t.", "BOW", vendorKind = "gear" },
    },
    eccentric = {
      { "emote", "heaps an absurd tower of chipped fangs in front of %t. \"How much silver for my genuine museum of dungeon junk, %t?!\"", "LAUGH", vendorKind = "any" },
      { "emote", "jingles copper eagerly at the counter. \"Turn twenty weird grey bits into sparkling gold, shopkeep!\"", "CHUCKLE", vendorKind = "any" },
      { "say", "Does any of the food glow, %t? No? I will take the plain kind and fix that later!", "CHUCKLE", vendorKind = "food" },
      { "say", "Whoa, %t - that repair bill costs more than a shiny new hat! Hammer those dents flat anyway!", "CHEER", vendorKind = "repair" },
      { "emote", "sniffs three reagent jars and sneezes at the last one. \"That one! That is the good stuff, merchant!\"", "POINT", vendorKind = "reagent" },
      { "say", "I need gear with at least one pointless buckle, shopkeep! Two if they jingle!", "CHEER", vendorKind = "gear" },
    },
    zealous = {
      { "emote", "lays scarred trophies boldly before %t. \"Weigh these spoils of battle, %t, and know each one was earned!\"", "SALUTE", vendorKind = "any" },
      { "say", "Clear these battlefield scraps, merchant, and send me back to the front with a lighter pack!", "SALUTE", vendorKind = "any" },
      { "say", "An army marches on its supper! Fill my pack with food, shopkeep, and the vanguard will bless your name!", "CHEER", vendorKind = "food" },
      { "say", "Steep repair bill or not, %t - my gear must stand unbroken for the next clash!", "SALUTE", vendorKind = "repair" },
      { "emote", "counts out gold firmly beside the reagent shelf. \"Fill every pouch, %t! No righteous work shall fail for want of dust!\"", "NOD", vendorKind = "reagent" },
      { "say", "Show me gear fit for the front line, shopkeep! I will carry it where it is needed most!", "SALUTE", vendorKind = "gear" },
    },
    grizzled = {
      { "say", "Take this heap of grey junk, %t, before it breaks my shoulders.", "NOD", vendorKind = "any" },
      { "emote", "drops a sack of chipped teeth on the counter. \"Junk. Coin. Done.\"", "NOD", vendorKind = "any" },
      { "say", "Road food, merchant. Something I can chew while walking.", "NOD", vendorKind = "food" },
      { "emote", "counts gold grimly at %t's repair tally. \"Wipe tax again, %t. Hammer the dents and mend the straps.\"", "NOD", vendorKind = "repair" },
      { "say", "Same reagents as last time, %t. Same count. Someone always forgets theirs.", "NOD", vendorKind = "reagent" },
      { "emote", "turns a piece of gear over once and checks the seams. \"Seen worse. Seen better. How much, shopkeep?\"", "NOD", vendorKind = "gear" },
    },
    humble = {
      { "emote", "sets a tidy pile of dungeon scraps gently before %t. \"Whatever fair copper these odd scraps are worth is wonderful, %t!\"", "BOW", vendorKind = "any" },
      { "emote", "smiles counting silver across the counter. \"Always feels so nice clearing out the grey junk, shopkeep!\"", "NOD", vendorKind = "any" },
      { "say", "That all looks lovely, %t! Could I get a little food for the road, please?", "BOW", vendorKind = "food" },
      { "say", "Would you mind patching up my scuffed gear, shopkeep? I am sorry about the claw marks.", "SHY", vendorKind = "repair" },
      { "emote", "holds out a nearly empty reagent pouch with a shy smile. \"Just a few more, please, %t. My friends are counting on me.\"", "BOW", vendorKind = "reagent" },
      { "say", "Oh, that is far nicer than my old gear, merchant! Are you sure it is not too fine for me?", "SHY", vendorKind = "gear" },
    },
  },
}

CL.TITLE_LINES = {}

-- ================================================================ WARLORD ==
-- High military, prestige, and raid ranks: crisp salutes, battlefield awe, legendary deeds, seasoned command.
CL.TITLE_LINES.warlord = {
  hello = {
    honorable = {
      { "emote", "snaps a crisp salute. \"Honor to walk the same road as {titled}.\"", "SALUTE" },
      { "say", "Well met, {titled}. The {title} crest commands deep respect across {home}.", "BOW" },
    },
    boisterous = {
      { "emote", "grins wide at the {title} insignia. \"Ha! Always good to have {titled} in the fight!\"", "CHEER" },
      { "say", "Hail, {titled}! When the {title} banner shows up, the enemy starts sweating!", "SALUTE" },
    },
    mystic = {
      { "emote", "inclines the head with quiet reverence. \"Legends echo wherever {titled} treads.\"", "BOW" },
      { "say", "Greetings, {titled}. Fate itself remembers the deeds behind that {title} name." },
    },
    cunning = {
      { "emote", "eyes the {title} crest with an impressed smirk. \"Well now, {titled} - smart folk stay on your good side.\"", "SALUTE" },
      { "say", "Good seeing {titled} out here; nothing keeps trouble quiet like a famed {title}.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a curt, weathered salute. \"{titled}. A title forged in ash earns my respect.\"", "SALUTE" },
      { "say", "Well met, {titled}. Plenty claim glory, few earn the {title} rank." },
    },
    jovial = {
      { "emote", "waves brightly with an upbeat salute. \"Look who it is - {titled} in the flesh!\"", "WAVE" },
      { "say", "Always a treat crossing paths with {titled}! How fares our famed {title}, {pal}?" },
    },
    spiritual = {
      { "emote", "bows deeply in calm respect. \"May {spirits} honor the path of {titled}.\"", "BOW" },
      { "say", "Peace and strength to {titled}. The {title} mantle weighs heavy and shines bright.", "SALUTE" },
    },
    explorer = {
      { "emote", "snaps a sharp trail salute toward {titled}. \"Well met, {titled}! Seeing the {title} crest out here is thrilling!\"", "SALUTE" },
      { "say", "Greetings, {titled}! Every frontier map carries tales of that {title} banner.", "WAVE" },
    },
    refined = {
      { "emote", "offers a distinguished bow to {titled}. \"An honor, {titled}. The {title} crest commands effortless authority.\"", "BOW" },
      { "say", "Good day, {titled}. Few bear the {title} standard with such poise.", "SALUTE" },
    },
    eccentric = {
      { "emote", "salutes with starry eyes toward {titled}. \"WHOA - {titled} right here! That {title} crest practically glows!\"", "SALUTE" },
      { "say", "Hail, {titled}! Always awesome bumping into a famed {title}!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a thunderous salute to {titled}. \"Hail, {titled}! Glory marches wherever the {title} banner rises!\"", "SALUTE" },
      { "say", "Well met, {titled}! Our steel burns brighter standing beside a true {title}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a curt, weathered salute. \"{titled}. That {title} badge wasn't bought with copper.\"", "SALUTE" },
      { "say", "Well met, {titled}. Good having a real {title} on the road." },
    },
    humble = {
      { "emote", "bows warmly with deep respect. \"Hello, {titled}! What an honor crossing paths with our famed {title}!\"", "BOW" },
      { "say", "Greetings, {titled}! Wishing you calm roads beneath that proud {title} crest.", "WAVE" },
    },
  },
  bye = {
    honorable = {
      { "emote", "renders a sharp parting salute. \"{Farewell}, {titled}. May victory follow your banner.\"", "SALUTE" },
      { "say", "Safe march to {titled}. Carry the {title} honor well on every field.", "BOW" },
    },
    boisterous = {
      { "emote", "waves a bold farewell. \"Go crush another warfront, {titled}! Save us a tale!\"", "WAVE" },
      { "say", "Until next battle, {titled}! Keep that {title} legend roaring loud!", "WAVE" },
    },
    mystic = {
      { "emote", "traces a ward of safe passage. \"Walk in power, {titled}; the stars mark your trail.\"", "BOW" },
      { "say", "{Farewell}, {titled}. May every omen favor the stride of a true {title}." },
    },
    cunning = {
      { "emote", "tips two fingers in a sharp salute. \"Stay lethal, {titled}. Leave a few bounties for the rest of us.\"", "SALUTE" },
      { "say", "See you on the next campaign, {titled}; that {title} name opens every door." },
    },
    grim = {
      { "emote", "offers a brief, firm salute. \"Stay sharp, {titled}. Keep breathing out there.\"", "SALUTE" },
      { "say", "{Farewell}, {titled}. Do not let the {title} banner fall." },
    },
    jovial = {
      { "emote", "waves cheerfully down the road. \"Safe travels, {titled}! Come back with more war stories!\"", "WAVE" },
      { "say", "Catch you soon, {titled}! Keep shining proud with that {title} crest, {pal}!" },
    },
    spiritual = {
      { "emote", "bows softly in farewell. \"May {spirits} shield every step of {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. Walk in serene strength beneath the {title} mantle.", "WAVE" },
    },
    explorer = {
      { "emote", "salutes briskly in parting. \"Safe campaigns, {titled}! May new frontiers yield to the {title} banner!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! Bring back grand tales worthy of that {title} crest!", "WAVE" },
    },
    refined = {
      { "emote", "offers a crisp parting bow. \"Until our next crossing, {titled}. Carry the {title} dignity well.\"", "BOW" },
      { "say", "{Farewell}, {titled}. May every field respect the {title} name.", "SALUTE" },
    },
    eccentric = {
      { "emote", "waves both hands enthusiastically. \"Go dazzle another warfront, {titled}! Keep that {title} legend sizzling!\"", "WAVE" },
      { "say", "Catch you next boss night, {titled}! Save a wild {title} story for later!", "WAVE" },
    },
    zealous = {
      { "emote", "raises a bold farewell salute. \"March invincible, {titled}! Let the {title} standard never bend!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! May every foe tremble before that {title} stride!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives a terse salute. \"Stay standing, {titled}. Hold that {title} line.\"", "SALUTE" },
      { "say", "{Farewell}, {titled}. Keep your blade keen." },
    },
    humble = {
      { "emote", "waves warmly down the trail. \"Safe travels ahead, {titled}! Take good care beneath that proud {title} crest!\"", "WAVE" },
      { "say", "{Farewell}, {titled}! Always an honor sharing the road with you.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows with formal gratitude. \"My deepest thanks to {titled} - true {title} caliber.\"", "BOW" },
      { "say", "I am in your debt, {titled}. Nobility and skill match that {title} rank.", "SALUTE" },
    },
    boisterous = {
      { "emote", "claps loudly in admiration. \"Now THAT is why they call %t {title}! Thanks a ton!\"", "APPLAUD" },
      { "say", "Ha! Nobody backs up a crew like {titled}! Much obliged, {pal}!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head gratefully. \"Power lent with wisdom - my gratitude to {titled}.\"", "BOW" },
      { "say", "Thank you, {titled}. Only a seasoned {title} reads the moment so cleanly.", "THANK" },
    },
    cunning = {
      { "emote", "flashes an appreciative grin. \"Clean save, {titled}. Having a real {title} nearby pays off.\"", "CHUCKLE" },
      { "say", "Much appreciated, {titled}; that {title} reputation is worth every copper.", "THANK" },
    },
    grim = {
      { "emote", "nods once in hard-won respect. \"Solid work, {titled}. You earned that {title} name.\"", "NOD" },
      { "say", "Thanks, {titled}. Glad you were on my side of the line.", "SALUTE" },
    },
    jovial = {
      { "emote", "beams with a lively salute. \"You are a legend, {titled}! Thanks a million, {pal}!\"", "SALUTE" },
      { "say", "Huge thanks to {titled}! That {title} touch makes everything look effortless!", "THANK" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart in reverence. \"May {spirits} repay the grace of {titled}.\"", "BOW" },
      { "say", "My warm thanks, {titled}. True {title} greatness shows in service to others.", "THANK" },
    },
    explorer = {
      { "emote", "salutes with bright gratitude. \"Much obliged, {titled}! Textbook {title} command right there!\"", "SALUTE" },
      { "say", "Big thanks, {titled}! That {title} instinct saved the whole march!", "THANK" },
    },
    refined = {
      { "emote", "bows with crisp appreciation. \"My sincerest thanks, {titled}. Execution truly worthy of the {title} rank.\"", "BOW" },
      { "say", "Thank you, {titled}. Poise and precision honor the {title} name.", "THANK" },
    },
    eccentric = {
      { "emote", "claps rapidly with starry delight. \"WHOA! Legendary {title} save! Thanks a million, {titled}!\"", "APPLAUD" },
      { "say", "Huge thanks, {titled}! Nobody pulls off a rescue like our star {title}!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a fervent salute of thanks. \"Glorious aid, {titled}! That is why {folk} hail the {title} banner!\"", "SALUTE" },
      { "say", "My deepest thanks, {titled}! True {title} valor shines brightest in action!", "THANK" },
    },
    grizzled = {
      { "emote", "nods firmly in respect. \"Clean save, {titled}. Earned that {title} crest. Thanks.\"", "NOD" },
      { "say", "Thanks, {titled}. Solid backup from a real {title}.", "THANK" },
    },
    humble = {
      { "emote", "bows gratefully with a warm smile. \"Thank you so much, {titled}! It means everything when a great {title} lends a hand!\"", "BOW" },
      { "say", "I truly appreciate your kindness, {titled}! Thank you!", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "salutes with steady pride. \"An honor to serve beside {titled}.\"", "SALUTE" },
      { "say", "Think nothing of it, {titled}. Supporting a famed {title} is my privilege.", "BOW" },
    },
    boisterous = {
      { "emote", "laughs heartily and waves it off. \"Anytime for {titled}! Us legends stick together!\"", "LAUGH" },
      { "say", "No trouble at all, {titled}! Keep that {title} banner flying high!" },
    },
    mystic = {
      { "emote", "offers a calm nod. \"Gladly given to {titled}; great destinies deserve steady aid.\"", "BOW" },
      { "say", "No thanks needed, {titled}. A true {title} repays the realm tenfold." },
    },
    cunning = {
      { "emote", "winks smoothly. \"Consider it a favor banked with {titled} - smart business.\"", "CHUCKLE" },
      { "say", "Anytime, {titled}. Keeping a famed {title} happy never hurts the odds." },
    },
    grim = {
      { "emote", "gives a curt nod. \"No need, {titled}. Just keep hitting hard.\"", "NOD" },
      { "say", "Forget it, {titled}. A proven {title} earns the backup." },
    },
    jovial = {
      { "emote", "grins brightly with a friendly nod. \"Happy to help {titled} anytime, {pal}!\"", "NOD" },
      { "say", "My pleasure, {titled}! Always fun lending a hand to our famed {title}!" },
    },
    spiritual = {
      { "emote", "bows with serene warmth. \"What {spirits} grant me, I gladly share with {titled}.\"", "BOW" },
      { "say", "Be at peace, {titled}. It is an honor to aid the {title} path." },
    },
    explorer = {
      { "emote", "grins and salutes briskly. \"Anytime, {titled}! Proud to scout alongside a famed {title}!\"", "SALUTE" },
      { "say", "You are welcome, {titled}! Keep that {title} banner blazing ahead!" },
    },
    refined = {
      { "emote", "offers a poised, courteous bow. \"Think nothing of it, {titled}. Assisting one of {title} caliber is a pleasure.\"", "BOW" },
      { "say", "Quite welcome, {titled}. Always glad to support the {title} standard." },
    },
    eccentric = {
      { "emote", "waves cheerfully with a wide grin. \"Anytime at all, {titled}! Backing up our {title} legend is super fun!\"", "CHEER" },
      { "say", "No problem, {titled}! Put my small assist in the {title} highlight reel!" },
    },
    zealous = {
      { "emote", "salutes with blazing pride. \"My honor to stand beside {titled}! Forward for the {title} standard!\"", "SALUTE" },
      { "say", "Gladly given, {titled}! Supporting a mighty {title} strengthens us all!" },
    },
    grizzled = {
      { "emote", "gives a brief nod. \"Forget it, {titled}. Proven {title} earns the cover.\"", "NOD" },
      { "say", "Don't mention it, {titled}. Keep hitting hard." },
    },
    humble = {
      { "emote", "smiles warmly and bows gently. \"Oh, you are so welcome, {titled}! Always an honor to help our famed {title}!\"", "BOW" },
      { "say", "My pleasure entirely, {titled}! Happy to lend a hand anytime." },
    },
  },
  grats = {
    honorable = {
      { "emote", "snaps a proud salute. \"Another triumph worthy of {titled}! Well earned!\"", "SALUTE" },
      { "say", "Congratulations to {titled}! The {title} legend grows brighter still!", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "raises a cheer that shakes the rafters. \"WOOHOO! {titled} strikes gold again!\"", "CHEER" },
      { "say", "Hail to {titled}! Nobody racks up glory quite like our famed {title}!", "APPLAUD" },
    },
    mystic = {
      { "emote", "applauds softly as sparks dance. \"Another star crowned for {titled}. Well achieved.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}. Even the {title} chronicle gains a new chapter today." },
    },
    cunning = {
      { "emote", "claps twice with a sly grin. \"Show-off, {titled}! Save some glory for the rest of {home}!\"", "APPLAUD" },
      { "say", "Grats, {titled}! Adding more luster to that {title} crest - nicely played!", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a firm nod of approval. \"Well earned, {titled}. Worthy of the {title} name.\"", "NOD" },
      { "say", "Solid victory, {titled}. You live up to that {title} rank.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "cheers happily and applauds. \"Hooray for {titled}! Keep stacking those legendary wins!\"", "CHEER" },
      { "say", "Big grats, {titled}! That {title} crown looks even shinier today, {pal}!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "lifts open palms in joyful praise. \"Praise {spirits} for the triumph of {titled}!\"", "CHEER" },
      { "say", "Blessings and congratulations to {titled}, worthy bearer of the {title} name.", "BOW" },
    },
    explorer = {
      { "emote", "cheers and raises a salute. \"Another legendary summit claimed by {titled}! Well earned!\"", "CHEER" },
      { "say", "Huge grats, {titled}! Adding fresh glory to that famed {title} name!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds with crisp distinction. \"A triumphant achievement, {titled}. Truly fitting of the {title} station.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}. Another jewel set smoothly into the {title} crown.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "cheers wildly and claps fast. \"BOOM! {titled} strikes legendary gold again! Grats to our star {title}!\"", "CHEER" },
      { "say", "Massive grats, {titled}! That {title} trophy shelf must be bursting!", "APPLAUD" },
    },
    zealous = {
      { "emote", "snaps a triumphant salute. \"Glorious conquest, {titled}! All {home} rings with {title} victory!\"", "SALUTE" },
      { "say", "Congratulations, {titled}! Let that triumph echo across every battlefront!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "gives a firm nod of approval. \"Hard-earned win, {titled}. Fits that {title} badge.\"", "NOD" },
      { "say", "Grats, {titled}. Solid triumph.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "claps warmly with bright cheer. \"Huge congratulations, {titled}! So wonderful seeing our {title} shine!\"", "APPLAUD" },
      { "say", "Hooray for you, {titled}! Wishing you endless joy with that {title} win!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "salutes with firm conviction. \"Fortune and steel to {titled}. Claim the day!\"", "SALUTE" },
      { "say", "May glory ride beside {titled} and honor the {title} crest.", "BOW" },
    },
    boisterous = {
      { "emote", "pumps a fist with a roaring grin. \"Go tear the roof off, {titled}! Luck to the {title} banner!\"", "CHEER" },
      { "say", "May every chest burst with spoils for {titled}! Show them true {title} thunder!", "NOD" },
    },
    mystic = {
      { "emote", "whispers a charm of fortune. \"May the threads of fate align behind {titled}.\"", "NOD" },
      { "say", "Good fortune to {titled}. Great omens answer the call of a famed {title}.", "NOD" },
    },
    cunning = {
      { "emote", "flips a lucky silver coin with a grin. \"Odds look stacked in favor of {titled}. Go collect!\"", "CHUCKLE" },
      { "say", "Best of luck, {titled}. With that {title} grit, the loot barely stands a chance.", "NOD" },
    },
    grim = {
      { "emote", "nods once with steady gaze. \"May your edge hold and your foes drop, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Let the {title} name speak first.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Fingers crossed for {titled}! Go snag the shiny loot, {pal}!\"", "CHEER" },
      { "say", "Wishing sky-high rolls to {titled}! Bring back another {title} triumph!", "NOD" },
    },
    spiritual = {
      { "emote", "folds both hands in quiet prayer. \"May {spirits} watch the road and bless the hand of {titled}.\"", "BOW" },
      { "say", "Go in the favor of {spirits}, {titled}; may peace and fortune guard your {title} quest.", "NOD" },
    },
    explorer = {
      { "emote", "salutes brightly toward the horizon. \"Fair winds and rich spoils to {titled}! Conquer the unknown!\"", "SALUTE" },
      { "say", "Best of luck, {titled}! May every chest open grand for our famed {title}!", "NOD" },
    },
    refined = {
      { "emote", "offers a poised bow of goodwill. \"May fortune match your distinguished bearing, {titled}.\"", "BOW" },
      { "say", "Wishing flawless rolls and splendid spoils to {titled}.", "NOD" },
    },
    eccentric = {
      { "emote", "waves lucky sparkles happily. \"Sending turbo-charged loot luck to {titled}! Go dazzle 'em, {title}!\"", "CHEER" },
      { "say", "Good luck, {titled}! May every boss drop its rarest shiny for our {title}!", "NOD" },
    },
    zealous = {
      { "emote", "raises a bold fist in salute. \"Fortune and thunder to {titled}! Break every line beneath the {title} banner!\"", "SALUTE" },
      { "say", "May glory crown every strike of {titled} today!", "NOD" },
    },
    grizzled = {
      { "emote", "nods once with steady gaze. \"May your flasks hold and your drops land, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Make that {title} name count.", "NOD" },
    },
    humble = {
      { "emote", "waves warmly for good fortune. \"Wishing the very best luck to {titled} today! Cheering for our {title}!\"", "WAVE" },
      { "say", "Best of luck on your campaign, {titled}! Hope every roll shines bright!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "gestures respectfully toward camp. \"Even {titled} deserves a breather before the next clash.\"", "NOD" },
      { "say", "Take a moment to mend and drink, {titled}; a wise {title} paces the campaign." },
    },
    boisterous = {
      { "emote", "grins and gestures to the campfire. \"Pull up a log, {titled}! Even a famed {title} needs snacks!\"", "LAUGH" },
      { "say", "Rest those battle boots, {titled}! Recharge that {title} fury for the next pull!", "CHEER" },
    },
    mystic = {
      { "emote", "lowers the gaze in quiet stillness. \"Let the ley lines steady around {titled} for a spell.\"" },
      { "say", "Pause and gather strength, {titled}; even the fiercest {title} honors the quiet breath." },
    },
    cunning = {
      { "emote", "leans back with a relaxed smirk. \"Smart time to catch our breath, {titled} - no heroics on an empty tank.\"", "CHUCKLE" },
      { "say", "Quick breather, {titled}. Patch the armor and let that {title} reputation cool off." },
    },
    grim = {
      { "emote", "checks straps with a curt nod. \"Rest a minute, {titled}. The next fight will not wait long.\"", "NOD" },
      { "say", "Drink up and sharpen steel, {titled}. Keep that {title} edge keen." },
    },
    jovial = {
      { "emote", "waves cheerfully toward a seat. \"Snack break time, {titled}! Even our famed {title} gets hungry!\"", "WAVE" },
      { "say", "Take a cozy breather, {titled}! Swap a grand {title} tale while we top off, {pal}!" },
    },
    spiritual = {
      { "emote", "bows gently toward the fire. \"Rest in calm gratitude, {titled}; let {spirits} restore your vigor.\"", "BOW" },
      { "say", "Pause beside the hearth, {titled}. Stillness renews the heart of a true {title}." },
    },
    explorer = {
      { "emote", "unrolls a map beside the campfire. \"Good breather, {titled}! Even a famed {title} refuels before the next push!\"", "NOD" },
      { "say", "Catch your breath, {titled}; smart pacing wins long {title} campaigns." },
    },
    refined = {
      { "emote", "gestures courteously toward the hearth. \"Do take a composed pause, {titled}. Grand campaigns require measured rest.\"", "BOW" },
      { "say", "Refresh yourself at leisure, {titled}; poise endures through proper pacing." },
    },
    eccentric = {
      { "emote", "perches happily by the fire. \"Snack intermission for {titled}! Even mega {title} legends need toasted bread!\"", "CHEER" },
      { "say", "Take five, {titled}! Recharge that awesome {title} sparkle before the pull!" },
    },
    zealous = {
      { "emote", "nods firmly toward the campfire. \"Mend steel and gather fire, {titled}! Then we surge onward!\"", "NOD" },
      { "say", "Brief halt, {titled}; renew your fury beneath the {title} standard!" },
    },
    grizzled = {
      { "emote", "checks bandages with a brief nod. \"Rest a minute, {titled}. Next fight won't wait.\"", "NOD" },
      { "say", "Drink up and top off, {titled}. Stay sharp." },
    },
    humble = {
      { "emote", "smiles warmly beside the embers. \"Please take a cozy breather, {titled} - you have more than earned a quiet moment!\"", "NOD" },
      { "say", "Rest comfortable by the fire, {titled}; no rush at all." },
    },
  },
  onward = {
    honorable = {
      { "emote", "snaps a sharp salute and faces forward. \"Lead the charge, {titled} - we march behind the {title} banner!\"", "SALUTE" },
      { "say", "Forward with {titled}! Honor and steel follow a proven {title}!", "CHEER" },
    },
    boisterous = {
      { "emote", "lets out a battle cheer. \"Follow {titled}! Let's unleash some {title} thunder!\"", "CHEER" },
      { "say", "Onward, crew! With {titled} up front, nothing on this map survives!", "SALUTE" },
    },
    mystic = {
      { "emote", "raises a glowing hand toward the horizon. \"The path opens before {titled}; let us stride forth.\"" },
      { "say", "Onward alongside {titled}. Destiny moves swiftly where a famed {title} leads." },
    },
    cunning = {
      { "emote", "grins and gestures ahead. \"After you, {titled} - let that {title} aura soak the first hit!\"", "CHUCKLE" },
      { "say", "Move out with {titled}! Follow the {title} lead and pocket the spoils." },
    },
    grim = {
      { "emote", "readies weapons with a firm nod. \"Point the way, {titled}. We finish what we start.\"", "SALUTE" },
      { "say", "March on, {titled}. Time to show them why %t holds the {title} rank." },
    },
    jovial = {
      { "emote", "hops forward with a bright salute. \"Lead on, {titled}! Adventure is calling our famed {title}!\"", "CHEER" },
      { "say", "Let us roll, {titled}! Nothing beats charging ahead with {pal} and that {title} spark!" },
    },
    spiritual = {
      { "emote", "lifts a steady blessing for the march. \"Step forward in faith, {titled}; {spirits} ride with us.\"", "BOW" },
      { "say", "Onward together with {titled}. May {spirits} clear the road before the {title} stride." },
    },
    explorer = {
      { "emote", "points boldly down the open trail. \"Lead the expedition, {titled}! We march behind the {title} crest!\"", "SALUTE" },
      { "say", "Forward with {titled}! New triumphs wait ahead for our {title}!", "CHEER" },
    },
    refined = {
      { "emote", "gestures crisply toward the road ahead. \"After you, {titled}. Let us advance in proper {title} order.\"", "SALUTE" },
      { "say", "Onward beside {titled}; distinction leads the finest marches." },
    },
    eccentric = {
      { "emote", "bounces forward saluting brightly. \"ZOOM TIME! Follow {titled} - let's unleash some {title} fireworks!\"", "CHEER" },
      { "say", "Off we roll with {titled}! Adventure loves a bold {title} charge!" },
    },
    zealous = {
      { "emote", "raises a blazing salute toward the front. \"Charge behind {titled}! Let the {title} banner break every foe!\"", "SALUTE" },
      { "say", "Forward to glory with {titled}! Nothing halts our {title} vanguard!", "CHEER" },
    },
    grizzled = {
      { "emote", "checks steel and nods ahead. \"Point the way, {titled}. Let's get it done.\"", "SALUTE" },
      { "say", "March on, {titled}. Show them why that {title} rank holds." },
    },
    humble = {
      { "emote", "steps forward with warm encouragement. \"Right behind you, {titled}! Ready to follow our {title} onward!\"", "WAVE" },
      { "say", "Let us head out together, {titled}! Wishing us a smooth march ahead." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "renders a grand salute. \"Welcome to the ranks, {titled}! The {title} name brings us great honor.\"", "SALUTE" },
      { "say", "Proud to welcome {titled} beneath our banner! A famed {title} strengthens us all.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers loudly and claps. \"WHOA! {titled} just joined the hall! Pour the good ale!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Having a real {title} in the party makes every raid twice as wild!", "APPLAUD" },
    },
    mystic = {
      { "emote", "bows with quiet delight. \"A bright omen brings {titled} into our circle. Welcome.\"", "BOW" },
      { "say", "Welcome among us, {titled}. The threads of {home} grow stronger with that {title} presence." },
    },
    cunning = {
      { "emote", "applauds with a pleased smirk. \"Smart invite - welcome, {titled}. That {title} badge raises our odds.\"", "APPLAUD" },
      { "say", "Welcome in, {titled}! Always nice adding a proven {title} to the lineup.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a solid salute of welcome. \"Welcome, {titled}. Good to have {title} steel in our line.\"", "SALUTE" },
      { "say", "Glad to have {titled} with us. Grab a spot by the fire and hold the line." },
    },
    jovial = {
      { "emote", "waves warmly and cheers. \"Welcome home, {titled}! So thrilled to have our famed {title} here!\"", "CHEER" },
      { "say", "Big warm welcome to {titled}! Pull up a chair and make yourself cozy, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows in heartfelt greeting. \"Welcome to our hearth, {titled}. May {spirits} bless your stay.\"", "BOW" },
      { "say", "Peace and welcome to {titled}. Our hall is richer for the {title} spirit you bring." },
    },
    explorer = {
      { "emote", "salutes with wide delight. \"Welcome aboard, {titled}! Having a famed {title} join our expeditions is huge!\"", "SALUTE" },
      { "say", "Welcome to the group, {titled}! Proud to march beside that {title} crest!", "CHEER" },
    },
    refined = {
      { "emote", "bows with distinguished hospitality. \"Welcome to our hall, {titled}. The {title} prestige elevates our entire company.\"", "BOW" },
      { "say", "Delighted to welcome {titled} among us; our banner gleams brighter already." },
    },
    eccentric = {
      { "emote", "cheers and claps wildly. \"WHOA! {titled} just joined the party! Break out the fancy {title} mugs!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Tonight's run just got ten times more legendary!", "APPLAUD" },
    },
    zealous = {
      { "emote", "snaps a thunderous salute of welcome. \"Welcome beneath our banner, {titled}! A true {title} fortifies every heart here!\"", "SALUTE" },
      { "say", "Hail and welcome, {titled}! Together our warband conquers all!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a firm salute of welcome. \"Welcome in, {titled}. Good having {title} steel on the run.\"", "SALUTE" },
      { "say", "Glad to have {titled} aboard. Hold a seat at the front." },
    },
    humble = {
      { "emote", "waves warmly with a bright smile. \"Welcome to our family, {titled}! We are so honored to have our {title} join us!\"", "WAVE" },
      { "say", "Warmest welcome, {titled}! Make yourself completely at home here!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "weaves a crisp ward with a salute. \"Strength to {titled} - fit for the {title} vanguard.\"", "SALUTE" },
      { "say", "May this boon serve {titled} well and guard the {title} banner.", "BOW" },
    },
    boisterous = {
      { "emote", "grins wide as magic sparks. \"Powering up {titled}! Now watch that {title} wreck shop!\"", "CHEER" },
      { "say", "Fresh battle power for {titled}! Go make that {title} crest proud, {pal}!" },
    },
    mystic = {
      { "emote", "channels a serene sigil toward %t. \"A refined ward for {titled}, tuned to the {title} aura.\"" },
      { "say", "Receive this charm, {titled}; may its weave bolster every {title} strike." },
    },
    cunning = {
      { "emote", "flicks a neat enchantment with a wink. \"Extra edge for {titled} - gotta protect our star {title}.\"", "CHUCKLE" },
      { "say", "Topped you off, {titled}. Make that {title} investment shine out there." },
    },
    grim = {
      { "emote", "places a steady ward with a nod. \"Stay standing, {titled}. Put this boost to work.\"", "NOD" },
      { "say", "Ward is up on {titled}. Go earn that {title} name all over again." },
    },
    jovial = {
      { "emote", "sends a bright sparkle with a cheerful wave. \"Fresh buff for {titled}! Shine bright out there, {pal}!\"", "WAVE" },
      { "say", "All buffed up, {titled}! Nothing stops a well-warded {title}!" },
    },
    spiritual = {
      { "emote", "raises a gentle blessing. \"May {spirits} fortify the heart and shield of {titled}.\"", "BOW" },
      { "say", "Receive the grace of {spirits}, {titled}, to sustain the {title} path." },
    },
    explorer = {
      { "emote", "casts a crisp expedition ward onto %t. \"Fresh trail boost for {titled}! Keep that {title} crest gleaming!\"", "SALUTE" },
      { "say", "All topped up for the front, {titled} - go blaze the trail!" },
    },
    refined = {
      { "emote", "bestows an impeccable ward with a bow. \"Finest polish for {titled}, befitting the {title} station.\"", "BOW" },
      { "say", "Accept this refined enchantment, {titled}; excellence deserves crisp backing." },
    },
    eccentric = {
      { "emote", "zaps dazzling sparkles onto %t. \"TURBO SPARKLE BOOST FOR {titled}! Watch our {title} light up the room!\"", "CHEER" },
      { "say", "Supercharged and glowing, {titled}! Go give 'em some {title} thunder!" },
    },
    zealous = {
      { "emote", "seals a fierce battle ward with a salute. \"Fortified for triumph, {titled}! Let no foe breach the {title} guard!\"", "SALUTE" },
      { "say", "Bear this fiery blessing, {titled}, and shatter the enemy line!" },
    },
    grizzled = {
      { "emote", "drops a sturdy ward with a curt nod. \"Ward up, {titled}. Keep swinging.\"", "NOD" },
      { "say", "Topped off, {titled}. Put that {title} strength to work." },
    },
    humble = {
      { "emote", "places a gentle, warm blessing onto %t. \"Here is a fresh ward for you, {titled} - stay safe out there!\"", "WAVE" },
      { "say", "All covered with a fresh blessing, {titled}! Glad to back up our {title}." },
    },
  },
}

-- ================================================================ SOLDIER ==
-- Junior and mid-rank military, guard, and frontline titles: camaraderie, earned stripes, steady shield-wall respect.
CL.TITLE_LINES.soldier = {
  hello = {
    honorable = {
      { "emote", "offers a crisp frontline salute. \"Well met, {titled}. Good to see the {title} ranks holding strong.\"", "SALUTE" },
      { "say", "Greetings, {titled}. Every shield-wall in {home} rests on dependable {title} grit.", "BOW" },
    },
    boisterous = {
      { "emote", "claps a hearty greeting at the {title} badge. \"Hey there, {titled}! Ready to trade blows on the front?\"", "WAVE" },
      { "say", "Hail, {titled}! Always glad to spot a battle-ready {title} in the squad!", "CHEER" },
    },
    mystic = {
      { "emote", "nods in quiet greeting. \"Steady resolve marks the stride of {titled}. Well met.\"", "BOW" },
      { "say", "Greetings, {titled}. Discipline shapes the {title} oath like runes in iron." },
    },
    cunning = {
      { "emote", "tips two fingers to the brow. \"Looking sharp, {titled}. Nice to have {title} muscle nearby.\"", "SALUTE" },
      { "say", "Hey there, {titled}. Frontline {title} eyes spot ambushes before they spring.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a curt nod to the {title} insignia. \"{titled}. Good to see a real soldier on watch.\"", "SALUTE" },
      { "say", "Well met, {titled}. Boots muddy and steel ready - just how a proud {title} should be." },
    },
    jovial = {
      { "emote", "waves cheerfully with a playful salute. \"Reporting in, {titled}! How is duty treating our {title}?\"", "WAVE" },
      { "say", "Good to see you, {titled}! Always feels safer with a friendly {title} around, {pal}!" },
    },
    spiritual = {
      { "emote", "raises an open palm in serene greeting. \"Peace to your watch, {titled}. May {spirits} guard you.\"", "BOW" },
      { "say", "Greetings, {titled}. Humble vigilance is the true strength behind the {title} badge.", "WAVE" },
    },
    explorer = {
      { "emote", "offers a brisk scout's salute. \"Well met, {titled}! Good seeing dependable {title} boots on patrol!\"", "SALUTE" },
      { "say", "Greetings, {titled}! Frontline {title} patrols keep every trail in {land} safe.", "WAVE" },
    },
    refined = {
      { "emote", "inclines the head with crisp respect. \"Good day, {titled}. Smart bearing for the {title} ranks.\"", "BOW" },
      { "say", "Well met, {titled}. Good discipline shows clearly in a polished {title}.", "SALUTE" },
    },
    eccentric = {
      { "emote", "snaps a bouncy salute with a grin. \"Reporting in, {titled}! Shiny {title} stripes looking sharp today!\"", "SALUTE" },
      { "say", "Hey there, {titled}! Always feels extra lively patrolling beside our {title}!", "CHEER" },
    },
    zealous = {
      { "emote", "salutes sharply at the {title} insignia. \"Hail, {titled}! Stalwart {title} shields hold our frontier unbroken!\"", "SALUTE" },
      { "say", "Well met, {titled}! Stand fierce on watch and honor the {title} ranks!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a curt frontline salute. \"{titled}. Good to see a real {title} on watch.\"", "SALUTE" },
      { "say", "Well met, {titled}. Boots dusty, gear tight - proper {title} form." },
    },
    humble = {
      { "emote", "smiles warmly and salutes. \"Hello, {titled}! Thank you for keeping our roads safe in the {title} ranks!\"", "WAVE" },
      { "say", "Greetings, {titled}! Always reassuring spotting a kind {title} on patrol.", "BOW" },
    },
  },
  bye = {
    honorable = {
      { "emote", "snaps a tidy parting salute. \"Hold the line well, {titled}. {Farewell}.\"", "SALUTE" },
      { "say", "Safe patrol to {titled}. Carry those {title} stripes with pride.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves big as they part ways. \"Go show them that {title} punch, {titled}! Catch you at the tavern!\"", "WAVE" },
      { "say", "See you on the next skirmish, {titled}! Keep racking up those {title} stripes!", "WAVE" },
    },
    mystic = {
      { "emote", "traces a quiet warding sign. \"May calm roads meet the patrol of {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. Walk steady; the {title} path still has far to climb." },
    },
    cunning = {
      { "emote", "flashes a quick salute and grin. \"Stay frosty on watch, {titled}. Keep your armor cheap to fix.\"", "SALUTE" },
      { "say", "Catch you down the trail, {titled}; leave the shiny spoils for us clever folk." },
    },
    grim = {
      { "emote", "offers a terse farewell salute. \"Keep your guard up, {titled}. Watch the flanks.\"", "SALUTE" },
      { "say", "{Farewell}, {titled}. Come back from the line with all your gear intact." },
    },
    jovial = {
      { "emote", "waves warmly down the road. \"Safe marching, {titled}! Save me a bunk at camp, {pal}!\"", "WAVE" },
      { "say", "See you soon, {titled}! Keep polishing those proud {title} boots!" },
    },
    spiritual = {
      { "emote", "bows softly in farewell. \"May {spirits} watch over the camp and steps of {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. May serenity steady your {title} duty until we meet again.", "WAVE" },
    },
    explorer = {
      { "emote", "salutes crisply toward the road. \"Safe patrol, {titled}! Keep mapping the frontier in {title} style!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! Watch the ridges and carry those {title} stripes proud!", "WAVE" },
    },
    refined = {
      { "emote", "offers a tidy parting salute. \"Good watch, {titled}. Maintain that commendable {title} composure.\"", "SALUTE" },
      { "say", "{Farewell}, {titled}. Until our patrols cross paths once more.", "BOW" },
    },
    eccentric = {
      { "emote", "waves cheerfully down the barracks road. \"Off to patrol, {titled}! Keep polishing those snazzy {title} stripes!\"", "WAVE" },
      { "say", "Catch you after watch, {titled}! Bring back a wild {title} skirmish tale!", "WAVE" },
    },
    zealous = {
      { "emote", "snaps a bold farewell salute. \"Hold your post unbroken, {titled}! Glory to the {title} ranks!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! Strike sharp and earn your next stripe!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives a short parting nod. \"Stay alert on patrol, {titled}. Watch the flanks.\"", "NOD" },
      { "say", "{Farewell}, {titled}. Come back with your shield whole." },
    },
    humble = {
      { "emote", "waves kindly down the trail. \"Safe patrol out there, {titled}! Take good care of yourself on watch!\"", "WAVE" },
      { "say", "{Farewell}, {titled}! Wishing you a quiet, smooth shift ahead.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "salutes with genuine gratitude. \"Well stood, {titled}. That was textbook {title} discipline.\"", "SALUTE" },
      { "say", "My sincere thanks, {titled}. You hold the {title} standard high.", "THANK" },
    },
    boisterous = {
      { "emote", "cheers and claps heartily. \"Way to have my back, {titled}! Proper {title} grit right there!\"", "APPLAUD" },
      { "say", "Ha! Give {titled} a promotion already! Thanks a bunch, {pal}!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head in calm thanks. \"Timely aid from {titled} - steady as a shield wall.\"", "BOW" },
      { "say", "Thank you, {titled}. Quiet reliability shines bright in every true {title}.", "THANK" },
    },
    cunning = {
      { "emote", "gives a crisp approving wink. \"Smooth backup, {titled}. Worth every stripe on that {title} tabard.\"", "CHUCKLE" },
      { "say", "Much obliged, {titled}; I owe our sharp {title} a round back in {home}.", "THANK" },
    },
    grim = {
      { "emote", "nods once with quiet respect. \"You held your post, {titled}. Thanks.\"", "NOD" },
      { "say", "Appreciate the backup, {titled}. Good soldiering.", "SALUTE" },
    },
    jovial = {
      { "emote", "grins brightly and salutes. \"You saved the day, {titled}! Best {title} in {home}, hands down!\"", "SALUTE" },
      { "say", "Big thanks, {titled}! Having a helpful {title} nearby makes every trip easier!", "THANK" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart warmly. \"May {spirits} bless the willing hands of {titled}.\"", "BOW" },
      { "say", "Thank you kindly, {titled}. Steadfast care honors the {title} calling.", "THANK" },
    },
    explorer = {
      { "emote", "salutes briskly in gratitude. \"Much obliged, {titled}! Dependable {title} backup saves every scout!\"", "SALUTE" },
      { "say", "Thank you, {titled}! You wear those {title} stripes with real skill!", "THANK" },
    },
    refined = {
      { "emote", "bows neatly in appreciation. \"My sincere thanks, {titled}. Most disciplined {title} assistance.\"", "BOW" },
      { "say", "Thank you, {titled}; crisp frontline reliability is always admirable.", "THANK" },
    },
    eccentric = {
      { "emote", "claps eagerly and salutes. \"NICE SAVE, {titled}! Give our trusty {title} a shiny medal!\"", "APPLAUD" },
      { "say", "Big thanks, {titled}! Frontline {title} hustle to the rescue!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a proud salute of gratitude. \"Stalwart backup, {titled}! That is true {title} discipline under fire!\"", "SALUTE" },
      { "say", "My thanks, {titled}! Your steadfast shield strengthens our whole rank!", "THANK" },
    },
    grizzled = {
      { "emote", "nods once with quiet respect. \"Held your corner, {titled}. Good soldiering. Thanks.\"", "NOD" },
      { "say", "Thanks, {titled}. Reliable {title} hands.", "THANK" },
    },
    humble = {
      { "emote", "smiles warmly and salutes. \"Thank you so much, {titled}! Always so grateful having a steady {title} nearby!\"", "BOW" },
      { "say", "I really appreciate that backup, {titled}! Thank you kindly!", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "returns a firm salute. \"Gladly done, {titled}. Soldiers watch out for one another.\"", "SALUTE" },
      { "say", "Think nothing of it, {titled}; keeping a good {title} standing is common duty.", "NOD" },
    },
    boisterous = {
      { "emote", "grins wide and laughs. \"Anytime, {titled}! Frontline buddies never leave a good {title} hanging!\"", "LAUGH" },
      { "say", "No sweat, {titled}! Just pass the favor down the line, {pal}!" },
    },
    mystic = {
      { "emote", "nods serenely. \"No thanks required, {titled}; unity strengthens every rank.\"", "BOW" },
      { "say", "Freely given, {titled}. May your {title} watch stay clear and unbroken." },
    },
    cunning = {
      { "emote", "winks lightly. \"Don't mention it, {titled} - just remember me when you grab the next promotion!\"", "CHUCKLE" },
      { "say", "Anytime, {titled}. Keeping a reliable {title} in fighting trim is good strategy." },
    },
    grim = {
      { "emote", "gives a short nod. \"Forget it, {titled}. We cover our own on the line.\"", "NOD" },
      { "say", "No need for thanks, {titled}. Stay sharp and hold the flank." },
    },
    jovial = {
      { "emote", "nods it off with a bright grin. \"Happy to pitch in, {titled}! Always got your back, {pal}!\"", "NOD" },
      { "say", "You bet, {titled}! Team spirit keeps every {title} marching strong!" },
    },
    spiritual = {
      { "emote", "bows gently. \"Be at ease, {titled}; sharing strength is the way of {spirits}.\"", "BOW" },
      { "say", "You are welcome, {titled}. May your {title} stride stay light and steady." },
    },
    explorer = {
      { "emote", "grins and salutes casually. \"Anytime, {titled}! Scouts and {title} patrols always look out for each other!\"", "SALUTE" },
      { "say", "You are welcome, {titled}! Keep holding the trail steady!" },
    },
    refined = {
      { "emote", "inclines the head politely. \"Think nothing of it, {titled}. Proper comradeship between disciplined ranks.\"", "NOD" },
      { "say", "Quite welcome, {titled}; happy to keep a dependable {title} in fine trim." },
    },
    eccentric = {
      { "emote", "nods cheerfully with a grin. \"No sweat, {titled}! Gotta keep our favorite {title} bouncing strong!\"", "NOD" },
      { "say", "Anytime at all, {titled}! Just save me a front-row spot next skirmish!" },
    },
    zealous = {
      { "emote", "salutes firmly. \"Gladly done, {titled}! Shield-wall comrades never leave any {title} standing alone!\"", "SALUTE" },
      { "say", "No thanks needed, {titled}! Keep marching fierce for {folk}!" },
    },
    grizzled = {
      { "emote", "gives a curt nod. \"Forget it, {titled}. Frontline covers frontline.\"", "NOD" },
      { "say", "Don't mention it, {titled}. Stay sharp on watch." },
    },
    humble = {
      { "emote", "smiles warmly and waves it off. \"Oh, you are very welcome, {titled}! Happy to back up our hardworking {title} anytime!\"", "BOW" },
      { "say", "Always glad to help out, {titled}! Take good care on patrol." },
    },
  },
  grats = {
    honorable = {
      { "emote", "snaps a sharp salute. \"Well earned, {titled}! A victory that honors those {title} stripes!\"", "SALUTE" },
      { "say", "Congratulations, {titled}! Keep climbing - higher honors wait ahead!", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "lets out a hearty cheer and claps. \"WOO! Look at {titled} charging up the ranks!\"", "CHEER" },
      { "say", "Way to go, {titled}! That {title} hustle is paying off big time!", "APPLAUD" },
    },
    mystic = {
      { "emote", "applauds softly with a warm nod. \"A strong step forward for {titled}. Well achieved.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}. Your {title} resolve shines clearer with every trial." },
    },
    cunning = {
      { "emote", "claps twice with a sly grin. \"Nice score, {titled}! Climbing fast with that {title} grit.\"", "APPLAUD" },
      { "say", "Grats, {titled}! Keep stacking wins like that and they'll hand you command.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a firm nod of approval. \"Solid milestone, {titled}. Earned the hard way.\"", "NOD" },
      { "say", "Well done, {titled}. Good steel and steady nerve always win out.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "cheers happily with a bright wave. \"Hooray for {titled}! Proud day for our favorite {title}!\"", "CHEER" },
      { "say", "Big grats, {titled}! You earned a double mug at the tavern tonight, {pal}!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "raises both palms in joyful praise. \"Praise {spirits} for the growth and win of {titled}!\"", "CHEER" },
      { "say", "Congratulations, {titled}. May every milestone deepen your {title} wisdom.", "BOW" },
    },
    explorer = {
      { "emote", "cheers and raises a crisp salute. \"Awesome climb, {titled}! That win shines bright on those {title} stripes!\"", "CHEER" },
      { "say", "Big grats, {titled}! Next stop, even higher ranks!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds neatly for {titled}. \"Commendable milestone, {titled}. You carry the {title} honor well.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}; steady discipline always earns distinction.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "cheers and claps happily. \"WOOHOO! {titled} crushed it! Polish those shiny {title} stripes!\"", "CHEER" },
      { "say", "Huge grats, {titled}! Promotion parade starts right here!", "APPLAUD" },
    },
    zealous = {
      { "emote", "snaps a fierce salute. \"Well earned, {titled}! Every triumph lifts the proud {title} ranks!\"", "SALUTE" },
      { "say", "Congratulations, {titled}! March onward to even greater glory!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "gives a firm nod of respect. \"Solid milestone, {titled}. Earned clean.\"", "NOD" },
      { "say", "Grats, {titled}. Good hustle on the front.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "claps warmly with a happy grin. \"Congratulations, {titled}! So proud to see our hardworking {title} win big!\"", "APPLAUD" },
      { "say", "Hooray for you, {titled}! Wishing you many more bright milestones!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "salutes steadily. \"Fair odds and firm steel to {titled}. Hold the {title} line proud.\"", "SALUTE" },
      { "say", "Good fortune on your sortie, {titled}. Fight clean and return victorious.", "NOD" },
    },
    boisterous = {
      { "emote", "pumps a fist with a big grin. \"Go bash some shields, {titled}! Show them what our {title} brings!\"", "CHEER" },
      { "say", "Best of luck, {titled}! May every drop be an upgrade for your {title} kit!", "NOD" },
    },
    mystic = {
      { "emote", "murmurs a quiet blessing of fortune. \"May favorable winds follow the patrol of {titled}.\"", "NOD" },
      { "say", "Good fortune to {titled}; keen {title} eyes spot the lucky turn ahead.", "NOD" },
    },
    cunning = {
      { "emote", "flips a copper coin with a grin. \"Pull clean and roll high, {titled}. Happy hunting.\"", "CHUCKLE" },
      { "say", "Best of luck out there, {titled}; bring back more silver than dents in that {title} gear.", "NOD" },
    },
    grim = {
      { "emote", "nods once with quiet focus. \"Keep your shield tight and your luck steady, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Watch the patrols and hit first.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Rooting for {titled}! May the dice shine on our trusty {title}!\"", "CHEER" },
      { "say", "Fingers crossed for you, {titled}! Go snag a shiny prize out there, {pal}!", "NOD" },
    },
    spiritual = {
      { "emote", "bows in calm prayer. \"May {spirits} guard the path and steady the hand of {titled}.\"", "BOW" },
      { "say", "Walk with the favor of {spirits}, {titled}, and let fortune reward your {title} devotion.", "NOD" },
    },
    explorer = {
      { "emote", "salutes brightly toward the trail. \"Fair patrols and rich drops to {titled}! Good hunting out there!\"", "SALUTE" },
      { "say", "Best of luck, {titled}! May every chest reward that {title} grit!", "NOD" },
    },
    refined = {
      { "emote", "offers a tidy bow of goodwill. \"May clean odds and fine spoils greet {titled} on duty.\"", "BOW" },
      { "say", "Wishing smooth engagements and sharp luck to {titled}.", "NOD" },
    },
    eccentric = {
      { "emote", "wiggles lucky fingers happily. \"Sending mega dice-luck to {titled}! Go snag a shiny {title} upgrade!\"", "CHEER" },
      { "say", "Good luck out there, {titled}! May every loot roll jump sky-high!", "NOD" },
    },
    zealous = {
      { "emote", "raises a bold salute. \"Fortune and fire to {titled}! Hold the {title} standard proud and prevail!\"", "SALUTE" },
      { "say", "May victory answer your steel today, {titled}!", "NOD" },
    },
    grizzled = {
      { "emote", "nods once with steady gaze. \"Stay sharp and pull clean, {titled}. Good luck.\"", "NOD" },
      { "say", "Good hunting, {titled}. Watch your flanks.", "NOD" },
    },
    humble = {
      { "emote", "waves warmly for good luck. \"Wishing you wonderful fortune on patrol today, {titled}! Stay safe!\"", "WAVE" },
      { "say", "Best of luck, {titled}! Cheering for shiny drops and smooth fights!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "gestures toward camp with a nod. \"Stand easy a moment, {titled}. Even the sharpest {title} needs rest.\"", "NOD" },
      { "say", "Catch your breath and check your straps, {titled}; fresh patrols fight best." },
    },
    boisterous = {
      { "emote", "laughs and points at the fire. \"At ease, {titled}! Drop that {title} pack and grab a bite!\"", "LAUGH" },
      { "say", "Quick campfire break, {titled}! Refuel before we smash the next squad, {pal}!" },
    },
    mystic = {
      { "emote", "settles calmly by the fire. \"Take a quiet breath, {titled}; stillness sharpens the next strike.\"" },
      { "say", "Rest easy for a spell, {titled}. Even iron must cool between forge blows." },
    },
    cunning = {
      { "emote", "leans back with a casual smirk. \"Smart pause, {titled} - no glory in charging in winded.\"", "CHUCKLE" },
      { "say", "Take five, {titled}. Mend the scuffs and save that {title} energy for the big pull." },
    },
    grim = {
      { "emote", "nods tersely toward the fire. \"Sit and drink, {titled}. We move again soon.\"", "NOD" },
      { "say", "Short breather, {titled}. Keep your blade near and your boots laced." },
    },
    jovial = {
      { "emote", "waves cheerfully from the campfire. \"Break time, {titled}! Even a hardworking {title} gets snacks!\"", "WAVE" },
      { "say", "Kick your boots up for a minute, {titled}! Plenty of adventure left after tea, {pal}!" },
    },
    spiritual = {
      { "emote", "bows warmly toward the hearth. \"Rest in peace a moment, {titled}; let {spirits} mend your stride.\"", "BOW" },
      { "say", "Pause and breathe deeply, {titled}; calm restores every weary {title} heart." },
    },
    explorer = {
      { "emote", "motions toward the fire with a grin. \"Smart halt, {titled}! Rest those {title} boots and check the map!\"", "NOD" },
      { "say", "Take a good camp pause, {titled}; fresh patrols cover twice the ground." },
    },
    refined = {
      { "emote", "gestures courteously toward camp. \"Stand at ease a moment, {titled}. Crisp readiness demands brief respite.\"", "NOD" },
      { "say", "Refresh yourself calmly, {titled}; even disciplined ranks pause to mend." },
    },
    eccentric = {
      { "emote", "plops by the embers waving happily. \"Ration break time, {titled}! Even a tireless {title} gets snack cravings!\"", "CHEER" },
      { "say", "Take five by the fire, {titled}! Refuel before the next big clash!" },
    },
    zealous = {
      { "emote", "nods firmly toward the campfire. \"Check your straps and breathe, {titled}! Then we rise sharper than ever!\"", "NOD" },
      { "say", "Brief rest, {titled}; gather your fire for the next charge!" },
    },
    grizzled = {
      { "emote", "scans the ridge with a brief nod. \"Sit, eat, bandage up, {titled}. Short pause.\"", "NOD" },
      { "say", "Take two minutes, {titled}. Keep boots laced." },
    },
    humble = {
      { "emote", "smiles warmly beside the hearth. \"Take a nice cozy breather, {titled} - you earned a calm rest off patrol!\"", "NOD" },
      { "say", "Have a warm drink and relax a minute, {titled}; no rush at all." },
    },
  },
  onward = {
    honorable = {
      { "emote", "snaps a crisp march salute. \"Form up on {titled}! Forward in true {title} order!\"", "SALUTE" },
      { "say", "Boots forward beside {titled}! Let us push the front together!", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers and pumps a fist. \"Double-time with {titled}! Let's show them {title} hustle!\"", "CHEER" },
      { "say", "Move out, crew! {titled} has the point - follow that {title} charge!" },
    },
    mystic = {
      { "emote", "gestures smoothly down the road. \"The trail beckons ahead of {titled}; let us press onward.\"" },
      { "say", "Step forth with {titled}; steady {title} resolve breaks through the mist." },
    },
    cunning = {
      { "emote", "grins and gestures forward. \"Lead the scout sweep, {titled} - I'll watch the loot behind you!\"", "CHUCKLE" },
      { "say", "On the move with {titled}! Keep that {title} pace brisk and sharp." },
    },
    grim = {
      { "emote", "gives a curt march salute. \"Eyes front, {titled}. Time to clear the road.\"", "SALUTE" },
      { "say", "Forward, {titled}. Hold formation and finish the job." },
    },
    jovial = {
      { "emote", "salutes with a bouncy grin. \"Marching orders from {titled}! Let's roll, {pal}!\"", "CHEER" },
      { "say", "Onward together, {titled}! Nothing beats hitting the trail with our trusty {title}!" },
    },
    spiritual = {
      { "emote", "lifts a quiet blessing for the road. \"Stride forward with {titled}; may {spirits} steady our ranks.\"", "BOW" },
      { "say", "Let us advance in harmony with {titled}, carrying the {title} watch ahead." },
    },
    explorer = {
      { "emote", "points crisply down the trail. \"On point with {titled}! Let us push the frontier in {title} order!\"", "SALUTE" },
      { "say", "Forward march beside {titled}! Plenty of road left to claim!", "CHEER" },
    },
    refined = {
      { "emote", "gestures smoothly ahead. \"Lead the advance, {titled}. Good formation always wins the day.\"", "SALUTE" },
      { "say", "Onward with {titled}; disciplined {title} pace sets the finest rhythm." },
    },
    eccentric = {
      { "emote", "hops forward with a snappy salute. \"DOUBLE-TIME WITH {titled}! Let's zoom down this trail!\"", "CHEER" },
      { "say", "Off we march, {titled}! Show the wilds some brisk {title} hustle!" },
    },
    zealous = {
      { "emote", "raises a bold march salute. \"Form up on {titled}! Surge forward and break every line ahead!\"", "SALUTE" },
      { "say", "Advance with {titled}! Glory awaits our {title} vanguard!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a curt march nod. \"Eyes front, {titled}. Time to clear the path.\"", "SALUTE" },
      { "say", "Move out, {titled}. Hold tight formation." },
    },
    humble = {
      { "emote", "steps forward warmly beside {titled}. \"Right with you, {titled}! Let us have a safe, steady march ahead!\"", "WAVE" },
      { "say", "Ready whenever you are, {titled}! Glad to walk the trail together." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "snaps a welcoming salute. \"Welcome to our banner, {titled}! Proud to stand beside a fine {title}.\"", "SALUTE" },
      { "say", "Well met and welcome, {titled}! Dependable {title} steel always has a home here.", "CHEER" },
    },
    boisterous = {
      { "emote", "claps loudly with a booming grin. \"Fresh frontline muscle! Welcome aboard, {titled}!\"", "APPLAUD" },
      { "say", "Welcome to the squad, {titled}! Grab a mug and show off those {title} stripes!", "CHEER" },
    },
    mystic = {
      { "emote", "bows graciously in welcome. \"Our circle greets {titled} warmly. May your path flourish here.\"", "BOW" },
      { "say", "Welcome among us, {titled}. A steady {title} spirit anchors every fellowship." },
    },
    cunning = {
      { "emote", "applauds with a sharp smile. \"Welcome to the crew, {titled}. Always smart teaming up with good {title} grit.\"", "APPLAUD" },
      { "say", "Glad you signed on, {titled}! Pull up a seat and swap a few {title} stories.", "CHUCKLE" },
    },
    grim = {
      { "emote", "offers a firm salute of welcome. \"Welcome, {titled}. Hold your spot in the line and you'll fit right in.\"", "SALUTE" },
      { "say", "Good to have {titled} in the party. Plenty of fights ahead for a willing {title}." },
    },
    jovial = {
      { "emote", "waves enthusiastically and cheers. \"Welcome home, {titled}! So happy to have a cheerful {title} join us!\"", "CHEER" },
      { "say", "Big welcome to {titled}! Kick back by the hearth and meet the crew, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows with open warmth. \"Welcome to our hearth, {titled}. May {spirits} bless your fellowship.\"", "BOW" },
      { "say", "Peace and welcome, {titled}; we are grateful for the {title} strength you share." },
    },
    explorer = {
      { "emote", "salutes brightly in welcome. \"Welcome to our banner, {titled}! Always thrilled adding solid {title} scouts!\"", "SALUTE" },
      { "say", "Welcome aboard, {titled}! Ready to explore {land} together!", "CHEER" },
    },
    refined = {
      { "emote", "bows with crisp hospitality. \"Welcome to our company, {titled}. Dependable {title} bearing is most welcome here.\"", "BOW" },
      { "say", "Delighted to welcome {titled} into our hall; pull up a seat." },
    },
    eccentric = {
      { "emote", "claps eagerly welcoming {titled}. \"YAY! Fresh {title} muscle in the party! Welcome aboard, {titled}!\"", "APPLAUD" },
      { "say", "Welcome in, {titled}! Grab a mug and join the fun!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a spirited salute. \"Welcome to our ranks, {titled}! Stalwart {title} steel fortifies our banner!\"", "SALUTE" },
      { "say", "Hail and welcome, {titled}! Together we stand unbroken!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy welcome salute. \"Welcome in, {titled}. Hold your corner and you'll fit right in.\"", "SALUTE" },
      { "say", "Good having {titled} on the roster. Pull up a bench." },
    },
    humble = {
      { "emote", "waves warmly with a bright smile. \"Welcome to our hearth, {titled}! So happy to have a kind {title} join us!\"", "WAVE" },
      { "say", "Warmest welcome, {titled}! Make yourself right at home here!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "casts a tidy ward with a salute. \"Armor your stride, {titled} - fit for the {title} line.\"", "SALUTE" },
      { "say", "Take this boon, {titled}; may it keep our stalwart {title} standing tall.", "NOD" },
    },
    boisterous = {
      { "emote", "grins as bright magic settles on %t. \"Fresh polish for {titled}! Go smash 'em, {pal}!\"", "CHEER" },
      { "say", "Powered up and ready, {titled}! Take that extra kick straight to the front, {pal}!" },
    },
    mystic = {
      { "emote", "weaves a crisp rune toward %t. \"A balanced ward for {titled}, steady as the {title} oath.\"" },
      { "say", "Carry this charm, {titled}; let it reinforce every {title} stand." },
    },
    cunning = {
      { "emote", "flicks a quick enchantment with a grin. \"Extra edge for {titled} - keep those repair bills tiny.\"", "CHUCKLE" },
      { "say", "All topped off, {titled}. Go put that shiny {title} boost to good use." },
    },
    grim = {
      { "emote", "places a firm ward with a brief nod. \"Stay upright, {titled}. Don't waste the magic.\"", "NOD" },
      { "say", "Buff is up on {titled}. Hold the line." },
    },
    jovial = {
      { "emote", "sends a cheerful sparkle and wave. \"Shiny buff for {titled}! Stay bouncy out there, {pal}!\"", "WAVE" },
      { "say", "Good to go, {titled}! Nothing slows down a well-buffed {title}!" },
    },
    spiritual = {
      { "emote", "lifts a gentle blessing over %t. \"May {spirits} fortify the shield and heart of {titled}.\"", "BOW" },
      { "say", "Receive this calm blessing, {titled}, to sustain your {title} watch." },
    },
    explorer = {
      { "emote", "casts a tidy patrol ward onto %t. \"Fresh trail boost for {titled}! Keep that {title} watch strong!\"", "SALUTE" },
      { "say", "All topped up for duty, {titled} - stay sharp out there!" },
    },
    refined = {
      { "emote", "weaves a crisp enchantment with a nod. \"A polished ward for {titled}, fitting of disciplined {title} ranks.\"", "BOW" },
      { "say", "Carry this refined blessing, {titled}; proper care shows on the line." },
    },
    eccentric = {
      { "emote", "zaps sparkly magic onto %t with a grin. \"SHINY PATROL BOOST FOR {titled}! Go bounce through that skirmish!\"", "CHEER" },
      { "say", "All sparked up, {titled}! Give 'em some extra-fizzy {title} punch!" },
    },
    zealous = {
      { "emote", "seals a fierce protective ward with a salute. \"Armor your stride, {titled}! Hold the {title} front unbroken!\"", "SALUTE" },
      { "say", "Rise fortified, {titled}! No ambush breaks a warded {title}!" },
    },
    grizzled = {
      { "emote", "drops a practical ward with a brief nod. \"Ward up, {titled}. Keep your guard tight.\"", "NOD" },
      { "say", "Buff is on {titled}. Put it to work." },
    },
    humble = {
      { "emote", "places a gentle blessing onto %t with a smile. \"Here is a fresh ward for your watch, {titled} - stay safe out there!\"", "WAVE" },
      { "say", "All covered with a warm blessing, {titled}! Glad to keep you protected." },
    },
  },
}

-- ================================================================== CRAFT ==
-- Cozy, civic, trade, exploration, holiday, and fun titles: warmth, worldly craft, lively charm, hearth and road.
CL.TITLE_LINES.craft = {
  hello = {
    honorable = {
      { "emote", "bows with warm courtesy. \"Well met, {titled}. Mastery beyond the blade deserves equal honor.\"", "BOW" },
      { "say", "Greetings, {titled}. Folks across {home} speak fondly of that {title} reputation.", "WAVE" },
    },
    boisterous = {
      { "emote", "laughs warmly and waves wide. \"Ha! Leave it to {titled} to keep spirits high!\"", "WAVE" },
      { "say", "Hey there, {titled}! Best company on any road is a cheerful {title}!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head with a fond smile. \"Worldly wisdom walks beside {titled}. Well met.\"", "BOW" },
      { "say", "Greetings, {titled}. Many hidden wonders answer the {title} curiosity." },
    },
    cunning = {
      { "emote", "gives a playful tip of the brow. \"Ah, {titled} - always the most interesting traveler in town.\"", "CHUCKLE" },
      { "say", "Good seeing {titled}! Anyone sporting that {title} badge knows the best shortcuts.", "WAVE" },
    },
    grim = {
      { "emote", "offers a dry, approving nod. \"{titled}. Good to see folk who actually enjoy the world.\"", "NOD" },
      { "say", "Well met, {titled}. Takes real patience to earn that {title} name." },
    },
    jovial = {
      { "emote", "beams brightly and waves. \"Yay, it is {titled}! Tell me the latest {title} adventure, {pal}!\"", "WAVE" },
      { "say", "Always brightens my day spotting {titled}! Love that {title} flair!" },
    },
    spiritual = {
      { "emote", "bows gently with serene warmth. \"Peace to you, {titled}. May {spirits} bless your craft and travels.\"", "BOW" },
      { "say", "Greetings, {titled}. Joyful devotion shines through the {title} calling.", "WAVE" },
    },
    explorer = {
      { "emote", "waves eagerly with a weathered map. \"Well met, {titled}! Always love meeting a fellow {title} spirit out on the road!\"", "WAVE" },
      { "say", "Greetings, {titled}! Folks wearing that {title} badge always know the best corners of {land}.", "BOW" },
    },
    refined = {
      { "emote", "bows with cultured warmth. \"Good day, {titled}. Mastery of craft and culture elevates all {home}.\"", "BOW" },
      { "say", "Well met, {titled}. That {title} distinction reflects admirable refinement.", "WAVE" },
    },
    eccentric = {
      { "emote", "waves both arms with sparkling joy. \"YAY, it's {titled}! Got any wild {title} secrets or weird trinkets today?!\"", "WAVE" },
      { "say", "Hey there, {titled}! Sporting that {title} flair makes town twice as fun!", "CHEER" },
    },
    zealous = {
      { "emote", "salutes warmly at the {title} crest. \"Hail, {titled}! True devotion shines in every proud {title} deed!\"", "SALUTE" },
      { "say", "Greetings, {titled}! Passion and dedication forged that fine {title} honor!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a dry, approving nod. \"{titled}. Takes real patience earning that {title} badge.\"", "NOD" },
      { "say", "Well met, {titled}. Good to see folk enjoying the quiet side of {land}." },
    },
    humble = {
      { "emote", "smiles warmly and waves. \"Hello, {titled}! Always brightens my day seeing our wonderful {title} around town!\"", "WAVE" },
      { "say", "Greetings, {titled}! Wishing you cozy roads and joyful {title} discoveries.", "BOW" },
    },
  },
  bye = {
    honorable = {
      { "emote", "offers a gracious parting bow. \"Fair roads and fine company to {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. May every town welcome the {title} banner warmly.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves a big merry farewell. \"Go stir up some good trouble, {titled}! See you at the feast!\"", "WAVE" },
      { "say", "Catch you later, {titled}! Bring back a fresh {title} story next round!", "WAVE" },
    },
    mystic = {
      { "emote", "traces a gentle breeze of safe passage. \"May bright curiosities meet {titled} down the lane.\"", "BOW" },
      { "say", "{Farewell}, {titled}. Every corner of Azeroth holds a secret for our keen {title}." },
    },
    cunning = {
      { "emote", "winks with a breezy wave. \"Keep living large, {titled}. Save me a seat at the best inn!\"", "WAVE" },
      { "say", "See you around, {titled}; that {title} charm works better than gold." },
    },
    grim = {
      { "emote", "gives a quiet parting nod. \"Safe roads, {titled}. Keep your pack light and your boots dry.\"", "NOD" },
      { "say", "{Farewell}, {titled}. Do not wander into a dragon den chasing {title} tales." },
    },
    jovial = {
      { "emote", "waves enthusiastically down the path. \"Happy trails, {titled}! Keep spreading that {title} cheer!\"", "WAVE" },
      { "say", "Bye for now, {titled}! Cannot wait to hear what our favorite {title} gets into next!" },
    },
    spiritual = {
      { "emote", "bows softly in blessing. \"May {spirits} keep every hearth warm for {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. Walk in wonder and gentle joy along the {title} road.", "WAVE" },
    },
    explorer = {
      { "emote", "waves brightly down the lane. \"Happy travels, {titled}! Come back with fresh {title} curiosities to share!\"", "WAVE" },
      { "say", "{Farewell}, {titled}! May every tavern and hidden trail welcome our {title}!", "SALUTE" },
    },
    refined = {
      { "emote", "offers a gracious parting bow. \"Pleasant journeys, {titled}. Carry that splendid {title} taste wherever you roam.\"", "BOW" },
      { "say", "{Farewell}, {titled}; until we share tea and stories again in {home}.", "WAVE" },
    },
    eccentric = {
      { "emote", "waves cheerfully as sparks pop. \"Bye, {titled}! Go invent more delightful {title} chaos down the road!\"", "WAVE" },
      { "say", "See ya soon, {titled}! Bring back a shiny festival treat next time!", "WAVE" },
    },
    zealous = {
      { "emote", "salutes boldly in farewell. \"Journey with fire and joy, {titled}! Make every hearth hail the {title} name!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! May every corner of Azeroth celebrate your {title} craft!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives an easy parting nod. \"Safe trails, {titled}. Don't wander into a dragon cave chasing {title} wonders.\"", "NOD" },
      { "say", "{Farewell}, {titled}. Keep your boots dry." },
    },
    humble = {
      { "emote", "waves gently down the road. \"Safe and happy travels, {titled}! Hope wonderful {title} adventures greet you!\"", "WAVE" },
      { "say", "{Farewell}, {titled}! Always a treat chatting with you.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows with heartfelt respect. \"My warm thanks, {titled}. Skill and kindness fit the {title} name.\"", "BOW" },
      { "say", "I appreciate your help, {titled}. True craft shows in generous deeds.", "THANK" },
    },
    boisterous = {
      { "emote", "claps and laughs with delight. \"Classic {titled} - saving the day with style! Thanks a heap!\"", "APPLAUD" },
      { "say", "Ha! Nobody brings the good vibes like {titled}! Much obliged, {pal}!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head graciously. \"A thoughtful gift from {titled}; my sincere gratitude.\"", "BOW" },
      { "say", "Thank you, {titled}. Subtle {title} artistry solves what brute force cannot.", "THANK" },
    },
    cunning = {
      { "emote", "flashes an impressed grin. \"Slick work, {titled}. You really do live up to that {title} flair.\"", "CHUCKLE" },
      { "say", "Much appreciated, {titled}; clearly a clever {title} knows every trick.", "THANK" },
    },
    grim = {
      { "emote", "nods with unexpected warmth. \"Helpful hand, {titled}. More useful than half the warhawks.\"", "NOD" },
      { "say", "Thanks, {titled}. Good craft beats loud bragging every day.", "THANK" },
    },
    jovial = {
      { "emote", "beams and claps happily. \"You are the absolute best, {titled}! Thanks so much, {pal}!\"", "APPLAUD" },
      { "say", "Huge thanks to {titled}! That special {title} touch makes everything twice as fun!", "THANK" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart warmly. \"May {spirits} return every kindness of {titled} tenfold.\"", "BOW" },
      { "say", "Thank you kindly, {titled}. A generous heart is the finest {title} treasure.", "THANK" },
    },
    explorer = {
      { "emote", "tips a grateful salute. \"Much obliged, {titled}! Worldly {title} know-how saves the day every time!\"", "SALUTE" },
      { "say", "Thank you, {titled}! Nothing beats a helping hand from a resourceful {title}!", "THANK" },
    },
    refined = {
      { "emote", "bows with genuine delight. \"My warmest thanks, {titled}. Exquisite grace and true {title} artistry.\"", "BOW" },
      { "say", "Thank you kindly, {titled}; finesse always outshines brute force.", "THANK" },
    },
    eccentric = {
      { "emote", "claps brightly with a wide grin. \"OH, clever trick! Thanks a gazillion, {titled}!\"", "APPLAUD" },
      { "say", "Big thanks, {titled}! That {title} sparkle fixed everything right up!", "CHEER" },
    },
    zealous = {
      { "emote", "salutes warmly in gratitude. \"Splendid work, {titled}! Your generous {title} craft inspires us all!\"", "SALUTE" },
      { "say", "My sincere thanks, {titled}! Noble skill shines bright in every task!", "THANK" },
    },
    grizzled = {
      { "emote", "nods with unexpected warmth. \"Good assist, {titled}. Real craft beats loud talk. Thanks.\"", "NOD" },
      { "say", "Thanks, {titled}. Handy work.", "THANK" },
    },
    humble = {
      { "emote", "smiles warmly and bows. \"Thank you ever so much, {titled}! Your thoughtful {title} touch brightened my whole day!\"", "BOW" },
      { "say", "My warm thanks, {titled}! Your gentle {title} care means the world!", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "bows politely. \"Think nothing of it, {titled}. Always glad to assist a worthy {title}.\"", "BOW" },
      { "say", "You are most welcome, {titled}; fair favors keep {home} thriving.", "NOD" },
    },
    boisterous = {
      { "emote", "waves it off with a hearty laugh. \"Anytime, {titled}! Just save me a taste of that {title} magic!\"", "LAUGH" },
      { "say", "No trouble at all, {titled}! Always happy to help our liveliest {title}, {pal}!" },
    },
    mystic = {
      { "emote", "offers a serene smile and nod. \"Gladly done for {titled}; kindness travels far.\"", "BOW" },
      { "say", "No thanks needed, {titled}. May your {title} curiosity stay bright." },
    },
    cunning = {
      { "emote", "winks playfully. \"Don't sweat it, {titled} - just share the best gossip next tavern stop!\"", "CHUCKLE" },
      { "say", "Anytime, {titled}. Always wise to stay friendly with a savvy {title}." },
    },
    grim = {
      { "emote", "gives a brief, easy nod. \"Forget it, {titled}. Glad it helped.\"", "NOD" },
      { "say", "No need for thanks, {titled}. Keep doing that {title} work." },
    },
    jovial = {
      { "emote", "grins brightly and nods. \"Happy to help {titled} any day of the week, {pal}!\"", "NOD" },
      { "say", "My total pleasure, {titled}! Helping out our star {title} is always a joy!" },
    },
    spiritual = {
      { "emote", "bows peacefully. \"Be at ease, {titled}; joy shared multiplies under {spirits}.\"", "BOW" },
      { "say", "You are welcome, {titled}. May your {title} hands stay blessed and untroubled." },
    },
    explorer = {
      { "emote", "grins and nods easily. \"Anytime, {titled}! Always happy to share a trail favor with a fellow {title}!\"", "NOD" },
      { "say", "You are welcome, {titled}! Good travelers always help each other out." },
    },
    refined = {
      { "emote", "inclines the head graciously. \"Think nothing of it, {titled}. Always a pleasure aiding a refined {title}.\"", "BOW" },
      { "say", "Quite welcome, {titled}; courtesy keeps our towns civilized." },
    },
    eccentric = {
      { "emote", "nods cheerfully with a giggle. \"No trouble at all, {titled}! Helping our favorite {title} is super fun!\"", "CHUCKLE" },
      { "say", "Anytime, {titled}! Just share your neatest {title} tip next tavern stop!" },
    },
    zealous = {
      { "emote", "salutes with warm pride. \"Gladly given, {titled}! May your fine {title} calling prosper across {home}!\"", "SALUTE" },
      { "say", "You are welcome, {titled}! Dedicated craft deserves staunch backing!" },
    },
    grizzled = {
      { "emote", "gives a brief, easy nod. \"Forget it, {titled}. Happy to help.\"", "NOD" },
      { "say", "Don't mention it, {titled}. Keep up that {title} craft." },
    },
    humble = {
      { "emote", "smiles kindly and bows. \"Oh, you are so welcome, {titled}! Always a joy pitching in for our lovely {title}!\"", "BOW" },
      { "say", "My pleasure entirely, {titled}! Happy to help anytime at all." },
    },
  },
  grats = {
    honorable = {
      { "emote", "applauds with a respectful bow. \"Splendid work, {titled}! Another feather in the {title} cap!\"", "APPLAUD" },
      { "say", "Congratulations, {titled}! Mastery and dedication shine through that win.", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "cheers loud enough to wake the inn. \"WOOHOO! {titled} nailed it! Ring the festival bells!\"", "CHEER" },
      { "say", "Way to go, {titled}! Nobody celebrates a win like our famous {title}!", "APPLAUD" },
    },
    mystic = {
      { "emote", "claps softly as warm sparks drift. \"A delightful milestone for {titled}. Well earned.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}; another rare gem added to the {title} story." },
    },
    cunning = {
      { "emote", "applauds with a bright smirk. \"Look at {titled} collecting wins like rare recipes! Grats!\"", "APPLAUD" },
      { "say", "Nice score, {titled}! That {title} hustle makes it look downright cozy.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a genuine nod of approval. \"Well earned, {titled}. Patience always pays off.\"", "NOD" },
      { "say", "Grats, {titled}. Solid milestone for a dedicated {title}.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "cheers and bounces happily. \"Hooray for {titled}! Throw confetti for our favorite {title}!\"", "CHEER" },
      { "say", "Big happy grats to {titled}! You earned every cheer and a sweet treat, {pal}!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "raises open palms in bright praise. \"Praise {spirits} for the joyful triumph of {titled}!\"", "CHEER" },
      { "say", "Warm blessings and congratulations to {titled} on this fine {title} milestone.", "BOW" },
    },
    explorer = {
      { "emote", "cheers and claps warmly. \"What a discovery, {titled}! Another gem for our famed {title}!\"", "CHEER" },
      { "say", "Huge grats, {titled}! Worth every mile and cozy project!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds with delighted poise. \"Bravo, {titled}! A truly tasteful triumph fitting the {title} name.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}; patience and fine artistry shine once again.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "bounces with confetti-level cheer. \"WOOHOO! {titled} nailed it! Throw a festival for our {title}!\"", "CHEER" },
      { "say", "Big sparkly grats, {titled}! That {title} win deserves cake!", "APPLAUD" },
    },
    zealous = {
      { "emote", "salutes brightly in celebration. \"Splendid triumph, {titled}! Your dedication brings glory to the {title} calling!\"", "SALUTE" },
      { "say", "Congratulations, {titled}! Well earned through fierce devotion!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "gives a warm, approving nod. \"Well earned, {titled}. Real patience pays off.\"", "NOD" },
      { "say", "Grats, {titled}. Fine milestone.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "claps warmly with shining eyes. \"Congratulations, {titled}! So happy celebrating this joyful {title} milestone with you!\"", "APPLAUD" },
      { "say", "Hooray for you, {titled}! Wishing you lots of cheer today!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "bows with warm goodwill. \"Good fortune to {titled} on every road and endeavor.\"", "BOW" },
      { "say", "May fair luck attend {titled} and reward that {title} craft.", "WAVE" },
    },
    boisterous = {
      { "emote", "pumps a fist with a cheerful grin. \"Go strike gold, {titled}! Bring home the good stuff!\"", "CHEER" },
      { "say", "Best of luck to {titled}! May rare finds leap straight into your {title} pack!", "NOD" },
    },
    mystic = {
      { "emote", "murmurs a playful charm of serendipity. \"May lucky winds guide the quest of {titled}.\"", "NOD" },
      { "say", "Good fortune, {titled}; wonder always favors an open-eyed {title}.", "NOD" },
    },
    cunning = {
      { "emote", "flips a shiny silver with a wink. \"May the drops be rare and the crowds light, {titled}.\"", "CHUCKLE" },
      { "say", "Best of luck, {titled}. With that {title} knack, fortune is already smiling.", "NOD" },
    },
    grim = {
      { "emote", "nods once with a faint smile. \"May your luck hold better than the weather, {titled}.\"", "NOD" },
      { "say", "Good luck out there, {titled}. Bring back something worth the walk.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Crossing my fingers for {titled}! Go nab the shiny prize, {pal}!\"", "CHEER" },
      { "say", "Sending heaps of good vibes to {titled}! May every roll smile on our {title}!", "NOD" },
    },
    spiritual = {
      { "emote", "bows gently in quiet blessing. \"May {spirits} brighten the path and fortune of {titled}.\"", "BOW" },
      { "say", "Go with gentle luck and the grace of {spirits}, {titled}.", "NOD" },
    },
    explorer = {
      { "emote", "salutes with a bright grin. \"Fair skies and rare finds to {titled}! Happy hunting across {land}!\"", "SALUTE" },
      { "say", "Best of luck, {titled}! May every rare recipe and vista jump into your path!", "NOD" },
    },
    refined = {
      { "emote", "offers a gracious bow of fortune. \"May serene luck and exquisite discoveries attend {titled}.\"", "BOW" },
      { "say", "Wishing pleasant weather and rare treasures to {titled}.", "NOD" },
    },
    eccentric = {
      { "emote", "wiggles lucky fingers happily. \"Sending mega serendipity sparkles to {titled}! Go find something dazzling!\"", "CHEER" },
      { "say", "Good luck, {titled}! May rare curios leap right into your {title} pockets!", "NOD" },
    },
    zealous = {
      { "emote", "raises a spirited salute. \"Fortune and bright success to {titled}! Crown your {title} quest with wonder!\"", "SALUTE" },
      { "say", "May every endeavor prosper beneath your hand today, {titled}!", "NOD" },
    },
    grizzled = {
      { "emote", "nods once with a faint smile. \"Good luck out there, {titled}. Hope the finds beat the weather.\"", "NOD" },
      { "say", "Best of luck, {titled}. Bring back something worth the walk.", "NOD" },
    },
    humble = {
      { "emote", "waves warmly for luck. \"Wishing you the sweetest luck today, {titled}! Hope every roll smiles on our {title}!\"", "WAVE" },
      { "say", "Best of luck on your adventures, {titled}! Cheering for lovely finds!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "gestures warmly toward the fire. \"Sit and share the hearth a moment, {titled}.\"", "NOD" },
      { "say", "Take a pleasant breather, {titled}; good company makes camp feel like {home}." },
    },
    boisterous = {
      { "emote", "laughs heartily by the fire. \"Break time, {titled}! Tell us a wild {title} story while we eat!\"", "LAUGH" },
      { "say", "Pull up a stool, {titled}! Camp breaks are twice as cozy with our {title} around!" },
    },
    mystic = {
      { "emote", "settles serenely beside the embers. \"Share a quiet cup of tea by the fire, {titled}.\"" },
      { "say", "Rest gently for a moment, {titled}; even the busiest {title} savors a calm pause." },
    },
    cunning = {
      { "emote", "leans back with a relaxed grin. \"Best part of adventuring, {titled} - snack break with a proper {title}.\"", "CHUCKLE" },
      { "say", "Catch your breath, {titled}. No rush when the campfire smells this good." },
    },
    grim = {
      { "emote", "nods toward the warm embers. \"Take a breather, {titled}. Rest while the trail is quiet.\"", "NOD" },
      { "say", "Sit a minute, {titled}. Eat, drink, and let the feet thaw out." },
    },
    jovial = {
      { "emote", "waves cheerfully from a campfire log. \"Cozy break time, {titled}! Who brought the good snacks, {pal}?\"", "WAVE" },
      { "say", "Time to unwind a bit, {titled}! Every great {title} knows the joy of a warm fire!" },
    },
    spiritual = {
      { "emote", "bows softly toward the hearth. \"Rest peacefully beside the flame, {titled}; let {spirits} refresh you.\"", "BOW" },
      { "say", "Pause in gratitude, {titled}. A quiet hearth nourishes the {title} spirit." },
    },
    explorer = {
      { "emote", "settles happily beside the fire. \"Cozy camp pause, {titled}! Swap a favorite {title} tale while we refuel!\"", "NOD" },
      { "say", "Great spot to rest, {titled}; every explorer loves a warm hearth." },
    },
    refined = {
      { "emote", "gestures courteously toward a warm seat. \"Do join us for tea and respite, {titled}. Civilized company warms any camp.\"", "BOW" },
      { "say", "Enjoy a serene pause, {titled}; finer crafts flourish after calm rest." },
    },
    eccentric = {
      { "emote", "plops cheerfully by the embers. \"Cozy campfire snack time, {titled}! Bet our {title} packed the tastiest treats!\"", "CHEER" },
      { "say", "Kick your boots up a minute, {titled}! Best break on the whole trail!" },
    },
    zealous = {
      { "emote", "nods warmly toward the hearth. \"Take glad rest beside the fire, {titled}! Renew your joyful {title} spirit!\"", "NOD" },
      { "say", "Pause and refresh yourself, {titled}; a hearty hearth fuels grand journeys!" },
    },
    grizzled = {
      { "emote", "nods toward the warm coals. \"Sit and thaw out, {titled}. Quiet trail while it lasts.\"", "NOD" },
      { "say", "Take a breather, {titled}. Good fire for resting." },
    },
    humble = {
      { "emote", "smiles gently beside the campfire. \"Please sit and rest cozy by the fire, {titled} - so nice sharing a peaceful moment!\"", "NOD" },
      { "say", "Take your time relaxing here, {titled}; warm bread and good company beat everything." },
    },
  },
  onward = {
    honorable = {
      { "emote", "gestures brightly toward the open road. \"Lead on, {titled} - fine adventures wait ahead!\"", "WAVE" },
      { "say", "Forward beside {titled}! Let us see what wonders meet the {title} stride.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers and pumps a fist. \"Off we go with {titled}! Adventure loves a bold {title}!\"", "CHEER" },
      { "say", "Time to roll, {titled}! Let's go make another wild {title} memory, {pal}!" },
    },
    mystic = {
      { "emote", "traces a gentle arc toward the horizon. \"New sights await {titled}; let us step forward.\"" },
      { "say", "Onward with {titled}. The wide world always opens gladly for a curious {title}." },
    },
    cunning = {
      { "emote", "grins and gestures down the trail. \"Lead the way, {titled} - show us those secret {title} routes!\"", "CHUCKLE" },
      { "say", "Let's move out, {titled}! Good fortune favors quick feet and {title} wit." },
    },
    grim = {
      { "emote", "shoulders gear with a steady nod. \"Lead on, {titled}. Let's get moving before dark.\"", "NOD" },
      { "say", "Onward, {titled}. Stay behind the blades if trouble jumps out." },
    },
    jovial = {
      { "emote", "hops forward with a bright wave. \"Adventure time with {titled}! Let's go explore, {pal}!\"", "CHEER" },
      { "say", "Onward and upward, {titled}! Every mile is merrier with our favorite {title}!" },
    },
    spiritual = {
      { "emote", "lifts a gentle blessing for the trail. \"Step forth gladly with {titled}; {spirits} walk beside us.\"", "BOW" },
      { "say", "Let us journey onward alongside {titled}, carrying warm {title} grace down the road." },
    },
    explorer = {
      { "emote", "points eagerly toward the open horizon. \"Lead the trail, {titled}! Let us discover new wonders in {title} style!\"", "WAVE" },
      { "say", "Onward beside {titled}! Every road turns lively with our {title} along!", "CHEER" },
    },
    refined = {
      { "emote", "gestures gracefully down the path. \"After you, {titled}. Fine company makes every league a delight.\"", "BOW" },
      { "say", "Shall we proceed, {titled}? Fresh sights await our cultured {title}." },
    },
    eccentric = {
      { "emote", "skips ahead with a bright wave. \"ADVENTURE O'CLOCK WITH {titled}! Let's go poke shiny new horizons!\"", "CHEER" },
      { "say", "Off we zoom, {titled}! Nothing beats exploring with our favorite {title}!" },
    },
    zealous = {
      { "emote", "salutes brightly toward the open road. \"Step forward proudly with {titled}! New wonders answer our {title} stride!\"", "SALUTE" },
      { "say", "Onward together, {titled}! Let us brighten every mile of {land}!", "CHEER" },
    },
    grizzled = {
      { "emote", "shoulders the pack with a nod. \"Lead on, {titled}. Good daylight left.\"", "NOD" },
      { "say", "Let's roll, {titled}. Stay behind the shields if trouble pops up." },
    },
    humble = {
      { "emote", "steps forward happily beside {titled}. \"Lead the way, {titled}! Always such fun adventuring with our {title}!\"", "WAVE" },
      { "say", "Ready to head down the trail together, {titled}! Hope great sights wait ahead." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "bows with bright hospitality. \"Welcome to our hall, {titled}! A lively {title} enriches every hearth.\"", "BOW" },
      { "say", "Warmest welcome to {titled}! Proud to count such fine {title} spirit among us.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers and claps warmly. \"WHOA! {titled} just moved in! Break out the festival mugs!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Group nights just got ten times livelier with our new {title}!", "APPLAUD" },
    },
    mystic = {
      { "emote", "bows with gentle delight. \"Our circle brightens at the arrival of {titled}. Welcome home.\"", "BOW" },
      { "say", "Welcome among us, {titled}; rare {title} artistry brings fresh harmony here." },
    },
    cunning = {
      { "emote", "applauds with a pleased grin. \"Welcome in, {titled}! A smart crew keeps a talented {title} close.\"", "APPLAUD" },
      { "say", "Glad to have {titled} on board! Pull up a chair and share your {title} wisdom.", "CHUCKLE" },
    },
    grim = {
      { "emote", "offers an approving welcome nod. \"Welcome, {titled}. Good to have someone with {title} craft around camp.\"", "NOD" },
      { "say", "Glad you joined us, {titled}. Make yourself at home by the fire." },
    },
    jovial = {
      { "emote", "waves both hands in a happy cheer. \"Welcome home, {titled}! So excited to have our sweet {title} here!\"", "CHEER" },
      { "say", "Hooray and welcome, {titled}! Grab a warm seat and tell us everything, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows in serene hospitality. \"Welcome to our hearth, {titled}. May {spirits} bless your company.\"", "BOW" },
      { "say", "Peace and warm welcome to {titled}; your gentle {title} light gladdens our hall." },
    },
    explorer = {
      { "emote", "waves cheerfully welcoming {titled}. \"Welcome aboard, {titled}! Thrilled adding a worldly {title} to our crew!\"", "WAVE" },
      { "say", "Welcome to the party, {titled}! Ready to trade stories and rare finds!", "CHEER" },
    },
    refined = {
      { "emote", "bows with gracious hospitality. \"Welcome to our hall, {titled}. Fine {title} charm enriches our entire circle.\"", "BOW" },
      { "say", "Delighted to welcome {titled} among us; our hearth feels warmer already." },
    },
    eccentric = {
      { "emote", "claps and cheers joyfully. \"YAY! {titled} hopped into our party! Tonight's run just got extra sparkly!\"", "CHEER" },
      { "say", "Welcome home, {titled}! Pull up a mug and share your best {title} fun!", "APPLAUD" },
    },
    zealous = {
      { "emote", "salutes warmly in greeting. \"Welcome beneath our banner, {titled}! Dedicated {title} heart strengthens every hearth!\"", "SALUTE" },
      { "say", "Hail and welcome, {titled}! Proud to count our {title} among kin!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a warm welcome nod. \"Welcome in, {titled}. Good having real {title} craft around camp.\"", "NOD" },
      { "say", "Glad you joined us, {titled}. Grab a warm seat." },
    },
    humble = {
      { "emote", "waves warmly with a bright smile. \"Welcome to our family, {titled}! So joyful having our lovely {title} join us!\"", "WAVE" },
      { "say", "Warmest welcome, {titled}! Make yourself cozy and right at home!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "weaves a crisp protective charm with a bow. \"A sturdy ward for {titled} on every journey.\"", "BOW" },
      { "say", "Take this blessing, {titled}; may it guard our valued {title} out in {land}.", "WAVE" },
    },
    boisterous = {
      { "emote", "grins as bright sparks swirl around %t. \"Fresh magic sparkle for {titled}! Looking sharp, {pal}!\"", "CHEER" },
      { "say", "Powered up and glowing, {titled}! Go dazzle the realm with that {title} style!" },
    },
    mystic = {
      { "emote", "traces a delicate sigil toward %t. \"A bright enchantment for {titled}, clear as spring water.\"" },
      { "say", "Carry this gentle charm, {titled}; may it buoy your {title} travels." },
    },
    cunning = {
      { "emote", "flicks a tidy buff with a playful wink. \"A little extra sparkle for {titled} - on the house.\"", "CHUCKLE" },
      { "say", "All topped up, {titled}. Gotta keep our favorite {title} in peak shape." },
    },
    grim = {
      { "emote", "sets a solid ward with a nod. \"There you go, {titled}. Should keep the nastier bites off.\"", "NOD" },
      { "say", "Ward is up on {titled}. Stay safe out there." },
    },
    jovial = {
      { "emote", "sends a cheerful shimmer and wave. \"Fresh buff for {titled}! Keep shining bright, {pal}!\"", "WAVE" },
      { "say", "Sparkling and ready, {titled}! Nothing dims a freshly buffed {title}!" },
    },
    spiritual = {
      { "emote", "raises a serene blessing over %t. \"May {spirits} brighten and shelter the path of {titled}.\"", "BOW" },
      { "say", "Receive the gentle grace of {spirits}, {titled}, to bless your {title} steps." },
    },
    explorer = {
      { "emote", "layers a fresh trail ward onto %t. \"Crisp travel boost for {titled}! Enjoy every mile out there!\"", "WAVE" },
      { "say", "All topped up for your journeys, {titled} - happy exploring!" },
    },
    refined = {
      { "emote", "weaves a sleek enchantment with a polite bow. \"A tasteful ward for {titled}, keeping that {title} polish bright.\"", "BOW" },
      { "say", "Accept this crisp blessing, {titled}; comfort enhances every fine endeavor." },
    },
    eccentric = {
      { "emote", "zaps bright festival sparkles onto %t. \"EXTRA-GLOWY MAGIC FOR {titled}! Now our {title} really shines!\"", "CHEER" },
      { "say", "Sparkled up and ready, {titled}! Go dazzle {land} with {title} style!" },
    },
    zealous = {
      { "emote", "seals a sturdy blessing with a salute. \"Carry this protective fire, {titled}, wherever your {title} calling leads!\"", "SALUTE" },
      { "say", "Walk fortified, {titled}! May no peril touch our cherished {title}!" },
    },
    grizzled = {
      { "emote", "drops a sturdy ward with a nod. \"There, {titled}. Keeps road pests off your back.\"", "NOD" },
      { "say", "Ward is up on {titled}. Travel safe." },
    },
    humble = {
      { "emote", "places a gentle warm blessing onto %t. \"Here is a little protection for your travels, {titled} - stay safe and cozy!\"", "WAVE" },
      { "say", "All covered with a fresh ward, {titled}! Glad to look out for our {title}." },
    },
  },
}

-- ================================================================ GENERAL ==
-- Universal title-respect fallback: honors any equipped title (city/faction, raid, cosmic, or custom WoW Forever).
CL.TITLE_LINES.general = {
  hello = {
    honorable = {
      { "emote", "offers a respectful bow. \"Well met, {titled}. A title earned is a story carried with pride.\"", "BOW" },
      { "say", "Greetings, {titled}. You bear the {title} name with unmistakable dignity.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins wide and waves heartily. \"Hey, look who strolled in - {titled}! Love that {title} badge!\"", "WAVE" },
      { "say", "Hail to {titled}! Always a blast running into someone rocking the {title} name!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head thoughtfully. \"Names carry weight in the weave - well met, {titled}.\"", "BOW" },
      { "say", "Greetings, {titled}. Rare deeds echo softly behind the {title} mark." },
    },
    cunning = {
      { "emote", "eyes the {title} distinction with a keen smirk. \"Well met, {titled} - reputation precedes you.\"", "SALUTE" },
      { "say", "Good seeing {titled}! Sporting that {title} title tells me you know your way around.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a quiet nod of recognition. \"{titled}. Nobody hands out titles for nothing.\"", "NOD" },
      { "say", "Well met, {titled}. Wear that {title} name like armor." },
    },
    jovial = {
      { "emote", "waves cheerfully with a big grin. \"Hey there, {titled}! Fancy title looking sharp today, {pal}!\"", "WAVE" },
      { "say", "Always awesome seeing {titled}! That {title} title fits you like a glove!" },
    },
    spiritual = {
      { "emote", "bows with serene respect. \"Peace to you, {titled}. May {spirits} honor the deeds behind your name.\"", "BOW" },
      { "say", "Greetings, {titled}. Walk humbly and proudly beneath the {title} honor.", "WAVE" },
    },
    explorer = {
      { "emote", "salutes brightly spotting the {title} distinction. \"Well met, {titled}! Every earned title tells a grand trail story!\"", "SALUTE" },
      { "say", "Greetings, {titled}! Always thrilling crossing paths with a bearer of the {title} mark.", "WAVE" },
    },
    refined = {
      { "emote", "offers a poised bow to {titled}. \"Good day, {titled}. You carry the {title} distinction with unmistakable grace.\"", "BOW" },
      { "say", "Well met, {titled}. A title hard-won speaks volumes before a word is said.", "SALUTE" },
    },
    eccentric = {
      { "emote", "waves eagerly admiring the {title} badge. \"Ooh, look who it is - {titled}! Love that fancy {title} sparkle!\"", "WAVE" },
      { "say", "Hey there, {titled}! Always fun running into someone rocking the {title} name!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a sharp salute to {titled}. \"Hail, {titled}! Great deeds forged that proud {title} crest!\"", "SALUTE" },
      { "say", "Well met, {titled}! Wear the {title} honor boldly across all {land}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a quiet, respectful nod. \"{titled}. Nobody earns the {title} mark by sitting home.\"", "NOD" },
      { "say", "Well met, {titled}. Wear that {title} name well." },
    },
    humble = {
      { "emote", "smiles warmly and bows. \"Hello, {titled}! So lovely crossing paths with our distinguished {title}!\"", "BOW" },
      { "say", "Greetings, {titled}! That {title} name looks wonderful on you.", "WAVE" },
    },
  },
  bye = {
    honorable = {
      { "emote", "renders a courteous parting bow. \"{Farewell}, {titled}. Carry the {title} name with honor.\"", "BOW" },
      { "say", "Safe travels to {titled}; may every road respect the {title} crest.", "SALUTE" },
    },
    boisterous = {
      { "emote", "waves a big farewell. \"See you around, {titled}! Go add another tall tale to that {title} name!\"", "WAVE" },
      { "say", "Catch you next round, {titled}! Keep flashing that {title} flair across {land}!", "WAVE" },
    },
    mystic = {
      { "emote", "traces a calm farewell ward. \"May bright paths open ahead of {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. May the {title} chronicle gain new brilliance on your road." },
    },
    cunning = {
      { "emote", "tips two fingers in a sharp farewell. \"Stay slick, {titled}. Keep that {title} name turning heads.\"", "SALUTE" },
      { "say", "Until next time, {titled}; let that {title} reputation keep the pests back." },
    },
    grim = {
      { "emote", "offers a brief parting nod. \"Watch your back out there, {titled}.\"", "NOD" },
      { "say", "{Farewell}, {titled}. Keep the {title} name standing." },
    },
    jovial = {
      { "emote", "waves warmly down the trail. \"Safe travels, {titled}! Catch you at the next campfire, {pal}!\"", "WAVE" },
      { "say", "Bye for now, {titled}! Keep shining bright with that {title} badge!" },
    },
    spiritual = {
      { "emote", "bows gently in farewell. \"May {spirits} walk closely beside {titled} until we meet again.\"", "BOW" },
      { "say", "{Farewell}, {titled}. Go in quiet grace beneath the {title} mantle.", "WAVE" },
    },
    explorer = {
      { "emote", "salutes warmly down the road. \"Safe expeditions, {titled}! Go add another adventure to that {title} chronicle!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! May every far road honor the {title} name!", "WAVE" },
    },
    refined = {
      { "emote", "offers a graceful parting bow. \"Safe travels, {titled}. Carry the {title} luster wherever your journey turns.\"", "BOW" },
      { "say", "{Farewell}, {titled}; until fortune brings our paths together once more.", "WAVE" },
    },
    eccentric = {
      { "emote", "waves both hands enthusiastically. \"Bye, {titled}! Keep dazzling folks across {land} with that {title} flair!\"", "WAVE" },
      { "say", "Catch you next adventure, {titled}! Save a great {title} story for later!", "WAVE" },
    },
    zealous = {
      { "emote", "raises a spirited farewell salute. \"March bright, {titled}! Let the {title} name ring proud across every land!\"", "SALUTE" },
      { "say", "{Farewell}, {titled}! May triumph follow every step you take!", "WAVE" },
    },
    grizzled = {
      { "emote", "gives a brief parting nod. \"Watch your back out there, {titled}. Keep that {title} mark standing.\"", "NOD" },
      { "say", "{Farewell}, {titled}. Stay upright." },
    },
    humble = {
      { "emote", "waves kindly down the trail. \"Safe travels ahead, {titled}! Always such a pleasure meeting our {title}!\"", "WAVE" },
      { "say", "{Farewell}, {titled}! Wishing you gentle roads every mile.", "BOW" },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows in sincere gratitude. \"My thanks to {titled}; true grace backs that {title} title.\"", "BOW" },
      { "say", "I owe you thanks, {titled}. Deeds like yours give the {title} name its shine.", "THANK" },
    },
    boisterous = {
      { "emote", "claps loudly with a booming grin. \"That is the {title} magic right there! Thanks a ton, {titled}!\"", "APPLAUD" },
      { "say", "Ha! You rock, {titled}! Living up to that {title} rep in style, {pal}!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head gratefully. \"Generosity worthy of {titled}; my warm gratitude.\"", "BOW" },
      { "say", "Thank you, {titled}. The {title} distinction rests on worthy shoulders.", "THANK" },
    },
    cunning = {
      { "emote", "flashes an impressed wink. \"Smooth move, {titled}. Clearly that {title} badge is not just for show.\"", "CHUCKLE" },
      { "say", "Much appreciated, {titled}; I knew a bearer of the {title} mark would come through.", "THANK" },
    },
    grim = {
      { "emote", "gives a rare approving nod. \"Good work, {titled}. You live up to the {title} name.\"", "NOD" },
      { "say", "Thanks, {titled}. Reliable hands are rare out here.", "THANK" },
    },
    jovial = {
      { "emote", "beams and salutes cheerfully. \"You are amazing, {titled}! Big heartfelt thanks, {pal}!\"", "SALUTE" },
      { "say", "Thank you kindly, {titled}! That {title} charm saved the day!", "THANK" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart warmly. \"May {spirits} bless the kindness of {titled}.\"", "BOW" },
      { "say", "Deep thanks to {titled}. Generosity is the truest jewel in the {title} crown.", "THANK" },
    },
    explorer = {
      { "emote", "salutes brightly in gratitude. \"Much obliged, {titled}! That kind of skill proves the {title} mark!\"", "SALUTE" },
      { "say", "Big thanks, {titled}! Always awesome relying on a true {title}!", "THANK" },
    },
    refined = {
      { "emote", "bows crisply with warm gratitude. \"My sincerest thanks, {titled}. True elegance backs that {title} distinction.\"", "BOW" },
      { "say", "Thank you, {titled}; gracious deeds make any {title} shine brighter.", "THANK" },
    },
    eccentric = {
      { "emote", "claps eagerly with sparkling cheer. \"WHOA, slick move! Thanks a ton, {titled}!\"", "APPLAUD" },
      { "say", "Huge thanks, {titled}! That {title} touch saved the day in style!", "CHEER" },
    },
    zealous = {
      { "emote", "snaps a heartfelt salute. \"Noble assistance, {titled}! You give that {title} name its true fire!\"", "SALUTE" },
      { "say", "My deepest thanks, {titled}! Valor and kindness shine bright together!", "THANK" },
    },
    grizzled = {
      { "emote", "gives a rare approving nod. \"Solid work, {titled}. Earned that {title} mark. Thanks.\"", "NOD" },
      { "say", "Thanks, {titled}. Dependable hands.", "THANK" },
    },
    humble = {
      { "emote", "bows gratefully with a bright smile. \"Thank you so very much, {titled}! Your kindness truly honors the {title} name!\"", "BOW" },
      { "say", "I really appreciate your help, {titled}! Thank you kindly!", "THANK" },
    },
  },
  yw = {
    honorable = {
      { "emote", "bows politely with steady poise. \"Think nothing of it, {titled}. Always an honor to help.\"", "BOW" },
      { "say", "You are welcome, {titled}; courtesy befits the {title} name.", "NOD" },
    },
    boisterous = {
      { "emote", "laughs warmly and waves it off. \"Anytime, {titled}! Happy to back up that {title} banner!\"", "LAUGH" },
      { "say", "No trouble at all, {titled}! Keep strutting that proud {title} style, {pal}!" },
    },
    mystic = {
      { "emote", "offers a serene nod. \"Freely given to {titled}; good turns circle back in time.\"", "BOW" },
      { "say", "No thanks needed, {titled}. May your {title} journey flow smoothly." },
    },
    cunning = {
      { "emote", "winks smoothly. \"Forget it, {titled} - always pays to stay on good terms with the {title} crowd.\"", "CHUCKLE" },
      { "say", "Anytime, {titled}. Chalk it up as mutual respect between savvy travelers." },
    },
    grim = {
      { "emote", "gives a curt nod. \"No need, {titled}. Just keep moving.\"", "NOD" },
      { "say", "Forget it, {titled}. Earn the next round out there." },
    },
    jovial = {
      { "emote", "grins brightly and nods. \"Happy to help {titled} anytime at all, {pal}!\"", "NOD" },
      { "say", "My pleasure, {titled}! Always fun pitching in for someone with that {title} sparkle!" },
    },
    spiritual = {
      { "emote", "bows gently. \"Be at peace, {titled}; what {spirits} offer, we pass onward.\"", "BOW" },
      { "say", "You are most welcome, {titled}. May grace attend your {title} path." },
    },
    explorer = {
      { "emote", "grins warmly and nods. \"Anytime, {titled}! Good travelers always lend a hand to a worthy {title}!\"", "NOD" },
      { "say", "You are welcome, {titled}! Keep blazing bright trails ahead!" },
    },
    refined = {
      { "emote", "inclines the head with crisp courtesy. \"Think nothing of it, {titled}. Good manners befit the {title} company.\"", "BOW" },
      { "say", "Quite welcome, {titled}; happy to be of service anytime." },
    },
    eccentric = {
      { "emote", "nods cheerfully with a big grin. \"No problem at all, {titled}! Helping our shiny {title} is half the fun!\"", "NOD" },
      { "say", "Anytime, {titled}! Keep rocking that awesome {title} energy!" },
    },
    zealous = {
      { "emote", "salutes firmly. \"Gladly given, {titled}! Supporting a proud {title} lifts every banner we share!\"", "SALUTE" },
      { "say", "No thanks needed, {titled}! Stand tall and press onward!" },
    },
    grizzled = {
      { "emote", "gives a curt nod. \"Forget it, {titled}. Just keep moving.\"", "NOD" },
      { "say", "Don't mention it, {titled}. Glad it helped." },
    },
    humble = {
      { "emote", "smiles warmly and bows gently. \"Oh, you are so welcome, {titled}! Always happy to help our wonderful {title}!\"", "BOW" },
      { "say", "My pleasure entirely, {titled}! Wishing you smooth roads ahead." },
    },
  },
  grats = {
    honorable = {
      { "emote", "applauds with a crisp salute. \"Well earned, {titled}! Another fine honor beside the {title} name!\"", "SALUTE" },
      { "say", "Congratulations, {titled}! Truly fitting of the {title} distinction!", "CONGRATULATE" },
    },
    boisterous = {
      { "emote", "raises a booming cheer. \"WOOHOO! {titled} does it again! Pour a round for the {title} legend!\"", "CHEER" },
      { "say", "Huge grats to {titled}! Adding fresh shine to that {title} badge!", "APPLAUD" },
    },
    mystic = {
      { "emote", "applauds softly as faint runes gleam. \"A bright achievement for {titled}. Well done.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}; another worthy line etched beside the {title} title." },
    },
    cunning = {
      { "emote", "claps twice with a slick grin. \"Nice win, {titled}! Collecting accolades like silver coins.\"", "APPLAUD" },
      { "say", "Grats, {titled}! Keeping that {title} reputation polished and pricey.", "CHUCKLE" },
    },
    grim = {
      { "emote", "nods firmly in respect. \"Earned cleanly, {titled}. Solid win.\"", "NOD" },
      { "say", "Well done, {titled}. Worthy of that {title} mark.", "CONGRATULATE" },
    },
    jovial = {
      { "emote", "cheers and claps happily. \"Hooray for {titled}! Big cheers for our shining {title} star!\"", "CHEER" },
      { "say", "Awesome grats, {titled}! You make wearing the {title} name look effortless, {pal}!", "APPLAUD" },
    },
    spiritual = {
      { "emote", "lifts open palms in joyful praise. \"Praise {spirits} for the worthy triumph of {titled}!\"", "CHEER" },
      { "say", "Blessings and warm congratulations to {titled} on this bright milestone.", "BOW" },
    },
    explorer = {
      { "emote", "cheers and salutes proudly. \"Huge milestone, {titled}! Another gleaming mark beside the {title} name!\"", "CHEER" },
      { "say", "Big grats, {titled}! What a peak moment to celebrate!", "APPLAUD" },
    },
    refined = {
      { "emote", "applauds with crisp admiration. \"Well achieved, {titled}. A triumph wholly worthy of the {title} distinction.\"", "APPLAUD" },
      { "say", "Congratulations, {titled}; excellence continues to follow your name.", "CONGRATULATE" },
    },
    eccentric = {
      { "emote", "jumps and cheers loudly. \"WOOHOO! {titled} scores big again! Shine up that {title} trophy!\"", "CHEER" },
      { "say", "Massive grats, {titled}! You make wearing the {title} mark look super fun!", "APPLAUD" },
    },
    zealous = {
      { "emote", "snaps a triumphant salute. \"Glorious victory, {titled}! Another bright honor added to the {title} legacy!\"", "SALUTE" },
      { "say", "Congratulations, {titled}! Well earned through fierce resolve!", "CONGRATULATE" },
    },
    grizzled = {
      { "emote", "nods firmly in approval. \"Earned clean, {titled}. Worthy of that {title} mark.\"", "NOD" },
      { "say", "Grats, {titled}. Solid win.", "CONGRATULATE" },
    },
    humble = {
      { "emote", "claps warmly with bright cheer. \"Congratulations, {titled}! So happy cheering for our amazing {title}!\"", "APPLAUD" },
      { "say", "Hooray for you, {titled}! Wishing you endless joy with that milestone!", "CHEER" },
    },
  },
  wish = {
    honorable = {
      { "emote", "offers a steady salute. \"Good fortune to {titled}; may the day honor the {title} name.\"", "SALUTE" },
      { "say", "May fair winds and fine spoils find {titled} out in {land}.", "BOW" },
    },
    boisterous = {
      { "emote", "pumps a fist with a loud grin. \"Go crush it, {titled}! Luck loves that {title} energy!\"", "CHEER" },
      { "say", "Best of luck to {titled}! May every chest open wide for our {title} friend!", "NOD" },
    },
    mystic = {
      { "emote", "whispers a quick charm of fortune. \"May kind omens gather around {titled} today.\"", "NOD" },
      { "say", "Good fortune, {titled}; the threads tilt warmly toward the {title} crest.", "NOD" },
    },
    cunning = {
      { "emote", "flips a lucky coin with a sly smile. \"May the rolls go high and the trouble stay low, {titled}.\"", "CHUCKLE" },
      { "say", "Best of luck, {titled}. Let that {title} name intimidate the dice.", "NOD" },
    },
    grim = {
      { "emote", "nods once with quiet steadiness. \"May your steel hold and your luck stay true, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Return with the prize.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Fingers crossed for {titled}! Go score something epic, {pal}!\"", "CHEER" },
      { "say", "Sending top luck to {titled}! May fortune smile bright on that {title} badge!", "NOD" },
    },
    spiritual = {
      { "emote", "bows in quiet prayer. \"May {spirits} watch over every turn of the road for {titled}.\"", "BOW" },
      { "say", "Go with the gentle blessing of {spirits}, {titled}; may fortune meet your stride.", "NOD" },
    },
    explorer = {
      { "emote", "salutes brightly toward the horizon. \"Fair winds and lucky rolls to {titled}! Go claim great spoils!\"", "SALUTE" },
      { "say", "Best of luck out there, {titled}! May fortune smile bright on the {title} name!", "NOD" },
    },
    refined = {
      { "emote", "offers a graceful bow of fortune. \"May favorable odds and fine treasures greet {titled} today.\"", "BOW" },
      { "say", "Wishing smooth victories and rare spoils to {titled}.", "NOD" },
    },
    eccentric = {
      { "emote", "wiggles lucky fingers cheerfully. \"Sending sparkling crit-luck to {titled}! Go grab something legendary!\"", "CHEER" },
      { "say", "Good luck, {titled}! May every chest burst wide open for our {title}!", "NOD" },
    },
    zealous = {
      { "emote", "raises a bold fist in salute. \"Fortune and triumph to {titled}! Let every trail yield to the {title} crest!\"", "SALUTE" },
      { "say", "May glory crown your path today, {titled}!", "NOD" },
    },
    grizzled = {
      { "emote", "nods once with steady focus. \"May your edge hold and your luck stay sharp, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Come back with spoils.", "NOD" },
    },
    humble = {
      { "emote", "waves warmly for good fortune. \"Wishing you the very best luck today, {titled}! Cheering for our {title}!\"", "WAVE" },
      { "say", "Best of luck on your quest, {titled}! Hope every roll turns out bright!", "NOD" },
    },
  },
  rest = {
    honorable = {
      { "emote", "gestures courteously toward camp. \"Take a brief rest by the fire, {titled}.\"", "NOD" },
      { "say", "Pause and catch your breath, {titled}; wisdom honors the quiet moment." },
    },
    boisterous = {
      { "emote", "grins and pats a log by the fire. \"Grab a snack, {titled}! Even {title} legends need fuel!\"", "LAUGH" },
      { "say", "Short break time, {titled}! Top off and swap a story about earning that {title} title!" },
    },
    mystic = {
      { "emote", "settles calmly beside the warm glow. \"Rest a moment in stillness, {titled}.\"" },
      { "say", "Breathe easy for a spell, {titled}; calm restores every weary spirit." },
    },
    cunning = {
      { "emote", "leans back with an easy smirk. \"Smart breather, {titled} - recharge now, shine later.\"", "CHUCKLE" },
      { "say", "Take a minute, {titled}. Patch your boots and keep that {title} polish fresh." },
    },
    grim = {
      { "emote", "checks gear with a short nod. \"Rest while we can, {titled}. Road gets rougher ahead.\"", "NOD" },
      { "say", "Drink up and mend gear, {titled}. Short pause, then back at it." },
    },
    jovial = {
      { "emote", "waves happily from the campfire. \"Break time, {titled}! Cozy up by the embers, {pal}!\"", "WAVE" },
      { "say", "Catch a quick breather, {titled}! Tell us how you won that cool {title} title!" },
    },
    spiritual = {
      { "emote", "bows softly toward the firelight. \"Rest in serene comfort, {titled}; let {spirits} renew you.\"", "BOW" },
      { "say", "Pause beside the embers, {titled}; quiet gratitude mends body and mind." },
    },
    explorer = {
      { "emote", "unrolls a map beside the campfire. \"Smart pause, {titled}! Share how you earned that {title} badge while we refuel!\"", "NOD" },
      { "say", "Take a cozy breather, {titled}; long journeys reward steady pacing." },
    },
    refined = {
      { "emote", "gestures courteously toward the warm embers. \"Do pause and refresh yourself, {titled}. Composed pacing befits the {title} station.\"", "BOW" },
      { "say", "Rest comfortably a moment, {titled}; rushing only dulls fine form." },
    },
    eccentric = {
      { "emote", "perches happily by the firelight. \"Snack break time, {titled}! Even fancy {title} heroes love toasted campfire snacks!\"", "CHEER" },
      { "say", "Take five, {titled}! Recharge that awesome {title} sparkle!" },
    },
    zealous = {
      { "emote", "nods firmly toward the fire. \"Mend and breathe deep, {titled}! Then we rise ready for glory!\"", "NOD" },
      { "say", "Brief halt, {titled}; renew your fire beneath the {title} banner!" },
    },
    grizzled = {
      { "emote", "checks gear straps with a brief nod. \"Rest while the trail is quiet, {titled}.\"", "NOD" },
      { "say", "Eat, drink, top off, {titled}. Short pause." },
    },
    humble = {
      { "emote", "smiles warmly beside the campfire. \"Please sit and rest cozy by the fire, {titled} - no rush at all!\"", "NOD" },
      { "say", "Take a nice calm breather, {titled}; glad to share the hearth with you." },
    },
  },
  onward = {
    honorable = {
      { "emote", "salutes crisply and faces the road. \"Lead on, {titled}! We follow the {title} standard forward!\"", "SALUTE" },
      { "say", "Onward alongside {titled}! Let us meet whatever waits ahead with pride.", "CHEER" },
    },
    boisterous = {
      { "emote", "lets out a spirited cheer. \"Time to roll with {titled}! Let's show them that {title} spirit!\"", "CHEER" },
      { "say", "Forward march, crew! With {titled} on the trail, adventure starts now!" },
    },
    mystic = {
      { "emote", "gestures smoothly toward the horizon. \"The way clears before {titled}; let us step forth.\"" },
      { "say", "Onward beside {titled}; fresh horizons answer the {title} stride." },
    },
    cunning = {
      { "emote", "grins and motions down the lane. \"After you, {titled} - let that {title} presence open the way!\"", "CHUCKLE" },
      { "say", "Let's move, {titled}! Plenty of glory and silver waiting down the trail." },
    },
    grim = {
      { "emote", "gives a curt march nod. \"Eyes ahead, {titled}. Let's move.\"", "NOD" },
      { "say", "Onward, {titled}. No sense standing still." },
    },
    jovial = {
      { "emote", "hops forward with a bright wave. \"Here we go, {titled}! Adventure waits for no one, {pal}!\"", "CHEER" },
      { "say", "Let us roll out, {titled}! Always a great ride traveling with our {title} friend!" },
    },
    spiritual = {
      { "emote", "lifts a calm blessing for the journey. \"Step forward together with {titled}; {spirits} guide our feet.\"", "BOW" },
      { "say", "Onward in harmony beside {titled}, carrying the {title} honor ahead." },
    },
    explorer = {
      { "emote", "points eagerly down the open road. \"Lead the way, {titled}! Fresh trails wait for the {title} stride!\"", "SALUTE" },
      { "say", "Forward together with {titled}! Adventure calls our {title} onward!", "CHEER" },
    },
    refined = {
      { "emote", "gestures gracefully toward the road ahead. \"After you, {titled}. Let us proceed with proper {title} poise.\"", "BOW" },
      { "say", "Onward beside {titled}; fine company elevates every league." },
    },
    eccentric = {
      { "emote", "bounces forward waving brightly. \"ROLL OUT WITH {titled}! Let's go make shiny new {title} memories!\"", "CHEER" },
      { "say", "Off we zoom, {titled}! Adventure never waits long for our {title}!" },
    },
    zealous = {
      { "emote", "snaps a bold march salute. \"Advance beside {titled}! Let the {title} standard shine at the front!\"", "SALUTE" },
      { "say", "Forward to triumph with {titled}! Nothing stands in our path!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a curt march nod. \"Eyes ahead, {titled}. Time to move.\"", "NOD" },
      { "say", "Onward, {titled}. Let's clear the road." },
    },
    humble = {
      { "emote", "steps forward warmly beside {titled}. \"Right behind you, {titled}! Wishing us a smooth, joyful journey ahead!\"", "WAVE" },
      { "say", "Ready whenever you are, {titled}! Glad to walk the road together." },
    },
  },
  welcome = {
    honorable = {
      { "emote", "offers a proud welcoming salute. \"Welcome to our fellowship, {titled}! The {title} name honors our hall.\"", "SALUTE" },
      { "say", "Warmest welcome, {titled}! Proud to count the {title} crest among our own.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers loudly and claps. \"HEY! {titled} just joined the party! Make room at the long table!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Love seeing that {title} title lighting up our lineup!", "APPLAUD" },
    },
    mystic = {
      { "emote", "bows with serene warmth. \"A fortunate turning brings {titled} into our circle. Welcome.\"", "BOW" },
      { "say", "Welcome among us, {titled}; every distinct {title} thread enriches our tapestry." },
    },
    cunning = {
      { "emote", "applauds with a pleased grin. \"Welcome in, {titled}. Always smart bringing that {title} prestige aboard.\"", "APPLAUD" },
      { "say", "Glad to see {titled} join the crew! Grab a chair and settle right in.", "CHUCKLE" },
    },
    grim = {
      { "emote", "gives a solid nod of welcome. \"Welcome, {titled}. Good to have proven company around the fire.\"", "NOD" },
      { "say", "Glad you joined us, {titled}. Pull up a bench and stay sharp." },
    },
    jovial = {
      { "emote", "waves cheerfully and cheers. \"Welcome home, {titled}! So happy to have our awesome {title} here!\"", "CHEER" },
      { "say", "Big joyful welcome to {titled}! Make yourself right at home, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows in open hospitality. \"Welcome to our hearth, {titled}. May {spirits} bless your stay.\"", "BOW" },
      { "say", "Peace and welcome to {titled}; our hall shines brighter for the {title} honor you carry." },
    },
    explorer = {
      { "emote", "salutes brightly in welcome. \"Welcome aboard, {titled}! Proud to count that {title} crest in our crew!\"", "SALUTE" },
      { "say", "Welcome to the group, {titled}! Ready for grand trails together!", "CHEER" },
    },
    refined = {
      { "emote", "bows with gracious warmth. \"Welcome to our fellowship, {titled}. Your {title} distinction graces our hall.\"", "BOW" },
      { "say", "Delighted to welcome {titled} among us; do make yourself comfortable." },
    },
    eccentric = {
      { "emote", "claps and cheers excitedly. \"WOO! {titled} joined our crew! Break out the fancy mugs for our {title}!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Our lineup just got way sparklier!", "APPLAUD" },
    },
    zealous = {
      { "emote", "snaps a spirited salute of welcome. \"Welcome beneath our banner, {titled}! That proud {title} spirit strengthens us all!\"", "SALUTE" },
      { "say", "Hail and welcome, {titled}! Together our banner shines invincible!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a solid welcome nod. \"Welcome in, {titled}. Good having proven company around the fire.\"", "NOD" },
      { "say", "Glad to have {titled} in the lineup. Pull up a seat." },
    },
    humble = {
      { "emote", "waves warmly with a bright smile. \"Welcome to our family, {titled}! So happy having our wonderful {title} here!\"", "WAVE" },
      { "say", "Warmest welcome, {titled}! Make yourself right at home with friends!", "CHEER" },
    },
  },
  buff = {
    honorable = {
      { "emote", "weaves a crisp protective boon with a bow. \"Strength to {titled} - worthy of the {title} name.\"", "BOW" },
      { "say", "Take this ward, {titled}; may it guard the {title} banner on every road.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins as bright magic wraps %t. \"Fresh boost for {titled}! Keep that {title} glow blazing!\"", "CHEER" },
      { "say", "All powered up, {titled}! Go show {land} what that {title} title means, {pal}!" },
    },
    mystic = {
      { "emote", "channels a clear rune toward %t. \"A steady enchantment for {titled}, tuned with care.\"" },
      { "say", "Receive this ward, {titled}; may its weave bolster every step ahead." },
    },
    cunning = {
      { "emote", "flicks a tidy charm with a wink. \"A little extra polish for {titled} - keeps the {title} badge gleaming.\"", "CHUCKLE" },
      { "say", "Topped you up, {titled}. Go put that extra spark to clever use." },
    },
    grim = {
      { "emote", "sets a sturdy ward with a curt nod. \"There, {titled}. Should keep you standing.\"", "NOD" },
      { "say", "Ward is up on {titled}. Put it to work." },
    },
    jovial = {
      { "emote", "sends a bright shimmer and cheerful wave. \"Fresh sparkle for {titled}! Go get 'em, {pal}!\"", "WAVE" },
      { "say", "All buffed and shiny, {titled}! Nothing dims that {title} luster!" },
    },
    spiritual = {
      { "emote", "raises a serene blessing over %t. \"May {spirits} fortify and shelter {titled} on the road.\"", "BOW" },
      { "say", "Receive this quiet grace, {titled}, to sustain the {title} journey." },
    },
    explorer = {
      { "emote", "layers a crisp trail ward onto %t. \"Fresh boost for {titled}! Keep that {title} crest shining out on the road!\"", "SALUTE" },
      { "say", "All topped up for adventure, {titled} - enjoy the journey!" },
    },
    refined = {
      { "emote", "weaves a sleek enchantment with a graceful bow. \"A refined ward for {titled}, matching the {title} poise.\"", "BOW" },
      { "say", "Accept this crisp blessing, {titled}; every fine journey merits proper polish." },
    },
    eccentric = {
      { "emote", "zaps dazzling sparkles onto %t. \"FRESH MAGIC GLOW FOR {titled}! Now that {title} badge really pops!\"", "CHEER" },
      { "say", "Sparkled up and ready, {titled}! Go light up {land}!" },
    },
    zealous = {
      { "emote", "seals a resolute ward with a salute. \"Bear this fierce blessing, {titled}, and honor the {title} name!\"", "SALUTE" },
      { "say", "Walk fortified, {titled}! Let no peril dim that {title} crest!" },
    },
    grizzled = {
      { "emote", "drops a practical ward with a brief nod. \"Ward up, {titled}. Stay standing.\"", "NOD" },
      { "say", "Topped off, {titled}. Put it to work." },
    },
    humble = {
      { "emote", "places a gentle, warm blessing onto %t. \"Here is a fresh ward for your journey, {titled} - stay safe out there!\"", "WAVE" },
      { "say", "All covered with a fresh blessing, {titled}! Glad to look out for our {title}." },
    },
  },
}

return CL
