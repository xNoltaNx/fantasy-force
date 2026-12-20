-- FantasyForce RP lines, spec flair: everyday world lines tuned to a character's active talent specialization
-- (and secondary spec for hybrid builds), mixed into shared situations by RpVoices.lua (withSpec). Plain Lua 5.1
-- data with no game API calls.
--
-- SL.SPEC_LINES[CLASS][spec][situation][voice] = { { "say" or "emote", text, anim }, ... }
--   CLASS      UnitClass file token ("MAGE", "PRIEST", "WARLOCK", ...).
--   spec       lowercase canonical spec key ("arcane", "fire", "frost", "discipline", "holy", "shadow",
--              "affliction", "demonology", "destruction", ...).
--   situation  shared situation key (hello, bye, fight, victory, taunt, group, rest, grats, death).
--   voice      one of RpVoices.VOICES (honorable, boisterous, mystic, cunning, grim, jovial, spiritual).
--
-- Parallel spec modules (RpSpecLinesMelee.lua, RpSpecLinesWild.lua) attach additional classes onto
-- ns.RpSpecLines.SPEC_LINES.

local _, ns = ...
local SL = (type(ns) == "table" and ns.RpSpecLines) or {}
SL.SPEC_LINES = SL.SPEC_LINES or {}
if type(ns) == "table" then ns.RpSpecLines = SL end

-- ------------------------------------------------------------------- MAGE --
SL.SPEC_LINES.MAGE = {
  arcane = {
    hello = {
      honorable = {
        { "emote", "traces a crisp violet rune in the air and inclines the head. \"Well met, {pal}. May clarity guide our steps.\"", "WAVE" },
        { "say", "Greetings, {pal}. The ley lines hum steadily where honest company gathers." },
      },
      boisterous = {
        { "emote", "snaps both fingers and lets a halo of violet sparks orbit the shoulders. \"Make way for pure brilliance, {pal}!\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! I just finished bending a ley line into a bowtie!" },
      },
      mystic = {
        { "emote", "pauses as pale amethyst sigils drift around the fingertips. \"The mana weave rippled before you arrived.\"" },
        { "say", "Well met, {pal}. Every ley line in {land} bent slightly to bring us to this hour." },
      },
      cunning = {
        { "emote", "spins a shimmering geometric rune above one knuckle and smiles. \"Hello, {pal}. I already solved two of our problems before breakfast.\"", "WAVE" },
        { "say", "Greetings, {pal}. Pure mana answers math, not muscle, and I brought plenty of both." },
      },
      grim = {
        { "emote", "stills a crackling violet ward at the wrist and gives a curt nod. \"Greetings. Keep clear of the fallout.\"" },
        { "say", "Well met. The ley lines run sharp today, so watch where you step." },
      },
      jovial = {
        { "emote", "juggles three bright violet motes of mana and beams at the room. \"Hello there, {pal}! Care for a little sparkle?\"", "WAVE" },
        { "say", "Good to see you, {pal}! My spellbook is freshly inked and the runes are behaving themselves today!" },
      },
      spiritual = {
        { "emote", "cups a quiet blossom of amethyst light between both palms. \"Peace to you, {pal}. May {spirits} bless the weave between us.\"", "WAVE" },
        { "say", "Greetings, {pal}. Even the hidden geometry of mana sings gratitude when friends meet." },
      },
    },
    bye = {
      honorable = {
        { "emote", "folds a glowing sigil shut with a respectful nod. \"{Farewell}, {pal}. May your mind stay sharp on the road.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Off I blink, {pal}! Try not to untangle the cosmos without me!", "WAVE" },
      },
      mystic = {
        { "emote", "steps backward as faint violet echoes linger in the air. \"Time folds us apart, {pal}, and will fold us back.\"" },
      },
      cunning = {
        { "say", "Until next time, {pal}. Keep your thoughts neat - mine are already two steps ahead.", "WAVE" },
      },
      grim = {
        { "emote", "dismisses a ring of humming runes and turns away. \"{Farewell}. Watch the currents.\"" },
      },
      jovial = {
        { "emote", "leaves a tiny twinkling star of violet light bobbing behind as a parting wave. \"See you soon, {pal}!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} keep your path clear and your mind at peace.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold the line, {pal}! Pure arcane discipline will shatter their ranks!", "ROAR" },
        { "emote", "draws a taut circle of violet runes and levels an open palm. \"Step forward and be unmade.\"" },
      },
      boisterous = {
        { "say", "{Warcry} Watch this - ten thousand bolts of pure genius coming right at them!", "ROAR" },
        { "emote", "cackles as amethyst rings spin faster and faster around both forearms. \"Too much mana? Never heard of it!\"" },
      },
      mystic = {
        { "emote", "speaks three clipped syllables in {tongue} as the air warps into crystalline ripples. \"Their pattern ends here.\"" },
        { "say", "The ley lines converge on this ground. Let the weave decide who endures." },
      },
      cunning = {
        { "say", "I already counted their heartbeats and timed the surge. Let us ruin their afternoon." },
        { "emote", "angles a razor-thin shard of violet mana like a jeweler's loupe. \"Right through the weak seam.\"" },
      },
      grim = {
        { "emote", "clenches a fist until raw violet arcs snap across the knuckles. \"End them fast.\"" },
        { "say", "Clear a lane. Raw mana leaves nothing to bury.", "ROAR" },
      },
      jovial = {
        { "say", "Heads up, {pal}! Time to turn this scuffle into a dazzling light show!", "ROAR" },
        { "emote", "grins as bright amethyst bolts gather around the staff like eager fireflies. \"Here comes the fun part!\"" },
      },
      spiritual = {
        { "emote", "draws breath and calls up a serene corona of violet resonance. \"By {spirits}, let clear power turn back this storm.\"" },
        { "say", "Strike with steady minds, {pal}! May {spirits} guide every bolt true." },
      },
    },
    victory = {
      honorable = {
        { "emote", "lowers the staff as the violet rings dissolve into calm air. \"Cleanly solved, {pal}. Well fought.\"", "CHEER" },
        { "say", "Precision and poise carry the day. My respect to every one of you." },
      },
      boisterous = {
        { "say", "Did you SEE that burst?! Pure arcane perfection, not a hair out of place!", "CHEER" },
        { "emote", "flourishes a shimmering rune overhead like a victory banner. \"Brains beat brawn every single time!\"" },
      },
      mystic = {
        { "emote", "watches the last motes of mana settle like stardust. \"The equation closed exactly as foreseen.\"" },
        { "say", "The weave grows quiet once more. We passed the test set before us." },
      },
      cunning = {
        { "say", "Textbook execution, {pal}, and I still have mana left over for my next trick." },
        { "emote", "dusts stray violet sparks off one sleeve with a dry smirk. \"Not even a rounding error.\"" },
      },
      grim = {
        { "emote", "lets the crackling mana fade from the palms and checks the perimeter. \"Done. Next.\"" },
        { "say", "They broke before my focus did. Move on." },
      },
      jovial = {
        { "emote", "tosses a handful of harmless violet sparkles into the air and laughs. \"Hurrah, {pal}! That went like clockwork!\"", "CHEER" },
        { "say", "We did it, {pal}! Nothing beats a clean win and a full spellbook!" },
      },
      spiritual = {
        { "say", "Gratitude to {spirits} for steady hands and clear minds. The storm has passed.", "CHEER" },
        { "emote", "presses both palms together as the last amethyst sheen fades. \"Peace returns to this place.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Test your strength against pure spellcraft, if you have the nerve!", "ROAR" },
      },
      boisterous = {
        { "emote", "spins a glowing violet ring on one fingertip and grins wide. \"Come try to catch a blink, slowpoke!\"", "ROAR" },
      },
      mystic = {
        { "say", "I have already read the end of your stance. Step closer and see it yourself." },
      },
      cunning = {
        { "emote", "taps the temple twice with a faintly glowing finger. \"All that armor and not a single thought behind it.\"" },
      },
      grim = {
        { "say", "Take one more step and I will fold you into raw mana." },
      },
      jovial = {
        { "emote", "wiggles sparking violet fingers playfully. \"Careful now - I turn loud bullies into confused sheep!\"" },
      },
      spiritual = {
        { "say", "Your noise disturbs the weave. Stand down before {spirits} witness your folly." },
      },
    },
    group = {
      honorable = {
        { "say", "My intellect and every ley line I can command stand with this company, {pal}." },
      },
      boisterous = {
        { "emote", "snaps a crisp violet salute to the whole party. \"Your resident arcane prodigy has arrived! Let us roll!\"" },
      },
      mystic = {
        { "say", "Our threads align well, {pal}. Together our focus will bend harder fates than one mind alone." },
      },
      cunning = {
        { "emote", "scans the party and nods approvingly. \"Good lineup. You keep them busy, and I will delete them on schedule.\"" },
      },
      grim = {
        { "say", "Point me at the target that needs to disappear first. My mana is ready." },
      },
      jovial = {
        { "emote", "beaming, conjures a tiny orbiting rune over one shoulder. \"Count me in, {pal}! Smart company makes the best road!\"" },
      },
      spiritual = {
        { "say", "May {spirits} knit our minds in harmony, {pal}. I am honored to weave beside you." },
      },
    },
    rest = {
      honorable = {
        { "emote", "lowers the staff and lets a soft violet mist settle over the ground. \"Take a quiet breath, {pal}. Even the sharpest mind needs stillness.\"" },
        { "say", "Let us pause a moment to refill our mana and clear our thoughts. No haste." },
      },
      boisterous = {
        { "say", "Hold the parade, {pal}! Genius burns through mana fast - time for a drink and a stretch!" },
        { "emote", "flops comfortably onto a pack as tiny violet stars wink out. \"Five minutes to recharge the brilliance!\"" },
      },
      mystic = {
        { "emote", "sits cross-legged, letting quiet ley currents drift through open palms. \"Rest a moment. The weave refills those who listen.\"" },
        { "say", "A pause between spells is where clarity lives, {pal}. Drink and take your ease." },
      },
      cunning = {
        { "say", "Smart casters never walk into the next pull dry. Grab a drink while I top off the mana pool." },
        { "emote", "leans back, flipping through crisp rune-notes with one hand and a flask in the other. \"Take five, {pal}.\"" },
      },
      grim = {
        { "emote", "uncorks a flask as the violet glow dies from the eyes. \"Mana break. Sit.\"" },
        { "say", "Refill your flasks and catch your breath. Empty minds get people killed." },
      },
      jovial = {
        { "emote", "sets down the staff and conjures a cozy cushion of shimmering air. \"Break time, {pal}! Sip slow and enjoy the view!\"" },
        { "say", "Time for a breather, {pal}! Even the ley lines appreciate a nice cup of something cold!" },
      },
      spiritual = {
        { "say", "Rest easy, {pal}. Let {spirits} restore your mind and refill every quiet vessel." },
        { "emote", "folds both hands over a warm cup, breathing slowly. \"Peace for a moment, friends. We resume when all are whole.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "traces a crisp star of violet light in salute. \"Well earned, {pal}. True mastery shines.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Brilliant work, {pal}! That deserves a standing ovation in seven dimensions!", "CHEER" },
      },
      mystic = {
        { "say", "A rare alignment of effort and fortune, {pal}. The weave honors your triumph." },
      },
      cunning = {
        { "emote", "raises a sparkling fingertip in a sleek toast. \"Nicely played, {pal}. Worth every ounce of effort.\"" },
      },
      grim = {
        { "say", "Solid result. You earned it." },
      },
      jovial = {
        { "emote", "pops a cheerful burst of harmless violet confetti in the air. \"Congratulations, {pal}! What a win!\"", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for your blessing, {pal}! May this triumph bring you lasting joy.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My focus broke before my will did. Hold the line, {pal} - I will return." },
      },
      boisterous = {
        { "emote", "mutters from the dirt as one last violet spark pops weakly. \"All right, fine, maybe I overcharged that one!\"" },
      },
      mystic = {
        { "say", "The thread snaps for a breath, yet the pattern endures beyond the veil." },
      },
      cunning = {
        { "emote", "sighs flatly from the floor. \"Note to self: blink one second earlier next time.\"" },
      },
      grim = {
        { "say", "Overloaded. Pick up the pieces and finish them." },
      },
      jovial = {
        { "say", "Oof! Well, that was one way to clear my mana bar, {pal}!" },
      },
      spiritual = {
        { "emote", "lets the last pale rune drift upward like incense. \"Into the care of {spirits} until I rise again.\"" },
      },
    },
  },

  fire = {
    hello = {
      honorable = {
        { "emote", "kindles a warm, steady flame above an open palm and nods respectfully. \"Well met, {pal}. May your hearth never grow cold.\"", "WAVE" },
        { "say", "Greetings, {pal}. Honest fire warms friends long before it ever meets a foe." },
      },
      boisterous = {
        { "emote", "snaps both hands together and sends a lively ring of golden sparks swirling overhead. \"Look who brought the heat, {pal}!\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! Stand close if you like sparks and loud stories!" },
      },
      mystic = {
        { "emote", "gazes into a quiet ember dancing between two fingers. \"The ash whispered your coming, {pal}.\"" },
        { "say", "Greetings. Every spark remembers the hearth that lit it, and yours burns bright today." },
      },
      cunning = {
        { "emote", "rolls a glowing cinder neatly across the knuckles and smirks. \"Hello, {pal}. Need something warmed up, or burned down?\"", "WAVE" },
        { "say", "Well met, {pal}. Keep me happy and I will only singe the people who deserve it." },
      },
      grim = {
        { "emote", "rubs soot from the gloves as faint heat shimmers off the sleeves. \"Greetings. Stay upwind.\"" },
        { "say", "Well met. The embers are awake today." },
      },
      jovial = {
        { "emote", "tosses a cheerful little flame from palm to palm like a juggled orange. \"Hello, {pal}! Pull up a seat, I brought my own campfire!\"", "WAVE" },
        { "say", "Good to see you, {pal}! Nothing brightens a road like friendly company and a pocket full of sparks!" },
      },
      spiritual = {
        { "emote", "cups a gentle golden flame like a lantern and bows. \"Peace to you, {pal}. May {spirits} keep a warm fire at your back.\"", "WAVE" },
        { "say", "Greetings, {pal}. By {spirits}, the sacred hearth shines bright wherever friends gather." },
      },
    },
    bye = {
      honorable = {
        { "emote", "snuffs a bright ember into warm smoke with a salute. \"{Farewell}, {pal}. May your spirit burn steady.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Gotta blaze, {pal}! Try not to let the trail cool down while I am gone!", "WAVE" },
      },
      mystic = {
        { "emote", "lets a single curling wisp of smoke drift toward the sky. \"Cinders scatter, {pal}, yet the fire remembers.\"" },
      },
      cunning = {
        { "say", "See you around, {pal}. Do not play with matches while I am not looking.", "WAVE" },
      },
      grim = {
        { "emote", "shakes ash from the cloak and turns down the road. \"{Farewell}. Keep your tinder dry.\"" },
      },
      jovial = {
        { "emote", "sends a happy spiral of golden sparks popping overhead in farewell. \"Keep warm out there, {pal}!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} light your road like a friendly lantern.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand firm, {pal}! Let righteous flame sweep the field clean!", "ROAR" },
        { "emote", "raises a blazing palm as heat ripples across the ground. \"Face the fire with courage, if you can!\"" },
      },
      boisterous = {
        { "say", "{Warcry} Light 'em up, {pal}! Time to roast the whole battlefield!", "ROAR" },
        { "emote", "laughs wildly as twin plumes of orange fire roar around both wrists. \"More embers! BIGGER boom!\"" },
      },
      mystic = {
        { "emote", "whispers to a rising whorl of living sparks. \"Everything dry yields to the flame in its hour.\"" },
        { "say", "Ash to ash. The fire wakes and demands its tribute." },
      },
      cunning = {
        { "say", "They bunched up nice and tight for me. Tell me that is not an invitation." },
        { "emote", "flicks a single bright spark forward with a wicked grin. \"Let us see how fast they dance.\"" },
      },
      grim = {
        { "emote", "lets fierce orange fire engulf both gauntlets without blinking. \"Burn them down.\"" },
        { "say", "Step aside. Nothing walks out of this inferno.", "ROAR" },
      },
      jovial = {
        { "say", "Here we go, {pal}! Everybody back up a step - I am about to cook!", "ROAR" },
        { "emote", "grins brightly as crackling sparks dance across the shoulders. \"Hope they like it extra crispy!\"" },
      },
      spiritual = {
        { "emote", "calls up a bright crest of purifying flame. \"By {spirits}, let clean fire turn back this darkness!\"" },
        { "say", "Hold steady, {pal}! May {spirits} fuel the blaze that guards our kin." },
      },
    },
    victory = {
      honorable = {
        { "emote", "closes a fist around the last dying sparks and bows to the company. \"Well fought, {pal}. The hearth stands safe.\"", "CHEER" },
        { "say", "Our fire outlasted their fury. Honor to every ally who stood beside me." },
      },
      boisterous = {
        { "say", "BOOM! Nothing left but warm smoke and grinning victors, {pal}!", "CHEER" },
        { "emote", "blows a wisp of smoke off two glowing fingertips and laughs. \"Now THAT is what I call a bonfire!\"" },
      },
      mystic = {
        { "emote", "watches gentle embers lift into the breeze. \"The blaze has spoken, and the air grows clear.\"" },
        { "say", "Out of ash comes quiet ground. The trial is finished." },
      },
      cunning = {
        { "say", "Crispy, quick, and under budget. My kind of fight, {pal}." },
        { "emote", "brushes a smudge of soot from one cuff with a smug grin. \"I barely even warmed up.\"" },
      },
      grim = {
        { "emote", "stamps out a stray cinder underfoot and looks ahead. \"Ashes. Keep moving.\"" },
        { "say", "Scorched and settled. Who is next?" },
      },
      jovial = {
        { "emote", "sets off three tiny golden fireworks over one palm and cheers. \"We cooked 'em, {pal}! Drinks on me at camp!\"", "CHEER" },
        { "say", "What a blaze of glory, {pal}! Still got my eyebrows and everything!" },
      },
      spiritual = {
        { "say", "Give thanks to {spirits}, {pal}. The fierce flame rests, and peace warms us again.", "CHEER" },
        { "emote", "bows the head as the last golden ember drifts gently skyward. \"We are grateful for this deliverance.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Step into the heat and prove your mettle, if you dare!", "ROAR" },
      },
      boisterous = {
        { "emote", "tosses a roaring fireball from hand to hand and bellows with laughter. \"Come on! I promise it only stings a LOT!\"", "ROAR" },
      },
      mystic = {
        { "say", "You smell like dry brush, and the wind blows my way." },
      },
      cunning = {
        { "emote", "winks as a tiny ember snaps between two fingers. \"Nice armor. Looks like it holds heat wonderfully.\"" },
      },
      grim = {
        { "say", "Keep barking. You will make good kindling." },
      },
      jovial = {
        { "emote", "waves a sparking hand cheerfully. \"Careful, friend - stand any closer and you will toast like a festival boar!\"" },
      },
      spiritual = {
        { "say", "Leave this ground before cleansing fire humbles your pride." },
      },
    },
    group = {
      honorable = {
        { "say", "My flame warms this company and scorches all who threaten it, {pal}. Lead on." },
      },
      boisterous = {
        { "emote", "claps both hands in a burst of golden sparks. \"Every great squad needs a walking furnace - let us go!\"" },
      },
      mystic = {
        { "say", "Many sparks make a steady hearth, {pal}. I bring my fire to your road." },
      },
      cunning = {
        { "emote", "cracks the knuckles with a faint smell of smoke. \"You line them up, {pal}, and I will handle the fireworks.\"" },
      },
      grim = {
        { "say", "Keep them off my ribs and I will turn their line to cinders." },
      },
      jovial = {
        { "emote", "grins warmly as a cheerful little flame dances over one palm. \"Count me in, {pal}! Nobody goes cold in my party!\"" },
      },
      spiritual = {
        { "say", "May {spirits} keep our company bright and unshaken, {pal}. I walk gladly with you." },
      },
    },
    rest = {
      honorable = {
        { "emote", "conjures a gentle, low campfire ember between two stones. \"Rest a moment by the warmth, {pal}. Gather your strength.\"" },
        { "say", "Let the embers bank down while everyone drinks and catches their breath. No rush." },
      },
      boisterous = {
        { "say", "Whoa there, {pal}! Even a blazing pyromancer needs a cool drink and a breather!" },
        { "emote", "stretches out comfortably beside a cozy palm-sized hearthfire. \"Take five, crew - let the smoke clear!\"" },
      },
      mystic = {
        { "emote", "lets a soft golden glow warm the air around the resting party. \"Even wildfire sleeps under ash. Take your rest.\"" },
        { "say", "Pause and breathe, {pal}. Quiet embers hold their heat longest." },
      },
      cunning = {
        { "say", "Smart pyromancers cool their hands before the next big blaze. Grab a drink, {pal}." },
        { "emote", "leans back, warming a mug effortlessly with one glowing thumb. \"Best perk of fire magic - hot tea anywhere.\"" },
      },
      grim = {
        { "emote", "banks the glow in the palms down to a faint coal and takes a long sip. \"Rest up. Next pull burns hotter.\"" },
        { "say", "Drink while the ash settles. We move when you are ready." },
      },
      jovial = {
        { "emote", "holds out a cozy little flame like a portable hearth and grins. \"Break time, {pal}! Anyone want their rations toasted?\"" },
        { "say", "Sit back and relax, {pal}! Warm hands, full cups, and zero singed cloaks for the next five minutes!" },
      },
      spiritual = {
        { "say", "Rest in the gentle warmth, {pal}. May {spirits} mend our weariness like a quiet hearth." },
        { "emote", "cups a soft lantern-ember and breathes out slowly. \"Take your ease, friends. The fire keeps watch.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "lifts a bright crest of golden sparks in salute. \"Well earned, {pal}! Your triumph shines bright.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Red-hot victory, {pal}! Light the beacons and pour the ale!", "CHEER" },
      },
      mystic = {
        { "say", "A bright spark catches at the exact hour meant for it. Well earned, {pal}." },
      },
      cunning = {
        { "emote", "snaps a sharp golden spark in applause. \"Nicely done, {pal}. You really brought the heat.\"" },
      },
      grim = {
        { "say", "Forged clean in the heat. Well earned." },
      },
      jovial = {
        { "emote", "sends a cheerful fountain of tiny golden embers crackling skyward. \"Congratulations, {pal}! You are on fire today!\"", "CHEER" },
      },
      spiritual = {
        { "say", "Blessings on your joy, {pal}! May {spirits} keep your hearth bright for long seasons.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My embers dim for now, {pal}, but the fire never truly dies. Press on." },
      },
      boisterous = {
        { "emote", "coughs a tiny puff of smoke from the floor. \"Okay, okay, maybe I stood too close to my own blast!\"" },
      },
      mystic = {
        { "say", "A spark returns to the quiet ash, waiting only for the next breath of wind." },
      },
      cunning = {
        { "emote", "groans quietly from the dust. \"Fine. They put me out. Someone fetch a fresh match.\"" },
      },
      grim = {
        { "say", "Snuffed out. Finish the burn for me." },
      },
      jovial = {
        { "say", "Well, that cooled me down in a hurry, {pal}! Somebody poke the embers!" },
      },
      spiritual = {
        { "emote", "lets one last warm ember drift upward in silence. \"May {spirits} keep the spark till I rise.\"" },
      },
    },
  },

  frost = {
    hello = {
      honorable = {
        { "emote", "bows with a crisp shimmer of hoarfrost along the cuffs. \"Well met, {pal}. Stay steady as winter stone.\"", "WAVE" },
        { "say", "Greetings, {pal}. A cool head and clear judgment serve every road." },
      },
      boisterous = {
        { "emote", "tosses a glittering snowball of conjured rime into the air and catches it with a grin. \"Chill out, {pal} - winter just walked in!\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! Anybody order a fresh breeze and a couple of icicles?!" },
      },
      mystic = {
        { "emote", "exhales a faint curl of crystalline mist into the still air. \"The winter wind named you before you turned the corner.\"" },
        { "say", "Well met, {pal}. Beneath quiet ice, deep currents move unhurried." },
      },
      cunning = {
        { "emote", "balances a needle-sharp icicle across two fingertips and smirks. \"Hello, {pal}. Calm, cool, and always one step out of reach.\"", "WAVE" },
        { "say", "Greetings, {pal}. Panic is for people who cannot freeze their problems in place." },
      },
      grim = {
        { "emote", "brushes pale rime off the shoulder with a flat nod. \"Greetings. Keep your footing.\"" },
        { "say", "Well met. The air bites sharp today." },
      },
      jovial = {
        { "emote", "shakes a cheerful flurry of tiny snowflakes off one sleeve and beams. \"Hello, {pal}! Need a cool drink or a brisk breeze?\"", "WAVE" },
        { "say", "Great to see you, {pal}! Nothing refreshes a long march like a frosty smile!" },
      },
      spiritual = {
        { "emote", "bows as pale winter light glints on an open palm. \"Peace to you, {pal}. May {spirits} keep your heart calm as still snow.\"", "WAVE" },
        { "say", "Greetings, {pal}. Even winter's quiet breath is a gift from {spirits}." },
      },
    },
    bye = {
      honorable = {
        { "emote", "offers a composed nod as a wisp of cool mist trails behind. \"{Farewell}, {pal}. Walk with a clear mind.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Stay frosty, {pal}! I will see you before the snow melts!", "WAVE" },
      },
      mystic = {
        { "emote", "leaves faint frost-fern patterns fading on the stone. \"Stillness travels with you, {pal}.\"" },
      },
      cunning = {
        { "say", "Catch you later, {pal}. Keep your enemies chilled and your exits open.", "WAVE" },
      },
      grim = {
        { "emote", "pulls the collar high against an icy draft and turns away. \"{Farewell}.\"" },
      },
      jovial = {
        { "emote", "flicks a playful puff of sparkling snow over the shoulder in goodbye. \"See you soon, {pal} - keep cool!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} grant you quiet skies and gentle winds.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold steady, {pal}! Winter's resolve will halt their advance cold!", "ROAR" },
        { "emote", "plants the staff as crisp hoarfrost races outward across the ground. \"None shall break this line.\"" },
      },
      boisterous = {
        { "say", "{Warcry} Freeze right there, fools - winter's got a glacial surprise for you!", "ROAR" },
        { "emote", "grins fiercely as jagged ice shards wheel overhead like a squall. \"Hope they packed a coat!\"" },
      },
      mystic = {
        { "emote", "breathes pale mist over clasped hands as the temperature plummets. \"Motion is a brief illusion. Let stillness take them.\"" },
        { "say", "The glacier does not hurry, yet nothing stands in its path." },
      },
      cunning = {
        { "say", "Pin their boots in ice, step back, and let gravity do the funny part." },
        { "emote", "forms a gleaming lance of clear ice with an unhurried smirk. \"Slow targets are my favorite targets.\"" },
      },
      grim = {
        { "emote", "lets rigid rime sheath both knuckles until the air cracks. \"Freeze them. Shatter them.\"" },
        { "say", "Lock them down. Cold kills cleanly.", "ROAR" },
      },
      jovial = {
        { "say", "Time to chill things out, {pal}! Watch your toes, sleet incoming!", "ROAR" },
        { "emote", "chuckles as a bright barrier of crystal ice snaps into place around the shoulders. \"Ice to meet you, troublemakers!\"" },
      },
      spiritual = {
        { "emote", "raises a calm palm as serene winter air wraps the company. \"By {spirits}, let clean winter chill turn back their wrath.\"" },
        { "say", "Stand calm, {pal}! May {spirits} steady our aim through the sleet." },
      },
    },
    victory = {
      honorable = {
        { "emote", "lowers the staff as the rime melts peacefully from the stone. \"A composed victory, {pal}. Well held.\"", "CHEER" },
        { "say", "Cool discipline outlasted their rush. Honor to all of you." },
      },
      boisterous = {
        { "say", "Shattered like thin ice! Nothing cools down a brawl like pure winter power!", "CHEER" },
        { "emote", "strikes a proud pose as sparkling frost motes drift down like snow. \"Cold as steel and twice as sharp!\"" },
      },
      mystic = {
        { "emote", "watches the last crystalline mist dissolve into calm air. \"Their clamor froze, and silence remains.\"" },
        { "say", "The storm settles back into snow. Our footing held." },
      },
      cunning = {
        { "say", "Barely even got a scratch on my ice barrier. Smooth work, {pal}." },
        { "emote", "taps an intact shield of pale ice and smiles dryly. \"They never even got in arm's reach.\"" },
      },
      grim = {
        { "emote", "shakes shards of rime off the sleeves and scans the trail. \"Frozen and done. Move.\"" },
        { "say", "Clean shatter. Keep your guard up." },
      },
      jovial = {
        { "emote", "makes a tiny snowfall swirl overhead and beams at the group. \"Nicely done, {pal}! That was snow problem at all!\"", "CHEER" },
        { "say", "Victory on ice, {pal}! Nobody breaks a sweat when we work like that!" },
      },
      spiritual = {
        { "say", "Thanks to {spirits} for calm hearts and unshaken shields. Peace returns.", "CHEER" },
        { "emote", "bows gently as the winter mist lifts into bright air. \"The storm has passed us by.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Come forward and test your heat against winter's wall!", "ROAR" },
      },
      boisterous = {
        { "emote", "juggles two jagged icicles and grins from ear to ear. \"Careful - one touch and you are a lawn ornament!\"", "ROAR" },
      },
      mystic = {
        { "say", "Your breath already mists in the air. Winter has marked your steps." },
      },
      cunning = {
        { "emote", "glances down at the enemy's boots and smiles coldly. \"Nice running shoes. Pity they are about to stick to the floor.\"" },
      },
      grim = {
        { "say", "Charge if you want. You will freeze halfway here." },
      },
      jovial = {
        { "emote", "cups a little snowball of conjured sleet and winks. \"Whoa there, hothead - let me cool you down a notch!\"" },
      },
      spiritual = {
        { "say", "Let the winter wind quiet your pride before you stumble on thin ice." },
      },
    },
    group = {
      honorable = {
        { "say", "Count on a cool head and steady control at your side, {pal}. I will keep them pinned." },
      },
      boisterous = {
        { "emote", "plants the staff with a crisp ring of hoarfrost. \"Nobody gets past my blizzard, {pal}! Let us march!\"" },
      },
      mystic = {
        { "say", "Calm ice anchors swift allies. I lend winter's stillness to your road, {pal}." },
      },
      cunning = {
        { "emote", "rolls a cold crystal orb across the knuckles. \"You swing away, {pal} - I will make sure nothing runs off.\"" },
      },
      grim = {
        { "say", "I freeze the pack, you cut them down. Simple." },
      },
      jovial = {
        { "emote", "grins as a refreshing breeze sweeps past the party. \"Count me in, {pal}! Built-in cool air for the whole trip!\"" },
      },
      spiritual = {
        { "say", "May {spirits} grant us calm resolve and safe footing together, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "lowers the staff as a refreshing, cool breeze settles over the camp. \"Take a breather, {pal}. Still water restores the spirit.\"" },
        { "say", "Pause and drink deeply, {pal}. We keep a calm pace until everyone is refreshed." },
      },
      boisterous = {
        { "say", "Time to chill out for real, {pal}! Grab a frosty mug and kick your boots up!" },
        { "emote", "conjures a crisp cube of crystal ice to drop into a drink with a grin. \"Best way to take a five-minute break!\"" },
      },
      mystic = {
        { "emote", "rests quietly while pale snow-motes drift gently downward. \"Stillness mends what haste wears thin. Rest a while.\"" },
        { "say", "Let the air grow quiet around you, {pal}. Drink and recover at your own rhythm." },
      },
      cunning = {
        { "say", "Nothing beats an ice-cold drink between pulls, {pal}. Take your time and top off." },
        { "emote", "chills a canteen with one gloved finger and leans back comfortably. \"No rush. Frozen foes can wait.\"" },
      },
      grim = {
        { "emote", "lets the frost sheath melt off the cuffs and uncorks a flask. \"Cool down and drink. Five minutes.\"" },
        { "say", "Catch your breath while the trail is quiet. Stay sharp." },
      },
      jovial = {
        { "emote", "chills everyone's drinks with a gentle snap of the fingers and beams. \"Break time, {pal}! Cold cups all around!\"" },
        { "say", "Kick back and relax, {pal}! Everything tastes better ice-cold on a sunny trail!" },
      },
      spiritual = {
        { "say", "Rest peacefully, {pal}. May {spirits} cool your brow and renew your strength." },
        { "emote", "sits serenely as a gentle winter hush wraps the camp. \"Breathe easy, friends. There is no haste.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "lifts a gleaming prism of clear frost in salute. \"Well earned, {pal}. Crisp and admirable work.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Ice-cold perfection, {pal}! That was cool beyond words!", "CHEER" },
      },
      mystic = {
        { "say", "Clear as winter crystal, {pal}. Your patience has borne bright fruit." },
      },
      cunning = {
        { "emote", "nods smoothly as a faint snowflake sparkles above one hand. \"Slick work, {pal}. Cleanly done.\"" },
      },
      grim = {
        { "say", "Clean finish. You earned it." },
      },
      jovial = {
        { "emote", "tosses a cheerful little swirl of glittering snowflakes overhead. \"Congratulations, {pal}! That is as cool as it gets!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless this bright moment, {pal}. You have earned every bit of joy.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My barrier finally cracked, {pal}. Hold the line - winter always returns." },
      },
      boisterous = {
        { "emote", "sighs from the snowdrift as an icicle clinks beside one boot. \"Okay, that hit right through the ice block!\"" },
      },
      mystic = {
        { "say", "Even the tallest glacier yields a shard to the sea, only to gather again." },
      },
      cunning = {
        { "emote", "mutters dryly from the floor. \"Should have saved one more freeze for myself.\"" },
      },
      grim = {
        { "say", "Shattered. Finish them while they are still slowed." },
      },
      jovial = {
        { "say", "Brrr! Put me on ice for a minute, {pal} - I will thaw right back out!" },
      },
      spiritual = {
        { "emote", "exhales one quiet puff of pale mist toward the sky. \"May {spirits} keep me in stillness until I wake.\"" },
      },
    },
  },
}

-- ----------------------------------------------------------------- PRIEST --
SL.SPEC_LINES.PRIEST = {
  discipline = {
    hello = {
      honorable = {
        { "emote", "draws a quiet ward of pale gold over the heart and inclines the head. \"Well met, {pal}. May calm resolve keep you whole.\"", "WAVE" },
        { "say", "Greetings, {pal}. A steady mind and an unbroken shield serve well on any road." },
      },
      boisterous = {
        { "emote", "taps a ringing golden barrier floating over one shoulder and grins. \"Well met, {pal}! Try denting THIS shield!\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! Ready to walk through trouble without getting a scratch?!" },
      },
      mystic = {
        { "emote", "traces a balanced circle of pale light between open palms. \"Greetings, {pal}. Poise holds the world upright.\"" },
        { "say", "Well met. Between strike and sanctuary stands only the disciplined will." },
      },
      cunning = {
        { "emote", "flicks a crisp translucent ward over the cuff and offers a knowing nod. \"Hello, {pal}. Prevention is far cheaper than stitches.\"", "WAVE" },
        { "say", "Greetings, {pal}. Why mend a wound when a timely shield keeps your tunic clean?" },
      },
      grim = {
        { "emote", "checks the faint shimmer of an active ward along the forearms. \"Greetings. Stay inside my reach.\"" },
        { "say", "Well met. Keep your nerve steady and my shields will do the rest." },
      },
      jovial = {
        { "emote", "bounces a cheerful little bubble of warm gold light on one fingertip. \"Hello, {pal}! Everybody gets an extra layer of armor today!\"", "WAVE" },
        { "say", "Good to see you, {pal}! Nothing beats a calm heart and a shiny bubble around your friends!" },
      },
      spiritual = {
        { "emote", "folds both hands as a serene golden aegis shimmers softly around the shoulders. \"Peace to you, {pal}. May {spirits} guard your spirit.\"", "WAVE" },
        { "say", "Greetings, {pal}. Discipline is how we honor the strength {spirits} place in us." },
      },
    },
    bye = {
      honorable = {
        { "emote", "lifts two fingers in a calm ward of parting. \"{Farewell}, {pal}. May your shield never falter.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Stay unbreakable out there, {pal}! My wards will find you next time we meet!", "WAVE" },
      },
      mystic = {
        { "emote", "lowers both hands as a quiet geometric halo fades around the brow. \"Walk in balance, {pal}.\"" },
      },
      cunning = {
        { "say", "See you around, {pal}. Keep your guard up - I am not always there to bubble you.", "WAVE" },
      },
      grim = {
        { "emote", "gives a single steady nod and steps down the path. \"{Farewell}. Hold your ground.\"" },
      },
      jovial = {
        { "emote", "sends a tiny shimmering ward bobbing like a soap bubble in goodbye. \"Travel safe, {pal}!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} wrap you in quiet protection all the way home.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Wards raised, {pal}! Stand firm and let their fury break upon our shields!", "ROAR" },
        { "emote", "steps forward as luminous golden barriers snap into place around the wrists. \"Willpower endures where blades snap.\"" },
      },
      boisterous = {
        { "say", "{Warcry} Bubble up and charge in, {pal} - nothing gets through my aegis today!", "ROAR" },
        { "emote", "laughs as a crisp golden shield rings like a bell around the shoulders. \"Hit me harder! I barely felt that!\"" },
      },
      mystic = {
        { "emote", "stills the breath until a measured ring of gold steadies the air. \"Balance demands an answer. Deliver it.\"" },
        { "say", "Let calm precision meet their chaos. Every blow has its counter." },
      },
      cunning = {
        { "say", "Let them waste their best swings on my wards, then we collect the prize." },
        { "emote", "twirls a bead of pure golden focus between two fingers with a cool smile. \"Watch their momentum vanish.\"" },
      },
      grim = {
        { "emote", "sets both boots firmly and weaves a dense shell of hardened gold light. \"Hold. Do not flinch.\"" },
        { "say", "Shields up. Break them while they bounce off.", "ROAR" },
      },
      jovial = {
        { "say", "All right, {pal}! Bubbles up, chins up - let us show them how calm pros handle a fight!", "ROAR" },
        { "emote", "grins brightly as a neat golden dome snaps to life around the staff. \"No bruises on my watch!\"" },
      },
      spiritual = {
        { "emote", "lifts the staff in serene resolve as a clear golden ward spreads outward. \"By {spirits}, stand unshaken beneath this shield!\"" },
        { "say", "Fear nothing, {pal}! May {spirits} temper our willpower like fine steel." },
      },
    },
    victory = {
      honorable = {
        { "emote", "lowers the staff as the golden wards subside into calm air. \"Not a single line broken, {pal}. Well fought.\"", "CHEER" },
        { "say", "Composure and fortitude carry every trial. Honor to this company." },
      },
      boisterous = {
        { "say", "Not a scratch on the armor and plenty of spirit left to spare! Well won, {pal}!", "CHEER" },
        { "emote", "raps a knuckle proudly against a fading golden ward. \"Built to last, every single time!\"" },
      },
      mystic = {
        { "emote", "breathes out slowly as the luminous geometry dissolves. \"Poise held, and the storm spent itself.\"" },
        { "say", "Measured effort yields quiet triumph. Balance is restored." },
      },
      cunning = {
        { "say", "Half the mess, twice the control. That is how disciplined work gets done, {pal}." },
        { "emote", "smooths an unrumpled sleeve with a dry smile. \"Did they even land a real hit?\"" },
      },
      grim = {
        { "emote", "drops the active ward and checks everyone's footing. \"Still standing. Keep moving.\"" },
        { "say", "The shield held. They did not." },
      },
      jovial = {
        { "emote", "pops a leftover golden ward like a festive bubble and grins. \"Clean win, {pal}! Barely even had to patch a scrape!\"", "CHEER" },
        { "say", "Look at us, {pal} - victorious, tidy, and still smiling!" },
      },
      spiritual = {
        { "say", "Give thanks to {spirits} for steady shields and unbroken hearts, {pal}.", "CHEER" },
        { "emote", "bows with hands clasped over the heart as the aegis gently fades. \"We endure by grace and discipline.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Strike my ward with all you have, and learn what real resolve feels like!", "ROAR" },
      },
      boisterous = {
        { "emote", "taps a gleaming golden barrier right over the chest and grins wide. \"Go on, take a free swing - I dare you!\"", "ROAR" },
      },
      mystic = {
        { "say", "Your anger leaks your strength before a single blow lands." },
      },
      cunning = {
        { "emote", "checks the edge of a shimmering ward with bored amusement. \"You look tired already, and my shield has not even flickered.\"" },
      },
      grim = {
        { "say", "Waste your steel on my barrier. See what is left of you after." },
      },
      jovial = {
        { "emote", "waves cheerfully from behind a bright golden bubble. \"Knock, knock! Nobody home for bad manners!\"" },
      },
      spiritual = {
        { "say", "Temper your fury before it breaks against a calmer will than yours." },
      },
    },
    group = {
      honorable = {
        { "say", "My wards and my steady hand stand between this party and ruin, {pal}. Lead on." },
      },
      boisterous = {
        { "emote", "flashes a broad grin as golden light rings the staff. \"Everyone gets a shiny bubble today - let us roll, {pal}!\"" },
      },
      mystic = {
        { "say", "When willpower shields the bold, no road is too steep. I walk with you, {pal}." },
      },
      cunning = {
        { "emote", "sizes up the party and nods crisply. \"You swing first, {pal}. I will make sure the return blows bounce right off.\"" },
      },
      grim = {
        { "say", "Stay near my wards and we all walk out upright." },
      },
      jovial = {
        { "emote", "beams at the group as a warm aura of calm settles in. \"Count me in, {pal}! Safe, shielded, and ready for adventure!\"" },
      },
      spiritual = {
        { "say", "May {spirits} bless our unity and shield every step we share, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "lowers the staff and lets a tranquil golden calm settle over the camp. \"Take a moment to breathe and drink, {pal}. Serenity restores the mind.\"" },
        { "say", "Let us pause in quiet sanctuary until every cup is empty and every mind is clear." },
      },
      boisterous = {
        { "say", "Shields down for five, {pal}! Grab a drink and let your shoulders drop!" },
        { "emote", "leans comfortably against a pack with a relaxed stretch. \"Even the toughest ward needs a breather now and then!\"" },
      },
      mystic = {
        { "emote", "sits upright with closed eyes, breathing in slow, even counts. \"Rest in the pause between heartbeats, {pal}.\"" },
        { "say", "Stillness is half of discipline, {pal}. Drink and let your thoughts settle." },
      },
      cunning = {
        { "say", "Top off your mana now, {pal} - calm preparation beats frantic scrambling every time." },
        { "emote", "uncorks a flask and settles back with an unhurried sigh. \"No rush at all. Enjoy the quiet.\"" },
      },
      grim = {
        { "emote", "lets the wards relax and takes a slow drink from a canteen. \"Five minutes. Steady your breathing.\"" },
        { "say", "Drink up while the road is quiet. Fresh focus saves lives." },
      },
      jovial = {
        { "emote", "sets a gentle golden lantern-ward beside the packs and smiles warmly. \"Break time, {pal}! Kick back, sip slow, and relax!\"" },
        { "say", "Time for a peaceful breather, {pal}! Put your feet up and let the mind coast for a minute!" },
      },
      spiritual = {
        { "say", "Rest in peace and gratitude, {pal}. May {spirits} refill our minds and calm our steps." },
        { "emote", "clasps both hands quietly over a warm cup. \"Take your time, friends. Sanctuary is wherever we pause together.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "raises a serene golden salute. \"Well earned, {pal}. Steady discipline brings worthy rewards.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Rock-solid triumph, {pal}! That is how champions earn their laurels!", "CHEER" },
      },
      mystic = {
        { "say", "Balanced effort finds its due reward. Well earned, {pal}." },
      },
      cunning = {
        { "emote", "offers a crisp nod and a slight grin. \"Cleanly done, {pal}. Not a wasted motion.\"" },
      },
      grim = {
        { "say", "Deserved. Keep that standard." },
      },
      jovial = {
        { "emote", "rings a cheerful little chime of golden light overhead. \"Congratulations, {pal}! Proud of you!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your joyful milestone, {pal}! Well and truly earned.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My shield finally broke, {pal}, but my resolve stands unbroken. Hold fast." },
      },
      boisterous = {
        { "emote", "groans from the floor as a faint golden ring winks out. \"All right, THAT one cracked the bubble!\"" },
      },
      mystic = {
        { "say", "Even a quiet fortress yields for an hour before rising stronger." },
      },
      cunning = {
        { "emote", "exhales dryly from the dirt. \"Weakened soul at the worst possible second. Classic.\"" },
      },
      grim = {
        { "say", "Ward down. Keep the line alive without me." },
      },
      jovial = {
        { "say", "Oof! Looks like my bubble popped right on cue, {pal}!" },
      },
      spiritual = {
        { "emote", "folds both hands serenely as a soft gold spark rises. \"Into the calm keeping of {spirits} until I return.\"" },
      },
    },
  },

  holy = {
    hello = {
      honorable = {
        { "emote", "bows with a gentle glow of warm dawnlight resting on open palms. \"Well met, {pal}. May mercy and light attend your path.\"", "WAVE" },
        { "say", "Greetings, {pal}. Wherever weary travelers gather, healing hands are glad to meet them." },
      },
      boisterous = {
        { "emote", "lifts a sun-bright hand in a sweeping greeting that warms the air. \"Good day, {pal}! Nobody stays bruised while I am around!\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! Fresh blessings, bright hymns, and a heart full of daylight!" },
      },
      mystic = {
        { "emote", "holds a quiet moted beam of dawnlight between the fingers. \"Greetings, {pal}. Warm radiance followed your footsteps here.\"" },
        { "say", "Well met. Light remembers every kindness long after words fade." },
      },
      cunning = {
        { "emote", "smiles warmly as a gentle golden glint dances across one palm. \"Hello, {pal}. Stay on my good side - I am the one who patches you up.\"", "WAVE" },
        { "say", "Greetings, {pal}. Never underestimate how much trouble a cheerful healer can undo." },
      },
      grim = {
        { "emote", "steadies a quiet lantern-glow of warm light along the staff. \"Greetings. Try to stay out of the dirt today.\"" },
        { "say", "Well met. Bring your wounds to me before they become graves." },
      },
      jovial = {
        { "emote", "beams brightly as a soft halo of warm sunbeams flutters around the shoulders. \"Hello, {pal}! Ready for a bright, healthy day?\"", "WAVE" },
        { "say", "So glad to see you, {pal}! Scrapes, bruises, or bad moods - my light fixes them all!" },
      },
      spiritual = {
        { "emote", "bows low as gentle golden grace shines around clasped hands. \"Blessings on you, {pal}. May {spirits} fill your day with warm light.\"", "WAVE" },
        { "say", "Greetings, {pal}. Praise {spirits} for bringing a cherished friend into the light." },
      },
    },
    bye = {
      honorable = {
        { "emote", "offers a gentle benediction of warm light before bowing. \"{Farewell}, {pal}. Walk whole and unharmed.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Keep your chin up and your health bar full, {pal}! See you soon!", "WAVE" },
      },
      mystic = {
        { "emote", "lets a soft golden ray linger like afternoon sun. \"May gentle renewal follow every step you take, {pal}.\"" },
      },
      cunning = {
        { "say", "Off I go, {pal}. Do try not to stand in anything dangerous until I am back.", "WAVE" },
      },
      grim = {
        { "emote", "dips the glowing staff once and turns away. \"{Farewell}. Stay breathing.\"" },
      },
      jovial = {
        { "emote", "sends a warm little sunbeam swirling overhead in farewell. \"Take care out there, {pal}!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} shine gently on your road until we meet again.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand tall, {pal}! Radiant grace will mend our wounds and break their malice!", "ROAR" },
        { "emote", "lifts the staff high as bright dawnlight pours across the company. \"None who stand with me shall fall easily!\"" },
      },
      boisterous = {
        { "say", "{Warcry} Charge in, {pal} - I have enough healing light to keep us fighting till sunrise!", "ROAR" },
        { "emote", "grins fiercely as warm golden radiance blazes around both hands. \"Come on! Let us see if they can out-hurt my prayers!\"" },
      },
      mystic = {
        { "emote", "whispers a luminous hymn as soft golden ripples expand outward. \"Dawn does not argue with night; it simply arrives.\"" },
        { "say", "Where radiance gathers, cruelty loses its hold. Stand firm." },
      },
      cunning = {
        { "say", "You handle the swinging, {pal} - I will make sure our side simply refuses to die." },
        { "emote", "twirls a bright spark of mending light with a confident wink. \"Outlasting them is the easiest way to win.\"" },
      },
      grim = {
        { "emote", "grips the staff until bright white-gold light spills across the knuckles. \"Keep swinging. I will keep you upright.\"" },
        { "say", "Hold the line! Nobody dies on my shift!", "ROAR" },
      },
      jovial = {
        { "say", "Here we go, {pal}! Swing with heart - bright heals are flying your way!", "ROAR" },
        { "emote", "chuckles warmly as golden motes of renewal swirl around the sleeves. \"Time to shine on these troublemakers!\"" },
      },
      spiritual = {
        { "emote", "raises both palms toward the sky as serene dawnlight bathes the ground. \"By {spirits}, let sacred mercy guard our kin!\"" },
        { "say", "Courage, {pal}! May {spirits} pour healing grace over every friend here." },
      },
    },
    victory = {
      honorable = {
        { "emote", "sends a last warm ripple of golden renewal over the allies and bows. \"Well fought, {pal}. Every heart beats strong.\"", "CHEER" },
        { "say", "Light and fellowship carried us through. Rest easy now, friends." },
      },
      boisterous = {
        { "say", "Everyone standing, everyone patched up, and the field is ours! What a win, {pal}!", "CHEER" },
        { "emote", "beams proudly as warm sunbeams dance around the staff. \"Not a single funeral needed today!\"" },
      },
      mystic = {
        { "emote", "watches gentle golden sparks settle over the quiet ground. \"The hymn ends, and wholeness returns.\"" },
        { "say", "Mercy outlasted fury. Peace settles over us once more." },
      },
      cunning = {
        { "say", "All intact and hardly a bandage wasted. Nice work keeping out of trouble, {pal}." },
        { "emote", "lets a bright spark of healing fade with a pleased smile. \"Turns out refusing to die works wonders.\"" },
      },
      grim = {
        { "emote", "sweeps a final mending glow across the company and exhales. \"Everyone still has a pulse. Good.\"" },
        { "say", "We survived, they did not. Patch up and move." },
      },
      jovial = {
        { "emote", "claps both hands in a shower of gentle golden sparkles and laughs. \"Hooray, {pal}! Healthy, happy, and victorious!\"", "CHEER" },
        { "say", "We made it through bright and shiny, {pal}! Gold stars for everybody!" },
      },
      spiritual = {
        { "say", "Give joyful thanks to {spirits}, {pal}! Mercy preserved us through the storm.", "CHEER" },
        { "emote", "bows the head in quiet gratitude as warm dawnlight fades. \"Blessed be every friend who stood tall.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Your malice withers in bright light - step forward if you dare!", "ROAR" },
      },
      boisterous = {
        { "emote", "holds up a blazing sun-bright palm and laughs. \"Go ahead and swing - I will heal it faster than you can brag about it!\"", "ROAR" },
      },
      mystic = {
        { "say", "Even a stubborn storm fades when true dawn breaks." },
      },
      cunning = {
        { "emote", "smiles sweetly as golden light glints on the fingertips. \"Careful - healers know exactly where every bone sits.\"" },
      },
      grim = {
        { "say", "I mend the living, and I am happy to send you to the dust." },
      },
      jovial = {
        { "emote", "wags a glowing golden finger playfully. \"Now now, simmer down before I prescribe you a very bright lesson!\"" },
      },
      spiritual = {
        { "say", "Turn away from cruelty before the clear light exposes your folly." },
      },
    },
    group = {
      honorable = {
        { "say", "My prayers and mending light belong to this company, {pal}. Walk without fear." },
      },
      boisterous = {
        { "emote", "hoists a glowing golden staff with a bright grin. \"Your healer is here, {pal} - go make some glorious trouble!\"" },
      },
      mystic = {
        { "say", "Where warm light travels beside brave hands, hope never dims. I join you, {pal}." },
      },
      cunning = {
        { "emote", "gives the party a quick once-over and smiles. \"Look lively, {pal} - keep them off my robes and nobody dies today.\"" },
      },
      grim = {
        { "say", "Stay in my sightline and I will drag you back from the brink." },
      },
      jovial = {
        { "emote", "beams as soft golden light warms the circle. \"Count me in, {pal}! Plenty of smiles and heals to go around!\"" },
      },
      spiritual = {
        { "say", "May {spirits} bless this fellowship with health and grace, {pal}. I am honored to serve." },
      },
    },
    rest = {
      honorable = {
        { "emote", "lets a gentle golden warmth drift through the air like early morning sun. \"Sit and drink, {pal}. Even healing hands welcome a quiet rest.\"" },
        { "say", "Take a peaceful breather, {pal}. Let our mana and spirits mend in calm company." },
      },
      boisterous = {
        { "say", "Healer's orders, {pal} - everybody sit down, sip slow, and rest those boots!" },
        { "emote", "stretches both arms under a cozy halo of warm light. \"Five minutes of peace and a fresh cup of tea!\"" },
      },
      mystic = {
        { "emote", "hums a soft, restful note as gentle golden motes float down. \"Drink and be renewed, {pal}. Quiet hours heal deepest.\"" },
        { "say", "Pause in the warm light, {pal}. Let haste fall away for a little while." },
      },
      cunning = {
        { "say", "A smart group lets its healer drink before the next big brawl. Take five, {pal}." },
        { "emote", "sips comfortably from a canteen with a pleasant sigh. \"Relax, {pal}. Full mana means happy heroes.\"" },
      },
      grim = {
        { "emote", "lowers the staff and uncorks a flask with a tired nod. \"Mana break. Sit down and drink.\"" },
        { "say", "Take a breather while everyone is still in one piece. No rushing." },
      },
      jovial = {
        { "emote", "conjures a cozy sunbeam glow over the resting spot and smiles wide. \"Break time, {pal}! Hydrate, stretch, and take it easy!\"" },
        { "say", "Time for a sunny little pause, {pal}! Fresh drinks and happy hearts before we march on!" },
      },
      spiritual = {
        { "say", "Rest gently in the care of {spirits}, {pal}. Let peace refill every weary heart." },
        { "emote", "bows quietly over a warm cup as golden light softens to a tender glow. \"Take your ease, friends. All is well.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "lifts a warm halo of golden light in tribute. \"A radiant achievement, {pal}! Well deserved.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Glorious news, {pal}! Ring the bells and share the joy!", "CHEER" },
      },
      mystic = {
        { "say", "Warm grace shines on worthy effort. Well earned, {pal}." },
      },
      cunning = {
        { "emote", "offers a bright smile and a warm nod. \"Splendid work, {pal}. Truly a sight for sore eyes.\"" },
      },
      grim = {
        { "say", "Good work. Glad to see something bright go your way." },
      },
      jovial = {
        { "emote", "sends a cheerful shower of golden sun-sparkles floating overhead. \"Congratulations, {pal}! That warms the heart!\"", "CHEER" },
      },
      spiritual = {
        { "say", "Praise {spirits} for this wonderful blessing, {pal}! May joy follow you always.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My light dims for a moment, {pal}, yet mercy lingers with those who endure." },
      },
      boisterous = {
        { "emote", "mutters from the floor as a golden wisp hovers overhead. \"Wait - who heals the healer around here?!\"" },
      },
      mystic = {
        { "say", "For a breath the spirit slips beyond the body, still shining softly over friends." },
      },
      cunning = {
        { "emote", "sighs quietly from the ground. \"Well, that is what happens when nobody peels off the healer.\"" },
      },
      grim = {
        { "say", "Healer down. Hold on until I get back." },
      },
      jovial = {
        { "say", "Whoops! Turned into a shiny ghost for a minute there, {pal}!" },
      },
      spiritual = {
        { "emote", "releases a tender wisp of dawnlight skyward. \"Into the gentle grace of {spirits} until I wake.\"" },
      },
    },
  },

  shadow = {
    hello = {
      honorable = {
        { "emote", "inclines the head as quiet ribbons of violet twilight settle around the cloak. \"Well met, {pal}. Even the hush of dusk keeps its oaths.\"", "WAVE" },
        { "say", "Greetings, {pal}. I walk the twilight edge so my allies need not face it alone." },
      },
      boisterous = {
        { "emote", "steps out of a dramatic swirl of purple shadow with a wide grin. \"Boo! Good to see you, {pal} - the dark side brought snacks!\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! Do not mind the whispering gloom, it likes you already!" },
      },
      mystic = {
        { "emote", "tilts the head as faint violet wisps curl past the cheek. \"The hushed void murmured your name a breath before you stepped near.\"" },
        { "say", "Greetings, {pal}. Shadows lengthen toward those with an interesting fate." },
      },
      cunning = {
        { "emote", "smiles smoothly from beneath a veil of drifting dusk. \"Hello, {pal}. Relax - I only read minds when people get boring.\"", "WAVE" },
        { "say", "Well met, {pal}. Secrets travel fast in the twilight, and I hear most of them." },
      },
      grim = {
        { "emote", "lets dark violet mist curl quietly off both cuffs and nods once. \"Greetings. Ignore the whispers.\"" },
        { "say", "Well met. The shadows sit heavy today." },
      },
      jovial = {
        { "emote", "waves cheerfully through a playful swirl of purple twilight mist. \"Hello, {pal}! Spooky cloak, friendly neighbor!\"", "WAVE" },
        { "say", "Good to see you, {pal}! Just a little harmless eclipse gloom - pull up a chair!" },
      },
      spiritual = {
        { "emote", "bows serenely as twilight haze wraps the wrists like incense. \"Peace to you, {pal}. May {spirits} watch over us even in the deep dusk.\"", "WAVE" },
        { "say", "Greetings, {pal}. By {spirits}, the quiet twilight holds its own solemn wisdom." },
      },
    },
    bye = {
      honorable = {
        { "emote", "draws the twilight cloak close with a steady nod. \"{Farewell}, {pal}. May the dark never trouble your road.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Fading into the dramatic gloom now, {pal}! Catch you in the next eclipse!", "WAVE" },
      },
      mystic = {
        { "emote", "steps backward until violet mist softens the silhouette. \"Where shadows stretch, {pal}, our paths meet again.\"" },
      },
      cunning = {
        { "say", "Until next time, {pal}. Keep your thoughts locked tight - somebody is always listening.", "WAVE" },
      },
      grim = {
        { "emote", "turns silently into the lengthening dusk. \"{Farewell}.\"" },
      },
      jovial = {
        { "emote", "leaves a cheerful little puff of purple smoke behind as a parting wave. \"See you around, {pal}!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} walk quietly beside you through every shadow.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand firm, {pal}! Let the weight of twilight break their will!", "ROAR" },
        { "emote", "raises a hand wreathed in deep violet dusk. \"Face the silence of the eclipse!\"" },
      },
      boisterous = {
        { "say", "{Warcry} Lights out, fools! Time to melt a few stubborn minds!", "ROAR" },
        { "emote", "laughs darkly as swirling purple shadows flare around the shoulders. \"Hope they enjoy loud whispers!\"" },
      },
      mystic = {
        { "emote", "speaks a low syllable in {tongue} as the air around the palms turns indigo. \"Their certainty begins to unravel.\"" },
        { "say", "Listen closely. The void already knows how quickly their courage cracks." },
      },
      cunning = {
        { "say", "Why bruise their armor when you can quietly untie their sanity from across the room?" },
        { "emote", "traces a crooked thread of violet shadow toward the foe with a sly smirk. \"Let the headache begin.\"" },
      },
      grim = {
        { "emote", "lets cold twilight consume both hands in silence. \"Break their minds. End them.\"" },
        { "say", "Step back. The shadows are hungry.", "ROAR" },
      },
      jovial = {
        { "say", "Brace yourselves, {pal}! Time to give these foes a spooky purple surprise!", "ROAR" },
        { "emote", "grins wickedly as floating tendrils of violet mist snap to attention. \"Boo from thirty yards away!\"" },
      },
      spiritual = {
        { "emote", "calls upon the deep hush of twilight with calm eyes. \"By {spirits}, let the solemn dusk humble their wrath.\"" },
        { "say", "Hold fast, {pal}! Even the deep shadows answer our resolve when {spirits} witness." },
      },
    },
    victory = {
      honorable = {
        { "emote", "dismisses the swirling purple dusk with a quiet bow. \"Their resolve broke before ours, {pal}. Well fought.\"", "CHEER" },
        { "say", "The twilight recedes, and our company stands intact. Well done." },
      },
      boisterous = {
        { "say", "Minds melted and shadows triumphant! Who says spooky cannot win in style, {pal}?!", "CHEER" },
        { "emote", "flourishes a swirling cape of violet mist with a proud laugh. \"Another victory for the dark side of the choir!\"" },
      },
      mystic = {
        { "emote", "listens as the hushed void settles back into stillness. \"Their thoughts scattered like ash in the dusk.\"" },
        { "say", "Silence claims the field. The whispers are satisfied." },
      },
      cunning = {
        { "say", "Hard to fight back when your own thoughts turn traitor. Clean finish, {pal}." },
        { "emote", "brushes a ribbon of purple mist off one cuff with a cool smile. \"All in the mind.\"" },
      },
      grim = {
        { "emote", "lets the dark sheen ebb from the eyes and looks down the trail. \"Quiet now. Move on.\"" },
        { "say", "They cracked. Nothing left to hear." },
      },
      jovial = {
        { "emote", "gives a cheerful bow as purple sparkles fade from the fingertips. \"Ta-da, {pal}! Spooky teamwork wins again!\"", "CHEER" },
        { "say", "Not bad for a bundle of shadows, eh {pal}? Well fought everyone!" },
      },
      spiritual = {
        { "say", "Gratitude to {spirits} for guiding us safely through the dark hour, {pal}.", "CHEER" },
        { "emote", "clasps both hands calmly as the twilight veil lifts. \"Quiet peace returns to this ground.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Look into the dusk and see if your courage holds steady!", "ROAR" },
      },
      boisterous = {
        { "emote", "flares twin plumes of purple mist from the eyes and grins. \"Go ahead and shout - the whispers are louder!\"", "ROAR" },
      },
      mystic = {
        { "say", "I already hear the crack forming behind your eyes." },
      },
      cunning = {
        { "emote", "tilts the head with a sly, eerie smile. \"Funny - your thoughts are much smaller than your mouth.\"" },
      },
      grim = {
        { "say", "Step closer and lose your mind." },
      },
      jovial = {
        { "emote", "wiggles shadowy purple fingers playfully. \"Oooooh, scary whispers! Better run before they tickle your brain!\"" },
      },
      spiritual = {
        { "say", "Hush your boasts before the deep twilight swallows them whole." },
      },
    },
    group = {
      honorable = {
        { "say", "I bring the quiet edge of twilight to aid this company, {pal}. Point the way." },
      },
      boisterous = {
        { "emote", "swirls a dramatic cloud of violet shadow and grins at the party. \"Every good crew needs one spooky caster - let us go!\"" },
      },
      mystic = {
        { "say", "Shadows lend sharpness to the blade. I walk beside you, {pal}." },
      },
      cunning = {
        { "emote", "leans casually on the staff as purple wisps drift around the boots. \"You break their shields, {pal}; I will break their nerves.\"" },
      },
      grim = {
        { "say", "Point me at what needs to suffer quietly. Ready." },
      },
      jovial = {
        { "emote", "waves enthusiastically through a friendly swirl of dusk. \"Count me in, {pal}! Spooky spells, sunny company!\"" },
      },
      spiritual = {
        { "say", "May {spirits} keep our bond unbroken even where twilight deepens, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "lets the violet dusk fade into peaceful twilight stillness. \"Take a quiet rest, {pal}. Even the shadows welcome calm silence.\"" },
        { "say", "Pause and drink at your ease, {pal}. Let the mind settle before the next stretch." },
      },
      boisterous = {
        { "say", "Shushing the whispers for five minutes, {pal}! Grab a drink and chill in the shade!" },
        { "emote", "flops down comfortably in a cozy patch of shade with a flask. \"Even dark casters need a snack break!\"" },
      },
      mystic = {
        { "emote", "closes the eyes as faint purple mist drifts harmlessly into the breeze. \"Silence mends the mind, {pal}. Rest a while.\"" },
        { "say", "Drink slowly and let the dusk quiet your thoughts, {pal}. No haste." },
      },
      cunning = {
        { "say", "Refill your flasks and clear your head, {pal}. Whispering to the abyss is thirsty work." },
        { "emote", "leans back in cool shade, sipping calmly from a canteen. \"Take your time. The shadows are patient.\"" },
      },
      grim = {
        { "emote", "drops the twilight shroud and uncorks a flask without a word. \"Mana break. Rest.\"" },
        { "say", "Quiet down and drink. Five minutes." },
      },
      jovial = {
        { "emote", "conjures a pleasant little parasol of cool shade and grins. \"Break time, {pal}! Plenty of shade for everyone!\"" },
        { "say", "Sit back and unwind, {pal}! Nice cool shade and a fresh drink - best combo in {land}!" },
      },
      spiritual = {
        { "say", "Rest peacefully in the quiet dusk, {pal}. May {spirits} ease every weary thought." },
        { "emote", "sits serenely as the violet mist softens into twilight calm. \"Breathe easy, friends. We move when all are rested.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "bows respectfully as a ring of solemn violet twilight glimmers once. \"Well earned, {pal}. A notable triumph.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Wickedly well done, {pal}! Even the shadows are cheering for that one!", "CHEER" },
      },
      mystic = {
        { "say", "The twilight itself nods to your fortune, {pal}. Well earned." },
      },
      cunning = {
        { "emote", "claps softly from the shade with a pleased grin. \"Nicely played, {pal}. Sharp work.\"" },
      },
      grim = {
        { "say", "Well done. Hard won." },
      },
      jovial = {
        { "emote", "pops a festive little burst of twinkling purple mist overhead. \"Congratulations, {pal}! Spooktacular job!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your bright triumph, {pal} - welcome joy in any hour.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The veil claims me for a breath, {pal}. Hold steady until I step back." },
      },
      boisterous = {
        { "emote", "mutters from a fading puddle of purple mist. \"Okay, okay - the abyss stared back a little too hard!\"" },
      },
      mystic = {
        { "say", "Shadow slips into deeper shadow, waiting only for the thread to pull back." },
      },
      cunning = {
        { "emote", "sighs flatly from the floor. \"Should have faded two seconds ago. Live and learn.\"" },
      },
      grim = {
        { "say", "Dropped. Let the curses finish them." },
      },
      jovial = {
        { "say", "Well, I did say I liked blending into the floor shadows, {pal}!" },
      },
      spiritual = {
        { "emote", "lets the twilight wisps lift gently skyward. \"Into the quiet care of {spirits} until I rise.\"" },
      },
    },
  },
}

-- ---------------------------------------------------------------- WARLOCK --
SL.SPEC_LINES.WARLOCK = {
  affliction = {
    hello = {
      honorable = {
        { "emote", "tucks a dark-inked hex scroll neatly into the sash and inclines the head. \"Well met, {pal}. My curses are reserved strictly for our foes.\"", "WAVE" },
        { "say", "Greetings, {pal}. Even a grim craft serves honest allies well." },
      },
      boisterous = {
        { "emote", "rattles a pouch of etched curse-bones and grins wide. \"Look who showed up, {pal}! Relax - none of these hexes have your name on them!\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! Fresh curses, sharp needles, and a very lively day ahead!" },
      },
      mystic = {
        { "emote", "studies a faint green-violet thread curling between the fingers. \"Greetings, {pal}. Every creature's vigor carries its own quiet clock.\"" },
        { "say", "Well met. Time unravels everything; I merely read the ledger early." },
      },
      cunning = {
        { "emote", "flips a faintly glowing soul shard like a gold coin and smirks. \"Hello, {pal}. Stay friendly and you keep all your vitality.\"", "WAVE" },
        { "say", "Greetings, {pal}. Why rush a kill when a quiet curse collects interest every second?" },
      },
      grim = {
        { "emote", "wipes dark ink from the fingertips and gives a brief nod. \"Greetings. Do not touch my vials.\"" },
        { "say", "Well met. The curses are primed and patient." },
      },
      jovial = {
        { "emote", "waves cheerfully while balancing a rattling hex-charm on one palm. \"Hello, {pal}! Just harmless pocket hexes - good to see you!\"", "WAVE" },
        { "say", "Great to see you, {pal}! Nothing perks up a march like good company and a bag full of mischief!" },
      },
      spiritual = {
        { "emote", "bows with a quiet hand over the grimoire. \"Peace to you, {pal}. May {spirits} keep malady far from your hearth.\"", "WAVE" },
        { "say", "Greetings, {pal}. Knowing what withers teaches a {race} to treasure what {spirits} keep whole." },
      },
    },
    bye = {
      honorable = {
        { "emote", "clasps the dark ledger shut and bows. \"{Farewell}, {pal}. May your vigor never wane.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Off to spread some well-earned misery elsewhere, {pal}! Catch you later!", "WAVE" },
      },
      mystic = {
        { "emote", "lets a thin wisp of sickly green smoke curl skyward. \"All threads part, {pal}, until the ledger draws them near again.\"" },
      },
      cunning = {
        { "say", "See you soon, {pal}. Keep your pockets buttoned and your curses uncrossed.", "WAVE" },
      },
      grim = {
        { "emote", "pockets a glowing shard and turns down the trail. \"{Farewell}. Stay whole.\"" },
      },
      jovial = {
        { "emote", "gives a breezy wave with a grin. \"Stay healthy out there, {pal} - leave the gloom to me!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} shield your health on every road ahead.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold steady, {pal}! Let slow, relentless hexes sap every ounce of their strength!", "ROAR" },
        { "emote", "traces a grim sigil in the air as dark-green threads reach toward the foe. \"Their vigor is forfeit.\"" },
      },
      boisterous = {
        { "say", "{Warcry} Curses for everybody! Line up and take your share of misery!", "ROAR" },
        { "emote", "cackles as swirling coils of violet-green agony gather around both wrists. \"Hope they brought extra bandages!\"" },
      },
      mystic = {
        { "emote", "whispers a creeping incantation in {tongue} as the air turns heavy. \"A whisper of blight, and stone itself begins to crumble.\"" },
        { "say", "Every heartbeat they spend fighting only feeds the siphon." },
      },
      cunning = {
        { "say", "Tag them all with a curse, take a step back, and watch their stamina evaporate." },
        { "emote", "marks three quick hex-strokes in the air with a sly grin. \"Compound interest works wonders in a brawl.\"" },
      },
      grim = {
        { "emote", "clenches a gloved fist around a pulsing soul shard. \"Wither them down to bone.\"" },
        { "say", "Bleed their strength dry. Leave nothing standing.", "ROAR" },
      },
      jovial = {
        { "say", "Time to hand out party favors, {pal} - one fresh hex for every troublemaker!", "ROAR" },
        { "emote", "grins brightly as crackling green-violet tendrils dart off the fingertips. \"Share and share alike, folks!\"" },
      },
      spiritual = {
        { "emote", "calls down a solemn, draining hex with steady eyes. \"By {spirits}, let their malice turn heavy and wither away.\"" },
        { "say", "Stand firm, {pal}! Their cruelty will rot beneath its own weight." },
      },
    },
    victory = {
      honorable = {
        { "emote", "closes the hex-book as the draining threads dissolve cleanly. \"Their strength gave out before ours, {pal}. Well fought.\"", "CHEER" },
        { "say", "Patience and steady pressure carried the field. Well done, friends." },
      },
      boisterous = {
        { "say", "Drained 'em dry and bagged a fresh shard! That is how affliction wins a brawl, {pal}!", "CHEER" },
        { "emote", "tosses a freshly filled soul shard into the air and catches it with a grin. \"Slow, steady, and completely devastating!\"" },
      },
      mystic = {
        { "emote", "watches the last threads of decay lift like autumn mist. \"Their tally closed to the exact breath.\"" },
        { "say", "Nothing endures forever once the blight takes hold. The ground is quiet." },
      },
      cunning = {
        { "say", "Half of them fell over before I even finished my second curse. Lovely work, {pal}." },
        { "emote", "tucks a gleaming soul shard into a pouch with a satisfied smirk. \"All profit, zero sweat.\"" },
      },
      grim = {
        { "emote", "stows the fresh shard and glances down the road. \"Drained. Next.\"" },
        { "say", "They rotted where they stood. Move on." },
      },
      jovial = {
        { "emote", "clinks two soul shards together cheerfully and laughs. \"Clean sweep, {pal}! Everybody still feeling lively?\"", "CHEER" },
        { "say", "Victory, {pal}! Amazing what a few well-placed hexes and good friends can do!" },
      },
      spiritual = {
        { "say", "Give thanks to {spirits} that our vigor endures while theirs faded, {pal}.", "CHEER" },
        { "emote", "bows quietly as the dark wisps clear from the air. \"Peace returns to this soil.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Step forward and see how long your pride lasts under my hexes!", "ROAR" },
      },
      boisterous = {
        { "emote", "holds up a glowing shard and bellows with glee. \"Come on over - I have a brand-new curse with your initials on it!\"", "ROAR" },
      },
      mystic = {
        { "say", "You already look paler than you did a moment ago." },
      },
      cunning = {
        { "emote", "taps a dark quill against a tiny leather ledger and smiles. \"Go ahead and swing - you are already losing on the clock.\"" },
      },
      grim = {
        { "say", "Keep walking. You will collapse before you reach me." },
      },
      jovial = {
        { "emote", "waggles crooked fingers wreathed in green mist. \"Careful now - one touch and you will feel like Monday morning!\"" },
      },
      spiritual = {
        { "say", "Your arrogance is already rotting from within; step back while you still can." },
      },
    },
    group = {
      honorable = {
        { "say", "My hexes will sap every foe who dares threaten this company, {pal}. Lead on." },
      },
      boisterous = {
        { "emote", "shakes a pouch of clinking soul shards with a big grin. \"Your curse-master is reporting for duty, {pal}! Let us roll!\"" },
      },
      mystic = {
        { "say", "Slow decay softens the hardest shell for brave allies. I walk beside you, {pal}." },
      },
      cunning = {
        { "emote", "checks a neat row of glowing shards and nods. \"You pull them together, {pal}, and I will quietly drain the whole room.\"" },
      },
      grim = {
        { "say", "Keep them upright long enough for my curses to bite. We will win." },
      },
      jovial = {
        { "emote", "beams at the party while tucking away a dark grimoire. \"Count me in, {pal}! Plenty of curses for foes and healthstones for friends!\"" },
      },
      spiritual = {
        { "say", "May {spirits} keep our company vigorous while our enemies wither, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "closes the curse-ledger and sets down a canteen with a calm nod. \"Take a breather, {pal}. Rest restores what the road drains.\"" },
        { "say", "Pause and sip at your leisure, {pal}. No rush while everyone regains their vigor." },
      },
      boisterous = {
        { "say", "Hexes on hold for five, {pal}! Sit down, grab a drink, and stretch your legs!" },
        { "emote", "flops back onto a bedroll, tossing a soul shard lazily up and down. \"Even a curse-slinger loves a good picnic break!\"" },
      },
      mystic = {
        { "emote", "sets the dark quill aside and breathes in cool air. \"What is spent must be refilled, {pal}. Rest gently.\"" },
        { "say", "Take a quiet pause, {pal}. Let your strength gather back unhurried." },
      },
      cunning = {
        { "say", "Drink up while I tap a little life back into my mana pool - no sense rushing dry, {pal}." },
        { "emote", "leans back comfortably with a flask and a wry grin. \"Five peaceful minutes. Zero curses.\"" },
      },
      grim = {
        { "emote", "slips the grimoire shut and uncorks a flask. \"Drink up. Rest while the air is clean.\"" },
        { "say", "Take five and patch up. I will keep my hexes quiet till you are ready." },
      },
      jovial = {
        { "emote", "pulls out a cup and smiles warmly at the resting party. \"Break time, {pal}! Guaranteed curse-free refreshments right here!\"" },
        { "say", "Kick back and relax, {pal}! Fresh drinks and easy chatter before we head back out!" },
      },
      spiritual = {
        { "say", "Rest well, {pal}. May {spirits} pour fresh vitality into every tired soul here." },
        { "emote", "sits quietly over a warm mug, hands steady and calm. \"Take your ease, friends. All haste can wait.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "lifts a gleaming soul shard in a respectful salute. \"Well earned, {pal}. Persistence pays richly.\"", "CHEER" },
      },
      boisterous = {
        { "say", "Sweet victory, {pal}! Not a curse in sight can dim a triumph like that!", "CHEER" },
      },
      mystic = {
        { "say", "What patience sows, fortune harvests. Well earned, {pal}." },
      },
      cunning = {
        { "emote", "tips the dark ledger toward the room with a sly grin. \"Nicely done, {pal}. Pure profit.\"" },
      },
      grim = {
        { "say", "Hard won. You earned it." },
      },
      jovial = {
        { "emote", "claps enthusiastically with a warm grin. \"Congratulations, {pal}! Nothing gloomy about that win!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your bright reward, {pal}! Truly well deserved.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "My body yields for a moment, {pal}, yet my hexes still gnaw at our foes." },
      },
      boisterous = {
        { "emote", "mutters from the dirt as a purple wisp curls away. \"Ha! Jokes on them - my curses are still ticking!\"" },
      },
      mystic = {
        { "say", "The siphon reverses for a breath, yet the ledger never forgets its debts." },
      },
      cunning = {
        { "emote", "sighs dryly from the ground. \"Life-tapped one time too many. Classic.\"" },
      },
      grim = {
        { "say", "Down. Watch them drop to the hexes anyway." },
      },
      jovial = {
        { "say", "Well, I drained myself right onto the floor that time, {pal}!" },
      },
      spiritual = {
        { "emote", "lets a quiet breath slip into the dusk. \"Into the keeping of {spirits} until I rise whole.\"" },
      },
    },
  },

  demonology = {
    hello = {
      honorable = {
        { "emote", "checks the iron clasp on a chained grimoire and inclines the head. \"Well met, {pal}. Every fiend under my seal obeys strictly.\"", "WAVE" },
        { "say", "Greetings, {pal}. Bound power is safest in disciplined hands." },
      },
      boisterous = {
        { "emote", "slaps a heavy brass-bound grimoire with a booming laugh. \"Well met, {pal}! Do not mind the growling from the portal - they are housebroken!\"", "WAVE" },
        { "say", "Ha! Good to see you, {pal}! I brought a whole nether retinue and plenty of chains!" },
      },
      mystic = {
        { "emote", "traces a binding circle lightly in the dust with one boot. \"Greetings, {pal}. The Twisting Nether stirs whenever bold company meets.\"" },
        { "say", "Well met. Many worlds answer when the right contract is spoken." },
      },
      cunning = {
        { "emote", "taps a neat wax seal on a demonic contract and smirks. \"Hello, {pal}. Always read the fine print - my servants certainly wish they had.\"", "WAVE" },
        { "say", "Greetings, {pal}. Why do the heavy lifting yourself when the Nether offers cheap labor?" },
      },
      grim = {
        { "emote", "tightens a charred chain-link around the wrist and nods once. \"Greetings. Keep your fingers clear of the summons.\"" },
        { "say", "Well met. The pack is leashed and watching." },
      },
      jovial = {
        { "emote", "waves enthusiastically while adjusting a jingling collar-charm on the belt. \"Hello, {pal}! Me and my horned helpers are glad to see you!\"", "WAVE" },
        { "say", "Good to see you, {pal}! Nothing makes travel livelier than a trusty pack of nether buddies!" },
      },
      spiritual = {
        { "emote", "bows steadily over a sealed summoning tome. \"Peace to you, {pal}. By {spirits}, even wild nether forces bow to righteous order.\"", "WAVE" },
        { "say", "Greetings, {pal}. May {spirits} keep our resolve stronger than any pact we bind." },
      },
    },
    bye = {
      honorable = {
        { "emote", "latches the iron-bound grimoire shut with a firm nod. \"{Farewell}, {pal}. May your allies stand as loyal as iron.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Gotta walk the nether pack, {pal}! See you at the next brawl!", "WAVE" },
      },
      mystic = {
        { "emote", "closes a faint crimson rift with a single sweeping gesture. \"The gate shuts for now, {pal}, yet the bond remains.\"" },
      },
      cunning = {
        { "say", "Catch you later, {pal}. Never sign anything in red ink while I am away.", "WAVE" },
      },
      grim = {
        { "emote", "tugs the binding chains snug and walks down the road. \"{Farewell}.\"" },
      },
      jovial = {
        { "emote", "waves cheerfully as a tiny spark winks off the brass grimoire. \"See you soon, {pal} - me and the pack will save you a seat!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} keep your heart steadfast on every path.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold the line, {pal}! Unleash the bound legion and drive them back!", "ROAR" },
        { "emote", "flings open the iron-clasped grimoire as crimson binding rings flare around the wrist. \"To the front - obey the pact!\"" },
      },
      boisterous = {
        { "say", "{Warcry} Sic 'em, pack! Show these fools what a real demonic retinue looks like!", "ROAR" },
        { "emote", "laughs triumphantly as heavy nether chains rattle with crimson light. \"More horns! More claws! Charge!\"" },
      },
      mystic = {
        { "emote", "speaks a binding command in {tongue} as the air hums with deep planar resonance. \"The contract is called due.\"" },
        { "say", "They face not one caster, but the weight of the Twisting Nether." },
      },
      cunning = {
        { "say", "Let the summoned muscle take the first punch while we pick our favorite angle." },
        { "emote", "snaps two fingers with a cool smirk, slackening an unseen tether. \"Go earn your keep, servant.\"" },
      },
      grim = {
        { "emote", "cracks the heavy grimoire open and points straight ahead. \"Off the leash. Tear through them.\"" },
        { "say", "Send the fiends in first. Leave none standing.", "ROAR" },
      },
      jovial = {
        { "say", "Alright team, {pal} - time to let the horned helpers stretch their legs!", "ROAR" },
        { "emote", "grins brightly while pointing the staff forward. \"Go say hello to the troublemakers, pal!\"" },
      },
      spiritual = {
        { "emote", "commands the bound spirit forward with unwavering poise. \"By {spirits}, let even the wild Nether serve to guard our kin!\"" },
        { "say", "Stand firm, {pal}! Our will commands the pact, and our bond will not break." },
      },
    },
    victory = {
      honorable = {
        { "emote", "calls the bound retinue back to heel and bows to the company. \"Well fought, {pal}. Discipline commands victory.\"", "CHEER" },
        { "say", "Every link in our chain held true. Honor to the whole company." },
      },
      boisterous = {
        { "say", "Crushed 'em flat! Good job, crew - somebody toss my summon a fresh shard!", "CHEER" },
        { "emote", "slaps the brass-bound grimoire shut with a booming laugh. \"Nobody messes with our pack and walks away!\"" },
      },
      mystic = {
        { "emote", "draws the crimson binding threads quietly back into the palm. \"The pact is satisfied, and the air grows still.\"" },
        { "say", "Mastery over the unruly brings calm to the field." },
      },
      cunning = {
        { "say", "Hardly even scuffed my boots - that is the beauty of delegating to the Nether, {pal}." },
        { "emote", "dusts off the grimoire cover with a smug smile. \"Best contract I ever signed.\"" },
      },
      grim = {
        { "emote", "reels the binding tether tight and checks the perimeter. \"Leashed and settled. Move.\"" },
        { "say", "The pack fed well. Keep marching." },
      },
      jovial = {
        { "emote", "pats the heavy grimoire proudly and beams at the party. \"Way to go, {pal}! Best squad on either side of the portal!\"", "CHEER" },
        { "say", "We did it, {pal}! Teamwork, muscle, and only a little bit of growling!" },
      },
      spiritual = {
        { "say", "Thanks to {spirits} for steadfast hearts and unbroken command, {pal}.", "CHEER" },
        { "emote", "clasps both hands calmly over the closed tome. \"Order holds, and peace returns.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Face my bound vanguard first, if you think yourself worthy!", "ROAR" },
      },
      boisterous = {
        { "emote", "jingles a ring of glowing nether chains with a wicked grin. \"Careful - my servants bite harder than I do!\"", "ROAR" },
      },
      mystic = {
        { "say", "You stare at me, yet forget what stands bound at my heel." },
      },
      cunning = {
        { "emote", "waves a rolled parchment contract mockingly. \"Sign right here - I am always looking for new minions.\"" },
      },
      grim = {
        { "say", "Step closer and I will drop the leash." },
      },
      jovial = {
        { "emote", "points down toward the boots with a cheerful grin. \"Careful, tough guy - my helper has not had lunch yet!\"" },
      },
      spiritual = {
        { "say", "Stand down before you test the weight of chains stronger than your pride." },
      },
    },
    group = {
      honorable = {
        { "say", "Both my craft and my bound vanguard stand ready to shield this company, {pal}." },
      },
      boisterous = {
        { "emote", "hoists the iron-bound grimoire high with a laugh. \"Good news, {pal} - you hired one caster and got a bonus bodyguard free!\"" },
      },
      mystic = {
        { "say", "A disciplined summoner brings many hands to one road. I walk with you, {pal}." },
      },
      cunning = {
        { "emote", "adjusts a neat ring of binding keys and smiles. \"Smart invite, {pal}. Extra muscle, zero extra share of the loot.\"" },
      },
      grim = {
        { "say", "My servants hold the front; we clean up the rest." },
      },
      jovial = {
        { "emote", "beams brightly while patting the summoning tome. \"Count us in, {pal}! Two for the price of one and happy to help!\"" },
      },
      spiritual = {
        { "say", "May {spirits} guide our company and keep every bound strength in true service, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "signals the summoned retinue to stand quietly at ease and sets down a pack. \"Take a breather, {pal}. Even bound servants rest between marches.\"" },
        { "say", "Pause and drink deeply, {pal}. My pack will keep quiet watch while we recover." },
      },
      boisterous = {
        { "say", "Take five, {pal}! Time to feed the pack, refill our mugs, and kick our boots up!" },
        { "emote", "stretches out comfortably beside the brass-bound tome. \"Good boy - sit, stay, and let the party drink in peace!\"" },
      },
      mystic = {
        { "emote", "loosens the glowing binding threads until they hum softly like a lullaby. \"Rest a while, {pal}. Quiet contracts hold longest.\"" },
        { "say", "Drink slowly and catch your breath, {pal}. The Nether is in no hurry." },
      },
      cunning = {
        { "say", "Grab a drink while my servant stands sentry, {pal}. Free lookout duty is the best perk." },
        { "emote", "leans back comfortably with a flask and flips through neat contract margins. \"No rush at all.\"" },
      },
      grim = {
        { "emote", "plants the tome beside a pack and uncorks a canteen. \"Break. The summon watches the trail.\"" },
        { "say", "Drink up and catch your breath. We march when everyone is steady." },
      },
      jovial = {
        { "emote", "unwraps a snack with a cheerful grin. \"Break time, {pal}! Sit back, sip slow, and enjoy the free guard-demon!\"" },
        { "say", "Time to unwind for a few minutes, {pal}! Fresh drinks all around and nobody pulls until we are ready!" },
      },
      spiritual = {
        { "say", "Rest gently, {pal}. May {spirits} renew our minds and keep our camp peaceful." },
        { "emote", "folds both hands calmly over a warm cup as the binding sigils dim. \"Take your ease, friends. All is quiet.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "raises a firm salute over the iron-bound grimoire. \"Well earned, {pal}. A commanding achievement.\"", "CHEER" },
      },
      boisterous = {
        { "say", "What a win, {pal}! Even the Twisting Nether is roaring applause for that one!", "CHEER" },
      },
      mystic = {
        { "say", "True mastery draws worthy rewards from across any veil. Well earned, {pal}." },
      },
      cunning = {
        { "emote", "taps the wax seal on a scroll with an approving grin. \"Splendid deal, {pal}. Well played.\"" },
      },
      grim = {
        { "say", "Earned it cleanly. Good work." },
      },
      jovial = {
        { "emote", "cheers warmly while giving the grimoire a happy pat. \"Congratulations, {pal}! Me and the pack are thrilled for you!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} bless your bright reward, {pal}! Well deserved in every way.", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The link snapped before my will did, {pal}. Hold the line until I return." },
      },
      boisterous = {
        { "emote", "groans from the dirt as a faint crimson chain dissolves. \"Hey! My contract specifically covered bodyguard duty!\"" },
      },
      mystic = {
        { "say", "When the summoner falls, the gate closes only for a breath." },
      },
      cunning = {
        { "emote", "mutters wryly from the floor. \"Should have checked the soul-link clause twice.\"" },
      },
      grim = {
        { "say", "Tether broken. Finish them before the pack scatters." },
      },
      jovial = {
        { "say", "Whoa - looks like my minion owes me a refund on that bodyguard pact, {pal}!" },
      },
      spiritual = {
        { "emote", "releases the last crimson spark quietly upward. \"Into the care of {spirits} until I stand again.\"" },
      },
    },
  },

  destruction = {
    hello = {
      honorable = {
        { "emote", "stills a fierce emerald-gold spark between two fingers and nods respectfully. \"Well met, {pal}. Chaos serves honor when held on a tight rein.\"", "WAVE" },
        { "say", "Greetings, {pal}. Better to have controlled ruin at your side than across the field." },
      },
      boisterous = {
        { "emote", "snaps both gauntlets together in a crackling flash of green-gold brimstone. \"Look out, {pal} - chaos just kicked the door open!\"", "WAVE" },
        { "say", "Ha! Well met, {pal}! Smell that sulfur? Means today is going to be LOUD!" },
      },
      mystic = {
        { "emote", "watches a tiny bead of fel-gold flame hover unblinking above one palm. \"Greetings, {pal}. Ruin sleeps lightly where destiny gathers.\"" },
        { "say", "Well met. Every mountain remembers the thunder that cracked it." },
      },
      cunning = {
        { "emote", "flicks a vivid green cinder off the thumbnail with a razor smirk. \"Hello, {pal}. Need something blown cleanly off the map?\"", "WAVE" },
        { "say", "Greetings, {pal}. Subtlety has its place, right up until brimstone solves it faster." },
      },
      grim = {
        { "emote", "rubs faint sulfur dust from the cuffs and gives a short nod. \"Greetings. Stand behind me when the sparks start.\"" },
        { "say", "Well met. Keep clear of the blast radius." },
      },
      jovial = {
        { "emote", "tosses a playful little emerald-gold spark from hand to hand and beams. \"Hello, {pal}! Brought some lively fireworks for the road!\"", "WAVE" },
        { "say", "Good to see you, {pal}! Nothing perks up a dull trail like crackling sparks and a big grin!" },
      },
      spiritual = {
        { "emote", "bows with a quiet hand over a faintly glowing ember of fel-gold. \"Peace to you, {pal}. May {spirits} keep our fiercest fire turned only on injustice.\"", "WAVE" },
        { "say", "Greetings, {pal}. Even thunderous ruin bows when {spirits} steady the hand." },
      },
    },
    bye = {
      honorable = {
        { "emote", "clenches a fist to snuff the green-gold sparks cleanly. \"{Farewell}, {pal}. May your road hold firm beneath you.\"", "WAVE" },
      },
      boisterous = {
        { "say", "Catch you at the next crater, {pal}! Try not to blow everything up without me!", "WAVE" },
      },
      mystic = {
        { "emote", "lets a thin ribbon of sulfur smoke curl into the breeze. \"Thunder passes, {pal}, until the sky calls it back.\"" },
      },
      cunning = {
        { "say", "See you around, {pal}. Leave something intact for me to detonate next time.", "WAVE" },
      },
      grim = {
        { "emote", "brushes dark ash off the coat and turns away. \"{Farewell}. Watch the scorch marks.\"" },
      },
      jovial = {
        { "emote", "pops a bright green-gold spark overhead like a cheeky salute. \"See you soon, {pal}!\"", "WAVE" },
      },
      spiritual = {
        { "say", "{Farewell}, {pal}. May {spirits} grant you calm skies after every storm.", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand clear of the front, {pal}! Let shattering chaos flame break their line!", "ROAR" },
        { "emote", "plants both boots as fierce green-gold brimstone roars around the forearms. \"End their advance in one stroke!\"" },
      },
      boisterous = {
        { "say", "{Warcry} Duck and cover, {pal} - brimstone rain is open for business!", "ROAR" },
        { "emote", "roars with laughter as twin globes of crackling chaos fire blaze in both fists. \"Let us leave a smoking crater!\"" },
      },
      mystic = {
        { "emote", "speaks two sharp words in {tongue} as the air smells suddenly of sulfur and thunder. \"What stands in arrogance shatters fastest.\"" },
        { "say", "The spark catches. Let cataclysm answer their hubris." },
      },
      cunning = {
        { "say", "Why spend ten minutes dueling when one massive blast settles the argument?" },
        { "emote", "lines up a searing bolt of emerald-gold fire with a wicked wink. \"Blink and you will miss them.\"" },
      },
      grim = {
        { "emote", "wraps both hands in blistering chaos flame without flinching. \"Turn them to ash.\"" },
        { "say", "Step aside. Nothing survives this blast.", "ROAR" },
      },
      jovial = {
        { "say", "Hold onto your hats, {pal}! Time for the grand green-and-gold finale!", "ROAR" },
        { "emote", "grins from ear to ear as snapping sulfur sparks dance around the staff. \"Boom coming right up!\"" },
      },
      spiritual = {
        { "emote", "draws a fierce, steady crest of emerald-gold flame skyward. \"By {spirits}, let swift thunder scatter their cruelty!\"" },
        { "say", "Stand bold, {pal}! May {spirits} aim our ruin straight at those who threaten our folk." },
      },
    },
    victory = {
      honorable = {
        { "emote", "releases the last crackling sparks and bows to the company. \"Swift and decisive, {pal}. The ground is ours.\"", "CHEER" },
        { "say", "Nothing left to threaten our road. Honor to every ally who fought beside me." },
      },
      boisterous = {
        { "say", "KABOOM! Smoking boots and grinning heroes - my favorite kind of ending, {pal}!", "CHEER" },
        { "emote", "blows sulfur smoke off glowing knuckles with a huge laugh. \"Did you see that blast radius?!\"" },
      },
      mystic = {
        { "emote", "watches faint green-gold cinders drift upward into quiet air. \"The thunder spoke, and the field fell silent.\"" },
        { "say", "Ruin has done its work. Calm returns to the scorched stone." },
      },
      cunning = {
        { "say", "Fast, loud, and thoroughly settled. Hard to argue with results like that, {pal}." },
        { "emote", "flicks a stray bit of ash from one lapel with a pleased smirk. \"Nothing left to complain.\"" },
      },
      grim = {
        { "emote", "steps cleanly past a smoldering scorch mark and scans ahead. \"Cinders. Next.\"" },
        { "say", "Reduced to ash. Keep moving." },
      },
      jovial = {
        { "emote", "sets off a tiny celebratory pop of green-gold sparkles overhead and laughs. \"Boom goes the victory, {pal}! Great job everybody!\"", "CHEER" },
        { "say", "What a show, {pal}! Big sparks, bigger win, and all our cloaks still attached!" },
      },
      spiritual = {
        { "say", "Thanks to {spirits} for swift deliverance, {pal}. The storm quiets at last.", "CHEER" },
        { "emote", "bows calmly as the fierce emerald-gold glow fades into warm air. \"Peace returns to our path.\"" },
      },
    },
    taunt = {
      honorable = {
        { "say", "Step into the blast and test your steel against living ruin!", "ROAR" },
      },
      boisterous = {
        { "emote", "cracks twin fists of roaring green-gold flame together and grins. \"Come on! Let us see how fast your boots smoke!\"", "ROAR" },
      },
      mystic = {
        { "say", "You stand on dry powder and wave a torch at me." },
      },
      cunning = {
        { "emote", "smiles darkly as a bright sulfur spark spins over one fingertip. \"Big shield. Shame chaos fire goes right through it.\"" },
      },
      grim = {
        { "say", "Keep talking. You are five seconds from being a crater." },
      },
      jovial = {
        { "emote", "waves a crackling green-gold hand cheerfully. \"Careful now - one snap and your eyebrows join the next county!\"" },
      },
      spiritual = {
        { "say", "Step back before thunder answers your boasts." },
      },
    },
    group = {
      honorable = {
        { "say", "My shattering blasts stand ready to clear any obstacle before this company, {pal}." },
      },
      boisterous = {
        { "emote", "claps both hands in a lively flash of green-gold sparks. \"Your heavy artillery has arrived, {pal} - point me at the big ones!\"" },
      },
      mystic = {
        { "say", "Swift ruin opens sealed doors for brave allies. I march with you, {pal}." },
      },
      cunning = {
        { "emote", "cracks the knuckles with a faint whiff of brimstone. \"You hold them still for three seconds, {pal} - I will handle the explosion.\"" },
      },
      grim = {
        { "say", "Give me a clean target and watch it vanish in sparks." },
      },
      jovial = {
        { "emote", "grins brightly as tiny emerald sparks pop harmlessly on one sleeve. \"Count me in, {pal}! Big booms and good cheer guaranteed!\"" },
      },
      spiritual = {
        { "say", "May {spirits} direct our strength wisely and keep this company unbroken, {pal}." },
      },
    },
    rest = {
      honorable = {
        { "emote", "banks the green-gold sparks down to calm air and lowers the staff. \"Take a peaceful breather, {pal}. Even thunder rests between storms.\"" },
        { "say", "Pause and drink deeply, {pal}. No fireworks until everyone is refreshed and ready." },
      },
      boisterous = {
        { "say", "Cooling the cannons for five, {pal}! Grab a cold drink and give your ears a rest!" },
        { "emote", "stretches out comfortably with a flask as faint wisps of sulfur clear away. \"Even demolition experts love a cozy break!\"" },
      },
      mystic = {
        { "emote", "sits quietly as the last emerald sparks fade to stillness. \"Pause in the calm after thunder, {pal}. Drink and recover.\"" },
        { "say", "Let the heat ebb and your breathing settle, {pal}. There is no rush." },
      },
      cunning = {
        { "say", "Big blasts burn big mana, {pal}. Grab a drink and relax while I top the tank back up." },
        { "emote", "leans back smoothly with a canteen and a relaxed grin. \"Take five. Plenty of brimstone left for later.\"" },
      },
      grim = {
        { "emote", "lets the gauntlets cool and uncorks a flask. \"Mana break. Sit down.\"" },
        { "say", "Drink while the smoke clears. Stay sharp." },
      },
      jovial = {
        { "emote", "sets the staff aside and smiles warmly at the resting group. \"Break time, {pal}! Quiet camp, full cups, zero accidental explosions!\"" },
        { "say", "Kick back and relax, {pal}! Best part of a big blast is kicking your feet up right after!" },
      },
      spiritual = {
        { "say", "Rest gently in calm air, {pal}. May {spirits} cool our hands and restore our vigor." },
        { "emote", "clasps both hands serenely over a warm mug. \"Take your ease, friends. Peace holds this camp.\"" },
      },
    },
    grats = {
      honorable = {
        { "emote", "raises a vivid green-gold spark in proud salute. \"An explosive triumph, {pal}! Well earned.\"", "CHEER" },
      },
      boisterous = {
        { "say", "BLOW THE ROOF OFF, {pal}! Now THAT is a victory worth cheering!", "CHEER" },
      },
      mystic = {
        { "say", "Like lightning finding its peak, your hour arrived cleanly. Well earned, {pal}." },
      },
      cunning = {
        { "emote", "snaps a sharp emerald spark in crisp applause. \"Spectacular finish, {pal}. Nicely done.\"" },
      },
      grim = {
        { "say", "Clean hit. You earned it." },
      },
      jovial = {
        { "emote", "launches a festive little shower of harmless green-gold sparkles overhead. \"Congratulations, {pal}! What a blast!\"", "CHEER" },
      },
      spiritual = {
        { "say", "May {spirits} crown your bright triumph with lasting joy, {pal}!", "CHEER" },
      },
    },
    death = {
      honorable = {
        { "say", "The blast took me down, {pal}, yet our fire still burns on this field." },
      },
      boisterous = {
        { "emote", "coughs a puff of green smoke from the floor. \"Okay, fine - maybe I pulled a LITTLE too much threat on that crit!\"" },
      },
      mystic = {
        { "say", "Thunder falls silent for a heartbeat before the next bolt gathers." },
      },
      cunning = {
        { "emote", "sighs wryly from the scorched dirt. \"Biggest crit of the night, and the mob noticed immediately.\"" },
      },
      grim = {
        { "say", "Dropped. Finish burning them down." },
      },
      jovial = {
        { "say", "Boom! Went out in a blaze of green sparkles that time, {pal}!" },
      },
      spiritual = {
        { "emote", "lets one quiet emerald cinder lift skyward. \"Into the care of {spirits} until I rise again.\"" },
      },
    },
  },
}

return SL
