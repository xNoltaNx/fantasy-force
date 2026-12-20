-- FantasyForce RP class callouts: speaks-only class callout lines for the eight classes beyond Mage
-- (WARLOCK, PRIEST, DRUID, SHAMAN, PALADIN, HUNTER, ROGUE, WARRIOR) across all seven RP voices
-- (honorable, boisterous, mystic, cunning, grim, jovial, spiritual).
-- Pure Lua 5.1 data, 7-bit ASCII, gender-neutral, valid R.ANIMS tokens only. Merged cleanly into
-- RpClasses' C.LINES[CLASS][key] on load (leaving Mage's existing C.LINES.MAGE.mage untouched).

local _, ns = ...
local C = type(ns) == "table" and ns.RpClasses
if type(C) ~= "table" or type(C.LINES) ~= "table" then return end

local CC = {}
ns.RpClassCallouts = CC

CC.LINES = {
  -- ================================================================= WARLOCK ==
  WARLOCK = {
    honorable = {
      { "say", "I bind dark fire so {folk} never have to touch it. Summons, healthstones, soulstones: ask, {pal}.", "BOW" },
      { "emote", "lifts a glowing violet shard in an open palm. \"A warlock's burden is service. Name your need.\"", "NOD" },
      { "say", "Summoning portals, soulstones for the healer, and shadow to break the foe. This {race} stands ready." },
      { "emote", "inclines the head calmly toward %t. \"Need a summon or a healthstone, %t? Speak, and it is yours.\"", "BOW" },
      { "say", "Fear not the fel beside you, %t. Every curse and stone I carry is sworn to keep our line standing." },
    },
    boisterous = {
      { "say", "Who needs a warlock, {pal}? Summons! Healthstones! Demons on a short leash! Step right up!", "FLEX" },
      { "emote", "taps a pocket rattling with soul shards and grins wide. \"Fresh green cookies and dark fire for everyone!\"", "LAUGH" },
      { "say", "No road is too long when this {race} warlock pulls the whole squad through a rift! Shout when ready!" },
      { "emote", "points a crackling violet finger toward %t and laughs. \"Looking parched, %t? Catch a healthstone!\"", "CHUCKLE" },
      { "say", "Stick close to me, %t! My demons bite hard, my soulstones save lives, and my summons beat walking!", "CHEER" },
    },
    mystic = {
      { "say", "I heard the call through the twisting dark, {pal}. Summons, stones, and bound whispers await.", "NOD" },
      { "emote", "turns a pale violet shard between slow fingers. \"Shadow answers those who listen. Ask what you need.\"" },
      { "say", "Between {land} and the Nether runs a thin seam, {pal}. This {race} warlock walks it so you do not." },
      { "emote", "gazes past %t toward a faint purple spark in the air. \"A soulstone or a rift, %t? Fate says soon.\"" },
      { "say", "Speak the name of who is far away, %t. The dark weaves a doorway when a warlock calls." },
    },
    cunning = {
      { "say", "Summons, healthstones, soulstones - all priced to move, {pal}. Shards do not farm themselves.", "CHUCKLE" },
      { "emote", "flips a humming soul shard across the knuckles. \"Need a warlock? Mind the fine print, and bring two clickers.\"" },
      { "say", "This {race} bends demons to a contract before breakfast. Imagine what I can do for your raid, {pal}." },
      { "emote", "winks sharply at %t and taps a green stone. \"First healthstone is courtesy, %t. Next one costs a favor.\"" },
      { "say", "Running late, %t? Whisper this warlock and I will fold half the continent for a modest tip." },
    },
    grim = {
      { "say", "Warlock. Shards packed, curses ready, demons bound. Point me at the problem." },
      { "emote", "weighs a cold soul shard in one gloved hand. \"Healthstones, soulstones, summons. Ask before the pull.\"", "NOD" },
      { "say", "The dark takes a toll, {pal}. Better this {race} pays it than the rest of {folk}." },
      { "emote", "meets %t's gaze without blinking. \"Take a stone, %t. When things go sour, you will want it.\"" },
      { "say", "Stay alive, %t. Soulstones buy one second chance, not a habit." },
    },
    jovial = {
      { "say", "Need a warlock, {pal}? Got green healthstones, shiny soulstones, and a very grumpy imp ready to help!", "WAVE" },
      { "emote", "grins, {feature} showing, while juggling two glowing shards. \"Summons on demand, just find two helpers!\"", "CHUCKLE" },
      { "say", "This {race} warlock keeps the company stocked with stones and shortcuts from {home} to the boss room!" },
      { "emote", "waves cheerfully toward %t as a small fel spark pops overhead. \"Need a green snack, %t? Just holler!\"", "WAVE" },
      { "say", "Do not mind the smell of brimstone, %t - my soulstones are top shelf and my portals never bite!", "LAUGH" },
    },
    spiritual = {
      { "say", "Even shadow can serve {folk} when held with humility, {pal}. Ask for a stone or summon in peace.", "BOW" },
      { "emote", "bows the head over a quiet violet shard. \"May {spirits} keep my will clear while I bind what others fear.\"", "NOD" },
      { "say", "A soulstone is a vigil against the dark, {pal}. This {race} keeps watch so our friends rise again." },
      { "emote", "offers a cupped hand gently toward %t. \"Walk protected, %t. Take my stone and my steady ward.\"", "BOW" },
      { "say", "May {spirits} guard your path, %t. Call on this warlock whenever a stone or rift can ease the road." },
    },
  },

  -- ================================================================= PRIEST ==
  PRIEST = {
    honorable = {
      { "say", "My faith and my hands stand in service to {folk}. Fortitude, shields, and mending: call on me, {pal}.", "BOW" },
      { "emote", "lifts a staff with calm resolve, a warm glow answering. \"None falls forgotten while I draw breath.\"", "SALUTE" },
      { "say", "Whether by Light or solemn shadow, this {race} priest keeps the line unbroken. Name your need." },
      { "emote", "places a steady hand over the heart facing %t. \"Stand firm, %t. My wards and prayers are yours.\"", "BOW" },
      { "say", "You need not carry every wound alone, %t. Fight with honor, and I will mend what breaks." },
    },
    boisterous = {
      { "say", "Step up for Fortitude and top-grade healing, {pal}! Nobody dies on this {race} priest's watch!", "FLEX" },
      { "emote", "thumps a staff against the stone with a bright flash. \"Shields! Mending! Big prayers and louder cheers!\"", "CHEER" },
      { "say", "Got a bruise, a curse, or a whole raid standing in fire? Ha! Call the priest, {pal}!", "LAUGH" },
      { "emote", "grins huge at %t and raises a glowing hand. \"Swing big, %t! My shields are thicker than castle walls!\"", "CHUCKLE" },
      { "say", "Charge right in, %t! If anything scratches your armor, this priest patches it faster than you can blink!" },
    },
    mystic = {
      { "say", "Light and shadow are two halves of one breath, {pal}. Seek this {race} priest when balance wavers.", "NOD" },
      { "emote", "closes the eyes as pale silver light gathers along the fingers. \"The mind and body both mend in stillness.\"" },
      { "say", "A whisper of spirit, a shield of quiet will - call when the threads fray beyond {home}." },
      { "emote", "watches %t with serene, knowing eyes. \"Your spirit runs deep, %t. Let my wards steady your stride.\"" },
      { "say", "Even in deep shadow, %t, a clear mind finds the way. Ask, and this priest will lend clarity." },
    },
    cunning = {
      { "say", "Fortitude, shields, and keeping you upright - all included, {pal}. Just do not make my mana cry.", "CHUCKLE" },
      { "emote", "counts a neat bundle of candles and smiles sideways. \"Priest for hire. Standing out of fire earns a discount.\"" },
      { "say", "This {race} priest remembers who shares water and who pulls extra packs, {pal}. Choose wisely." },
      { "emote", "sizes up %t with a wry grin. \"Keep the trouble off my robes, %t, and I will keep your health bar full.\"" },
      { "say", "Need a shield or a quick patch, %t? Speak nicely to the priest - resurrection takes ten long seconds." },
    },
    grim = {
      { "say", "Priest. Fortitude up, heals ready, shadow sharp. Keep moving and stay in sight." },
      { "emote", "checks the candles at the belt with a steady frown. \"I pull folks back from the edge. Do not test it.\"", "NOD" },
      { "say", "Light mends bone, shadow breaks minds. This {race} knows both, {pal}." },
      { "emote", "gives %t a brief, measured nod. \"Hold your ground, %t. I will keep you breathing as long as my mana lasts.\"" },
      { "say", "Do not waste my shield, %t. Stand smart and we both walk out." },
    },
    jovial = {
      { "say", "Need a priest, {pal}? Fresh Fortitude, cozy shields, and zero lectures about standing in trouble!", "WAVE" },
      { "emote", "twirls a staff and beams, {feature} showing. \"Healing, buffs, and a friendly word whenever you need one!\"", "LAUGH" },
      { "say", "This {race} priest keeps {folk} patched up from {home} to the deepest vault. Just give a shout!" },
      { "emote", "gives %t a warm grin as a gentle gold spark dances on the palm. \"Looking sturdy, %t - want a buff?\"", "WAVE" },
      { "say", "You swing the steel, %t, and I will handle the scrapes and bruises! Best deal in {land}!" },
    },
    spiritual = {
      { "say", "May {spirits} speak through every ward I raise, {pal}. Ask for Fortitude or healing, freely given.", "BOW" },
      { "emote", "bows the head with palms joined in quiet grace. \"By {spirits}, this vessel mends the weary and shields the brave.\"", "BOW" },
      { "say", "Every prayer is a bridge between {folk} and peace. This {race} priest walks beside you in faith." },
      { "emote", "lifts a gentle blessing toward %t. \"May {spirits} fortify your bone and calm your heart, %t.\"", "NOD" },
      { "say", "Walk without fear, %t. As long as grace fills my hands, no wound has the final word." },
    },
  },

  -- ================================================================== DRUID ==
  DRUID = {
    honorable = {
      { "say", "The wild answers those who guard it. Mark, thorns, claw, or bloom: this {race} druid stands with {folk}.", "BOW" },
      { "emote", "presses a hand to the earth, then rises tall. \"By root and starlight, I lend my strength to the company.\"", "SALUTE" },
      { "say", "Bear to shield, cat to strike, life to mend - a druid fills whatever gap honor demands, {pal}." },
      { "emote", "inclines the head with quiet respect toward %t. \"Need Mark of the Wild or swift aid, %t? Only ask.\"", "BOW" },
      { "say", "Stand steady beside me, %t. The patience of stone and the swiftness of claw watch over our line." },
    },
    boisterous = {
      { "say", "Need a druid, {pal}? Bear! Cat! Moonfire! Healing! I am practically a whole party in one pair of boots!", "FLEX" },
      { "emote", "thumps the chest and lets out a playful growl. \"Claws sharp, antlers proud, Mark of the Wild for all!\"", "ROAR" },
      { "say", "Nobody shifts faster or hits harder across {land} than this {race} druid! Name the shape you need!", "LAUGH" },
      { "emote", "grins wide at %t with a leaf tucked behind one ear. \"Want Mark of the Wild, %t, or a bear to wrestle?\"", "CHUCKLE" },
      { "say", "Stick with me, %t! If the fight gets wild, I grow fur and double in size!", "CHEER" },
    },
    mystic = {
      { "say", "The Emerald Dream murmurs beneath every stone, {pal}. Seek this {race} druid for Mark, stars, or mending.", "NOD" },
      { "emote", "traces a crescent in the air as faint silver leaf-light drifts. \"Every season turns; every shape serves.\"" },
      { "say", "From {land} to Moonglade, the old roots remember {folk}. Call when you need nature's ward." },
      { "emote", "studies %t with calm, moonlit eyes. \"The wild marks a steady path for you, %t. Walk with its blessing.\"" },
      { "say", "When your mana runs dry or a companion falls, %t, whisper to the roots - this druid listens." },
    },
    cunning = {
      { "say", "Tank, healer, prowler, caster - pick a role, {pal}. This {race} druid bills for versatility.", "CHUCKLE" },
      { "emote", "rolls a thornroot seed between two fingers and smirks. \"Mark, Innervate, Rebirth. Name your crisis.\"" },
      { "say", "Why bring one trick when a druid carries five shapes and a quiet escape out of {land}, {pal}?" },
      { "emote", "gives %t a sly grin. \"Keep the healers happy, %t, and maybe that Innervate lands on your head.\"" },
      { "say", "Need a sneaky cat or a sturdy bear, %t? Point the way and leave the messy paw-work to me." },
    },
    grim = {
      { "say", "Druid. Mark, Innervate, Rebirth, and teeth when needed. Keep your footing." },
      { "emote", "rolls the shoulders as a low feral rumble echoes in the chest. \"Claw or mend. Say which.\"", "NOD" },
      { "say", "Nature is not gentle, {pal}. This {race} borrows its fangs and its stubbornness both." },
      { "emote", "fixes a steady gaze on %t. \"If you drop, %t, Rebirth only comes once. Make it count.\"" },
      { "say", "Stay clear of the thorns, %t, and stay close to the wild when the pull turns ugly." },
    },
    jovial = {
      { "say", "Need a druid, {pal}? Fresh Mark of the Wild, prickly Thorns, and a very enthusiastic bear ready to go!", "WAVE" },
      { "emote", "grins, {feature} showing, and flicks a tiny green bloom into the air. \"Whatever the group needs, I shift to fit!\"", "CHUCKLE" },
      { "say", "This {race} druid brings a piece of {land} everywhere we roam - buffs, blooms, and big paws!" },
      { "emote", "waves warmly toward %t. \"Care for a fresh Mark of the Wild, %t? Goes great with any armor!\"", "WAVE" },
      { "say", "Do not worry if I suddenly turn into a giant bear, %t - that just means we are having fun!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless the cycle of root and star, {pal}. Ask this {race} druid for Mark or mending in peace.", "BOW" },
      { "emote", "bows low to the earth and lifts open palms shimmering with emerald light. \"All life shares one breath.\"", "BOW" },
      { "say", "By {spirits}, the wild gives strength to the weary and shelter to {folk}. I serve its balance." },
      { "emote", "offers a serene nod toward %t. \"May {spirits} wrap you in bark, wind, and gentle grace, %t.\"", "NOD" },
      { "say", "Walk lightly and stand strong, %t. The wild watches over every step we take together." },
    },
  },

  -- ================================================================= SHAMAN ==
  SHAMAN = {
    honorable = {
      { "say", "Earth, fire, water, and wind answer our call. This {race} shaman stands ready for {folk}, {pal}.", "BOW" },
      { "emote", "strikes the butt of a carved totem lightly to the floor. \"Strength for the blade, calm for the spirit.\"", "SALUTE" },
      { "say", "Totems set, storms poised, and ancestors honored - tell me what the line requires, {pal}." },
      { "emote", "salutes %t with a firm, open hand. \"May the wind speed your strike, %t. Call when you need totems.\"", "SALUTE" },
      { "say", "Stand beside my totems, %t. Earth will brace your footing and thunder will answer your foes." },
    },
    boisterous = {
      { "say", "Who wants Windfury, {pal}? Four totems, roaring lightning, and a storm big enough to shake {home}!", "FLEX" },
      { "emote", "slams a fist into an open palm with a crackle of blue sparks. \"Bring the thunder! Call the shaman!\"", "ROAR" },
      { "say", "Earth shakes, fire burns, water mends, and air makes your axe swing TWICE! Best class in {land}!", "LAUGH" },
      { "emote", "grins huge at %t as static snaps across the knuckles. \"Stay near my Air totem, %t - watch the sparks fly!\"", "CHEER" },
      { "say", "Need a storm, a heal, or a quick wolf sprint, %t? Just yell over the thunder!" },
    },
    mystic = {
      { "say", "The four voices of {land} speak clearly today, {pal}. Ask this {race} shaman for totems or vision.", "NOD" },
      { "emote", "tilts the head as a faint ribbon of storm-mist curls around the wrist. \"Earth and sky both wait on our word.\"" },
      { "say", "From Far Sight to Ancestral Spirit, the currents carry what {folk} need before we even ask." },
      { "emote", "gazes calmly at %t while tiny blue sparks drift upward. \"The winds favor your blade today, %t.\"" },
      { "say", "Listen beneath the noise of battle, %t. My totems anchor the storm right where you stand." },
    },
    cunning = {
      { "say", "Windfury, Mana Spring, Tremor, and a spare Ankh in the pocket. This {race} shaman stays prepared, {pal}.", "CHUCKLE" },
      { "emote", "taps four carved totems slung neatly at the belt. \"Pick your element, {pal}, and stay in range.\"" },
      { "say", "Melee loves my Air totem, casters love my Water totem - funny how fast a shaman makes friends in {home}." },
      { "emote", "gives %t a knowing smirk. \"Stay within twenty paces of my sticks, %t, and your damage doubles.\"" },
      { "say", "Need a purge, a shock, or a timely Ankh comeback, %t? Keep this shaman on your good side." },
    },
    grim = {
      { "say", "Shaman. Totems carved, shocks loaded, Ankh ready. Do not outrun the range." },
      { "emote", "plants a heavy boot and lets static hiss across the knuckles. \"Earth holds. Lightning breaks.\"", "NOD" },
      { "say", "The elements do not coddle the weak, {pal}. This {race} asks only that they strike true." },
      { "emote", "nods once toward %t. \"Stay by the totems, %t. Tremor keeps you moving; healing waves keep you upright.\"" },
      { "say", "If I drop, %t, do not panic - I carry an Ankh for a reason." },
    },
    jovial = {
      { "say", "Need a shaman, {pal}? Got four shiny totems, speedy Windfury, and plenty of lightning to share!", "WAVE" },
      { "emote", "grins, {feature} showing, as a small spark hops from finger to finger. \"Drop a totem, throw a wave, easy!\"", "LAUGH" },
      { "say", "This {race} shaman brings a little piece of {home}'s storm everywhere {folk} travel!" },
      { "emote", "waves cheerfully at %t. \"Step close to the totems, %t - Windfury makes every swing feel twice as sweet!\"", "WAVE" },
      { "say", "Water Walking, Ghost Wolf, or a nice warm Chain Heal, %t? You name it, I channel it!" },
    },
    spiritual = {
      { "say", "By {spirits} and the four elements, this {race} shaman serves in harmony. Ask for totems or mending, {pal}.", "BOW" },
      { "emote", "bows respectfully to the four directions, hands glowing softly. \"Earth, water, fire, air - we walk as one.\"", "BOW" },
      { "say", "Every totem is a prayer carved in wood for {folk}. May {spirits} guide our storm and our healing." },
      { "emote", "lifts an open hand in blessing toward %t. \"May the ancestors steady your arm and {spirits} keep you, %t.\"", "NOD" },
      { "say", "Walk in balance, %t. As long as the elements answer my call, you never stand alone." },
    },
  },

  -- ================================================================ PALADIN ==
  PALADIN = {
    honorable = {
      { "say", "By the Light and my sworn oath, this {race} paladin stands as shield and blessing for {folk}.", "SALUTE" },
      { "emote", "raises a gauntleted fist over the heart as soft gold light answers. \"Blessings, auras, and steadfast steel.\"", "BOW" },
      { "say", "Where darkness gathers, a paladin holds the line. Name the blessing you require, {pal}." },
      { "emote", "salutes %t crisply, gold light glinting off the pauldrons. \"Stand with courage, %t. My blessing is yours.\"", "SALUTE" },
      { "say", "Fear not the blow ahead, %t. My aura guards your flank and my hammer answers any threat." },
    },
    boisterous = {
      { "say", "Make way for the gleaming plate, {pal}! Blessings! Auras! Hammers swinging loud for {folk}!", "FLEX" },
      { "emote", "clangs a gauntlet against the breastplate with a booming laugh. \"Kings, Might, Wisdom - line up!\"", "LAUGH" },
      { "say", "Heavy armor, bright Light, and a Divine Shield that laughs at danger! What more could {land} ask?", "CHEER" },
      { "emote", "beams brightly at %t and raises a golden palm. \"Which blessing today, %t? Say the word and shine!\"", "CHUCKLE" },
      { "say", "Stick right behind this shield, %t! Nothing gets through plate polished this bright!" },
    },
    mystic = {
      { "say", "The Light is a quiet star inside the steel, {pal}. Seek this {race} paladin for blessing or aura.", "NOD" },
      { "emote", "holds a palm upward as a pale halo of golden light turns slowly above it. \"Oath and radiance endure.\"" },
      { "say", "Every aura shifts the air around {folk}, {pal}. Speak what you need, and the Light answers." },
      { "emote", "looks upon %t with calm, luminous poise. \"A golden ward suits your path today, %t. Receive it.\"" },
      { "say", "When shadows press close around {land}, %t, stand within my aura and keep your sight clear." },
    },
    cunning = {
      { "say", "Blessings, cleanses, and a five-minute timer I actually remember. This {race} paladin delivers, {pal}.", "CHUCKLE" },
      { "emote", "checks a neat pouch of Symbols of Kings and smiles. \"Might, Wisdom, or Kings? Pick fast before the pull.\"" },
      { "say", "Plate armor, healing hands, and a panic bubble nobody can crack - call it practical righteousness, {pal}." },
      { "emote", "gives %t a wry salute. \"Tell me which blessing fits your gear, %t, and I will keep it shining.\"" },
      { "say", "Need a quick Blessing of Protection when threat goes sideways, %t? Stay near the shiny armor." },
    },
    grim = {
      { "say", "Paladin. Plate strapped, blessings ready, hammer heavy. Call your buff." },
      { "emote", "lowers the visor a fraction as stern golden light flares on the knuckles. \"I hold. Nothing passes.\"", "NOD" },
      { "say", "The Light is not soft, {pal}. It burns out rot and keeps {folk} standing in the mud." },
      { "emote", "gives %t a sharp, steady nod. \"Take your blessing, %t, and stay behind my shield when it breaks loose.\"" },
      { "say", "If you fall, %t, Redemption brings you back. Try not to make me spend the mana twice." },
    },
    jovial = {
      { "say", "Need a paladin, {pal}? Shiny blessings, cozy auras, and the brightest hammer this side of {home}!", "WAVE" },
      { "emote", "grins warmly as golden sparks hop along the gauntlets. \"Kings, Might, Wisdom - fresh off the anvil!\"", "LAUGH" },
      { "say", "This {race} paladin brings plate, prayers, and good cheer wherever {folk} march!" },
      { "emote", "gives %t a friendly wave. \"Looking heroic today, %t! Want a fresh blessing to match?\"", "WAVE" },
      { "say", "Do not mind the glowing armor, %t - it doubles as a lantern in dark dungeons!" },
    },
    spiritual = {
      { "say", "By the Light and {spirits}, this {race} paladin offers every blessing in humble service, {pal}.", "BOW" },
      { "emote", "bows the head over clasped gauntlets bathed in gentle radiance. \"May grace shield all who walk beside us.\"", "BOW" },
      { "say", "A blessing is a vow kept in gold for {folk}. Ask freely, and walk in peace." },
      { "emote", "extends a warm, glowing hand toward %t. \"May {spirits} and the Light uphold your strength, %t.\"", "NOD" },
      { "say", "Stand in calm faith, %t. My aura and my shield are yours through every trial ahead." },
    },
  },

  -- ================================================================= HUNTER ==
  HUNTER = {
    honorable = {
      { "say", "My eyes read the trail and my bow guards {folk}. Traps, tracking, and a loyal beast stand ready, {pal}.", "SALUTE" },
      { "emote", "checks the bowstring with steady fingers and nods once. \"I mark the quarry and guard the flank.\"", "NOD" },
      { "say", "A true hunter respects {land} and never wastes an arrow. Call on this {race} whenever you need a scout." },
      { "emote", "gives %t a respectful nod, eyes scanning ahead. \"Stay on my mark, %t - my arrows cover your advance.\"", "SALUTE" },
      { "say", "Nothing stalks our line unseen, %t. Name the quarry and my companion and I will track it down." },
    },
    boisterous = {
      { "say", "Need a hunter, {pal}? Deadeye shots, sharpest traps, and the fiercest beast in {land} right at my heel!", "FLEX" },
      { "emote", "hoists a weapon high and lets out a booming whistle. \"Name the monster! My arrows never miss - well, almost!\"", "CHEER" },
      { "say", "Aspect of the Pack for the sprint, traps for the ambush, and trophies big enough to fill {home}!", "LAUGH" },
      { "emote", "grins big at %t and taps a full quiver. \"Point out the biggest target, %t - watch me pin a mark on it!\"", "POINT" },
      { "say", "Do not worry about the pet, %t - only bites what I tell it to, and mostly on the first try!", "CHUCKLE" },
    },
    mystic = {
      { "say", "The wind carries every scent across {land}, {pal}. Seek this {race} hunter when you need true sight.", "NOD" },
      { "emote", "listens closely to the quiet air, fingers resting lightly on the fletching. \"The trail speaks before the foe appears.\"" },
      { "say", "Hawk, wolf, and serpent lend their aspects to those who watch in silence. Call when you need a pathfinder." },
      { "emote", "looks toward %t with calm, far-seeing eyes. \"Walk lightly, %t. My mark will find the hidden peril first.\"" },
      { "say", "Between {home} and the wilds, %t, every track tells a story. This hunter reads them all." },
    },
    cunning = {
      { "say", "Clean pulls, freezing traps, and a pet that actually listens. This {race} hunter earns every silver, {pal}.", "CHUCKLE" },
      { "emote", "tests a sharp arrowhead on a thumb and smirks. \"Need a hunter? Just promise nobody breaks my freeze trap.\"" },
      { "say", "Tracking tells me what is round the corner; Feign Death makes sure it is somebody else's problem, {pal}." },
      { "emote", "winks at %t and taps a gleaming trap at the belt. \"Pull it over the ice, %t, and watch it sit pretty.\"" },
      { "say", "Want Aspect of the Pack for the run, %t? Fine - just do not blame me if you take a daze!" },
    },
    grim = {
      { "say", "Hunter. Quiver full, traps armed, beast fed. Point at the target." },
      { "emote", "draws a slow bead along the arrow shaft and lowers it. \"I track, I trap, I drop what moves.\"", "NOD" },
      { "say", "In {land}, the careless become prey, {pal}. This {race} hunts first." },
      { "emote", "gives %t a brief, steady look. \"Watch my Hunter's Mark, %t. Whatever wears it dies next.\"" },
      { "say", "Stay off my freezing trap, %t, and I will keep the strays off your back." },
    },
    jovial = {
      { "say", "Need a hunter, {pal}? Got a full quiver, frosty traps, and a very good beast who loves treats!", "WAVE" },
      { "emote", "grins, {feature} showing, and pats an empty spot beside the boot. \"Tracking, pulls, and fast feet on call!\"", "LAUGH" },
      { "say", "This {race} hunter knows every shortcut out of {home} and every beast in {land}!" },
      { "emote", "waves cheerfully toward %t. \"Ready for a smooth pull, %t? Just say when and my arrow flies!\"", "WAVE" },
      { "say", "Want Pack speed for the trek, %t? Promise I will click it off before the boss sneezes!", "CHUCKLE" },
    },
    spiritual = {
      { "say", "May {spirits} guide the arrow and honor the beast beside me, {pal}. This {race} hunter serves {folk} in peace.", "BOW" },
      { "emote", "touches a fletched arrow to the brow in quiet gratitude. \"We take only what duty asks of {land}.\"", "BOW" },
      { "say", "By {spirits}, bond and eye stay true from {home} to the far ridge. Call whenever a guide is needed." },
      { "emote", "nods warmly toward %t. \"May the hawk's eye and {spirits} guard your steps ahead, %t.\"", "NOD" },
      { "say", "Walk safely, %t. My companion and I watch the shadowed trail so the company travels whole." },
    },
  },

  -- ================================================================== ROGUE ==
  ROGUE = {
    honorable = {
      { "say", "Shadow is only another shield for {folk}. Locks opened, ambushes broken, blades swift: call on me, {pal}.", "BOW" },
      { "emote", "spins a slender blade cleanly into its sheath and bows. \"Quiet hands, steady oath.\"", "SALUTE" },
      { "say", "A rogue strikes where the line is weakest so comrades need not bleed. This {race} stands ready." },
      { "emote", "inclines the head calmly to %t. \"Got a stubborn lockbox or a caster to silence, %t? Leave it to me.\"", "BOW" },
      { "say", "Watch the front, %t - my daggers will answer any danger that creeps behind our heels." },
    },
    boisterous = {
      { "say", "Need a rogue, {pal}? Fastest blades in {home}, cleanest lockpicks, and vanished before the guard blinks!", "FLEX" },
      { "emote", "flips a gleaming dagger high and catches the hilt with a grin. \"Locks! Traps! Sneak attacks! Step up!\"", "LAUGH" },
      { "say", "Nobody cuts quicker or picks cleaner across {land} than this {race} rogue! Try and spot me!", "CHUCKLE" },
      { "emote", "pops up right beside %t with a wide grin. \"Boo! Need a box cracked or a mob sapped, %t?\"", "LAUGH" },
      { "say", "Hand over your locked strongboxes, %t! My picks open anything short of a vault door!" },
    },
    mystic = {
      { "say", "Every shadow has a doorway, {pal}. Seek this {race} rogue when silence serves better than thunder.", "NOD" },
      { "emote", "traces a fingertip along a dark blade as if listening to steel. \"Locks yield; careless foes sleep.\"" },
      { "say", "Between one heartbeat and the next, {pal}, a rogue has already crossed the room and returned." },
      { "emote", "appears beside %t without a sound and nods once. \"A closed chest or a loud mage, %t? Both grow quiet.\"" },
      { "say", "Do not strain to see me in the dark, %t. You will know where I am when the threat drops." },
    },
    cunning = {
      { "say", "Lockboxes opened, casters kicked, pockets strictly unbothered - for friends, anyway. Need a rogue, {pal}?", "CHUCKLE" },
      { "emote", "rolls a gleaming coin across the knuckles and smirks. \"Sap, Kick, Pick Lock. Tips keep the blades sharp.\"" },
      { "say", "This {race} rogue knows three exits out of every room in {home}. Always pays to bring a professional." },
      { "emote", "winks sharply at %t and taps a leather tool roll. \"Got a locked box, %t? Trade it over - no questions asked.\"" },
      { "say", "Keep your purse zipped and your lockboxes handy, %t. This rogue works fast and quiet." },
    },
    grim = {
      { "say", "Rogue. Blades poisoned, picks sharp, Flash Powder packed. Mark who sleeps." },
      { "emote", "wipes a dark blade clean with a cloth and sheaths it silently. \"Locks, kicks, quiet kills.\"", "NOD" },
      { "say", "Fair fights are for statues, {pal}. This {race} finishes the job from behind." },
      { "emote", "gives %t a cold, steady nod. \"Point out the caster, %t. They will not finish a spell.\"" },
      { "say", "Stay back while I sap, %t. One stray swing ruins a clean pull." },
    },
    jovial = {
      { "say", "Need a rogue, {pal}? Lockpicking on the house for {folk}, plus top-shelf kicks and sneaky saps!", "WAVE" },
      { "emote", "grins, {feature} showing, while wiggling a pair of slim lockpicks. \"Got a stuck chest? I am your {race}!\"", "CHUCKLE" },
      { "say", "Quiet boots, quick blades, and never a dull moment from {home} to the boss room!" },
      { "emote", "gives %t a cheerful wave from half a pace to the left. \"Did not hear me coming, did you, %t?\"", "LAUGH" },
      { "say", "Toss me any locked boxes you find, %t - cracking tumblers is practically a hobby!" },
    },
    spiritual = {
      { "say", "Even quiet steps can serve {spirits} and protect {folk}, {pal}. Ask this {race} rogue when nimble hands help.", "BOW" },
      { "emote", "bows softly with blades sheathed in calm discipline. \"May stillness guide my hand and spare the innocent.\"", "BOW" },
      { "say", "Locks opened honestly, danger turned aside in silence - by {spirits}, this {race} keeps faith with the group." },
      { "emote", "inclines the head gently toward %t. \"Walk easy, %t. I will clear the hidden snares along our path.\"", "NOD" },
      { "say", "May {spirits} keep our footing sure, %t. Call on my picks or my shadow whenever duty asks." },
    },
  },

  -- ================================================================ WARRIOR ==
  WARRIOR = {
    honorable = {
      { "say", "Steel sharp, shield raised, oath unbroken. This {race} warrior stands in front of {folk}, {pal}.", "SALUTE" },
      { "emote", "strikes the chestplate once with a gauntleted fist. \"Battle Shout for the line, steel for the foe!\"", "SALUTE" },
      { "say", "No enemy reaches our healers while I can still lift a blade. Call on me, {pal}, and I will charge." },
      { "emote", "salutes %t squarely with firm resolve. \"Stand behind my steel, %t. Together we hold this ground.\"", "BOW" },
      { "say", "Let them come, %t. With honor in our hearts and steel in hand, nothing breaks our shield wall." },
    },
    boisterous = {
      { "say", "WHO NEEDS A WARRIOR, {pal}? Biggest shouts, heaviest steel, and a Charge that rattles {home}!", "FLEX" },
      { "emote", "slams a fist against the armor and lets out a booming war cry. \"{Warcry} Point me at the biggest one!\"", "ROAR" },
      { "say", "No fancy mana bars here - just pure grit, sharp steel, and Battle Shout loud enough to wake {land}!", "CHEER" },
      { "emote", "grins wide at %t and rolls broad shoulders. \"Give me two seconds to swing, %t, then unleash everything!\"", "LAUGH" },
      { "say", "Stick behind these pauldrons, %t! My armor was forged to take hits and ask for seconds!" },
    },
    mystic = {
      { "say", "Steel remembers every clash, {pal}. This {race} warrior reads the rhythm of battle and stands unmoved.", "NOD" },
      { "emote", "rests a calm hand upon the pommel, breathing slow and deep. \"Three stances, one unshaken center.\"" },
      { "say", "Rage is a storm; discipline gives it edges. Call on this warrior when the vanguard needs an anchor." },
      { "emote", "meets %t's eyes with quiet, iron calm. \"Let the first blow fall on my shield, %t. Strike when the opening blooms.\"" },
      { "say", "Every fight in {land} turns on one steady heartbeat, %t. Stand firm and hear the steel answer." },
    },
    cunning = {
      { "say", "Clean pulls, loud Battle Shouts, and repair bills big enough to buy half of {home}. Need a warrior, {pal}?", "CHUCKLE" },
      { "emote", "tests a razor edge with a smirk. \"Tank or cleave - just give me one Sunder before you go wild.\"" },
      { "say", "This {race} warrior knows every angle, every taunt, and exactly how much armor costs to mend, {pal}." },
      { "emote", "gives %t a sideways grin and taps the hilt. \"You wait for one Sunder, %t, and nobody meets the spirit healer.\"" },
      { "say", "Need someone to charge in first and keep the ugly ones busy, %t? Point and keep the heals rolling." },
    },
    grim = {
      { "say", "Warrior. Steel honed, shield strapped, rage waiting. Point at what needs breaking." },
      { "emote", "sets both boots hard on the stone and rolls the neck. \"I take the first hit. Always.\"", "NOD" },
      { "say", "Armor dents, steel dulls, and {folk} still stand. That is all a warrior needs, {pal}." },
      { "emote", "nods grimly toward %t. \"Stay off my front arc, %t, and let me hold the aggro.\"" },
      { "say", "Keep your blades ready, %t. When I charge, we do not step back." },
    },
    jovial = {
      { "say", "Need a warrior, {pal}? Heavy plate, hearty Battle Shouts, and a Charge with plenty of enthusiasm!", "WAVE" },
      { "emote", "grins, {feature} showing, and pats a well-dented shield. \"Tank, cleave, or shout - this {race} loves a scrap!\"", "LAUGH" },
      { "say", "Nothing beats good steel and good company from {home} to the fiercest stronghold in {land}!" },
      { "emote", "waves cheerfully at %t with a gauntleted hand. \"Ready to roll, %t? Say the word and I charge right in!\"", "WAVE" },
      { "say", "Do not worry about the scary monsters, %t - they always end up swinging at my big shiny helmet!" },
    },
    spiritual = {
      { "say", "May {spirits} temper my steel and steady my shield for {folk}, {pal}. This {race} warrior stands in service.", "BOW" },
      { "emote", "bows the head over a drawn hilt in quiet vow. \"Strength is a gift lent to guard those we love.\"", "BOW" },
      { "say", "By {spirits}, courage is quiet before the shout. Call on this warrior whenever the line needs shelter." },
      { "emote", "offers a calm, resolute salute to %t. \"May {spirits} shield your stride, %t. I will take the storm's first blow.\"", "NOD" },
      { "say", "Walk without dread, %t. My shield stands between you and harm, by grace and iron." },
    },
  },
}

-- Merge cleanly into RpClasses' C.LINES[CLASS][key], leaving Mage's existing C.LINES.MAGE.mage untouched.
for cls, byVoice in pairs(CC.LINES) do
  local key = string.lower(cls)
  if type(C.LINES[cls]) ~= "table" then C.LINES[cls] = {} end
  if type(C.LINES[cls][key]) ~= "table" then C.LINES[cls][key] = byVoice end
end
