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
      { "emote", "raises an open palm in gentle blessing toward %t. \"Peace to you, %t. May {spirits} light every mile of your climb.\"", "WAVE" },
      { "say", "Greetings, %t. Walk with patience and gratitude, and {spirits} will carry you far.", "BOW" },
    },
  },
  bye = {
    honorable = {
      { "emote", "offers %t a crisp parting salute. \"Ride safe, %t. Keep your shield up and your word true.\"", "SALUTE" },
      { "say", "{Farewell}, %t. Make {home} proud out there on the frontier.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves a big farewell to %t. \"Go knock some skulls, %t! Come back with trophies and tall tales!\"", "WAVE" },
      { "say", "Off with you, %t! Next time we cross paths I expect you twice as fierce!", "CHEER" },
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
  },
  thanks = {
    honorable = {
      { "emote", "bows with genuine respect to %t. \"My thanks, %t. A noble heart matters more than seasoned steel.\"", "BOW" },
      { "say", "Well done and thank you, %t. You carry yourself like a true champion already.", "THANK" },
    },
    boisterous = {
      { "emote", "lets out a booming laugh and pats %t on the back. \"Now THAT is how you pitch in, %t! Thanks a heap!\"", "LAUGH" },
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
  },
  wish = {
    honorable = {
      { "emote", "rests a steady hand over the heart for %t. \"Fortune and courage to you, %t. May your blade and resolve stay true.\"", "SALUTE" },
      { "say", "Good luck out there, %t. Fight smart, trust your instincts, and win the day." },
    },
    boisterous = {
      { "emote", "pumps a fist toward %t. \"Give them a proper walloping, %t! Luck favors the bold!\"", "CHEER" },
      { "say", "Go get the good drops, %t! May every chest burst open with upgrades!", "FLEX" },
    },
    mystic = {
      { "emote", "murmurs a quick charm of fortune for %t. \"May the threads bend kindly around your steps, %t.\"" },
      { "say", "Good fortune, %t. Keep your eyes open and the hidden paths will show themselves." },
    },
    cunning = {
      { "emote", "flips a lucky copper toward %t with a grin. \"Heads you win, tails they drop purple gear, %t. Good hunting.\"", "CHUCKLE" },
      { "say", "Best of luck, %t. Pull clean, loot fast, and leave no silver behind." },
    },
    grim = {
      { "emote", "nods once to %t. \"May your heals land and your blade hold, %t. Do not get cocky.\"", "NOD" },
      { "say", "Good luck, %t. Watch the patrols and keep an escape route clear." },
    },
    jovial = {
      { "emote", "wishes %t well with a big cheerful wave. \"Fingers crossed for you, %t! May the dice roll sky-high!\"", "CHEER" },
      { "say", "Best of luck on the climb, %t! Go snag a shiny new upgrade, {pal}!" },
    },
    spiritual = {
      { "emote", "lifts a quiet prayer toward %t. \"May {spirits} watch over your road and bless your pack, %t.\"", "BOW" },
      { "say", "Go with the blessing of {spirits}, %t. Fortune walks beside a humble heart." },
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
  },
  welcome = {
    honorable = {
      { "emote", "extends a steadfast hand to %t. \"Welcome to our banner, %t. You will find staunch mentors at every table here.\"", "SALUTE" },
      { "say", "Welcome aboard, %t! Stand with {folk} and we will help forge you into a hero.", "CHEER" },
    },
    boisterous = {
      { "emote", "raises a mug high toward %t. \"A fresh recruit! Welcome to the loud table, %t - we will have you raid-ready in no time!\"", "CHEER" },
      { "say", "Welcome in, %t! Ask anything, grab a seat, and let us get you geared and roaring!", "LAUGH" },
    },
    mystic = {
      { "emote", "inclines the head as warm candlelight flickers around %t. \"Welcome to our circle, %t. Your journey finds a true hearth here.\"", "BOW" },
      { "say", "Well come, %t. Many wise voices wait here to guide your rising star." },
    },
    cunning = {
      { "emote", "grins approvingly at %t. \"Smartest guild move you could make, %t. Welcome in - ask before you overpay on the auction house.\"", "CHUCKLE" },
      { "say", "Welcome to the crew, %t. Stick close and we will teach you every shortcut worth knowing." },
    },
    grim = {
      { "emote", "gives %t a firm nod of acceptance. \"Welcome to the ranks, %t. Speak up when you need backup; we do not leave recruits behind.\"", "NOD" },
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
  },
  bye = {
    honorable = {
      { "emote", "raises a fist to the chest in parting salute to %t. \"Until the next campaign, %t. Hold the line.\"", "SALUTE" },
      { "say", "{Farewell}, %t. May your blade stay keen until the war horns call us together again.", "WAVE" },
    },
    boisterous = {
      { "emote", "raises a parting mug toward %t. \"Catch you at the next boss kill, %t! Do not hog all the glory!\"", "CHEER" },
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
  },
  thanks = {
    honorable = {
      { "emote", "salutes %t with deep regard. \"My thanks, %t. That was the touch of a true master.\"", "SALUTE" },
      { "say", "Thank you, %t. It is a privilege to rely on hands as steady as yours.", "THANK" },
    },
    boisterous = {
      { "emote", "claps %t on the shoulder with a wide grin. \"Smooth as polished steel, %t! That is why veterans get it done!\"", "LAUGH" },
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
  },
  wish = {
    honorable = {
      { "emote", "salutes %t solemnly. \"May fortune match your steel today, %t. Bring home the victory.\"", "SALUTE" },
      { "say", "Fair winds and high rolls to you, %t. Show those raid halls how veterans fight." },
    },
    boisterous = {
      { "emote", "pounds the chest and grins at %t. \"Go crack some endgame skulls, %t! May the loot table shower you in purple!\"", "CHEER" },
      { "say", "Good luck in there, %t! Roll a hundred and leave no boss standing!", "FLEX" },
    },
    mystic = {
      { "emote", "traces a sigil of fortune toward %t. \"May the dice of fate fall cleanly in your favor, %t.\"" },
      { "say", "Good fortune, %t. Even veterans welcome a kindly omen before the gates open." },
    },
    cunning = {
      { "emote", "taps a lucky coin toward %t. \"May your drops be rare, your wipes zero, and your rolls ninety-nine, %t.\"", "CHUCKLE" },
      { "say", "Best of luck, %t. Grab the good loot before the other rollers wake up." },
    },
    grim = {
      { "emote", "gives %t a grave nod. \"May your flasks hold and the boss drop what you bled for, %t.\"", "NOD" },
      { "say", "Good luck, %t. Come back with spoils, not repair bills." },
    },
    jovial = {
      { "emote", "gives %t a cheerful thumbs-up wave. \"Sending maximum loot luck your way, %t! Go snag that dream drop!\"", "CHEER" },
      { "say", "Good luck out there, %t! May every boss tonight feel extra generous!" },
    },
    spiritual = {
      { "emote", "bows in quiet blessing toward %t. \"May {spirits} steady your hand and crown your labor with joy, %t.\"", "BOW" },
      { "say", "Go with the favor of {spirits}, %t. Fortune rewards a steadfast soul." },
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
  },
  welcome = {
    honorable = {
      { "emote", "salutes %t with proud formality. \"Welcome to our banner, %t. A veteran of your caliber strengthens every shield in our hall.\"", "SALUTE" },
      { "say", "Well met and welcome, %t! Our roster grows prouder with your name beside ours.", "CHEER" },
    },
    boisterous = {
      { "emote", "raises a frothy mug toward %t. \"NOW we are talking! Welcome to the guild, %t - the raid bosses just started sweating!\"", "CHEER" },
      { "say", "Welcome aboard, %t! Grab a war horn and pull up a chair with the heavy hitters!", "LAUGH" },
    },
    mystic = {
      { "emote", "bows warmly to %t. \"Welcome to our circle, %t. Wise hands and seasoned power are always cherished here.\"", "BOW" },
      { "say", "Well come, %t. Our banners shine brighter when experienced stars align." },
    },
    cunning = {
      { "emote", "grins broadly at %t. \"Welcome in, %t. Always nice recruiting someone who already knows not to stand in the fire.\"", "CHUCKLE" },
      { "say", "Glad to have another pro on the roster, %t. Welcome to the crew!" },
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
  },
  bye = {
    honorable = {
      { "emote", "offers %t a crisp parting bow. \"Safe roads, %t. I will train hard to stand beside you one day.\"", "BOW" },
      { "say", "{Farewell}, %t! May your legend grow brighter with every campaign.", "SALUTE" },
    },
    boisterous = {
      { "emote", "waves furiously after %t. \"Catch you later, %t! Next time we meet, I am bringing twice the muscle!\"", "WAVE" },
      { "say", "Go crush a raid boss for me, %t! I will be up there soon enough!", "CHEER" },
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
  },
  wish = {
    honorable = {
      { "emote", "salutes %t earnestly. \"May victory crown your banner today, %t! Fight gloriously!\"", "SALUTE" },
      { "say", "Good fortune to you, %t. May the toughest bosses fall before your stride." },
    },
    boisterous = {
      { "emote", "pumps both fists cheering on %t. \"Go smash those endgame monsters, %t! Show them who rules Azeroth!\"", "CHEER" },
      { "say", "Good luck out there, %t! Bring back a trophy bigger than my whole pack!", "ROAR" },
    },
    mystic = {
      { "emote", "sends a bright spark of fortune toward %t. \"May ancient luck bend around your blade today, %t.\"" },
      { "say", "May the omens shine warmly on your quest, %t. Even heroes deserve fair winds." },
    },
    cunning = {
      { "emote", "flips a lucky coin for %t with a grin. \"May every boss drop its rarest shiny for you today, %t!\"", "CHUCKLE" },
      { "say", "Best of luck, %t! Roll high and dodge the big repair bills!" },
    },
    grim = {
      { "emote", "gives %t a respectful nod. \"Good hunting out there, %t. Give those raid beasts hell.\"", "NOD" },
      { "say", "May your strikes land clean and true, %t. Come back loaded with spoils." },
    },
    jovial = {
      { "emote", "waves cheerily and crosses fingers for %t. \"Sending all my rookie luck your way, %t! Go get the epic loot!\"", "CHEER" },
      { "say", "Best of luck, %t! Rooting for our champion from down here on the climb!" },
    },
    spiritual = {
      { "emote", "bows in sincere blessing toward %t. \"May {spirits} shield your mighty path and reward your courage, %t.\"", "BOW" },
      { "say", "Go blessed by {spirits}, %t. May good fortune follow every step you take." },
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
  },
  welcome = {
    honorable = {
      { "emote", "salutes %t with wide-eyed pride. \"Welcome to our banner, %t! Having a hero of your stature join us is an honor!\"", "SALUTE" },
      { "say", "Welcome aboard, %t! Every climber in the guild just stood a little taller!", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers loudly and waves %t in. \"WHOA! We just recruited a REAL champion! Welcome to the hall, %t!\"", "CHEER" },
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
      { "emote", "gives %t a firm, respectful nod. \"Welcome to the guild, %t. Glad to have a real veteran on our side.\"", "NOD" },
      { "say", "Good to have heavy steel joining the ranks, %t. Welcome." },
    },
    jovial = {
      { "emote", "waves enthusiastically and beams at %t. \"Yay! A real hero joined our guild! Welcome home, %t!\"", "CHEER" },
      { "say", "Welcome to the family, %t! Hope you do not mind us rookies admiring your shiny gear!" },
    },
    spiritual = {
      { "emote", "bows warmly in blessing to %t. \"Welcome to our hearth, %t. {Spirits} have sent a true guardian to our hall.\"", "BOW" },
      { "say", "Welcome among friends, %t. May your wisdom bless everyone climbing behind you." },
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
  },
}

-- ================================================================= VENDOR ==
-- Custom Vendor / Merchant NPC RP lines: 5 kinds x 7 voices x 4 lines (2 named %t + 2 untargeted) = 140 lines.
CL.VENDOR_LINES = {
  hello = {
    honorable = {
      { "emote", "inclines the head courteously to %t across the counter. \"Good day, %t. Show me your finest provisions.\"", "BOW" },
      { "say", "Well met, %t. Honest coin for honest wares - let us do business.", "WAVE" },
      { "emote", "sets a heavy pack squarely by the counter. \"Good day, merchant. I come seeking sturdy supplies.\"", "NOD" },
      { "say", "Greetings, shopkeep. Fair silver waits for reliable gear and clean provisions.", "WAVE" },
    },
    boisterous = {
      { "emote", "slams a bulging sack of dungeon loot onto %t's counter. \"HA! Good day, %t! Hope your strongbox is deep today!\"", "WAVE" },
      { "say", "Hail, %t! Clear the shelves - I have silver to spend and bags bursting with junk!", "LAUGH" },
      { "emote", "grins wide and thumps a heavy coin pouch on the counter. \"Shopkeep! Show me the good stuff!\"", "CHEER" },
      { "say", "Good day, merchant! Fresh off the road and ready to trade - what is hot on the rack today?", "WAVE" },
    },
    mystic = {
      { "emote", "steps quietly before %t's stall and studies the shelves. \"Well met, %t. What curios and reagents wait here today?\"", "BOW" },
      { "say", "Greetings, %t. Show me what rare powders and tools fate placed in your stock.", "WAVE" },
      { "emote", "traces a glance over the cluttered counter. \"Peace to this shop. I seek reagents and quiet trade.\"", "NOD" },
      { "say", "Well met, keeper of wares. Let us see what useful remnants rest upon your shelves." },
    },
    cunning = {
      { "emote", "leans an elbow on %t's counter with a sly grin. \"Hello, %t. Show me the real stock - not the tourist prices.\"", "CHUCKLE" },
      { "say", "Good to see you, %t. Ready to buy my finest grey dungeon rocks for top silver?", "WAVE" },
      { "emote", "flips a shiny silver piece across the knuckles at the counter. \"Hey there, shopkeep. Let us talk bargains.\"", "CHUCKLE" },
      { "say", "Greetings, merchant. Bring out the good supplies and put away the marked-up ledger." },
    },
    grim = {
      { "emote", "drops a blood-dusted pack by %t's counter with a dull thud. \"Good day, %t. Need supplies, repairs, and empty bags.\"", "NOD" },
      { "say", "Well met, %t. Take this dungeon scrap and patch up what is left of my armor." },
      { "emote", "sets battered gear onto the counter without ceremony. \"Merchant. Let us trade quick; the road is waiting.\"", "NOD" },
      { "say", "Good day, shopkeep. Show me what keeps a traveler breathing out in {land}." },
    },
    jovial = {
      { "emote", "waves cheerfully across the counter to %t. \"Hiya, %t! My bags are bursting - ready for a friendly trade?\"", "WAVE" },
      { "say", "Good day, %t! Always love stopping by your stall between adventures!", "CHEER" },
      { "emote", "beams at the neatly stacked shelves. \"Hello there, shopkeep! What treats and supplies are fresh today?\"", "WAVE" },
      { "say", "Hey there, merchant! I brought a whole pile of mystery monster bits and a smile!" },
    },
    spiritual = {
      { "emote", "bows peacefully before %t's stall. \"Peace to your trade, %t. May {spirits} bless the goods passing between us.\"", "BOW" },
      { "say", "Greetings, %t. I come with humble gratitude to restock for the road ahead.", "WAVE" },
      { "emote", "inclines the head respectfully at the counter. \"Blessings on your shop and craft. Let us trade fairly.\"", "BOW" },
      { "say", "Peace to you, merchant. May honest exchange bring comfort to both our hearths." },
    },
  },
  thanks = {
    honorable = {
      { "emote", "bows gratefully to %t and clasps the coin pouch shut. \"My thanks, %t. Fair trade and fine service.\"", "BOW" },
      { "say", "Thank you, %t. Honest merchants like you keep every campaign supplied.", "THANK" },
      { "emote", "gives a crisp nod across the counter. \"A fair bargain, merchant. My gratitude for sturdy wares.\"", "THANK" },
      { "say", "Thank you kindly, shopkeep. Good steel and honest scales deserve every copper." },
    },
    boisterous = {
      { "emote", "claps a hand on %t's counter with a booming grin. \"Keep the change, %t! Best shop in {home}!\"", "LAUGH" },
      { "say", "Much obliged, %t! My pack is lighter and my coin purse is singing!", "THANK" },
      { "emote", "hoists the freshly stocked pack with a cheer. \"Now THAT is service, shopkeep! Thanks a heap!\"", "CHEER" },
      { "say", "Ha! Fair coin and crisp gear - you are a lifesaver, merchant!", "THANK" },
    },
    mystic = {
      { "emote", "inclines the head softly to %t. \"My thanks, %t. These stores will serve well when the veil grows thin.\"", "BOW" },
      { "say", "Thank you, %t. A tidy exchange leaves both sides in clean balance.", "THANK" },
      { "emote", "tucks the fresh reagents neatly into a satchel. \"My gratitude, merchant. Well weighed and well met.\"", "THANK" },
      { "say", "Thank you, keeper of wares. Every reagent accounted for, every copper balanced." },
    },
    cunning = {
      { "emote", "pockets the silver with a satisfied wink at %t. \"Pleasure doing business, %t - we both walk away grinning.\"", "CHUCKLE" },
      { "say", "Thanks, %t! Keep the change and remember my face next time a rare bargain rolls in.", "THANK" },
      { "emote", "counts the fresh coin swiftly and smirks. \"Smooth trade, shopkeep. Much appreciated.\"", "CHUCKLE" },
      { "say", "Thanks for the quick deal, merchant. Clean copper, zero fuss.", "THANK" },
    },
    grim = {
      { "emote", "tests the freshly mended straps and nods to %t. \"Solid work, %t. Worth the coin. Thanks.\"", "NOD" },
      { "say", "Much obliged, %t. Bags empty, armor patched - that is all I needed.", "THANK" },
      { "emote", "slings the pack back over one shoulder with a terse nod. \"Fair price, merchant. Thanks.\"", "NOD" },
      { "say", "Appreciate the quick repairs and supplies, shopkeep.", "THANK" },
    },
    jovial = {
      { "emote", "beams warmly and waves thanks to %t. \"Thank you so much, %t! Keep the extra copper for a hot cider!\"", "THANK" },
      { "say", "You are the best, %t! Nothing beats fresh bags and a friendly shopkeep!", "CHEER" },
      { "emote", "pats the newly organized pack happily. \"Thanks a bunch, merchant! You always take great care of travelers!\"", "THANK" },
      { "say", "Thank you kindly, shopkeep! Everything fits neatly and smells brand new!" },
    },
    spiritual = {
      { "emote", "presses a palm to the heart before %t. \"May {spirits} prosper your stall, %t. My deepest thanks.\"", "BOW" },
      { "say", "Thank you, %t. May every coin spent here bring warmth to your hearth.", "THANK" },
      { "emote", "bows serenely across the counter. \"Gratitude for your labor and honest wares, merchant.\"", "BOW" },
      { "say", "Thank you, shopkeep. {Spirits} bless hands that keep travelers provisioned.", "THANK" },
    },
  },
  bye = {
    honorable = {
      { "emote", "offers %t a respectful parting salute. \"Farewell, %t. May brisk trade fill your ledger until my return.\"", "SALUTE" },
      { "say", "{Farewell}, %t. I will return after the next campaign with fresh spoils to trade.", "WAVE" },
      { "emote", "inclines the head and turns toward the doorway. \"Good day, merchant. Keep your shelves well guarded.\"", "BOW" },
      { "say", "{Farewell}, shopkeep. Until the road brings me back to your counter.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves a big goodbye to %t from the shop door. \"See you after the next dungeon run, %t - start counting silver!\"", "WAVE" },
      { "say", "Catch you later, %t! Next haul is going to be twice as heavy!", "CHEER" },
      { "emote", "hefts the pack with a grin and heads out. \"Stay busy, shopkeep! I will be back with more monster loot soon!\"", "WAVE" },
      { "say", "Off to bash more monsters, merchant! Keep the forge hot for my return!", "LAUGH" },
    },
    mystic = {
      { "emote", "bows quietly in parting toward %t. \"Walk in steady fortune, %t. I shall return when my pouches empty.\"", "BOW" },
      { "say", "{Farewell}, %t. May quiet prosperity linger within your walls.", "WAVE" },
      { "emote", "turns softly away from the counter. \"Peace to this stall until our next exchange.\"", "WAVE" },
      { "say", "{Farewell}, merchant. Keep a few rare curios tucked aside for my next visit." },
    },
    cunning = {
      { "emote", "tips two fingers to the brow toward %t. \"See you soon, %t. Keep my regular discount warmed up!\"", "WAVE" },
      { "say", "Later, %t! Do not spend all my repair gold in one tavern!", "CHUCKLE" },
      { "emote", "steps back from the counter with a playful wink. \"Stay sharp, shopkeep - I will be back after the next loot run.\"", "WAVE" },
      { "say", "Catch you next haul, merchant. Keep the good stock under the counter for me." },
    },
    grim = {
      { "emote", "gives %t a curt parting nod. \"Until the next wipe, %t. Keep the anvil ready.\"", "NOD" },
      { "say", "{Farewell}, %t. Back to the grind.", "WAVE" },
      { "emote", "turns sharply toward the road outside. \"Good trade, shopkeep. I will be back with more dents soon enough.\"", "NOD" },
      { "say", "Stay safe behind the counter, merchant. Out there is rougher." },
    },
    jovial = {
      { "emote", "waves enthusiastically back at %t. \"Bye, %t! Save me a smile and a stack of snacks for next trip!\"", "WAVE" },
      { "say", "See you after the next dungeon, %t! Wishing you tons of happy customers!", "CHEER" },
      { "emote", "skips toward the door with a cheerful wave. \"Take care, shopkeep! Always fun stopping in!\"", "WAVE" },
      { "say", "Bye for now, merchant! I will bring back even weirder grey loot next time!" },
    },
    spiritual = {
      { "emote", "bows warmly in parting to %t. \"May {spirits} bless your house and ledger, %t. {Farewell}.\"", "BOW" },
      { "say", "{Farewell}, %t. May peace and abundance fill your shop each day.", "WAVE" },
      { "emote", "raises a gentle parting hand at the doorway. \"Walk in grace, merchant. Until our paths cross again.\"", "BOW" },
      { "say", "{Farewell}, shopkeep. May {spirits} reward your steady craft." },
    },
  },
  sorry = {
    honorable = {
      { "emote", "bows apologetically to %t and wipes dungeon mud from the counter. \"My apologies, %t, for bringing road grime into your shop.\"", "BOW" },
      { "say", "Forgive me, %t - I seem to have tracked dust and chipped teeth all over your fine table." },
      { "emote", "steps back politely from the counter. \"Pardon the mess, merchant. Dungeon spoils rarely travel clean.\"", "BOW" },
      { "say", "My apologies, shopkeep - I miscounted my silver and held up your counter." },
    },
    boisterous = {
      { "emote", "winces and sweeps a heap of broken bones aside on %t's counter. \"Whoops! Sorry about the slime, %t - fresh out of the cave!\"", "LAUGH" },
      { "say", "My bad, %t! Didn't mean to dump half a swamp onto your clean table!" },
      { "emote", "rubs the back of the neck with a sheepish grin. \"Sorry, shopkeep! Forgot my coin pouch was lighter than my appetite!\"", "SHY" },
      { "say", "Oops, pardon the mud, merchant - I ran straight here from a very messy brawl!" },
    },
    mystic = {
      { "emote", "inclines the head apologetically toward %t. \"Pardon me, %t; stray ash and cavern dust clung to my wares.\"", "BOW" },
      { "say", "Forgive the clutter, %t - these odd relics rarely arrive tidy." },
      { "emote", "gathers an unruly bundle of trinkets neatly off the wood. \"My apologies, merchant, for testing your patience.\"", "BOW" },
      { "say", "Pardon the delay, shopkeep; my mind wandered across distant runes." },
    },
    cunning = {
      { "emote", "gives %t a sheepish half-grin. \"Alright, alright, sorry %t - maybe that broken fang was pushing the bargain a bit.\"", "CHUCKLE" },
      { "say", "My mistake, %t - thought I had another gold piece tucked in my boot." },
      { "emote", "sweeps a pile of questionable junk back off the counter. \"Sorry, shopkeep - forgot you do not buy literal pocket lint.\"", "SHY" },
      { "say", "Pardon the haggling, merchant - old habit from the markets of {home}." },
    },
    grim = {
      { "emote", "wipes a dark smear off %t's counter with a rag. \"Sorry, %t. Didn't notice the bag was still dripping.\"", "NOD" },
      { "say", "My fault, %t. Forgot how heavy that repair bill hits after a bad wipe." },
      { "emote", "gives the counter a quick brush and nods curtly. \"Sorry for the mess, shopkeep. Rough road back.\"", "NOD" },
      { "say", "Short on coin this trip, merchant. My mistake." },
    },
    jovial = {
      { "emote", "blushes brightly and tidies the counter for %t. \"Oops, so sorry %t! I spilled spider legs all over your nice cloth!\"", "SHY" },
      { "say", "Sorry about the wait, %t - my bags are basically a bottomless junk drawer!" },
      { "emote", "giggles sheepishly and straightens a stack of flasks. \"Whoops, my bad, shopkeep! Clumsy boots today!\"", "SHY" },
      { "say", "So sorry, merchant - I swore I had enough silver for that a second ago!" },
    },
    spiritual = {
      { "emote", "bows humbly before %t. \"Forgive my haste and muddied boots, %t. I meant no disrespect to your clean hall.\"", "BOW" },
      { "say", "My apologies, %t; I brought the dust of {land} onto your tidy counter." },
      { "emote", "inclines the head gently at the stall. \"Pardon my fumble, merchant. Patience is a grace I am still learning.\"", "BOW" },
      { "say", "Forgive the delay, shopkeep - may {spirits} grant you calm through a busy day." },
    },
  },
  vendor = {
    honorable = {
      { "emote", "lays a neat row of dungeon spoils before %t. \"A fair price for honest salvage, %t, and fresh provisions for the road.\"", "NOD" },
      { "say", "Tell me straight, %t - how steep is the repair bill after today's battle?" },
      { "emote", "checks every strap and pouch before the counter. \"Top up my reagents and patch the armor, merchant; coin is ready.\"", "NOD" },
      { "say", "Good craftsmanship deserves fair gold. Weigh this salvage and let us settle accounts." },
    },
    boisterous = {
      { "emote", "empties an absurd mountain of chipped tusks and cracked shields before %t. \"What will you give me for this masterpiece, %t?!\"", "LAUGH" },
      { "say", "Whoa, %t - that repair bill nearly knocked my boots off! Did I fight a dragon or buy your whole shop?!", "CHEER" },
      { "emote", "slaps a fistful of silver onto the counter with a booming grin. \"Load me up on food, drink, and shiny polish, shopkeep!\"", "LAUGH" },
      { "say", "How much for forty slightly chewed monster bits and one dented boot? Be generous, merchant!" },
    },
    mystic = {
      { "emote", "sets a strange assortment of cavern relics before %t. \"Junk to common eyes, %t, yet surely worth a handful of silver.\"", "NOD" },
      { "say", "Restock my candles and reagents, %t; the ley lines consume supplies faster than fire." },
      { "emote", "inspects a row of vials and pouches thoughtfully. \"Gold changes hands, wares change packs, and the journey turns onward.\"" },
      { "say", "Take these mundane trophies off my hands, merchant, and trade me fresh provisions for the night." },
    },
    cunning = {
      { "emote", "squints at %t's ledger with a playful grin. \"Come on, %t - I buy half your weekly stock. Where is the regulars' discount?\"", "CHUCKLE" },
      { "say", "Two copper for a genuine authentic gnoll-chewed boot, %t? You drive a ruthless bargain!" },
      { "emote", "slides a stack of grey vendor trash smoothly across the counter. \"Give me silver for the junk and let us pretend we are both winning.\"", "CHUCKLE" },
      { "say", "Funny how a repair bill costs more than the armor did new. Let us haggle, shopkeep." },
    },
    grim = {
      { "emote", "winces faintly at %t's repair tally and counts out gold. \"Another wipe, another fortune in repairs, %t. Just hammer the dents flat.\"", "NOD" },
      { "say", "Buy this pile of dungeon scrap, %t, before my back gives out carrying it." },
      { "emote", "drops a sack of battered salvage beside the anvil. \"Melt the junk, mend the plate, keep the chatter short.\"", "NOD" },
      { "say", "Half my loot goes straight to repairs and bandages. Take your gold, merchant." },
    },
    jovial = {
      { "emote", "grins sheepishly while piling grey dungeon junk onto %t's counter. \"Here is today's weird treasure haul, %t - enjoy!\"", "LAUGH" },
      { "say", "Ooh, fresh water, snacks, and shiny repairs - %t, you really know how to spoil an adventurer!", "CHEER" },
      { "emote", "jingles a handful of copper coins cheerfully at the counter. \"Time to trade mystery monster goo for real silver, shopkeep!\"", "CHUCKLE" },
      { "say", "My favorite part of finishing a dungeon is turning twenty pounds of grey junk into sweet, shiny gold!" },
    },
    spiritual = {
      { "emote", "places the road's salvage gently before %t. \"Nothing wasted, %t - even humble scraps find new use in your shop.\"", "BOW" },
      { "say", "Please mend what battle wore thin, %t, and refill my pack for the miles ahead." },
      { "emote", "counts out fair coin with calm care at the counter. \"May this gold serve your hearth as your wares serve my road.\"", "BOW" },
      { "say", "Clean bags, mended gear, and fresh water - {spirits} bless a well-kept trading post." },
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
  },
  bye = {
    honorable = {
      { "emote", "renders a sharp parting salute. \"{Farewell}, {titled}. May victory follow your banner.\"", "SALUTE" },
      { "say", "Safe march to {titled}. Carry the {title} honor well on every field.", "BOW" },
    },
    boisterous = {
      { "emote", "waves a bold farewell. \"Go crush another warfront, {titled}! Save us a tale!\"", "WAVE" },
      { "say", "Until next battle, {titled}! Keep that {title} legend roaring loud!", "CHEER" },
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
      { "emote", "grins brightly with a friendly wave. \"Happy to help {titled} anytime, {pal}!\"", "WAVE" },
      { "say", "My pleasure, {titled}! Always fun lending a hand to our famed {title}!" },
    },
    spiritual = {
      { "emote", "bows with serene warmth. \"What {spirits} grant me, I gladly share with {titled}.\"", "BOW" },
      { "say", "Be at peace, {titled}. It is an honor to aid the {title} path." },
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
  },
  wish = {
    honorable = {
      { "emote", "salutes with firm conviction. \"Fortune and steel to {titled}. Claim the day!\"", "SALUTE" },
      { "say", "May glory ride beside {titled} and honor the {title} crest.", "BOW" },
    },
    boisterous = {
      { "emote", "pumps a fist with a roaring grin. \"Go tear the roof off, {titled}! Luck to the {title} banner!\"", "CHEER" },
      { "say", "May every chest burst with spoils for {titled}! Show them true {title} thunder!" },
    },
    mystic = {
      { "emote", "whispers a charm of fortune. \"May the threads of fate align behind {titled}.\"" },
      { "say", "Good fortune to {titled}. Great omens answer the call of a famed {title}." },
    },
    cunning = {
      { "emote", "flips a lucky silver coin with a grin. \"Odds look stacked in favor of {titled}. Go collect!\"", "CHUCKLE" },
      { "say", "Best of luck, {titled}. With that {title} grit, the loot barely stands a chance." },
    },
    grim = {
      { "emote", "nods once with steady gaze. \"May your edge hold and your foes drop, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Let the {title} name speak first." },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Fingers crossed for {titled}! Go snag the shiny loot, {pal}!\"", "CHEER" },
      { "say", "Wishing sky-high rolls to {titled}! Bring back another {title} triumph!" },
    },
    spiritual = {
      { "emote", "bows in quiet prayer. \"May {spirits} light the road and bless the hand of {titled}.\"", "BOW" },
      { "say", "Go in the favor of {spirits}, {titled}; may peace and fortune guard your {title} quest." },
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
  },
  welcome = {
    honorable = {
      { "emote", "renders a grand salute. \"Welcome to the ranks, {titled}! The {title} name brings us great honor.\"", "SALUTE" },
      { "say", "Proud to welcome {titled} beneath our banner! A famed {title} strengthens us all.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers loudly and claps. \"WHOA! {titled} just joined the hall! Pour the good ale!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Having a real {title} in the guild makes every raid twice as wild!", "APPLAUD" },
    },
    mystic = {
      { "emote", "bows with quiet delight. \"A bright omen brings {titled} into our circle. Welcome.\"", "BOW" },
      { "say", "Welcome among us, {titled}. The threads of {home} grow stronger with that {title} presence." },
    },
    cunning = {
      { "emote", "applauds with a pleased smirk. \"Smart recruitment - welcome, {titled}. That {title} badge raises our stock.\"", "APPLAUD" },
      { "say", "Welcome in, {titled}! Always nice adding a proven {title} to the roster.", "CHUCKLE" },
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
  },
  bye = {
    honorable = {
      { "emote", "snaps a tidy parting salute. \"Hold the line well, {titled}. {Farewell}.\"", "SALUTE" },
      { "say", "Safe patrol to {titled}. Carry those {title} stripes with pride.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves big as they part ways. \"Go show them that {title} punch, {titled}! Catch you at the tavern!\"", "WAVE" },
      { "say", "See you on the next skirmish, {titled}! Keep racking up those {title} stripes!", "CHEER" },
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
      { "emote", "waves it off with a bright grin. \"Happy to pitch in, {titled}! Always got your back, {pal}!\"", "WAVE" },
      { "say", "You bet, {titled}! Team spirit keeps every {title} marching strong!" },
    },
    spiritual = {
      { "emote", "bows gently. \"Be at ease, {titled}; sharing strength is the way of {spirits}.\"", "BOW" },
      { "say", "You are welcome, {titled}. May your {title} stride stay light and steady." },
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
  },
  wish = {
    honorable = {
      { "emote", "salutes steadily. \"Fair odds and firm steel to {titled}. Hold the {title} line proud.\"", "SALUTE" },
      { "say", "Good fortune on your sortie, {titled}. Fight clean and return victorious.", "NOD" },
    },
    boisterous = {
      { "emote", "pumps a fist with a big grin. \"Go bash some shields, {titled}! Show them what our {title} brings!\"", "CHEER" },
      { "say", "Best of luck, {titled}! May every drop be an upgrade for your {title} kit!" },
    },
    mystic = {
      { "emote", "murmurs a quiet blessing of fortune. \"May favorable winds follow the patrol of {titled}.\"" },
      { "say", "Good fortune to {titled}; keen {title} eyes spot the lucky turn ahead." },
    },
    cunning = {
      { "emote", "flips a copper coin with a grin. \"Pull clean and roll high, {titled}. Happy hunting.\"", "CHUCKLE" },
      { "say", "Best of luck out there, {titled}; bring back more silver than dents in that {title} gear." },
    },
    grim = {
      { "emote", "nods once with quiet focus. \"Keep your shield tight and your luck steady, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Watch the patrols and hit first." },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Rooting for {titled}! May the dice shine on our trusty {title}!\"", "CHEER" },
      { "say", "Fingers crossed for you, {titled}! Go snag a shiny prize out there, {pal}!" },
    },
    spiritual = {
      { "emote", "bows in calm prayer. \"May {spirits} guard the path and steady the hand of {titled}.\"", "BOW" },
      { "say", "Walk with the favor of {spirits}, {titled}, and let fortune reward your {title} devotion." },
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
      { "emote", "applauds with a sharp smile. \"Welcome to the crew, {titled}. Always smart recruiting good {title} grit.\"", "APPLAUD" },
      { "say", "Glad you signed on, {titled}! Pull up a seat and swap a few {title} stories.", "CHUCKLE" },
    },
    grim = {
      { "emote", "offers a firm salute of welcome. \"Welcome, {titled}. Hold your spot in the line and you'll fit right in.\"", "SALUTE" },
      { "say", "Good to have {titled} on the roster. Plenty of fights ahead for a willing {title}." },
    },
    jovial = {
      { "emote", "waves enthusiastically and cheers. \"Welcome home, {titled}! So happy to have a cheerful {title} join us!\"", "CHEER" },
      { "say", "Big welcome to {titled}! Kick back by the hearth and meet the crew, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows with open warmth. \"Welcome to our hearth, {titled}. May {spirits} bless your fellowship.\"", "BOW" },
      { "say", "Peace and welcome, {titled}; we are grateful for the {title} strength you share." },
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
  },
  bye = {
    honorable = {
      { "emote", "offers a gracious parting bow. \"Fair roads and fine company to {titled}.\"", "BOW" },
      { "say", "{Farewell}, {titled}. May every town welcome the {title} banner warmly.", "WAVE" },
    },
    boisterous = {
      { "emote", "waves a big merry farewell. \"Go stir up some good trouble, {titled}! See you at the feast!\"", "WAVE" },
      { "say", "Catch you later, {titled}! Bring back a fresh {title} story next round!", "CHEER" },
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
      { "emote", "grins brightly and waves. \"Happy to help {titled} any day of the week, {pal}!\"", "WAVE" },
      { "say", "My total pleasure, {titled}! Helping out our star {title} is always a joy!" },
    },
    spiritual = {
      { "emote", "bows peacefully. \"Be at ease, {titled}; joy shared multiplies under {spirits}.\"", "BOW" },
      { "say", "You are welcome, {titled}. May your {title} hands stay blessed and untroubled." },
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
  },
  wish = {
    honorable = {
      { "emote", "bows with warm goodwill. \"Good fortune to {titled} on every road and endeavor.\"", "BOW" },
      { "say", "May fair luck attend {titled} and reward that {title} craft.", "WAVE" },
    },
    boisterous = {
      { "emote", "pumps a fist with a cheerful grin. \"Go strike gold, {titled}! Bring home the good stuff!\"", "CHEER" },
      { "say", "Best of luck to {titled}! May rare finds leap straight into your {title} pack!" },
    },
    mystic = {
      { "emote", "murmurs a playful charm of serendipity. \"May lucky winds guide the quest of {titled}.\"" },
      { "say", "Good fortune, {titled}; wonder always favors an open-eyed {title}." },
    },
    cunning = {
      { "emote", "flips a shiny silver with a wink. \"May the drops be rare and the crowds light, {titled}.\"", "CHUCKLE" },
      { "say", "Best of luck, {titled}. With that {title} knack, fortune is already smiling." },
    },
    grim = {
      { "emote", "nods once with a faint smile. \"May your luck hold better than the weather, {titled}.\"", "NOD" },
      { "say", "Good luck out there, {titled}. Bring back something worth the walk." },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Crossing my fingers for {titled}! Go nab the shiny prize, {pal}!\"", "CHEER" },
      { "say", "Sending heaps of good vibes to {titled}! May every roll smile on our {title}!" },
    },
    spiritual = {
      { "emote", "bows gently in quiet blessing. \"May {spirits} brighten the path and fortune of {titled}.\"", "BOW" },
      { "say", "Go with gentle luck and the grace of {spirits}, {titled}." },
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
  },
  welcome = {
    honorable = {
      { "emote", "bows with bright hospitality. \"Welcome to our hall, {titled}! A lively {title} enriches every hearth.\"", "BOW" },
      { "say", "Warmest welcome to {titled}! Proud to count such fine {title} spirit among us.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers and claps warmly. \"WHOA! {titled} just moved in! Break out the festival mugs!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Guild nights just got ten times livelier with our new {title}!", "APPLAUD" },
    },
    mystic = {
      { "emote", "bows with gentle delight. \"Our circle brightens at the arrival of {titled}. Welcome home.\"", "BOW" },
      { "say", "Welcome among us, {titled}; rare {title} artistry brings fresh harmony here." },
    },
    cunning = {
      { "emote", "applauds with a pleased grin. \"Welcome in, {titled}! Smart guild keeps a talented {title} close.\"", "APPLAUD" },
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
  },
  bye = {
    honorable = {
      { "emote", "renders a courteous parting bow. \"{Farewell}, {titled}. Carry the {title} name with honor.\"", "BOW" },
      { "say", "Safe travels to {titled}; may every road respect the {title} crest.", "SALUTE" },
    },
    boisterous = {
      { "emote", "waves a big farewell. \"See you around, {titled}! Go add another tall tale to that {title} name!\"", "WAVE" },
      { "say", "Catch you next round, {titled}! Keep flashing that {title} flair across {land}!", "CHEER" },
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
      { "emote", "grins brightly and waves. \"Happy to help {titled} anytime at all, {pal}!\"", "WAVE" },
      { "say", "My pleasure, {titled}! Always fun pitching in for someone with that {title} sparkle!" },
    },
    spiritual = {
      { "emote", "bows gently. \"Be at peace, {titled}; what {spirits} offer, we pass onward.\"", "BOW" },
      { "say", "You are most welcome, {titled}. May grace attend your {title} path." },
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
  },
  wish = {
    honorable = {
      { "emote", "offers a steady salute. \"Good fortune to {titled}; may the day honor the {title} name.\"", "SALUTE" },
      { "say", "May fair winds and fine spoils find {titled} out in {land}.", "BOW" },
    },
    boisterous = {
      { "emote", "pumps a fist with a loud grin. \"Go crush it, {titled}! Luck loves that {title} energy!\"", "CHEER" },
      { "say", "Best of luck to {titled}! May every chest open wide for our {title} friend!" },
    },
    mystic = {
      { "emote", "whispers a quick charm of fortune. \"May kind omens gather around {titled} today.\"" },
      { "say", "Good fortune, {titled}; the threads tilt warmly toward the {title} crest." },
    },
    cunning = {
      { "emote", "flips a lucky coin with a sly smile. \"May the rolls go high and the trouble stay low, {titled}.\"", "CHUCKLE" },
      { "say", "Best of luck, {titled}. Let that {title} name intimidate the dice." },
    },
    grim = {
      { "emote", "nods once with quiet steadiness. \"May your steel hold and your luck stay true, {titled}.\"", "NOD" },
      { "say", "Good hunting, {titled}. Return with the prize." },
    },
    jovial = {
      { "emote", "waves cheerfully for luck. \"Fingers crossed for {titled}! Go score something epic, {pal}!\"", "CHEER" },
      { "say", "Sending top luck to {titled}! May fortune smile bright on that {title} badge!" },
    },
    spiritual = {
      { "emote", "bows in quiet prayer. \"May {spirits} watch over every turn of the road for {titled}.\"", "BOW" },
      { "say", "Go with the gentle blessing of {spirits}, {titled}; may fortune meet your stride." },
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
  },
  welcome = {
    honorable = {
      { "emote", "offers a proud welcoming salute. \"Welcome to our fellowship, {titled}! The {title} name honors our hall.\"", "SALUTE" },
      { "say", "Warmest welcome, {titled}! Proud to count the {title} crest among our own.", "CHEER" },
    },
    boisterous = {
      { "emote", "cheers loudly and claps. \"HEY! {titled} just joined the party! Make room at the long table!\"", "CHEER" },
      { "say", "Welcome aboard, {titled}! Love seeing that {title} title lighting up our roster!", "APPLAUD" },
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
  },
}

return CL
