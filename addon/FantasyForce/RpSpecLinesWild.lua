-- FantasyForce Spec-Flavored RP Voice Lines: Wild & Hybrid Specs
-- (DRUID: balance/feral/restoration, SHAMAN: elemental/enhancement/restoration,
--  HUNTER: beastmastery/marksmanship/survival).
-- Plain Lua 5.1 data, additive on ns.RpSpecLines.SPEC_LINES.
--
-- SL.SPEC_LINES[CLASS][spec][situation][voice] = { { "say"|"emote", text, anim? }, ... }
--   Plain ASCII only, gender-neutral, plain English (Accent.lua runs once when made).
--   Tokens: {pal} {race} {home} {spirits} {feature} (capitalised at sentence start).

local _, ns = ...
if type(ns) ~= "table" then return end
local SL = ns.RpSpecLines or {}
SL.SPEC_LINES = SL.SPEC_LINES or {}
ns.RpSpecLines = SL

-- ============================================================================
-- DRUID (balance, feral, restoration)
-- ============================================================================

SL.SPEC_LINES.DRUID = {
  -- ---------------------------------------------------------------- balance --
  balance = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. May starlight keep your path true and your purpose clear.", "WAVE" },
        { "emote", "inclines the head as faint silver moonlight shimmers along the sleeves. \"Peace under the turning sky.\"" },
      },
      boisterous = {
        { "say", "Ha! Well met, {pal}! The stars themselves lined up to put us on the same trail!", "WAVE" },
        { "emote", "spreads both arms wide while a bright mote of moonfire pops overhead. \"Look who just walked under my sky!\"" },
      },
      mystic = {
        { "say", "The constellations shifted an hour ago, {pal}. I knew your footsteps were near." },
        { "emote", "tilts the head like a watchful owl, eyes catching a glint of starlight. \"We meet where the orbits cross.\"", "WAVE" },
      },
      cunning = {
        { "say", "Greetings, {pal}. The owls told me everything worth knowing before you even crested the hill.", "WAVE" },
        { "emote", "spins a pale silver spark between two fingers with a knowing smirk. \"Starlight illuminates all sorts of secrets.\"" },
      },
      grim = {
        { "say", "Well met. The night sky is cold, and moonfire burns colder." },
        { "emote", "gives a spare nod while a dull lunar glow settles around the shoulders. \"Still standing under the stars. Good.\"" },
      },
      jovial = {
        { "say", "Hey there, {pal}! Pull up a mossy stone - the moonlight is grand tonight!", "WAVE" },
        { "emote", "flashes {feature} in an easy grin and flicks a harmless golden star-spark into the air. \"Good to see you!\"" },
      },
      spiritual = {
        { "say", "Blessings of sun and moon upon you, {pal}. May {spirits} guide your steps in harmony.", "WAVE" },
        { "emote", "lifts open palms toward the sky in quiet reverence. \"Light of the heavens, thank you for bringing a friend.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Walk beneath steady stars, {pal}. Until our orbits cross again.", "WAVE" },
      },
      boisterous = {
        { "say", "Off I go, {pal}! Look up if the sky flashes silver - that is just me saying goodbye!", "WAVE" },
      },
      mystic = {
        { "emote", "watches the drift of the upper clouds and lowers the gaze. \"The moon turns, and so must our paths.\"" },
      },
      cunning = {
        { "say", "Farewell for now, {pal}. Do try not to stand under any falling starfire while I am gone.", "WAVE" },
      },
      grim = {
        { "emote", "steps back into the silver dusk with a single curt nod. \"Keep out of the eclipse.\"" },
      },
      jovial = {
        { "say", "See you down the trail, {pal}! Follow the owl-hoots if you ever lose your way!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} hold the moon bright over your road back to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "By sun and silver moon, I call down lunar wrath upon our foes!", "ROAR" },
        { "emote", "raises a glowing hand toward the heavens as starlight gathers. \"Hold the line - the sky answers!\"" },
      },
      boisterous = {
        { "say", "Look up, fools! Starfire is coming down hard and fast!", "ROAR" },
        { "emote", "lets out a booming laugh as moonfire crackles off both palms. \"Time to light up the whole battlefield!\"" },
      },
      mystic = {
        { "say", "The heavens have weighed you and found you wanting. Feel the moon's fire." },
        { "emote", "traces a calm lunar arc in the air while silver beams begin to descend. \"As the stars foretold.\"" },
      },
      cunning = {
        { "say", "Always watch the sky, {pal} - nobody expects a sun-warmed bolt of lunar wrath from nowhere." },
        { "emote", "smiles sharply as twin rings of starlight lock onto the foe. \"Let us see how well armor stops moonfire.\"" },
      },
      grim = {
        { "say", "The eclipse begins. Drop them in silver flame.", "ROAR" },
        { "emote", "plants both feet and calls a merciless pillar of starfire from above. \"No shelter under open sky.\"" },
      },
      jovial = {
        { "say", "Hope they packed shade, {pal}! Moonfire for everyone!", "ROAR" },
        { "emote", "twirls a staff tipped with dancing starlight and grins wide. \"Who ordered extra lunar wrath?\"" },
      },
      spiritual = {
        { "say", "By the grace of {spirits}, let pure starlight cleanse this ground!" },
        { "emote", "chants a clear prayer to the heavens as radiant moonfire flares bright. \"Balance will be restored.\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "Balance holds, and the sky rests clear once more. Well fought, {pal}.", "CHEER" },
        { "emote", "lowers both hands as the last sparks of starlight drift upward. \"Honor to all who stood firm.\"" },
      },
      boisterous = {
        { "say", "Ha! Did you see that Starfire land?! Knocked the wind clean out of them!", "CHEER" },
        { "emote", "ruffles imaginary feathers and grins from ear to ear. \"Nothing beats a proper storm of moonfire!\"" },
      },
      mystic = {
        { "say", "The heavens return to stillness, just as the omens promised." },
        { "emote", "closes the eyes briefly while faint silver motes fade into the dusk. \"The cycle turns in peace.\"" },
      },
      cunning = {
        { "say", "Clean, bright, and not a single feather out of place. I call that a tidy win.", "CHEER" },
        { "emote", "brushes a wisp of starlight ash off one sleeve with a dry smirk. \"Turns out owl-wisdom pays well.\"" },
      },
      grim = {
        { "say", "Moonfire burned them down to quiet ash. Move on." },
        { "emote", "lets the lunar glow die from the fingertips without a smile. \"The night took its due.\"" },
      },
      jovial = {
        { "say", "Woohoo! Moonbeams and victory, {pal} - that is my kind of evening!", "CHEER" },
        { "emote", "does a cheerful little hop and winks with {feature} showing. \"Even the owls are applauding that one!\"" },
      },
      spiritual = {
        { "say", "Praise {spirits} for the light that carried us through. The grove breathes easier now.", "CHEER" },
        { "emote", "bows the head in quiet thanks beneath the open sky. \"May peace settle where the storm struck.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Step forward under the moonlight and test your mettle against the sky itself!", "ROAR" },
      },
      boisterous = {
        { "emote", "flaps both arms in a mock moonkin dance and bellows a challenge. \"Come catch some moonfire, cowards!\"", "ROAR" },
      },
      mystic = {
        { "emote", "fixes a cold, unblinking owl-like stare on the enemy. \"Your shadow is already shorter than your pride.\"" },
      },
      cunning = {
        { "say", "Go ahead, swing at the feathered scholar - see how fast starfire answers back." },
      },
      grim = {
        { "emote", "tilts the chin toward the clouds with deadpan calm. \"Look up. That glow is for you.\"" },
      },
      jovial = {
        { "emote", "hoots loudly and taps the forehead with a playful grin. \"Careful now, I drop whole constellations on rude folks!\"", "ROAR" },
      },
      spiritual = {
        { "say", "Your hubris disturbs the balance of sky and earth - come answer for it!" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring the clarity of the stars and the wrath of the moon to your banner, {pal}." },
      },
      boisterous = {
        { "say", "Every good crew needs a star-calling owl-sage! Point me at the biggest target, {pal}!" },
      },
      mystic = {
        { "emote", "steps quietly into the circle as a pale crescent glints on the palm. \"Our stars align for this road.\"" },
      },
      cunning = {
        { "say", "Keep them busy up front and I will rain lunar fire from the cheap seats. Fair deal?" },
      },
      grim = {
        { "say", "You hold the ground. I will handle the sky." },
      },
      jovial = {
        { "emote", "joins the party with a happy hoot and a wave of starlit dust. \"Room for one more moon-caller?\"" },
      },
      spiritual = {
        { "say", "May {spirits} knit our paths together like constellations in one sky. I stand with you." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment, {pal}. Even the moon pauses at its zenith before turning." },
        { "emote", "settles calmly onto the ground to sip cool water beneath the open sky. \"Take the breather you need.\"" },
      },
      boisterous = {
        { "say", "Hold up! Calling down stars works up a mighty thirst - grab a drink, {pal}!" },
        { "emote", "flops onto a flat rock with a loud sigh and uncorks a flask. \"Five minutes, then more moonfire!\"" },
      },
      mystic = {
        { "say", "Be still a breath, {pal}. The starlight needs quiet water to refill the mind." },
        { "emote", "sits cross-legged, eyes lifted to the drifting sky as mana gently gathers. \"Patience restores all cycles.\"" },
      },
      cunning = {
        { "say", "Short break, {pal} - an empty mana bar makes for terribly dull starfire." },
        { "emote", "leans against a tree trunk with a flask and watches the horizon. \"Drink up while nobody is shooting at us.\"" },
      },
      grim = {
        { "say", "Mana is low. Drink, catch your breath, stay sharp." },
        { "emote", "sinks onto one knee in quiet shadow, taking slow swallows from a waterskin. \"Two minutes. Then we move.\"" },
      },
      jovial = {
        { "say", "Tea and starlight break, {pal}! Sit down, rest your feet, and top off your drink!" },
        { "emote", "passes around dried berries and settles comfortably on the grass. \"Even a wise owl takes a snack break!\"" },
      },
      spiritual = {
        { "say", "Let us rest a while and offer quiet thanks to {spirits} while our strength returns." },
        { "emote", "cups cool water in both hands and breathes in the stillness of the air. \"Peace restores the body and the spirit.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Well earned, {pal}! Your star shines brighter today, and all of us are proud.", "CHEER" },
      },
      boisterous = {
        { "say", "Hoo-hoo! Look at that triumph! The very stars are ringing for you, {pal}!", "CHEER" },
      },
      mystic = {
        { "emote", "traces a luminous star in the air with a serene nod. \"The night sky wrote your triumph long ago. Well done.\"" },
      },
      cunning = {
        { "say", "Sharp work, {pal}. Even the sharpest owl could not spot a flaw in that.", "CHEER" },
      },
      grim = {
        { "say", "A bright mark against a dark sky. You earned it." },
      },
      jovial = {
        { "emote", "tosses a handful of twinkling moon-sparks overhead with a wide grin. \"Big grats, {pal}! Shine on!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless this milestone with starlight and lasting joy, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "Even a setting moon rises again. I will return to the line, {pal}." },
      },
      boisterous = {
        { "emote", "shakes off a dusting of faded starlight with a rueful chuckle. \"Oof - knocked the feathers clean off me!\"" },
      },
      mystic = {
        { "say", "Every star dims before it kindles anew. This eclipse will pass." },
      },
      cunning = {
        { "say", "Well, that was an unscheduled eclipse. Next time I stand three paces farther back." },
      },
      grim = {
        { "emote", "exhales slowly as the last silver spark goes cold. \"Dark sky. Back up soon.\"" },
      },
      jovial = {
        { "say", "Whew, saw actual stars on that hit, {pal}! Give me a moment to collect my feathers!" },
      },
      spiritual = {
        { "say", "Into the quiet dark and back into the light - thank {spirits} for another dawn." },
      },
    },
  },

  -- ------------------------------------------------------------------ feral --
  feral = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. Claws sheathed in peace, sharp in your defense.", "WAVE" },
        { "emote", "rolls broad shoulders with a steady, grounded nod. \"Good hunting to you today.\"" },
      },
      boisterous = {
        { "say", "Ha! There you are, {pal}! Ready to prowl the wilds and raise a roar?!", "WAVE" },
        { "emote", "flexes curled fingers like bear claws and grins wide. \"Fresh scent on the wind - good to see you!\"" },
      },
      mystic = {
        { "say", "I caught your scent on the breeze before you turned the bend, {pal}." },
        { "emote", "tilts the head with quiet, catlike focus and offers a slow blink. \"The wild instincts know a friend.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello, {pal}. Relax - if I were stalking you, you would never have heard me coming.", "WAVE" },
        { "emote", "paces silently up beside the road with a sly, predatory grin. \"Nice reflexes. Almost spotted me.\"" },
      },
      grim = {
        { "say", "Well met. Keep your blade loose and your senses awake." },
        { "emote", "gives a curt nod, eyes scanning the treeline like a waking bear. \"Still breathing. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Promise I shed most of the bear fur before stepping into camp!", "WAVE" },
        { "emote", "stretches like a contented cat in the sun and flashes {feature}. \"Always glad to see a friendly face!\"" },
      },
      spiritual = {
        { "say", "May {spirits} lend you the bear's endurance and the panther's grace today, {pal}.", "WAVE" },
        { "emote", "touches earth and heart in a grounded greeting. \"The wild spirit greets the wild spirit within you.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Run swift and true, {pal}. May the trail guard your footing.", "WAVE" },
      },
      boisterous = {
        { "say", "Catch you on the next hunt, {pal}! Follow the claw marks if you need me!", "WAVE" },
      },
      mystic = {
        { "emote", "melts a step back toward the brush with silent grace. \"The prowler returns to the green shadows.\"" },
      },
      cunning = {
        { "say", "Off into the tall grass, {pal}. Try not to trip over anything with fangs.", "WAVE" },
      },
      grim = {
        { "emote", "turns smoothly toward the wild trail without a wasted sound. \"Stay downwind.\"" },
      },
      jovial = {
        { "say", "Later, {pal}! Going to find a sunny ledge and a good scratch behind the ears!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} keep your path fierce and safe all the way back to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Claw and fang for the pack! Stand behind my hide, {pal}!", "ROAR" },
        { "emote", "drops into a low, coiled stance, eyes gleaming with feral resolve. \"Face the bear!\"" },
      },
      boisterous = {
        { "say", "Time to pounce! Let them feel what real fangs and fury look like!", "ROAR" },
        { "emote", "lets loose a chest-rattling growl and surges forward. \"Out of the way - bear coming through!\"" },
      },
      mystic = {
        { "say", "The predator wakes when the wind shifts. Now comes the leap." },
        { "emote", "crouches low, muscles taut as a shadow-cat before the strike. \"Nature takes what is owed.\"" },
      },
      cunning = {
        { "say", "Never show your back to a prowling cat - watch how fast this ends." },
        { "emote", "circles smoothly toward the flank with a razor-sharp grin. \"Soft spot right between the ribs.\"" },
      },
      grim = {
        { "say", "Teeth out. Tear them down.", "ROAR" },
        { "emote", "shoulders forward with heavy, relentless menace. \"Nothing walks away from these claws.\"" },
      },
      jovial = {
        { "say", "Hope they like bear hugs, {pal} - because mine leave claw marks!", "ROAR" },
        { "emote", "bounces lightly on the balls of the feet with a wild grin. \"Pounce time! Watch the tail!\"" },
      },
      spiritual = {
        { "say", "By the primal strength of {spirits}, let fang and fury defend our kin!" },
        { "emote", "draws a deep breath of wild power and lunges into the fray. \"The great beasts answer our call!\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "The hunt ends cleanly, and the pack stands unbroken. Well fought, {pal}.", "CHEER" },
        { "emote", "shakes out both hands and straightens with a proud nod. \"Thick hide and true allies carry the day.\"" },
      },
      boisterous = {
        { "say", "Hah! Clawed them flat! Nobody tangles with a full-grown bear and wins!", "CHEER" },
        { "emote", "lets out a triumphant growl-laugh and thumps the chest. \"Now THAT was a proper pounce!\"" },
      },
      mystic = {
        { "say", "The prey falls, the heartbeat slows, and the forest grows quiet again." },
        { "emote", "exhales softly, wild intensity receding like mist over moss. \"Instinct never lies.\"" },
      },
      cunning = {
        { "say", "Fast leap, clean bite, zero wasted motion. Textbook stalk, {pal}.", "CHEER" },
        { "emote", "flicks a stray speck of dust from the knuckles with a catlike smirk. \"They never even heard the second swipe.\"" },
      },
      grim = {
        { "say", "Claws are red. Threat is done. Keep moving." },
        { "emote", "rolls a stiff shoulder and checks the perimeter with cool eyes. \"Good kill.\"" },
      },
      jovial = {
        { "say", "Who is a good apex predator? We are, {pal}! What a scrap!", "CHEER" },
        { "emote", "stretches both arms overhead with a contented grin and flashing {feature}. \"Earned ourselves a feast!\"" },
      },
      spiritual = {
        { "say", "Gratitude to {spirits} for the bear's might and the cat's swiftness today.", "CHEER" },
        { "emote", "lowers the head in respect for the wild strength that bore them through. \"The cycle is honored.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Bring your steel to my claws, coward - let us see which breaks first!", "ROAR" },
      },
      boisterous = {
        { "emote", "rears back with a thunderous bear-roar and slams both fists down. \"Come scratch my fur, if you dare!\"", "ROAR" },
      },
      mystic = {
        { "emote", "fixes golden, unblinking predator eyes upon the foe. \"You smell of fear. The forest already knows how this ends.\"" },
      },
      cunning = {
        { "say", "Go ahead and run - cats love a target that thinks it has a head start." },
      },
      grim = {
        { "emote", "lets out a low, flat snarl, {feature} catching the light. \"Step closer. Lose a limb.\"" },
      },
      jovial = {
        { "emote", "wiggles curled fingers like sharp claws and grins wickedly. \"Careful, I bite harder than I look!\"", "ROAR" },
      },
      spiritual = {
        { "say", "You trespass against the wild - face the fang and answer to nature!" },
      },
    },
    group = {
      honorable = {
        { "say", "Whether you need a bear's shield or a cat's strike, my fangs are yours, {pal}." },
      },
      boisterous = {
        { "say", "Count me in! Every pack hunts better with a roaring bear at the front!" },
      },
      mystic = {
        { "emote", "falls into quiet step beside the party, light-footed as a jungle cat. \"The pack is whole.\"" },
      },
      cunning = {
        { "say", "Point me at the soft flanks and I will shred them before they finish blinking." },
      },
      grim = {
        { "say", "I will take the hits or take their throats. Just call the target." },
      },
      jovial = {
        { "emote", "trots into formation with a bright grin. \"One feral {race}, house-trained and ready to pounce!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, the lone beast survives, but the pack endures. I run with you." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us catch our breath, {pal}. Even the strongest bear rests in the shade." },
        { "emote", "settles onto the earth and leans back against a boulder. \"Drink up; I will keep an ear on the wind.\"" },
      },
      boisterous = {
        { "say", "Time for a quick breather, {pal}! All that mauling works up a bear-sized appetite!" },
        { "emote", "sprawls comfortably in a patch of sunlight and bites into dried jerky. \"Five minutes, then back to the hunt!\"" },
      },
      mystic = {
        { "say", "Pause and listen to your pulse, {pal}. Stillness sharpens the next leap." },
        { "emote", "curls calmly onto a mossy root, breathing slow and even. \"The wild never hurries without cause.\"" },
      },
      cunning = {
        { "say", "Quick catnap while the trail is quiet, {pal} - smart hunters never prowl exhausted." },
        { "emote", "perches lightly on a low stump, one eye lazily watching the path. \"Top off your flask; no rush.\"" },
      },
      grim = {
        { "say", "Breathe. Lick the wounds. Eat if you have it." },
        { "emote", "drops onto a stone and chews ration meat in stony silence. \"Rest while we can.\"" },
      },
      jovial = {
        { "say", "Catnap and snack time, {pal}! Grab a drink and stretch those legs!" },
        { "emote", "yawns hugely, stretches like a lazy lion, and grins. \"Nobody wakes the bear until everyone is topped off!\"" },
      },
      spiritual = {
        { "say", "Let us rest on the good earth and thank {spirits} for a quiet moment between fights." },
        { "emote", "rests a palm against the cool soil and draws a peaceful breath. \"The wild restores those who listen.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "A mighty trophy of the hunt, {pal}! You have done the whole pack proud.", "CHEER" },
      },
      boisterous = {
        { "say", "Rawr! That is a prize worth roaring from the mountaintops, {pal}!", "CHEER" },
      },
      mystic = {
        { "emote", "gives a deep, approving nod, eyes gleaming warm. \"The keenest instincts always find their mark. Well earned.\"" },
      },
      cunning = {
        { "say", "Clean pounce, rich prize. I always knew you had sharp claws, {pal}.", "CHEER" },
      },
      grim = {
        { "say", "Hard hunt. Fine kill. You earned that." },
      },
      jovial = {
        { "emote", "gives a playful bear-clap on the back and flashes {feature}. \"Huge grats, {pal}! Top of the food chain!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your victory and keep your spirit fierce and glad, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "Even a scarred bear rises for the pack. I will not stay down, {pal}." },
      },
      boisterous = {
        { "emote", "shakes dust from the shoulders with a wry grin. \"Hah! Took a real wallop to put this bear on the mat!\"" },
      },
      mystic = {
        { "say", "Every winter yields to spring. The wild breath returns." },
      },
      cunning = {
        { "say", "Bad pounce. Good thing cats have plenty of lives left to spare." },
      },
      grim = {
        { "emote", "pushes slowly back onto steady feet, jaw clenched. \"Not dead enough.\"" },
      },
      jovial = {
        { "say", "Oof, landed on the wrong paw that time, {pal}! Give me a second to shake off the fuzz!" },
      },
      spiritual = {
        { "say", "The wild holds us even in shadow - thank {spirits} for the breath that calls me home." },
      },
    },
  },

  -- ------------------------------------------------------------ restoration --
  restoration = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. May green shoots and gentle peace attend your steps today.", "WAVE" },
        { "emote", "offers a calm bow as the fresh scent of wild herbs drifts from the satchel. \"Peace to you.\"" },
      },
      boisterous = {
        { "say", "Aha! Look who wandered into my grove! Come on over, {pal} - fresh blooms and warm company!", "WAVE" },
        { "emote", "waves cheerfully, sending a few pale green petals fluttering off a sleeve. \"Glad to see you upright and hale!\"" },
      },
      mystic = {
        { "say", "The leaves whispered of a welcome traveler, {pal}. Be at ease here." },
        { "emote", "opens a palm where a tiny wildflower bud unfurls in soft emerald light. \"The grove knows its friends.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello there, {pal}. Keep close to me - herbs are cheaper than grave markers.", "WAVE" },
        { "emote", "pats a well-stocked pouch of silverleaf and smiles warmly. \"Always wise to befriend the healer first.\"" },
      },
      grim = {
        { "say", "Well met. Stay alive and save me the herbs." },
        { "emote", "gives a quiet nod while rolling a sprig of peacebloom between steady fingers. \"Good to see you whole.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Smell that fresh regrowth? Nobody goes bruised on my watch!", "WAVE" },
        { "emote", "grins brightly with {feature} showing and tucks a tiny sprout behind one ear. \"Welcome to the sunny side of the woods!\"" },
      },
      spiritual = {
        { "say", "Blessings of the living grove upon you, {pal}. May {spirits} keep your heart calm and whole.", "WAVE" },
        { "emote", "presses a gentle hand over the chest in tranquil greeting. \"Every blooming leaf gives thanks for your company.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Walk softly on green earth, {pal}. May your wounds stay few and small.", "WAVE" },
      },
      boisterous = {
        { "say", "Take care out there, {pal}! If you get a scratch, shout loud and I will sprout a bush over you!", "WAVE" },
      },
      mystic = {
        { "emote", "lets a drifting leaf settle on the breeze and inclines the head. \"May tranquil roots hold your road.\"" },
      },
      cunning = {
        { "say", "Farewell, {pal}. Try not to pick fights outside my regrowth range.", "WAVE" },
      },
      grim = {
        { "emote", "tucks the herb pouch shut with a brief nod. \"Try to come back in one piece.\"" },
      },
      jovial = {
        { "say", "See you soon, {pal}! Keep your boots dry and your pockets full of peacebloom!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} weave gentle calm around your path back to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand fast, {pal}! Nature's regrowth will hold you through every blow!", "ROAR" },
        { "emote", "weaves ribbons of emerald light between open palms. \"Fight with courage - I will keep you whole!\"" },
      },
      boisterous = {
        { "say", "Charge right in, {pal}! I have got enough blooming herbs to mend a whole stampede!", "ROAR" },
        { "emote", "laughs brightly as golden-green motes swirl around both hands. \"Try to break us - I dare you!\"" },
      },
      mystic = {
        { "say", "Where steel wounds, the root mends. Let the calm of the forest carry you." },
        { "emote", "draws a gentle spiral of living green light in the air. \"The sap rises to meet the storm.\"" },
      },
      cunning = {
        { "say", "Go soak up all the hits you like, {pal} - my regrowth ticks faster than they swing." },
        { "emote", "smirks calmly while emerald pollen gathers at the fingertips. \"Watch how annoyed they get when nobody falls.\"" },
      },
      grim = {
        { "say", "Hold your ground. I will stitch you back together.", "ROAR" },
        { "emote", "plants both feet and calls up a quiet surge of mending light. \"Nobody dies on my watch today.\"" },
      },
      jovial = {
        { "say", "Into the fray, {pal}! Fresh leaves and warm regrowth coming right up!", "ROAR" },
        { "emote", "shakes loose a cheerful shower of glowing green petals. \"Take a swing - I brought plenty of bandages and blooms!\"" },
      },
      spiritual = {
        { "say", "May {spirits} pour tranquil strength into our allies as the battle joins!" },
        { "emote", "lifts serene hands bathed in soft emerald glow. \"Living earth, shelter every soul beside me.\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "Every ally stands whole, and calm returns to the glade. Well fought, {pal}.", "CHEER" },
        { "emote", "lets a final wave of soothing green light settle over the party. \"Honor to steady hands and unbroken hearts.\"" },
      },
      boisterous = {
        { "say", "Ha! Not a single scratch left standing! Nature's regrowth wins again!", "CHEER" },
        { "emote", "twirls happily as tiny blossoms wink out around the boots. \"That is how a healer brings a crew home!\"" },
      },
      mystic = {
        { "say", "The storm passes, and fresh moss already covers the bruised stone." },
        { "emote", "exhales peacefully while emerald motes fade into the quiet air. \"Tranquility endures.\"" },
      },
      cunning = {
        { "say", "Everyone breathing, mana intact, foes down. I call that tidy herbalism.", "CHEER" },
        { "emote", "dusts stray pollen from the sleeves with a satisfied smile. \"Hard to beat a crew that simply refuses to fall.\"" },
      },
      grim = {
        { "say", "You lived. That is all the victory I ask for." },
        { "emote", "lowers tired hands as the green shimmer fades. \"Patch the scrapes and keep moving.\"" },
      },
      jovial = {
        { "say", "Everybody still has all their fingers and toes! Best kind of win, {pal}!", "CHEER" },
        { "emote", "beams with {feature} showing and hands out sprigs of sweet-smelling mint. \"Cheers to staying leafy and alive!\"" },
      },
      spiritual = {
        { "say", "Thank {spirits} for the soothing grace that kept our kin safe through the storm.", "CHEER" },
        { "emote", "bows softly to the earth in quiet gratitude. \"Life triumphs gently over strife.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Strike all you wish - you cannot outlast the patience of the living forest!", "ROAR" },
      },
      boisterous = {
        { "emote", "waves a glowing green hand right under the enemy's nose. \"Go on, hit harder - my blossoms mend faster than you swing!\"", "ROAR" },
      },
      mystic = {
        { "emote", "regards the enemy with serene, unshakeable calm. \"Roots split stone in time. Your rage is nothing.\"" },
      },
      cunning = {
        { "say", "Must be exhausting swinging that big weapon while my flowers undo every dent." },
      },
      grim = {
        { "emote", "stares deadpan across the field as emerald light curls around the wrists. \"Waste your swings. Nobody here is falling.\"" },
      },
      jovial = {
        { "emote", "grins brightly and flicks a tiny glowing petal toward the foe. \"Ooh, scary! Watch me heal that bruise with a daisy!\"", "ROAR" },
      },
      spiritual = {
        { "say", "Cruelty withers quickly where {spirits} planted peace - yield now!" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring calm roots and blooming regrowth to your company, {pal}. None shall fall unmended." },
      },
      boisterous = {
        { "say", "Your healer has arrived, {pal}! Stand tall and let the green leaves fly!" },
      },
      mystic = {
        { "emote", "steps into the circle bringing the quiet scent of rain and moss. \"Where we walk together, life endures.\"" },
      },
      cunning = {
        { "say", "Stick near my herbs, stay out of the fire, and I will keep your health bars looking handsome." },
      },
      grim = {
        { "say", "Do not wander out of sight. I will keep you breathing." },
      },
      jovial = {
        { "emote", "joins the party with a cheerful wave and a rattle of herb vials. \"Ready to keep everyone blooming and bright!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, it is a blessing to tend and shelter this company on the road." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment in quiet shade, {pal}. Gentle rest mends what haste forgets." },
        { "emote", "kneels by a patch of grass and pours cool spring water into a cup. \"Take your time; my mana drinks deep too.\"" },
      },
      boisterous = {
        { "say", "Break time, {pal}! Even a blooming grove needs a long drink of water now and then!" },
        { "emote", "kicks off the travel pack and brews a quick mug of mint tea. \"Sip up, everyone - fresh regrowth takes juice!\"" },
      },
      mystic = {
        { "say", "Be still as dew upon the leaf, {pal}. Mana returns swiftly to a quiet heart." },
        { "emote", "sits serenely with palms upturned as cool dew gathers around the knees. \"Breathe slow, and let the earth renew you.\"" },
      },
      cunning = {
        { "say", "Short breather, {pal} - an out-of-mana healer is just a very polite shrub." },
        { "emote", "uncorks a crisp waterskin with a wry glance at the group. \"Drink up while the sprouts do the waiting.\"" },
      },
      grim = {
        { "say", "Need water. Hold the pull until the mana comes back." },
        { "emote", "sits quietly on a fallen log, drinking steadily without a word wasted. \"Two minutes. Then we go.\"" },
      },
      jovial = {
        { "say", "Herbal tea break, {pal}! Sit down, put your feet up, and refill those flasks!" },
        { "emote", "offers warm chamomile tea with a cheerful smile. \"Doctor's orders: five minutes of leafy peace!\"" },
      },
      spiritual = {
        { "say", "Let us rest softly and drink the pure water gifted by {spirits} for our renewal." },
        { "emote", "bows gently over a clear waterskin in peaceful gratitude. \"In stillness, both mana and spirit grow full again.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Well earned, {pal}! May this triumph blossom into many more fine days.", "CHEER" },
      },
      boisterous = {
        { "say", "Hurrah! Look at you blooming right into glory, {pal}! So proud of you!", "CHEER" },
      },
      mystic = {
        { "emote", "lifts a tiny shimmering blossom in salute. \"A seed tended with patience always flowers. Well done.\"" },
      },
      cunning = {
        { "say", "Splendid work, {pal} - and you did not even need an emergency regrowth to pull it off.", "CHEER" },
      },
      grim = {
        { "say", "Good work. Hard roots make strong timber." },
      },
      jovial = {
        { "emote", "scatters a cheerful handful of emerald petals in the air. \"Big grats, {pal}! Fresh blooms in your honor!\"", "CHEER" },
      },
      spiritual = {
        { "say", "Blessings on this joyful milestone, {pal}! May {spirits} keep your days lush and bright!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "A pruned branch grows back stronger. Forgive me, {pal} - I will return soon." },
      },
      boisterous = {
        { "emote", "brushes crushed petals from the robe with a sheepish grin. \"Hah! Forgot to save a regrowth for myself!\"" },
      },
      mystic = {
        { "say", "Even fallen leaves feed the next green season. I return to the circle." },
      },
      cunning = {
        { "say", "Note to self: heal the healer before the flowers start blooming over me." },
      },
      grim = {
        { "emote", "lets out a quiet sigh as the emerald glow fades. \"Should have cast faster. Back soon.\"" },
      },
      jovial = {
        { "say", "Whoops, looks like this sprout got stepped on, {pal}! Give me a moment to re-pot myself!" },
      },
      spiritual = {
        { "say", "Back to the gentle earth and up again - thank {spirits} for the gift of renewal." },
      },
    },
  },
}

-- ============================================================================
-- SHAMAN (elemental, enhancement, restoration)
-- ============================================================================

SL.SPEC_LINES.SHAMAN = {
  -- -------------------------------------------------------------- elemental --
  elemental = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. May clear skies hold above you and thunder answer only your foes.", "WAVE" },
        { "emote", "inclines the head as a crisp arc of blue static flickers along the bracers. \"Honor to you.\"" },
      },
      boisterous = {
        { "say", "Ha! Well met, {pal}! Feel that static in the air? That is just me saying howdy!", "WAVE" },
        { "emote", "claps both palms together with a sharp snap of lightning and laughs loud. \"Good to see you, storm-kin!\"" },
      },
      mystic = {
        { "say", "The thunderheads rolled east before you arrived, {pal}. The sky knew you were near." },
        { "emote", "watches a tiny blue spark dance between open fingertips. \"Every storm carries an omen of meeting.\"", "WAVE" },
      },
      cunning = {
        { "say", "Greetings, {pal}. Careful shaking hands - I keep a little chain lightning on tap.", "WAVE" },
        { "emote", "flips a crackling arc of ozone across the knuckles with a sly smirk. \"Always pays to stay grounded around me.\"" },
      },
      grim = {
        { "say", "Well met. Storm is building. Best stand behind me." },
        { "emote", "gives a curt nod while distant static hums around the shoulders. \"Still upright. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Hair standing on end yet? That means the lightning is in a good mood!", "WAVE" },
        { "emote", "flashes {feature} in a bright grin and pops a harmless spark off one thumb. \"Glad to run into you!\"" },
      },
      spiritual = {
        { "say", "May {spirits} bless your steps with clear air and the storm's protection, {pal}.", "WAVE" },
        { "emote", "raises an open hand to the wind in quiet reverence. \"Sky and stone welcome you beside my fire.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Walk beneath steady clouds, {pal}. May the storm clear your road ahead.", "WAVE" },
      },
      boisterous = {
        { "say", "Catch you later, {pal}! If you hear thunder from a cloudless sky, that is just me!", "WAVE" },
      },
      mystic = {
        { "emote", "turns toward the gathering wind with a serene nod. \"Where the lightning strikes next, I must follow.\"" },
      },
      cunning = {
        { "say", "Off I go, {pal}. Try not to wear too much wet iron in a thunderstorm.", "WAVE" },
      },
      grim = {
        { "emote", "steps into the rising wind without looking back. \"Keep your boots grounded.\"" },
      },
      jovial = {
        { "say", "See you down the trail, {pal}! Stay dry and dodge the big sparks!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} carry fair winds behind you all the way to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Storm and sky, hear my call! Let thunderbolts break their line!", "ROAR" },
        { "emote", "plants both boots wide as crackling blue arcs wrap both forearms. \"Stand clear - the tempest strikes!\"" },
      },
      boisterous = {
        { "say", "Cluster up, fools! Chain lightning loves a crowded room!", "ROAR" },
        { "emote", "throws back the head and bellows as thunderbolts erupt from raised hands. \"BOOM! Taste the storm's fury!\"" },
      },
      mystic = {
        { "say", "The clouds have gathered, and the sky demands its reckoning." },
        { "emote", "lifts two calm fingers toward the enemy as jagged lightning answers from above. \"Thus speaks the tempest.\"" },
      },
      cunning = {
        { "say", "Love it when they stand shoulder to shoulder - saves me three casts of chain lightning." },
        { "emote", "grins thinly as ozone crackles around a clenched fist. \"Watch this bolt jump from first to last.\"" },
      },
      grim = {
        { "say", "Call the storm. Fry them where they stand.", "ROAR" },
        { "emote", "drives a crackling palm forward, unleashing a brutal fork of skyfire. \"No cover from lightning.\"" },
      },
      jovial = {
        { "say", "Everybody duck! Free thunderbolts for the whole enemy squad!", "ROAR" },
        { "emote", "rubs two sparking palms together with a wickedly cheerful grin. \"Time to light up the sky, {pal}!\"" },
      },
      spiritual = {
        { "say", "By the wrath of {spirits} and the raging sky, let lightning purge this threat!" },
        { "emote", "chants a booming invocation as white-blue fury surges into the hands. \"The elements stand with us!\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "The thunder fades, and the field is ours. Well fought beside the storm, {pal}.", "CHEER" },
        { "emote", "lowers both arms as the last blue sparks ground harmlessly into the dirt. \"Honor to every ally here.\"" },
      },
      boisterous = {
        { "say", "Hah! Smoked them like lightning-struck timber! Did you hear that boom, {pal}?!", "CHEER" },
        { "emote", "shakes sizzling fingers and lets out a booming laugh. \"Nothing beats a clean chain lightning sweep!\"" },
      },
      mystic = {
        { "say", "The storm empties its fury, and the air smells clean once more." },
        { "emote", "breathes in the sharp scent of ozone with calm eyes. \"The elements return to stillness.\"" },
      },
      cunning = {
        { "say", "Three foes, one fork of lightning, zero fuss. Efficient weather, {pal}.", "CHEER" },
        { "emote", "blows a tiny curl of blue smoke from the fingertips with a smug smirk. \"Shocking how fast that ended.\"" },
      },
      grim = {
        { "say", "Scorched earth and quiet enemies. Move along." },
        { "emote", "lets the static fade from the knuckles without changing expression. \"The storm paid its visit.\"" },
      },
      jovial = {
        { "say", "Zap! Boom! Done! That is what I call an electrifying finish, {pal}!", "CHEER" },
        { "emote", "grins wide with {feature} gleaming and pops a celebratory spark overhead. \"Who wants roasted victory snacks?\"" },
      },
      spiritual = {
        { "say", "Praise {spirits} and the sky that answered our plea. Peace returns to the valley.", "CHEER" },
        { "emote", "bows the head respectfully as the wind settles gently. \"Gratitude to thunder, flame, and stone.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Step into the tempest if you dare - thunder bows to no coward!", "ROAR" },
      },
      boisterous = {
        { "emote", "cracks a bright arc of lightning between both hands and laughs loud. \"Come on, tin-can - you make a grand lightning rod!\"", "ROAR" },
      },
      mystic = {
        { "emote", "watches the enemy through calm, storm-lit eyes. \"The sky already chose where the next bolt lands.\"" },
      },
      cunning = {
        { "say", "Standing in metal armor during my storm? Bold strategy, friend - truly bold." },
      },
      grim = {
        { "emote", "points one crackling finger across the ground. \"One step closer and you are ash.\"" },
      },
      jovial = {
        { "emote", "waggles sparking fingers with a cheeky grin. \"Careful now, I charge extra for chain lightning!\"", "ROAR" },
      },
      spiritual = {
        { "say", "You defy the fury of earth and sky - step forth and face the storm's judgment!" },
      },
    },
    group = {
      honorable = {
        { "say", "I bring the fury of storm and thunderbolt to your line, {pal}. Command where it strikes." },
      },
      boisterous = {
        { "say", "Make room for the thunder-caller, {pal}! Keep them clumped and watch the sparks fly!" },
      },
      mystic = {
        { "emote", "steps into formation as the breeze lifts and crackles softly. \"The sky rides with this company.\"" },
      },
      cunning = {
        { "say", "Round them up neat and tight, and my chain lightning will do the heavy lifting." },
      },
      grim = {
        { "say", "Hold the front. I will bring the thunder from behind." },
      },
      jovial = {
        { "emote", "hops into the group with static snapping around the shoulders. \"One elemental {race}, fully charged and ready!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, storm and earth bind us in common cause. I stand with you." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment, {pal}. Even a tempest gathers quiet clouds before the next crack." },
        { "emote", "kneels beside a small carved totem and drinks cool water. \"Catch your breath; my mana refills.\"" },
      },
      boisterous = {
        { "say", "Quick breather, {pal}! Slinging thunderbolts drains a waterskin faster than the Barrens sun!" },
        { "emote", "plops onto a boulder and guzzles water with a loud sigh. \"Give the storm two minutes to recharge!\"" },
      },
      mystic = {
        { "say", "Pause in the calm eye of the storm, {pal}. Quiet air restores the sky's power." },
        { "emote", "sits still with closed eyes while faint static settles into gentle breath. \"Wait for the clouds to fill.\"" },
      },
      cunning = {
        { "say", "Mana break, {pal} - unless you want me throwing mild static shocks at the next boss." },
        { "emote", "leans back with a cool flask and taps a quiet totem. \"Drink up while the sky cools off.\"" },
      },
      grim = {
        { "say", "Out of lightning. Drink up and hold the pull." },
        { "emote", "crouches silently over a waterskin, eyes fixed down the corridor. \"One minute. Then we strike.\"" },
      },
      jovial = {
        { "say", "Storm break, {pal}! Grab a drink, kick back, and let the mana pool spark back up!" },
        { "emote", "sets down a warm mug and grins brightly. \"Even chain lightning likes a short coffee stop!\"" },
      },
      spiritual = {
        { "say", "Let us rest a moment and drink in gratitude to {spirits} while the elements renew us." },
        { "emote", "cups cool water in steady hands and breathes slowly. \"Peace fills the vessel that serves the storm.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "A thunderous achievement, {pal}! Your triumph rings loud across the skies!", "CHEER" },
      },
      boisterous = {
        { "say", "BOOM! That deserves a ten-bolt salute across the valley, {pal}! Well done!", "CHEER" },
      },
      mystic = {
        { "emote", "raises a hand as a single clean spark climbs skyward. \"The storm itself marks your triumph. Well earned.\"" },
      },
      cunning = {
        { "say", "Electric work, {pal}. You struck clean and took the whole prize.", "CHEER" },
      },
      grim = {
        { "say", "Sharp strike. Clean result. You earned it." },
      },
      jovial = {
        { "emote", "sets off a tiny harmless burst of blue sparks with a wide grin. \"Big grats, {pal}! Pure lightning!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless this proud milestone with bright skies and lasting fortune, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The bolt grounded out early, {pal}, but the storm is far from finished." },
      },
      boisterous = {
        { "emote", "coughs out a tiny puff of ozone smoke with a crooked grin. \"Hah! Grounded myself on that one!\"" },
      },
      mystic = {
        { "say", "Lightning flashes and vanishes, only to strike again. I will return." },
      },
      cunning = {
        { "say", "Note to self: draw less aggro before the chain lightning bounces back." },
      },
      grim = {
        { "emote", "exhales a faint wisp of blue static and steadies the breathing. \"Storm is not over.\"" },
      },
      jovial = {
        { "say", "Oof, blew a fuse on that pull, {pal}! Give me a moment to spark back up!" },
      },
      spiritual = {
        { "say", "To earth and sky and back again - thank {spirits} for the breath that recalls me." },
      },
    },
  },

  -- ------------------------------------------------------------ enhancement --
  enhancement = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. Storm-charged steel and steady spirit stand at your side.", "WAVE" },
        { "emote", "strikes a fist to the chest as a brisk swirl of wind ruffles the belt totems. \"Strength to you.\"" },
      },
      boisterous = {
        { "say", "Ha! Look who is here, {pal}! Ready to swing storm-charged weapons and crack some skulls?!", "WAVE" },
        { "emote", "spins a heavy weapon once, trailing windfury gusts and a loud laugh. \"Best brawler on the trail, reporting in!\"" },
      },
      mystic = {
        { "say", "The wind shifted to greet you, {pal}. My weapon hummed before you spoke." },
        { "emote", "rests a palm against a faintly humming haft and nods slowly. \"The gale guides worthy hands together.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello, {pal}. Watch the grip - my steel is humming with windfury and itching for work.", "WAVE" },
        { "emote", "balances a storm-sparked weapon across one shoulder with an easy grin. \"One swing, three hits - nice odds.\"" },
      },
      grim = {
        { "say", "Well met. Keep your weapon oiled and the wind at your back." },
        { "emote", "gives a short nod while a faint ring of static crawls along the blade. \"Still swinging. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Smell that fresh windfury breeze? Good day for a friendly scrap!", "WAVE" },
        { "emote", "grins wide with {feature} showing and gives the weapon handle a cheerful pat. \"Always room for another brawler!\"" },
      },
      spiritual = {
        { "say", "May {spirits} bless your arm with the gale's swiftness and the mountain's strength, {pal}.", "WAVE" },
        { "emote", "touches weapon and heart in a respectful salute. \"The ancestors smile when true kin meet.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Walk with wind at your heels and storm in your steel, {pal}. Until next we fight.", "WAVE" },
      },
      boisterous = {
        { "say", "See you on the next brawl, {pal}! I will save a windfury wallop just for your enemies!", "WAVE" },
      },
      mystic = {
        { "emote", "shoulders the storm-blessed weapon as a quiet gust swirls around the boots. \"The gale calls onward.\"" },
      },
      cunning = {
        { "say", "Farewell, {pal}. Keep your guard up and your weapon humming.", "WAVE" },
      },
      grim = {
        { "emote", "hefts the weapon onto one shoulder with a curt nod. \"Keep swinging.\"" },
      },
      jovial = {
        { "say", "Catch you down the road, {pal}! Going to go see if a rock needs cracking!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} hold steady wind behind your journey back to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Windfury on my steel and earth beneath my boots! Charge with me, {pal}!", "ROAR" },
        { "emote", "slams a carved totem into the dirt and lifts a crackling weapon high. \"For kin and storm - strike!\"" },
      },
      boisterous = {
        { "say", "WINDFURY TIME! Hold onto your teeth - I am swinging for three!", "ROAR" },
        { "emote", "whoops joyfully as howling gusts whip around a storm-charged blade. \"Watch one swing turn into a tornado!\"" },
      },
      mystic = {
        { "say", "Air, fire, and iron move as one heartbeat. Now the storm breaks up close." },
        { "emote", "steps forward smoothly while swirling wind and sparks sheathe the fists. \"The elements strike through me.\"" },
      },
      cunning = {
        { "say", "Count my swings if you can - windfury never plays fair, {pal}." },
        { "emote", "twirls a lightning-laced haft with a sharp grin. \"One tap to start, two extra for free.\"" },
      },
      grim = {
        { "say", "Totems down. Smash them into dust.", "ROAR" },
        { "emote", "drives forward with storm-charged steel raised for a crushing blow. \"Hit hard. End it fast.\"" },
      },
      jovial = {
        { "say", "Look out below! Primal brawler coming in hot with extra windfury!", "ROAR" },
        { "emote", "grins fiercely as sparks and gusts dance down the weapon's edge. \"Who wants a high-voltage handshake?!\"" },
      },
      spiritual = {
        { "say", "By the primal fury of {spirits}, let wind and stone empower every strike!" },
        { "emote", "whispers a fierce blessing over the weapon before charging into the fray. \"Ancestors, guide my arm!\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "The totems held, the storm answered, and the foe lies broken. Well fought, {pal}.", "CHEER" },
        { "emote", "rests the cooling weapon upright and offers a proud nod. \"Honor to strong arms and true allies.\"" },
      },
      boisterous = {
        { "say", "HAH! Did you see that triple windfury crit?! Nearly blew their boots across the zone!", "CHEER" },
        { "emote", "raises the storm-smoking weapon overhead and roars with laughter. \"Primal brawling at its finest!\"" },
      },
      mystic = {
        { "say", "The gale sinks to a whisper, and the iron cools in quiet satisfaction." },
        { "emote", "exhales slowly as swirling air falls still around the gauntlets. \"Steel and spirit kept their rhythm.\"" },
      },
      cunning = {
        { "say", "One swing, three cracks, problem solved. Windfury is the best bargain in Azeroth.", "CHEER" },
        { "emote", "wipes stray frost and sparks from the blade with a satisfied smirk. \"Never bring plain steel to a storm fight.\"" },
      },
      grim = {
        { "say", "They hit the dirt. Pick up the totems and move." },
        { "emote", "rolls a bruised knuckle and shoulders the weapon without fuss. \"Clean brawl.\"" },
      },
      jovial = {
        { "say", "Boom, crack, wham! That is how we swirl and smash, {pal}!", "CHEER" },
        { "emote", "does a cheerful shoulder-roll and flashes {feature} in a broad grin. \"Drinks are on the storm tonight!\"" },
      },
      spiritual = {
        { "say", "Gratitude to {spirits} and the roaring wind that lent us victory today.", "CHEER" },
        { "emote", "presses a hand over the heart and bows toward the quiet totems. \"The elements blessed our courage.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Raise your shield and meet storm-charged steel face to face, coward!", "ROAR" },
      },
      boisterous = {
        { "emote", "pounds a sparking weapon against the chest and bellows loud. \"Step up! Let windfury rearrange your jaw!\"", "ROAR" },
      },
      mystic = {
        { "emote", "lets a sharp whirl of wind spin dust between both boots. \"Your stance is hollow. One gust will topple you.\"" },
      },
      cunning = {
        { "say", "Sure you want to trade blows with this {race} whose axe hits three times at once?" },
      },
      grim = {
        { "emote", "cracks the knuckles as blue sparks jump across the weapon's edge. \"Come take a swing. See what hits back.\"" },
      },
      jovial = {
        { "emote", "beckons cheerfully with a swirling storm-lit fist. \"Come on over - free windfury haircuts for everyone!\"", "ROAR" },
      },
      spiritual = {
        { "say", "You stand against storm and ancestor alike - step forward and test your strength!" },
      },
    },
    group = {
      honorable = {
        { "say", "My totems will sharpen your strikes and my storm-steel will guard your flank, {pal}." },
      },
      boisterous = {
        { "say", "Drop the Windfury Totem and pass the glory! Your primal brawler is here, {pal}!" },
      },
      mystic = {
        { "emote", "falls into step beside the front line, totems clacking softly at the belt. \"The wind joins your blades.\"" },
      },
      cunning = {
        { "say", "Stand near my air totem and watch your swings turn twice as nasty. You are welcome in advance." },
      },
      grim = {
        { "say", "Stick by the totems. Hit what I hit." },
      },
      jovial = {
        { "emote", "trots up swinging a buzzing weapon and grinning wide. \"Who ordered extra windfury for the whole party?\"" },
      },
      spiritual = {
        { "say", "By {spirits}, my totems and my arm are pledged to every ally in this company." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment, {pal}. Catch your breath and let the wind cool our blades." },
        { "emote", "sets the weapon across the knees and takes a steady pull from a waterskin. \"No rush; we fight stronger rested.\"" },
      },
      boisterous = {
        { "say", "Breather time, {pal}! Swinging storm-charged steel works up a thunder-sized thirst!" },
        { "emote", "drops onto a stump with a hearty sigh and tears into roast meat. \"Five minutes, then more windfury!\"" },
      },
      mystic = {
        { "say", "Rest while the breeze settles, {pal}. Even the tempest draws a quiet breath." },
        { "emote", "leans calmly over a silent totem, letting breath and mana steady together. \"Stillness feeds the next strike.\"" },
      },
      cunning = {
        { "say", "Quick break, {pal} - shocks cost mana and totems do not carve themselves." },
        { "emote", "re-wraps a leather grip while sipping from a flask. \"Top off while the road is quiet.\"" },
      },
      grim = {
        { "say", "Catch your wind. Check your gear. Two minutes." },
        { "emote", "sits on a flat stone, wiping grime off the weapon haft in quiet focus. \"Drink up. Then we go.\"" },
      },
      jovial = {
        { "say", "Snack and sip break, {pal}! Park the weapons and give those arms a rest!" },
        { "emote", "passes around jerky and grins with {feature} showing. \"Totems are taking five, and so are we!\"" },
      },
      spiritual = {
        { "say", "Let us pause together and thank {spirits} for a quiet breath between battles." },
        { "emote", "lays a respectful palm on the earth and sips clear water. \"Strength returns to the patient heart.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Mighty work, {pal}! A blow struck true and a prize honestly won!", "CHEER" },
      },
      boisterous = {
        { "say", "WOO! Smash the drums and lift a horn - that was legendary, {pal}!", "CHEER" },
      },
      mystic = {
        { "emote", "strikes the haft once against the ground in crisp approval. \"The storm rewards fierce resolve. Well earned.\"" },
      },
      cunning = {
        { "say", "Clean hit, clean win - almost as slick as a triple windfury proc, {pal}.", "CHEER" },
      },
      grim = {
        { "say", "Hard swing. Worthy prize. Good job." },
      },
      jovial = {
        { "emote", "raises a sparking fist high with a broad grin. \"Huge grats, {pal}! That packed a real punch!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless this proud triumph and keep your arm mighty, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The gale broke over me, {pal}, yet my spirit stands unbroken. I will rise again." },
      },
      boisterous = {
        { "emote", "shakes dust from the shoulders with a bruised grin. \"Hah! Pulled aggro with a giant windfury crit again!\"" },
      },
      mystic = {
        { "say", "The storm pauses in shadow, only to gather anew. I return shortly." },
      },
      cunning = {
        { "say", "Turns out three back-to-back crits make the big guy look right at you. Noted." },
      },
      grim = {
        { "emote", "grits the jaw and steadies a quiet breath. \"Hit too hard, too soon. Back up in a moment.\"" },
      },
      jovial = {
        { "say", "Whoops, windfury wrote a check my armor could not cash, {pal}! Back on my feet soon!" },
      },
      spiritual = {
        { "say", "The ancestors guide me back from the veil - gratitude to {spirits} for another stand." },
      },
    },
  },

  -- ------------------------------------------------------------ restoration --
  restoration = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. May cool tides and ancestral calm steady your road today.", "WAVE" },
        { "emote", "offers a composed nod as a gentle shimmer of clear water curls around one wrist. \"Peace to you.\"" },
      },
      boisterous = {
        { "say", "Ha! Welcome to the riverfront, {pal}! Fresh healing tides and totem streams ready to roll!", "WAVE" },
        { "emote", "pats a carved water totem with a hearty grin. \"Glad to see you hale and splashing along!\"" },
      },
      mystic = {
        { "say", "The current spoke softly of your coming, {pal}. Walk beside quiet waters." },
        { "emote", "cups a drifting bead of shimmering spring water in an open palm. \"Every river remembers a friend.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello, {pal}. Stay close to my healing stream - dry armor gets dented fast out here.", "WAVE" },
        { "emote", "taps a smooth river-carved totem with a knowing smile. \"Smart travelers always make friends with the tide.\"" },
      },
      grim = {
        { "say", "Well met. Keep your footing and I will keep the tide running." },
        { "emote", "gives a quiet nod as a cool mist settles off the cuffs. \"Still above ground. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Cool water, warm company, and zero leaks in the hull today!", "WAVE" },
        { "emote", "flashes {feature} in a cheerful grin and flicks a tiny sparkling droplet into the air. \"Good to see you!\"" },
      },
      spiritual = {
        { "say", "Blessings of the ancestral waters upon you, {pal}. May {spirits} renew your strength each dawn.", "WAVE" },
        { "emote", "lays a reverent hand over the heart as soft mist gathers at the fingertips. \"Living water greets you in peace.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "May clear streams cross your path and calm waters guard you, {pal}.", "WAVE" },
      },
      boisterous = {
        { "say", "Off I flow, {pal}! Holler if you need a splash of healing tide down the road!", "WAVE" },
      },
      mystic = {
        { "emote", "lets a ribbon of pale mist dissolve into the breeze and bows slightly. \"The current bears us onward.\"" },
      },
      cunning = {
        { "say", "Farewell for now, {pal}. Try to stay within chain-heal bouncing distance next time.", "WAVE" },
      },
      grim = {
        { "emote", "slings the water totem back to the belt with a brief nod. \"Stay breathing.\"" },
      },
      jovial = {
        { "say", "See you soon, {pal}! Keep your canteen full and your boots light!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} guide smooth currents beside your road back to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold the line, {pal}! Ancestral tides will mend every wound you take!", "ROAR" },
        { "emote", "plants a water totem firmly in the earth as cool blue ripples rise. \"Fight true - the stream endures!\"" },
      },
      boisterous = {
        { "say", "Dive right in, {pal}! My healing waves can patch a whole warband at once!", "ROAR" },
        { "emote", "laughs warmly as golden-blue ribbons of chain heal shimmer around both palms. \"Bring the storm - we have the tide!\"" },
      },
      mystic = {
        { "say", "Water yields to no blade, yet mends every cut. Stand calm in the flow." },
        { "emote", "traces a serene wave in the air while glowing mist drifts toward the party. \"The ancestral spring awakens.\"" },
      },
      cunning = {
        { "say", "Stand close together if you can, {pal} - my chain heal loves a neat huddle." },
        { "emote", "sets down a humming stream totem with a calm smirk. \"Go ahead and take hits; I brought the whole river.\"" },
      },
      grim = {
        { "say", "Keep swinging. My tides will keep you standing.", "ROAR" },
        { "emote", "sets a carved totem hard into the ground as cool light wraps both hands. \"Nobody sinks today.\"" },
      },
      jovial = {
        { "say", "Splash into battle, {pal}! Fresh healing tides and totem streams on the house!", "ROAR" },
        { "emote", "tosses a cheerful arc of glowing spring water over the group. \"Stay bubbly - I have got your backs!\"" },
      },
      spiritual = {
        { "say", "By the renewal of {spirits}, let sacred waters shield and mend our kin!" },
        { "emote", "lifts serene palms shimmering with cool ancestral mist. \"Flow through us, ancient river, and keep every soul whole.\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "The tide held steady, and every companion stands whole. Well fought, {pal}.", "CHEER" },
        { "emote", "gathers the quiet water totem and offers a proud salute. \"Ancestral renewal carried us home.\"" },
      },
      boisterous = {
        { "say", "Ha! Washed them right off the field and kept everybody dry and hale! Nice work, {pal}!", "CHEER" },
        { "emote", "shakes glittering droplets from both hands with a booming laugh. \"Nobody outlasts a proper healing tide!\"" },
      },
      mystic = {
        { "say", "The ripples smooth to glass, and the river runs clear once more." },
        { "emote", "closes the eyes for a calm heartbeat as soft mist fades into the air. \"Renewal leaves no scar.\"" },
      },
      cunning = {
        { "say", "Full health bars, dead foes, humming totems. Smooth sailing, {pal}.", "CHEER" },
        { "emote", "tucks the damp totem neatly at the hip with a dry grin. \"Hard to sink a crew that heals in chains.\"" },
      },
      grim = {
        { "say", "Everybody lived. Pack the totems and move on." },
        { "emote", "lets the blue shimmer fade from steady fingers with a quiet nod. \"Good hold.\"" },
      },
      jovial = {
        { "say", "High tide, high spirits, zero casualties! Best splash of the day, {pal}!", "CHEER" },
        { "emote", "grins brightly with {feature} showing and flicks a celebratory mist overhead. \"Round of cool spring water for all!\"" },
      },
      spiritual = {
        { "say", "Praise {spirits} and the healing waters that brought our kin safely through.", "CHEER" },
        { "emote", "bows the head over folded hands in quiet thanksgiving. \"The ancestors watched over every breath.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Strike like a tempest if you wish - you cannot break the steady tide!", "ROAR" },
      },
      boisterous = {
        { "emote", "pats a splashing water totem and bellows across the line. \"Keep swinging! My chain heal washes that off like rain!\"", "ROAR" },
      },
      mystic = {
        { "emote", "watches the enemy with unruffled, deep-river calm. \"Stones wear away; the stream flows forever.\"" },
      },
      cunning = {
        { "say", "All that shouting and swinging just to lose to a little puddle and a carved stick." },
      },
      grim = {
        { "emote", "stares evenly over a humming water totem. \"Hit as hard as you can. They are not going down.\"" },
      },
      jovial = {
        { "emote", "waves a shimmering wet hand with a playful smirk. \"Careful now - my healing stream is tougher than your axe!\"", "ROAR" },
      },
      spiritual = {
        { "say", "Your malice breaks upon ancestral renewal like foam upon stone - yield!" },
      },
    },
    group = {
      honorable = {
        { "say", "My healing tides and totem streams stand ready for this company, {pal}. Fight without fear." },
      },
      boisterous = {
        { "say", "Mana spring, healing stream, and plenty of cheer - your tide-caller is on deck, {pal}!" },
      },
      mystic = {
        { "emote", "joins the circle as cool, faint mist gathers at the ankles. \"Where the river flows, the company endures.\"" },
      },
      cunning = {
        { "say", "Keep close to my totems and I will bounce golden waves right across your bruised ribs." },
      },
      grim = {
        { "say", "Stay near the water totem. I will keep you upright." },
      },
      jovial = {
        { "emote", "steps into the party setting down a tiny bubbling totem. \"Who needs fresh tides and good company?\"" },
      },
      spiritual = {
        { "say", "By {spirits}, it is my joy to carry ancestral waters for every friend beside me." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment, {pal}. Even a deep spring needs quiet stillness to fill." },
        { "emote", "plants a small mana stream totem and sips patiently from a flask. \"Rest easy while our waters rise.\"" },
      },
      boisterous = {
        { "say", "Drink break, {pal}! Calling whole rivers takes a mighty big canteen!" },
        { "emote", "sets down a bubbling totem and pours cool water with a bright laugh. \"Top off those mugs while the spring hums!\"" },
      },
      mystic = {
        { "say", "Be still beside the quiet pool, {pal}. The tide returns in its own gentle rhythm." },
        { "emote", "sits serenely by a softly rippling totem, letting breath and mana deepen. \"Patience refills the deepest well.\"" },
      },
      cunning = {
        { "say", "Short pause, {pal} - I promise the heals look much prettier when I actually have mana." },
        { "emote", "uncorks a crisp waterskin beside a humming mana totem. \"Sip up; the next pull can wait a minute.\"" },
      },
      grim = {
        { "say", "Low mana. Hold here and drink." },
        { "emote", "kneels beside a quiet water totem, taking slow, steady sips. \"Give me a minute.\"" },
      },
      jovial = {
        { "say", "Watering hole break, {pal}! Sit by the mana totem and refill your cup!" },
        { "emote", "pats the mossy ground beside a gently splashing totem and smiles. \"Cool water for everyone - no hurry!\"" },
      },
      spiritual = {
        { "say", "Let us rest a moment and drink in calm gratitude to {spirits} for the spring's renewal." },
        { "emote", "bows softly beside a serene water totem, drawing a peaceful breath. \"May quiet waters restore us all.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Well earned, {pal}! May fair tides carry this triumph far and wide!", "CHEER" },
      },
      boisterous = {
        { "say", "Splendid! Raise a cup of spring water - you made a giant splash today, {pal}!", "CHEER" },
      },
      mystic = {
        { "emote", "lifts a shimmering ribbon of mist in serene salute. \"The river carries worthy names forever. Well done.\"" },
      },
      cunning = {
        { "say", "Smooth as still water, {pal}. Hardly even raised my pulse watching you earn it.", "CHEER" },
      },
      grim = {
        { "say", "Steady work. Worthy outcome. Well earned." },
      },
      jovial = {
        { "emote", "sends up a joyful spray of sparkling droplets with a wide grin. \"Big grats, {pal}! Smooth sailing!\"", "CHEER" },
      },
      spiritual = {
        { "say", "Blessings of the ancestral waters upon your triumph, {pal}! Praise {spirits} for your joy!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The current pulled me under, {pal}, yet ancestral waters will bear me back to you." },
      },
      boisterous = {
        { "emote", "shakes cool mist from the sleeves with a rueful chuckle. \"Oof! Even the river runs dry when you blink at the wrong hit!\"" },
      },
      mystic = {
        { "say", "Every wave ebbs to the deep before rising whole again. I return soon." },
      },
      cunning = {
        { "say", "Lesson learned: heal yourself first, splash the party second." },
      },
      grim = {
        { "emote", "exhales slowly as the glowing mist fades from the fingers. \"Missed the last wave. Back soon.\"" },
      },
      jovial = {
        { "say", "Glub glub - sunk my own boat on that one, {pal}! Give me a moment to bail out!" },
      },
      spiritual = {
        { "say", "Carried gently through the veil and home again - thank {spirits} for renewal." },
      },
    },
  },
}

-- ============================================================================
-- HUNTER (beastmastery, marksmanship, survival)
-- ============================================================================

SL.SPEC_LINES.HUNTER = {
  -- ----------------------------------------------------------- beastmastery --
  beastmastery = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. My companion and I stand ready on the trail beside you.", "WAVE" },
        { "emote", "offers a respectful nod while a loyal beast settles calmly at heel. \"Peace from both of us.\"" },
      },
      boisterous = {
        { "say", "Ha! Well met, {pal}! Do not mind the sniffing - my beast just likes making new friends!", "WAVE" },
        { "emote", "whistles cheerfully as a loyal companion perks both ears toward the road. \"Two hunters for the price of one!\"" },
      },
      mystic = {
        { "say", "My companion caught your scent a mile back, {pal}. The wild pack knew a friend approached." },
        { "emote", "rests a quiet hand on a loyal beast's brow and inclines the head. \"Two hearts walk this path in harmony.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello, {pal}. Relax - my beast only bites folks who owe me silver.", "WAVE" },
        { "emote", "tosses a strip of jerky to the companion at heel with a sly grin. \"Always keep the hungriest partner on your side.\"" },
      },
      grim = {
        { "say", "Well met. Keep your hands clear of the jaws until my beast knows your scent." },
        { "emote", "gives a spare nod while a watchful companion scans the brush. \"Still walking. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Say hello to the furriest member of the raid - promise they had breakfast!", "WAVE" },
        { "emote", "flashes {feature} in a warm grin and scratches behind a happy companion's ears. \"Always glad to share the trail!\"" },
      },
      spiritual = {
        { "say", "May {spirits} bless your road and keep the wild creatures kind to you, {pal}.", "WAVE" },
        { "emote", "touches heart and bows gently beside a calm, watchful beast. \"In the pack's bond, we greet you as kin.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "May the hunt stay true and the trail treat you kindly, {pal}. Both of us bid you farewell.", "WAVE" },
      },
      boisterous = {
        { "say", "Catch you on the next hunt, {pal}! Come on, partner - fresh tracks await!", "WAVE" },
      },
      mystic = {
        { "emote", "gives a soft two-note whistle as the companion rises cleanly at heel. \"The untamed trail calls us onward.\"" },
      },
      cunning = {
        { "say", "Farewell, {pal}. Leave some game on the plains for my companion and me.", "WAVE" },
      },
      grim = {
        { "emote", "clicks the tongue once to call the beast to heel and turns down the trail. \"Watch the brush.\"" },
      },
      jovial = {
        { "say", "See you later, {pal}! Going to go find a big juicy snack for my partner!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} walk beside your pack all the way back to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Sic them, partner! Two hearts, one hunt - strike true!", "ROAR" },
        { "emote", "raises a hand and sends a sharp hunter's call across the field. \"Hold fast - the pack charges!\"" },
      },
      boisterous = {
        { "say", "Unleash the beast! Dinner bell is ringing and my companion is starving!", "ROAR" },
        { "emote", "lets out a wild whoop as fangs and fury lunge straight for the enemy. \"Go get them, partner! Leave some for me!\"" },
      },
      mystic = {
        { "say", "The bond flares bright, and the untamed hunt begins." },
        { "emote", "whistles one low, resonant note that sends the beast streaking forward like a shadow. \"Wild wrath awakens.\"" },
      },
      cunning = {
        { "say", "Go ahead and look at me - my beast is already tearing into your boots." },
        { "emote", "points casually toward the enemy with a dry smirk. \"Sic the shiny one first, partner.\"" },
      },
      grim = {
        { "say", "Tear them apart. Loose the pack.", "ROAR" },
        { "emote", "snaps two fingers sharply, sending a snarling companion straight at the foe's throat. \"No mercy on the hunt.\"" },
      },
      jovial = {
        { "say", "Fetch the bad guys, partner! Best day out on the hunt, {pal}!", "ROAR" },
        { "emote", "points forward with a wide grin while a thrilled beast bounds into action. \"Watch out - big paws coming through!\"" },
      },
      spiritual = {
        { "say", "By the wild bond of {spirits}, let loyal fang and keen shaft defend our kin!" },
        { "emote", "breathes a brief prayer of primal kinship as the beast leaps fearlessly ahead. \"The untamed spirit protects us!\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "A clean hunt, well shared by hunter and companion alike. Well fought, {pal}.", "CHEER" },
        { "emote", "kneels to pat a loyal beast's shoulder with quiet pride. \"Good work, partner. Honor to the whole pack.\"" },
      },
      boisterous = {
        { "say", "Ha! Did you see my beast bowl them flat?! Extra roast meat for my partner tonight!", "CHEER" },
        { "emote", "ruffles the companion's neck with a booming laugh. \"Best beast in the Horde, hands down!\"" },
      },
      mystic = {
        { "say", "The prey yields, the pulse slows, and the bond rests serene once more." },
        { "emote", "places a gentle palm between the companion's ears as wild fury subsides. \"The wild hunt is fulfilled.\"" },
      },
      cunning = {
        { "say", "Not a scratch on my tunic, and my partner got a solid workout. Ideal arrangement, {pal}.", "CHEER" },
        { "emote", "flips a dried treat cleanly into the companion's waiting jaws. \"Pays to let teeth handle the messy part.\"" },
      },
      grim = {
        { "say", "Clean kill. Heel, partner. We move on." },
        { "emote", "checks the companion's flanks for cuts with cool, steady eyes. \"No harm done. Good.\"" },
      },
      jovial = {
        { "say", "Good beast! Great team! Everybody gets belly rubs - well, mostly my partner, {pal}!", "CHEER" },
        { "emote", "beams with {feature} showing and tosses a victory treat to a wagging companion. \"What a fine hunt!\"" },
      },
      spiritual = {
        { "say", "Gratitude to {spirits} for the fierce loyalty that carried our pack to safety.", "CHEER" },
        { "emote", "bows the head beside a calm beast in quiet thanks. \"The bond of earth and fang stood true.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Step up and face both hunter and loyal beast - the pack yields to no bully!", "ROAR" },
      },
      boisterous = {
        { "emote", "points at a snarling companion and laughs loud. \"Better start running - my beast thinks you look like lunch!\"", "ROAR" },
      },
      mystic = {
        { "emote", "stares coldly while the companion lets out a low, rumbling growl. \"My partner smells your fear from twenty paces.\"" },
      },
      cunning = {
        { "say", "Sure you want to start trouble? You are outnumbered, and half of us has very big teeth." },
      },
      grim = {
        { "emote", "loosens the grip on the leash with deadpan calm. \"One word from me, and you lose a leg.\"" },
      },
      jovial = {
        { "emote", "grins cheekily while a bouncy beast snaps playfully at the air. \"Careful now - my companion loves chew toys in plate armor!\"", "ROAR" },
      },
      spiritual = {
        { "say", "You threaten the wild and my kin alike - answer to the pack's fury!" },
      },
    },
    group = {
      honorable = {
        { "say", "Count both of us in, {pal} - my loyal companion and I guard every flank of the pack." },
      },
      boisterous = {
        { "say", "Make room for two, {pal}! Me, my best beast, and enough untamed fury to clear the whole camp!" },
      },
      mystic = {
        { "emote", "steps smoothly into line with a silent companion padding right at heel. \"Our pack joins yours.\"" },
      },
      cunning = {
        { "say", "Bring me along and you get a spare tank with sharp teeth and zero complaints about repair bills." },
      },
      grim = {
        { "say", "My beast takes the ugly hits. I finish what is left." },
      },
      jovial = {
        { "emote", "joins the party as a cheerful companion sits neatly at attention. \"Two for one deal, {pal} - paws included!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, kindred souls and loyal beasts travel strongest together. We walk with you." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment, {pal}. Both hunter and companion deserve water and a steady breath." },
        { "emote", "pours cool water into a travel bowl for the beast before taking a sip. \"Rest easy; we keep watch.\"" },
      },
      boisterous = {
        { "say", "Snack break, {pal}! Gotta feed the beast before it starts eyeing our boots!" },
        { "emote", "plops onto the grass and shares smoked meat with a delighted companion. \"Five minutes, then back to the hunt!\"" },
      },
      mystic = {
        { "say", "Be still a while, {pal}. Even the swiftest pack rests beneath the shade." },
        { "emote", "sits quietly beside a resting beast, listening to the slow rhythm of the wind. \"Calm restores the bond.\"" },
      },
      cunning = {
        { "say", "Quick breather, {pal} - happy beast means sharper bites on the next pull." },
        { "emote", "hands out jerky to the companion and uncorks a flask. \"Take five while the fur settles.\"" },
      },
      grim = {
        { "say", "Water the beast. Eat up. Hold here a minute." },
        { "emote", "checks the companion's paws quietly and takes a short drink. \"Two minutes. Then we move.\"" },
      },
      jovial = {
        { "say", "Treat break, {pal}! Grab a drink while my partner gets a well-earned belly scratch!" },
        { "emote", "sprawls happily next to a dozing beast and grins with {feature} showing. \"No rushing nap time!\"" },
      },
      spiritual = {
        { "say", "Let us pause in peace and thank {spirits} for fresh water and faithful companions." },
        { "emote", "rests a gentle hand on a calm beast's flank while sipping clear water. \"Stillness heals hunter and hound alike.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Fine hunting, {pal}! Both my companion and I salute a prize truly earned!", "CHEER" },
      },
      boisterous = {
        { "say", "AWOO! Even my beast is howling for that one, {pal}! Huge congratulations!", "CHEER" },
      },
      mystic = {
        { "emote", "nods warmly as the companion gives a single dignified bark of approval. \"The pack honors your triumph.\"" },
      },
      cunning = {
        { "say", "Prime trophy, {pal}. My beast looks downright jealous of that catch.", "CHEER" },
      },
      grim = {
        { "say", "Strong hunt. Good prize. Well earned." },
      },
      jovial = {
        { "emote", "cheers brightly while a thrilled companion leaps in place. \"Double grats from both of us, {pal}!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your victory and keep your trail rich with joy, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "Guard the line, partner - I will not leave my beast or my friends behind for long." },
      },
      boisterous = {
        { "emote", "shakes trail dust from the cloak with a crooked laugh. \"Oof! Even my beast is giving me a disappointed look!\"" },
      },
      mystic = {
        { "say", "The bond reaches across shadow and calls me back. I return shortly." },
      },
      cunning = {
        { "say", "Remind me to let the beast grab aggro BEFORE I loose the next volley." },
      },
      grim = {
        { "emote", "gives a faint whistle to steady the companion and draws a slow breath. \"Not down for long.\"" },
      },
      jovial = {
        { "say", "Whoops, forgot to duck while cheering on my beast, {pal}! Back on my feet in a jiffy!" },
      },
      spiritual = {
        { "say", "The wild bond never breaks - thank {spirits} for calling me back to my companion." },
      },
    },
  },

  -- ----------------------------------------------------------- marksmanship --
  marksmanship = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. Steady bowstring and keen sight stand at your service.", "WAVE" },
        { "emote", "lowers an unstrung recurve in polite salute with a calm nod. \"Good wind and true aim to you.\"" },
      },
      boisterous = {
        { "say", "Ha! Well met, {pal}! Saw you coming half a league off - eagle eyes never miss a friend!", "WAVE" },
        { "emote", "twangs a taut bowstring with a broad laugh. \"Ready to pin a few bullseyes downrange?\"" },
      },
      mystic = {
        { "say", "I read your silhouette against the ridge long ago, {pal}. Welcome to clear ground." },
        { "emote", "glances briefly at the drift of high grass to weigh the breeze, then nods. \"True arrows meet true allies.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello, {pal}. Relax - if I had a bead on you, we would not be chatting.", "WAVE" },
        { "emote", "spins a cleanly fletched arrow across the fingertips with a cool smirk. \"Distance solves most arguments cleanly.\"" },
      },
      grim = {
        { "say", "Well met. Keep your head down in open country." },
        { "emote", "checks the tension of the bowstring with a brief, focused nod. \"Still out of range. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Want to see me split a pinecone at forty paces? Just kidding - good to see you!", "WAVE" },
        { "emote", "flashes {feature} in an easy grin and taps a full quiver at the hip. \"Plenty of arrows and plenty of cheer!\"" },
      },
      spiritual = {
        { "say", "May {spirits} bless your eyes with clarity and keep every wind fair, {pal}.", "WAVE" },
        { "emote", "lays a respectful hand over the heart and inclines the head. \"The eagle's sight welcomes a true friend.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Walk clear of ambush and under open skies, {pal}. May your aim stay steady.", "WAVE" },
      },
      boisterous = {
        { "say", "Catch you later, {pal}! If an arrow pins a foe right beside you, that is just me waving!", "WAVE" },
      },
      mystic = {
        { "emote", "slings the longbow smoothly across the back and gazes toward the far ridge. \"My sight follows the horizon.\"" },
      },
      cunning = {
        { "say", "Farewell, {pal}. Keep moving - stationary targets make sharpshooters nervous.", "WAVE" },
      },
      grim = {
        { "emote", "shoulders the bow with a curt nod and steps onto the high ridge. \"Watch the skylines.\"" },
      },
      jovial = {
        { "say", "See you downrange, {pal}! Keep your quiver dry and your aim straight!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} guide true winds and safe roads all the way to {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Nock, draw, and hold steady! No foe escapes an eagle-eyed shot!", "ROAR" },
        { "emote", "draws the bowstring cleanly to the cheek, breathing slow and sure. \"Mark chosen. Loose!\"" },
      },
      boisterous = {
        { "say", "Hold still, target! Dead-center bullseye coming right through the front door!", "ROAR" },
        { "emote", "whoops with glee as a fletched shaft snaps taut on the string. \"Watch me thread the needle from here!\"" },
      },
      mystic = {
        { "say", "One quiet breath, one line through the wind, and the arrow already knows its end." },
        { "emote", "nocks a gleaming shaft with eerie stillness, eyes narrowed to eagle focus. \"Distance is an illusion.\"" },
      },
      cunning = {
        { "say", "Go ahead and wave that big sword - my aimed shot finishes the argument from forty yards." },
        { "emote", "sights smoothly down a razor-tipped shaft with a wicked grin. \"Right between the armor plates.\"" },
      },
      grim = {
        { "say", "Take aim. Drop them before they close.", "ROAR" },
        { "emote", "pulls the heavy bowstring back in cold, unbroken silence. \"One breath. One kill.\"" },
      },
      jovial = {
        { "say", "Heads up downrange, {pal}! Free fletched deliveries for every rude face in sight!", "ROAR" },
        { "emote", "winks brightly and draws a singing bowstring back to the ear. \"Bullseye time - watch the feathers fly!\"" },
      },
      spiritual = {
        { "say", "May {spirits} steady my hand and speed this arrow true against our foes!" },
        { "emote", "whispers a quiet blessing to the wind before loosing a singing shaft. \"Swift as the hawk, clean as the sky!\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "Every shaft flew clean, and the field rests clear. Well fought, {pal}.", "CHEER" },
        { "emote", "eases the bowstring and offers a crisp, proud nod. \"Steady breath and true steel win the day.\"" },
      },
      boisterous = {
        { "say", "BULLSEYE! Right through the center mark! Somebody buy the archer a round, {pal}!", "CHEER" },
        { "emote", "twirls the bow overhead with a triumphant laugh. \"Nothing beats a clean aimed shot at max range!\"" },
      },
      mystic = {
        { "say", "The bowstring falls silent, and the wind carries no more danger." },
        { "emote", "lowers the bow slowly, watching dust settle along the far line. \"The arrow found its fate.\"" },
      },
      cunning = {
        { "say", "Clean shot, zero dents on my boots, and I even saved half my quiver. Tidy win, {pal}.", "CHEER" },
        { "emote", "checks the remaining arrows at the hip with a satisfied smirk. \"Why brawl when you can shoot straight?\"" },
      },
      grim = {
        { "say", "Target down. Recover the good shafts and move." },
        { "emote", "unstrings nothing and sweeps the horizon with cool, patient eyes. \"Clean kill.\"" },
      },
      jovial = {
        { "say", "Dead center every time! Tell me that was not pure archery poetry, {pal}!", "CHEER" },
        { "emote", "flashes {feature} in a delighted grin and kisses two fletched feathers. \"Drinks on whoever missed last!\"" },
      },
      spiritual = {
        { "say", "Thank {spirits} for the steady wind and clear sight that kept our allies safe.", "CHEER" },
        { "emote", "bows the head gently over the quiet bow. \"The hawk's eye guided us home.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Stand your ground if you have courage - I will grant you one clean mark!", "ROAR" },
      },
      boisterous = {
        { "emote", "taps the center of the chest and points a gleaming arrow forward. \"Right here, loudmouth - bet I hit your helmet buckle first!\"", "ROAR" },
      },
      mystic = {
        { "emote", "sights calmly across the distance without blinking. \"You are already standing on the spot my arrow chose.\"" },
      },
      cunning = {
        { "say", "Please keep standing right there in the open - you make my aimed shot look effortless." },
      },
      grim = {
        { "emote", "draws one inch of bowstring with cold, steady precision. \"Run if you like. Arrows are faster.\"" },
      },
      jovial = {
        { "emote", "mimes holding up an apple and grins wickedly across the field. \"Hold still! Promise I only aim for the shiny parts!\"", "ROAR" },
      },
      spiritual = {
        { "say", "No shield hides malice from eagle sight - turn back or face a true shaft!" },
      },
    },
    group = {
      honorable = {
        { "say", "Give me clear sightlines and I will cover every step of your advance, {pal}." },
      },
      boisterous = {
        { "say", "Sharpshooter on the ridge, {pal}! Point out the meanest mug and watch me drop a bullseye on it!" },
      },
      mystic = {
        { "emote", "takes a quiet place at the back of the line, bow resting ready. \"What you cannot reach, my arrow touches.\"" },
      },
      cunning = {
        { "say", "Keep them busy up front and I will turn their flank into a neat pincushion." },
      },
      grim = {
        { "say", "Mark the priority target. I will put it down." },
      },
      jovial = {
        { "emote", "falls in with a full quiver rattling cheerfully at the hip. \"Need an eagle-eyed {race} with steady fingers?\"" },
      },
      spiritual = {
        { "say", "By {spirits}, my clear sight and steady bowstring are pledged to this company." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us pause a moment, {pal}. Steady hands come from unhurried breath." },
        { "emote", "rests the bow across the knees and checks the fletching while sipping water. \"Take the breather you need.\"" },
      },
      boisterous = {
        { "say", "Quiver check and water break, {pal}! Even eagle eyes appreciate a cool drink now and then!" },
        { "emote", "leans back against a rock, nibbling trail bread and straightening a feather. \"Five minutes, then more bullseyes!\"" },
      },
      mystic = {
        { "say", "Rest your gaze on the far hills, {pal}. Stillness sharpens every shot to come." },
        { "emote", "sits quietly waxing the bowstring with slow, unhurried strokes. \"Patience is half of marksmanship.\"" },
      },
      cunning = {
        { "say", "Short pause, {pal} - time to refill mana and count how many arrows I can still salvage." },
        { "emote", "uncorks a waterskin and eyes the quiver with a dry grin. \"Drink up while nobody is charging our line.\"" },
      },
      grim = {
        { "say", "Rest the bow arm. Check your gear. Two minutes." },
        { "emote", "crouches quietly, smoothing a nicked arrow vane with a knife blade. \"Drink. Then we move.\"" },
      },
      jovial = {
        { "say", "Target practice is paused for snacks, {pal}! Sit down and refill those canteens!" },
        { "emote", "kicks up both boots on a log and grins with {feature} showing. \"Nobody shoots straight on an empty stomach!\"" },
      },
      spiritual = {
        { "say", "Let us take a quiet breath and thank {spirits} for calm winds and steady hands." },
        { "emote", "sips clear water while gazing peacefully toward the sky. \"Rest restores the eye and the heart alike.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Right on the mark, {pal}! A bullseye achievement worthy of every cheer!", "CHEER" },
      },
      boisterous = {
        { "say", "DEAD CENTER! Split the arrow clean in two on that one, {pal}! Bravo!", "CHEER" },
      },
      mystic = {
        { "emote", "lifts a cleanly fletched shaft in silent salute. \"True aim always reaches its prize. Well earned.\"" },
      },
      cunning = {
        { "say", "Clean hit, zero wasted shots. Even a picky marksman has to applaud that, {pal}.", "CHEER" },
      },
      grim = {
        { "say", "Bullseye. Clean work. You earned it." },
      },
      jovial = {
        { "emote", "fires an imaginary salute skyward with a wide grin. \"Big grats, {pal}! Straight through the gold ring!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless this proud mark and guide your future steps just as true, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "They closed the gap on me, {pal}, yet my bowstring is not broken. I will return." },
      },
      boisterous = {
        { "emote", "brushes dirt off the quiver with a sheepish laugh. \"Hah! Forgot to step back from the dead zone again!\"" },
      },
      mystic = {
        { "say", "Even the keenest hawk folds its wings a moment before climbing again." },
      },
      cunning = {
        { "say", "Note to self: feign death BEFORE the giant cleaver actually connects." },
      },
      grim = {
        { "emote", "exhales slowly, fingers still curled around the bow grip. \"Let them too close. Won't happen twice.\"" },
      },
      jovial = {
        { "say", "Oof, walked right into melee range like a rookie, {pal}! Back upright in a moment!" },
      },
      spiritual = {
        { "say", "Lifted back onto the wind - gratitude to {spirits} for another dawn and a steady hand." },
      },
    },
  },

  -- --------------------------------------------------------------- survival --
  survival = {
    hello = {
      honorable = {
        { "say", "Well met, {pal}. Watch your footing - I know every root and snare along this trail.", "WAVE" },
        { "emote", "offers a weathered hand and a steady nod, smelling faintly of pine pitch and campfire smoke. \"Safe travels.\"" },
      },
      boisterous = {
        { "say", "Ha! Well met, {pal}! Watch that left boot - just kidding, I already disarmed that trap!", "WAVE" },
        { "emote", "claps a rugged hand against a belt bristling with wire, flint, and iron teeth. \"Wilderness craft at your service!\"" },
      },
      mystic = {
        { "say", "Your bootprints told a steady tale on the mud path, {pal}. Welcome to camp." },
        { "emote", "rises smoothly from inspecting a bent twig, eyes calm and sharp. \"The frontier speaks to those who read it.\"", "WAVE" },
      },
      cunning = {
        { "say", "Hello, {pal}. Take two steps left - the frost trap is right where you were about to stand.", "WAVE" },
        { "emote", "coils a length of brass tripwire neatly around two fingers with a knowing smirk. \"Clever traps beat brute force.\"" },
      },
      grim = {
        { "say", "Well met. Keep your eyes on the ground and your knife dry." },
        { "emote", "gives a spare nod while checking the hinge of a heavy iron snare. \"Still surviving. Good.\"" },
      },
      jovial = {
        { "say", "Hey {pal}! Campfire is hot, snares are set, and not a single wolf stole our rations!", "WAVE" },
        { "emote", "flashes {feature} in a hearty grin and tips a weathered hat. \"Glad to see a friendly face out in the brush!\"" },
      },
      spiritual = {
        { "say", "May {spirits} grant you rugged grit, dry tinder, and safe shelter on every road, {pal}.", "WAVE" },
        { "emote", "presses a rough, capable hand over the heart in warm greeting. \"The wild tests us, and kin keeps us whole.\"" },
      },
    },
    bye = {
      honorable = {
        { "say", "Keep your powder dry and your eyes on the treeline, {pal}. Until our trails cross again.", "WAVE" },
      },
      boisterous = {
        { "say", "See you on the frontier, {pal}! Follow the trail blazes - and hop over the shiny tripwires!", "WAVE" },
      },
      mystic = {
        { "emote", "erases a bootprint with one practiced sweep of the heel and nods. \"The wild leaves no careless sign.\"" },
      },
      cunning = {
        { "say", "Farewell, {pal}. Watch your step - I left a few friendly surprises for whoever follows me.", "WAVE" },
      },
      grim = {
        { "emote", "slings the spear across the shoulder and slips cleanly into the brush. \"Stay sharp out there.\"" },
      },
      jovial = {
        { "say", "Catch you at the next campfire, {pal}! Keep a flint in your boot and a smile on your face!", "WAVE" },
      },
      spiritual = {
        { "say", "May {spirits} shelter your steps and light your hearth back in {home}, {pal}.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Trap is armed and spear is set! Lead them into our ground, {pal}!", "ROAR" },
        { "emote", "snaps an iron snare down onto the dirt and braces a sturdy polearm. \"Let them test our grit!\"" },
      },
      boisterous = {
        { "say", "Snap the jaws and light the fuse! Let us show these clowns real wilderness craft!", "ROAR" },
        { "emote", "grins wildly while tossing a sparking explosive trap squarely in the enemy's path. \"Watch your step, fools!\"" },
      },
      mystic = {
        { "say", "Every trail has a snare waiting for the careless. Now it springs." },
        { "emote", "drops smoothly into a low frontier stance as frost crystals rim a hidden trap. \"The wild claims the unwary.\"" },
      },
      cunning = {
        { "say", "Pull them three paces forward, {pal} - I want to hear the freezing trap click." },
        { "emote", "flicks a flint spark with a wicked smirk as the snare springs open. \"Funny how fast a charge turns into an ice block.\"" },
      },
      grim = {
        { "say", "Spring the trap. Gut them while they are stuck.", "ROAR" },
        { "emote", "plants heavy boots and lowers a scarred spearhead without flinching. \"Survive this. Outlast them.\"" },
      },
      jovial = {
        { "say", "Surprise party on the trail, {pal}! Who wants a face full of frost and fire traps?!", "ROAR" },
        { "emote", "chuckles brightly while setting a clever snare at lightning speed. \"Step right up - first foot in wins a prize!\"" },
      },
      spiritual = {
        { "say", "By the rugged endurance of {spirits}, clever craft and steady grit will carry us through!" },
        { "emote", "touches the ground once before planting a sure trap and raising steel. \"The frontier favors the prepared.\"" },
      },
    },
    victory = {
      honorable = {
        { "say", "Good ground, smart traps, and true grit carried the day. Well fought, {pal}.", "CHEER" },
        { "emote", "collects a sprung iron snare and nods proudly around the group. \"Preparation wins before the first blow.\"" },
      },
      boisterous = {
        { "say", "HAHA! Stepped right into my trap like a hungry bear! That is wilderness craft, {pal}!", "CHEER" },
        { "emote", "wipes soot from the brow and laughs aloud. \"Nothing beats a good snare and a sharp blade!\"" },
      },
      mystic = {
        { "say", "The snare has sprung, the smoke clears, and the trail belongs to us again." },
        { "emote", "coils a spare wire calmly while scanning the silent treeline. \"The wild rewards patience.\"" },
      },
      cunning = {
        { "say", "Walked straight onto the tripwire, froze solid, and dropped like timber. Classic, {pal}.", "CHEER" },
        { "emote", "resets the brass latch with a dry, satisfied smile. \"Brute strength is overrated; give me a clever trap every time.\"" },
      },
      grim = {
        { "say", "We lived. They did not. Reset the traps and move." },
        { "emote", "wipes the spear blade clean on a tuft of grass with stony calm. \"Tough scrap. Still standing.\"" },
      },
      jovial = {
        { "say", "Boom, snap, done! Tell me that trap placement was not pure art, {pal}!", "CHEER" },
        { "emote", "flashes {feature} in a proud grin and dusts ash off the gloves. \"Campfire stew is definitely earned tonight!\"" },
      },
      spiritual = {
        { "say", "Thank {spirits} for keen wits and sturdy shelter in a hard fight.", "CHEER" },
        { "emote", "bows the head respectfully over a quiet patch of earth. \"Endurance and wisdom brought us home.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Come ahead onto my ground, coward - every step you take belongs to my traps!", "ROAR" },
      },
      boisterous = {
        { "emote", "slams an iron snare shut with a loud metallic CLACK and grins. \"Go on, charge me - bet you find the ice trap first!\"", "ROAR" },
      },
      mystic = {
        { "emote", "studies the enemy's clumsy footing with quiet disdain. \"You stomp like a blind boar. My snares are already waiting.\"" },
      },
      cunning = {
        { "say", "Sure, take two more steps forward - I put something chilly right under that patch of grass." },
      },
      grim = {
        { "emote", "taps the butt of a scarred spear against the earth. \"Walk into my trap. Save me the walk.\"" },
      },
      jovial = {
        { "emote", "waves cheerfully from behind a suspiciously neat pile of leaves. \"Come on over! Definitely nothing spring-loaded under here!\"", "ROAR" },
      },
      spiritual = {
        { "say", "Arrogance dies quickly in the deep wilds - step forth and learn humility!" },
      },
    },
    group = {
      honorable = {
        { "say", "My traps, tracking, and rugged grit are yours for this road, {pal}. None shall ambush us." },
      },
      boisterous = {
        { "say", "Survivalist reporting in, {pal}! I have got snares for the big ones and campfire tales for the road!" },
      },
      mystic = {
        { "emote", "falls into quiet stride at the flank, reading every scuff in the dirt. \"No ambush escapes my eye.\"" },
      },
      cunning = {
        { "say", "Bring me along and half the monsters will be frozen in ice cubes before they reach your healer." },
      },
      grim = {
        { "say", "I will lock down the adds and watch our trail. Keep moving." },
      },
      jovial = {
        { "emote", "joins the party rattling a pack full of snares, flint, and spices. \"Traps, tracks, and camp snacks - all covered!\"" },
      },
      spiritual = {
        { "say", "By {spirits}, wilderness craft exists to keep the whole company safe. I stand with you." },
      },
    },
    rest = {
      honorable = {
        { "say", "Let us make a quick halt, {pal}. A wise trail-warden drinks and checks every knot before moving on." },
        { "emote", "crouches by a sheltered rock to oil a snare spring and sip from a canteen. \"Take a breather; I have the perimeter.\"" },
      },
      boisterous = {
        { "say", "Camp break, {pal}! Give me two sparks of flint and I will have warm trail rations ready in a flash!" },
        { "emote", "strikes a quick spark and bites happily into salted jerky. \"Put your boots up - the traps can watch the road!\"" },
      },
      mystic = {
        { "say", "Pause and let the woods settle around us, {pal}. Quiet camp restores keen senses." },
        { "emote", "whittles a smooth wooden trigger pin while breathing slow and even. \"Never hurry a tired trail.\"" },
      },
      cunning = {
        { "say", "Quick breather, {pal} - gives me time to re-coil my tripwires and refill my flask." },
        { "emote", "checks a pocket full of frost-oil vials while leaning back on a pack. \"Drink up while the snare holds the doorway.\"" },
      },
      grim = {
        { "say", "Eat, drink, check your boots. We move in two." },
        { "emote", "sits on a low stump, sharpening a skinning knife with slow, steady strokes. \"Rest while the trail is quiet.\"" },
      },
      jovial = {
        { "say", "Campfire breather, {pal}! Grab a drink, grab a snack, and stay off the grass by my freezing trap!" },
        { "emote", "hands around toasted nuts with a warm grin and flashing {feature}. \"Best survival trick of all: never skip lunch!\"" },
      },
      spiritual = {
        { "say", "Let us rest a moment and thank {spirits} for good shelter, clear water, and stubborn grit." },
        { "emote", "sips cool water beside a quiet pack, eyes grateful on the sky. \"Even the frontier grants gentle pauses.\"" },
      },
    },
    grats = {
      honorable = {
        { "say", "Tough grit and smart craft won that prize, {pal}! Truly well earned!", "CHEER" },
      },
      boisterous = {
        { "say", "BOOM! Snared the biggest prize on the frontier, {pal}! Drinks round the campfire tonight!", "CHEER" },
      },
      mystic = {
        { "emote", "lifts a rugged travel mug in calm salute. \"Those who endure the wild earn its finest gifts. Well done.\"" },
      },
      cunning = {
        { "say", "Clean work, {pal} - outsmarted the odds and walked away with the loot.", "CHEER" },
      },
      grim = {
        { "say", "Hard road. Solid win. You earned it." },
      },
      jovial = {
        { "emote", "claps rough gloved hands together with a beaming grin. \"Huge grats, {pal}! Frontier legend in the making!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your stubborn courage and keep your camp warm and bright, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The wild bit hard this time, {pal}, but grit endures. I will get back up." },
      },
      boisterous = {
        { "emote", "shakes stray twigs from the collar with a wry laugh. \"Hah! Stepped into a rough patch even my traps could not fix!\"" },
      },
      mystic = {
        { "say", "A survivalist knows how to weather even the darkest frost. I return shortly." },
      },
      cunning = {
        { "say", "Note to self: check that the freezing trap actually armed before standing next to the ogre." },
      },
      grim = {
        { "emote", "grits the jaw and rolls slowly off the dirt. \"Hard hit. Still stubborn enough to rise.\"" },
      },
      jovial = {
        { "say", "Whoops, my survival rating just took a tiny dip, {pal}! Give me a moment to patch up!" },
      },
      spiritual = {
        { "say", "Through storm and cold back to the fire - thank {spirits} for the grit to rise again." },
      },
    },
  },
}
