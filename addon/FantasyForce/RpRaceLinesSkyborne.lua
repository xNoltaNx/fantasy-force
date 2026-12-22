-- FantasyForce RP lines, Skyborne expansion (RpRaceLinesSkyborne.lua): additive sibling data file loaded right after
-- RpRaceLines.lua. Appends into ns.RpRaceLines.RACE_LINES and ns.RpRaceLines.BANTER at load time without editing
-- RpRaceLines.lua:
--   1. Skyborne Alliance-only MAGE lines (7 keys x 13 voices x 3 lines = 273 lines, tagged "Alliance")
--   2. Skyborne High Order (Alliance) shared/social lines (9 keys x 13 voices x 2 lines = 234 lines, tagged "Alliance")
--   3. Skyborne -> Alliance cross-race banter (4 races x 12 kinds x 2 lines = 96 lines)
--   4. Skyborne missing 5 SHARED keys (laugh, yes, no, setting, vibe x 13 voices x 2 lines = 130 lines)
-- Canon: Skyborne (Shen'dorei) are wind-touched elves from Eldre'Thalas residing on Zephras Isle in Skywall, with
-- decorative hair-feathers, swept-back ears, storm/arcane eyes, Zephyr/Wayfinder tattoos, and Galestrider mounts.
-- Pure 7-bit ASCII, gender-neutral, indoor-safe, zero avian-myth wording, zero ANIM_ECHO, Lua 5.1 safe.

local _, ns = ...
local RL = type(ns) == "table" and ns.RpRaceLines
if not RL then return end

RL.RACE_LINES = RL.RACE_LINES or {}
RL.RACE_LINES.SHARED = RL.RACE_LINES.SHARED or {}
RL.RACE_LINES.MAGE = RL.RACE_LINES.MAGE or {}
RL.BANTER = RL.BANTER or {}

local function appendRaceVoices(scope, key, raceKey, byVoice)
  local sc = RL.RACE_LINES[scope]
  if not sc then sc = {}; RL.RACE_LINES[scope] = sc end
  local byRace = sc[key]
  if not byRace then byRace = {}; sc[key] = byRace end
  local dstRace = byRace[raceKey]
  if not dstRace then dstRace = {}; byRace[raceKey] = dstRace end
  for voice, list in pairs(byVoice) do
    local dst = dstRace[voice]
    if not dst then dst = {}; dstRace[voice] = dst end
    for i = 1, #list do
      dst[#dst + 1] = list[i]
    end
  end
end

local function appendBanter(speaker, target, byKind)
  local sp = RL.BANTER[speaker]
  if not sp then sp = {}; RL.BANTER[speaker] = sp end
  local tg = sp[target]
  if not tg then tg = {}; sp[target] = tg end
  for kind, list in pairs(byKind) do
    local dst = tg[kind]
    if not dst then dst = {}; tg[kind] = dst end
    for i = 1, #list do
      dst[#dst + 1] = list[i]
    end
  end
end

-- ------------------------------------------ 1. Skyborne Alliance-only MAGE --
do
  appendRaceVoices("MAGE", "mage", "Skyborne", {
    honorable = {
      { "emote", "touches two fingers to the woven hair-feathers as azure runes steady in an open palm. \"High Order magus, sworn to Elaadrin Evengale and the Alliance.\"", "BOW", "Alliance" },
      { "say", "Our forebears carried Eldre'Thalas's arcane discipline to Zephras Isle. Today I place it at the Alliance's service.", "SALUTE", "Alliance" },
      { "emote", "draws a clean ley-ring in midair, storm-bright eyes calm. \"Portals, refreshment, and clear craft -- ask, and the High Order answers.\"", nil, "Alliance" },
    },
    boisterous = {
      { "emote", "flips a silver-clasped tome open with a crackle of violet sparks. \"High Order mage reporting in! Fresh off the Dalaran skyboat and ready to cast!\"", "CHEER", "Alliance" },
      { "say", "Ten thousand years of Highborne arcana, honed on Zephras Isle, and now it is all yours, allies!", "LAUGH", "Alliance" },
      { "emote", "lets twin arcs of ley-fire dance along the knuckles with a wide grin. \"Need water, intellect, or a swift gate? Name it!\"", "FLEX", "Alliance" },
    },
    mystic = {
      { "emote", "traces a spiral along a Zephyr tattoo until faint ley-motes answer. \"The pylons of Zephras murmur; the leylines of Azeroth reply.\"", nil, "Alliance" },
      { "say", "We read the ley-currents as our ancestors once read Eldre'Thalas's vaults. Ask what craft you require.", "NOD", "Alliance" },
      { "emote", "turns a luminous crystal shard between slender fingers. \"Skywall's air and Kirin Tor geometry meet in this spellbook.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "folds both palms over a glowing glyph, hair-feathers still in quiet reverence. \"May the leylines grant clarity to every ally I serve.\"", "BOW", "Alliance" },
      { "say", "Even when the wind spirits fell silent, the arcane endured to shelter Zephras Isle. I share its grace gladly.", "NOD", "Alliance" },
      { "emote", "lifts a soft mote of blue light above an open hand. \"By Highborne memory and the Alliance's oath, my craft is yours.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "flicks an arcane spark off a Wayfinder sigil with a knowing smirk. \"High Order magus. Kirin Tor rates, Zephras precision -- no haggling.\"", "CHUCKLE", "Alliance" },
      { "say", "Elaadrin Evengale chose pragmatism over waiting on vanished spirits. Smart choice -- and even smarter hiring me.", "NOD", "Alliance" },
      { "emote", "taps the spine of a gilded spellbook against an open palm. \"Portals, clear minds, chilled springs: all on hand for allies who know their value.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "closes a fist around a cold blue spark, swept-back ears flat with focus. \"Zephras's pylons are failing. I did not study the arcane for parlor tricks.\"", "NOD", "Alliance" },
      { "say", "High Order magus. Water, intellect, portals, and fire when the line breaks. State your need.", nil, "Alliance" },
      { "emote", "lets pale ley-frost rim the fingertips before snuffing it out. \"Eldre'Thalas fell once. Our sanctuary will not.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "twirls a shimmering arcane ribbon around a lock of hair-feathers with a bright grin. \"High Order mage at your service! Kirin Tor certified and Zephras trained!\"", "WAVE", "Alliance" },
      { "say", "From Valanaar's spires straight to Dalaran's docks -- if you need a portal or chilled water, just say the word!", "CHUCKLE", "Alliance" },
      { "emote", "balances a glowing rune-orb above an upturned palm. \"Ancient Highborne scholarship, served with a smile and zero dust!\"", "CHEER", "Alliance" },
    },
    explorer = {
      { "emote", "unrolls a ley-chart inked with Dalaran and Zephras bearings, sparks humming at the margins. \"Mapping Azeroth's leylines one portal at a time!\"", "WAVE", "Alliance" },
      { "say", "Every mile below Skywall has a different arcane current -- ask me for water, intellect, or a shortcut to the capitals!", "NOD", "Alliance" },
      { "emote", "checks the faint hum of a ley-compass set into the cuff. \"High Order magus on field survey. Where are we bound next?\"", "POINT", "Alliance" },
    },
    refined = {
      { "emote", "adjusts a braided hair-feather and draws a crisp symmetrical sigil. \"High Order arcana, practiced with the polish Eldre'Thalas once admired.\"", "BOW", "Alliance" },
      { "say", "Elaadrin Evengale expects excellence of every High Order magus. Kindly state what refreshment or passage you require.", "NOD", "Alliance" },
      { "emote", "summons a poised halo of pale azure sparks that fades without a sound. \"Kirin Tor rigor, Shen'dorei grace.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "squints at a floating glyph spinning slightly sideways above one ear. \"Fascinating! Lowland leylines vibrate three notes flatter than Valanaar's pylons!\"", "CHUCKLE", "Alliance" },
      { "say", "High Order magus, ley-theorist, and enthusiastic conjurer! Need chilled water, sharp wits, or folded space?", "WAVE", "Alliance" },
      { "emote", "juggles three tiny azure sparks while muttering Dalaran equations. \"Wait until the Kirin Tor sees my pylon-harmonic notes!\"", "LAUGH", "Alliance" },
    },
    zealous = {
      { "emote", "raises a palm blazing with High Order sapphire light, eyes fierce. \"By Elaadrin's vision and the Alliance's banner, the arcane shall hold Zephras aloft!\"", "SALUTE", "Alliance" },
      { "say", "We do not kneel to vanished elements -- we master the ley and shatter every foe of the Alliance!", "ROAR", "Alliance" },
      { "emote", "anchors a crisp ward of crackling blue light around both wrists. \"High Order magus ready for battle! Call for portals or power!\"", "CHEER", "Alliance" },
    },
    grizzled = {
      { "emote", "sets a weathered spell-case down and snaps a clean spark from calloused fingers. \"High Order mage. Kept pylons upright in worse storms than this.\"", "NOD", "Alliance" },
      { "say", "Water, intellect, portals to Alliance stone. Ask before the pull, not during it.", "SALUTE", "Alliance" },
      { "emote", "checks a worn Kirin Tor travel seal tucked at the belt. \"Arcane work is plain work when done right. Tell me what you need.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "offers a gentle inclination of the head as soft azure light gathers in cupped palms. \"A modest student of the High Order, glad to lend whatever craft helps.\"", "BOW", "Alliance" },
      { "say", "The Kirin Tor and our elders taught me well. Please never hesitate to ask for water, clarity, or a portal.", "WAVE", "Alliance" },
      { "emote", "smooths a stray hair-feather and smiles warmly. \"If my Highborne studies can ease your road today, I am grateful to share them.\"", nil, "Alliance" },
    },
  })

  appendRaceVoices("MAGE", "water", "Skyborne", {
    honorable = {
      { "emote", "cups both hands as pure, frost-clear water condenses from the surrounding air into twin flasks. \"Drink deep, comrade. A High Order magus keeps every ally supplied.\"", nil, "Alliance" },
      { "say", "Distilled clean through Highborne ley-craft, crisp as Zephras's high springs. Take all you need.", nil, "Alliance" },
      { "emote", "offers a chilled crystal flask with steady poise. \"No caster in the Alliance should stand parched while I still hold mana.\"", nil, "Alliance" },
    },
    boisterous = {
      { "emote", "snaps both fingers and a row of frost-rimmed flasks chimes into view. \"Fresh conjured water! Cold enough to wake a sleepy Kirin Tor archmage!\"", nil, "Alliance" },
      { "say", "Chilled springs straight out of thin air! Grab two flasks and keep those spells roaring!", nil, "Alliance" },
      { "emote", "tosses a sparkling flask lightly from hand to hand with a bright grin. \"High Order hydration, poured fresh and free for the Alliance!\"", nil, "Alliance" },
    },
    mystic = {
      { "emote", "weaves a silver thread of frost until clear droplets gather into a brimming flask. \"Read the ley, draw the vapor, bind the chill. Drink calmly.\"", nil, "Alliance" },
      { "say", "This water carries the quiet hush of Valanaar's high cascades. Let it steady your spirit.", nil, "Alliance" },
      { "emote", "sets a shimmering vial of pure spring-water forward. \"Even dry corridors yield clear springs to a Shen'dorei who listens.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "raises cupped palms as crystalline water forms without a ripple. \"May this pure draft restore your strength and calm your mind.\"", nil, "Alliance" },
      { "say", "Water drawn from clean arcane grace, offered freely to every companion on the Alliance's path.", nil, "Alliance" },
      { "emote", "places a chilled flask gently forward, eyes serene. \"Drink in peace; the leylines provide abundantly.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "conjures a frosted carafe and taps the glass with a dry smirk. \"High Order vintage, zero coin required -- just keep your spells pointed at our enemies.\"", nil, "Alliance" },
      { "say", "Clearer than Dalaran's cisterns and far cheaper than any merchant's pitcher. Drink up.", nil, "Alliance" },
      { "emote", "slides two chilled flasks smoothly into reach. \"Parched casters make expensive mistakes. Consider this sound Alliance policy.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "draws a sharp frost-sigil and sets down two cold flasks without fuss. \"Drink. Mana drains faster than resolve.\"", nil, "Alliance" },
      { "say", "Clean water, conjured from the ley. Refill while the corridor is quiet.", nil, "Alliance" },
      { "emote", "hands over a frost-beaded flask with a steady gaze. \"Empty wells lose fights. Take it.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "pops a shimmering cork off a freshly conjured flask with a cheerful grin. \"Crisp as Valanaar's waterfall spray! Who wants a refill?\"", nil, "Alliance" },
      { "say", "High Order conjured water, chilled to perfection! Drink plenty so we can keep moving!", nil, "Alliance" },
      { "emote", "conjures a tidy cluster of frosty flasks that clink brightly. \"Bottomless ley-springs for everyone in Alliance colors!\"", nil, "Alliance" },
    },
    explorer = {
      { "emote", "condenses chilled water into travel-sealed flasks with a practiced swirl. \"Best field trick the Kirin Tor and High Order ever traded -- fresh water anywhere!\"", nil, "Alliance" },
      { "say", "No need to hunt for a clean creek on this march -- fresh conjured flasks right here!", nil, "Alliance" },
      { "emote", "hands out frost-cooled trail flasks with an eager smile. \"Tastes just like the high springs near Thendal Village!\"", nil, "Alliance" },
    },
    refined = {
      { "emote", "condenses impeccably clear water into slender frosted crystal. \"Unblemished, properly chilled, and wholly worthy of the High Order.\"", nil, "Alliance" },
      { "say", "Pray refresh yourself. One ought never cast with a dry throat or an untidy reserve.", nil, "Alliance" },
      { "emote", "presents a delicate chilled flask with effortless composure. \"Pure ley-condensed water -- Dalaran's scholars themselves commend the clarity.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "watches frost-crystals bloom across a newly conjured flask with delight. \"Aha! Exact condensation at four degrees -- zero arcane residue, pure mana-chill!\"", nil, "Alliance" },
      { "say", "Drink up! I tuned the arcane matrix to mimic Zephras Isle's crispest mountain cascade!", nil, "Alliance" },
      { "emote", "lines up four gleaming flasks like laboratory glassware. \"Hydration is eighty percent of high-grade spellcraft -- possibly ninety!\"", nil, "Alliance" },
    },
    zealous = {
      { "emote", "calls forth bright, frost-rimed flasks with a crisp sweep of the wrist. \"Drink and renew your arcane fire for the Alliance!\"", nil, "Alliance" },
      { "say", "No faithful caster falters on my watch! Take this conjured spring and press the vanguard!", nil, "Alliance" },
      { "emote", "raises a gleaming flask of icy water like a beacon. \"By High Order mastery, our reserves shall never run dry!\"", nil, "Alliance" },
    },
    grizzled = {
      { "emote", "conjures a sturdy pair of chilled flasks and sets them within easy reach. \"Cold water. Top off now before the next pack wakes up.\"", nil, "Alliance" },
      { "say", "Plain conjured water, cold and clean. Drink half now, pocket the rest.", nil, "Alliance" },
      { "emote", "shakes frost off the fingertips after condensing fresh flasks. \"Never marched a mile without keeping the casters watered.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "gently conjures cool, clear water into simple flasks and offers them with both hands. \"Please, take as much as you like -- it is a small comfort to share.\"", nil, "Alliance" },
      { "say", "I made plenty of fresh water for everyone. May it refresh you for the steps ahead.", nil, "Alliance" },
      { "emote", "sets chilled flasks softly aside with a kind smile. \"Just a modest High Order weaving, gladly poured for good company.\"", nil, "Alliance" },
    },
  })

  appendRaceVoices("MAGE", "portal", "Skyborne", {
    honorable = {
      { "emote", "traces a tall silver-blue arch as ley-threads begin to converge. \"Opening an Alliance gateway now. Prepare to step cleanly when it steadies.\"", "BOW", "Alliance" },
      { "say", "High Order portal craft, anchored straight from Valanaar's pylon diagrams. Stand ready to cross.", "POINT", "Alliance" },
      { "emote", "holds both palms aligned while the shimmering seam widens. \"Weaving the passage now -- I will hold it steady until every ally is safely through.\"", "SALUTE", "Alliance" },
    },
    boisterous = {
      { "emote", "flings both hands wide as crackling sapphire rings spin into a doorway. \"High Order express coming up! Far faster than waiting on the Dalaran skyboat!\"", "WAVE", "Alliance" },
      { "say", "Weaving a proper Alliance portal right here! Gather close and get ready to leap!", "POINT", "Alliance" },
      { "emote", "draws a dazzling arcane circle that hums with altitude-crisp energy. \"Step up, everyone -- folding Azeroth in half takes only a heartbeat!\"", nil, "Alliance" },
    },
    mystic = {
      { "emote", "parts the air with slender fingers as pale ley-strands weave an arch. \"Two distant places lean toward one another. Watch closely as the seam forms.\"", nil, "Alliance" },
      { "say", "Eldre'Thalas knew how to bend distance; Zephras refined it. The doorway is gathering now.", "POINT", "Alliance" },
      { "emote", "murmurs in old Darnassian while sapphire light coils into a frame. \"Hold still as the ley-anchor locks into place.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "bows the brow lightly over a rising ring of calm blue light. \"May this doorway carry every traveler in peace and safety.\"", "WAVE", "Alliance" },
      { "say", "Weaving a safe passage by the grace of the leylines. Ready yourselves for a gentle crossing.", "BOW", "Alliance" },
      { "emote", "guides slender threads of azure radiance into a quiet arch. \"Distance yields to harmony -- the way is forming now.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "twists a wrist and snaps a ley-lattice into formation with a slick grin. \"Spinning up a High Order shortcut -- beats paying gryphon tolls twice over.\"", "POINT", "Alliance" },
      { "say", "Weaving your exit strategy now. Keep your bags zipped and be ready to step.", "WAVE", "Alliance" },
      { "emote", "aligns two shimmering rune-pins until the air ripples. \"Kirin Tor precision, zero waiting in line. Almost anchored.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "locks both hands into a rigid arcane seal as a stark blue frame gathers. \"Opening the passage. Move swiftly once it stabilizes.\"", "POINT", "Alliance" },
      { "say", "Weaving the gate now. Do not linger once the seam holds.", "SALUTE", "Alliance" },
      { "emote", "braces a stance against the hum of converging leylines. \"High Order transit coming online. Be ready to cross.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "sketches a breezy sapphire arch that sparkles along the edges. \"Portal brewing! Mind your boots and hold onto your hats!\"", "WAVE", "Alliance" },
      { "say", "Folding the map for us now! Nothing beats High Order travel when your feet are tired!", "BOW", "Alliance" },
      { "emote", "spins a bright ley-ring into a doorway with an easy smile. \"Gathering the anchor now -- next stop, warm Alliance stone!\"", "POINT", "Alliance" },
    },
    explorer = {
      { "emote", "checks a ley-bearing on the cuff and sweeps an arc of blue fire into the air. \"Plotting the destination coordinates now -- portal forming!\"", "POINT", "Alliance" },
      { "say", "I love this part of High Order magic -- weaving a shortcut across half a continent!", "WAVE", "Alliance" },
      { "emote", "watches the shimmering aperture snap toward clarity. \"Anchor locking in! Ready for the jump?\"", nil, "Alliance" },
    },
    refined = {
      { "emote", "draws an exacting, feather-light ellipse of sapphire radiance. \"Composing an immaculate gateway. Kindly prepare to depart in orderly fashion.\"", "BOW", "Alliance" },
      { "say", "Weaving your passage with High Order poise. Not a spark out of alignment.", "POINT", "Alliance" },
      { "emote", "smooths the edges of a gathering portal with understated grace. \"Almost stabilized -- travel as Eldre'Thalas intended.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "flicks five humming runes into an oval that wobbles, then snaps crisp. \"Aha! Zero spatial drift! Portal coming right up -- do not blink!\"", "POINT", "Alliance" },
      { "say", "Bending ley-geometry right before your eyes! Ready to hop across Azeroth in one stride?", "WAVE", "Alliance" },
      { "emote", "leans excitedly toward the coalescing shimmer. \"Listening for that sweet harmonic chime... almost locked!\"", nil, "Alliance" },
    },
    zealous = {
      { "emote", "carves a radiant blue arch through the air with fierce authority. \"By the High Order's craft, I summon our passage! Stand ready to march!\"", "SALUTE", "Alliance" },
      { "say", "No distance slows the Alliance! Weaving the gateway now -- prepare to advance!", "POINT", "Alliance" },
      { "emote", "channels bright sapphire power into a forming ring. \"The leylines answer our call! Ready yourselves to cross!\"", nil, "Alliance" },
    },
    grizzled = {
      { "emote", "plants both boots and hauls the ley-threads into a clean archway. \"Portal coming up. Gear packed? Good.\"", "POINT", "Alliance" },
      { "say", "Spinning the gate now. Step through cleanly when it locks.", "SALUTE", "Alliance" },
      { "emote", "steadies a crackling sapphire frame with practiced hands. \"Almost anchored. No stragglers.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "guides gentle threads of blue light into a calm, gathering doorway. \"Opening a safe passage for everyone -- please take your time once it settles.\"", "BOW", "Alliance" },
      { "say", "Weaving the way onward now. I will stay until the last companion crosses safely.", "WAVE", "Alliance" },
      { "emote", "holds the forming arch with quiet care. \"Almost ready for you -- may the crossing be smooth.\"", nil, "Alliance" },
    },
  })

  appendRaceVoices("MAGE", "intellect", "Skyborne", {
    honorable = {
      { "emote", "touches two fingers to the brow of %t as crisp azure light settles behind the eyes. \"May Highborne clarity sharpen every choice you make.\"", nil, "Alliance" },
      { "say", "Read the ley, steady the mind. Carry the High Order's focus into the coming fight.", nil, "Alliance" },
      { "emote", "traces a calm diamond sigil of sapphire radiance above the group. \"Clear thought is the finest shield the Alliance wears.\"", nil, "Alliance" },
    },
    boisterous = {
      { "emote", "snaps a crackling blue spark right over %t's brow with a grin. \"High Order brain-boost! You are going to outthink half of Dalaran now!\"", nil, "Alliance" },
      { "say", "Sharp wits and brimming mana for everybody! Let the ley-spark fly!", nil, "Alliance" },
      { "emote", "scatters bright sapphire motes that chime like crystal bells. \"There! Feel that Zephras clarity kicking in?!\"", nil, "Alliance" },
    },
    mystic = {
      { "emote", "draws a fine silver-blue veil across the brow of %t. \"Now the quieter ley-currents become legible to your mind.\"", nil, "Alliance" },
      { "say", "A High Order mind-weave, drawn from the same craft we use to Read Ley Line. Think clearly.", nil, "Alliance" },
      { "emote", "murmurs a soft cadence as pale runes dissolve into luminous insight. \"Let the veil part from your thoughts.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "raises a serene palm as gentle sapphire light rests upon %t. \"May wisdom and stillness guide your spirit today.\"", nil, "Alliance" },
      { "say", "A blessing of lucid thought from Zephras's halls. Use this clarity with grace.", nil, "Alliance" },
      { "emote", "weaves a quiet halo of blue radiance that fades into warmth. \"May every ally see the true path ahead.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "flicks a precise blue rune onto %t's temple with a dry smile. \"There -- sharper wits, deeper mana. Try not to outsmart me with my own buff.\"", nil, "Alliance" },
      { "say", "A clever Alliance squad lives longer and spends less on repairs. Consider that a High Order favor.", nil, "Alliance" },
      { "emote", "threads a subtle glint of arcane brilliance into the air. \"Clear minds spot ambushes first. You are welcome.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "marks %t's brow with a brief, cold pulse of sapphire light. \"Sharp mind, full reserve. Do not waste either.\"", nil, "Alliance" },
      { "say", "Clarity of the High Order. Keep your focus tight when the blades draw.", nil, "Alliance" },
      { "emote", "releases a stark blue sigil without a wasted motion. \"Think fast or fall fast. Now you can think faster.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "taps %t lightly on the forehead as sparkling sapphire dust swirls. \"There you go -- instant Valanaar brilliance!\"", nil, "Alliance" },
      { "say", "Extra mana and bright ideas for all! Even Elaadrin Evengale would approve of this shine!", nil, "Alliance" },
      { "emote", "twirls a shimmering blue glyph into a burst of cheerful sparks. \"Mind refreshed, spirits high -- we are ready!\"", nil, "Alliance" },
    },
    explorer = {
      { "emote", "sends a crisp pulse of ley-blue brilliance over %t. \"Like stepping onto a high spire and suddenly seeing the whole map clearly!\"", nil, "Alliance" },
      { "say", "High Order clarity woven in -- spot every hidden trail and keep your mana deep!", nil, "Alliance" },
      { "emote", "traces a compass-star of arcane light that settles cleanly. \"Sharp eyes and sharper wits for the road ahead!\"", nil, "Alliance" },
    },
    refined = {
      { "emote", "bestows an immaculate ribbon of sapphire insight upon %t. \"Lucidity befitting Eldre'Thalas's finest scholars -- wear it effortlessly.\"", nil, "Alliance" },
      { "say", "A cultivated mind is never an accident. Accept this High Order refinement.", nil, "Alliance" },
      { "emote", "completes a delicate arcane flourish with effortless precision. \"Elevated intellect, delivered without spectacle.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "sprinkles humming azure glyphs over %t's head while beaming. \"Ooh, listen to those ley-harmonics snap into tune -- your mana pool just gained an echo!\"", nil, "Alliance" },
      { "say", "Fresh Kirin Tor intellect layered over Shen'dorei ley-sight! Side effect: sudden urges to alphabetize spellbooks!", nil, "Alliance" },
      { "emote", "snaps a dazzling geometric rune into place. \"Maximum mental crispness achieved!\"", nil, "Alliance" },
    },
    zealous = {
      { "emote", "crowns %t's brow with blazing sapphire light. \"Let unclouded brilliance guide every strike for the Alliance!\"", nil, "Alliance" },
      { "say", "By High Order discipline, let doubt vanish and arcane strength surge!", nil, "Alliance" },
      { "emote", "sweeps a radiant blue sigil across the vanguard. \"Sharp minds win wars before the first spell lands!\"", nil, "Alliance" },
    },
    grizzled = {
      { "emote", "snaps a clean, no-nonsense intellect weave onto %t. \"Mana topped, head clear. Stay sharp.\"", nil, "Alliance" },
      { "say", "High Order intellect is up. Watch your footing and your threat.", nil, "Alliance" },
      { "emote", "flicks a veteran's quick sapphire rune across the group. \"Clear thoughts save lives. Keep yours.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "gently touches a soft spark of sapphire light toward %t. \"A quiet gift of clarity -- may it serve you well today.\"", nil, "Alliance" },
      { "say", "I have woven a little High Order focus to ease your casting. Please use it well.", nil, "Alliance" },
      { "emote", "offers a calm, warm shimmer of arcane insight. \"Glad to share what steadiness my studies allow.\"", nil, "Alliance" },
    },
  })
end

do
  appendRaceVoices("MAGE", "stormwind", "Skyborne", {
    honorable = {
      { "emote", "draws a golden-rimmed sapphire arch echoing the Wizard's Sanctum. \"Weaving a High Order passage to Stormwind City now. Stand ready.\"", "BOW", "Alliance" },
      { "say", "Opening the way to Stormwind's Mage Quarter. Our Kirin Tor allies keep the receiving anchor steady.", "POINT", "Alliance" },
      { "emote", "anchors a crisp ley-seal in pale azure light. \"Passage to Stormwind is gathering -- prepare to step into the King's city.\"", "SALUTE", "Alliance" },
    },
    boisterous = {
      { "emote", "sweeps both arms as blue sparks outline a towering arch. \"Stormwind portal coming right up! Straight to the Mage Quarter without a single gryphon transfer!\"", "WAVE", "Alliance" },
      { "say", "Weaving a doorway to Stormwind City! Pack your gear and prepare for white stone and busy markets!", "POINT", "Alliance" },
      { "emote", "snaps a bright sapphire ring into place with a bold grin. \"Next stop, Stormwind -- hold tight while the seam settles!\"", nil, "Alliance" },
    },
    mystic = {
      { "emote", "traces the ley-knot linking Dalaran's spires to Stormwind's towers. \"The stone halls of Stormwind answer the thread. Watch as the arch forms.\"", nil, "Alliance" },
      { "say", "Weaving the passage toward the Wizard's Sanctum. Wait for the pale shimmer to steady.", "POINT", "Alliance" },
      { "emote", "murmurs an Eldre'Thalas cadence as blue filaments converge. \"Stormwind's ley-anchor approaches through the veil.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "lifts two open palms as serene azure light shapes a tall gateway. \"Opening a peaceful road to Stormwind's bells and quiet canals.\"", "BOW", "Alliance" },
      { "say", "May the leylines guide every step safely into Stormwind City. The doorway is forming now.", "WAVE", "Alliance" },
      { "emote", "guides calm sapphire threads into a steady frame. \"Preparing passage to Stormwind -- may our allies find rest there.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "flicks a shimmering rune-key into the air until an oval ripples into view. \"Spinning up a direct route to Stormwind's Trade District -- beats the tram fare.\"", "POINT", "Alliance" },
      { "say", "Weaving a Stormwind portal now. Keep one hand on your coin purse once you land.", "WAVE", "Alliance" },
      { "emote", "lines up two crisp arcane anchors with a wry smile. \"Mage Quarter express coming online -- almost ready to cross.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "locks an iron-steady sapphire frame in the air before the group. \"Weaving Stormwind passage. Step through swiftly once it locks.\"", "POINT", "Alliance" },
      { "say", "Opening the way to Stormwind's walls. Do not dawdle at the rim.", "SALUTE", "Alliance" },
      { "emote", "braces both hands against the hum of the Wizard's Sanctum anchor. \"Stormwind gate forming. Ready yourselves.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "twirls a bright sapphire ribbon that blooms into a humming arch. \"Stormwind express brewing! Mind the canal bridges when you step out!\"", "WAVE", "Alliance" },
      { "say", "Weaving a gate straight to Stormwind City! The Mage Quarter spiral always makes me dizzy -- in a fun way!", "POINT", "Alliance" },
      { "emote", "grins as azure sparks dance around a gathering frame. \"Almost anchored to Stormwind -- grab your travel bags!\"", "BOW", "Alliance" },
    },
    explorer = {
      { "emote", "checks a Stormwind ley-bearing inked on a travel scroll and sweeps an arch. \"Charting straight into the Wizard's Sanctum now -- portal forming!\"", "POINT", "Alliance" },
      { "say", "Opening a shortcut to Stormwind City! From Valanaar's spires to the Valley of Heroes in one step!", "WAVE", "Alliance" },
      { "emote", "watches the golden-blue shimmer sharpen toward Stormwind's stone. \"Anchor nearly set -- ready for the crossing?\"", nil, "Alliance" },
    },
    refined = {
      { "emote", "traces an immaculate sapphire arch with effortless Shen'dorei poise. \"Composing direct passage to Stormwind's Mage Quarter. Kindly prepare to depart.\"", "BOW", "Alliance" },
      { "say", "Weaving a clean High Order gateway to Stormwind City -- punctual and properly aligned.", "POINT", "Alliance" },
      { "emote", "refines the shimmering rim until not a stray spark lingers. \"Stormwind's anchor is nearly settled.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "taps four floating ley-prism glyphs into an oval aimed at Elwynn. \"Ooh, Stormwind's Mage Quarter has such bouncy ley-acoustics! Portal forming now!\"", "POINT", "Alliance" },
      { "say", "Folding the distance straight to Stormwind City! Watch your step on that spiral ramp!", "WAVE", "Alliance" },
      { "emote", "beams as pale sapphire filaments hum into tune. \"Almost locked onto the Wizard's Sanctum -- prepare to blink across Azeroth!\"", nil, "Alliance" },
    },
    zealous = {
      { "emote", "carves a brilliant sapphire doorway emblazoned with Alliance purpose. \"Summoning the gateway to Stormwind City! Prepare to rally beneath the Lion!\"", "SALUTE", "Alliance" },
      { "say", "Weaving our path to Stormwind's ramparts! High Order craft answers the Alliance's call!", "POINT", "Alliance" },
      { "emote", "channels surging blue power into the gathering Stormwind anchor. \"Stand ready to step into the heart of the Alliance!\"", nil, "Alliance" },
    },
    grizzled = {
      { "emote", "plants both heels and wrenches a crisp blue arch into alignment. \"Stormwind portal coming up. Repairs and supplies wait on the other side.\"", "POINT", "Alliance" },
      { "say", "Opening the gate to Stormwind now. Move through cleanly once it settles.", "SALUTE", "Alliance" },
      { "emote", "checks the hum of the Wizard's Sanctum tether with practiced calm. \"Almost anchored to Stormwind. Stay sharp.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "guides soft threads of sapphire light into a steady gathering frame. \"Weaving a gentle passage to Stormwind City -- please step through when it steadies.\"", "BOW", "Alliance" },
      { "say", "Opening the way to Stormwind's Mage Quarter. May the city bring everyone warm rest.", "WAVE", "Alliance" },
      { "emote", "holds the shimmering seam with quiet care. \"Stormwind's anchor is almost settled for you.\"", nil, "Alliance" },
    },
  })

  appendRaceVoices("MAGE", "ironforge", "Skyborne", {
    honorable = {
      { "emote", "traces a sturdy sapphire arch threaded with warm amber sparks. \"Weaving a High Order passage to Ironforge now. Prepare to step beneath Khaz Modan.\"", "BOW", "Alliance" },
      { "say", "Opening the way to Ironforge's Hall of Mysteries. Our dwarven allies keep a steadfast anchor.", "POINT", "Alliance" },
      { "emote", "anchors a measured ley-seal humming with deep mountain resonance. \"Ironforge passage is gathering -- ready yourselves.\"", "SALUTE", "Alliance" },
    },
    boisterous = {
      { "emote", "flings a roaring sapphire ring into place, sparks popping like forge embers. \"Ironforge portal coming up! Trade Skywall air for dwarven mountain heat!\"", "WAVE", "Alliance" },
      { "say", "Weaving a doorway straight to the Great Forge! Brace for warm stone and loud hammers!", "POINT", "Alliance" },
      { "emote", "grins brightly as blue ley-light coils into an arch. \"Hall of Mysteries express forming -- who wants dwarven stout after this?!\"", nil, "Alliance" },
    },
    mystic = {
      { "emote", "binds high-altitude ley-threads to the deep stone pulse of Dun Morogh. \"High spire meets deep mountain. Watch as Ironforge's archway gathers.\"", nil, "Alliance" },
      { "say", "Weaving passage toward the Hall of Mysteries. The bedrock beneath Ironforge hums like an old pylon.", "POINT", "Alliance" },
      { "emote", "listens to the low resonance of an amber-rimmed blue seal. \"Khaz Modan's anchor settles into focus now.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "cups glowing azure threads with calm reverence. \"Opening a safe road into Ironforge's vaulted halls -- may the mountain keep you warm.\"", "BOW", "Alliance" },
      { "say", "Weaving a steady passage to the Hall of Mysteries. Stand ready for a calm crossing.", "WAVE", "Alliance" },
      { "emote", "guides gentle sapphire sparks into a balanced frame. \"Ironforge awaits in peace -- the anchor is forming now.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "snaps a sharp arcane sigil aimed straight at Khaz Modan's vaults. \"Ironforge portal coming up -- straight to the auction bridge without freezing in the pass.\"", "POINT", "Alliance" },
      { "say", "Weaving a shortcut to Ironforge now. Mind the lava trench once you step through.", "WAVE", "Alliance" },
      { "emote", "aligns twin blue glyphs with an amused smirk. \"Hall of Mysteries express -- almost locked in.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "carves a stark blue frame braced against mountain-stone resonance. \"Weaving Ironforge passage. Step cleanly once it holds.\"", "POINT", "Alliance" },
      { "say", "Opening the way to Ironforge. Thick stone and honest steel wait ahead.", "SALUTE", "Alliance" },
      { "emote", "steadies both palms as the Hall of Mysteries anchor locks. \"Ironforge gate forming. Ready.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "spins a cheerful sapphire swirl laced with warm golden motes. \"Ironforge express brewing! From Zephras's heights straight into a cozy mountain hall!\"", "WAVE", "Alliance" },
      { "say", "Weaving a portal to Ironforge! Nothing warms windswept ears faster than the Great Forge!", "POINT", "Alliance" },
      { "emote", "beams as the shimmering frame brightens. \"Almost anchored to the Hall of Mysteries -- watch your toes near the lava!\"", "BOW", "Alliance" },
    },
    explorer = {
      { "emote", "taps a Khaz Modan ley-bearing and sweeps an arch of sapphire light. \"Locking onto Ironforge's deep ley-vein now -- portal forming!\"", "POINT", "Alliance" },
      { "say", "Opening a shortcut to Ironforge! Hard to imagine a contrast wilder than Zephras Isle and a hollowed mountain!", "WAVE", "Alliance" },
      { "emote", "peers eagerly into the coalescing blue shimmer. \"Hall of Mysteries anchor nearly set -- ready to hop?\"", nil, "Alliance" },
    },
    refined = {
      { "emote", "draws a crisp sapphire ellipse tempered with warm gold. \"Composing passage to Ironforge's Hall of Mysteries. Kindly prepare to cross.\"", "BOW", "Alliance" },
      { "say", "Weaving an orderly High Order gateway into Ironforge. Even subterranean halls deserve elegant arrival.", "POINT", "Alliance" },
      { "emote", "polishes the shimmering edges with quiet dignity. \"Khaz Modan's anchor is nearly settled.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "balances five humming sapphire glyphs that clink like tiny anvils. \"Incredible! Ironforge's ley-echo bounces off the mountain ceiling! Portal forming!\"", "POINT", "Alliance" },
      { "say", "Folding space straight into the Hall of Mysteries! Mind the sudden jump in forge temperature!", "WAVE", "Alliance" },
      { "emote", "grins wildly as golden-blue threads snap taut. \"Almost locked onto Ironforge -- prepare for subterranean acoustics!\"", nil, "Alliance" },
    },
    zealous = {
      { "emote", "sweeps a blazing blue arch charged with Alliance resolve. \"Summoning the gateway to Ironforge! Stand ready to march beneath mountain stone!\"", "SALUTE", "Alliance" },
      { "say", "Weaving our road to the Hall of Mysteries! High Order and Bronzebeard stand united!", "POINT", "Alliance" },
      { "emote", "channels crisp sapphire radiance into the mountain anchor. \"Ironforge's gate gathers -- prepare to step through!\"", nil, "Alliance" },
    },
    grizzled = {
      { "emote", "anchors both boots and pulls a solid blue frame into place. \"Ironforge portal coming up. Solid stone and hot smithies ahead.\"", "POINT", "Alliance" },
      { "say", "Opening the gate to the Hall of Mysteries now. Move through sharp once it locks.", "SALUTE", "Alliance" },
      { "emote", "steadies the crackling sapphire rim with a curt glance. \"Almost locked to Ironforge. Gear up.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "weaves warm sapphire threads into a calm, gathering arch. \"Opening a safe passage to Ironforge -- please cross gently once it steadies.\"", "BOW", "Alliance" },
      { "say", "Forming the doorway to the Hall of Mysteries. May the mountain forge warm everyone inside.", "WAVE", "Alliance" },
      { "emote", "holds the shimmering link with quiet steadiness. \"Ironforge's anchor is almost settled for you.\"", nil, "Alliance" },
    },
  })

  appendRaceVoices("MAGE", "darnassus", "Skyborne", {
    honorable = {
      { "emote", "traces a luminous silver-blue arch in ancient Darnassian script. \"Weaving a High Order passage to Darnassus now. Let us walk respectfully among our Kaldorei kin.\"", "BOW", "Alliance" },
      { "say", "Opening the way to Darnassus. Ten thousand years separate Shen'dorei and Kaldorei, yet our banners stand together.", "POINT", "Alliance" },
      { "emote", "anchors a serene sapphire seal with quiet reverence. \"Passage to Teldrassil's capital is gathering -- stand ready.\"", "SALUTE", "Alliance" },
    },
    boisterous = {
      { "emote", "sweeps a dazzling silver-azure arch into view with a proud grin. \"Darnassus portal coming up! Time to show our Kaldorei cousins some High Order flair!\"", "WAVE", "Alliance" },
      { "say", "Weaving a doorway straight to Darnassus! Try not to shock the Sentinels when we step out!", "POINT", "Alliance" },
      { "emote", "snaps bright blue glyphs into an oval that chimes softly. \"Teldrassil express forming -- gather close!\"", nil, "Alliance" },
    },
    mystic = {
      { "emote", "threads silver ley-strands that echo the ancient vaults of Eldre'Thalas. \"The old tongue still binds Zephras to Darnassus. Watch as the seam gathers.\"", nil, "Alliance" },
      { "say", "Weaving passage toward the Temple of the Moon's city. Ancient memory hums along this ley.", "POINT", "Alliance" },
      { "emote", "murmurs softly in Darnassian as pale blue light curls into a frame. \"Our distant cousins' anchor approaches now.\"", nil, "Alliance" },
    },
    spiritual = {
      { "emote", "lifts serene hands as pale silver-blue light weaves a quiet archway. \"Opening a gentle path to Darnassus -- may peace meet our Kaldorei kin.\"", "BOW", "Alliance" },
      { "say", "Weaving a calm passage to Teldrassil's boughs. May old wounds mend with every shared step.", "WAVE", "Alliance" },
      { "emote", "guides luminous azure threads into an unhurried frame. \"Darnassus's quiet anchor is forming now.\"", nil, "Alliance" },
    },
    cunning = {
      { "emote", "flicks a sleek sapphire sigil into an arch with a wry smirk. \"Darnassus portal coming up -- watch the Kaldorei elders pretend they are not impressed by Highborne craft.\"", "POINT", "Alliance" },
      { "say", "Weaving a shortcut to Darnassus now. Smile politely at the Sentinels on arrival.", "WAVE", "Alliance" },
      { "emote", "aligns twin silver runes until the air shimmers. \"Teldrassil express nearly locked -- beats the Auberdine boat.\"", nil, "Alliance" },
    },
    grim = {
      { "emote", "sets a disciplined silver-blue arch in the air, face composed. \"Weaving Darnassus passage. Remember our manners -- and our craft.\"", "POINT", "Alliance" },
      { "say", "Opening the way to Darnassus. Old history lingers there, yet the Alliance holds.", "SALUTE", "Alliance" },
      { "emote", "holds the shimmering ley-seam steady without flinching. \"Darnassus gate forming. Prepare to cross.\"", nil, "Alliance" },
    },
    jovial = {
      { "emote", "twirls a bright silver-azure ring that sparkles cheerfully. \"Darnassus express brewing! Always lovely dropping in on our ancient elf cousins!\"", "WAVE", "Alliance" },
      { "say", "Weaving a portal straight to Darnassus! Even the Temple of the Moon looks brighter after a smooth crossing!", "POINT", "Alliance" },
      { "emote", "grins warmly as blue sparks settle into an arch. \"Almost anchored to Darnassus -- ready for tall boughs and quiet pools!\"", "BOW", "Alliance" },
    },
    explorer = {
      { "emote", "checks a Teldrassil ley-bearing and sweeps a clean blue arch. \"Locking onto Darnassus's terrace now -- portal forming!\"", "POINT", "Alliance" },
      { "say", "Opening a shortcut to Darnassus! A city resting atop a giant bough almost reminds me of Zephras Isle!", "WAVE", "Alliance" },
      { "emote", "watches silver-blue filaments snap into crisp geometry. \"Darnassus anchor nearly set -- ready for the jump?\"", nil, "Alliance" },
    },
    refined = {
      { "emote", "draws an exquisite silver-blue arch reminiscent of Eldre'Thalas's marble courts. \"Composing direct passage to Darnassus. Do mind your poise before our Kaldorei cousins.\"", "BOW", "Alliance" },
      { "say", "Weaving a dignified High Order gateway to Darnassus -- courteous, quiet, and exact.", "POINT", "Alliance" },
      { "emote", "smooths the shimmering border with effortless grace. \"Teldrassil's anchor is nearly settled.\"", nil, "Alliance" },
    },
    eccentric = {
      { "emote", "spins five silver-blue runes that hum in old Darnassian cadence. \"Ooh! Darnassus's moonwells make the ley-threads chime like windchimes! Portal forming!\"", "POINT", "Alliance" },
      { "say", "Folding space straight to Darnassus! Let us see if the Sentinels notice my improved pylon harmonic!", "WAVE", "Alliance" },
      { "emote", "beads bright azure sparks along a gathering frame. \"Almost locked onto Darnassus -- hold onto your hair-feathers!\"", nil, "Alliance" },
    },
    zealous = {
      { "emote", "carves a proud silver-sapphire archway blazing with High Order resolve. \"Summoning the gateway to Darnassus! Shen'dorei and Kaldorei march as one Alliance!\"", "SALUTE", "Alliance" },
      { "say", "Weaving our path to Darnassus! Ancient exile ends where Alliance unity begins!", "POINT", "Alliance" },
      { "emote", "channels steady blue fire into the Teldrassil anchor. \"Darnassus's gate gathers -- prepare to advance!\"", nil, "Alliance" },
    },
    grizzled = {
      { "emote", "plants both feet and pulls a clean silver-blue arch into alignment. \"Darnassus portal coming up. Quiet halls ahead -- respect the Sentinels.\"", "POINT", "Alliance" },
      { "say", "Opening the gate to Darnassus now. Step through cleanly when it locks.", "SALUTE", "Alliance" },
      { "emote", "steadies the glowing rim with practiced calm. \"Almost locked to Darnassus. Keep moving.\"", nil, "Alliance" },
    },
    humble = {
      { "emote", "weaves soft silver-blue light into a respectful, gathering doorway. \"Opening a quiet passage to Darnassus -- I am always grateful our cousins welcome us.\"", "BOW", "Alliance" },
      { "say", "Forming the way to Darnassus now. Please step through gently once it steadies.", "WAVE", "Alliance" },
      { "emote", "holds the luminous seam with tender care. \"Darnassus's anchor is almost ready for everyone.\"", nil, "Alliance" },
    },
  })
end

-- ------------------------------- 2. Skyborne High Order (Alliance) SHARED --
do
  appendRaceVoices("SHARED", "hello", "Skyborne", {
    honorable = {
      { "emote", "lays a palm over the heart and inclines the swept-back ears with poise. \"High Order greetings, comrade. Elaadrin Evengale's allies are always welcome.\"", "BOW", "Alliance" },
      { "say", "Well met, %t! May the High Order's pact with the Alliance stand firm beside you.", "SALUTE", "Alliance" },
    },
    boisterous = {
      { "emote", "steps forward lightly off a Walk on Air glide, hair-feathers stirring. \"High Order present and accounted for! Fresh off the Dalaran skyboat!\"", "CHEER", "Alliance" },
      { "say", "Hail, %t! Stormwind, Ironforge, Darnassus, and Valanaar -- finest Alliance company in Azeroth!", "WAVE", "Alliance" },
    },
    mystic = {
      { "emote", "traces a pale Zephyr tattoo at the temple, storm-lit eyes calm. \"The ley-currents aligned before our paths crossed. High Order peace to you.\"", nil, "Alliance" },
      { "say", "Greetings, %t. Read the ley closely, and you will see the Alliance's threads draw us together.", "NOD", "Alliance" },
    },
    spiritual = {
      { "emote", "presses both palms together beneath woven hair-feathers. \"May clear currents and the Alliance's light guide your steps today.\"", "BOW", "Alliance" },
      { "say", "Peace and clear currents to you, %t. Glad to meet an ally beneath the High Order's banner.", "WAVE", "Alliance" },
    },
    cunning = {
      { "emote", "flips a Kirin Tor transit seal across slender knuckles with a smirk. \"High Order envoy, newly landed from Dalaran. Shall we make this profitable?\"", "CHUCKLE", "Alliance" },
      { "say", "Well met, %t. Elaadrin Evengale values sharp allies -- you look the part.", "NOD", "Alliance" },
    },
    grim = {
      { "emote", "gives a crisp tilt of the chin, storm-grey gaze steady. \"High Order. Zephras's pylons need allies, not speeches. Glad you are here.\"", "NOD", "Alliance" },
      { "say", "Greetings, %t. Stand firm for the Alliance, and we will have no quarrel.", "SALUTE", "Alliance" },
    },
    jovial = {
      { "emote", "adjusts a bright hair-feather with an easy smile. \"Fair winds from Valanaar and Dalaran alike! Wonderful to meet another Alliance face!\"", "WAVE", "Alliance" },
      { "say", "Well met, %t! Have you ever ridden the skyboat over Alterac? Quite the arrival!", "CHUCKLE", "Alliance" },
    },
    explorer = {
      { "emote", "tucks a folded map of Elwynn and Khaz Modan into the sash. \"High Order scout checking in -- every Alliance road holds a new marvel!\"", "WAVE", "Alliance" },
      { "say", "Hail, %t! From Zephras Isle's spires to Stormwind's canals, glad to share the trail!", "NOD", "Alliance" },
    },
    refined = {
      { "emote", "inclines the head with Eldre'Thalas poise, hair-feathers neatly braided. \"High Order salutations. One is pleased to encounter civilized Alliance company.\"", "BOW", "Alliance" },
      { "say", "A pleasure, %t. Elaadrin Evengale speaks highly of our Alliance hosts.", "NOD", "Alliance" },
    },
    eccentric = {
      { "emote", "peers curiously at the ambient air before beaming brightly. \"Fair winds! The ley-resonance down here near Alliance stone is positively delightful!\"", "WAVE", "Alliance" },
      { "say", "Greetings, %t! Fresh from Valanaar via Dalaran -- have you noticed how loud lowland boots are?", "CHUCKLE", "Alliance" },
    },
    zealous = {
      { "emote", "draws upright with a fierce gleam in storm-bright eyes. \"High Order greetings! Together with the Alliance, we secure Zephras's future!\"", "SALUTE", "Alliance" },
      { "say", "Hail, %t! By Elaadrin's resolve and the Lion's standard, well met!", "CHEER", "Alliance" },
    },
    grizzled = {
      { "emote", "touches two fingers to a weathered Wayfinder mark on the cheek. \"High Order veteran. Took the Dalaran boat down to pull my weight.\"", "NOD", "Alliance" },
      { "say", "Good to see you, %t. Keep your guard up and Alliance colors clean.", "SALUTE", "Alliance" },
    },
    humble = {
      { "emote", "offers a warm, gentle smile beneath softly swaying hair-feathers. \"Warm greetings from the High Order -- honored to walk beside the Alliance.\"", "BOW", "Alliance" },
      { "say", "Well met, %t. Thank you for welcoming a Shen'dorei traveler so kindly.", "WAVE", "Alliance" },
    },
  })

  appendRaceVoices("SHARED", "bye", "Skyborne", {
    honorable = {
      { "emote", "lays a hand over the heart in the High Order's formal parting. \"Walk light, comrade. May Alliance stone shelter you until we meet again.\"", "BOW", "Alliance" },
      { "say", "Fair winds until our next watch, %t. The High Order remembers its oaths.", "SALUTE", "Alliance" },
    },
    boisterous = {
      { "emote", "flings a cheerful salute toward the rafters with a wide grin. \"Off to catch the Dalaran skyboat -- keep the Alliance banner flying high!\"", "WAVE", "Alliance" },
      { "say", "Walk light, %t! Save a tale or two for my next trip down from Valanaar!", "SALUTE", "Alliance" },
    },
    mystic = {
      { "emote", "lets a faint azure thread fade between the fingertips. \"Our ley-paths part for a while. May steady currents carry you.\"", nil, "Alliance" },
      { "say", "Farewell, %t. Follow the quiet ley back to Alliance sanctuary.", "BOW", "Alliance" },
    },
    spiritual = {
      { "emote", "inclines the brow with serene grace. \"May fair winds and gentle grace watch over your road back to Stormwind or Darnassus.\"", "BOW", "Alliance" },
      { "say", "Walk in peace, %t. May the leylines keep you whole until we meet once more.", "WAVE", "Alliance" },
    },
    cunning = {
      { "emote", "tucks a travel seal into the sleeve with a wry glint. \"Time to slip back toward Dalaran before the Kirin Tor starts charging overtime.\"", "WAVE", "Alliance" },
      { "say", "Until next time, %t. Keep Alliance coin close and Horde spies further.", "NOD", "Alliance" },
    },
    grim = {
      { "emote", "adjusts a travel cloak with sharp efficiency. \"Duty calls back toward Zephras's pylons. Stay breathing.\"", "SALUTE", "Alliance" },
      { "say", "Walk light, %t. Hold the Alliance line until I return.", "NOD", "Alliance" },
    },
    jovial = {
      { "emote", "smooths a bright hair-feather and offers a warm parting grin. \"Back up the skyboat gangplank for me -- fair winds to every Alliance ally!\"", "WAVE", "Alliance" },
      { "say", "Parting is never easy, %t! Walk light and keep a seat warm in Ironforge!", "BOW", "Alliance" },
    },
    explorer = {
      { "emote", "rolls up a well-inked Alliance route chart with eager poise. \"Another map filled, another landmark calling -- tailwinds to you!\"", "WAVE", "Alliance" },
      { "say", "Safe trails, %t! I will send word from Valanaar once I chart the next route!", "NOD", "Alliance" },
    },
    refined = {
      { "emote", "offers an immaculate Eldre'Thalas farewell gesture. \"A most agreeable company. Fair winds back to Stormwind's finest halls.\"", "BOW", "Alliance" },
      { "say", "Adieu, %t. Pray give my regards to the Kirin Tor and our Alliance hosts.", "NOD", "Alliance" },
    },
    eccentric = {
      { "emote", "taps a pocket ley-gauge that chimes softly. \"Ooh, my skyboat departs Dalaran in twenty minutes -- tailwinds and tidy ley-harmonics to you!\"", "WAVE", "Alliance" },
      { "say", "Walk light, %t! Do not forget to step lightly -- lowland gravity is stubborn!", "NOD", "Alliance" },
    },
    zealous = {
      { "emote", "snaps a sharp High Order parting gesture, eyes bright. \"For Elaadrin Evengale and the Alliance -- until we rally again!\"", "SALUTE", "Alliance" },
      { "say", "Stand unbroken, %t! Fair winds until our banners meet in battle once more!", "BOW", "Alliance" },
    },
    grizzled = {
      { "emote", "checks pack straps and lifts two fingers from the brow. \"Heading back toward Valanaar's garrison. Keep your powder dry.\"", "SALUTE", "Alliance" },
      { "say", "Walk light, %t. Watch the flanks on your way back to Alliance walls.", "NOD", "Alliance" },
    },
    humble = {
      { "emote", "folds both hands warmly in quiet gratitude. \"Thank you for your kindness today -- may your path back to Alliance shelter be peaceful.\"", "BOW", "Alliance" },
      { "say", "Gentle winds on your road, %t. It was an honor walking beside you.", "WAVE", "Alliance" },
    },
  })

  appendRaceVoices("SHARED", "thanks", "Skyborne", {
    honorable = {
      { "emote", "touches two fingers to the hair-feathers and inclines the head. \"The High Order honors a debt cleanly. You have my sincere gratitude.\"", "THANK", "Alliance" },
      { "say", "My warm gratitude, %t. Elaadrin Evengale chose well in allying with folk like you.", "BOW", "Alliance" },
    },
    boisterous = {
      { "emote", "claps a palm over the chest with an exuberant grin. \"Splendid work! I will brag about Alliance teamwork all the way back to Valanaar!\"", "THANK", "Alliance" },
      { "say", "Big thanks, %t! Next round at Ironforge or Dalaran is firmly on the High Order!", "CHEER", "Alliance" },
    },
    mystic = {
      { "emote", "lets a brief silver spark answer from an open palm. \"Kindness steadies the ley more surely than stone. I am grateful.\"", "THANK", "Alliance" },
      { "say", "My quiet thanks, %t. That timely aid shifted the current in our favor.", "BOW", "Alliance" },
    },
    spiritual = {
      { "emote", "places both hands gently over the heart. \"May fair winds return your generosity tenfold, ally of the High Order.\"", "THANK", "Alliance" },
      { "say", "Blessings and gratitude upon you, %t. True Alliance grace shines in deeds like that.", "BOW", "Alliance" },
    },
    cunning = {
      { "emote", "tips two fingers off the brow with an approving smirk. \"Cleanly done -- the Kirin Tor would have billed triple for half that help.\"", "THANK", "Alliance" },
      { "say", "Much obliged, %t. Remind me to return the favor when the High Order owes you one.", "NOD", "Alliance" },
    },
    grim = {
      { "emote", "gives a curt, respectful inclination of the head. \"Solid aid. Zephras's defenders remember who stood up.\"", "THANK", "Alliance" },
      { "say", "My thanks, %t. Reliable Alliance allies are worth more than gold.", "SALUTE", "Alliance" },
    },
    jovial = {
      { "emote", "beams brightly, hair-feathers bobbing with genuine delight. \"Oh, splendid! No wonder the High Order fell in love with the Alliance!\"", "THANK", "Alliance" },
      { "say", "Many thanks, %t! You make working down in the lowlands a genuine joy!", "WAVE", "Alliance" },
    },
    explorer = {
      { "emote", "jots a quick grateful note beside a trail mark. \"Massive thanks! That kind of teamwork keeps every Alliance expedition rolling!\"", "THANK", "Alliance" },
      { "say", "Appreciate that, %t! Glad to share any corner of Azeroth with you!", "NOD", "Alliance" },
    },
    refined = {
      { "emote", "offers a poised Eldre'Thalas gesture of appreciation. \"Most gracious indeed. The High Order recognizes true Alliance courtesy.\"", "THANK", "Alliance" },
      { "say", "My sincere gratitude, %t. Executed with impeccable timing and taste.", "BOW", "Alliance" },
    },
    eccentric = {
      { "emote", "taps both wrists together in thrilled appreciation. \"Marvelous! That help was smoother than a freshly calibrated Valanaar pylon!\"", "THANK", "Alliance" },
      { "say", "Thank you kindly, %t! Even Dalaran's archmages could learn a trick from your timing!", "WAVE", "Alliance" },
    },
    zealous = {
      { "emote", "lifts a crisp salute charged with High Order pride. \"Honor and thanks! Such swift devotion keeps the Alliance victorious!\"", "THANK", "Alliance" },
      { "say", "You have my fierce gratitude, %t! Together we lift Zephras and the Alliance alike!", "SALUTE", "Alliance" },
    },
    grizzled = {
      { "emote", "gives a steady veteran's tap to the chest. \"Much obliged. Clean work keeps us all upright.\"", "THANK", "Alliance" },
      { "say", "Good assist, %t. Proud to wear the same Alliance colors.", "NOD", "Alliance" },
    },
    humble = {
      { "emote", "lowers the gaze briefly in heartfelt appreciation. \"Thank you so warmly -- the Alliance's generosity humbles this Shen'dorei every day.\"", "THANK", "Alliance" },
      { "say", "I am deeply grateful, %t. Please accept a modest High Order traveler's thanks.", "BOW", "Alliance" },
    },
  })

  appendRaceVoices("SHARED", "onward", "Skyborne", {
    honorable = {
      { "emote", "steps lightly forward, storm-clear gaze fixed ahead. \"Onward for the High Order and the Alliance! Keep our pace measured and true.\"", "SALUTE", "Alliance" },
      { "say", "With me, %t! Elaadrin Evengale's allies do not stall when duty calls.", "POINT", "Alliance" },
    },
    boisterous = {
      { "emote", "springs forward with Wind Blessed haste, hair-feathers streaming back. \"Forward, Alliance! Move like a Galestrider on a fresh charge!\"", "CHEER", "Alliance" },
      { "say", "Step light and push ahead, %t! Glory does not wait at the skyboat dock!", "POINT", "Alliance" },
    },
    mystic = {
      { "emote", "follows the pull of an unseen ley-current down the corridor. \"The ley leans forward. Come -- the moment favors our stride.\"", "POINT", "Alliance" },
      { "say", "Advance with me, %t. The High Order's path opens just ahead.", "SALUTE", "Alliance" },
    },
    spiritual = {
      { "emote", "lifts a calm palm toward the road ahead. \"May tailwinds ease our pace as the Alliance presses forward together.\"", "POINT", "Alliance" },
      { "say", "Step onward in harmony, %t. Clear currents guide every stride.", "SALUTE", "Alliance" },
    },
    cunning = {
      { "emote", "glances ahead with a sharp smirk and gestures briskly. \"Time is mana, and standing still pays neither. Move out, Alliance.\"", "POINT", "Alliance" },
      { "say", "After you, %t -- or beside you, if we want the best share of the prize.", "SALUTE", "Alliance" },
    },
    grim = {
      { "emote", "tightens grip and steps into the vanguard without a pause. \"Move. Zephras's crisis will not wait while we catch our footing.\"", "POINT", "Alliance" },
      { "say", "Push forward, %t. Keep tight formation for the Alliance.", "SALUTE", "Alliance" },
    },
    jovial = {
      { "emote", "bounces lightly on the balls of both feet with a grin. \"Step light, everyone! Even without a Galestrider, we can cover some ground!\"", "POINT", "Alliance" },
      { "say", "Onward, %t! Dalaran, Stormwind, or the next boss -- adventure waits!", "CHEER", "Alliance" },
    },
    explorer = {
      { "emote", "gestures eagerly down the corridor with a folded map. \"Forward march! Never know what ancient marvel waits past the next turn!\"", "POINT", "Alliance" },
      { "say", "Lead on or follow close, %t -- every step expands our High Order chart!", "CHEER", "Alliance" },
    },
    refined = {
      { "emote", "advances with unhurried Eldre'Thalas elegance. \"Shall we proceed? Punctuality is a High Order virtue.\"", "SALUTE", "Alliance" },
      { "say", "Pray advance beside me, %t. Let us show our foes Alliance composure.", "POINT", "Alliance" },
    },
    eccentric = {
      { "emote", "hops forward with Wind Blessed eagerness, hair-feathers fluttering. \"Up-tempo, Alliance! Forward momentum improves ley-circulation by at least twelve percent!\"", "CHEER", "Alliance" },
      { "say", "Onward, %t! Let us test our stride against lowland gravity!", "POINT", "Alliance" },
    },
    zealous = {
      { "emote", "raises a blazing gaze toward the front line. \"Advance for the High Order! Advance for the Alliance! Nothing halts our stride!\"", "CHEER", "Alliance" },
      { "say", "Press forward with me, %t! Victory belongs to the High Order vanguard!", "SALUTE", "Alliance" },
    },
    grizzled = {
      { "emote", "jerks a chin down the path with veteran urgency. \"Pack up and move out. Open trail or dungeon, we keep pushing.\"", "POINT", "Alliance" },
      { "say", "Stay on my shoulder, %t. Steady pace wins the crawl.", "SALUTE", "Alliance" },
    },
    humble = {
      { "emote", "takes a quiet, encouraging step ahead and looks back kindly. \"Whenever everyone is ready, let us carry on together for the Alliance.\"", "POINT", "Alliance" },
      { "say", "Right beside you, %t. Step by steady step, we will see this through.", "SALUTE", "Alliance" },
    },
  })
end

do
  appendRaceVoices("SHARED", "victory", "Skyborne", {
    honorable = {
      { "emote", "presses a palm to the heart, hair-feathers settling cleanly. \"Victory for the High Order and the Alliance! Honor to every ally who held the line.\"", "SALUTE", "Alliance" },
      { "say", "Well struck, %t! Elaadrin Evengale would commend today's discipline.", "BOW", "Alliance" },
    },
    boisterous = {
      { "emote", "throws both arms high, hair-feathers bouncing with triumph. \"THAT is how the High Order and the Alliance settle a fight!\"", "CHEER", "Alliance" },
      { "say", "Ha! What a finish, %t! Dalaran and Stormwind will hear about this triumph!", "ROAR", "Alliance" },
    },
    mystic = {
      { "emote", "watches the scattered arcane dust settle in serene silence. \"The ley-currents return to balance. Our victory is complete.\"", "NOD", "Alliance" },
      { "say", "Cleanly ended, %t. Eldre'Thalas's ancient discipline still prevails.", "BOW", "Alliance" },
    },
    spiritual = {
      { "emote", "inclines the brow with calm gratitude over the quiet field. \"Thanks be for our deliverance and the Alliance's steadfast courage.\"", "BOW", "Alliance" },
      { "say", "Peace returns after the storm, %t. Blessings upon every brave heart here.", "CHEER", "Alliance" },
    },
    cunning = {
      { "emote", "brushes dust off the cuffs with a satisfied smirk. \"Precision beats brute force every single time. High Order takes the field.\"", "CHUCKLE", "Alliance" },
      { "say", "Textbook execution, %t -- almost makes Alliance service look effortless.", "APPLAUD", "Alliance" },
    },
    grim = {
      { "emote", "lets out a slow sigh, eyes already scanning the next doorway. \"Foe is down. One more threat cleared for Zephras and the Alliance.\"", "NOD", "Alliance" },
      { "say", "It is done, %t. Patch your wounds before the next wave.", "SALUTE", "Alliance" },
    },
    jovial = {
      { "emote", "spins lightly on a heel with a radiant grin. \"High Order victory! Who says elegance and grit do not mix?!\"", "CHEER", "Alliance" },
      { "say", "Splendid finish, %t! That deserves a proper Alliance celebration back in Valanaar!", "APPLAUD", "Alliance" },
    },
    explorer = {
      { "emote", "marks a bold check beside the encounter in a field journal. \"Another triumph logged for the High Order and the Alliance!\"", "CHEER", "Alliance" },
      { "say", "What a rush, %t! Wait until Ironforge and Dalaran hear how cleanly we cleared this!", "APPLAUD", "Alliance" },
    },
    refined = {
      { "emote", "straightens a braided hair-feather without a crease out of place. \"A crisp, civilized triumph -- wholly befitting the High Order.\"", "APPLAUD", "Alliance" },
      { "say", "Bravo, %t. Alliance poise and Shen'dorei mastery win the day.", "BOW", "Alliance" },
    },
    eccentric = {
      { "emote", "beams wildly as residual arcane sparks crackle around both wrists. \"Magnificent! Our tactical harmonics peaked right on the final blow!\"", "CHEER", "Alliance" },
      { "say", "Triumph, %t! Pure High Order brilliance -- write that down for the Kirin Tor!", "APPLAUD", "Alliance" },
    },
    zealous = {
      { "emote", "raises a proud fist blazing with Alliance conviction. \"GLORY TO THE HIGH ORDER! GLORY TO THE ALLIANCE! Every foe breaks before us!\"", "ROAR", "Alliance" },
      { "say", "Unstoppable, %t! By Elaadrin's standard, we march from triumph to triumph!", "CHEER", "Alliance" },
    },
    grizzled = {
      { "emote", "wipes grime from a Wayfinder tattoo and exhales steadily. \"Target down, squad intact. Good day for the Alliance.\"", "NOD", "Alliance" },
      { "say", "Solid finish, %t. Clean work from start to close.", "SALUTE", "Alliance" },
    },
    humble = {
      { "emote", "offers a relieved, heartfelt smile to everyone standing whole. \"We came through together -- thank you all for carrying the Alliance to victory.\"", "APPLAUD", "Alliance" },
      { "say", "What wonderful teamwork, %t. I am just grateful we all stood tall at the end.", "BOW", "Alliance" },
    },
  })

  -- as many as Thanks gets above (rp-grats.test.lua)
  appendRaceVoices("SHARED", "grats", "Skyborne", {
    honorable = {
      { "emote", "stands tall and lays a palm over the heart. \"Such a deed honors the whole Alliance. The High Order will remember it.\"", "SALUTE", "Alliance" },
      { "say", "Congratulations, %t. Elaadrin Evengale speaks highly of allies with half your merit.", "CONGRATULATE", "Alliance" },
    },
    boisterous = {
      { "emote", "bounces on both heels, hair-feathers flying every which way. \"NOW we are talking! Somebody tell Stormwind to ring every bell it has!\"", "CHEER", "Alliance" },
      { "say", "Look at you, %t! I am telling this story in Valanaar until they beg me to stop!", "LAUGH", "Alliance" },
    },
    mystic = {
      { "emote", "watches a pale spark circle once above an open palm. \"The leylines brightened a moment ago. Now I see whose fortune they were marking.\"", "NOD", "Alliance" },
      { "say", "The pylons of Zephras hum for you, %t. Few in the Alliance ever earn that note.", "CONGRATULATE", "Alliance" },
    },
    spiritual = {
      { "emote", "closes both eyes in a moment of glad reverence. \"May this blessing be the first of many. The High Order rejoices with you.\"", "BOW", "Alliance" },
      { "say", "Joy to you, %t! Every ally's good fortune makes the whole Alliance lighter.", "CHEER", "Alliance" },
    },
    cunning = {
      { "emote", "raises one eyebrow, plainly impressed and trying to hide it. \"Not bad at all. The High Order may have to start taking notes.\"", "APPLAUD", "Alliance" },
      { "say", "Congratulations, %t. Do mention your High Order friends when Stormwind hands out the rewards.", "CHUCKLE", "Alliance" },
    },
    grim = {
      { "emote", "meets the news with a rare, brief softening of the jaw. \"The Alliance needed some good news. You brought it.\"", "NOD", "Alliance" },
      { "say", "You put in the work, %t. The High Order respects that more than titles.", "SALUTE", "Alliance" },
    },
    jovial = {
      { "emote", "twirls in place, beaming from ear to swept-back ear. \"Oh, this calls for music! Does the Alliance have an official song for this?\"", "DANCE", "Alliance" },
      { "say", "Hooray for %t! The whole High Order is going to be insufferably proud of you!", "CHEER", "Alliance" },
    },
    explorer = {
      { "emote", "flips to a clean page and underlines the date twice. \"First entry of the day: an Alliance friend does something marvelous!\"", "CHEER", "Alliance" },
      { "say", "Congratulations, %t! That one goes on the High Order's map in the brightest ink I own!", "CONGRATULATE", "Alliance" },
    },
    refined = {
      { "emote", "offers a measured round of approval with perfect Highborne poise. \"Exquisitely done. The Alliance is fortunate in its company.\"", "APPLAUD", "Alliance" },
      { "say", "My compliments, %t. Even Dalaran's most exacting scholars would approve.", "BOW", "Alliance" },
    },
    eccentric = {
      { "emote", "releases a shower of tiny violet sparks that spell nothing in particular. \"It was meant to say CONGRATULATIONS! The High Order is still working on the spelling!\"", "CHEER", "Alliance" },
      { "say", "I ran the numbers, %t! You are now eleven percent more splendid than the Alliance average!", "CONGRATULATE", "Alliance" },
    },
    zealous = {
      { "emote", "thrusts a fist high, eyes alight with fierce pride. \"Let all of Azeroth take note! This is what the Alliance is made of!\"", "ROAR", "Alliance" },
      { "say", "All honor to %t! The High Order stands prouder for having you beside it!", "SALUTE", "Alliance" },
    },
    grizzled = {
      { "emote", "looks the lucky one over and gives an approving grunt. \"Seen plenty of Alliance recruits come and go. This one is going places.\"", "NOD", "Alliance" },
      { "say", "You earned that the hard way, %t. The Alliance could use a few more like you.", "SALUTE", "Alliance" },
    },
    humble = {
      { "emote", "smiles shyly beneath softly swaying hair-feathers. \"I am so happy for you. It is an honor just to share an Alliance banner.\"", "BOW", "Alliance" },
      { "say", "Congratulations, %t. Nobody in the High Order deserves it more, and I mean that kindly.", "APPLAUD", "Alliance" },
    },
  })

  appendRaceVoices("SHARED", "rest", "Skyborne", {
    honorable = {
      { "emote", "sits with poised posture and draws quietly on Read Ley Line. \"A brief pause to restore our reserves, Alliance. Readiness is half of honor.\"", "NOD", "Alliance" },
      { "say", "Take a calm moment, %t. Even High Order stalwarts mend their pace between clashes.", "BOW", "Alliance" },
    },
    boisterous = {
      { "emote", "drops onto a stone block and stretches both arms wide. \"Quick breather, Alliance! Let me Read Ley Line and shake the dust off my boots!\"", "CHUCKLE", "Alliance" },
      { "say", "Rest those knees a minute, %t! We will be back on the march in two shakes!", "WAVE", "Alliance" },
    },
    mystic = {
      { "emote", "closes storm-bright eyes and lets quiet ley-currents mend the spirit. \"Read the ley in stillness; haste blinds the listener.\"", nil, "Alliance" },
      { "say", "Pause beside me, %t. Stillness refills what battle spends.", "NOD", "Alliance" },
    },
    spiritual = {
      { "emote", "folds both hands in calm repose, hair-feathers resting still. \"May quiet currents renew every weary Alliance soul during this pause.\"", "BOW", "Alliance" },
      { "say", "Rest gently a moment, %t. Clear currents restore the willing heart.", "WAVE", "Alliance" },
    },
    cunning = {
      { "emote", "leans back comfortably and checks a Kirin Tor pocket watch. \"Short pause -- smart Alliance crews refill mana before the bill comes due.\"", "CHUCKLE", "Alliance" },
      { "say", "Catch a quick pause, %t. Let the impatient ones trip the next trap.", "NOD", "Alliance" },
    },
    grim = {
      { "emote", "crouches on one knee, keeping one eye on the corridor while drawing on the ley. \"Short rest. Mend gear, refill reserves, stay alert.\"", "NOD", "Alliance" },
      { "say", "Hold a minute, %t. Empty mana gets Alliance troops buried.", nil, "Alliance" },
    },
    jovial = {
      { "emote", "hops lightly onto a crate and smooths a bright hair-feather with a smile. \"Quick High Order tea-break! Anyone want a Dalaran story while we recharge?\"", "WAVE", "Alliance" },
      { "say", "Grab a sip and relax a moment, %t -- even Galestriders pause between gallops!", "CHUCKLE", "Alliance" },
    },
    explorer = {
      { "emote", "opens a travel satchel to sketch a quick corner note while resting. \"Two-minute pause to Read Ley Line and update the Alliance route notes!\"", "NOD", "Alliance" },
      { "say", "Take a breather, %t! Checking the bearings while our mana fills back up!", "WAVE", "Alliance" },
    },
    refined = {
      { "emote", "takes an unhurried, immaculate pause, fingertips poised to Read Ley Line. \"A brief intermission to restore composure -- civilization demands no less.\"", "NOD", "Alliance" },
      { "say", "Pray take a civilized moment, %t. Rushed spellcraft is dreadful form.", "BOW", "Alliance" },
    },
    eccentric = {
      { "emote", "sits cross-legged humming softly to align with the local ley-node. \"Hold on -- Read Ley Line works twice as fast if I stop fidgeting for ten seconds!\"", "CHUCKLE", "Alliance" },
      { "say", "Quick pause, %t! Recharging my High Order batteries before my next brilliant theory!", "WAVE", "Alliance" },
    },
    zealous = {
      { "emote", "draws a fierce, steady draft of ley-energy with disciplined focus. \"A swift pause to refill our fire -- then the Alliance strikes anew!\"", "SALUTE", "Alliance" },
      { "say", "Gather your strength, %t! High Order resolve never sleeps for long!", "NOD", "Alliance" },
    },
    grizzled = {
      { "emote", "checks bootlaces and takes a slow drink while watching the flanks. \"Quick halt. Water up, patch up, move out on my mark.\"", "NOD", "Alliance" },
      { "say", "Take five, %t. Veteran crews rest when they can, not when they collapse.", nil, "Alliance" },
    },
    humble = {
      { "emote", "steps aside gently so others can rest comfortably first. \"Please take all the pause you need -- I will keep a quiet watch while we recharge.\"", "BOW", "Alliance" },
      { "say", "Rest easy a moment, %t. Glad to wait until everyone feels restored.", "WAVE", "Alliance" },
    },
  })

  appendRaceVoices("SHARED", "lore", "Skyborne", {
    honorable = {
      { "emote", "touches a braided hair-feather in solemn remembrance. \"Our forebears fled Eldre'Thalas for Skywall's shelter; today Elaadrin Evengale leads the High Order beside the Alliance.\"", "NOD", "Alliance" },
      { "say", "Remember this, %t: Zephras Isle's failing pylons taught the High Order that arcane mastery and Alliance honor must stand together.", "BOW", "Alliance" },
    },
    boisterous = {
      { "emote", "gestures grandly toward the vaulted air overhead. \"Ten thousand years tucked up on Zephras Isle, and now the High Order sails straight into Dalaran!\"", "WAVE", "Alliance" },
      { "say", "Fun High Order history, %t: we traded waiting on vanished wind spirits for Kirin Tor alliances and pure ley-craft!", "CHUCKLE", "Alliance" },
    },
    mystic = {
      { "emote", "traces an ancient Highborne glyph that shimmers faintly in blue. \"When the wind spirits departed Zephras Isle, Elaadrin looked back to Eldre'Thalas's ley-arts.\"", nil, "Alliance" },
      { "say", "Listen closely, %t: the High Order's gift to Read Ley Line echoes the same magic that once lit Dire Maul's spires.", "NOD", "Alliance" },
    },
    spiritual = {
      { "emote", "folds both hands quietly over the heart. \"Though the wind spirits vanished from Zephras, the High Order walks in hope beside our Alliance kin.\"", "BOW", "Alliance" },
      { "say", "Old memory binds us, %t -- Shen'dorei and Kaldorei parted after the Sundering, yet today our paths reunite.", "NOD", "Alliance" },
    },
    cunning = {
      { "emote", "taps a temple inked with a Wayfinder mark and smirks dryly. \"Others pray to empty air while Elaadrin Evengale secured Kirin Tor backing and Dalaran docks.\"", "CHUCKLE", "Alliance" },
      { "say", "History lesson, %t: surviving ten millennia in Skywall takes sharp deals -- joining the Alliance was our smartest yet.", "NOD", "Alliance" },
    },
    grim = {
      { "emote", "speaks in a low, flat tone, storm-grey eyes narrowed. \"Zephras's wind pylons are failing, and the Al'Aketh cult circles our ruin. That is why the High Order allied with Dalaran.\"", "NOD", "Alliance" },
      { "say", "Know the stakes, %t: if our ley-craft fails, Valanaar and Thendal fall into the abyss.", nil, "Alliance" },
    },
    jovial = {
      { "emote", "grins warmly while gesturing toward a Dalaran travel seal. \"Did you know our ancestors came from Eldre'Thalas before floating up to Skywall? Quite the neighborhood upgrade!\"", "WAVE", "Alliance" },
      { "say", "Ask any High Order scholar, %t -- from Valanaar's Galestrider stables to Dalaran's skyboat, we Shen'dorei travel in style!", "CHUCKLE", "Alliance" },
    },
    explorer = {
      { "emote", "flips open a field notebook sketched with Valanaar pylons and Alterac spires. \"The High Order's skyboat lands right near Dalaran -- linking Skywall to all of the Eastern Kingdoms!\"", "POINT", "Alliance" },
      { "say", "Wild bit of lore, %t: the Shen'dorei were rebels from Eldre'Thalas, and now our ley-craft bridges Zephras straight to Stormwind!", "NOD", "Alliance" },
    },
    refined = {
      { "emote", "speaks with crisp Eldre'Thalas diction, posture immaculate. \"The High Order preserves our finest Highborne scholarship, now gracefully shared with Dalaran's Kirin Tor.\"", "NOD", "Alliance" },
      { "say", "One should appreciate our lineage, %t: from Eldre'Thalas to Zephras Isle, Shen'dorei intellect never dimmed.", "BOW", "Alliance" },
    },
    eccentric = {
      { "emote", "counts excitedly on slender fingers as arcane motes pop. \"Eldre'Thalas exile, Skywall sanctuary, vanished wind spirits, failing pylons, Kirin Tor pact -- our chronicles are riveting!\"", "WAVE", "Alliance" },
      { "say", "Think about it, %t: Valanaar's ley-pylons and Dalaran's violet wards use nearly the exact same harmonic geometry!", "CHUCKLE", "Alliance" },
    },
    zealous = {
      { "emote", "lifts a proud chin, storm-bright eyes blazing with purpose. \"Elaadrin Evengale showed the High Order the true path: arcane self-mastery and Alliance brotherhood!\"", "SALUTE", "Alliance" },
      { "say", "Never forget, %t: the Al'Aketh cult and every enemy of Dalaran alike will learn what united Shen'dorei and Alliance strength can do!", "POINT", "Alliance" },
    },
    grizzled = {
      { "emote", "taps a weathered travel badge from Valanaar's docks. \"Short version: wind spirits vanished, pylons started cracking, Elaadrin cut a deal with Dalaran. Now we fight.\"", "NOD", "Alliance" },
      { "say", "Old Highborne roots, new Alliance allies, %t -- works well enough when the Al'Aketh or any foe shows up.", nil, "Alliance" },
    },
    humble = {
      { "emote", "touches a soft hair-feather with gentle wonder. \"We Shen'dorei lived hidden on Zephras Isle for ages; sharing our story with the Alliance still feels like a gift.\"", "BOW", "Alliance" },
      { "say", "Our elders still speak softly of Eldre'Thalas, %t, and we are grateful Dalaran and Darnassus opened their doors to us.", "NOD", "Alliance" },
    },
  })

  appendRaceVoices("SHARED", "taunt", "Skyborne", {
    honorable = {
      { "emote", "draws upright with cold High Order dignity, storm-bright eyes locked forward. \"Face the High Order and the Alliance openly, Horde, if any honor remains in you!\"", "SALUTE", "Alliance" },
      { "say", "Step forward, %t! Answer the Alliance's challenge instead of hiding behind Orgrimmar's walls!", "POINT", "Alliance" },
    },
    boisterous = {
      { "emote", "steps forward lightly with a fierce, mocking grin. \"Come on, Horde! Even a half-broken Zephras pylon hits harder than that!\"", "ROAR", "Alliance" },
      { "say", "Hey %t! Hurry back to your outpost before the High Order sends you tumbling!", "LAUGH", "Alliance" },
    },
    mystic = {
      { "emote", "traces a cutting sapphire arc through the air, eyes gleaming. \"I read the ley around you -- your defeat is already written.\"", "POINT", "Alliance" },
      { "say", "Poor %t -- clinging to vanished spirits and Horde banners while the High Order commands the storm!", "CHUCKLE", "Alliance" },
    },
    spiritual = {
      { "emote", "fixes a calm, unyielding gaze upon the opposing line. \"Your aggression breaks like shallow gusts against High Order discipline.\"", "NO", "Alliance" },
      { "say", "Turn back, %t -- the Alliance stands united, and your Horde fury finds no purchase here!", "POINT", "Alliance" },
    },
    cunning = {
      { "emote", "flicks a mocking wrist with a razor-sharp smirk. \"Truly, Horde? That sloppy charge is what Orgrimmar sends against the High Order?\"", "CHUCKLE", "Alliance" },
      { "say", "Do try harder, %t -- even the Windshapers looked less confused than you do right now!", "APPLAUD", "Alliance" },
    },
    grim = {
      { "emote", "narrows storm-grey eyes and steps squarely into the foe's path. \"Horde rabble. Come closer and learn what High Order steel and arcana cost.\"", "POINT", "Alliance" },
      { "say", "You are next, %t. The Alliance ends your march right here.", "RUDE", "Alliance" },
    },
    jovial = {
      { "emote", "tilts the head with a teasing grin, hair-feathers swaying. \"Oh, look -- Horde challengers! Try not to trip over your own boots!\"", "LAUGH", "Alliance" },
      { "say", "Careful, %t! One crisp High Order strike and you will wish you stayed on the Thunder Bluff ferry!", "CHICKEN", "Alliance" },
    },
    explorer = {
      { "emote", "cups a hand above the brow, peering mockingly down the field. \"Fascinating specimen of Horde bluster -- lots of noise, zero follow-through!\"", "POINT", "Alliance" },
      { "say", "Come test your footing, %t! The High Order outpaces Horde scouts on every map!", "LAUGH", "Alliance" },
    },
    refined = {
      { "emote", "lifts a disdainful brow, Eldre'Thalas poise utterly unruffled. \"How dreadfully uncouth. One expected better manners even from Horde brawlers.\"", "CHUCKLE", "Alliance" },
      { "say", "Really, %t? That clumsy lunging scarcely merits High Order attention.", "APPLAUD", "Alliance" },
    },
    eccentric = {
      { "emote", "squints sideways as if measuring a baffling failure. \"Remarkable! Your Horde tactics defy both common sense and basic ley-geometry!\"", "LAUGH", "Alliance" },
      { "say", "Ooh, bold pose, %t! Shame your stance is about to collapse under High Order pressure!", "CHICKEN", "Alliance" },
    },
    zealous = {
      { "emote", "blazes with righteous High Order fury, stance unbreakable. \"SHATTER BEFORE THE ALLIANCE! Neither Horde nor Windshaper betrayal halts the High Order!\"", "ROAR", "Alliance" },
      { "say", "Stand and answer for the Horde, %t! Elaadrin Evengale's vanguard sweeps you aside!", "FLEX", "Alliance" },
    },
    grizzled = {
      { "emote", "spits aside with a hard veteran glare. \"All roar and zero spine. Come take a swing at Alliance colors.\"", "RUDE", "Alliance" },
      { "say", "Quit posturing, %t. Step up or crawl back to Durotar.", "POINT", "Alliance" },
    },
    humble = {
      { "emote", "folds both hands calmly with an understated, dry smile. \"Pardon me, yet charging the High Order with that stance looks awfully unwise.\"", "NO", "Alliance" },
      { "say", "Forgive my candor, %t, yet perhaps retreating toward Horde lines would spare your pride today.", "WAVE", "Alliance" },
    },
  })
end

-- ----------------------------------- 3. Skyborne -> Alliance Cross-Race Banter --
do
  appendBanter("skyborne", "human", {
    hello = {
      { "say", "Fair winds, %t! Stormwind stone and Dalaran spires make fine company for a Shen'dorei!", "WAVE" },
      { "emote", "touches two fingers to the hair-feathers with a warm smile toward %t. \"Well met! The Kirin Tor spoke warmly of Stormwind's finest.\"", "BOW" },
    },
    bye = {
      { "say", "Walk light, %t! Give my regards to Stormwind's Mage Quarter and Dalaran's docks!", "WAVE" },
      { "say", "Fair winds on the road back to Elwynn, %t -- until our next watch!", "SALUTE" },
    },
    thanks = {
      { "say", "My warm gratitude, %t! Humanity's resolve is half the reason Elaadrin trusted the Alliance!", "THANK" },
      { "emote", "inclines the swept-back ears with sincere respect toward %t. \"Steadfast as Stormwind's walls -- thank you.\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! The High Order always backs its Stormwind allies!", "NOD" },
      { "say", "Gladly done, %t -- call it interest on the Dalaran skyboat treaty!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Forgive that slip, %t -- lowland cobblestones still catch my boots off guard!", "BOW" },
      { "say", "Tough turn, %t! Hold that stubborn human grit -- fairer currents wait ahead.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Humans really do bring the best quick-fired wit to the front line, %t!", "LAUGH" },
      { "emote", "leans back, eyes crinkling at %t's jest. \"Splendid! Even Dalaran's solemn archmages would crack a smile at that!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Clear as Stormwind's midday bells -- I am right beside you!", "NOD" },
      { "say", "Agreed cleanly, %t! High Order and Stormwind in lockstep!", "SALUTE" },
    },
    no = {
      { "say", "No, %t -- even the boldest knight of Elwynn should rethink that angle!", "NO" },
      { "say", "I must decline, %t! Let us try a smarter route before we test gravity.", "NO" },
    },
    grats = {
      { "say", "Bravo, %t! Worthy of the Valley of Heroes itself!", "APPLAUD" },
      { "say", "Splendid triumph, %t! Dalaran and Valanaar both raise a toast to that!", "CHEER" },
    },
    taunt = {
      { "say", "All polished Stormwind armor and no balance, %t! Step up and test High Order speed!", "POINT" },
      { "emote", "tilts the chin mockingly at %t. \"Slow boots, heavy steel -- are you planning to fight today or next autumn?\"", "LAUGH" },
    },
    buff = {
      { "say", "A crisp High Order weave to sharpen Stormwind's finest, %t!", "NOD" },
      { "emote", "threads bright sapphire sparks cleanly over %t. \"Lighter steps and clearer sight -- carry them well.\"", "WAVE" },
    },
    water = {
      { "say", "Chilled conjured water for you, %t -- crisp as Valanaar's cascades, zero Kirin Tor surcharge!", "WAVE" },
      { "say", "Drink deep, %t! Keeps a Stormwind champion steady through any long march!", "NOD" },
    },
  })

  appendBanter("skyborne", "dwarf", {
    hello = {
      { "say", "Fair winds, %t! From Skywall's spires to Khaz Modan's deep halls, glad to meet an Ironforge stalwart!", "WAVE" },
      { "emote", "inclines the head warmly toward %t, hair-feathers swaying. \"Well met! Tell me -- do dwarven boots ever lose traction?\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Walk light -- or stomp steady, dwarf style -- back to Ironforge, %t!", "WAVE" },
      { "say", "Fair winds and warm forge-light until we meet again, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "My sincere gratitude, %t! Solid as Ironforge bedrock when it counts!", "THANK" },
      { "emote", "lays a palm over the heart before %t. \"You stand like Khaz Modan itself -- much obliged!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Happy to lend a little high-altitude precision to dwarven grit!", "NOD" },
      { "say", "Anytime, %t! Just keep your beard clear of my ley-sparks and we are even!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apologies, %t! Good thing it takes far more than a stray draft to rattle a dwarf!", "BOW" },
      { "say", "Rough break, %t! Shake off the dust -- Khaz Modan forged you tougher than this.", "NOD" },
    },
    laugh = {
      { "say", "Haha! That Ironforge laugh could rattle the rafters back in Valanaar, %t!", "LAUGH" },
      { "emote", "grins brightly at %t's jest, ears tilting up. \"Splendid! Never a dull moment beside a Bronzebeard wit!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Solid plan -- sturdy as dwarven masonry!", "NOD" },
      { "say", "Agreed, %t! High spire and deep mountain moving as one!", "SALUTE" },
    },
    no = {
      { "say", "No, %t! Even a dwarven shieldwall should think twice before walking into that!", "NO" },
      { "say", "Pass on that one, %t -- looks shakier than a loose bridge in Dun Morogh!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Ironforge's halls will ring with songs of that feat!", "CHEER" },
      { "say", "Well earned, %t! Worthy of the Great Forge itself!", "APPLAUD" },
    },
    taunt = {
      { "say", "All heavy beard and slow boots, %t -- try catching a Shen'dorei who can Walk on Air!", "LAUGH" },
      { "emote", "taps an ear lightly while smirking down at %t. \"Keep swinging at empty air, mountain-dweller!\"", "POINT" },
    },
    buff = {
      { "say", "A crisp High Order blessing to make Khaz Modan's steel strike faster, %t!", "NOD" },
      { "emote", "settles a bright sapphire sheen across %t's shoulders. \"Swift currents paired with dwarven strength -- unbeatable.\"", "WAVE" },
    },
    water = {
      { "say", "Chilled conjured water, %t -- no Ironforge stout in this spell, I confess, yet it is crisp!", "CHUCKLE" },
      { "say", "Drink up, %t! Cold as Dun Morogh's high peaks and twice as clean!", "WAVE" },
    },
  })

  appendBanter("skyborne", "nightelf", {
    hello = {
      { "say", "Fair winds, cousin %t! Ten thousand years after Eldre'Thalas, Shen'dorei and Kaldorei stand side by side again!", "BOW" },
      { "emote", "touches two fingers to the swept-back ears in ancient Darnassian courtesy toward %t. \"Well met, kin. Time changed our paths, not our roots.\"", "WAVE" },
    },
    bye = {
      { "say", "Walk light beneath Darnassus's boughs, cousin %t -- may our kin meet often!", "BOW" },
      { "say", "Fair winds until we cross paths again, %t! Eldre'Thalas's children remember their manners.", "WAVE" },
    },
    thanks = {
      { "say", "Deepest gratitude, cousin %t! Ancient kinship shines brightest when blades are drawn!", "THANK" },
      { "emote", "presses a palm over the heart before %t with quiet reverence. \"Thank you, kin -- the rift of ten millennia feels smaller today.\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, cousin %t! Even Highborne exiles look out for their Kaldorei kin!", "NOD" },
      { "say", "Gladly done, %t -- call it an overdue peace-offering since Eldre'Thalas!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Forgive that clumsy step, cousin %t -- we Shen'dorei still rustle a few extra twigs in Kaldorei woods!", "BOW" },
      { "say", "A hard turn, %t! Patience spans millennia for our peoples; steadier moments wait ahead.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Careful, cousin %t -- you almost sounded amused by Highborne wit!", "LAUGH" },
      { "emote", "tilts the head with genuine warmth at %t. \"See? Ten thousand years apart and we still share the same dry humor!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, cousin %t! When Shen'dorei and Kaldorei agree, few forces in Azeroth can argue!", "NOD" },
      { "say", "Agreed cleanly, %t -- Darnassian clarity through and through!", "BOW" },
    },
    no = {
      { "say", "No, cousin %t -- even the rebels of Eldre'Thalas would pause before trying that!", "NO" },
      { "say", "I must disagree, %t! Let us choose a wiser course before we wake another ancient ruin.", "NO" },
    },
    grats = {
      { "say", "Splendidly earned, cousin %t! The Temple of the Moon and Valanaar's spires alike salute you!", "APPLAUD" },
      { "say", "Bravo, %t! Ancient grace and sharp skill -- proud to call you kin!", "CHEER" },
    },
    taunt = {
      { "say", "Still lecturing about Eldre'Thalas after ten millennia, %t? Show me Sentinel skill instead of scolding!", "POINT" },
      { "emote", "lifts an aristocratic brow at %t. \"All solemn tree-watcher poise and not a step fast enough to catch the wind!\"", "CHUCKLE" },
    },
    buff = {
      { "say", "A clean High Order weave for our Kaldorei cousin, %t -- promise, no reckless Highborne shortcuts!", "CHUCKLE" },
      { "emote", "drapes gentle silver-blue light across %t with steady respect. \"May ley and grove alike keep you swift, kin.\"", "BOW" },
    },
    water = {
      { "say", "Pure conjured water for you, cousin %t -- nearly as clear as Darnassus's moonwells!", "WAVE" },
      { "say", "Refresh yourself, %t! Crisp ley-water, brewed with Eldre'Thalas precision and zero dust!", "NOD" },
    },
  })

  appendBanter("skyborne", "gnome", {
    hello = {
      { "say", "Fair winds, %t! Ready to compare Zephras ley-pylons against Gnomeregan gears?", "WAVE" },
      { "emote", "bends down slightly with a bright grin toward %t. \"Well met! How many blinking gadgets are humming in those pockets today?\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Walk light, %t -- and please keep your experimental rockets pointed away from the Dalaran skyboat!", "WAVE" },
      { "say", "Fair winds and zero spontaneous explosions until next time, %t!", "BOW" },
    },
    thanks = {
      { "say", "Brilliant assist, %t! Gnomish ingenuity pairs wonderfully with High Order craft!", "THANK" },
      { "emote", "inclines the head warmly toward %t. \"Sharpest mind per inch in the entire Alliance -- thank you!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Happy to help keep Tinkertown's finest inventor in one piece!", "NOD" },
      { "say", "Anytime, %t! Just let me inspect your glider schematics later and we are even!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apologies, %t! Nearly stepped right over your compass array there!", "BOW" },
      { "say", "Rough bounce, %t! Recalibrate the springs -- your next maneuver will land cleanly.", "NOD" },
    },
    laugh = {
      { "say", "Haha! That gnomish wit spins faster than a freshly oiled sprocket, %t!", "LAUGH" },
      { "emote", "beams down at %t, hair-feathers bouncing. \"Splendid! Even Valanaar's pylon engineers would applaud that punchline!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Your math checks out -- let us put that clever plan to work!", "NOD" },
      { "say", "Agreed cleanly, %t! Arcane ley-craft and gnomish precision agree!", "SALUTE" },
    },
    no = {
      { "say", "No, %t! I admire bold science, yet that lever looks three clicks from catastrophe!", "NO" },
      { "say", "Hard pass, %t -- even Walk on Air cannot save us from that contraption!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Pure Gnomeregan brilliance -- ten out of ten!", "CHEER" },
      { "say", "Bravo, %t! Every scholar in Dalaran and Tinkertown ought to take notes!", "APPLAUD" },
    },
    taunt = {
      { "say", "Careful, %t -- one brisk draft and all those spinning cogs will scatter across the floor!", "LAUGH" },
      { "emote", "squints teasingly down toward %t. \"All blinking dials and tiny boots -- come test your contraptions against High Order arcana!\"", "POINT" },
    },
    buff = {
      { "say", "A crisp High Order weave for %t -- guaranteed zero interference with gnomish clockwork!", "CHUCKLE" },
      { "emote", "traces a neat sapphire halo over %t. \"Boosted output and steady focus -- invent away!\"", "NOD" },
    },
    water = {
      { "say", "Cold conjured water for %t -- carefully chilled so it never rusts a single gear!", "WAVE" },
      { "say", "Drink up, %t! Genius-level tinkering drains mana faster than a Valanaar pylon!", "CHUCKLE" },
    },
  })
end

-- ------------------- 4. Skyborne Missing 5 SHARED Keys (13 voices x 2 lines) --
do
  appendRaceVoices("SHARED", "laugh", "Skyborne", {
    honorable = {
      { "say", "Ha! A worthy jest -- even Valanaar's sternest watch-keepers would break poise for that!", "LAUGH" },
      { "emote", "tilts the swept-back ears with warm mirth toward %t. \"Well spoken! Honest laughter lightens every road.\"", "CHUCKLE" },
    },
    boisterous = {
      { "say", "BWAHAHA! That joke just blew every hair-feather straight backward!", "LAUGH" },
      { "emote", "slaps a knee and beams brightly at %t. \"Oh, splendid! Say that again before the Galestriders spook!\"", "LAUGH" },
    },
    mystic = {
      { "say", "Heh... the currents seldom carry humor that crisp. Unexpected, and welcome.", "CHUCKLE" },
      { "emote", "lets a quiet smile touch storm-lit eyes as gaze meets %t. \"Even ancient Eldre'Thalas would find amusement in that.\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Haha! Joy is a clear draft for the spirit -- may laughter always travel with us!", "LAUGH" },
      { "emote", "touches a braided hair-feather with gentle delight toward %t. \"A bright heart makes the air lighter for everyone.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Heh -- sharp enough to cut a pylon tether! I respect good timing.", "CHUCKLE" },
      { "emote", "curves a sly smirk across a Wayfinder mark toward %t. \"Clever indeed. Almost clever enough to rival a Shen'dorei.\"", "LAUGH" },
    },
    grim = {
      { "say", "Heh. Rare enough to hear something worth smiling at these days.", "CHUCKLE" },
      { "emote", "lets a brief, dry grin cross an otherwise guarded face toward %t. \"Fair hit. Needed that.\"", "CHUCKLE" },
    },
    jovial = {
      { "say", "Hahaha! Oh, my ribs -- Zephras Isle has not echoed with a jest like that in ages!", "LAUGH" },
      { "emote", "tips the head back, hair-feathers bouncing merrily toward %t. \"Brilliant! Keep those coming all day!\"", "LAUGH" },
    },
    explorer = {
      { "say", "Haha! Writing that line straight into my field notes -- peak Azeroth humor!", "LAUGH" },
      { "emote", "grins ear to ear at %t while tapping a travel satchel. \"Nothing beats a good laugh mid-expedition!\"", "CHUCKLE" },
    },
    refined = {
      { "say", "Heh -- delightfully dry wit, delivered with commendable restraint.", "CHUCKLE" },
      { "emote", "covers a poised smile behind two slender fingers toward %t. \"Most diverting. Eldre'Thalas's salons would have adored you.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "AHAHAHA! Oh, that joke just scrambled my altitude bearings completely!", "LAUGH" },
      { "emote", "bounces lightly on both heels, eyes sparkling at %t. \"Pure comedic brilliance -- my hair-feathers are tingling!\"", "LAUGH" },
    },
    zealous = {
      { "say", "HAHA! High spirits make sharp fighters -- let our mirth echo down the hall!", "LAUGH" },
      { "emote", "lifts a bright, triumphant grin toward %t. \"Bold humor for bold company!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Heh. Solid crack. Better than half the nonsense we hear at Valanaar's docks.", "CHUCKLE" },
      { "emote", "gives %t a dry, weathered grin. \"All right, that one earned a grin.\"", "CHUCKLE" },
    },
    humble = {
      { "say", "Haha -- thank you for lifting the mood so warmly!", "LAUGH" },
      { "emote", "smiles softly beneath gently swaying hair-feathers toward %t. \"A kind laugh is a wonderful gift on any trail.\"", "CHUCKLE" },
    },
  })

  appendRaceVoices("SHARED", "yes", "Skyborne", {
    honorable = {
      { "say", "Aye. My word stands as steady as Zephras's foundation stones.", "NOD" },
      { "emote", "presses a palm cleanly over the heart before %t. \"Agreed without hesitation -- you have my backing.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "AYE! Full speed ahead -- no second-guessing!", "CHEER" },
      { "emote", "flings a bold thumb upward with a bright grin at %t. \"Count this Shen'dorei all the way in!\"", "NOD" },
    },
    mystic = {
      { "say", "Aye. The currents lean in complete accord.", "NOD" },
      { "emote", "traces a calm assenting rune in the air toward %t. \"Every omen points the same way -- agreed.\"", nil },
    },
    spiritual = {
      { "say", "Aye, with a willing heart and clear purpose.", "NOD" },
      { "emote", "inclines the brow serenely toward %t. \"May clear currents bless our shared choice.\"", "BOW" },
    },
    cunning = {
      { "say", "Aye -- the odds favor us, and I like winning bets.", "NOD" },
      { "emote", "taps a sleek Wayfinder tattoo with an approving glint at %t. \"Smart angle. Consider it settled.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Aye. Done talking -- let us act.", "NOD" },
      { "emote", "meets %t's gaze with iron calm. \"Agreed. Stay sharp.\"", "SALUTE" },
    },
    jovial = {
      { "say", "Aye indeed! Sounds splendid from start to finish!", "NOD" },
      { "emote", "beams warmly toward %t, hair-feathers bobbing. \"Oh, absolutely -- I am right beside you!\"", "WAVE" },
    },
    explorer = {
      { "say", "Aye! Mark that route on the chart -- I am ready!", "NOD" },
      { "emote", "taps a folded map eagerly toward %t. \"Spot-on call -- let us make it happen!\"", "CHEER" },
    },
    refined = {
      { "say", "Quite so. An impeccably sound judgment.", "NOD" },
      { "emote", "offers %t a composed Eldre'Thalas inclination of the head. \"Wholly agreed -- cleanly reasoned.\"", "BOW" },
    },
    eccentric = {
      { "say", "AYE! Every compass needle and hair-feather agrees at once!", "NOD" },
      { "emote", "snaps both fingers excitedly toward %t. \"Yes, yes, ten times yes -- brilliant plan!\"", "CHEER" },
    },
    zealous = {
      { "say", "AYE! With fierce resolve and zero doubt!", "SALUTE" },
      { "emote", "lifts a firm fist of conviction toward %t. \"United in purpose -- let us strike true!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Aye. Clean plan, no wasted motion.", "NOD" },
      { "emote", "gives %t a curt veteran's tap to the temple. \"Copy that. Right behind you.\"", "SALUTE" },
    },
    humble = {
      { "say", "Aye -- gladly trusting your thoughtful lead.", "NOD" },
      { "emote", "folds both hands with a gentle smile toward %t. \"Of course -- happy to help however I can.\"", "BOW" },
    },
  })

  appendRaceVoices("SHARED", "no", "Skyborne", {
    honorable = {
      { "say", "No. Shen'dorei honor asks for a steadier course than that.", "NO" },
      { "emote", "raises a measured, cautionary palm toward %t. \"I must decline -- let us choose a wiser path.\"", "NO" },
    },
    boisterous = {
      { "say", "Ha -- no chance! Even a reckless Galestrider would swerve clear of that!", "NO" },
      { "emote", "crosses both forearms with a loud grin at %t. \"Hard pass! Try another idea before we crash-land!\"", "NO" },
    },
    mystic = {
      { "say", "No. The currents recoil from that choice.", "NO" },
      { "emote", "draws a quiet barring glyph in the air before %t. \"That path leads into stagnant shadow -- step back.\"", nil },
    },
    spiritual = {
      { "say", "No -- peace asks that we turn aside from such haste.", "NO" },
      { "emote", "presses a calm hand over the heart before %t. \"Forgive me, yet my spirit cannot consent to that.\"", "BOW" },
    },
    cunning = {
      { "say", "No. Bad math, worse margins, and zero exit route.", "NO" },
      { "emote", "leans back with a dry smirk at %t. \"Nice try -- I did not survive Skywall by taking crooked deals.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "No. Reckless moves fill graves fast.", "NO" },
      { "emote", "holds %t's gaze with cold finality. \"Pass. Find a cleaner line.\"", "NO" },
    },
    jovial = {
      { "say", "Nope! Even my sense of adventure draws a bright line right there!", "NO" },
      { "emote", "lifts both hands playfully toward %t. \"Let us skip that trouble and pick something with fewer bruises!\"", "WAVE" },
    },
    explorer = {
      { "say", "No thanks -- that looks like a dead-end ledge with no Walk on Air!", "NO" },
      { "emote", "taps a warning X on a rough chart toward %t. \"Nope -- better trails exist than that trap!\"", "NO" },
    },
    refined = {
      { "say", "I must decline. Wholly beneath Shen'dorei standards.", "NO" },
      { "emote", "raises one poised brow calmly at %t. \"Regrettably, no -- far too untidy a proposition.\"", "NO" },
    },
    eccentric = {
      { "say", "NOPE! Every hair-feather on my head just stood straight up in protest!", "NO" },
      { "emote", "steps back a pace, waving both wrists at %t. \"Abort! Abort! That idea violates three laws of sensible gliding!\"", "NO" },
    },
    zealous = {
      { "say", "NO! We do not trade victory for sloppy folly!", "NO" },
      { "emote", "sets a firm jaw and faces %t squarely. \"Refused! Demand sharper discipline than that!\"", "NO" },
    },
    grizzled = {
      { "say", "No. Seen that stunt go sideways twice before.", "NO" },
      { "emote", "folds both arms with a flat veteran stare at %t. \"Hard pass. Next option.\"", "NO" },
    },
    humble = {
      { "say", "Forgive me, yet I think we stay much safer passing on that.", "NO" },
      { "emote", "offers a gentle, apologetic gesture toward %t. \"Pardon my caution -- perhaps another approach would serve us better.\"", "BOW" },
    },
  })

  appendRaceVoices("SHARED", "setting", "Skyborne", {
    honorable = {
      { "emote", "tests the stillness of the surrounding air with open fingers. \"Far from Zephras Isle's spires, yet every chamber carries its own weight and duty.\"", "NOD" },
      { "say", "Notice how heavy the air feels down here compared to Valanaar, %t -- stay alert to every sound.", "POINT" },
    },
    boisterous = {
      { "emote", "turns a full circle, swept-back ears perked and grin bright. \"Lowland stone, strange echoes, and zero shortage of action -- what a stage!\"", "WAVE" },
      { "say", "Take a look around this place, %t! Nothing like Thendal Village, and twice as wild!", "CHEER" },
    },
    mystic = {
      { "emote", "brushes fingertips along a Zephyr tattoo while sensing the chamber's draft. \"Every wall bends the currents; listen closely and the room confesses its secrets.\"", nil },
      { "say", "Do you sense the subtle pull beneath our boots, %t? Azeroth's currents run deeper down here than on Zephras.", "NOD" },
    },
    spiritual = {
      { "emote", "pauses with calm poise, letting hair-feathers settle in the quiet draft. \"Even far below Skywall, gentle air still moves through every hall.\"", "BOW" },
      { "say", "Take a quiet moment to feel this place, %t -- every corner of Azeroth holds a story.", "NOD" },
    },
    cunning = {
      { "emote", "scans every corner, arch, and high ledge with calculating eyes. \"Good sightlines, two blind angles, and an easy Walk on Air drop if things turn sour.\"", "POINT" },
      { "say", "Always read the room before the fight starts, %t -- notice who holds the high ledges.", "CHUCKLE" },
    },
    grim = {
      { "emote", "checks the ceiling height and exits with a practiced, silent sweep. \"Cramped compared to Zephras Isle. Watch the corners.\"", "NOD" },
      { "say", "Heavy air and tight walls, %t. Keep your back clear.", "POINT" },
    },
    jovial = {
      { "emote", "tilts the head curiously, hair-feathers swaying as eyes take in every detail. \"Everything down below Skywall has such sturdy stonework -- almost makes me miss wobbling floating towers!\"", "CHUCKLE" },
      { "say", "Quite the backdrop we landed in today, %t! Feels like a scene straight out of an old chronicle!", "WAVE" },
    },
    explorer = {
      { "emote", "sketches two quick landmarks into a pocket notebook, eyes gleaming. \"Remarkable acoustics, distinct stonework, and fresh drafts -- cataloging every inch of this place!\"", "POINT" },
      { "say", "Look at the details around us, %t -- ten thousand years on Zephras never showed me architecture quite like this!", "WAVE" },
    },
    refined = {
      { "emote", "surveys the surroundings with poised Eldre'Thalas discernment. \"Not quite Valanaar's graceful terraces, yet the setting possesses an intriguing character of its own.\"", "NOD" },
      { "say", "Observe the craft around us, %t -- one learns much about a land from its stone and air.", "BOW" },
    },
    eccentric = {
      { "emote", "sniffs the ambient draft and taps a finger against one ear. \"Fascinating! Barometric pressure down here is positively syrupy compared to Skywall!\"", "CHUCKLE" },
      { "say", "Feel that subtle draft shifting left to right, %t? Classic lowland eddy -- utterly captivating!", "WAVE" },
    },
    zealous = {
      { "emote", "stands tall, scanning every shadow with storm-bright intensity. \"Whatever hall or ridge we stand upon, Shen'dorei discipline commands the ground!\"", "SALUTE" },
      { "say", "Look around and know this arena, %t -- soon it echoes with our victory!", "POINT" },
    },
    grizzled = {
      { "emote", "measures the choke points and footing with a slow veteran's eye. \"Solid floor, tight exits, stale draft. Worked in worse.\"", "NOD" },
      { "say", "Know the terrain before you swing, %t. Lowland ground punishes sloppy boots.", nil },
    },
    humble = {
      { "emote", "gazes around with quiet wonder beneath softly swaying hair-feathers. \"Every new corner below Zephras Isle still fills me with awe.\"", "BOW" },
      { "say", "It is a privilege to witness places like this beside you, %t.", "WAVE" },
    },
  })

  appendRaceVoices("SHARED", "vibe", "Skyborne", {
    honorable = {
      { "emote", "draws upright, storm-clear eyes reflecting quiet resolve. \"A crisp stillness settles over us -- the calm before noble deeds.\"", "NOD" },
      { "say", "The mood feels steady and true right here, %t. Good company makes every watch lighter.", "BOW" },
    },
    boisterous = {
      { "emote", "inhales deeply and lets a bright grin break wide across the face. \"Can you feel that electric charge in the air?! Something big is brewing!\"", "CHEER" },
      { "say", "Splendid energy right now, %t! My hair-feathers are practically buzzing!", "WAVE" },
    },
    mystic = {
      { "emote", "tilts the head as if hearing a distant Valanaar chime. \"The air hums with an unspoken cadence -- neither storm nor hush, only anticipation.\"", nil },
      { "say", "Do you feel how the atmosphere tightens around us, %t? Currents shift before events unfold.", "NOD" },
    },
    spiritual = {
      { "emote", "rests both palms gently together, eyes serene. \"A tranquil grace lingers in this moment -- hold it close while it lasts.\"", "BOW" },
      { "say", "There is a peaceful cadence in the air with you here, %t. Let us carry that calm onward.", "WAVE" },
    },
    cunning = {
      { "emote", "lets a knowing smirk play beneath storm-lit eyes. \"That faint prickle in the air? Means either fortune or mischief is five steps away.\"", "CHUCKLE" },
      { "say", "Good tension in the room today, %t -- exactly the kind where sharp folk come out ahead.", "NOD" },
    },
    grim = {
      { "emote", "stands motionless as an iron vane in dead air. \"Quiet before the squall. Never trust silence for long.\"", "NOD" },
      { "say", "Heavy mood here, %t. Keep your wits honed.", nil },
    },
    jovial = {
      { "emote", "bounces lightly on the toes, eyes shining with easy delight. \"Oh, what a lovely rhythm today -- feels like a clean tailwind without even leaving the floor!\"", "WAVE" },
      { "say", "Tell me you feel these bright spirits too, %t! Best company below Skywall!", "CHUCKLE" },
    },
    explorer = {
      { "emote", "takes in the hush with sparkling curiosity. \"That unmistakable thrill right before turning an uncharted corner -- nothing in Azeroth beats it!\"", "CHEER" },
      { "say", "Whole atmosphere feels alive with mystery right now, %t -- ready to see what waits?", "WAVE" },
    },
    refined = {
      { "emote", "composes both hands with serene Eldre'Thalas grace. \"A remarkably agreeable atmosphere -- poised, crisp, and free of needless clamor.\"", "NOD" },
      { "say", "One appreciates a refined stillness like this, %t -- rare indeed on the road.", "BOW" },
    },
    eccentric = {
      { "emote", "closes both eyes and wiggles outstretched fingers through the air. \"Ooh! Spicy static with a hint of ancient quartz -- today's mood scores a solid eleven!\"", "CHUCKLE" },
      { "say", "Wait, hold still, %t -- do you feel that fizzy arcane sparkle floating around us right now?!", "WAVE" },
    },
    zealous = {
      { "emote", "raises a proud chin as fierce conviction lights the eyes. \"Electric with purpose! This is the stillness right before triumph!\"", "SALUTE" },
      { "say", "Feel that surge of resolve, %t! Nothing standing ahead can match our fire!", "CHEER" },
    },
    grizzled = {
      { "emote", "exhales slowly, shoulders loose and alert. \"Calm stretch. Enjoy the quiet while your boots are dry.\"", "NOD" },
      { "say", "Steady mood, steady crew, %t. That is all a veteran asks.", nil },
    },
    humble = {
      { "emote", "smiles gently, letting the quiet moment settle warmly. \"So peaceful simply sharing this pause together.\"", "BOW" },
      { "say", "There is a warm, welcoming spirit here with you, %t -- thank you for that.", "WAVE" },
    },
  })
end
