-- FantasyForce RP lines, spec flair: everyday world lines tuned to a character's active talent specialization
-- (and secondary spec for hybrid builds), mixed into shared situations by RpVoices.lua (withSpec). Plain Lua 5.1
-- data with no game API calls.
--
-- SL.SPEC_LINES[CLASS][spec][situation][voice] = { { "say" or "emote", text, anim }, ... }
--   CLASS      UnitClass file token ("MAGE", "PRIEST", "WARLOCK", ...).
--   spec       lowercase canonical spec key ("arcane", "fire", "frost", "discipline", "holy", "shadow",
--              "affliction", "demonology", "destruction", ...).
--   situation  shared situation key (hello, bye, fight, victory, taunt, group, rest, grats, death).
--   voice      one of RpVoices.VOICES (honorable, boisterous, mystic, cunning, grim, jovial, spiritual,
--              explorer, refined, eccentric, zealous, grizzled, humble).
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

-- ------------------------------------------ MAGE: 6 additional voices (v46) --
addSpecVoices("MAGE", "arcane", {
  hello = {
    explorer = {
      { "emote", "checks a pocket compass whose needle points straight at a shimmering violet node. \"Well met, {pal}! The ley lines out here are buzzing!\"", "WAVE" },
      { "say", "Greetings, {pal}! I just charted three fresh mana currents along this ridge!" },
    },
    refined = {
      { "emote", "adjusts a spotless cuff as pale violet sigils settle in tidy symmetry. \"Good day, {pal}. Precision is such a rare pleasure.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Unrefined spellwork is dreadful; pure arcane craft is civilized." },
    },
    eccentric = {
      { "emote", "pokes a floating violet dodecahedron that chimes back in surprise. \"Oh! Hello, {pal}! Did you hear that rune hum in B-flat?\"", "WAVE" },
      { "say", "Greetings, {pal}! My theory on folding space just turned my tea cup inside out!" },
    },
    zealous = {
      { "emote", "raises a staff crowned with bright violet geometry in fierce salute. \"Hail, {pal}! Pure arcane mastery bows to no lesser force!\"", "WAVE" },
      { "say", "Stand proud, {pal}! The highest discipline of the ley lines marches with us today!" },
    },
    grizzled = {
      { "emote", "snuffs a crackling violet spark between calloused fingertips and grunts. \"Still kicking, {pal}? Good. Keep your wards tight.\"", "WAVE" },
      { "say", "Morning, {pal}. Do not stand behind me when I channel missiles - learned that the hard way." },
    },
    humble = {
      { "emote", "offers a warm nod as gentle violet motes drift quietly from the sleeves. \"Hello, {pal}. I am glad my spells can help today.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I still have much to learn from the ley lines, yet I will do my best." },
    },
  },
  bye = {
    explorer = {
      { "say", "Off to map the next ley nexus, {pal}! Save a spot on the trail for me!", "WAVE" },
    },
    refined = {
      { "emote", "inclines the chin with effortless poise as a violet glyph fades. \"{Farewell}, {pal}. Do try to keep things orderly.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Must dash, {pal} - my pocket dimension is rattling and I forgot which rune locks it!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! Carry the banner of pure arcane clarity into every dark corner!", "WAVE" },
    },
    grizzled = {
      { "emote", "taps the staff butt twice against the stone and turns off. \"Watch your flanks, kid. Keep your mana dry.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for letting me walk beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Field test time, {pal}! Let us see how these foes handle a live arcane surge!", "ROAR" },
      { "emote", "flips open a dog-eared ley-chart with one hand while weaving violet bolts with the other. \"Taking notes as we strike!\"" },
    },
    refined = {
      { "say", "How dreadfully uncivilized. Allow me to dismantle their posture with pure geometry." },
      { "emote", "lifts two gloved fingers as razor-neat amethyst sigils lock onto the foe. \"Do hold still; messy spells ruin the trim.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, fresh test subjects! Let us see what happens if I stack five runes sideways!", "ROAR" },
      { "emote", "giggles breathlessly as erratic violet rings orbit faster and faster. \"Hypothesis one: they will vanish very loudly!\"" },
    },
    zealous = {
      { "say", "Tremble before pure arcane supremacy! Every ward shatters before our will!", "ROAR" },
      { "emote", "channels a blinding lattice of violet power with fierce, unblinking conviction. \"Unmake the unworthy!\"" },
    },
    grizzled = {
      { "say", "Eyes up, lock your wards, and cut them down on my count!", "ROAR" },
      { "emote", "plants battered boots firmly and winds up a tight salvo of violet missiles. \"Seen tougher. Folded tougher.\"" },
    },
    humble = {
      { "say", "Stay behind my wards if you need cover, {pal} - I will try to counter their spells!" },
      { "emote", "steadies both hands around a soft violet focus and steps up beside the party. \"I will not let you down.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "scribbles a quick margin note while violet sparks fade on the staff tip. \"Incredible data, {pal}! That arcane burst held clean!\"", "CHEER" },
      { "say", "What a field run, {pal}! Marking this ridge as officially cleared!" },
    },
    refined = {
      { "say", "Immaculate. Not a speck of dust on the robe, and the math worked out to the decimal.", "CHEER" },
      { "emote", "smooths one sleeve with dry satisfaction as the last amethyst sigil dissolves. \"Elegance always collects the final word.\"" },
    },
    eccentric = {
      { "say", "Eureka! Did you see how the fifth bolt bounced?! I have to name that effect!", "CHEER" },
      { "emote", "claps rapidly while tiny purple triangles spin around the hat brim. \"Magnificent! Nobody even turned into a teapot!\"" },
    },
    zealous = {
      { "say", "Triumph for pure intellect and unyielding arcane order! None could withstand us!", "CHEER" },
      { "emote", "lifts the staff skyward in a crisp burst of violet radiance. \"So falls every obstacle to mastery!\"" },
    },
    grizzled = {
      { "emote", "checks the party's bruises before letting the violet sheen fade from the knuckles. \"Clean work. Everybody still has all ten fingers?\"" },
      { "say", "Still standing, mana half-full, foes flat on the floor. Good shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "You all did the real heavy lifting, {pal} - I am just happy my missiles helped.", "CHEER" },
      { "emote", "lets out a relieved smile and bows gratefully to the group. \"Thank goodness everyone came through safe.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "points a brass spyglass right at the enemy and grins. \"Step closer! I want a clearer reading of your terrible footwork!\"", "ROAR" },
    },
    refined = {
      { "say", "My word, what a clumsy stance. Shall I blink behind you and correct it?" },
    },
    eccentric = {
      { "emote", "waggles glowing violet fingers eagerly. \"Ooh, stand still - I want to test if sheep wool conducts mana!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step forth, fool, and watch pure arcane might strip your arrogance to dust!", "ROAR" },
    },
    grizzled = {
      { "say", "Come on then. I have countered uglier casters than you before breakfast.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly in front of a wounded ally with a trembling but firm violet ward. \"Please look at me instead of my friends.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I brought ley-maps, counterspells, and plenty of curiosity!" },
    },
    refined = {
      { "emote", "gives the party a gracious, appraising nod. \"A promising ensemble. I shall provide the intellectual polish.\"" },
    },
    eccentric = {
      { "say", "Oh, a group expedition! Do not mind if my spare runes follow you around - they are friendly!" },
    },
    zealous = {
      { "say", "I pledge every spark of pure arcane discipline to our crusade, {pal}! Onward!" },
    },
    grizzled = {
      { "emote", "falls into step at the rear flank, staff slung easy. \"I will watch the casters and peel the strays. Let us move.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will keep the intellect buffs fresh and stay out of trouble." },
    },
  },
  rest = {
    explorer = {
      { "emote", "spreads a weathered ley-map across one knee and uncorks a canteen. \"Quick breather, {pal} - let me log these resonance readings.\"" },
      { "say", "Good spot for a field pause, {pal}! Drink up while I top off my mana pool." },
    },
    refined = {
      { "emote", "sits with impeccable posture, sipping chilled water as violet rings dim. \"A brief intermission, {pal}. Haste is terribly gauche.\"" },
      { "say", "Do take a civilized pause, {pal}. One should never cast exquisite spells on an empty goblet." },
    },
    eccentric = {
      { "emote", "scribbles furiously in the dirt with a glowing finger while chewing a biscuit. \"Break time! Wait - carry the seven, fold the mana!\"" },
      { "say", "Pause a tick, {pal}! My spellbook is arguing with my flask and I need a sip to mediate!" },
    },
    zealous = {
      { "say", "Reclaim your focus, {pal}! Even the fiercest conduit of the arcane must draw breath before the next charge!" },
      { "emote", "kneels upright, eyes closed, pulling steady violet currents back into the core. \"A brief vigil, then we press on!\"" },
    },
    grizzled = {
      { "emote", "drops onto a crate and tosses a spare water flask toward the group. \"Sit down, drink up. Dead mages do not cast.\"" },
      { "say", "Two minutes to refill mana and tighten boots, {pal}. No heroes while dry." },
    },
    humble = {
      { "emote", "quietly passes out cool conjured drinks before sitting on the edge of the circle. \"Please rest as long as you need, {pal}.\"" },
      { "say", "Take your time catching your breath, {pal}. I am happy to wait while everyone drinks." },
    },
  },
  grats = {
    explorer = {
      { "say", "What a milestone, {pal}! That goes straight onto the front page of my field journal!", "CHEER" },
    },
    refined = {
      { "emote", "offers a crisp, approving tilt of the chin. \"Bravely achieved, {pal}. Truly a result of distinction.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Splendid news, {pal}! My measuring runes just spun three full circles in celebration!", "CHEER" },
    },
    zealous = {
      { "say", "Glorious achievement, {pal}! May your triumphs ring like crystal across {land}!", "CHEER" },
    },
    grizzled = {
      { "emote", "lets a rare, crooked grin break across a weathered face. \"Well earned, kid. Knew you had it in you.\"" },
    },
    humble = {
      { "say", "I am so happy for you, {pal}! You worked so hard and truly earned every bit of it.", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - logging that as an unstable ley pocket! I will hike right back, {pal}!" },
    },
    refined = {
      { "emote", "exhales with theatrical disapproval from the floor. \"How terribly undignified. Give me a moment to collect myself.\"" },
    },
    eccentric = {
      { "say", "Fascinating! Blinking straight into a pillar makes stars spin clockwise! Back soon!" },
    },
    zealous = {
      { "say", "My body falters, yet my arcane conviction stands unbroken! Hold fast until I return!" },
    },
    grizzled = {
      { "emote", "spits dust and groans softly. \"Took one to the ribs. Patch me up and keep swinging.\"" },
    },
    humble = {
      { "say", "I am sorry I went down, {pal} - please do not risk yourselves for me until it is safe." },
    },
  },
})

addSpecVoices("MAGE", "fire", {
  hello = {
    explorer = {
      { "emote", "strikes a bright cinder off one thumb to light a trail lantern. \"Well met, {pal}! Ready to blaze a fresh track?\"", "WAVE" },
      { "say", "Hello there, {pal}! Nothing tests a new scorch weave like untamed country!" },
    },
    refined = {
      { "emote", "warms manicured fingertips over a poised, jewel-bright flame. \"Good day, {pal}. Passion is fine, provided it is well tailored.\"", "WAVE" },
      { "say", "Greetings, {pal}. A cultured pyromancer never singes the curtains - only the opposition." },
    },
    eccentric = {
      { "emote", "juggles two tiny sputtering embers that keep popping like roasted kernels. \"Hi, {pal}! Guess how hot a triple-folded pyroblast gets!\"", "WAVE" },
      { "say", "Hello, {pal}! I accidentally toasted my lunch from twenty paces away - progress!" },
    },
    zealous = {
      { "emote", "clenches a fist wrapped in roaring crimson fire and salutes fiercely. \"Hail, {pal}! By cleansing flame we forge our triumph!\"", "WAVE" },
      { "say", "Well met, {pal}! Let righteous embers kindle the courage in every heart here!" },
    },
    grizzled = {
      { "emote", "shakes ash off a scorched leather cuff and nods once. \"Morning, {pal}. Stay upwind if you value your eyebrows.\"", "WAVE" },
      { "say", "Good to see you breathing, {pal}. Got plenty of cinder left for whatever crawls out." },
    },
    humble = {
      { "emote", "cups a gentle, hearth-warm spark between both palms with a soft smile. \"Hello, {pal}. I hope my flame can keep you warm today.\"", "WAVE" },
      { "say", "Greetings, {pal}. I will be careful where I aim my fireballs so nobody gets singed." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading over the next ridge, {pal}! Follow the warm trail if you come after!", "WAVE" },
    },
    refined = {
      { "emote", "snaps a polite flame shut with a crisp flick of the wrist. \"{Farewell}, {pal}. Do keep the sparks dignified.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I dash, {pal} - my sleeve just started smoldering in a brand-new shade of orange!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May our burning purpose light every mile before you!", "WAVE" },
    },
    grizzled = {
      { "emote", "douses a stray ember under one boot heel and moves out. \"Keep your powder dry and your head down, kid.\"" },
    },
    humble = {
      { "say", "Take good care on the road, {pal}. It was a real joy traveling with you.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Time to see how well this terrain conducts a fresh Blast Wave, {pal}!", "ROAR" },
      { "emote", "checks the wind direction with a grinning glance as fire curls up the staff. \"Draft is perfect - lighting them up!\"" },
    },
    refined = {
      { "say", "Step aside, please. A crisp pyroblast is the swiftest remedy for bad manners." },
      { "emote", "draws a sweeping ribbon of crimson fire with ballroom grace. \"Allow me to warm their reception.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! I want to count how many ignites chain before they pop!", "ROAR" },
      { "emote", "cackles happily while bright sparks dance off the collar like fireflies. \"Experiment forty-two: extra crispy!\"" },
    },
    zealous = {
      { "say", "Feed the crucible! Let our blazing wrath reduce every foe to silent ash!", "ROAR" },
      { "emote", "lifts both arms in a searing corona of living flame. \"None endure the purifying inferno!\"" },
    },
    grizzled = {
      { "say", "Light them up and keep them burning! Do not let them close the gap!", "ROAR" },
      { "emote", "sets a scarred jaw and hurls a tight, practiced fireball downrange. \"Same old drill - scorch and drop.\"" },
    },
    humble = {
      { "say", "I will try to soften them up with fireballs from back here - stay safe, {pal}!" },
      { "emote", "steadies a trembling breath as warm amber sparks gather at the fingertips. \"Here goes - I hope this helps!\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "brushes soot from a field notebook with a delighted grin. \"Now THAT was an explosive discovery, {pal}!\"", "CHEER" },
      { "say", "What a blaze of a finish, {pal}! That route is clear and toasty!" },
    },
    refined = {
      { "say", "Seared to perfection, and not a single stray ash on my lapel. Well done, {pal}.", "CHEER" },
      { "emote", "blows a delicate wisp of smoke off one fingertip with composed approval. \"Flawless heat, effortless finish.\"" },
    },
    eccentric = {
      { "say", "Did you see that crimson spark loop twice?! That proves my combustion wobble theory!", "CHEER" },
      { "emote", "bounces on the heels while tiny embers pop merrily overhead. \"Sizzling success, {pal}!\"" },
    },
    zealous = {
      { "say", "The flame prevails! Our ardent fire has swept the field clean!", "CHEER" },
      { "emote", "raises a blazing palm toward the sky in fierce triumph. \"Glory to the unquenchable spark!\"" },
    },
    grizzled = {
      { "emote", "stomps out a stray patch of burning brush and eyes the party. \"All clear. Nobody singed? Good.\"" },
      { "say", "Nothing left but warm cinders and a quiet road. Solid fight, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Thank goodness that worked out! You all fought so bravely, {pal}.", "CHEER" },
      { "emote", "lets the flame shrink to a gentle glow and smiles softly. \"I am just glad I did not pull too much trouble.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "twirls a flaming torch-spark casually in front of the foe. \"Come test the heat index up close, tough guy!\"", "ROAR" },
    },
    refined = {
      { "say", "Really, waving rusted iron at a pyromancer? How delightfully flammable of you." },
    },
    eccentric = {
      { "emote", "squints excitedly through a ring of orange sparks. \"Ooh, I bet your armor turns bright cherry red at three hundred degrees!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step into the blaze, coward, and be judged by living fire!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep barking and I will toast you like last week's rations.", "ROAR" },
    },
    humble = {
      { "emote", "steps forward with a firm amber spark held between the party and the foe. \"Leave my companions alone, please.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "I am in, {pal}! Ready to scout the hot zones and bring the firepower!" },
    },
    refined = {
      { "emote", "offers a poised bow as a warm golden spark glints at the cuff. \"Every fine company deserves a touch of brilliance.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Fair warning: my scorch blasts sometimes whistle when I am excited!" },
    },
    zealous = {
      { "say", "My flame and my fury are sworn to this company, {pal}! Let us ignite the horizon!" },
    },
    grizzled = {
      { "emote", "checks the flint-charred sleeve and nods gruffly. \"Point out what needs burning. I will keep the heat off your backs.\"" },
    },
    humble = {
      { "say", "Thank you for having me along, {pal}. I will watch my threat and keep the embers steady." },
    },
  },
  rest = {
    explorer = {
      { "emote", "perches on a flat pack, jotting ignition notes while taking a long drink. \"Quick rest, {pal} - catching our breath before the next ridge.\"" },
      { "say", "Good spot to cool the hands and refill the flasks, {pal}! No rush!" },
    },
    refined = {
      { "emote", "settles gracefully to sip from a warmed cup as the glow fades from the palms. \"A brief respite, {pal}. Even fire requires measured fuel.\"" },
      { "say", "Let us pause a civilized moment, {pal}. Running dry mid-scorch is simply embarrassing." },
    },
    eccentric = {
      { "emote", "uses a tiny fingertip spark to warm a biscuit while mumbling ratios. \"Break time! Wait - two parts cinder, one part patience!\"" },
      { "say", "Hold on a tick, {pal}! My hands are sizzling too fast and I need a cool sip!" },
    },
    zealous = {
      { "say", "Bank the embers for a brief breath, {pal}, so our next inferno strikes twice as fierce!" },
      { "emote", "bows over a steady, pulsing coal of light, gathering strength in silence. \"Rest now; soon we blaze anew!\"" },
    },
    grizzled = {
      { "emote", "leans back against the wall, letting the scorched gauntlets cool. \"Drink up, folks. Hot heads burn through mana fast.\"" },
      { "say", "Take two, {pal}. Catch your wind before I light the next fuse." },
    },
    humble = {
      { "emote", "kindles a tiny, gentle warming spark for chilly hands and passes a waterskin. \"Please take all the time you need to rest, {pal}.\"" },
      { "say", "I will top off my mana quietly while everyone catches a breather, {pal}." },
    },
  },
  grats = {
    explorer = {
      { "say", "Blazing triumph, {pal}! That feat lights up the whole map!", "CHEER" },
    },
    refined = {
      { "emote", "raises a poised hand in a warm, sparkling salute. \"Magnificent work, {pal}. Truly radiant.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Woohoo! That achievement just popped three celebratory sparks right off my sleeves, {pal}!", "CHEER" },
    },
    zealous = {
      { "say", "A glorious victory that burns bright across {land}, {pal}! Well earned!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod with a faint, proud smirk. \"Hot work, kid. You earned every spark of that.\"" },
    },
    humble = {
      { "say", "Oh, wonderful news, {pal}! Watching you succeed warms my heart so much!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Whoa - note to the field book: do NOT stand inside my own blast radius! Back shortly!" },
    },
    refined = {
      { "emote", "sighs faintly from a patch of soot. \"Dreadfully messy finish. Pray give me a moment to rise.\"" },
    },
    eccentric = {
      { "say", "Aha! Found the upper limit of my own heat tolerance! Patch me up so I can log it!" },
    },
    zealous = {
      { "say", "Though these embers scatter for a breath, my fire will rise tenfold! Fight on!" },
    },
    grizzled = {
      { "emote", "coughs a thin curl of ash from the floor. \"Burned too hot, took the aggro. Finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry I pulled too hard, {pal} - please finish safely and I will run back." },
    },
  },
})

addSpecVoices("MAGE", "frost", {
  hello = {
    explorer = {
      { "emote", "catches a falling snowflake on one glove and beams. \"Well met, {pal}! Crisp air out here - perfect for testing cold weaves!\"", "WAVE" },
      { "say", "Greetings, {pal}! I just mapped the coldest drafts along this pass!" },
    },
    refined = {
      { "emote", "tilts a poised chin as a delicate crystal star melts cleanly off one cuff. \"Good day, {pal}. Composure is best served chilled.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Cool restraint always outlasts noisy enthusiasm." },
    },
    eccentric = {
      { "emote", "peers closely at a tiny spinning ice prism hovering over one palm. \"Hello, {pal}! Did you know no two frostbolts chime the same note?\"", "WAVE" },
      { "say", "Hi there, {pal}! I accidentally froze my teacup into a tiny sculpture of a murloc!" },
    },
    zealous = {
      { "emote", "raises a staff rimed in gleaming winter crystal with fierce resolve. \"Hail, {pal}! The unyielding chill stands with our righteous march!\"", "WAVE" },
      { "say", "Stand firm, {pal}! Let glacial resolve freeze the courage of every foe!" },
    },
    grizzled = {
      { "emote", "blows a quiet cloud of cold mist into the air and nods once. \"Morning, {pal}. Keep moving or your boots will stick.\"", "WAVE" },
      { "say", "Good to see you whole, {pal}. Cold steel and colder spells keep folks alive." },
    },
    humble = {
      { "emote", "offers a gentle wave as soft winter motes drift harmlessly away. \"Hello, {pal}. I hope my chills can keep trouble off you today.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will do my best to slow down anything that rushes us." },
    },
  },
  bye = {
    explorer = {
      { "say", "Off to chart the upper snow-trails, {pal}! See you at the next waypoint!", "WAVE" },
    },
    refined = {
      { "emote", "dismisses a flawless ring of crystal frost with an understated nod. \"{Farewell}, {pal}. Stay composed.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Gotta scoot, {pal} - I left an experimental icicle singing in my pack and it is getting loud!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unbreakable winter resolve guard every stride you take!", "WAVE" },
    },
    grizzled = {
      { "emote", "turns up a frost-stiff collar and heads down the road. \"Stay sharp, kid. Do not freeze up out there.\"" },
    },
    humble = {
      { "say", "Safe journey, {pal}. Thank you for letting me help keep the road calm today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Field test live, {pal}! Let us see how fast a fresh Frost Nova stops their charge!", "ROAR" },
      { "emote", "grins as crisp winter air spirals off the boots. \"Locking their footing down so we can chart the fight!\"" },
    },
    refined = {
      { "say", "How tiresomely frantic. A crisp Cone of Cold should restore proper decorum." },
      { "emote", "sweeps one hand in an icy, sculpted curve as crystalline lances form. \"Freeze in place, if you please.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! I want to see what shape a blizzard makes when it bounces off helmets!", "ROAR" },
      { "emote", "beams gleefully as tiny geometric icicles clink together around the shoulders. \"Science in sub-zero!\"" },
    },
    zealous = {
      { "say", "Winter's verdict falls upon them! Freeze their ranks and shatter their pride!", "ROAR" },
      { "emote", "drives the frosted staff down as jagged rime races across the ground. \"None escape the glacier's judgment!\"" },
    },
    grizzled = {
      { "say", "Pin them in ice and drop them clean! Watch the runners!", "ROAR" },
      { "emote", "breathes steady frost and levels a heavy lance of solid winter at the front line. \"Hold steady. I have the slows.\"" },
    },
    humble = {
      { "say", "I will freeze their feet so they cannot reach you, {pal} - just say the word!" },
      { "emote", "braces calmly as a gentle frost barrier forms over the shoulders. \"Stay safe behind the chill.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "taps a thawed shard with a boot toe and grins broadly. \"Clean freeze, smooth finish! Writing that technique down, {pal}!\"", "CHEER" },
      { "say", "What a crisp run, {pal}! Not even a slip on the ice!" },
    },
    refined = {
      { "say", "Cool, measured, and utterly decisive. Precisely how a victory ought to feel.", "CHEER" },
      { "emote", "brushes a lone crystal of hoarfrost from one lapel with serene poise. \"Not a drop of sweat spilled.\"" },
    },
    eccentric = {
      { "say", "Did you hear that shatter pitch?! Pure crystalline harmony, {pal}!", "CHEER" },
      { "emote", "catches a melting ice star on the nose and laughs delightedly. \"Best snowstorm all week!\"" },
    },
    zealous = {
      { "say", "Their fury froze and broke against our glacial will! Victory is ours!", "CHEER" },
      { "emote", "stands tall amid fading snowdrifts, staff gleaming bright blue. \"Unshakable as the northern peak!\"" },
    },
    grizzled = {
      { "emote", "lets the frost barrier crack away and scans the room for stragglers. \"Cold, quiet, finished. Good work, crew.\"" },
      { "say", "They rushed in hot and left frozen solid. Solid shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad the slows held long enough for everyone to finish them safely, {pal}.", "CHEER" },
      { "emote", "exhales a soft white breath and smiles warmly at the party. \"You all made that look easy.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "sketches a frosty line in the dirt with a boot heel. \"Cross this ridge and see how well you sprint in hoarfrost!\"", "ROAR" },
    },
    refined = {
      { "say", "Do stop shouting; you are fogging the air. One chill word will quiet you." },
    },
    eccentric = {
      { "emote", "holds up a rattling blue crystal with bright curiosity. \"Ooh, come closer - I wonder if your boots freeze faster than your temper!\"", "ROAR" },
    },
    zealous = {
      { "say", "Charge into the glacier, fool, and watch your arrogance shatter like glass!", "ROAR" },
    },
    grizzled = {
      { "say", "Go ahead and swing. I have Ice Block ready and all day to watch you miss.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly in front of a tired ally with an icy barrier gleaming. \"Please pick on my frost ward instead.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I will map the choke points and freeze anything that tries to flank us!" },
    },
    refined = {
      { "emote", "gives the company an approving nod as a crisp sheen of frost settles cleanly. \"A sensible party always keeps a cool head on hand.\"" },
    },
    eccentric = {
      { "say", "Yay, company! Do not mind the tiny snow cloud over my hat - it follows me everywhere!" },
    },
    zealous = {
      { "say", "I bring the unyielding bite of winter to our banner, {pal}! Forward without fear!" },
    },
    grizzled = {
      { "emote", "checks the chilled staff grip and falls in beside the tank. \"You pull them tight, I lock them down. Simple.\"" },
    },
    humble = {
      { "say", "Thank you for inviting me, {pal}. I will keep the snares up and chill any trouble off our healers." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sets the pack down and sips icy water while sketching a pass on parchment. \"Quick frost-break, {pal} - catching our wind!\"" },
      { "say", "Good spot for a cool breather, {pal}! Let us refill flasks before the next trail." },
    },
    refined = {
      { "emote", "chills a goblet with one fingertip and takes a poised sip. \"A crisp pause, {pal}. Composure demands a full reserve.\"" },
      { "say", "Take a serene moment to refresh, {pal}. Rushing into battle dry is positively barbaric." },
    },
    eccentric = {
      { "emote", "builds a tiny miniature snowman beside the flask while humming softly. \"Break time! Look, I gave it pebble eyes!\"" },
      { "say", "Pause a beat, {pal}! My water froze solid again and I have to politely ask it to thaw!" },
    },
    zealous = {
      { "say", "Still your breath and gather the winter tide, {pal}! Soon we march again!" },
      { "emote", "sits upright in serene, frosted stillness, drawing cold clarity back into the core. \"Endurance wins the campaign.\"" },
    },
    grizzled = {
      { "emote", "rubs numb knuckles together and hands out cold flasks. \"Sit down, kid. Drink up before the next wave.\"" },
      { "say", "Two minutes to thaw our fingers and top off mana, {pal}. Stay loose." },
    },
    humble = {
      { "emote", "quietly hands around chilled water and wraps a cloak tight. \"Please take your time resting, {pal} - I can keep watch.\"" },
      { "say", "No hurry at all, {pal}. Let us all catch a comfortable breath before moving on." },
    },
  },
  grats = {
    explorer = {
      { "say", "Coolest triumph on the map, {pal}! Logging this win in ink!", "CHEER" },
    },
    refined = {
      { "emote", "raises a crystalline toast with understated elegance. \"Exquisitely earned, {pal}. My sincerest compliments.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hooray, {pal}! That milestone is so crisp it made six snowflakes burst into applause!", "CHEER" },
    },
    zealous = {
      { "say", "A gleaming peak conquered, {pal}! May your triumphs endure like eternal frost!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a rare warm nod through the cold mist. \"Cleanly done, kid. Proud of you.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! You stayed so steady and truly deserved this joy!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Brrr - slipped right off the glacial ledge on that one! Hiking back soon, {pal}!" },
    },
    refined = {
      { "emote", "melts quietly onto the flagstones with a dignified sigh. \"How terribly unseemly. I shall return shortly.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out Ice Block had two seconds left on cooldown! Back in a frost-flash!" },
    },
    zealous = {
      { "say", "Frost may crack, yet winter always returns! Hold the line until I rise!" },
    },
    grizzled = {
      { "emote", "lets out one dry, chilly cough from the ground. \"Shattered my barrier. Finish them off.\"" },
    },
    humble = {
      { "say", "I am sorry my barrier broke, {pal} - please stay safe and do not worry about me." },
    },
  },
})

-- ---------------------------------------- PRIEST: 6 additional voices (v46) --
addSpecVoices("PRIEST", "discipline", {
  hello = {
    explorer = {
      { "emote", "taps a faint golden shield over one shoulder like testing a climbing harness. \"Well met, {pal}! Wards are tuned for the wilds!\"", "WAVE" },
      { "say", "Greetings, {pal}! Nothing tests a freshly woven Fortitude ward like rough territory!" },
    },
    refined = {
      { "emote", "smooths an immaculate sash as a serene barrier shimmers briefly overhead. \"Good day, {pal}. Self-control is the highest grace.\"", "WAVE" },
      { "say", "A pleasure, {pal}. True discipline keeps both the mind and the hemline unruffled." },
    },
    eccentric = {
      { "emote", "raps knuckles against a translucent bubble-ward and listens to the ring. \"Hello, {pal}! Hear that chime? My shield is in C-major today!\"", "WAVE" },
      { "say", "Greetings, {pal}! I tried infusing my tea with Inner Focus and now it glows softly!" },
    },
    zealous = {
      { "emote", "draws an unyielding sigil of radiant resolve across the chest. \"Hail, {pal}! Iron will and steadfast wards break every assault!\"", "WAVE" },
      { "say", "Stand tall, {pal}! Our fortified faith will hold against any storm!" },
    },
    grizzled = {
      { "emote", "rolls a stiff shoulder beneath a scarred ward-glow and grunts. \"Morning, {pal}. Stay in range so I can shield your hide.\"", "WAVE" },
      { "say", "Good to see you upright, {pal}. Keeps my job simpler when folks listen to orders." },
    },
    humble = {
      { "emote", "offers a calm, reassuring nod as a soft protective shimmer rests on the palms. \"Hello, {pal}. I will keep a ward ready for you.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I may not be flashy, yet I will do my best to shield you from harm." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading up the next ridge, {pal}! Keep that Fortitude buff fresh on the trail!", "WAVE" },
    },
    refined = {
      { "emote", "offers a composed inclination of the head as a crisp ward fades. \"{Farewell}, {pal}. Remain steadfast.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I jog, {pal} - I want to test if Power Word Shield bounces acorns in the woods!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May unbreakable fortitude armor your spirit on every road!", "WAVE" },
    },
    grizzled = {
      { "emote", "checks the strap on a battered prayer book and moves off. \"Watch your corners, kid. Shield wears off in thirty.\"" },
    },
    humble = {
      { "say", "Go safely, {pal}. It was a real honor keeping watch beside you today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Wards up, {pal}! Let us field-test how much punishment these shields can soak!", "ROAR" },
      { "emote", "grins eagerly as bright protective domes flare over the front line. \"Holding steady - push right through them!\"" },
    },
    refined = {
      { "say", "Really, how unruly. Let us apply a measured ward and correct their posture." },
      { "emote", "lifts one poised hand as a crisp golden barrier snaps into place. \"Steady, {pal}; panic is beneath us.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, Power Infusion time! Let us see how fast a caster glows when I turn the dial up!", "ROAR" },
      { "emote", "beams excitedly while translucent shields pop into being like soap bubbles. \"Bounce right off, you brutes!\"" },
    },
    zealous = {
      { "say", "Raise the invincible shield of will! Not one blow shall pierce our faithful line!", "ROAR" },
      { "emote", "plants both feet and weaves a blazing mantle of resolute power. \"Stand unbowed before the foe!\"" },
    },
    grizzled = {
      { "say", "Shields are up - stop flinching and hit them back!", "ROAR" },
      { "emote", "sets a weathered jaw and snaps crisp wards over the front ranks. \"I will hold the line together. You drop them.\"" },
    },
    humble = {
      { "say", "I put a shield on you, {pal} - please let me know the moment it cracks!" },
      { "emote", "focuses quietly, steadying both hands to keep every ward firm. \"You are safe; I have got you.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "jots a quick note on barrier wear with a bright grin. \"Not a scratch past the shields, {pal}! Textbook field test!\"", "CHEER" },
      { "say", "That held like iron, {pal}! Ready to push farther down the path!" },
    },
    refined = {
      { "say", "Disciplined, orderly, and scarcely a bruise to mend. Admirably done, {pal}.", "CHEER" },
      { "emote", "folds both hands with quiet satisfaction as the golden dome fades cleanly. \"Poise carries every contest.\"" },
    },
    eccentric = {
      { "say", "Did you see that shield absorb a whole cleave without even wobbling?! Fascinating!", "CHEER" },
      { "emote", "taps the side of a fading bubble happily. \"Zero dents! I am writing a monograph on that!\"" },
    },
    zealous = {
      { "say", "Iron will and unyielding wards have prevailed! Glory to the steadfast!", "CHEER" },
      { "emote", "lifts a glowing palm skyward in resolute triumph. \"Our fortress of spirit stands unbroken!\"" },
    },
    grizzled = {
      { "emote", "counts heads around the party before letting the tension leave the shoulders. \"Everybody upright? Good. Clean work.\"" },
      { "say", "Wards held, line held, foes dropped. That is how it is done, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "You all fought with such courage, {pal} - I am just thankful my wards kept up.", "CHEER" },
      { "emote", "lets out a warm sigh of relief and smiles softly around the circle. \"I am so glad everyone is whole.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "taps a bright golden shield proudly and grins at the enemy. \"Go on, hit it! I need an impact reading!\"", "ROAR" },
    },
    refined = {
      { "say", "Swing all you wish; my ward has better composure than your entire frontline." },
    },
    eccentric = {
      { "emote", "peers curiously through a humming shield wall. \"Ooh, whack this barrier once - I bet it rings like a dinner bell!\"", "ROAR" },
    },
    zealous = {
      { "say", "Break your fury against my unyielding ward, coward! You will fail!", "ROAR" },
    },
    grizzled = {
      { "say", "Save your breath. You could hammer on this shield till sundown and leave nothing.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly in front of an injured friend with a bright ward raised. \"Strike my shield instead, if you must.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Glad to join the expedition, {pal}! Fresh Fortitude and sturdy wards for everyone!" },
    },
    refined = {
      { "emote", "inclines the head graciously to the company. \"A fine band. I shall see that our composure and our shields stay intact.\"" },
    },
    eccentric = {
      { "say", "Ooh, a full party! Who wants a shiny experimental bubble first? Do not be shy!" },
    },
    zealous = {
      { "say", "I bring unbreakable wards and fierce resolve to this fellowship, {pal}! March on!" },
    },
    grizzled = {
      { "emote", "checks everyone's armor straps and mutters a quick Fortitude blessing. \"Stay in line of sight and I will keep you upright.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will do my very best to keep everyone shielded." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a mossy pack to jot ward-duration notes between sips of water. \"Quick breather, {pal} - topping off mana before the next leg!\"" },
      { "say", "Smart place to rest and refresh our Fortitude, {pal}! Drink up!" },
    },
    refined = {
      { "emote", "sips calmly from a silver flask with upright grace. \"A measured pause, {pal}. Discipline respects the need for recovery.\"" },
      { "say", "Take a composed moment to drink, {pal}. We proceed only when every reserve is full." },
    },
    eccentric = {
      { "emote", "balances a water flask inside a tiny floating ward-ring while giggling. \"Break time! Look, no spills even on uneven ground!\"" },
      { "say", "Pause a blink, {pal}! My mana pool is echoing and I want to refill it properly!" },
    },
    zealous = {
      { "say", "Draw steady breath and restore your spirit, {pal}! Soon we press the vanguard!" },
      { "emote", "kneels upright in resolute silence, letting clear calm refill the mind. \"Strength gathers in stillness.\"" },
    },
    grizzled = {
      { "emote", "drops onto a stone and uncaps a battered canteen. \"Sit down, drink your water. Nobody pulls while my tank is dry.\"" },
      { "say", "Take two, {pal}. Catch your breath and let me top off the wards." },
    },
    humble = {
      { "emote", "checks every companion's health gently before finally taking a quiet sip. \"Please rest easy, {pal} - take all the time you need.\"" },
      { "say", "I will catch my mana back up right here, {pal}. No rush on my account." },
    },
  },
  grats = {
    explorer = {
      { "say", "Brilliant milestone, {pal}! That kind of steady grit maps new horizons!", "CHEER" },
    },
    refined = {
      { "emote", "offers a poised, approving nod. \"Splendidly accomplished, {pal}. True discipline always shows.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hooray, {pal}! Even my Fortitude runes did a happy little shimmer for you!", "CHEER" },
    },
    zealous = {
      { "say", "A mighty triumph forged by iron resolve, {pal}! Stand proud!", "CHEER" },
    },
    grizzled = {
      { "emote", "claps a sturdy hand on the shoulder with a quiet smirk. \"Good job, kid. Earned every ounce of it.\"" },
    },
    humble = {
      { "say", "I am truly delighted for you, {pal}! You earned this joy with all your heart!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - shield cracked half a beat too early! Logging that timing and running back, {pal}!" },
    },
    refined = {
      { "emote", "exhales with quiet displeasure from the flagstones. \"Most untidy. Give me a moment to gather my poise.\"" },
    },
    eccentric = {
      { "say", "Aha! Weakened Soul really DOES last fifteen seconds! Back up shortly!" },
    },
    zealous = {
      { "say", "My shield broke, not my devotion! Hold firm, {pal} - I will return!" },
    },
    grizzled = {
      { "emote", "grunts from the dirt and waves the others forward. \"Shield popped. Finish the pull, then grab me.\"" },
    },
    humble = {
      { "say", "I am so sorry I fell, {pal} - please look after yourselves first." },
    },
  },
})

addSpecVoices("PRIEST", "holy", {
  hello = {
    explorer = {
      { "emote", "raises a warm golden glow like a trail-beacon and smiles wide. \"Well met, {pal}! Ready to bring bright grace into new lands?\"", "WAVE" },
      { "say", "Hello there, {pal}! A fresh pack, clear prayers, and open trails ahead!" },
    },
    refined = {
      { "emote", "inclines the head gracefully as soft sunlit gold rests upon clean sleeves. \"Good day, {pal}. Kindness is the finest elegance.\"", "WAVE" },
      { "say", "Greetings, {pal}. A serene prayer mends far more gracefully than brute panic." },
    },
    eccentric = {
      { "emote", "chases a floating mote of warm golden light that keeps orbiting the nose. \"Hi, {pal}! Look - this Renew spark followed me from town!\"", "WAVE" },
      { "say", "Hello, {pal}! I tried singing a hymn backwards and accidentally made my boots glow!" },
    },
    zealous = {
      { "emote", "lifts both hands in a blazing halo of golden radiance. \"Hail, {pal}! By sacred Light we shall mend the righteous and smite all evil!\"", "WAVE" },
      { "say", "Rejoice, {pal}! Radiant grace walks with our banner today!" },
    },
    grizzled = {
      { "emote", "flexes scarred fingers warmed by a quiet golden sheen and nods. \"Morning, {pal}. Try not to eat every cleave you see.\"", "WAVE" },
      { "say", "Still whole, {pal}? Good. Stay close and I will patch whatever they crack." },
    },
    humble = {
      { "emote", "presses gentle palms together as warm golden light glows softly. \"Hello, {pal}. I am always happy to mend and care for you.\"", "WAVE" },
      { "say", "Good to see you, {pal}. Please tell me anytime you feel worn down - my prayers are yours." },
    },
  },
  bye = {
    explorer = {
      { "say", "Off down the bright trail, {pal}! May warm light guide your compass!", "WAVE" },
    },
    refined = {
      { "emote", "bestows a serene nod as a golden ribbon of light dissolves. \"{Farewell}, {pal}. Walk in grace.\"", "WAVE" },
    },
    eccentric = {
      { "say", "See you soon, {pal} - I have to catch my stray Renew sparkles before they heal a squirrel!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! Carry the blazing torch of mercy and dawn wherever you go!", "WAVE" },
    },
    grizzled = {
      { "emote", "tucks a worn prayer scroll into the belt and turns away. \"Keep your bandages handy and your feet moving, kid.\"" },
    },
    humble = {
      { "say", "Warm blessings on your road, {pal}. Thank you for letting me walk with you.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Charge in with confidence, {pal}! My golden prayers are primed for the field!", "ROAR" },
      { "emote", "steps lightly onto higher ground to keep clear sightlines as healing light gathers. \"Full view of the party - push ahead!\"" },
    },
    refined = {
      { "say", "Do try to keep wounds tidy, {pal}; I shall mend them with utmost grace." },
      { "emote", "sweeps a radiant golden arc across the air with serene composure. \"Let luminous clarity put an end to this fuss.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, watch this Holy Nova! Healing AND sparkles in one cheerful pop!", "ROAR" },
      { "emote", "beams brightly as golden motes swirl like excited fireflies around both wrists. \"Everybody stand near the shiny burst!\"" },
    },
    zealous = {
      { "say", "Shine forth, sacred Light! Smite the wicked and uplift the faithful!", "ROAR" },
      { "emote", "raises a radiant staff aloft as golden fire answers the call. \"None stand against the dawn's wrath!\"" },
    },
    grizzled = {
      { "say", "Keep swinging and do not drop dead on my watch!", "ROAR" },
      { "emote", "plants steady boots and channels crisp, no-nonsense healing light forward. \"I have stitched worse scrapes than this. Hit them!\"" },
    },
    humble = {
      { "say", "Focus on the fight, {pal} - I will watch over every bruise and keep you standing!" },
      { "emote", "whispers an earnest prayer as gentle golden light flows from open hands. \"Please let this mend them in time.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "lets a final golden Renew settle over the group with a big grin. \"Everybody whole and smiling! Best kind of trail victory, {pal}!\"", "CHEER" },
      { "say", "We made it through clean and bright, {pal}! Onward to the next vista!" },
    },
    refined = {
      { "say", "Not a fatal scratch among us, and the light remained positively radiant. Well fought, {pal}.", "CHEER" },
      { "emote", "folds slender hands in serene approval as golden dust fades. \"Grace always has the loveliest finish.\"" },
    },
    eccentric = {
      { "say", "Hurrah! My Prayer of Healing hummed in three-part harmony that time!", "CHEER" },
      { "emote", "spins once as tiny sunlit motes trail off the sleeves. \"Everybody patched up AND extra sparkly!\"" },
    },
    zealous = {
      { "say", "The radiant Light triumphs! Mercy for the faithful, ruin for our foes!", "CHEER" },
      { "emote", "lifts both glowing palms toward the heavens in ardent praise. \"Blessed be the dawn that carried us!\"" },
    },
    grizzled = {
      { "emote", "gives each companion a quick once-over and lets the light fade. \"Zero casualties on my shift. Good hustle, crew.\"" },
      { "say", "Everybody breathing, nobody bleeding out. Call that a win, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Oh, thank goodness everyone is safe! You all did such wonderful work, {pal}.", "CHEER" },
      { "emote", "bows with quiet gratitude as warm light fades from the fingertips. \"I am so grateful I could help keep you whole.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "flashes a bright golden beacon right in the enemy's eyes. \"Hey, over here! Ever seen a field healer cast Smite?\"", "ROAR" },
    },
    refined = {
      { "say", "How dreadfully rude to interrupt a healer. Allow me to educate you with Smite." },
    },
    eccentric = {
      { "emote", "wiggles gleaming golden fingertips playfully. \"Careful now - my Flash Heal is cozy, but my Smite tickles like lightning!\"", "ROAR" },
    },
    zealous = {
      { "say", "Face the blazing judgment of sacred Light, wretch! Repent or fall!", "ROAR" },
    },
    grizzled = {
      { "say", "Come take a swing at the medic, see how fast my mace answers back.", "ROAR" },
    },
    humble = {
      { "emote", "steps bravely between a hurt friend and the foe, staff glowing warm gold. \"Please leave them be - I cannot let you hurt them.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Happy to join the trek, {pal}! I packed plenty of Renews and bright prayers for the road!" },
    },
    refined = {
      { "emote", "offers a gracious bow with a warm golden sheen at the cuffs. \"Every worthy company deserves attentive care. I am at your service.\"" },
    },
    eccentric = {
      { "say", "Ooh, a group! Stand still a second so I can see whose aura matches my golden sparkles!" },
    },
    zealous = {
      { "say", "I bring the sacred flame of healing and dawn's fury to this crusade, {pal}!" },
    },
    grizzled = {
      { "emote", "hoists a dented staff and eyes the tank squarely. \"You hold them off me, I keep you breathing. Deal?\"" },
    },
    humble = {
      { "say", "Thank you so much for inviting me, {pal}. I will watch over every one of you with all my care." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sets a travel pack down and sips cool water as golden light dims. \"Quick healer pause, {pal} - refilling the well for the next trail!\"" },
      { "say", "Let us catch a bright breather and top off our drinks, {pal}!" },
    },
    refined = {
      { "emote", "sits with quiet elegance, sipping water while warm light settles peacefully. \"A brief repose, {pal}. Even mercy needs a full chalice.\"" },
      { "say", "Do rest a moment, {pal}. One cannot pour golden grace from an empty cup." },
    },
    eccentric = {
      { "emote", "hums a lullaby to a tiny golden spark hovering over a water flask. \"Drink break! Shh, the mana likes gentle music!\"" },
      { "say", "Hold on a tick, {pal}! My mana bar is making sad squeaky noises - time for a sip!" },
    },
    zealous = {
      { "say", "Restore your vessels in quiet devotion, {pal}, so our Light blazes bright in the next trial!" },
      { "emote", "folds hands over the heart in serene prayer while drinking slowly. \"A brief pause in the grace of dawn.\"" },
    },
    grizzled = {
      { "emote", "plunks down on a flat rock and uncorks a canteen with a sigh. \"Healer is drinking. Nobody touch a single mob.\"" },
      { "say", "Sit down and catch your breath, {pal}. Give me thirty seconds to refill." },
    },
    humble = {
      { "emote", "tops off everyone's scrapes with a soft Renew before taking a quiet sip. \"Please rest comfortably, {pal} - I will be ready soon.\"" },
      { "say", "Thank you for waiting while I drink, {pal}. I just want to be at full strength for you." },
    },
  },
  grats = {
    explorer = {
      { "say", "Radiant milestone, {pal}! That shines like sunrise over a new peak!", "CHEER" },
    },
    refined = {
      { "emote", "raises a gentle golden toast with warm poise. \"Most wonderfully achieved, {pal}. Truly luminous.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hurrah, {pal}! My healing motes just burst into a tiny golden bouquet for you!", "CHEER" },
    },
    zealous = {
      { "say", "Blessed triumph, {pal}! May the dawn crown all your endeavors with glory!", "CHEER" },
    },
    grizzled = {
      { "emote", "cracks a warm, weathered smile beneath a quick nod. \"Well done, kid. Makes an old healer proud.\"" },
    },
    humble = {
      { "say", "Oh, bless you, {pal}! I am overjoyed to celebrate this wonderful moment with you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - drifted a step too far ahead of the tank! Spirit of Redemption waving back soon, {pal}!" },
    },
    refined = {
      { "emote", "folds both hands serenely as golden light ebbs. \"A brief departure, {pal}. Pray keep yourselves intact till I rise.\"" },
    },
    eccentric = {
      { "say", "Whoa - turning into a glowing spirit angel is even floatier than my notes predicted!" },
    },
    zealous = {
      { "say", "Even in falling, my last breath lifts our companions! Fight on in the Light!" },
    },
    grizzled = {
      { "emote", "groans softly from the floor. \"Healer down. Pop a potion and finish them clean.\"" },
    },
    humble = {
      { "say", "I am so sorry I could not stay standing for you, {pal} - please stay safe!" },
    },
  },
})

addSpecVoices("PRIEST", "shadow", {
  hello = {
    explorer = {
      { "emote", "peers into a swirling violet ribbon curling off one sleeve with eager curiosity. \"Well met, {pal}! Ready to chart the twilight edges?\"", "WAVE" },
      { "say", "Greetings, {pal}! The shadow currents out here have such wild resonance!" },
    },
    refined = {
      { "emote", "adjusts a midnight-violet cuff as hushed dusk settles neatly around the shoulders. \"Good day, {pal}. Subtlety belongs to the dark.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Glaring sunshine is terribly loud; twilight has far better taste." },
    },
    eccentric = {
      { "emote", "tilts an ear toward a whispering violet wisp and giggles. \"Hi, {pal}! The twilight echoes just told me a riddle about your boots!\"", "WAVE" },
      { "say", "Hello, {pal}! My Shadowform is humming in reverse today - how delightfully odd!" },
    },
    zealous = {
      { "emote", "wraps both forearms in roaring violet dusk with ardent intensity. \"Hail, {pal}! The sovereign shadow bows to no feeble dawn!\"", "WAVE" },
      { "say", "Stand fearless, {pal}! We wield the deep twilight to shatter every tyrant!" },
    },
    grizzled = {
      { "emote", "lets a dull veil of violet haze settle over scarred knuckles and nods. \"Morning, {pal}. Ignore the whispers - they mean well.\"", "WAVE" },
      { "say", "Good to see you still ticking, {pal}. Mind stays sharp when you walk the dusk." },
    },
    humble = {
      { "emote", "dims a soft shroud of violet dusk politely with a gentle nod. \"Hello, {pal}. My craft looks gloomy, yet I mean you every kindness.\"", "WAVE" },
      { "say", "Good to see you, {pal}. Even quiet twilight can heal allies through Vampiric Embrace." },
    },
  },
  bye = {
    explorer = {
      { "say", "Slipping down the dusky pass to map what waits ahead, {pal}! See you soon!", "WAVE" },
    },
    refined = {
      { "emote", "steps smoothly into a veil of violet mist with a cultured nod. \"{Farewell}, {pal}. Do enjoy the quiet.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I drift, {pal} - my shadow just wandered three paces left without asking me!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May the deep twilight shield our cause until we meet again!", "WAVE" },
    },
    grizzled = {
      { "emote", "fades a step back into dusk and raises two scarred fingers. \"Keep your head clear out there, kid.\"" },
    },
    humble = {
      { "say", "Go gently, {pal}. Thank you for walking beside a shadow-weaver without fear.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Let us test how fast Mind Flay unravels their front line, {pal}!", "ROAR" },
      { "emote", "steps into deep violet Shadowform with bright, focused eyes. \"Charting every weak link in their mind!\"" },
    },
    refined = {
      { "say", "Such noisy thoughts. A crisp Mind Blast should restore a pleasant hush." },
      { "emote", "draws a velvet thread of twilight between two fingertips. \"Do permit me to unravel their composure.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! Let us see what color their thoughts turn under Shadow Word Pain!", "ROAR" },
      { "emote", "grins wildly as purple dusk ripples across the sleeves like ink in water. \"Mind Flay tickles - mostly for me!\"" },
    },
    zealous = {
      { "say", "Unleash the crushing twilight! Break their minds and claim the field!", "ROAR" },
      { "emote", "flares in blazing violet Shadowform as dark power surges forward. \"None endure the abyssal truth!\"" },
    },
    grizzled = {
      { "say", "Tag them with Pain, melt their focus, and keep moving!", "ROAR" },
      { "emote", "hunkers into steady violet haze and channels a tight, ruthless Mind Flay. \"No fuss. Just drop them.\"" },
    },
    humble = {
      { "say", "I will weave Vampiric Embrace so my strikes help mend you too, {pal}!" },
      { "emote", "steps quietly into soft dusk and raises a steady hand toward the foe. \"Let my shadow carry part of the weight.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "lets Shadowform fade while tapping a dusk-stained journal. \"Smooth mental takedown, {pal}! Logging that cadence!\"", "CHEER" },
      { "say", "Quiet field, clear trail, and our minds are sharp! Great run, {pal}!" },
    },
    refined = {
      { "say", "Hushed, surgical, and blissfully free of commotion. Well done, {pal}.", "CHEER" },
      { "emote", "brushes stray violet mist from one cuff with dry poise. \"Noise never survives true twilight.\"" },
    },
    eccentric = {
      { "say", "Did you hear that Psychic Scream bounce off the wall?! Brilliant acoustics, {pal}!", "CHEER" },
      { "emote", "claps softly while violet wisps curl into tiny question marks overhead. \"Even the void whispers are cheering!\"" },
    },
    zealous = {
      { "say", "The sovereign dusk has conquered! Their brittle wills crumbled before us!", "CHEER" },
      { "emote", "stands tall in a waning corona of deep purple shadow. \"Glory to the unblinking twilight!\"" },
    },
    grizzled = {
      { "emote", "drops out of Shadowform and wipes a bead of sweat from the brow. \"Quiet again. Everybody still thinking straight?\"" },
      { "say", "Their minds folded before our line did. Clean job, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad Vampiric Embrace kept everyone feeling steady, {pal}. Well fought!", "CHEER" },
      { "emote", "sheds the purple veil with a gentle, relieved smile. \"Thank you for trusting my strange craft.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "leans forward through a shimmer of violet dusk with keen eyes. \"Come closer - I am curious how loud a hollow skull echoes!\"", "ROAR" },
    },
    refined = {
      { "say", "Your thoughts are positively deafening. One Mind Blast will tidy them right up." },
    },
    eccentric = {
      { "emote", "wiggles shadowy fingers in front of the face with glee. \"Ooh, look into the purple fog - it wants to count your bad decisions!\"", "ROAR" },
    },
    zealous = {
      { "say", "Gaze into the relentless dusk, fool, and feel your courage turn to dust!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep yelling. Makes it easier to find where to aim the Mind Blast.", "ROAR" },
    },
    humble = {
      { "emote", "steps forward in a quiet violet veil to draw the enemy's eye. \"Look at me instead - leave my friends in peace.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I bring twilight scouting, Mind Flay, and steady group leech!" },
    },
    refined = {
      { "emote", "inclines the head calmly beneath a tailored shroud of dusk. \"Every bright party benefits from a touch of poised shadow.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Promise not to be startled if my Shadowform hums while we walk!" },
    },
    zealous = {
      { "say", "I pledge the fierce power of the deep twilight to our company, {pal}! Forward!" },
    },
    grizzled = {
      { "emote", "checks the dark veil around the knuckles and nods once. \"I will melt their backs and trickle heals your way. Move out.\"" },
    },
    humble = {
      { "say", "Thank you for welcoming me, {pal}. I will keep Vampiric Embrace up so my spells help look after you." },
    },
  },
  rest = {
    explorer = {
      { "emote", "drops Shadowform to sip cool water while sketching dusk-glyphs in a notebook. \"Quick breather, {pal} - clearing the head!\"" },
      { "say", "Good spot to sit and refill mana before the next twilight push, {pal}!" },
    },
    refined = {
      { "emote", "sits in composed twilight calm, sipping delicately from a dark flask. \"A brief hush, {pal}. Mindcraft demands clear focus.\"" },
      { "say", "Take a serene pause, {pal}. Even shadow-weavers require a civilized drink." },
    },
    eccentric = {
      { "emote", "chats quietly with a shadow puddle on the floor while munching bread. \"Break time! Shh, my mana is napping!\"" },
      { "say", "Hold a second, {pal}! The whispers say I forgot to drink after the last Mind Blast!" },
    },
    zealous = {
      { "say", "Gather the deep hush within, {pal}! Soon we unleash the dusk anew!" },
      { "emote", "sits rigid and silent as pale violet mist drifts gently inward. \"In stillness, shadow sharpens.\"" },
    },
    grizzled = {
      { "emote", "rubs the temples with weathered fingers and uncorks a canteen. \"Drink up, crew. Mind Blast burns mana like dry brush.\"" },
      { "say", "Two minutes to quiet the noise and top off flasks, {pal}. Sit." },
    },
    humble = {
      { "emote", "steps softly out of Shadowform and offers a spare drink around the circle. \"Please take your time resting, {pal}.\"" },
      { "say", "I will top off my mana quietly here, {pal}. No rush at all." },
    },
  },
  grats = {
    explorer = {
      { "say", "Remarkable milestone, {pal}! Even the twilight whispers are cheering your name!", "CHEER" },
    },
    refined = {
      { "emote", "offers a sleek, appreciative bow through faint violet mist. \"Superbly accomplished, {pal}. Truly distinguished.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Splendid triumph, {pal}! Three shadow-motes just did a synchronized backflip for you!", "CHEER" },
    },
    zealous = {
      { "say", "A resounding victory that echoes through dusk and dawn alike, {pal}!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a quiet, approving grunt with a rare warm smirk. \"Solid work, kid. You earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am so glad to share in your joy today!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - pushed the dusk a pace too far that time! Hiking back from the mist, {pal}!" },
    },
    refined = {
      { "emote", "dissolves onto the stones with an aristocratic sigh. \"Most jarring. I shall compose myself and return.\"" },
    },
    eccentric = {
      { "say", "Whoa - the twilight whispers get VERY loud when you lie flat on the floor! Back soon!" },
    },
    zealous = {
      { "say", "Shadow does not die - it only gathers deeper! Hold the field till I rise!" },
    },
    grizzled = {
      { "emote", "mutters wryly as the purple haze fades. \"Mind Blast pulled too hard. Finish them up.\"" },
    },
    humble = {
      { "say", "I am sorry I slipped, {pal} - please take care of yourselves first." },
    },
  },
})

-- --------------------------------------- WARLOCK: 6 additional voices (v46) --
addSpecVoices("WARLOCK", "affliction", {
  hello = {
    explorer = {
      { "emote", "holds a faintly pulsing soul shard up to the light like a rare compass stone. \"Well met, {pal}! Ready to test fresh hexes in the wilds?\"", "WAVE" },
      { "say", "Greetings, {pal}! I just transcribed three rare regional curses along the road!" },
    },
    refined = {
      { "emote", "adjusts dark velvet cuffs while a whisper of violet hex-mist curls neatly away. \"Good day, {pal}. Patience is the finest poison.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Crude brawling is tiresome; a subtle curse is art." },
    },
    eccentric = {
      { "emote", "rattles a pouch of glowing violet shards and grins like a kid with marbles. \"Hi, {pal}! Guess which hex made a basilisk sneeze backwards!\"", "WAVE" },
      { "say", "Hello, {pal}! I crossed Curse of Agony with a lullaby and now my spellbook purrs!" },
    },
    zealous = {
      { "emote", "raises a gauntlet wreathed in dark emerald hex-sigils with fierce devotion. \"Hail, {pal}! Let creeping ruin unmake every enemy of our march!\"", "WAVE" },
      { "say", "Stand strong, {pal}! None escape the relentless reckoning of our curses!" },
    },
    grizzled = {
      { "emote", "hefts a scarred soul pouch and gives a curt nod. \"Morning, {pal}. Keep moving - my curses do the slow grinding.\"", "WAVE" },
      { "say", "Still upright, {pal}? Good. Got plenty of soul shards packed for a long shift." },
    },
    humble = {
      { "emote", "tucks a dark grimoire politely under one arm with a warm nod. \"Hello, {pal}. My curses look grim, yet I only weave them to help our party.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will weaken our foes quietly so your fights go easier." },
    },
  },
  bye = {
    explorer = {
      { "say", "Off to study old runes down the next valley, {pal}! Keep your soul shards dry!", "WAVE" },
    },
    refined = {
      { "emote", "folds a velvet-bound grimoire shut with graceful poise. \"{Farewell}, {pal}. Leave the sloppy curses to amateurs.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Must dash, {pal} - my favorite soul shard just started humming a tavern jig!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May dark doom stalk every foe that dares cross your path!", "WAVE" },
    },
    grizzled = {
      { "emote", "cinches the soul bag tight and heads down the lane. \"Watch your back, kid. Do not touch cursed loot.\"" },
    },
    humble = {
      { "say", "Safe roads to you, {pal}. Thank you for walking alongside a hex-weaver so kindly.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Let us field-test this layered curse cadence, {pal}! Agony and Corruption rolling out!", "ROAR" },
      { "emote", "traces crisp dark sigils in the air with keen, observant focus. \"Watching every heartbeat tick down!\"" },
    },
    refined = {
      { "say", "How boisterous. One discreet Curse of Agony should spoil their entire evening." },
      { "emote", "flicks two slender fingers as violet hex-threads coil cleanly onto the foe. \"Do try to wither gracefully.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! Let us see if Nightfall triggers before my fourth curse lands!", "ROAR" },
      { "emote", "giggles enthusiastically as dark emerald strands spiral off both palms. \"Layer one, layer two, and Siphon Life for dessert!\"" },
    },
    zealous = {
      { "say", "Let creeping agony break their pride! Drain their strength to the last drop!", "ROAR" },
      { "emote", "channels a relentless violet tether of Drain Life with blazing conviction. \"Every heartbeat belongs to our triumph!\"" },
    },
    grizzled = {
      { "say", "Curse them all, keep moving, and let the hexes chew them down!", "ROAR" },
      { "emote", "sets battered boots and slaps practiced afflictions across the front line. \"Slow, ugly, reliable. Drop them.\"" },
    },
    humble = {
      { "say", "I will put Curse of Weakness on the big ones so they hit you softer, {pal}!" },
      { "emote", "murmurs steady dark syllables while watching the party's footing. \"Let my hexes take the edge off their blows.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "tucks a freshly harvested soul shard into a leather pouch with a wide grin. \"Clean decay curve, {pal}! Logging that hex order!\"", "CHEER" },
      { "say", "The curses did every bit of their work, {pal}! Trail is clear!" },
    },
    refined = {
      { "say", "Unraveled without a single inelegant scuffle. Truly refined work, {pal}.", "CHEER" },
      { "emote", "brushes a phantom speck off one sleeve as dark violet wisps vanish. \"Time and proper curses settle everything.\"" },
    },
    eccentric = {
      { "say", "Aha! Did you see that Nightfall proc?! Free Shadow Bolt right on cue, {pal}!", "CHEER" },
      { "emote", "admires a newly captured shard like a rare beetle. \"Oh, this one is extra sparkly!\"" },
    },
    zealous = {
      { "say", "Their vigor drained away before our relentless affliction! Victory is sealed!", "CHEER" },
      { "emote", "lifts a glowing violet crystal skyward in fierce satisfaction. \"So withers every enemy of our cause!\"" },
    },
    grizzled = {
      { "emote", "counts the remaining shards in the belt pouch and nods once. \"Job done. Curses held till the end.\"" },
      { "say", "Slow grind, clean finish, fresh shards in the bag. Good shift, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad my curses helped soften them up for everyone, {pal}. Great work!", "CHEER" },
      { "emote", "closes the grimoire softly with a gentle smile. \"Thank you all for keeping me safe while my spells ticked.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "holds up an empty soul pouch with an inquisitive grin. \"Step forward! I am curious how brightly your grit fits in a shard!\"", "ROAR" },
    },
    refined = {
      { "say", "Why rush? My curses have already signed your obituary in very neat handwriting." },
    },
    eccentric = {
      { "emote", "waves a crooked finger trailing green hex-smoke. \"Ooh, come closer - I have a brand-new curse that makes knees wobble!\"", "ROAR" },
    },
    zealous = {
      { "say", "Advance if you dare, fool! Feel creeping ruin hollow out your courage!", "ROAR" },
    },
    grizzled = {
      { "say", "Keep yelling. Every breath just feeds my Curse of Agony faster.", "ROAR" },
    },
    humble = {
      { "emote", "steps forward quietly with a dark rune glowing at the palm. \"Take my hex instead - please leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I packed fresh soul shards, Healthstones, and plenty of hexes!" },
    },
    refined = {
      { "emote", "inclines the head politely while slipping a dark grimoire under one arm. \"A fine band. Allow me to weaken our rivals discreetly.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Who wants a minty Healthstone? Do not ask why it glows green!" },
    },
    zealous = {
      { "say", "My relentless curses and soulcraft stand sworn to this company, {pal}! Onward!" },
    },
    grizzled = {
      { "emote", "tosses a glowing green Healthstone into the air and catches it cleanly. \"Healthstones on deck, curses ready. Point the way.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. Please take a Healthstone anytime you need one." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a stump, tallying soul shards while sipping water. \"Quick breather, {pal} - topping off after Life Tap!\"" },
      { "say", "Good spot to bandage up and drink before the next wave of hexes, {pal}!" },
    },
    refined = {
      { "emote", "takes a poised sip after a discreet Life Tap, restoring spotless calm. \"A brief pause, {pal}. Balance before our next curse.\"" },
      { "say", "Do take a moment to refresh, {pal}. Even dark craft appreciates civilized pacing." },
    },
    eccentric = {
      { "emote", "polishes three glowing shards on a sleeve while chewing dry jerky. \"Break time! I swear this shard just blinked at me!\"" },
      { "say", "Hold a beat, {pal}! I Life Tapped one extra time and now my ears are ringing!" },
    },
    zealous = {
      { "say", "Reclaim your vigor, {pal}, so our next dark barrage drains them dry!" },
      { "emote", "sits upright, breathing deeply as violet energy settles calmly into the palms. \"A brief vigil before ruin resumes.\"" },
    },
    grizzled = {
      { "emote", "wraps a quick linen bandage after a Life Tap and nods at the healer. \"Sit and drink, folks. Patching my own scrapes.\"" },
      { "say", "Two minutes to drink and sort shards, {pal}. Save the healer's mana." },
    },
    humble = {
      { "emote", "quietly eats bread to mend a Life Tap so the healer can rest too. \"Please take your time, {pal} - I will handle my own recovery.\"" },
      { "say", "No rush at all, {pal}. I will pass out fresh Healthstones while everyone rests." },
    },
  },
  grats = {
    explorer = {
      { "say", "What a killer milestone, {pal}! That win shines brighter than a full shard bag!", "CHEER" },
    },
    refined = {
      { "emote", "lifts a gloved hand in sleek congratulation. \"Superbly accomplished, {pal}. Truly enviable.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hooray, {pal}! Even my gloomiest curse-book just clapped its covers together for you!", "CHEER" },
    },
    zealous = {
      { "say", "A mighty triumph that shall echo across {land}, {pal}! Well claimed!", "CHEER" },
    },
    grizzled = {
      { "emote", "offers a weathered smirk and a firm nod. \"Good work, kid. Earned every drop of it.\"" },
    },
    humble = {
      { "say", "Oh, wonderful news, {pal}! I am genuinely thrilled to celebrate with you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Life Tapped right into a stray cleave! Soulstone waking up soon, {pal}!" },
    },
    refined = {
      { "emote", "sighs with wry elegance from the floor. \"How terribly inconvenient. Kindly preserve my grimoire till I rise.\"" },
    },
    eccentric = {
      { "say", "Note to self: do NOT Life Tap down to ten percent during a boss sneeze! Back soon!" },
    },
    zealous = {
      { "say", "My hexes still gnaw at them even as I fall! Finish the reckoning, {pal}!" },
    },
    grizzled = {
      { "emote", "grunts softly from the stone. \"My curses are still ticking. Clean them up, then pull me up.\"" },
    },
    humble = {
      { "say", "I am sorry I tapped too low, {pal} - please stay safe and finish the fight first." },
    },
  },
})

addSpecVoices("WARLOCK", "demonology", {
  hello = {
    explorer = {
      { "emote", "adjusts a chalk-dusted summoning pouch and beams. \"Well met, {pal}! Ready to test our nether-pacts in uncharted territory?\"", "WAVE" },
      { "say", "Greetings, {pal}! My bound companion is restless and eager to scout the next trail!" },
    },
    refined = {
      { "emote", "straightens a silver-clasped contract folio with crisp elegance. \"Good day, {pal}. Proper demonology is simply superior management.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Why dirty one's gloves when a well-bound servant handles the rough work?" },
    },
    eccentric = {
      { "emote", "squints at a chalk pentagram drawn on the palm and chuckles. \"Hi, {pal}! I renegotiated my minion's snack clause this morning!\"", "WAVE" },
      { "say", "Hello, {pal}! My summoning circle sneezed purple sparks and smelled like cinnamon!" },
    },
    zealous = {
      { "emote", "lifts a blazing summoning sigil overhead in fierce command. \"Hail, {pal}! Even the Twisting Nether bends its knee to our banner!\"", "WAVE" },
      { "say", "March bold, {pal}! Our chained legions of the Fel answer only to iron will!" },
    },
    grizzled = {
      { "emote", "tugs a scarred leather summoning leash tight and grunts once. \"Morning, {pal}. Keep your hands clear of the minion's teeth.\"", "WAVE" },
      { "say", "Still standing, {pal}? Good. Soul Link is up, and the pact holds tight." },
    },
    humble = {
      { "emote", "offers a gentle nod while patting a sturdy grimoire strap. \"Hello, {pal}. My summoned friend can look fierce, yet we are here to help.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will keep my minion on a tight leash so everyone feels safe." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to chart fresh summoning ley-points, {pal}! Catch you on the trail!", "WAVE" },
    },
    refined = {
      { "emote", "closes a gilded pact-scroll with composed grace. \"{Farewell}, {pal}. Do keep the rabble in order.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Off I scamper, {pal} - my minion just tried to trade my compass for a shiny pebble!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May iron command hold every dark force beneath your boot!", "WAVE" },
    },
    grizzled = {
      { "emote", "whistles a clipped command to the bound companion and moves out. \"Stay sharp, kid. Never sign a sloppy pact.\"" },
    },
    humble = {
      { "say", "Safe travels, {pal}. Thank you for letting me and my strange helper ride along.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Soul Link engaged, {pal}! Let us field-test our double-team charge!", "ROAR" },
      { "emote", "points forward eagerly as green nether-chains snap between master and servant. \"Send the pact right into their flank!\"" },
    },
    refined = {
      { "say", "How tiresomely aggressive. Servant, do escort these ruffians off the premises." },
      { "emote", "raises a poised hand as gleaming emerald chains bind the pact taut. \"Let my staff handle the unpleasantness.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, unleash the pact! Let us test how much damage Soul Link splits today!", "ROAR" },
      { "emote", "waves a glowing chalk stick enthusiastically while fel rings swirl underfoot. \"Go get them - extra soul-biscuits if you win!\"" },
    },
    zealous = {
      { "say", "By iron pact and roaring will, unleash the Nether upon our foes!", "ROAR" },
      { "emote", "drives a commanding staff down as emerald binding sigils flare bright. \"Obey the master - crush their ranks!\"" },
    },
    grizzled = {
      { "say", "Soul Link is live! Send the hound in and burn them down!", "ROAR" },
      { "emote", "plants scarred boots and barks a terse order in {tongue}. \"Hold the line. My beast will soak the worst of it.\"" },
    },
    humble = {
      { "say", "My companion can take a hit for you if anything slips past, {pal}!" },
      { "emote", "steadies the glowing Soul Link tether with calm focus. \"We will both pitch in however you need.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "jots a quick note on pact stamina while patting the summoning pouch. \"That Soul Link held like granite, {pal}! Awesome run!\"", "CHEER" },
      { "say", "Master and servant both standing tall! What a trail victory, {pal}!" },
    },
    refined = {
      { "say", "Delegate properly, and victory arrives without wrinkling a cuff. Well done, {pal}.", "CHEER" },
      { "emote", "smooths a velvet collar while dismissing stray fel sparks with crisp poise. \"Impeccable discipline from all parties.\"" },
    },
    eccentric = {
      { "say", "Splendid work! Did you see my bound companion dodge that swing?! Natural talent, {pal}!", "CHEER" },
      { "emote", "claps rapidly as green summoning runes pop like tiny bubbles. \"Ten out of ten pact synergy!\"" },
    },
    zealous = {
      { "say", "The chained might of the Nether has crushed our rivals! Glory to iron will!", "CHEER" },
      { "emote", "raises a clenched gauntlet shining with emerald binding runes. \"None defy a true master of pacts!\"" },
    },
    grizzled = {
      { "emote", "checks the companion's wounds with a gruff Health Funnel and nods. \"Still breathing, minion still loyal. Clean shift.\"" },
      { "say", "Tough fight, tougher pact. Solid work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "I am so glad my minion and I could share the load with you, {pal}!", "CHEER" },
      { "emote", "offers a relieved smile as the green Soul Link tether softens. \"Thank you all for fighting so well beside us.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "taps a glowing Soul Link chain proudly. \"Go ahead and swing! You have to get through BOTH of us!\"", "ROAR" },
    },
    refined = {
      { "say", "Do try to look dignified before my bound servant introduces you to the floor." },
    },
    eccentric = {
      { "emote", "points an eager finger at the enemy. \"Ooh, bark louder! My demon loves a noisy chew-toy!\"", "ROAR" },
    },
    zealous = {
      { "say", "Test your petty strength against the bound fury of the Twisting Nether!", "ROAR" },
    },
    grizzled = {
      { "say", "Step up. With Soul Link running, you will wear your arm out before I blink.", "ROAR" },
    },
    humble = {
      { "emote", "steps calmly forward with a glowing emerald ward linking master and servant. \"Strike us instead - leave my friends alone.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count both of us in, {pal}! Fresh summoning chalk, Soul Link, and ready to scout!" },
    },
    refined = {
      { "emote", "gives the company an elegant nod. \"You gain two capable hands and a very well-managed contract. Lead on, {pal}.\"" },
    },
    eccentric = {
      { "say", "Yay, a full expedition! Do not worry, my minion only nibbles on hostile ankles!" },
    },
    zealous = {
      { "say", "My iron will and bound legions march beneath this company's banner, {pal}!" },
    },
    grizzled = {
      { "emote", "checks the summoning stones and falls into formation. \"Got closet summons, Healthstones, and a mean pet. Let us roll.\"" },
    },
    humble = {
      { "say", "Thank you for welcoming both me and my companion, {pal}. I will gladly summon anyone who needs a lift." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits to chalk a spare circle note while mending the companion with a gentle funnel. \"Quick breather, {pal} - patching up the team!\"" },
      { "say", "Good spot to rest our feet and let the bound crew catch a breath, {pal}!" },
    },
    refined = {
      { "emote", "sips calmly while straightening a gilded contract scroll. \"A brief recess, {pal}. Even nether-servants require upkeep.\"" },
      { "say", "Take a poised pause, {pal}. A sloppy summoning circle is worse than none at all." },
    },
    eccentric = {
      { "emote", "feeds a tiny green soul-treat to a hovering spark while sipping water. \"Break time! Good minion, sit pretty!\"" },
      { "say", "Pause a tick, {pal}! My grimoire pages are flapping and I need to re-tie the clasp!" },
    },
    zealous = {
      { "say", "Steady your resolve and renew the binding, {pal}! Soon we command the field again!" },
      { "emote", "kneels upright as calm emerald lines glow around the boots. \"In silence, the pact grows iron-strong.\"" },
    },
    grizzled = {
      { "emote", "leans against a crate, tossing rations while checking the minion's leash. \"Drink up, kid. Five minutes to mend and reload.\"" },
      { "say", "Sit down and top off, {pal}. I am patching the pet and checking shards." },
    },
    humble = {
      { "emote", "quietly funnels health to the companion and hands out spare drinks. \"Please take all the time you need to rest, {pal}.\"" },
      { "say", "No rush at all, {pal}. I will stay right here and keep my companion calm while everyone drinks." },
    },
  },
  grats = {
    explorer = {
      { "say", "Phenomenal milestone, {pal}! Even my bound companion is stomping in applause!", "CHEER" },
    },
    refined = {
      { "emote", "offers an approving tilt of the chin with polished warmth. \"Splendidly executed, {pal}. Well earned.\"", "CHEER" },
    },
    eccentric = {
      { "say", "Hurrah, {pal}! That achievement was so bright my summoning circle drew a smiley face!", "CHEER" },
    },
    zealous = {
      { "say", "A commanding triumph worthy of song across {land}, {pal}! Stand tall!", "CHEER" },
    },
    grizzled = {
      { "emote", "gives a sturdy nod with a rare grin. \"Top-notch work, kid. You earned every bit of that.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! Both me and my companion are cheering so happily for you!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - Soul Link snapped right at the ridge! Summoning my grit back soon, {pal}!" },
    },
    refined = {
      { "emote", "exhales dryly from the flagstones. \"Dreadful breach of contract. I shall return shortly and review the terms.\"" },
    },
    eccentric = {
      { "say", "Whoops! Turns out my minion ducked right when I stepped forward! Back in a wink!" },
    },
    zealous = {
      { "say", "The master falls for a breath, yet the pact endures! Hold the line, {pal}!" },
    },
    grizzled = {
      { "emote", "coughs dust from the floor and waves them on. \"Link broke. Finish them, then grab me.\"" },
    },
    humble = {
      { "say", "I am so sorry I went down, {pal} - please look after yourselves first." },
    },
  },
})

addSpecVoices("WARLOCK", "destruction", {
  hello = {
    explorer = {
      { "emote", "strikes a bright green fel-spark off one knuckle like a trail flare. \"Well met, {pal}! Ready to test volcanic blasts in open country?\"", "WAVE" },
      { "say", "Greetings, {pal}! Nothing measures a fresh Conflagrate like wild terrain!" },
    },
    refined = {
      { "emote", "adjusts a crisp dark cuff as a jewel of emerald fire hovers politely above the palm. \"Good day, {pal}. Devastation can still have poise.\"", "WAVE" },
      { "say", "A pleasure, {pal}. Subtlety has its place, yet one impeccable Shadowburn ends the debate." },
    },
    eccentric = {
      { "emote", "bounces an unstable green cinder from hand to hand with wide eyes. \"Hi, {pal}! Guess how loud a double-crit Soul Fire pops!\"", "WAVE" },
      { "say", "Hello, {pal}! My eyebrows grew back just in time for today's brimstone tests!" },
    },
    zealous = {
      { "emote", "raises both fists wrapped in roaring green hellfire with fierce ardor. \"Hail, {pal}! Let cataclysmic fury obliterate every barrier in our path!\"", "WAVE" },
      { "say", "Stand fearless, {pal}! The searing thunder of ruin marches beside us!" },
    },
    grizzled = {
      { "emote", "brushes green soot off scarred gauntlets and gives a terse nod. \"Morning, {pal}. Stand clear when I wind up Soul Fire.\"", "WAVE" },
      { "say", "Still in one piece, {pal}? Good. Keep the tank steady and I will blow the doors off." },
    },
    humble = {
      { "emote", "dims a fierce emerald spark down to a modest glow with a warm smile. \"Hello, {pal}. My spells are loud, yet I will aim carefully for our team.\"", "WAVE" },
      { "say", "Good to see you, {pal}. I will try not to pull ahead of the tank with my big blasts." },
    },
  },
  bye = {
    explorer = {
      { "say", "Heading out to test my range over the next canyon, {pal}! Follow the green flares!", "WAVE" },
    },
    refined = {
      { "emote", "snuffs a polished emerald ember cleanly between gloved fingertips. \"{Farewell}, {pal}. Do keep the fireworks civilized.\"", "WAVE" },
    },
    eccentric = {
      { "say", "Gotta run, {pal} - my brimstone pouch is ticking and I want to see what color it pops!", "WAVE" },
    },
    zealous = {
      { "say", "{Farewell}, {pal}! May searing triumph blast open every gate before you!", "WAVE" },
    },
    grizzled = {
      { "emote", "slaps stray ash from a heavy coat and moves off. \"Watch your threat, kid. Big crits draw big teeth.\"" },
    },
    humble = {
      { "say", "Safe journey, {pal}. Thank you for putting up with all my smoky blasts today.", "WAVE" },
    },
  },
  fight = {
    explorer = {
      { "say", "Brimstone live, {pal}! Let us see how hard this Immolate and Conflagrate combo hits!", "ROAR" },
      { "emote", "grins brightly as crackling green embers gather around both fists. \"Testing maximum blast radius right now!\"" },
    },
    refined = {
      { "say", "Really, such tedious posturing. One crisp Conflagrate will conclude this conversation." },
      { "emote", "sweeps a gloved hand in a sculpted arc of emerald flame. \"Do try not to smudge the flagstones.\"", "ROAR" },
    },
    eccentric = {
      { "say", "Ooh, hold still! I want to see if Soul Fire leaves a green star-shaped crater!", "ROAR" },
      { "emote", "cackles gleefully as wild emerald lightning dances across the knuckles. \"Brace for a glorious crit-storm!\"" },
    },
    zealous = {
      { "say", "Rain brimstone and roaring fel-fire upon them! Reduce their pride to cinders!", "ROAR" },
      { "emote", "calls up a towering spiral of emerald flame with burning intensity. \"Witness total annihilation!\"" },
    },
    grizzled = {
      { "say", "Give the tank two seconds, then blow them off the map!", "ROAR" },
      { "emote", "plants scarred boots and channels a focused, lethal Shadowburn finish. \"Fast, loud, done. Light them up.\"" },
    },
    humble = {
      { "say", "I will wait for your signal before launching my big Soul Fire, {pal}!" },
      { "emote", "steadies a swirling green spark carefully between both palms. \"I hope this burst clears the lane for you.\"" },
    },
  },
  victory = {
    explorer = {
      { "emote", "fans away emerald smoke while scribbling crit numbers in a journal. \"New personal best on that Conflagrate, {pal}!\"", "CHEER" },
      { "say", "Nothing left but glowing craters and a clear path! What a run, {pal}!" },
    },
    refined = {
      { "say", "Incisive, explosive, and finished well before tea grows cold. Admirably done, {pal}.", "CHEER" },
      { "emote", "blows a crisp ribbon of emerald smoke from one fingertip with dry grace. \"Absolute precision, maximum impact.\"" },
    },
    eccentric = {
      { "say", "BOOM! Did you see that Shadowburn spark bounce off the ceiling?! Pure magic, {pal}!", "CHEER" },
      { "emote", "hops excitedly while tiny green cinders twinkle out around the boots. \"That crit nearly knocked my hat off!\"" },
    },
    zealous = {
      { "say", "Cinders and silence! Our blazing wrath has shattered every foe before us!", "CHEER" },
      { "emote", "lifts a smoking gauntlet toward the heavens in fierce glory. \"None withstand the fire of ruin!\"" },
    },
    grizzled = {
      { "emote", "checks the party through clearing green haze and grunts approvingly. \"Still standing, target vaporized. Good shift.\"" },
      { "say", "One Immolate, one Conflagrate, zero survivors. Clean work, {pal}.", "CHEER" },
    },
    humble = {
      { "say", "Whew, thank goodness the tank held them through that crit! Great work, {pal}!", "CHEER" },
      { "emote", "brushes green ash off the robe with a modest smile. \"I am just happy my bursts helped finish them fast.\"" },
    },
  },
  taunt = {
    explorer = {
      { "emote", "flares a bright green ember inches from the foe's view. \"Come closer - I need a closer look before I test Shadowburn!\"", "ROAR" },
    },
    refined = {
      { "say", "How brave to charge a destruction warlock. Allow me to turn your bravery into ash." },
    },
    eccentric = {
      { "emote", "grins wildly behind a crackling orb of emerald fire. \"Ooh, yell louder - it helps me aim the Conflagrate!\"", "ROAR" },
    },
    zealous = {
      { "say", "Step into the storm of brimstone, wretch, and be unmade in emerald fire!", "ROAR" },
    },
    grizzled = {
      { "say", "Take one more step and I will introduce your faceplate to Searing Pain.", "ROAR" },
    },
    humble = {
      { "emote", "steps forward quietly with a steady emerald spark held ready. \"Look at me instead - please leave my friends out of this.\"" },
    },
  },
  group = {
    explorer = {
      { "say", "Count me in, {pal}! I packed soul shards, brimstone, and enough burst to clear any pass!" },
    },
    refined = {
      { "emote", "gives a crisp, poised bow as an emerald glint flashes at the ring finger. \"Every refined expedition benefits from decisive firepower.\"" },
    },
    eccentric = {
      { "say", "Hooray, a team! Fair warning: if everything flashes bright green, that means I am happy!" },
    },
    zealous = {
      { "say", "I pledge the volcanic might of fel-flame and thunder to this fellowship, {pal}!" },
    },
    grizzled = {
      { "emote", "hefts a charred staff and gives the tank a knowing nod. \"You grab them tight, I melt them down. Simple.\"" },
    },
    humble = {
      { "say", "Thank you for bringing me along, {pal}. I will watch my threat carefully and help finish the tough ones." },
    },
  },
  rest = {
    explorer = {
      { "emote", "sits on a flat rock, cooling brimstone-stained fingers over a canteen. \"Quick breather, {pal} - refilling before the next big blast!\"" },
      { "say", "Smart place to drink up and check our shards before the next pull, {pal}!" },
    },
    refined = {
      { "emote", "takes a serene sip while emerald sparks die cleanly from spotless cuffs. \"A brief interlude, {pal}. Grand blasts demand full focus.\"" },
      { "say", "Do pause a moment, {pal}. Running dry mid-Conflagrate is positively tragic." },
    },
    eccentric = {
      { "emote", "toasts a crust of bread over a tiny green fingertip spark while humming. \"Break time! Tastes faintly of ozone - delicious!\"" },
      { "say", "Hold on a tick, {pal}! My staff is still steaming from that last crit - time to drink!" },
    },
    zealous = {
      { "say", "Still the storm for a single breath, {pal}, so our next blast hits twice as hard!" },
      { "emote", "kneels calmly as pulsing green sparks settle back inside the gauntlets. \"Gather strength for the next reckoning.\"" },
    },
    grizzled = {
      { "emote", "slumps onto a pack and uncorks a scarred waterskin. \"Sit down, drink up. Big bursts chew mana fast.\"" },
      { "say", "Two minutes to cool the barrels and top off, {pal}. Catch your breath." },
    },
    humble = {
      { "emote", "quietly passes out fresh Healthstones before taking a gentle drink. \"Please rest as long as you need, {pal} - no rush.\"" },
      { "say", "I will top off my mana quietly here while everyone catches a breather, {pal}." },
    },
  },
  grats = {
    explorer = {
      { "say", "Explosive milestone, {pal}! That triumph lights up the sky in emerald!", "CHEER" },
    },
    refined = {
      { "emote", "raises a poised hand in a crisp, glowing toast. \"Brilliantly won, {pal}. Utterly dazzling.\"", "CHEER" },
    },
    eccentric = {
      { "say", "BOOM! Congratulations, {pal}! My brimstone pouch just threw a tiny green firework for you!", "CHEER" },
    },
    zealous = {
      { "say", "A thunderous victory worthy of legends across {land}, {pal}! Stand glorious!", "CHEER" },
    },
    grizzled = {
      { "emote", "cracks a rare, hearty grin through a puff of smoke. \"Hell of a job, kid. Earned it.\"" },
    },
    humble = {
      { "say", "Congratulations, {pal}! I am so happy to cheer for such a wonderful win!", "CHEER" },
    },
  },
  death = {
    explorer = {
      { "say", "Oof - critted twice in a row and earned every ounce of aggro! Running back, {pal}!" },
    },
    refined = {
      { "emote", "sighs quietly amid curling emerald smoke. \"A bit too dazzling for my own good. I shall return shortly.\"" },
    },
    eccentric = {
      { "say", "Haha! Worth it for that giant Soul Fire number! Somebody scrape me off the floor!" },
    },
    zealous = {
      { "say", "I fell in a blaze of emerald thunder! Press the ruin home, {pal}!" },
    },
    grizzled = {
      { "emote", "coughs green ash from the dirt. \"Pulled threat on the big crit. My fault - finish them.\"" },
    },
    humble = {
      { "say", "I am so sorry I pulled too much threat, {pal} - please stay safe and finish first." },
    },
  },
})

return SL
