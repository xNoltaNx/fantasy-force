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

-- ========================================== DRUID: 6 new voices (v46) ==
addSpecVoices("DRUID", "balance", {
  hello = {
    explorer = {
      { "emote", "checks a brass star-chart against the sky with bright delight. \"Well met, {pal}! The constellations over this ridge are electric!\"", "WAVE" },
      { "say", "Greetings, {pal}! Fresh compass bearings by starlight and eager to test lunar beams!" },
    },
    refined = {
      { "emote", "inclines the head serenely as silver moonlight brushes spotless sleeves. \"Good day, {pal}. Celestial order is the finest elegance.\"", "WAVE" },
      { "say", "A pleasure, {pal}. One poised Starfire settles matters with far more grace than shouting." },
    },
    eccentric = {
      { "emote", "hoots softly at a tiny bobbing orb of silver moonfire and beams. \"Hi, {pal}! Did you know constellations hum slightly flat before rain?\"", "WAVE" },
      { "say", "Hello, {pal}! My Moonkin feathers just sparked a tiny eclipse over my teacup!" },
    },
    zealous = {
      { "emote", "raises a staff crowned in blazing silver starlight with fierce reverence. \"Hail, {pal}! The righteous heavens themselves march beside us!\"", "WAVE" },
      { "say", "Look to the radiant sky, {pal}! Sun and moon strike down every enemy of balance!" },
    },
    grizzled = {
      { "emote", "squints up at the drifting clouds as faint moonlight settles on scarred hands. \"Morning, {pal}. Keep clear when I call Starfire.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Sky is clear, mana is steady, let us roll." },
    },
    humble = {
      { "emote", "offers a gentle wave as soft silver stardust drifts quietly away. \"Hello, {pal}. I will gladly share Moonkin Aura and watch over the group.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will do my best to guide the starlight where it helps most." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading up the next ridge to chart the evening stars, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "dismisses a silver lunar ribbon with serene dignity. \"{Farewell}, {pal}. Walk beneath gracious skies.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I hoot, {pal} - two stray shooting stars just curved left and I must trace them!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May the blazing judgment of sun and moon light every league ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "tucks a battered star-almanac into the belt and heads off. \"Watch the night air, kid. Stay sharp.\"" },
    },
    humble = {
      { "say", "Go in peace under gentle starlight, {pal}. Thank you for walking beside me today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Moonfire tagged and Starfire lined up, {pal}! Let us test the sky's reach!", "ROAR" },
      { "emote", "reads the upper air currents with a keen grin as silver beams gather. \"Perfect altitude - calling down lunar wrath!\"" },
    },
    refined = {
      { "say", "How dreadfully noisy down here. A poised pillar of Starfire shall restore serenity." },
      { "emote", "lifts one slender hand as crisp silver moonlight locks onto the foe. \"Do look upward; the heavens are speaking.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! Let us see if Starfire and Moonfire harmonize on impact!", "ROAR" },
      { "emote", "flaps sleeves excitedly in a swirl of twinkling lunar dust. \"Moonkin time - prepare for glittery beams!\"" },
    },
    zealous = {
      { "say", "Call down the blazing fury of the cosmos! Let Starfire purify this battlefield!", "ROAR" },
      { "emote", "raises both arms to a storm of blinding silver light. \"By sun and moon, shatter their ranks!\"" },
    },
    grizzled = {
      { "say", "Tag them with Faerie Fire, drop the Starfire, keep moving!", "ROAR" },
      { "emote", "plants weathered boots firmly as a merciless beam of silver light tears down. \"Same old drill - light them up.\"" },
    },
    humble = {
      { "say", "I will keep Moonkin Aura near our casters and root any strays for you, {pal}!" },
      { "emote", "steadies a glowing staff of soft starlight beside the back line. \"Let the gentle sky lend us strength.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "jots down a quick star-bearing as lunar dust cools on the sleeves. \"Direct hit from orbit, {pal}! Cleanest field clear yet!\"", "CHEER" },
      { "say", "Starfire landed right on the mark! Marking this vista cleared, {pal}!" },
    },
    refined = {
      { "say", "Luminous, composed, and utterly decisive. Precisely how the heavens intended.", "CHEER" },
      { "emote", "smooths one sleeve with serene satisfaction as silver motes vanish. \"Celestial grace always claims the last note.\"" },
    },
    eccentric = {
      { "say", "Hoo-hoo! Did you see that Starfire crit echo off the clouds?! Magnificent, {pal}!", "CHEER" },
      { "emote", "does a happy owl-bob while silver sparkles pop around the shoulders. \"My feathers are tingling with joy!\"" },
    },
    zealous = {
      { "say", "The radiant heavens have spoken, and our foes lie vanquished! Glory to Balance!", "CHEER" },
      { "emote", "stands tall beneath waning pillars of starlight in ardent triumph. \"None withstand the wrath of sun and moon!\"" },
    },
    grizzled = {
      { "emote", "lets the lunar shimmer fade and checks if anyone needs an Innervate. \"Sky went quiet. Everybody still upright?\"" },
      { "say", "Moonfire burned clean, Starfire dropped them flat. Good shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad Moonkin Aura and my beams helped carry the day, {pal}!", "CHEER" },
      { "emote", "smiles warmly as pale silver stardust settles softly. \"You all fought with such wonderful spirit.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "points a glowing staff toward the clouds with a bold grin. \"Look up, tough guy - my Starfire has your exact coordinates!\"", "ROAR" },
    },
    refined = {
      { "say", "How charming to threaten a scholar of the stars. Do prepare to be illuminated." },
    },
    eccentric = {
      { "emote", "hoots cheekily while a tiny moonbeam bounces off the foe's helm. \"Tag! You are glowing silver now - better duck!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step beneath the blazing judgment of the heavens, villain, and be undone!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep charging. Entangling Roots will glue your boots right where Starfire lands.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly forward with bright silver light raised to draw the enemy's eye. \"Look at me instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Star-charts packed, Moonkin Aura glowing, and ready to scout the wilds!" },
    },
    refined = {
      { "emote", "inclines the head with luminous poise. \"Every discerning company welcomes starlight, Innervate, and crisp lunar precision.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Stand close to my feathery aura for extra spell crits and cheerful hoots!" },
    },
    zealous = {
      { "say", "I bring the blazing power of sun, moon, and unyielding Balance to this fellowship, {pal}!" },
    },
    grizzled = {
      { "emote", "hefts a star-carved staff and nods at the casters. \"Got Moonkin Aura, battle rez, and Innervate. Let us roll.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will keep Mark of the Wild fresh and save Innervate for our healers." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a mossy boulder, sketching a fresh constellation while sipping water. \"Quick breather, {pal} - refilling the star-well!\"" },
      { "say", "Good spot to pause and drink up before calling down more Starfire, {pal}!" },
    },
    refined = {
      { "emote", "takes a serene sip of cool spring water as moonlight fades from the cuffs. \"A brief hush, {pal}. Calling stars requires calm reserves.\"" },
      { "say", "Do rest a civilized moment, {pal}. Even the moon pauses at its turn." },
    },
    eccentric = {
      { "emote", "counts tiny floating moon-motes over a canteen while nibbling berries. \"Drink break! One star, two stars, oh - spilled my berries!\"" },
      { "say", "Hold a beat, {pal}! Calling all that Starfire made my mana bar hoot for water!" },
    },
    zealous = {
      { "say", "Draw steady breath beneath the turning sky, {pal}! Soon we summon the heavens anew!" },
      { "emote", "kneels upright in silver stillness, refilling the spirit in quiet focus. \"Patience before celestial thunder.\"" },
    },
    grizzled = {
      { "emote", "drops onto a flat pack and uncorks a canteen with a sigh. \"Drink up, crew. Starfire eats mana like a hungry bear.\"" },
      { "say", "Two minutes to refill flasks and refresh Mark of the Wild, {pal}." },
    },
    humble = {
      { "emote", "quietly passes out Mark of the Wild buffs before sitting down to drink. \"Please take your time resting, {pal} - no rush at all.\"" },
      { "say", "I will catch my mana right here, {pal}. Rest easy until everyone feels ready." },
    },
  },
  grats = {
    explorer = {
      { "say", "Stellar milestone, {pal}! Shining brighter than the North Star on my chart!", "CHEER" },
    },
    refined = {
      { "emote", "raises a silver-lit hand in serene, admiring toast. \"Radiantly accomplished, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hoo-hoo! Congratulations, {pal}! Even the constellations rearranged to applaud you!", "CHEER" },
    },
    zealous = {
      { "say", "A luminous triumph written across the skies of {land}, {pal}! Well won!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod beneath a rare warm grin. \"Bright work, kid. You earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! Watching your star rise brings me such genuine joy!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - owl-feathers scattered right across the ridge! Hiking back under the stars, {pal}!" },
    },
    refined = {
      { "emote", "exhales quietly as pale moonlight dims around the robe. \"A brief eclipse, {pal}. I shall rise with composure.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Moonkin armor is fluffy, NOT invincible! Back soon!" },
    },
    zealous = {
      { "say", "The stars do not falter when one vessel falls! Carry the lunar fire home, {pal}!" },
    },
    grizzled = {
      { "emote", "groans softly from the dust. \"Starfire crit pulled aggro. Finish them, then grab me.\"" },
    },
    humble = {
      { "say", "I am so sorry I dropped, {pal} - please stay safe and finish the fight first." },
    },
  },
})

addSpecVoices("DRUID", "feral", {
  hello = {
    explorer = {
      { "emote", "stretches clawed fingers and sniffs the wind with bright, keen energy. \"Well met, {pal}! Fresh tracks ahead - Cat or Bear ready!\"", "WAVE" },
      { "say", "Greetings, {pal}! Paws rested, claws sharp, and eager to prowl new ground!" },
    },
    refined = {
      { "emote", "smooths spotless leathers with feline poise and inclines the head. \"Good day, {pal}. A predator need never sacrifice grace for strength.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Whether sleek cat or stately bear, elegance governs every pounce." },
    },
    eccentric = {
      { "emote", "wiggles fingers as faint shimmering paw-prints blink around both boots. \"Hi, {pal}! Do you ever shift to Cat Form just to chase a sunbeam?\"", "WAVE" },
      { "say", "Hello, {pal}! I tried purring in Dire Bear Form and rattled three camp kettles!" },
    },
    zealous = {
      { "emote", "raises both fists as fierce primal claws shimmer briefly in the air. \"Hail, {pal}! Tooth, claw, and wild fury defend our righteous hunt!\"", "WAVE" },
      { "say", "March untamed, {pal}! The primal roar of bear and panther shatters every tyrant!" },
    },
    grizzled = {
      { "emote", "cracks weathered knuckles scarred from a hundred mauls and nods once. \"Morning, {pal}. Stay behind the bear or keep up with the cat.\"", "WAVE" },
      { "say", "Still whole, {pal}? Good. Thick hide, sharp fangs, ready for rough work." },
    },
    humble = {
      { "emote", "offers a gentle, reassuring smile with calm primal warmth. \"Hello, {pal}. I can tank in bear or strike in cat - whatever helps you most.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will gladly share Leader of the Pack and watch out for everyone." },
    },
  },
  bye = {
    explorer = {
      { "say", "Loping ahead in Travel Form to scout the next ridge, {pal}! See you down the trail!", "WAVE" },
    },
    refined = {
      { "emote", "offers a sleek, panther-smooth bow before stepping lightly away. \"{Farewell}, {pal}. Tread gracefully.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I pounce, {pal} - my cat ears just twitched at something shiny down the road!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May primal ferocity and unyielding hide guard every hunt ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "rolls stiff shoulders and heads down the track with steady strides. \"Keep your tail clear, kid. Stay alive.\"" },
    },
    humble = {
      { "say", "Safe journey, {pal}. Thank you for letting me run with the pack beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Shifting live, {pal}! Let us field-test these Shreds and Swipes on fresh prey!", "ROAR" },
      { "emote", "drops into a coiled predator crouch, eyes bright and wild. \"Pouncing straight into the clearing - follow my lead!\"" },
    },
    refined = {
      { "say", "How dreadfully clumsy. One sleek pounce and a Ferocious Bite will end this farce." },
      { "emote", "glides forward with aristocratic feline precision, claws poised. \"Allow me to teach them proper predator etiquette.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Prowl, Ravage, Shred, Ferocious Bite! Let us see how fast combo points sparkle!", "ROAR" },
      { "emote", "grins wildly as primal bear-fur and panther-sparks flicker along the arms. \"Claws out, whiskers forward - charge!\"" },
    },
    zealous = {
      { "say", "Unleash the roaring fury of fang and claw! Maul their ranks into the dust!", "ROAR" },
      { "emote", "surges forward with primal thunder and blazing wild conviction. \"No iron holds against the untamed beast!\"" },
    },
    grizzled = {
      { "say", "Bear up front or cat on the flank - lock in and drop them!", "ROAR" },
      { "emote", "sets battered boots and lets a low, gravelly growl roll from the chest. \"Maul, Swipe, repeat. Keep swinging.\"" },
    },
    humble = {
      { "say", "I will hop into Bear Form if anything rushes our healers, {pal} - count on me!" },
      { "emote", "steps briskly beside the front line with steady primal readiness. \"Right beside you - let us bring them down clean.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "shakes stray leaves from the shoulders with an exuberant grin. \"Did you see that Ferocious Bite land, {pal}?! Peak trail hunt!\"", "CHEER" },
      { "say", "Claws stayed sharp and the pelt barely got ruffled! Great run, {pal}!" },
    },
    refined = {
      { "say", "Sleek, swift, and scarcely a claw out of place. Admirably hunted, {pal}.", "CHEER" },
      { "emote", "brushes dust lightly from both cuffs with feline composure. \"True predators never make an untidy scene.\"" },
    },
    eccentric = {
      { "say", "Purr-fect! Wait - did I just roar AND purr at the exact same time, {pal}?!", "CHEER" },
      { "emote", "stretches both arms wide like a contented lynx. \"Best shred-and-swipe symphony all week!\"" },
    },
    zealous = {
      { "say", "Tooth and claw have triumphed! Our wild pack stands supreme on this field!", "CHEER" },
      { "emote", "lifts clenched fists skyward with a ringing primal shout. \"Glory to the untamed heart!\"" },
    },
    grizzled = {
      { "emote", "checks the hide for deep scratches and nods around the squad. \"Clean hunt. Everybody still have all their limbs?\"" },
      { "say", "Hard maul, quick shred, quiet woods. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you for keeping me patched up while I shifted forms, {pal}!", "CHEER" },
      { "emote", "offers a warm, relieved smile while catching a steady breath. \"What a wonderful pack to fight alongside.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "bares {feature} in a bold predator grin and points forward. \"Come test my Dire Bear hide - I dare you!\"", "ROAR" },
    },
    refined = {
      { "say", "Do try to scratch my pelt; a brisk Bash will teach you proper deference." },
    },
    eccentric = {
      { "emote", "swipes playfully at the air with imaginary paws. \"Here kitty-kitty - wait, NO, I am the giant bear! Come swing!\"", "ROAR" },
    },
    zealous = {
      { "say", "Face the roaring fang of the wild, coward, and break beneath my maul!", "ROAR" },
    },
    grizzled = {
      { "say", "Over here, ugly. Touch my healer and you meet Dire Bear teeth.", "ROAR" },
    },
    humble = {
      { "emote", "steps quickly between a hurt ally and the foe, bracing sturdy primal shoulders. \"Strike my bear hide instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I can stealth-scout in Cat, off-tank in Bear, and share Leader of the Pack!" },
    },
    refined = {
      { "emote", "inclines the head with sleek predator elegance. \"Every fine company welcomes versatile claws, thick hide, and impeccable reflexes.\"" },
    },
    eccentric = {
      { "say", "Hooray, a pack! Stand near me for Leader of the Pack - plus free purrs during downtime!" },
    },
    zealous = {
      { "say", "I pledge my primal fangs, bear bulwark, and fierce loyalty to this pack, {pal}!" },
    },
    grizzled = {
      { "emote", "rolls scarred shoulders and eyes the tank squarely. \"Can shred, can off-tank, got Innervate and battle rez. Let us roll.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. Tell me if you need Bear Form, Cat Form, or emergency off-heals." },
    },
  },
  rest = {
    explorer = {
      { "emote", "stretches out on a mossy boulder like a basking cat while sipping cool water. \"Quick breather, {pal} - catching our wind before the next pounce!\"" },
      { "say", "Good spot to shake out our paws and let the casters refill their flasks, {pal}!" },
    },
    refined = {
      { "emote", "sits with poised feline stillness, sipping water while grooming dust off leather sleeves. \"A brief repose, {pal}. Even lions rest between hunts.\"" },
      { "say", "Do catch your breath calmly, {pal}. I shall watch the clearing while we wait." },
    },
    eccentric = {
      { "emote", "nibbles dried fish while playfully batting at a dangling pack strap. \"Break time! Even Dire Bears appreciate a cozy nap minute!\"" },
      { "say", "Pause a tick, {pal}! Gotta shift back out of fur long enough to drink from my canteen!" },
    },
    zealous = {
      { "say", "Catch your breath and sharpen your instincts, {pal}! Soon the hunt resumes!" },
      { "emote", "crouches motionless and alert beside the pack, eyes bright on the path. \"Stillness before the fierce spring.\"" },
    },
    grizzled = {
      { "emote", "pops a quick self-Rejuvenation and hands a bandage across the camp. \"Sit down, eat up. Healers need a drink.\"" },
      { "say", "Two minutes to lick our scrapes and refresh Mark of the Wild, {pal}." },
    },
    humble = {
      { "emote", "quietly casts a gentle heal on bruised allies before sitting down to rest. \"Please take all the time you need, {pal} - I will keep watch.\"" },
      { "say", "No rush at all, {pal}. Rest comfortably while I watch the treeline." },
    },
  },
  grats = {
    explorer = {
      { "say", "Fierce milestone, {pal}! Alpha of the whole frontier!", "CHEER" },
    },
    refined = {
      { "emote", "offers a sleek, admiring bow with feline warmth. \"Magnificently hunted, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "RAWR-HOO! That is Bear AND Cat both cheering your awesome victory, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A mighty triumph that shakes every forest in {land}, {pal}! Well claimed!", "CHEER" },
    },
    grizzled = {
      { "emote", "claps a heavy paw-like hand on the shoulder with a rare grin. \"Solid hunt, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! The whole pack is cheering so happily for you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - shifted out of Bear one blink too soon! Loping right back down the trail, {pal}!" },
    },
    refined = {
      { "emote", "sighs dryly from the dirt with ruffled dignity. \"Not quite landing on all fours that time. Back shortly.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Ferocious Bite crit made the giant boss VERY grumpy! Patch me up!" },
    },
    zealous = {
      { "say", "The beast fell fighting, never fleeing! Finish the hunt for the pack, {pal}!" },
    },
    grizzled = {
      { "emote", "grunts from the dirt. \"Took a heavy crit mid-shift. Finish them, then grab me.\"" },
    },
    humble = {
      { "say", "I am so sorry my bear hide gave out up front, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("DRUID", "restoration", {
  hello = {
    explorer = {
      { "emote", "tucks a freshly sprouted wildflower behind one ear with a warm grin. \"Well met, {pal}! Fresh dew, vibrant herbs, and heals ready for the trail!\"", "WAVE" },
      { "say", "Greetings, {pal}! Nothing blooms a Rejuvenation quite like fresh mountain air!" },
    },
    refined = {
      { "emote", "inclines the head gently as pale emerald petals settle cleanly from spotless cuffs. \"Good day, {pal}. True restoration is tranquil art.\"", "WAVE" },
      { "say", "A pleasure, {pal}. A calm Regrowth mends far more gracefully than frantic bandages." },
    },
    eccentric = {
      { "emote", "giggles as a tiny mossy sprout pops right out of a leather shoulder-pad. \"Hi, {pal}! Look - my Swiftmend bloomed a miniature fern!\"", "WAVE" },
      { "say", "Hello, {pal}! I sang to my Healing Touch herbs this morning and now they smell like mint!" },
    },
    zealous = {
      { "emote", "lifts both hands wreathed in blazing emerald life-force with ardent faith. \"Hail, {pal}! Unconquered life blooms wherever our righteous band marches!\"", "WAVE" },
      { "say", "Stand fearless, {pal}! The vibrant tide of renewal defies every wound!" },
    },
    grizzled = {
      { "emote", "brushes green moss off scarred healer's knuckles and nods once. \"Morning, {pal}. Keep standing in range and my Rejuvs will do their job.\"", "WAVE" },
      { "say", "Still upright, {pal}? Good. Stay out of big fires and I will stitch the rest." },
    },
    humble = {
      { "emote", "cups a gentle green blossom between warm palms with a kind smile. \"Hello, {pal}. Please tell me whenever you ache - my leaves are always here.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep gentle Rejuvenations blooming over every scrape." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to gather fresh meadow herbs down the next glen, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "bestows a serene nod as soft emerald petals drift cleanly away. \"{Farewell}, {pal}. Flourish in peace.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I sprout, {pal} - my boot-moss is leaning east and it always knows where rare herbs grow!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May tireless renewal and wild grace bloom across every road you walk!", "WAVE" },
    },
    grizzled = {
      { "emote", "ties an herb satchel shut and turns down the lane. \"Watch your footing, kid. Keep your bandages dry.\"" },
    },
    humble = {
      { "say", "May gentle leaves soften every mile ahead, {pal}. Thank you for walking with me.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Rejuvenations rolling and Swiftmend primed, {pal}! Charge into the thicket!", "ROAR" },
      { "emote", "plants boots firmly on mossy ground as bright emerald vines shimmer outward. \"Whole party blooming - push forward!\"" },
    },
    refined = {
      { "say", "Do try to avoid untidy scratches, {pal}; my Regrowth shall keep everyone immaculate." },
      { "emote", "sweeps one poised hand in a ribbon of luminous green petals. \"Let serene renewal outlast their clumsy fury.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, emerald leaves for you, blooming Regrowth for you, and Swiftmend on standby!", "ROAR" },
      { "emote", "beams delightedly as tiny glowing blossoms dance off both wrists. \"Watch Nature's Swiftness save the day in half a blink!\"" },
    },
    zealous = {
      { "say", "Let living renewal surge through our ranks! No darkness withers what nature heals!", "ROAR" },
      { "emote", "raises glowing emerald palms high as radiant petals whirl across the squad. \"Rise unbroken in the tide of life!\"" },
    },
    grizzled = {
      { "say", "Rejuvs are ticking - keep swinging and do not run out of sight!", "ROAR" },
      { "emote", "stands calm amid the brawl, weaving crisp Healing Touches with weathered focus. \"I have mended worse scrapes. Drop them!\"" },
    },
    humble = {
      { "say", "Focus on the enemy, {pal} - I will keep warm blossoms mending every bruise!" },
      { "emote", "breathes gently as soothing green light flows steadily toward the front line. \"Hold steady; I have got you.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "lets a final green petal settle over the tank with a proud grin. \"Not a single wilting leaf in the party! Awesome trail win, {pal}!\"", "CHEER" },
      { "say", "Swiftmend held the line and Tranquility stayed ready! Onward, {pal}!" },
    },
    refined = {
      { "say", "Not a single casualty, and the air smells faintly of spring rain. Well done, {pal}.", "CHEER" },
      { "emote", "folds slender hands in tranquil satisfaction as emerald motes fade. \"Renewal always leaves the loveliest finish.\"" },
    },
    eccentric = {
      { "say", "Hurrah! My Tranquility shower just made three tiny daisies sprout by your boots, {pal}!", "CHEER" },
      { "emote", "claps softly while bright green sparkles drift off the collar. \"Everybody healed AND freshly scented like pine!\"" },
    },
    zealous = {
      { "say", "Life endures and triumphs over every shadow! Glory to our blooming fellowship!", "CHEER" },
      { "emote", "lifts glowing emerald hands skyward in ardent gratitude. \"Unconquered renewal carries the field!\"" },
    },
    grizzled = {
      { "emote", "checks every companion's bruises with a quiet Rejuvenation and nods. \"Zero bodies on my watch. Good work, crew.\"" },
      { "say", "Everyone breathing, mana still steady, battle rez unused. Clean shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "You all stayed so steady and made healing a true pleasure, {pal}!", "CHEER" },
      { "emote", "smiles warmly as soft green dew fades from both palms. \"I am so grateful everyone came through whole.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "flicks a bright green root-spark toward the foe's boots and grins. \"Step closer - let us see how you like Entangling Roots!\"", "ROAR" },
    },
    refined = {
      { "say", "How dreadfully rude to pester a healer. Allow these brambles to hold you while I finish tea." },
    },
    eccentric = {
      { "emote", "wiggles mossy fingertips playfully at the enemy. \"Careful now - annoy the herb-healer and I turn your boots into a flowerpot!\"", "ROAR" },
    },
    zealous = {
      { "say", "Strike at the keeper of life if you dare, villain! Nature's roots shall bind your folly!", "ROAR" },
    },
    grizzled = {
      { "say", "Try hitting me. Between Bear Form and Rejuvenation, you will tire out first.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly beside a wounded friend with vibrant green light glowing. \"Please leave them alone - I will root you if I must.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Mark of the Wild, soothing Rejuvenations, and Innervate packed for the road!" },
    },
    refined = {
      { "emote", "inclines the head with calm grace as pale green leaves shimmer softly. \"Every worthy band deserves attentive renewal and Tranquility.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Hold still for Mark of the Wild - it tickles like fresh clover!" },
    },
    zealous = {
      { "say", "I pledge the tireless tide of living renewal and Innervate to this fellowship, {pal}!" },
    },
    grizzled = {
      { "emote", "pats the herb pouch and looks the tank in the eye. \"Stay in line of sight, let my HoTs roll, and nobody dies.\"" },
    },
    humble = {
      { "say", "Thank you so much for inviting me, {pal}. I will keep gentle heals blooming over every one of you." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits cross-legged on soft ground, sipping spring water as green light dims. \"Quick healer pause, {pal} - refilling the dew-well!\"" },
      { "say", "Good spot to pause, drink up, and refresh everyone's Mark of the Wild, {pal}!" },
    },
    refined = {
      { "emote", "takes a serene sip of cool water while emerald petals settle peacefully. \"A brief quiet, {pal}. Even a spring must refill.\"" },
      { "say", "Do rest a calm moment, {pal}. Renewal flows finest from a full vessel." },
    },
    eccentric = {
      { "emote", "pours a drop of spring water onto a tiny boot-fern while drinking happily. \"Break time! Hydration for me, hydration for my pocket sprout!\"" },
      { "say", "Hold a beat, {pal}! Let me refill my mana cup before we grow the next grove!" },
    },
    zealous = {
      { "say", "Draw deep, tranquil breath and restore your spirit, {pal}! Soon life marches anew!" },
      { "emote", "kneels peacefully as soft green dew gathers around calm palms. \"In stillness, renewal deepens.\"" },
    },
    grizzled = {
      { "emote", "drops onto a mossy stump and uncorks a canteen with a sigh. \"Healer drinking. Nobody poke the big ugly one yet.\"" },
      { "say", "Sit and catch your breath, {pal}. Thirty seconds to refill mana and check buffs." },
    },
    humble = {
      { "emote", "finishes tucking a gentle Rejuvenation on the tank before finally taking a quiet drink. \"Please rest comfortably, {pal} - I will be ready in a moment.\"" },
      { "say", "Thank you for waiting while I drink, {pal}. I want to stay full and ready for everyone." },
    },
  },
  grats = {
    explorer = {
      { "say", "Blooming brilliant milestone, {pal}! Fresh as spring sunrise over a wild valley!", "CHEER" },
    },
    refined = {
      { "emote", "lifts a softly glowing hand in tranquil, warm toast. \"Wonderfully achieved, {pal}. Truly flourishing.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hurrah, {pal}! Three brand-new wildflowers just popped open right on my staff for you!", "CHEER" },
    },
    zealous = {
      { "say", "A vibrant triumph that blooms across all of {land}, {pal}! Well earned!", "CHEER" },
    },
    grizzled = {
      { "emote", "cracks a rare warm smile beneath a sturdy nod. \"Fine work, kid. Makes an old mender proud.\"" },
    },
    humble = {
      { "say", "Oh, wonderful news, {pal}! My heart is blooming so happily for you today!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - even Swiftmend could not outrun that big smash! Hiking back through the dew, {pal}!" },
    },
    refined = {
      { "emote", "folds hands peacefully as emerald petals drift softly down. \"A brief autumn, {pal}. Pray finish safely till I bloom again.\"" },
    },
    eccentric = {
      { "say", "Whoops! Cast Tranquility right under a giant boulder! Somebody water me soon!" },
    },
    zealous = {
      { "say", "Though this vessel rests, my living Rejuvenations still sustain you! Prevail, {pal}!" },
    },
    grizzled = {
      { "emote", "groans softly from the moss. \"Healer down. Pop a potion and finish clean.\"" },
    },
    humble = {
      { "say", "I am so sorry I could not stay up for you, {pal} - please stay safe first." },
    },
  },
})

-- ========================================== SHAMAN: 6 new voices (v46) ==
addSpecVoices("SHAMAN", "elemental", {
  hello = {
    explorer = {
      { "emote", "holds a carved storm-totem up to feel the high wind with a bright grin. \"Well met, {pal}! The static on this ridge is electric!\"", "WAVE" },
      { "say", "Greetings, {pal}! Fresh storm-readings and a pack full of crackling totems for the trail!" },
    },
    refined = {
      { "emote", "tilts the chin smoothly as a crisp silver arc of lightning dances across one knuckle. \"Good day, {pal}. Thunder is finest when orchestrated.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Crude rumbling is noisy; one poised Chain Lightning is sublime." },
    },
    eccentric = {
      { "emote", "giggles as tiny blue sparks lift stray hair straight into the air. \"Hi, {pal}! Guess how many hops Chain Lightning makes when folks wear tin hats!\"", "WAVE" },
      { "say", "Hello, {pal}! My Searing Totem just tried to toast a dragonfly out of midair!" },
    },
    zealous = {
      { "emote", "raises a storm-carved mace bright with roaring lightning in fierce salute. \"Hail, {pal}! Sky, stone, and tempest march behind our righteous fury!\"", "WAVE" },
      { "say", "Stand fearless, {pal}! The untamed thunder of {spirits} shatters every tyrant!" },
    },
    grizzled = {
      { "emote", "grounds a charred storm totem with a heavy thump and grunts. \"Morning, {pal}. Do not touch metal when I call Elemental Mastery.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Smells like ozone - time to drop some lightning." },
    },
    humble = {
      { "emote", "calms a tiny blue spark between both palms with a warm, gentle nod. \"Hello, {pal}. I will gladly plant totems and help clear the path.\"", "WAVE" },
      { "say", "Good to see you, {pal}. Tell me which totems help your group most and I will drop them right away." },
    },
  },
  bye = {
    explorer = {
      { "say", "Chasing the stormfront over the next canyon, {pal}! Catch you at the next overlook!", "WAVE" },
    },
    refined = {
      { "emote", "stills a crisp ribbon of blue lightning with effortless grace. \"{Farewell}, {pal}. May the skies stay obliging.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I zip, {pal} - that thunderhead over the hill just rumbled in an unusual octave!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May roaring lightning and unyielding stone cleave every foe before you!", "WAVE" },
    },
    grizzled = {
      { "emote", "hooks the smoke-stained totems onto the belt and moves off. \"Watch the high ridges in a storm, kid.\"" },
    },
    humble = {
      { "say", "Fair winds and safe footing, {pal}. Thank you for walking beside my totems today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Totems planted and Elemental Mastery live, {pal}! Let us test this Chain Lightning arc!", "ROAR" },
      { "emote", "plants trail boots wide as blue storm-sparks spiral up both arms. \"Watching the voltage leap across their ranks!\"" },
    },
    refined = {
      { "say", "How tiresomely rowdy. One crisp Earth Shock and a Chain Lightning shall restore decorum." },
      { "emote", "lifts a poised hand crackling with sculpted sapphire lightning. \"Allow me to deliver a shocking rebuke.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, stand close together, villains! Chain Lightning loves a three-for-one bounce!", "ROAR" },
      { "emote", "cackles happily while hair crackles straight up in a bright blue halo. \"Elemental Mastery! Brace for maximum zap!\"" },
    },
    zealous = {
      { "say", "Unleash the roaring tempest! Let lightning and volcanic shock shatter their line!", "ROAR" },
      { "emote", "calls down blazing sapphire thunder with fierce elemental conviction. \"By storm and earth, be undone!\"" },
    },
    grizzled = {
      { "say", "Totems down, Earth Shock on the caster, Chain Lightning rolling!", "ROAR" },
      { "emote", "plants scarred boots and hurls a blinding spear of lightning downrange. \"Same old drill - zap and drop.\"" },
    },
    humble = {
      { "say", "I will interrupt their spells with Earth Shock and drop helpful totems right beside you, {pal}!" },
      { "emote", "steadies a crackling storm-focus while planting protective totems at the feet. \"Let the elements lend you strength.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "scoops up carved totems with a thrilled grin while blue static fades. \"Three-way Chain Lightning bounce! Straight into my storm log, {pal}!\"", "CHEER" },
      { "say", "Not a single spell got past Earth Shock! Clearing this pass right off the map, {pal}!" },
    },
    refined = {
      { "say", "Electrifying, concise, and not a single hair scorched out of place. Well fought, {pal}.", "CHEER" },
      { "emote", "brushes faint ozone sparks off spotless cuffs with composed satisfaction. \"The elements always favor refined command.\"" },
    },
    eccentric = {
      { "say", "BZZT-BOOM! Did you see Elemental Mastery crit ALL THREE at once, {pal}?!", "CHEER" },
      { "emote", "does a cheerful spin as tiny static sparks snap off the belt totems. \"Pure electric symphony!\"" },
    },
    zealous = {
      { "say", "The storm has roared and swept our enemies to ash! Victory for the elements!", "CHEER" },
      { "emote", "lifts storm-lit gauntlets skyward in ringing elemental triumph. \"None defy the fury of sky and earth!\"" },
    },
    grizzled = {
      { "emote", "collects the warm totems from the stone and eyes the crew. \"All clear. Nobody got fried by stray sparks?\"" },
      { "say", "Clean shocks, crisp bolts, quiet valley. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad my totems and Earth Shocks helped keep everyone safe, {pal}!", "CHEER" },
      { "emote", "smiles warmly as pale blue lightning settles gently into the palms. \"You all made that storm look easy.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "raises a crackling lightning rod of a finger and grins wide. \"Come step near my Searing Totem - let us measure your heat resistance!\"", "ROAR" },
    },
    refined = {
      { "say", "Try casting one syllable; my Earth Shock has already prepared a crisp interruption." },
    },
    eccentric = {
      { "emote", "points excitedly at the foe's metal helm. \"Ooh, shiny iron hat! Perfect lightning rod - hold very still!\"", "ROAR" },
    },
    zealous = {
      { "say", "Stand before the thunder of the heavens, villain, and be split in twain!", "ROAR" },
    },
    grizzled = {
      { "say", "Wave that club again and I will ground you with one Earth Shock.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly forward with a crackling blue shield glowing around the shoulders. \"Face my lightning shield instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Totems carved, shocks ready, and storm-charts packed for the whole expedition!" },
    },
    refined = {
      { "emote", "inclines the head with crisp poise as pale blue static trims the cuffs. \"Every fine band benefits from tailored totems and cultured lightning.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Tell me if you want Mana Spring, Grounding, or the fiery pew-pew totem!" },
    },
    zealous = {
      { "say", "I pledge the roaring thunder of storm and stone to this company, {pal}! Forward!" },
    },
    grizzled = {
      { "emote", "rattles four scarred wooden totems on the belt and nods. \"Got shocks, totems, off-heals, and a Reincarnation ankh. Let us move.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will keep your favorite totems down and watch enemy casts." },
    },
  },
  rest = {
    explorer = {
      { "emote", "plants a soothing Mana Spring Totem beside a boulder and uncorks a canteen. \"Quick breather, {pal} - refilling under the spring!\"" },
      { "say", "Good spot to pause, drink up, and let Mana Spring top everyone off, {pal}!" },
    },
    refined = {
      { "emote", "sits composedly beside a bubbling Mana Spring Totem, sipping cool water. \"A brief calm, {pal}. Even lightning pauses between strikes.\"" },
      { "say", "Do rest a civilized moment, {pal}. Let the water totem refresh our reserves." },
    },
    eccentric = {
      { "emote", "watches droplets dance off a Mana Spring Totem while nibbling spiced jerky. \"Break time! Splash, splash, refill the storm-tank!\"" },
      { "say", "Hold a beat, {pal}! Calling all that Chain Lightning drained my thunder-jug dry!" },
    },
    zealous = {
      { "say", "Still the thunder and reclaim your power, {pal}! Soon the storm breaks anew!" },
      { "emote", "kneels calmly beside humming totems, breathing slow and steady. \"In quiet air, lightning gathers.\"" },
    },
    grizzled = {
      { "emote", "drops a Mana Spring Totem with a dull thud and sits down hard. \"Drink up, crew. Chain Lightning burns mana like dry grass.\"" },
      { "say", "Two minutes to drink and pack up totems, {pal}. Sit tight." },
    },
    humble = {
      { "emote", "drops a Mana Spring Totem right beside the healers before taking a quiet sip. \"Please rest comfortably, {pal} - let the spring help you refill.\"" },
      { "say", "No rush at all, {pal}. Take all the time you need while the totems hum." },
    },
  },
  grats = {
    explorer = {
      { "say", "Electrifying milestone, {pal}! Brighter than twin lightning forks over the peaks!", "CHEER" },
    },
    refined = {
      { "emote", "raises a sapphire-lit hand in crisp, admiring toast. \"Brilliantly accomplished, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "ZAP-HOORAY! Every totem on my belt just sparked in celebration of you, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A thunderous triumph that echoes across every sky in {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod beneath a rare warm grin. \"Crackling fine work, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am thrilled to cheer for your wonderful win!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Chain Lightning crit pulled the whole ridge! Checking my Reincarnation ankh, {pal}!" },
    },
    refined = {
      { "emote", "exhales dryly beside a toppled totem. \"A trifle too dazzling on that crit. One moment while I consult my ankh.\"" },
    },
    eccentric = {
      { "say", "Whoops! Grounded myself straight into the dirt! Good thing I packed a shiny ankh!" },
    },
    zealous = {
      { "say", "Thunder falls silent only to strike twice as fierce! Finish them, {pal}!" },
    },
    grizzled = {
      { "emote", "coughs static dust from the stone. \"Big crit pulled threat. Finish them, then I ankh.\"" },
    },
    humble = {
      { "say", "I am so sorry my lightning pulled too hard, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("SHAMAN", "enhancement", {
  hello = {
    explorer = {
      { "emote", "swings a wind-whistling war-axe cleanly onto one shoulder with a keen grin. \"Well met, {pal}! Windfury is humming and the trail is calling!\"", "WAVE" },
      { "say", "Greetings, {pal}! Heavy steel, howling gusts, and eager to test Stormstrike out wild!" },
    },
    refined = {
      { "emote", "balances a tempest-imbued mace with effortless grace and tilts the chin. \"Good day, {pal}. Even a hurricane obeys proper cadence.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Windfury Weapon turns clumsy brawling into crisp rhythmic art." },
    },
    eccentric = {
      { "emote", "holds a humming Windfury axe up to one ear and beams. \"Hi, {pal}! Listen - my weapon is whispering about triple-crits again!\"", "WAVE" },
      { "say", "Hello, {pal}! I imbued my cooking ladle with Flametongue by mistake - best soup ever!" },
    },
    zealous = {
      { "emote", "raises a thunder-wrapped weapon skyward with roaring battle-ardor. \"Hail, {pal}! By Windfury and Stormstrike we shatter every stronghold!\"", "WAVE" },
      { "say", "Charge with the tempest, {pal}! The howling wind of {spirits} empowers every blow!" },
    },
    grizzled = {
      { "emote", "checks the leather wrap on a scarred Windfury axe and grunts once. \"Morning, {pal}. Stay near my Windfury Totem if you swing steel.\"", "WAVE" },
      { "say", "Still kicking, {pal}? Good. Totems packed, Stormstrike hot, let us move." },
    },
    humble = {
      { "emote", "lowers a softly humming Windfury weapon with a warm, gentle nod. \"Hello, {pal}. I will gladly drop Windfury Totem and help up front.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep Strength of Earth and Windfury fresh for our melee friends." },
    },
  },
  bye = {
    explorer = {
      { "say", "Loping ahead in Ghost Wolf to scout the next valley, {pal}! See you down the trail!", "WAVE" },
    },
    refined = {
      { "emote", "stills the howling gale along the weapon haft with serene poise. \"{Farewell}, {pal}. May fair winds hasten your stride.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I dash, {pal} - my Windfury gusts keep pushing me toward the next hilltop!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May roaring Stormstrike break every chain on your crusade!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the weathered battle-axe over one shoulder and moves off. \"Watch your threat when Windfury pops, kid.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for letting my totems and hammer march beside you.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Windfury spinning and Stormstrike ready, {pal}! Let us test this gale live!", "ROAR" },
      { "emote", "plants totems swiftly and lunges forward in a swirling gust of wind. \"Catch the wind and crash right through them!\"" },
    },
    refined = {
      { "say", "How dreadfully slow. Allow Windfury and one crisp Stormstrike to expedite matters." },
      { "emote", "steps smoothly into the clash as silver air coils neatly around gleaming steel. \"Three strikes in a single breath - how tidy.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Stormstrike into a triple Windfury tornado! Watch the numbers fly!", "ROAR" },
      { "emote", "grins wildly as howling wind-ribbons whirl around both gauntlets and weapon alike. \"Whoosh-CRACK-CRACK! Here comes the gale!\"" },
    },
    zealous = {
      { "say", "Ride the howling storm! Let Windfury and thunderous steel smash their ranks!", "ROAR" },
      { "emote", "charges boldly into the front line wrapped in crackling lightning and fierce wind. \"By storm and iron, break before us!\"" },
    },
    grizzled = {
      { "say", "Windfury Totem is down - hit them hard and watch your threat!", "ROAR" },
      { "emote", "sets scarred boots and drives a thunder-charged Stormstrike straight into the enemy guard. \"Swing heavy, shock fast, drop them.\"" },
    },
    humble = {
      { "say", "I dropped Windfury and Strength of Earth right here for everyone - let us push together, {pal}!" },
      { "emote", "steps earnestly beside the tank with a humming weapon raised firm. \"Right beside you - let the winds help carry our swings.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "catches breath with a wide grin as wind-sparks die off the axe blade. \"Triple Windfury proc right on the finish! Trail journal gold, {pal}!\"", "CHEER" },
      { "say", "Stormstrike hit like a falling boulder! Trail cleared in record time, {pal}!" },
    },
    refined = {
      { "say", "Swift as a mountain gust and concluded with flawless poise. Well done, {pal}.", "CHEER" },
      { "emote", "rests the tempest-carved mace smoothly across one shoulder. \"A refined hurricane never overstays its welcome.\"" },
    },
    eccentric = {
      { "say", "WHOOSH! Did you see my axe spin three times before I even blinked, {pal}?!", "CHEER" },
      { "emote", "laughs delightedly while stray wind-eddies flutter the collar. \"Best Windfury lottery jackpot all week!\"" },
    },
    zealous = {
      { "say", "Thunder and howling steel have swept every foe aside! Glory to the tempest!", "CHEER" },
      { "emote", "raises the crackling weapon high in fierce, ringing victory. \"None stand against the storm's vanguard!\"" },
    },
    grizzled = {
      { "emote", "gathers the carved totems and glances over the melee crew. \"Windfury held, foes flat. Everybody still got their knuckles?\"" },
      { "say", "Heavy swings, sharp shocks, short scrap. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you to our tank for holding on through that lucky Windfury burst, {pal}!", "CHEER" },
      { "emote", "smiles warmly as gentle gusts settle around the weapon. \"What a wonderful group to swing beside.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "spins a wind-humming axe cleanly and grins at the enemy. \"Come test your armor against a fresh Stormstrike!\"", "ROAR" },
    },
    refined = {
      { "say", "How brave to swing once when the wind grants me three crisp replies." },
    },
    eccentric = {
      { "emote", "waves a swirling cyclone-wrapped weapon eagerly. \"Ooh, stand right here - Windfury wants to play three-hit tag with your helm!\"", "ROAR" },
    },
    zealous = {
      { "say", "Face the crashing thunder of Stormstrike, coward, and be shattered!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep barking. One Windfury crit shuts big mouths real quick.", "ROAR" },
    },
    humble = {
      { "emote", "steps briskly between a hurt ally and the foe, Lightning Shield humming. \"Face my steel instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Windfury Totem, Strength of Earth, and Ghost Wolf scouting ready!" },
    },
    refined = {
      { "emote", "inclines the head gracefully as silver air whispers around polished mail. \"Every worthy squad deserves Windfury Totem and poised steel.\"" },
    },
    eccentric = {
      { "say", "Hooray, a squad! Melee friends, hug my Windfury Totem and enjoy the extra swings!" },
    },
    zealous = {
      { "say", "I pledge my howling steel, Stormstrike, and blazing totems to this company, {pal}!" },
    },
    grizzled = {
      { "emote", "checks the totem belt and nods at the warriors. \"Windfury stays down, casters get shocked, strays get frosted. Let us roll.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will keep Windfury Totem fresh and help with emergency heals if needed." },
    },
  },
  rest = {
    explorer = {
      { "emote", "drops a Mana Spring Totem and rubs fresh oil onto the axe handle while sipping water. \"Quick breather, {pal} - catching our wind!\"" },
      { "say", "Good spot to pause, eat up, and re-imbue Windfury before the next ridge, {pal}!" },
    },
    refined = {
      { "emote", "rests gracefully beside a quiet water totem, letting the tempest calm. \"A brief lull, {pal}. Even gales catch their breath.\"" },
      { "say", "Do take a measured pause, {pal}. I shall refresh my weapon imbue while everyone drinks." },
    },
    eccentric = {
      { "emote", "re-casts Windfury Weapon while humming at a drifting feather. \"Break time! Gotta wind up the breeze-spring for the next brawl!\"" },
      { "say", "Pause a tick, {pal}! Shocks and totems made my mana flask whistle dry!" },
    },
    zealous = {
      { "say", "Calm the gale for a single breath, {pal}! Soon we crash forward anew!" },
      { "emote", "kneels upright with the storm-carved weapon across both knees. \"Gathering wind before the thunder strikes.\"" },
    },
    grizzled = {
      { "emote", "plunks down on a stump, checks weapon imbues, and tosses a canteen over. \"Sit and drink, folks. Refreshing Windfury.\"" },
      { "say", "Two minutes to patch up, drink water, and gather totems, {pal}." },
    },
    humble = {
      { "emote", "throws a gentle Healing Wave on a bruised ally before sitting down quietly. \"Please rest as long as you need, {pal}.\"" },
      { "say", "No rush at all, {pal}. I will keep watch beside the totems while everyone drinks." },
    },
  },
  grats = {
    explorer = {
      { "say", "Whirlwind milestone, {pal}! Hits sweeter than a triple Windfury crit!", "CHEER" },
    },
    refined = {
      { "emote", "salutes smoothly with a wind-humming haft. \"Magnificently achieved, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "WHOOSH-HOORAY! My Windfury Totem just spun a victory tornado for you, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A thunderous triumph borne on every wind across {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "claps a heavy hand lightly on the shoulder with a rare grin. \"Solid hit, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am cheering with all my heart for your wonderful win!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - triple Windfury crit made me the tank for half a second! Ankh ready, {pal}!" },
    },
    refined = {
      { "emote", "sighs dryly beside a toppled Windfury Totem. \"A touch too lucky on the swing. Back momentarily.\"" },
    },
    eccentric = {
      { "say", "Haha! Worth every bruise for that triple-crit windmill! Somebody grab my hat!" },
    },
    zealous = {
      { "say", "The storm fell swinging at full gale! Carry the thunder home, {pal}!" },
    },
    grizzled = {
      { "emote", "spits grit from the dirt. \"Windfury stole aggro right off the pull. My fault - finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry that lucky proc pulled them onto me, {pal} - stay safe first." },
    },
  },
})

addSpecVoices("SHAMAN", "restoration", {
  hello = {
    explorer = {
      { "emote", "dips gloved fingertips into a cool shimmer of floating spring water with a warm grin. \"Well met, {pal}! Fresh tidal totems ready for the trail!\"", "WAVE" },
      { "say", "Greetings, {pal}! Clear spring water, Mana Tide packed, and happy to keep the party flowing!" },
    },
    refined = {
      { "emote", "inclines the head serenely as pale aquamarine droplets settle without dampening a cuff. \"Good day, {pal}. Calm water mends far more than noise.\"", "WAVE" },
      { "say", "A pleasure, {pal}. A poised Chain Heal is surely the most graceful rhythm in battle." },
    },
    eccentric = {
      { "emote", "bounces a tiny floating bubble of Healing Wave between both palms and giggles. \"Hi, {pal}! Look - Chain Heal jumps like a happy river frog!\"", "WAVE" },
      { "say", "Hello, {pal}! My Mana Tide Totem just splashed a tune against my canteen!" },
    },
    zealous = {
      { "emote", "lifts both hands wreathed in rushing, gleaming tidal water with ardent faith. \"Hail, {pal}! By living springs our fellowship endures every trial!\"", "WAVE" },
      { "say", "Stand unbroken, {pal}! The tireless tide of {spirits} washes away every wound!" },
    },
    grizzled = {
      { "emote", "plants a water-worn totem firmly and nods once. \"Morning, {pal}. Clump up a little when you hurt - makes Chain Heal sing.\"", "WAVE" },
      { "say", "Still breathing, {pal}? Good. Stay near my totems and I will keep the water flowing." },
    },
    humble = {
      { "emote", "cups a gentle ripple of clear spring water between warm palms. \"Hello, {pal}. Please tell me whenever you feel weary - my tides are yours.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will drop Mana Tide for our casters and keep cool heals flowing." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to follow the clear river bend ahead, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "dismisses a luminous ribbon of spring water with tranquil poise. \"{Farewell}, {pal}. Sail calm currents.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I splash, {pal} - my water totems say there is an unusually sparkly brook nearby!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May living tides and soothing rain guard every league ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the damp totem satchel over one shoulder and heads off. \"Stay dry and stay upright, kid.\"" },
    },
    humble = {
      { "say", "May gentle rain bless every step of your road, {pal}. Thank you for walking with me.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Totems planted and Chain Heal rolling, {pal}! Push straight into the current!", "ROAR" },
      { "emote", "plants water-carved totems briskly as bright golden-blue waves arc toward the front line. \"Tides up - charge clean!\"" },
    },
    refined = {
      { "say", "Do try to stand near one another, {pal}; Chain Heal rewards thoughtful choreography." },
      { "emote", "sweeps a serene arc of shimmering spring water across the squad. \"Let tranquil tides outlast their clumsy fury.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, splash-hop-bounce! Chain Heal leaping across the whole squad!", "ROAR" },
      { "emote", "grins brightly as sparkling aqua ribbons jump merrily from ally to ally. \"Nature's Swiftness standing by for big splashes!\"" },
    },
    zealous = {
      { "say", "Let the surging tide of restoration uplift our ranks! None fall before living water!", "ROAR" },
      { "emote", "raises gleaming tidal palms high as radiant healing waves crash over the line. \"Rise renewed and conquer!\"" },
    },
    grizzled = {
      { "say", "Keep swinging and hug the tank for Chain Heal! I have got you!", "ROAR" },
      { "emote", "stands solid in mail and shield, channeling crisp, steady Healing Waves forward. \"I have mended uglier brawls. Drop them!\"" },
    },
    humble = {
      { "say", "Focus on the enemy, {pal} - I will keep cool healing waves flowing over every scrape!" },
      { "emote", "steadies both hands as gentle blue-gold water arcs warmly to the front. \"Hold firm; the tide is with you.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "gathers the gleaming water totems with a delighted grin. \"Every Chain Heal jumped three for three! Awesome trail win, {pal}!\"", "CHEER" },
      { "say", "Mana Tide kept every caster humming and everyone stood tall! Onward, {pal}!" },
    },
    refined = {
      { "say", "Not a fatal scrape, and our composure stayed cool as mountain water. Well done, {pal}.", "CHEER" },
      { "emote", "folds slender hands serenely as luminous droplets fade cleanly. \"Calm tides always carry the day.\"" },
    },
    eccentric = {
      { "say", "Splish-splash, victory! Even my Healing Stream Totem is bubbling a victory jig, {pal}!", "CHEER" },
      { "emote", "claps softly while tiny aqua bubbles pop happily around the shoulders. \"Zero casualties and freshly hydrated!\"" },
    },
    zealous = {
      { "say", "The living tide prevailed and carried our fellowship unbroken to glory!", "CHEER" },
      { "emote", "lifts radiant water-lit hands skyward in fervent praise. \"Blessed be the springs that sustain us!\"" },
    },
    grizzled = {
      { "emote", "tops off the last bruise with a quick Lesser Healing Wave and nods. \"Zero deaths, totems intact. Good hustle, crew.\"" },
      { "say", "Everyone standing, Mana Tide ready, ankh untouched. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "You all fought so smart and stayed right where my Chain Heal could reach you, {pal}!", "CHEER" },
      { "emote", "smiles gently as pale tidal shimmer fades from the palms. \"I am so thankful everyone is whole.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "flicks a crisp splash of icy Frost Shock toward the foe's feet and grins. \"Step closer - let us test how fast you chase through Frost Shock!\"", "ROAR" },
    },
    refined = {
      { "say", "How uncouth to harass a tide-healer. A brisk Frost Shock will cool your temper." },
    },
    eccentric = {
      { "emote", "splashes a tiny cheeky wave off one shield rim. \"Careful now - bother the water-mender and you get chilly boots!\"", "ROAR" },
    },
    zealous = {
      { "say", "Strike at the bearer of living tides if you dare, wretch! Earth and water rebuke you!", "ROAR" },
    },
    grizzled = {
      { "say", "Swing at my mail and shield all day. Gives my crew plenty of time to drop you.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly beside a cloth-wearing ally with mail shield raised. \"Hit my shield instead - please leave them alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Chain Heal, Mana Tide Totem, and clear springs packed for the road!" },
    },
    refined = {
      { "emote", "inclines the head gracefully as cool blue droplets glint at the cuffs. \"Every fine company welcomes Mana Tide and composed Chain Heals.\"" },
    },
    eccentric = {
      { "say", "Hooray, a group! Stand cozy together when you get bonked so my Chain Heal can hop!" },
    },
    zealous = {
      { "say", "I pledge the tireless healing tides and Mana Tide Totem to this fellowship, {pal}!" },
    },
    grizzled = {
      { "emote", "slaps the totem belt and looks the tank squarely in the eye. \"Stay in range of my totems, and I will keep your boots upright.\"" },
    },
    humble = {
      { "say", "Thank you so much for inviting me, {pal}. I will drop Mana Tide whenever our casters run low and mend every scrape." },
    },
  },
  rest = {
    explorer = {
      { "emote", "plants a soothing Mana Spring Totem and sips cool water from a trail canteen. \"Quick healer pause, {pal} - refilling the spring!\"" },
      { "say", "Good spot to pause, drink up, and let Mana Spring refresh the whole team, {pal}!" },
    },
    refined = {
      { "emote", "sits composedly beside a murmuring water totem, sipping calmly. \"A brief lull, {pal}. Even deep wells refill in stillness.\"" },
      { "say", "Do rest a serene moment, {pal}. I shall replenish my mana and ready fresh totems." },
    },
    eccentric = {
      { "emote", "sips spring water while listening happily to the Mana Spring Totem gurgle. \"Drink break! Glug-glug-glug - refilling the ocean!\"" },
      { "say", "Hold a beat, {pal}! Bouncing all those Chain Heals made my mana jug thirsty!" },
    },
    zealous = {
      { "say", "Draw calm breath beside the living spring, {pal}! Soon the tide surges anew!" },
      { "emote", "kneels peacefully beside shimmering water totems, restoring quiet focus. \"Still water gathers deep power.\"" },
    },
    grizzled = {
      { "emote", "drops a Mana Spring Totem and plunks down on a flat stone. \"Healer drinking. Keep your blades tucked till my bar is blue.\"" },
      { "say", "Sit and catch your wind, {pal}. Thirty seconds to drink and sort totems." },
    },
    humble = {
      { "emote", "tops off everyone's small bruises before finally taking a quiet drink beside Mana Spring. \"Please rest comfortably, {pal} - no rush at all.\"" },
      { "say", "Thank you for waiting while I drink, {pal}. I want to be completely ready for everyone." },
    },
  },
  grats = {
    explorer = {
      { "say", "Tidal milestone, {pal}! Making waves across the whole frontier!", "CHEER" },
    },
    refined = {
      { "emote", "lifts a shimmering aquamarine hand in gracious toast. \"Splendidly accomplished, {pal}. Truly refreshing.\"", "CHEER" },
    },
    eccentric = {
      { "say", "SPLASH-HOORAY! My Mana Tide Totem just spouted a tiny rainbow fountain for you, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A surging triumph blessed by living waters across {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a warm, weathered grin beneath a sturdy nod. \"Smooth work, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Oh, wonderful news, {pal}! I am overflowing with joy to celebrate with you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - even Nature's Swiftness could not out-heal that giant slam! Checking my ankh, {pal}!" },
    },
    refined = {
      { "emote", "folds hands calmly beside a quiet water totem. \"A brief ebb tide, {pal}. Pray finish safely till I rise.\"" },
    },
    eccentric = {
      { "say", "Whoops! Dropped Mana Tide right where the boss wanted to stomp! Ankhing soon!" },
    },
    zealous = {
      { "say", "Though this vessel rests, my totems still uplift our ranks! Prevail, {pal}!" },
    },
    grizzled = {
      { "emote", "groans softly from the dirt. \"Healer down. Pop a bandage and finish clean.\"" },
    },
    humble = {
      { "say", "I am so sorry I went down mid-heal, {pal} - please stay safe first." },
    },
  },
})

-- ========================================== HUNTER: 6 new voices (v46) ==
addSpecVoices("HUNTER", "beastmastery", {
  hello = {
    explorer = {
      { "emote", "scratches an alert companion beast behind the ears and beams. \"Well met, {pal}! Two noses on the trail beat one every day!\"", "WAVE" },
      { "say", "Greetings, {pal}! Pet treats packed, bow strung, and eager to scout wild country!" },
    },
    refined = {
      { "emote", "inclines the head with poise as a sleek, impeccably groomed companion sits at heel. \"Good day, {pal}. Breeding and loyalty always show.\"", "WAVE" },
      { "say", "A pleasure, {pal}. My companion has better manners than half the tavern - unless provoked." },
    },
    eccentric = {
      { "emote", "whistles three quirky chirps and grins as a loyal beast perks up eagerly. \"Hi, {pal}! I taught my pet to sneeze on command for intimidation!\"", "WAVE" },
      { "say", "Hello, {pal}! My beast and I spent all morning arguing over which bushes smell most interesting!" },
    },
    zealous = {
      { "emote", "lifts a sturdy bow alongside a snarling companion with fierce pack-ardor. \"Hail, {pal}! Unbroken bond and wild fang march beside our banner!\"", "WAVE" },
      { "say", "Stand fearless, {pal}! Bestial Wrath and loyal fury shatter every foe in our path!" },
    },
    grizzled = {
      { "emote", "tosses a strip of dried meat to a scarred companion beast and grunts. \"Morning, {pal}. Keep your fingers clear of the feeding bowl.\"", "WAVE" },
      { "say", "Still kicking, {pal}? Good. Beast is fed, bow is strung, ready to track." },
    },
    humble = {
      { "emote", "pats a gentle, bright-eyed companion at heel with a warm smile. \"Hello, {pal}. My beast looks fierce, yet we are both here to help you.\"", "WAVE" },
      { "say", "Good to see you, {pal}. Do not worry - my companion stays right at my side until we need them." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading over the next ridge with my scout-beast on point, {pal}! Safe trails!", "WAVE" },
    },
    refined = {
      { "emote", "gives a soft finger-snap to bring the loyal beast smoothly to heel. \"{Farewell}, {pal}. Walk in distinguished company.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off we trot, {pal} - my companion just caught the scent of a very suspicious pinecone!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May loyal fang and unyielding pack-spirit guard every hunt ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "whistles one low note to call the scarred beast close and moves off. \"Watch your trail, kid. Keep your pet fed.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Both my companion and I were so glad to walk beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Bestial Wrath live, {pal}! Watch how fast my partner tears across this clearing!", "ROAR" },
      { "emote", "points eagerly downrange as a crimson glow flares around the charging companion. \"Intimidation locked - follow our lead!\"" },
    },
    refined = {
      { "say", "How dreadfully rude. Companion, kindly introduce these ruffians to Intimidation." },
      { "emote", "draws a polished bow smoothly while the loyal beast surges forward in graceful fury. \"Do try not to tangle with fine pedigree.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Bestial Wrath time! Watch my furry friend turn bright red and unstoppable!", "ROAR" },
      { "emote", "cheering wildly, whistles a shrill attack note while loosing rapid arrows. \"Go get them, buddy - extra jerky after!\"" },
    },
    zealous = {
      { "say", "Unleash Bestial Wrath! Let tooth, arrow, and roaring pack-fury crush their ranks!", "ROAR" },
      { "emote", "raises bow high as blazing crimson ardor surges between hunter and beast. \"None withstand the bond of the wild!\"" },
    },
    grizzled = {
      { "say", "Sic them, stun the caster with Intimidation, and drop them fast!", "ROAR" },
      { "emote", "plants battered boots and backs up the charging beast with tight, steady shots. \"Hold their flank, buddy. We got this.\"" },
    },
    humble = {
      { "say", "My companion can stun or catch anything that slips toward our healers, {pal}!" },
      { "emote", "draws a steady arrow while guiding the loyal beast cleanly onto the target. \"We will both watch out for everyone.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "rewards the panting companion with a trail treat and grins wide. \"Did you see that Bestial Wrath finish, {pal}?! Peak pack work!\"", "CHEER" },
      { "say", "Beast happy, quiver full, and trail wide open! Awesome hunt, {pal}!" },
    },
    refined = {
      { "say", "Effortless coordination, not a single feather ruffled, and my companion barely broke stride. Well done, {pal}.", "CHEER" },
      { "emote", "brushes dust from the bow limb while giving the beast an approving pat. \"True partnership always looks effortless.\"" },
    },
    eccentric = {
      { "say", "Good beast! Did you see Intimidation make that ogre's knees knock together, {pal}?!", "CHEER" },
      { "emote", "hands out two celebratory snacks while laughing happily. \"Best fur-and-fletching duo in the kingdom!\"" },
    },
    zealous = {
      { "say", "Hunter and beast stood unstoppable, and our prey lies vanquished! Victory for the pack!", "CHEER" },
      { "emote", "lifts the bow skyward beside a proud, howling companion. \"Glory to the unbroken bond!\"" },
    },
    grizzled = {
      { "emote", "channels a quick Mend Pet over the scarred companion and scans the clearing. \"Beast upright, crew upright. Good shift.\"" },
      { "say", "Clean stun, solid shots, happy beast. Fine work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you everyone for letting my companion help out up front - great work, {pal}!", "CHEER" },
      { "emote", "gives the beast a gentle hug around the neck with a warm smile. \"I am so glad we all came through safe.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "points eagerly at a growling companion glowing red with energy. \"Careful now - my best friend runs faster than you do!\"", "ROAR" },
    },
    refined = {
      { "say", "One snap of my fingers and my companion will test how tough your boots truly are." },
    },
    eccentric = {
      { "emote", "waggles a spare jerky strip playfully toward the foe. \"Ooh, bark back if you dare - my beast thinks noisy villains are chew toys!\"", "ROAR" },
    },
    zealous = {
      { "say", "Stand before the roaring fury of Bestial Wrath, coward, and break!", "ROAR" },
    },
    grizzled = {
      { "say", "Take one more step and my beast gets an early supper.", "ROAR" },
    },
    humble = {
      { "emote", "signals the sturdy companion forward between a hurt ally and the foe. \"Face us instead - please leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count both of us in, {pal}! Pack bond strong, Intimidation ready, and eager to track!" },
    },
    refined = {
      { "emote", "offers a poised nod while the sleek companion sits attentively beside the boots. \"Two disciplined hunters for the price of one invitation.\"" },
    },
    eccentric = {
      { "say", "Hooray, a pack! Do not mind if my companion sniffs your boots - that means you passed inspection!" },
    },
    zealous = {
      { "say", "I pledge my bow, my beast, and our fierce Bestial Wrath to this fellowship, {pal}!" },
    },
    grizzled = {
      { "emote", "checks the quiver and snaps a finger to heel the scarred beast. \"Growl stays off unless you ask, traps ready. Let us roll.\"" },
    },
    humble = {
      { "say", "Thank you for welcoming both me and my beast, {pal}. I made sure Growl is off so we never bother the tank." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a mossy log, tossing snacks to the companion while drinking cool water. \"Quick pack breather, {pal} - happy pet, happy hunt!\"" },
      { "say", "Good spot to pause, Mend Pet, and let everyone refill their flasks, {pal}!" },
    },
    refined = {
      { "emote", "offers choice cuts neatly to the loyal companion before taking a calm sip. \"A brief recess, {pal}. A well-kept beast deserves proper dining.\"" },
      { "say", "Do rest a poised moment, {pal}. I shall attend to my companion while the casters drink." },
    },
    eccentric = {
      { "emote", "scratches the companion's belly while sharing dried meat strips and humming. \"Snack break! One bite for you, one bite for me!\"" },
      { "say", "Pause a tick, {pal}! My beast just gave me the sad-eyes for lunch and a quick Mend Pet!" },
    },
    zealous = {
      { "say", "Restore the pack's vigor, {pal}! Soon hunter and beast surge forward anew!" },
      { "emote", "kneels beside the watchful companion, mending minor scrapes in resolute calm. \"The bond strengthens in stillness.\"" },
    },
    grizzled = {
      { "emote", "tosses raw meat to the scarred beast and uncorks a canteen. \"Sit down, eat up. Feeding the hound and checking arrows.\"" },
      { "say", "Two minutes to Mend Pet, drink water, and tighten bowstrings, {pal}." },
    },
    humble = {
      { "emote", "mends the companion's paws gently and keeps watch over the trail while others drink. \"Please take your time resting, {pal}.\"" },
      { "say", "No rush at all, {pal}. My companion and I are happy to guard the camp while everyone drinks." },
    },
  },
  grats = {
    explorer = {
      { "say", "Top-of-the-pack milestone, {pal}! Even my beast is doing happy circles for you!", "CHEER" },
    },
    refined = {
      { "emote", "offers an admiring bow as the companion barks once in crisp salute. \"Splendidly won, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "AWOO-HOORAY! My beast just jumped three feet in the air for your awesome news, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A fierce triumph that echoes across every hunting ground in {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod while patting the beast's flank with a rare grin. \"Good hunt, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! Both my companion and I are cheering so warmly for you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Feign Death did not fool that clever brute! Hiking back to my buddy, {pal}!" },
    },
    refined = {
      { "emote", "exhales dryly beside a dropped bow. \"A rather unconvincing Feign Death that time. Back shortly.\"" },
    },
    eccentric = {
      { "say", "Whoops! Accidentally sneezed right in the middle of Feign Death! Somebody check on my pet!" },
    },
    zealous = {
      { "say", "My loyal beast still fights beside you! Finish the hunt for our pack, {pal}!" },
    },
    grizzled = {
      { "emote", "groans softly from the dust. \"Feign resisted. Finish them, then help me up.\"" },
    },
    humble = {
      { "say", "I am so sorry I went down out here, {pal} - please look after yourselves and my buddy first." },
    },
  },
})

addSpecVoices("HUNTER", "marksmanship", {
  hello = {
    explorer = {
      { "emote", "checks the wind with a raised fletched arrow and beams. \"Well met, {pal}! Clear sightlines out here - perfect for Aimed Shot!\"", "WAVE" },
      { "say", "Greetings, {pal}! Fresh fletching, Trueshot Aura humming, and eyes on the horizon!" },
    },
    refined = {
      { "emote", "draws a polished bowstring half an inch to test its tension with aristocratic calm. \"Good day, {pal}. Distance is the truest refinement.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Why brawl in the mud when one impeccable Aimed Shot settles everything?" },
    },
    eccentric = {
      { "emote", "peers excitedly through a hand-made brass sight clipped onto a bow limb. \"Hi, {pal}! Guess how far an arrow whistles in a crosswind!\"", "WAVE" },
      { "say", "Hello, {pal}! I painted tiny target rings on my fletching so the arrows know where to land!" },
    },
    zealous = {
      { "emote", "raises a gleaming longbow overhead in fierce, hawk-eyed salute. \"Hail, {pal}! True aim and righteous shafts strike down every tyrant afar!\"", "WAVE" },
      { "say", "Stand resolute, {pal}! Not one foe escapes the unerring flight of our Trueshot!" },
    },
    grizzled = {
      { "emote", "runs a calloused thumb over crisp hawk-feather fletching and nods once. \"Morning, {pal}. Stay out of my firing lane.\"", "WAVE" },
      { "say", "Still kicking, {pal}? Good. Quiver is full, wind is steady, pick a target." },
    },
    humble = {
      { "emote", "lowers a well-tended longbow gently with a warm, modest nod. \"Hello, {pal}. I will gladly share Trueshot Aura and cover you from afar.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep my Multi-Shots tidy so I never wake sleeping trouble." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading up to scout the high overlooks, {pal}! Clear skies and true wind!", "WAVE" },
    },
    refined = {
      { "emote", "slings an immaculate longbow smoothly across the shoulder. \"{Farewell}, {pal}. Keep your sights elevated.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I hike, {pal} - I want to test if my arrows curve left near windy cliffs!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unerring arrows and Trueshot clarity guide every league ahead!", "WAVE" },
    },
    grizzled = {
      { "emote", "checks the quiver strap and trudges toward the ridgeline. \"Keep your head low in open country, kid.\"" },
    },
    humble = {
      { "say", "Safe journey, {pal}. Thank you for letting me watch the horizon beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Hunter's Mark set and Aimed Shot drawing full, {pal}! Testing max range right now!", "ROAR" },
      { "emote", "plants trail boots wide, breathing steady as a fletched shaft locks dead-center. \"Wind is zero - loosing live!\"" },
    },
    refined = {
      { "say", "How dreadfully noisy at forty paces. One poised Aimed Shot shall conclude their speech." },
      { "emote", "draws a gleaming shaft to the cheekbone with effortless stillness. \"Allow me to thread the needle gracefully.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Scatter Shot, Aimed Shot, Multi-Shot! Watch three arrows fly like startled sparrows!", "ROAR" },
      { "emote", "squints cheerfully down the bowstring while humming a wind-table calculation. \"Carry the breeze, loose the crit!\"" },
    },
    zealous = {
      { "say", "Draw true and loose the storm! Let Trueshot and iron shafts pierce their pride!", "ROAR" },
      { "emote", "pulls the heavy longbow to full draw with blazing hawk-eyed conviction. \"No shield halts the arrow of justice!\"" },
    },
    grizzled = {
      { "say", "Marked the target - hold steady while Aimed Shot lands!", "ROAR" },
      { "emote", "exhales half a breath and looses a heavy, lethal shaft right between the plates. \"One draw, one drop.\"" },
    },
    humble = {
      { "say", "I will keep Trueshot Aura close to our fighters and Scatter Shot any strays off the healers, {pal}!" },
      { "emote", "steadies the bowstring calmly behind the line with earnest focus. \"Covering your flanks from here.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "checks the wind-vane on the quiver with a thrilled grin. \"Dead-center Aimed Shot from forty yards! Logging that distance, {pal}!\"", "CHEER" },
      { "say", "Clean Multi-Shot sweep and zero stray pulls! Trail is wide open, {pal}!" },
    },
    refined = {
      { "say", "Bullseye on the first release, and scarcely a breeze disturbed my cloak. Admirably done, {pal}.", "CHEER" },
      { "emote", "lowers the polished longbow with dry satisfaction. \"Marksmanship is simply manners at long range.\"" },
    },
    eccentric = {
      { "say", "PING! Did you see my Aimed Shot split my own previous arrow fletching, {pal}?!", "CHEER" },
      { "emote", "bounces happily while tapping the quiver rim. \"Best long-range pin-cushion session all week!\"" },
    },
    zealous = {
      { "say", "True aim and relentless shafts have swept the field clean! Glory to the horizon!", "CHEER" },
      { "emote", "lifts the gleaming longbow skyward in crisp, ringing triumph. \"None outrun the arrow of Trueshot!\"" },
    },
    grizzled = {
      { "emote", "counts the remaining shafts in the quiver and scans the ridgeline. \"Target down, zero wasted arrows. Good shift.\"" },
      { "say", "Crisp mark, heavy crit, quiet field. Solid work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank you everyone for giving me clear lines of sight - you all fought wonderfully, {pal}!", "CHEER" },
      { "emote", "relaxes the bowstring with a warm, relieved smile. \"I am so glad Trueshot Aura helped everyone hit harder.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "levels a bright crimson Hunter's Mark arrow straight at the enemy's brow. \"Smile! You are right inside my favorite shooting range!\"", "ROAR" },
    },
    refined = {
      { "say", "Do try running straight at a marksman; it saves me the trouble of adjusting for wind." },
    },
    eccentric = {
      { "emote", "wiggles a bright red-fletched shaft cheerfully. \"Ooh, stand still right there - I want to see if Scatter Shot makes your helmet spin!\"", "ROAR" },
    },
    zealous = {
      { "say", "Advance into my sights, villain, and meet the unerring arrow of reckoning!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep charging. Concussive Shot will turn that sprint into a crawl.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly aside with a nocked arrow ready to peel trouble off a friend. \"Look over here instead - leave our healers alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Trueshot Aura up, fresh arrows fletched, and ready to scout from high ground!" },
    },
    refined = {
      { "emote", "inclines the head with crisp grace beside a gleaming longbow. \"Every refined squad welcomes Trueshot Aura and pinpoint long-range fire.\"" },
    },
    eccentric = {
      { "say", "Hooray, a squad! Stand close for Trueshot Aura - free extra punch for every sword and arrow!" },
    },
    zealous = {
      { "say", "I pledge my Trueshot Aura, steady draw, and unerring shafts to this company, {pal}!" },
    },
    grizzled = {
      { "emote", "checks the quiver count and nods at the tank. \"Got Trueshot Aura, pulls, Scatter Shot peels, and traps. Lead on.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will share Trueshot Aura and pull carefully whenever you ask." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a ridge boulder, checking arrow fletching while sipping cool water. \"Quick breather, {pal} - refilling mana and waxing the string!\"" },
      { "say", "Good spot to pause, drink up, and straighten any bent feathers, {pal}!" },
    },
    refined = {
      { "emote", "inspects an immaculate shaft with poised care before taking a calm sip. \"A brief quiet, {pal}. Steady aim requires calm breath.\"" },
      { "say", "Do take a measured pause, {pal}. Loosing Aimed Shots on empty mana is terribly untidy." },
    },
    eccentric = {
      { "emote", "sorts arrows by feather brightness while munching salted nuts. \"Drink break! Look, the lucky yellow-fletched ones always crit more!\"" },
      { "say", "Hold a tick, {pal}! All those Aimed and Multi-Shots drank my mana bar dry!" },
    },
    zealous = {
      { "say", "Steady your breath and check your quiver, {pal}! Soon we loose the storm anew!" },
      { "emote", "kneels upright with the longbow laid cleanly across both knees. \"Still hands forge unerring shots.\"" },
    },
    grizzled = {
      { "emote", "rubs bowstring wax down a weathered cord and uncorks a canteen. \"Sit and drink, folks. Restocking quiver and mana.\"" },
      { "say", "Two minutes to drink up and check ammo counts, {pal}." },
    },
    humble = {
      { "emote", "quietly checks the sightlines down the corridor while sipping water. \"Please rest as long as you need, {pal} - I will watch the far ridge.\"" },
      { "say", "No rush at all, {pal}. Take your time resting while I keep watch." },
    },
  },
  grats = {
    explorer = {
      { "say", "Dead-center bullseye of a milestone, {pal}! Cleanest shot on the map!", "CHEER" },
    },
    refined = {
      { "emote", "salutes cleanly with a gleaming arrow held upright. \"Pinpoint perfection, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "TWANG-HOORAY! That win hit the bullseye from a hundred yards out, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "An unerring triumph that rings true across all of {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a crisp nod and a rare approving smirk. \"Dead on target, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am so happy to celebrate your bullseye moment with you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - drifted right inside my own deadzone on that pull! Hiking back soon, {pal}!" },
    },
    refined = {
      { "emote", "sighs quietly beside a dropped longbow. \"Caught far too close for civilized archery. Back momentarily.\"" },
    },
    eccentric = {
      { "say", "Whoops! Aimed Shot critted so huge the monster sprinted straight through my trap!" },
    },
    zealous = {
      { "say", "My last arrow flew straight and true! Claim the horizon for me, {pal}!" },
    },
    grizzled = {
      { "emote", "spits dust from the stone. \"Aimed Shot pulled aggro off the opener. Finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry my big shot pulled them off the line, {pal} - please stay safe first." },
    },
  },
})

addSpecVoices("HUNTER", "survival", {
  hello = {
    explorer = {
      { "emote", "checks a coiled brass snare wire and a sturdy hunting spear with bright enthusiasm. \"Well met, {pal}! Traps oiled and trail-craft sharp!\"", "WAVE" },
      { "say", "Greetings, {pal}! Freezing Traps, campcraft, and grit packed for any wild pass ahead!" },
    },
    refined = {
      { "emote", "adjusts a spotless leather bandolier of precision snares with cool poise. \"Good day, {pal}. True frontier craft is elegance under pressure.\"", "WAVE" },
      { "say", "A pleasure, {pal}. An expertly placed Freezing Trap spares everyone from uncouth brawling." },
    },
    eccentric = {
      { "emote", "balances a clicking brass trap spring on one thumb and grins wide. \"Hi, {pal}! Guess how fast an Explosive Trap pops pinecones!\"", "WAVE" },
      { "say", "Hello, {pal}! I rigged a Wyvern Sting dart that whistles a tiny lullaby mid-flight!" },
    },
    zealous = {
      { "emote", "plants a steel-shod hunting spear upright with fierce frontier resolve. \"Hail, {pal}! By iron snare and fearless grit we endure every storm!\"", "WAVE" },
      { "say", "March unyielding, {pal}! No frost, beast, or ambush breaks a true survivor!" },
    },
    grizzled = {
      { "emote", "tests a scarred snare wire with calloused knuckles and nods once. \"Morning, {pal}. Watch where you step - I trap tight.\"", "WAVE" },
      { "say", "Still breathing, {pal}? Good. Freezing Trap is ready, spear is honed, let us move." },
    },
    humble = {
      { "emote", "coils a snare line neatly at the hip and offers a warm, steady wave. \"Hello, {pal}. I will lay careful traps to keep extra trouble off our party.\"", "WAVE" },
      { "say", "Good to see you, {pal}. Just tell me which foe you want frozen in ice and I will set the snare." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to map the rough mountain trails ahead, {pal}! Watch for my cairns!", "WAVE" },
    },
    refined = {
      { "emote", "tucks brass snare tools cleanly into a leather satchel with composed grace. \"{Farewell}, {pal}. Mind your footing.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I trek, {pal} - I want to see if my new frosty trap clicks faster in high wind!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May iron grit and razor instinct carry you past every peril!", "WAVE" },
    },
    grizzled = {
      { "emote", "slings the notched frontier spear across the back and moves off. \"Keep dry tinder and sharp wire, kid.\"" },
    },
    humble = {
      { "say", "Safe journey through every rough mile, {pal}. Thank you for walking beside me today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Freezing Trap armed and Wing Clip ready, {pal}! Lure them right onto my mark!", "ROAR" },
      { "emote", "drops a gleaming frost snare swiftly underfoot and grips the spear ready. \"Field-testing this choke point live!\"" },
    },
    refined = {
      { "say", "Do step right onto that inconspicuous plate, ruffians; my Freezing Trap awaits." },
      { "emote", "poises a gleaming spear with calm frontier mastery as snares click armed. \"Wing Clip and Counterattack - delightfully neat.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, watch your toes! Explosive Trap on the left, Wyvern Sting on the right!", "ROAR" },
      { "emote", "grins brightly while tossing a whistling brass snare into the clearing. \"Click-SNAP! Somebody is about to become a popsicle!\"" },
    },
    zealous = {
      { "say", "Spring the snares and strike with iron grit! No foe outlasts the frontier's fury!", "ROAR" },
      { "emote", "lunges forward with blazing eyes, spear flashing into a fierce Raptor Strike. \"Endure, snare, and conquer!\"" },
    },
    grizzled = {
      { "say", "Trap is down! Drag the spare one onto the frost plate and burn the rest!", "ROAR" },
      { "emote", "sets weathered boots firmly with spear and wire ready for close brawling. \"Wing Clip, step back, drop them clean.\"" },
    },
    humble = {
      { "say", "I set a Freezing Trap right beside our healers in case anything rushes past, {pal}!" },
      { "emote", "braces the sturdy spear quietly beside the snare line. \"I will help lock down the extras so you can focus.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "scoops up a sprung trap spring with a delighted grin. \"Snapped shut right on schedule, {pal}! Textbook frontier control!\"", "CHEER" },
      { "say", "Freezing Trap held solid and Raptor Strike closed the deal! Great run, {pal}!" },
    },
    refined = {
      { "say", "Outsmarted, outlasted, and cleanly wrapped up without breaking a sweat. Well done, {pal}.", "CHEER" },
      { "emote", "brushes frost dust off a brass snare clasp with dry composure. \"Preparation always outclasses brute noise.\"" },
    },
    eccentric = {
      { "say", "SNAP-FREEZE! Did you see that brute freeze mid-sneeze on my trap, {pal}?!", "CHEER" },
      { "emote", "re-winds a ticking trap spring happily while grinning ear to ear. \"Best frontier gadget show all week!\"" },
    },
    zealous = {
      { "say", "Our snares held iron-fast, and sheer grit has conquered the wilds! Victory!", "CHEER" },
      { "emote", "lifts the gleaming hunting spear skyward in fierce frontier pride. \"Survivors never yield!\"" },
    },
    grizzled = {
      { "emote", "coils the sprung snare wire back onto the belt and checks the crew. \"Traps held, line held, zero panic. Good shift.\"" },
      { "say", "Clean freeze, sharp Raptor Strike, quiet pass. Solid work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad my Freezing Trap kept that stray off everyone - great fight, {pal}!", "CHEER" },
      { "emote", "tucks the snare kit away with a warm, relieved smile. \"You all made surviving that look easy.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "points down at a half-hidden frost snare with a cheeky grin. \"Go on, take two steps closer - I promise the floor is super interesting!\"", "ROAR" },
    },
    refined = {
      { "say", "Swing at me if you wish; my Deterrence and Counterattack are terribly persuasive." },
    },
    eccentric = {
      { "emote", "dangles a bright brass trap-pin playfully in front of the foe. \"Ooh, chase me! I totally did not leave a sneaky surprise on the ground!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step into my snares, fool, and test your soft pride against true frontier steel!", "ROAR" },
    },
    grizzled = {
      { "say", "Come try close range. One Wing Clip and a Counterattack will ruin your week.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly beside a wounded friend with Deterrence raised steady. \"Swing at my spear instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! Freezing Traps, Wyvern Sting, and rugged trailcraft ready for anything!" },
    },
    refined = {
      { "emote", "inclines the head calmly while securing a leather trap bandolier. \"Every wise expedition relies on crisp snares and unshakable grit.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Watch your heels around my traps - only the unfriendly ones trigger them, mostly!" },
    },
    zealous = {
      { "say", "I pledge my iron snares, Raptor Strike, and unyielding frontier grit to this company, {pal}!" },
    },
    grizzled = {
      { "emote", "checks trap springs and flint with a steady nod. \"Got ice traps, sleeps, Wing Clips, and spare bandages. Move out.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will gladly freeze or sleep any troublesome adds you mark." },
    },
  },
  rest = {
    explorer = {
      { "emote", "crouches by a pack, oiling a brass trap hinge while sipping cool water. \"Quick frontier breather, {pal} - keeping the springs snappy!\"" },
      { "say", "Good spot to rest our boots, eat rations, and check our snare wires, {pal}!" },
    },
    refined = {
      { "emote", "wipes frost from a brass snare clasp with serene precision before sipping water. \"A brief recess, {pal}. Fine traps demand meticulous upkeep.\"" },
      { "say", "Do pause a civilized moment, {pal}. I shall inspect my gear while everyone drinks." },
    },
    eccentric = {
      { "emote", "tinkers happily with a tiny trap spring while chewing dried apples. \"Break time! Hmm, if I add one extra coil, it clicks twice as cheerful!\"" },
      { "say", "Hold a beat, {pal}! Gotta oil these freezing hinges and refill my canteen!" },
    },
    zealous = {
      { "say", "Catch your breath and check your steel, {pal}! Soon we outlast the next storm!" },
      { "emote", "kneels upright beside neatly arranged snares, gaze steady on the path ahead. \"Prepared grit endures every wild.\"" },
    },
    grizzled = {
      { "emote", "tightens a snare spring with scarred thumbs and hands over dried meat. \"Sit, eat, drink. Resetting my traps.\"" },
      { "say", "Two minutes to bandage scrapes and let the healers refill, {pal}." },
    },
    humble = {
      { "emote", "sets a quiet watch snare at the edge of camp so everyone can drink in peace. \"Please rest comfortably, {pal} - I will watch the perimeter.\"" },
      { "say", "No rush at all, {pal}. Take all the time you need while I keep watch." },
    },
  },
  grats = {
    explorer = {
      { "say", "Rugged milestone, {pal}! Outlasted every hurdle on the whole frontier!", "CHEER" },
    },
    refined = {
      { "emote", "salutes cleanly with a steel-shod frontier spear. \"Masterfully weathered and won, {pal}. Bravo.\"", "CHEER" },
    },
    eccentric = {
      { "say", "CLICK-SNAP-HOORAY! Every snare in my satchel just popped open in applause for you, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A relentless triumph forged in frontier grit across all of {land}, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a firm nod and a rare weathered grin. \"Tough road, solid win, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am so genuinely proud and happy to celebrate with you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Freezing Trap resisted right at my boots! Dusting off and hiking back, {pal}!" },
    },
    refined = {
      { "emote", "sighs dryly beside an unsprung brass trap. \"A most uncooperative quarry. I shall return with a sturdier spring.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Deterrence does NOT parry falling boulders! Patch me up soon!" },
    },
    zealous = {
      { "say", "True grit rises from every fall! Spring the final blow for me, {pal}!" },
    },
    grizzled = {
      { "emote", "grunts from the gravel beside a snapped snare wire. \"Trap resisted. Finish them clean.\"" },
    },
    humble = {
      { "say", "I am so sorry my trap resisted out front, {pal} - please stay safe and finish first." },
    },
  },
})
