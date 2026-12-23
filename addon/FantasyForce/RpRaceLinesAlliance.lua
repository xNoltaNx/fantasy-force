-- FantasyForce RP lines, Alliance parity expansion (RpRaceLinesAlliance.lua): additive sibling data file loaded right
-- after RpRaceLinesSharedExt.lua. Appends into ns.RpRaceLines.RACE_LINES and ns.RpRaceLines.BANTER without touching
-- RpRaceLines.lua, RpRaceLinesSkyborne.lua, or RpRaceLinesSharedExt.lua:
--   1. WoW Forever 1.60.1 new Alliance race-class combos (13 voices x 3 lines per key = 936 lines):
--        - Dwarf Shaman (SHAMAN: totems, earthtotem, firetotem, watertotem, airtotem, ancestral, ghostwolf, waterwalk)
--        - Gnome Priest (PRIEST: fortitude, shield, resurrect, prayers, spirit, shadowprot, fearward)
--        - Human Hunter (HUNTER: aspects, hawk, monkey, cheetah, pack, wild, huntersmark, feign, revive)
--   2. 9 Alliance SHARED keys (group, fight, wish, allgood, joke, death, welcome, recruit, lore) across Human, Dwarf,
--      NightElf, and Gnome x 13 voices x 2 distinct voice-authentic lines = 936 lines
--   3. Alliance cross-race banter (RL.BANTER.{human,dwarf,nightelf,gnome} -> {human,dwarf,nightelf,gnome} x 12 kinds
--      x 2 lines = 384 lines; existing skyborne buckets left untouched)
-- WoW Forever 1.60.1+ Classic+ lore only. Pure 7-bit ASCII, gender-neutral, weapon-agnostic, shapeshift-safe,
-- indoor-safe, zero ANIM_ECHO, zero global duplicates, Lua 5.1 safe.

local _, ns = ...
local RL = type(ns) == "table" and ns.RpRaceLines
if not RL then return end

RL.RACE_LINES = RL.RACE_LINES or {}
RL.RACE_LINES.SHARED = RL.RACE_LINES.SHARED or {}
RL.BANTER = RL.BANTER or {}

local function appendRaceVoices(scope, key, raceKey, byVoice)
  local sc = RL.RACE_LINES[scope]
  if not sc then sc = {}; RL.RACE_LINES[scope] = sc end
  local byRace = sc[key]
  if not byRace then byRace = {}; sc[key] = byRace end
  local dstRace = byRace[raceKey]
  if not dstRace then dstRace = {}; byRace[raceKey] = dstRace end
  for voice, list in pairs(byVoice) do
    local old = dstRace[voice]
    local dst = {}
    if type(old) == "table" then
      for i = 1, #old do dst[i] = old[i] end
    end
    for i = 1, #list do
      dst[#dst + 1] = list[i]
    end
    dstRace[voice] = dst
  end
end

local function appendSharedRace(raceKey, byKey)
  for key, byVoice in pairs(byKey) do
    appendRaceVoices("SHARED", key, raceKey, byVoice)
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

-- ======================================= 1A. Dwarf Shaman (WoW Forever 1.60.1) ==
do
  appendRaceVoices("SHAMAN", "totems", "Dwarf", {
    honorable = {
      { "emote", "drives a rune-carved granite totem firm into the floor with quiet Bronzebeard resolve. \"By Khaz Modan's bedrock and Wildhammer stormcraft, stand beside us!\"", nil },
      { "say", "An elemental pillar set in honor answers the clans of Ironforge and Aerie Peak alike.", nil },
      { "emote", "presses a broad thumb to a carved Titan seal on the totem shaft. \"Hold true, spirits -- the Alliance stands behind this marker.\"", nil },
    },
    boisterous = {
      { "emote", "slams a stout iron-banded totem down hard enough to rattle nearby mugs. \"BOOM! Wildhammer thunder meets Ironforge stone right here!\"", nil },
      { "say", "Hah! Try toppling a dwarven totem -- carved straight from Dun Morogh granite!", nil },
      { "emote", "grins through a braided beard as runic sparks dance up the carved timber. \"Totem's down! Let the elements sing loud!\"", nil },
    },
    mystic = {
      { "emote", "sets a pale runestone totem down and listens to the low hum beneath the floor. \"Old stone remembers the Titans, and the elements answer the call.\"", nil },
      { "say", "Between Aerie Peak's lightning and Ironforge's deep veins, the spirits keep a quiet counsel.", nil },
      { "emote", "traces a spiral along the carved totem crown until faint motes awaken. \"Bound in patience, anchored in Khaz Modan's memory.\"", nil },
    },
    spiritual = {
      { "emote", "inclines a braided brow over the planted totem with deep reverence. \"Blessings of stone, flame, spring, and storm upon every ally here.\"", nil },
      { "say", "The Wildhammer elders taught us to ask the elements with gratitude, never pride.", nil },
      { "emote", "rests both calloused palms softly atop the runed shaft. \"May the mountain spirits shelter this company.\"", nil },
    },
    cunning = {
      { "emote", "plants a compact, heavy-bottomed totem right where the footing matters most. \"Smart placement beats raw muscle nine pulls out of ten.\"", nil },
      { "say", "Dwarven totems do not tip over when trouble gets rowdy -- solid Khaz Modan ballast.", nil },
      { "emote", "taps the iron cap of the totem with a wry smirk. \"Free elemental leverage for the whole party. You can thank Ironforge later.\"", nil },
    },
    grim = {
      { "emote", "wedges a scarred dark-stone totem solidly into place without a wasted motion. \"Marker down. Hold near it or pay the toll.\"", nil },
      { "say", "The mountain spirits ask no songs -- only grit and steady ground.", nil },
      { "emote", "checks the runic notches on the totem shaft with flinty eyes. \"Aerie Peak weathered worse than this. So shall we.\"", nil },
    },
    jovial = {
      { "emote", "sets a cheerfully painted gryphon-crested totem down with a hearty wink. \"There we go! Cozy bit of Khaz Modan magic for everybody!\"", nil },
      { "say", "Nothing brightens a delve like a stout dwarven totem humming at your side!", nil },
      { "emote", "pats the carved cap of the totem like a favorite ale keg. \"Stay within reach of this beauty and we will cruise right through!\"", nil },
    },
    explorer = {
      { "emote", "anchors a travel-notched survey totem cleanly into the ground. \"Wildhammer field craft works anywhere from Loch Modan to Tanaris!\"", nil },
      { "say", "Every region tunes a dwarven totem slightly differently -- listen to that resonance!", nil },
      { "emote", "adjusts a small brass plumb line beside the carved pillar. \"Level, steady, and tuned to the local ley-stone!\"", nil },
    },
    refined = {
      { "emote", "positions an immaculately chiseled marble-and-bronze totem with measured poise. \"Khaz Modan craftsmanship elevates even the wildest elemental craft.\"", nil },
      { "say", "Observe the clean runework -- Aerie Peak's finest traditions, properly balanced.", nil },
      { "emote", "brushes a speck of stone dust off the totem crown with quiet satisfaction. \"Orderly spirits serve far better than unruly ones.\"", nil },
    },
    eccentric = {
      { "emote", "spins a carved totem twice before thunking it down at a jaunty angle. \"Aha! Three degrees off north makes the runes hum in B-flat!\"", nil },
      { "say", "I carved my own gryphon-beak flutes into this totem -- listen to the spirits harmonize!", nil },
      { "emote", "squints excitedly at tiny sparks hopping between the dwarven carvings. \"Oh, splendid! The mountain sprites are feeling chatty today!\"", nil },
    },
    zealous = {
      { "emote", "drives a rune-etched pillar down with fierce conviction as thunder crackles softly. \"By the Titans and the clans, the elements answer the Alliance!\"", nil },
      { "say", "Ironforge stone and Wildhammer storm stand unbroken! Rally on this totem!", nil },
      { "emote", "lifts a blazing gaze as the carved sigils flare bright. \"No shadow endures where Khaz Modan's spirits hold the line!\"", nil },
    },
    grizzled = {
      { "emote", "thumps a weathered, nicked totem squarely onto the floor. \"Same cedar and granite I carried through the Hinterlands. Never failed once.\"", nil },
      { "say", "Totem is planted. Stay in range and do not wander out of the ward.", nil },
      { "emote", "grunts once as the worn runes glow steady amber. \"Good oak, deep stone, zero fuss. Let us work.\"", nil },
    },
    humble = {
      { "emote", "sets a simple, lovingly carved Dun Morogh totem gently down. \"Only a modest bit of mountain craft, glad to share its steadiness.\"", nil },
      { "say", "The spirits of Khaz Modan are generous when asked politely -- please use this shelter.", nil },
      { "emote", "smooths a worn leather wrap around the totem base with a kind smile. \"May this small marker make everyone's burden lighter.\"", nil },
    },
  })

  appendRaceVoices("SHAMAN", "earthtotem", "Dwarf", {
    honorable = {
      { "emote", "anchors a grey Dun Morogh granite totem firmly into the floor. \"Bedrock of Khaz Modan, steady our stance and hold our line!\"", nil },
      { "say", "We were shaped from living stone once -- the earth remembers its kin.", nil },
      { "emote", "presses a steady palm against the stone pillar as a low tremor settles. \"Stand firm beside the mountain's strength.\"", nil },
    },
    boisterous = {
      { "emote", "slams a chunky iron-cored earth totem down with a hearty boom. \"HA! Try budging Khaz Modan bedrock now, you lot!\"", nil },
      { "say", "Solid as Ironforge's foundations and twice as stubborn -- earth totem is up!", nil },
      { "emote", "laughs into a thick beard as pebbles hop around the carved stone base. \"Feel that rumble? Mountain power at full throttle!\"", nil },
    },
    mystic = {
      { "emote", "places a rune-etched slate pillar softly down until a deep amber pulse answers. \"The sleeping granite beneath our feet hears the old Titan tongue.\"", nil },
      { "say", "Listen beneath the noise -- the deep veins of Khaz Modan keep watch.", nil },
      { "emote", "rests fingertips along the cool stone grain, eyes half closed. \"Old earth endures every storm that passes above it.\"", nil },
    },
    spiritual = {
      { "emote", "inclines the head warmly as warm earthen radiance rings the carved totem. \"Great stone of our forebears, grant peace and steadiness to these allies.\"", nil },
      { "say", "From Anvilmar's crags to the deepest delve, the earth holds us in kind keeping.", nil },
      { "emote", "touches the floor lightly beside the granite shaft. \"Thank you, old bedrock, for lending your patient strength.\"", nil },
    },
    cunning = {
      { "emote", "sets a squat, heavy basalt totem down right in the sweet spot. \"Best bargain in shamanism: free stone footing for everyone within earshot.\"", nil },
      { "say", "Earth magic does not care how fancy the foe looks -- solid footing wins.", nil },
      { "emote", "taps the stone cap twice with a dry smirk. \"Try knocking over a company backed by Dun Morogh granite.\"", nil },
    },
    grim = {
      { "emote", "plants a cracked slate totem with a heavy thud. \"Earth totem down. Dig in and do not yield an inch.\"", nil },
      { "say", "Stone breaks last. Remember that when the hit lands.", nil },
      { "emote", "watches a dull ochre ring settle around the carved granite. \"Hard rock for hard work. Keep your footing.\"", nil },
    },
    jovial = {
      { "emote", "plops a stout carved granite totem down with a bright grin. \"Nothing beats a bit of Dun Morogh stone under your heels!\"", nil },
      { "say", "Earth totem ready! Steady as King Magni's throne and twice as cozy!", nil },
      { "emote", "gives the stone pillar a friendly pat as pebbles settle neatly. \"There! Now nobody slips a single step!\"", nil },
    },
    explorer = {
      { "emote", "sets a mineral-veined survey totem down, eyes bright at the resonance. \"Rich quartz seam down below -- this earth totem practically hums!\"", nil },
      { "say", "Every continent has its own bedrock song, and dwarven runes read them all!", nil },
      { "emote", "checks the faint vibration along the carved stone side. \"Top-grade geological anchoring right here!\"", nil },
    },
    refined = {
      { "emote", "places an expertly dressed granite pillar cleanly into position. \"True Bronzebeard stonework -- unshakable poise in every line.\"", nil },
      { "say", "Let the bedrock lend dignified stability to our formation.", nil },
      { "emote", "inspects the crisp rune-incisions with calm approval. \"Fine stone deserves equally fine discipline.\"", nil },
    },
    eccentric = {
      { "emote", "taps an earth totem like a tuning fork and beams at the low rumble. \"Ooh! Pure granite harmonics -- you can feel it right in your molars!\"", nil },
      { "say", "My cousin says I talk to rocks too much, and look who gets free earth wards!", nil },
      { "emote", "brushes shiny mica flakes onto the carved totem base. \"Sparkly bedrock works twelve percent better -- probably!\"", nil },
    },
    zealous = {
      { "emote", "drives a heavy runed monolith into place as amber light flares sharp. \"Stone of Khaz Modan, rise and shatter every foe against our line!\"", nil },
      { "say", "Unbreakable as the vaulted halls of Ironforge! Hold fast on this earth totem!", nil },
      { "emote", "sets a fierce jaw while the deep stone hums strong. \"Let them crash against dwarven bedrock and break!\"", nil },
    },
    grizzled = {
      { "emote", "sets a battered granite totem down with practiced ease. \"Earth totem is up. Plant your heels and let it take the shock.\"", nil },
      { "say", "Good rock never complains and never quits. Lean on it.", nil },
      { "emote", "checks the snug fit of the stone base with a grunt. \"Solid. That will hold through the worst of it.\"", nil },
    },
    humble = {
      { "emote", "sets a smooth river-stone totem down gently. \"May the quiet patience of the hills steady every step we take.\"", nil },
      { "say", "Just a humble bit of Dun Morogh granite to keep our footing true.", nil },
      { "emote", "rests a gentle touch on the cool rock pillar. \"The earth carries us all -- I am only glad to remind it we are here.\"", nil },
    },
  })

  appendRaceVoices("SHAMAN", "firetotem", "Dwarf", {
    honorable = {
      { "emote", "sets a bronze-ringed brazier totem down as clean forge-flame blooms bright. \"Fire of the Great Forge, burn pure and guard our company!\"", nil },
      { "say", "Ironforge knows flame as craft and warmth -- and as fierce judgment on our foes.", nil },
      { "emote", "tilts the brow respectfully as steady amber embers rise from the carved shaft. \"May this flame light an honest path.\"", nil },
    },
    boisterous = {
      { "emote", "plants a squat forge-iron totem down and grins as a roaring spark leaps high. \"NOW we are cooking! Great Forge heat right on the front line!\"", nil },
      { "say", "Hah! Hotter than Ironforge's main crucible and twice as rowdy -- fire totem up!", nil },
      { "emote", "rubs both calloused palms together as bright sparks pop merrily. \"Watch your whiskers, everybody -- forge-fire coming through!\"", nil },
    },
    mystic = {
      { "emote", "places a blackened slag-stone totem down until a quiet violet-gold ember wakes inside. \"Deep fire sleeps beneath every mountain; I only wake a spark.\"", nil },
      { "say", "Flame transforms ore and destiny alike -- watch where the embers turn.", nil },
      { "emote", "gazes calmly into the small dancing tongue atop the carved rune-cup. \"The mountain's inner coal answers the old whisper.\"", nil },
    },
    spiritual = {
      { "emote", "bows the head slightly as warm golden light blooms atop the fire totem. \"Sacred spark of the forge, warm our allies and turn back the dark.\"", nil },
      { "say", "Every dwarven clan gathers round the flame in fellowship -- may this spark bless us.", nil },
      { "emote", "lifts a quiet smile toward the glowing brazier crown. \"Light and warmth freely given to all who stand beside us.\"", nil },
    },
    cunning = {
      { "emote", "tucks a compact brass fire totem neatly into striking distance. \"Let the forge-spark do the roasting while we keep our beards unsinged.\"", nil },
      { "say", "Cheaper than blasting powder and works twice as steady -- fire totem is lit.", nil },
      { "emote", "eyes the lively flame with a sly grin. \"Give our foes something hot to think about while we collect the spoils.\"", nil },
    },
    grim = {
      { "emote", "sets a soot-stained iron totem down; a stark orange flame snaps alight. \"Fire totem down. Burn them clean.\"", nil },
      { "say", "Dark Iron clans worship cruel fire. Ours answers discipline, not madness.", nil },
      { "emote", "watches the tight, fierce ember pulse without blinking. \"Heat ready. Put it to work.\"", nil },
    },
    jovial = {
      { "emote", "sets a bright copper fire totem down as cheerful sparks hop up. \"Cozy forge-glow coming right up! Even warms your toes!\"", nil },
      { "say", "Just like standing near the Great Forge in Ironforge, minus the soot!", nil },
      { "emote", "grins brightly at the crackling miniature brazier. \"Fire totem lit -- crisp, toasty, and ready for action!\"", nil },
    },
    explorer = {
      { "emote", "anchors a flint-ignited field totem cleanly into the floor. \"Handy little forge-beacon -- works in wet caves and frozen passes alike!\"", nil },
      { "say", "Carrying a spark of Ironforge's crucible across Azeroth is the best expedition trick yet!", nil },
      { "emote", "peers closely at the crisp blue core of the totem flame. \"Clean burn, zero smoke -- textbook elemental combustion!\"", nil },
    },
    refined = {
      { "emote", "places an ornate gilt-bronze brazier totem down with effortless grace. \"Measured heat, impeccable radiance -- worthy of Ironforge's finest smiths.\"", nil },
      { "say", "Civilized flame burns precisely where directed, never wildly.", nil },
      { "emote", "adjusts a neat braided lock as the refined amber light steadies. \"Cleanly lit and thoroughly composed.\"", nil },
    },
    eccentric = {
      { "emote", "clicks a flint-wheel on a dwarven fire totem and giggles as copper sparks spiral upward. \"Ooh, look at the pretty orange curls! Spicy little spirit today!\"", nil },
      { "say", "If you feed a fire totem one pinch of Kharanos salt it crackles in rhythm!", nil },
      { "emote", "bounces lightly on stout heels beside the lively glowing pillar. \"Careful, little spark -- save the big pops for the baddies!\"", nil },
    },
    zealous = {
      { "emote", "slams a blazing rune-iron totem down as a bright pillar of embers flares. \"Forge-fire of Khaz Modan, purge every shadow before the Alliance!\"", nil },
      { "say", "Let the crucible's fury scorch our enemies to cinders!", nil },
      { "emote", "stands tall beside the fierce orange glow, eyes gleaming. \"Ironforge burns bright -- forward through the flame!\"", nil },
    },
    grizzled = {
      { "emote", "thumps a dented brass brazier totem into place and sparks it cleanly. \"Fire totem is hot. Keep the fight near its reach.\"", nil },
      { "say", "Good forge-fire never flickers when the draft hits. Watch it work.", nil },
      { "emote", "nods once at the steady red coal inside the carved crown. \"Lit and holding. Do your job.\"", nil },
    },
    humble = {
      { "emote", "places a small, tidy clay-and-bronze fire totem down with care. \"A modest ember from home to keep the chill off and lend a hand.\"", nil },
      { "say", "Even a little spark of forge-light can brighten a long, hard fight.", nil },
      { "emote", "smiles gently as warm light spills softly from the carved cup. \"May this gentle flame serve us all well.\"", nil },
    },
  })

  appendRaceVoices("SHAMAN", "watertotem", "Dwarf", {
    honorable = {
      { "emote", "plants a cool slate-blue totem as crisp Loch Modan spring-light ripples outward. \"Pure mountain waters, restore our allies and wash away every ill.\"", nil },
      { "say", "Clear as the high streams above Thelsamar -- let these waters renew your strength.", nil },
      { "emote", "inclines the brow solemnly over the shimmering rune-carved pillar. \"A shaman of Khaz Modan keeps the line whole.\"", nil },
    },
    boisterous = {
      { "emote", "plunks a gleaming carved water totem down as cool blue ripples chime bright. \"HA! Fresher than Loch Modan meltwater -- soak it up, crew!\"", nil },
      { "say", "Cold mountain springs right under your feet! Better than a dip after forge-duty!", nil },
      { "emote", "beams wide through a dampened beard as bright droplets shimmer in the air. \"Water totem down! Drink in that crisp renewal!\"", nil },
    },
    mystic = {
      { "emote", "sets a pale quartz-inlaid totem down until a silver shimmer glides across the floor. \"Hidden aquifers run beneath every hall; the runes bid them rise.\"", nil },
      { "say", "Water finds every crack in stone and mends what strain has worn thin.", nil },
      { "emote", "watches faint blue motes curl serenely around the carved pillar. \"Quiet currents, deep renewal.\"", nil },
    },
    spiritual = {
      { "emote", "folds thick hands briefly above the glowing aquamarine shaft. \"Gentle mountain springs, pour comfort and clarity over every weary friend.\"", nil },
      { "say", "Pure water is the earth's quiet mercy -- may it bless all who stand near.", nil },
      { "emote", "smiles serenely as soothing azure ripples spread across the chamber floor. \"Rest easy in the spring's calm grace.\"", nil },
    },
    cunning = {
      { "emote", "plants a sleek blue-veined totem squarely behind the front line. \"Steady renewal on tap -- saves potions and keeps coin in our pockets.\"", nil },
      { "say", "Clean water beats expensive elixirs when a long delve drags on.", nil },
      { "emote", "taps the cool wet stone with a knowing wink. \"Top-tier Loch Modan spring-craft, running at zero upkeep.\"", nil },
    },
    grim = {
      { "emote", "sets a scarred river-stone totem down; pale blue light steadies at its rim. \"Water totem up. Mend what broke and keep moving.\"", nil },
      { "say", "Cold spring-water clears poison and clears heads. Stay near it.", nil },
      { "emote", "watches the quiet blue shimmer without fuss. \"Renewal running. Do not waste it.\"", nil },
    },
    jovial = {
      { "emote", "sets a cheerful blue-painted totem down as sparkling ripples dance around it. \"Ahhh, crisp as Thelsamar's lakeside! Freshens everyone right up!\"", nil },
      { "say", "Not quite Ironforge stout, yet pure mountain spring-water keeps us fighting twice as long!", nil },
      { "emote", "grins warmly as cool azure motes drift past the braided beard. \"Water totem humming -- everybody stay refreshed!\"", nil },
    },
    explorer = {
      { "emote", "anchors a carved river-oak totem down, delighted by the crisp blue pulse. \"Best field medicine in Khaz Modan -- pulls clean spring-essence anywhere!\"", nil },
      { "say", "From Wetlands marshes to arid canyons, a dwarven water totem keeps the expedition alive!", nil },
      { "emote", "measures the calm ripple radius with keen eyes. \"Clean flow and steady output -- textbook spring-craft!\"", nil },
    },
    refined = {
      { "emote", "places a polished celadon-and-silver totem cleanly into position. \"Crystalline mountain purity, channeled with admirable restraint.\"", nil },
      { "say", "Allow these restorative currents to refresh both vigor and focus.", nil },
      { "emote", "observes the neat ring of pale blue radiance with dignified ease. \"Cool, balanced, and impeccably clear.\"", nil },
    },
    eccentric = {
      { "emote", "plops a spiral-grooved water totem down and listens to a tiny musical splash. \"Hee! Sounds like a miniature brook babbling inside a teacup!\"", nil },
      { "say", "Water spirits adore tidy dwarven carvings -- give them smooth channels and they sing!", nil },
      { "emote", "wiggles eyebrows merrily at the floating azure beads. \"Tiny mountain bubbles working overtime for our health and mana!\"", nil },
    },
    zealous = {
      { "emote", "plants a radiant sapphire-runed totem down with proud authority. \"Living springs of Khaz Modan, renew our strength for the Alliance!\"", nil },
      { "say", "No poison, no fatigue, no curse slows the sons and daughters of Ironforge!", nil },
      { "emote", "lifts a resolute gaze as clean blue light sweeps outward. \"Drink deep of mountain purity and press the line!\"", nil },
    },
    grizzled = {
      { "emote", "thumps a worn blue-stone totem down with a steady grunt. \"Water totem is running. Patch up and watch your mana.\"", nil },
      { "say", "Clean spring-water kept half my patrol upright in the Wetlands. Trust it.", nil },
      { "emote", "checks the cool steady glow with weathered eyes. \"Flowing smooth. Keep fighting.\"", nil },
    },
    humble = {
      { "emote", "sets a simple pebble-inlaid totem down softly as gentle blue light spills out. \"May these quiet mountain waters bring ease to every hurt.\"", nil },
      { "say", "Only a modest spring-blessing from home -- please draw all the comfort you need.", nil },
      { "emote", "offers a warm, gentle smile beside the shimmering marker. \"Glad to help keep everyone fresh and steady.\"", nil },
    },
  })
end

do
  appendRaceVoices("SHAMAN", "airtotem", "Dwarf", {
    honorable = {
      { "emote", "plants a gryphon-winged oak totem as crisp Wildhammer static crackles along the runes. \"Thunder of Aerie Peak, lend swiftness and clarity to our allies!\"", nil },
      { "say", "The Wildhammer clans have walked alongside mountain tempests for generations -- answer our call!", nil },
      { "emote", "steadies the carved storm-shaft with calm resolve as pale sparks hum. \"Swift strikes and sure footing for the Alliance.\"", nil },
    },
    boisterous = {
      { "emote", "thumps a brass-crowned storm totem down hard enough to make everyone's beard hair stand on end. \"WHOA! Feel that Aerie Peak static!\"", nil },
      { "say", "Wildhammer lightning right in the room -- hang onto your helms, folks!", nil },
      { "emote", "grins huge as bright white-blue arcs snap playfully around the carved gryphon crest. \"Air totem is up! Faster, sharper, louder!\"", nil },
    },
    mystic = {
      { "emote", "places a pale ashwood totem down until faint silver sparks drift upward in silence. \"The high peaks speak in thunder; I borrow only a whisper.\"", nil },
      { "say", "Stormcraft is patience before the flash -- feel the pressure shift around us.", nil },
      { "emote", "traces a rune of Aerie Peak along the shaft while ozone scents the air. \"Quiet lightning waits for the rightful moment.\"", nil },
    },
    spiritual = {
      { "emote", "inclines a braided brow softly as clean silver radiance wraps the carved storm-pillar. \"Spirits of the high peaks, grant swift grace to every companion.\"", nil },
      { "say", "May the bright breath of Aerie Peak lighten every step we take together.", nil },
      { "emote", "holds quiet gratitude in steady eyes while gentle sparks shimmer overhead. \"Blessings of the mountain tempest upon our company.\"", nil },
    },
    cunning = {
      { "emote", "sets a trim copper-tipped air totem neatly at the flank. \"Extra speed and sharper timing -- Wildhammer stormcraft always pays dividends.\"", nil },
      { "say", "Why swing slow when Aerie Peak lightning speeds the whole crew up for free?", nil },
      { "emote", "smirks as a crisp blue spark dances off the carved totem cap. \"Quickest edge in Khaz Modan, zero coin spent.\"", nil },
    },
    grim = {
      { "emote", "drives a charred oak storm totem into place; cold blue static hums tight. \"Air totem down. Strike faster.\"", nil },
      { "say", "Mountain lightning gives no warning. Neither should we.", nil },
      { "emote", "watches sharp silver sparks snap across the iron bindings. \"Tempest anchored. Move.\"", nil },
    },
    jovial = {
      { "emote", "sets a lively gryphon-carved totem down as cheerful blue sparks zip around the braids. \"ZAP! Little jolt of Aerie Peak pep for everyone!\"", nil },
      { "say", "Nothing wakes up a sleepy delve like Wildhammer storm-static tingling in your whiskers!", nil },
      { "emote", "beams warmly while the humming carved oak vibrates brightly. \"Air totem active -- quick feet and bright sparks all around!\"", nil },
    },
    explorer = {
      { "emote", "anchors a feather-etched Hinterlands survey totem with eager care. \"Learned this exact rune-cut from the Wildhammer stormcallers at Aerie Peak!\"", nil },
      { "say", "Every peak in the Hinterlands sings with static -- bottling it in carved oak is pure craft!", nil },
      { "emote", "checks the crisp crackle of silver sparks with bright curiosity. \"Clean ionic charge, zero drift -- ready to roll!\"", nil },
    },
    refined = {
      { "emote", "positions a slender silver-inlaid oak totem with immaculate balance. \"Aerie Peak's tempest, refined into crisp, disciplined grace.\"", nil },
      { "say", "Let the storm lend elegance and precision to every motion.", nil },
      { "emote", "observes the poised blue halo encircling the carved shaft. \"Brisk, exact, and thoroughly civilized.\"", nil },
    },
    eccentric = {
      { "emote", "plants a copper-coiled air totem and watches beard-tips puff outward with static. \"Hoo-hoo! Look at that fizz! Pure mountain electricity!\"", nil },
      { "say", "Touch my helm right now and we could light half of Kharanos with one spark!", nil },
      { "emote", "giggles softly as tiny lightning threads dance between the dwarven carvings. \"Oh, the storm sprites are positively giddy today!\"", nil },
    },
    zealous = {
      { "emote", "drives a blazing storm-carved totem down as bright lightning snaps across its runes. \"By Wildhammer thunder and Ironforge honor, strike like the tempest!\"", nil },
      { "say", "Let Aerie Peak's storm roar through our ranks and scatter every foe!", nil },
      { "emote", "lifts a fierce gaze while crackling white light crowns the carved shaft. \"Stormcraft of the Alliance -- swift and unstoppable!\"", nil },
    },
    grizzled = {
      { "emote", "thumps a weather-beaten Hinterlands totem squarely into place. \"Air totem is up. Use the speed while it holds.\"", nil },
      { "say", "Wildhammer storm-oak -- cracked twice, bound with copper, still hums true.", nil },
      { "emote", "grunts approvingly as crisp static steadies around the party. \"Good snap to it today. Keep pressing.\"", nil },
    },
    humble = {
      { "emote", "sets a neatly carved mountain-ash totem gently down as soft silver sparks gather. \"Only a small breath of Aerie Peak to make our steps lighter.\"", nil },
      { "say", "The storm spirits are kindly when treated with respect -- please share their swiftness.", nil },
      { "emote", "offers a gentle smile beside the softly humming oak pillar. \"May this quiet spark keep everyone nimble.\"", nil },
    },
  })

  appendRaceVoices("SHAMAN", "ancestral", "Dwarf", {
    honorable = {
      { "emote", "drops to one knee beside %t as warm golden-amber ancestral light gathers. \"Forebears of Khaz Modan, lend your breath -- this ally's watch is not ended!\"", "KNEEL" },
      { "say", "Rise again, %t. The ancestors of Ironforge and Aerie Peak call you back to the line.", "BOW" },
      { "emote", "rests a steady hand near %t's shoulder while ancient dwarven runes glow warm. \"Come home from the dark, comrade -- honor still needs you.\"", "KNEEL" },
    },
    boisterous = {
      { "emote", "drops heavily to a knee beside %t, beard bristling with amber sparks. \"OI! Up you get, %t -- the ancestors say your tab at Ironforge is still open!\"", "KNEEL" },
      { "say", "Back on your boots, %t! No friend of Khaz Modan naps through a good brawl!", "BOW" },
      { "emote", "rumbles a hearty chant of Aerie Peak while golden light lifts around %t. \"Wake up, champion -- the feast is not over yet!\"", "KNEEL" },
    },
    mystic = {
      { "emote", "sinks onto one knee beside %t, murmuring old earthen names in quiet cadence. \"Between stone and spirit lies one narrow bridge; step back across it now.\"", "KNEEL" },
      { "say", "The forebears examined your thread, %t, and returned it unbroken. Open your eyes.", "BOW" },
      { "emote", "traces a luminous Titan sigil above %t as pale gold motes coalesce. \"Heed the deep echo and return to the living hall.\"", "KNEEL" },
    },
    spiritual = {
      { "emote", "lowers both knees gently beside %t, palms open in soft golden light. \"Gracious ancestors, restore this dear soul to our fellowship.\"", "KNEEL" },
      { "say", "Peace and renewal upon you, %t -- the spirits of our forebears carry you gently home.", "BOW" },
      { "emote", "inclines a reverent brow over %t as warm healing radiance settles. \"Breathe easy, ally -- mercy answers our prayer.\"", "KNEEL" },
    },
    cunning = {
      { "emote", "crouches neatly beside %t and weaves crisp amber runes over the chest. \"Come on back, %t -- too much good loot left to let the graveyard keep you.\"", "KNEEL" },
      { "say", "Back among the living, %t. The ancestors agreed you still owe me a pint in Kharanos.", "BOW" },
      { "emote", "snaps a sharp golden sigil above %t with a wry smirk. \"Short stay in the hereafter -- cheapest rescue in Khaz Modan.\"", "KNEEL" },
    },
    grim = {
      { "emote", "sets one knee on the cold stone beside %t as stark amber light flares. \"Not your day to stay down, %t. Get up.\"", "KNEEL" },
      { "say", "The mountain elders sent you back, %t. Stand and finish the work.", "BOW" },
      { "emote", "channels a low, unyielding dwarven chant over %t. \"Stone endures. So will you.\"", "KNEEL" },
    },
    jovial = {
      { "emote", "drops cheerfully onto a knee beside %t as warm golden sparks twinkle bright. \"Rise and shine, %t! The ancestors say you have plenty more adventures left!\"", "KNEEL" },
      { "say", "Welcome back from the quiet side, %t! Shake off the dust and grab a fresh breath!", "BOW" },
      { "emote", "beams warmly over %t while amber light swirls softly. \"Up you pop, ally -- Ironforge folk never leave a pal lying down!\"", "KNEEL" },
    },
    explorer = {
      { "emote", "drops to a knee beside %t, channeling ancient Wildhammer recall runes. \"Calling you back from the far shore, %t -- we still have half a map to chart!\"", "KNEEL" },
      { "say", "Back on deck, %t! The forebears say your expedition is nowhere near finished!", "BOW" },
      { "emote", "guides steady amber threads around %t with keen focus. \"Anchoring your spirit right back to solid ground!\"", "KNEEL" },
    },
    refined = {
      { "emote", "descends gracefully to one knee beside %t as luminous golden runes form cleanly. \"By the ancient dignity of Khaz Modan's forebears, return to us, %t.\"", "KNEEL" },
      { "say", "Pray rejoin the living, %t -- an untimely fall hardly suits such capable company.", "BOW" },
      { "emote", "weaves a composed halo of amber spirit-light above %t. \"Steadied, restored, and wholly recalled.\"", "KNEEL" },
    },
    eccentric = {
      { "emote", "plops onto a knee beside %t, humming a bouncy dwarven rune-tune as gold sparks swirl. \"Yoo-hoo, spirit! Right this way -- back into your boots, %t!\"", "KNEEL" },
      { "say", "Aha! Caught your spirit right before it wandered off to tour the Great Forge, %t!", "BOW" },
      { "emote", "wiggles stubby fingers over a bright golden sigil above %t. \"One pinch of mountain thunder, two ancestral chimes -- wake up, wake up!\"", "KNEEL" },
    },
    zealous = {
      { "emote", "drops firmly to one knee beside %t as blazing golden light erupts upward. \"By Khaz Modan's immortal forebears, RISE, %t -- the Alliance needs your strength!\"", "KNEEL" },
      { "say", "Death holds no claim on the faithful, %t! Stand again and strike true!", "BOW" },
      { "emote", "channels fierce ancestral fire over %t with blazing eyes. \"Return to the fight -- Ironforge never yields its own!\"", "KNEEL" },
    },
    grizzled = {
      { "emote", "drops a stiff knee beside %t and lays down a rough, steady chant. \"Come on, %t. Dust off and get back in the fight.\"", "KNEEL" },
      { "say", "Ancestors gave you a second shift, %t. Take a breath and stand steady.", "BOW" },
      { "emote", "guides tough golden runes over %t with weathered hands. \"Seen worse patches hold. Up you get.\"", "KNEEL" },
    },
    humble = {
      { "emote", "sinks gently to one knee beside %t as soft, warm gold light settles like a blanket. \"Please come back to us safely, %t -- you were sorely missed.\"", "KNEEL" },
      { "say", "Take your time rising, %t; the forebears were kind enough to guide you home.", "BOW" },
      { "emote", "holds quiet care in gentle eyes while amber light restores %t. \"So grateful to see you stirring again.\"", "KNEEL" },
    },
  })

  appendRaceVoices("SHAMAN", "ghostwolf", "Dwarf", {
    honorable = {
      { "emote", "inclines the brow as pale Dun Morogh frost-wolf light folds around stout shoulders. \"Swift spirit of the highland pack, lend me your stride!\"", nil },
      { "say", "Four spectral paws carry a shaman of Khaz Modan where heavy boots fall behind.", nil },
      { "emote", "shifts cleanly into a silver-maned highland wolf, eyes gleaming with steady purpose. \"By mountain spirit, onward at pack-pace.\"", nil },
    },
    boisterous = {
      { "emote", "bursts into a shaggy spectral timber-wolf with a booming yip. \"HA! Try catching a dwarven wolf now -- even my beard turned into a ruff!\"", nil },
      { "say", "Four paws, zero blistered heels, and faster than a runaway mine cart!", nil },
      { "emote", "shakes a glowing silver pelt merrily as ghost-light trails behind. \"Mountain wolf coming through -- clear the track!\"", nil },
    },
    mystic = {
      { "emote", "lets silver mountain spirit-light dissolve solid form into a silent pale wolf. \"The white timber-wolves of Dun Morogh knew every pass before our halls were carved.\"", nil },
      { "say", "Walk in the shape of the highland pack, and distance shrinks to a heartbeat.", nil },
      { "emote", "pads forward in ghostly lupine form, translucent fur shimmering softly. \"Between stone and spirit runs the swift wolf's trail.\"", nil },
    },
    spiritual = {
      { "emote", "offers quiet thanks as serene silver light weaves a graceful timber-wolf form. \"Thank you, noble wolf spirit, for lending your swiftness to this journey.\"", nil },
      { "say", "In harmony with the wild beasts of Dun Morogh, we cover many miles gently.", nil },
      { "emote", "bows a spectral muzzle briefly before breaking into an easy lope. \"May the highland spirits guide every swift step.\"", nil },
    },
    cunning = {
      { "emote", "slips smoothly into a low, sleek ghost-wolf form with a sly glint. \"Faster than marching and zero stable fees -- smart shaman craft.\"", nil },
      { "say", "Four spectral paws beat sore ankles every mile of the journey.", nil },
      { "emote", "trots lightly in pale wolf-shape, ears angled sharp. \"Quickest shortcut out of trouble in all of Khaz Modan.\"", nil },
    },
    grim = {
      { "emote", "folds into a gaunt grey spirit-wolf without a sound. \"Faster on four paws. Keep pace.\"", nil },
      { "say", "The Dun Morogh pack outruns winter and wolves alike. Move.", nil },
      { "emote", "sets pale lupine eyes straight ahead and breaks into a hard lope. \"Ground to cover. No lagging.\"", nil },
    },
    jovial = {
      { "emote", "pops cheerfully into a fluffy spectral highland wolf with a happy tail-wag. \"Best perk of dwarven shamanism -- instant furry sprint!\"", nil },
      { "say", "Shorter legs? Not a bother when the mountain wolf spirit lends four quick ones!", nil },
      { "emote", "trots a playful circle in glowing silver fur. \"Race you to the next bend -- no gryphons allowed!\"", nil },
    },
    explorer = {
      { "emote", "shifts neatly into a lithe spectral scout-wolf, muzzle keen. \"Dun Morogh timber-wolf stride -- built for covering long trails at speed!\"", nil },
      { "say", "No better way to scout uncharted canyons than in ghost-wolf form!", nil },
      { "emote", "tests a springy spectral stride with bright enthusiasm. \"Highland pack stamina engaged -- let us cover some leagues!\"", nil },
    },
    refined = {
      { "emote", "transitions with effortless composure into a sleek silver-white wolf. \"Swift, poised, and far more dignified than breathless jogging.\"", nil },
      { "say", "Even in lupine spirit-form, a dwarf of Ironforge maintains impeccable bearing.", nil },
      { "emote", "glides ahead in luminous spectral fur without disturbing a pebble. \"Graceful transit, highland style.\"", nil },
    },
    eccentric = {
      { "emote", "poofs into a slightly stocky glowing ghost-wolf and tries to sniff a spectral ear. \"Ooh! Everything smells seven times sharper in wolf-form!\"", nil },
      { "say", "Wait until the Tinkerers see four-pawed spectral locomotion -- zero fuel needed!", nil },
      { "emote", "bounds eagerly in shimmering silver fur, tail flicking like a metronome. \"Zooming at pure Dun Morogh wolf-velocity!\"", nil },
    },
    zealous = {
      { "emote", "transforms into a fierce, glowing storm-wolf bristling with pale sparks. \"Swift as the highland tempest -- forward for Khaz Modan and the Alliance!\"", nil },
      { "say", "No distance keeps a dwarven shaman from the vanguard!", nil },
      { "emote", "surges ahead in bright lupine spirit-light, eyes blazing. \"The pack runs swift and true!\"", nil },
    },
    grizzled = {
      { "emote", "shifts into a scarred silver-grey ghost-wolf with a low grunt. \"Saves the knees on a long march. Come on.\"", nil },
      { "say", "Four paws beat two sore boots over rough ground every time.", nil },
      { "emote", "falls into a steady veteran lope in pale lupine form. \"Keep up -- I am not slowing down.\"", nil },
    },
    humble = {
      { "emote", "gently takes on a quiet, pale highland wolf form. \"Short legs can fall behind -- glad the wolf spirit helps me keep pace with everyone.\"", nil },
      { "say", "Warm gratitude, swift wolf, for helping a sturdy dwarf keep up with taller allies.", nil },
      { "emote", "trots softly alongside the group in warm silver spirit-light. \"Easy stride now -- nobody left waiting.\"", nil },
    },
  })

  appendRaceVoices("SHAMAN", "waterwalk", "Dwarf", {
    honorable = {
      { "emote", "weaves a crisp ring of Loch Modan azure runes beneath %t's stride. \"May the mountain waters bear your weight as faithfully as stone.\"", nil },
      { "say", "Step without fear, %t -- dwarven elemental craft makes even deep waves hold firm.", nil },
      { "emote", "settles a calm blue shimmer under %t's soles. \"Dry heels and sure passage across any crossing.\"", nil },
    },
    boisterous = {
      { "emote", "slaps a bright splash of blue spirit-light under %t's heels with a booming grin. \"HA! Walk right over the waves, %t -- no soggy beards today!\"", nil },
      { "say", "Heavy armor? Heavy dwarven boots? Does not matter -- water walking holds it all!", nil },
      { "emote", "laughs into a braided beard as crisp azure ripples glow around %t. \"Stride right across like it is Ironforge flagstones!\"", nil },
    },
    mystic = {
      { "emote", "traces a quiet spiral of liquid silver beneath %t until the surface firms. \"Water yields to the hasty and carries the balanced.\"", nil },
      { "say", "Treat the deep currents with calm respect, %t, and they become a smooth road.", nil },
      { "emote", "anchors delicate blue runes under %t's feet without a ripple. \"Walk lightly where the mountain spirits hold the tide.\"", nil },
    },
    spiritual = {
      { "emote", "offers a gentle blessing as serene sapphire light steadies beneath %t. \"May the living waters carry you safely across every crossing, %t.\"", nil },
      { "say", "Water spirits are generous guides when asked in peace -- walk safe, ally.", nil },
      { "emote", "smiles warmly as clear blue radiance cradles %t's steps. \"Dry passage and calm journeys upon you.\"", nil },
    },
    cunning = {
      { "emote", "flicks a tidy blue rune beneath %t's heels with a sly smirk. \"Why swim slow when dwarven water-craft turns any lake into an express lane?\"", nil },
      { "say", "Keep your powder dry and your gear lighter, %t -- stride straight across.", nil },
      { "emote", "taps a water-ward neatly onto %t. \"No ferries, no wet socks, zero tolls.\"", nil },
    },
    grim = {
      { "emote", "binds stark blue spirit-runes beneath %t's stride. \"Surface holds now. Cross fast and do not get hit.\"", nil },
      { "say", "Swimming in armor gets folk drowned. Walk over it instead, %t.", nil },
      { "emote", "sets a cold azure shimmer under %t without ceremony. \"Water walking active. Move.\"", nil },
    },
    jovial = {
      { "emote", "twirls a bright ribbon of Loch Modan blue under %t's boots. \"There you go, %t! Now you can stroll straight across Menethil's bay dry-shod!\"", nil },
      { "say", "Try not to slip, %t -- walking on water is half magic and half dwarven balance!", nil },
      { "emote", "grins brightly as shimmering blue ripples cushion %t's stance. \"Dry boots guaranteed until a crab pinches you!\"", nil },
    },
    explorer = {
      { "emote", "channels a neat Wildhammer crossing-ward beneath %t. \"Best river-crossing trick in the Wetlands -- walk straight over the current!\"", nil },
      { "say", "No bridge on the map? No bother at all with dwarven water walking, %t!", nil },
      { "emote", "checks the bright azure tension film under %t with delighted eyes. \"Solid surface grip across any tide!\"", nil },
    },
    refined = {
      { "emote", "inscribes an immaculate halo of sapphire radiance beneath %t. \"Dignified passage over water -- one really ought not arrive dripping.\"", nil },
      { "say", "Pray glide across dry-shod, %t; dwarven poise abhors soggy travel.", nil },
      { "emote", "steadies the pale blue shimmer around %t with composed precision. \"Smooth footing across the deepest crossing.\"", nil },
    },
    eccentric = {
      { "emote", "pops sparkling blue water-bubbles under %t's heels with glee. \"Wheee! Surface tension boosted by three hundred percent -- skate right across, %t!\"", nil },
      { "say", "Watch the fish stare straight up in confusion as you trot past, %t!", nil },
      { "emote", "wiggles bushy brows excitedly at the glowing ripples around %t. \"Taught the water sprites to play stepping-stones!\"", nil },
    },
    zealous = {
      { "emote", "anchors blazing sapphire runes beneath %t with ringing certainty. \"Even the seas yield to Khaz Modan's spirit-craft -- march across, %t!\"", nil },
      { "say", "No river or channel halts an Alliance advance! Stride over the tide!", nil },
      { "emote", "lifts a proud gaze as bright blue light firms beneath %t. \"Cross unbroken and strike true!\"", nil },
    },
    grizzled = {
      { "emote", "slaps a sturdy water-ward onto %t's stride with a grunt. \"Keeps your boots dry across the Wetlands. Just watch for stray hits.\"", nil },
      { "say", "Water walking is up, %t. Walk over the drink and save your breath.", nil },
      { "emote", "checks the crisp blue shimmer beneath %t. \"Good hold. Cross clean.\"", nil },
    },
    humble = {
      { "emote", "gently places a soft blue water-blessing beneath %t's steps. \"Hope this saves you a cold swim, %t -- walk easy across.\"", nil },
      { "say", "Just a quiet little mountain-spring charm so nobody gets drenched.", nil },
      { "emote", "smiles kindly as serene azure light steadies under %t. \"Dry feet make every mile gentler.\"", nil },
    },
  })
end

-- ======================================= 1B. Gnome Priest (WoW Forever 1.60.1) ==
do
  appendRaceVoices("PRIEST", "fortitude", "Gnome", {
    honorable = {
      { "emote", "adjusts brass spectacles and channels a crisp, golden Gnomeregan field-ward over %t. \"Stand stout, comrade -- calibrated Light fortifies every joint and sinew!\"", nil },
      { "say", "Gnomeregan's medics learned endurance the hard way; I share that steadfast Light with you gladly, %t.", nil },
      { "emote", "traces a precise sunburst sigil above %t with serene dignity. \"May this disciplined vigor hold firm through every trial.\"", nil },
    },
    boisterous = {
      { "emote", "bounces up on tiptoe and blasts a dazzling golden surge of fortitude into %t. \"BOOM! Full Gnomeregan vitality upgrade -- now go shrug off a boulder!\"", nil },
      { "say", "Small frame, massive stamina blessing -- Tinkertown field medicine hits like a steam tank!", nil },
      { "emote", "grins huge beneath gleaming goggles as warm Light wraps %t from crown to heel. \"Supercharged endurance! Try knocking %t over now!\"", nil },
    },
    mystic = {
      { "emote", "aligns three faint geometric motes of gold until they lock seamlessly around %t. \"Light obeys harmonic ratios; tuned cleanly, it reinforces the living frame.\"", nil },
      { "say", "Every heartbeat carries a quiet cadence, %t -- this blessing steadies its measure.", nil },
      { "emote", "murmurs an exact Tinkertown litany while pale golden symmetry settles over %t. \"Balanced Light, unshaken vigor.\"", nil },
    },
    spiritual = {
      { "emote", "folds tiny palms briefly in warm devotion as soft golden radiance embraces %t. \"May the Light cherish your strength and keep you whole, dear ally.\"", nil },
      { "say", "Even after Gnomeregan's sorrow, the Light never abandoned us -- let its grace uphold you, %t.", nil },
      { "emote", "offers a gentle, radiant smile while steady amber warmth settles over %t. \"Blessed endurance for every step ahead.\"", nil },
    },
    cunning = {
      { "emote", "snaps a tidy golden fortitude matrix onto %t with practiced clinical precision. \"Preventative triage beats emergency bandaging every single hour of the day.\"", nil },
      { "say", "Extra stamina upfront means fewer repair bills later -- pure Gnomeregan efficiency, %t.", nil },
      { "emote", "checks a pocket triage tally with a wry smirk as gold light hugs %t. \"Structural durability raised forty percent. Try not to test the ceiling.\"", nil },
    },
    grim = {
      { "emote", "presses a stark, unwavering beam of white-gold Light squarely onto %t. \"Fortitude locked. Take the hit and stay upright.\"", nil },
      { "say", "We lost half our city to poison and claws. We do not lose allies through carelessness, %t.", nil },
      { "emote", "fixes flinty eyes behind scratched lenses while golden runes knit over %t. \"Reinforced. Hold the line.\"", nil },
    },
    jovial = {
      { "emote", "twirls a bright golden halo straight onto %t with a cheery Tinkertown grin. \"Fresh dose of Gnomeregan stamina coming right up! Feel that pep!\"", nil },
      { "say", "Size has zero bearing on fortitude, %t -- watch this pint-sized blessing carry a giant load!", nil },
      { "emote", "claps softly as sparkling amber light wraps %t like a warm cloak. \"Topped off, tuned up, and ready for anything!\"", nil },
    },
    explorer = {
      { "emote", "channels a field-tested expedition ward of bright gold around %t. \"Standard Gnomeregan survey triage -- keeps every scout tough from Dun Morogh to Silithus!\"", nil },
      { "say", "Calibrated Light-stamina beats heavy rations when the trail turns brutal, %t!", nil },
      { "emote", "peers closely at the crisp amber lattice hugging %t with keen satisfaction. \"Clean resonance, peak field resilience!\"", nil },
    },
    refined = {
      { "emote", "composes an immaculate filigree of golden Light around %t with poised precision. \"Gnomeregan's finest restorative discipline -- crisp, symmetrical, and enduring.\"", nil },
      { "say", "Pray accept this refined bolster of vitality, %t; one performs far better when properly fortified.", nil },
      { "emote", "inclines a neatly combed brow as luminous amber lines settle evenly over %t. \"Balanced, resilient, and utterly composed.\"", nil },
    },
    eccentric = {
      { "emote", "dials an imaginary knob in midair as a bubbly golden shimmer pops around %t. \"Ooh, dialed straight to eleven! Peak cellular reinforcement, %t!\"", nil },
      { "say", "I measured the Light's exact refractive stamina index in Tinkertown last Tuesday -- enjoy the upgrade!", nil },
      { "emote", "giggles brightly while golden sparkles fizz along %t's shoulders. \"Fortified to exact Gnomeregan specifications -- zero wobble!\"", nil },
    },
    zealous = {
      { "emote", "raises gleaming golden radiance high and anchors it fiercely onto %t. \"By the Light and Gnomeregan's undying grit, stand unbreakable, %t!\"", nil },
      { "say", "Troggs, dark cultists, or giants -- none shall topple an Alliance ally fortified in pure Light!", nil },
      { "emote", "fixes blazing eyes behind bright brass frames as gold fire crowns %t. \"Vigor unbroken! Forward for Ironforge and Gnomeregan!\"", nil },
    },
    grizzled = {
      { "emote", "slaps a dense, workmanlike gold fortitude ward squarely onto %t. \"Stamina's up, %t. Keeps you standing when the big swings land.\"", nil },
      { "say", "Learned field triage evacuating Gnomeregan's lower levels. Trust the Light -- it holds.", nil },
      { "emote", "grunts approvingly as crisp amber light settles solid over %t. \"Reinforced. Now keep your head down.\"", nil },
    },
    humble = {
      { "emote", "sends a warm, gentle ribbon of golden Light drifting quietly around %t. \"I may be small, yet the Light is generous -- may this keep you sturdy, %t.\"", nil },
      { "say", "Just a little Tinkertown field-blessing to help cushion the bumps ahead, %t.", nil },
      { "emote", "smiles kindly beneath oversized brass goggles as soft amber warmth hugs %t. \"Stay safe and strong out there.\"", nil },
    },
  })

  appendRaceVoices("PRIEST", "shield", "Gnome", {
    honorable = {
      { "emote", "snaps a crisp geometric dome of golden Light seamlessly around %t. \"Triage barrier engaged -- let the incoming blow break harmlessly upon the Light!\"", nil },
      { "say", "Calibrated discipline holds the line between an ally and ruin, %t. Stand firm inside the ward!", nil },
      { "emote", "steadies a luminous hexagonal barrier over %t with quiet resolve. \"A Gnomeregan medic guards every teammate without hesitation.\"", nil },
    },
    boisterous = {
      { "emote", "claps tiny palms together and pops a bright golden Light-bubble straight over %t. \"DING! Instant Tinkertown force-dome -- bounce right off that, baddies!\"", nil },
      { "say", "Behold the finest impact-absorbing Light-ward ever tuned in Ironforge!", nil },
      { "emote", "grins wide as gleaming golden facets lock crisp around %t. \"Impact barrier up! Go make some noise, %t!\"", nil },
    },
    mystic = {
      { "emote", "folds thin planes of white-gold Light into a silent, shimmering prism around %t. \"True geometry turns fury aside without spending a drop of haste.\"", nil },
      { "say", "Light remembers symmetry, %t; inside this quiet shell, chaos loses its edge.", nil },
      { "emote", "traces a tiny six-sided seal until pale radiance seals gently over %t. \"Held in stillness between strike and breath.\"", nil },
    },
    spiritual = {
      { "emote", "lifts a tender prayer as serene golden radiance wraps %t in a protective shell. \"Gentle Light, shelter %t from every cruel strike.\"", nil },
      { "say", "Peace and protection surround you now, %t -- you are never left unguarded.", nil },
      { "emote", "watches soft amber facets glow calmly around %t with warm devotion. \"Wrapped safely in the Light's kind embrace.\"", nil },
    },
    cunning = {
      { "emote", "flicks a high-efficiency golden barrier cleanly onto %t right before impact. \"Cheaper to block damage than stitch it up afterward -- basic triage math.\"", nil },
      { "say", "Impact cushion deployed, %t. Try to spend it on something worth blocking.", nil },
      { "emote", "taps brass goggles with a sharp smirk as a sleek Light-dome hugs %t. \"Zero leaks, optimal absorption -- Gnomeregan quality.\"", nil },
    },
    grim = {
      { "emote", "snaps a stark, rigid golden barrier tight around %t without blinking. \"Ward up. Survive the hit.\"", nil },
      { "say", "Light-barrier holds for seconds, %t -- make every second count.", nil },
      { "emote", "locks tense golden facets over %t with surgical focus. \"Covered. Keep moving.\"", nil },
    },
    jovial = {
      { "emote", "pops a cheery sparkling bubble of golden Light right over %t. \"Ta-da! Personal Tinkertown safety sphere -- shiny, bouncy, and bruise-proof!\"", nil },
      { "say", "One custom-fitted Light-dome for %t -- zero dents guaranteed!", nil },
      { "emote", "beams up at %t inside the glowing amber barrier. \"All cozy inside the golden bubble? Splendid!\"", nil },
    },
    explorer = {
      { "emote", "projects a crisp field-triage barrier of golden Light around %t. \"Emergency Gnomeregan impact shell -- works in deep caves and tight halls alike!\"", nil },
      { "say", "Tested this ward design from Kharanos to Uldaman -- rock-solid deflection, %t!", nil },
      { "emote", "eyes the bright hexagonal glow encircling %t with eager approval. \"Clean seal, full coverage!\"", nil },
    },
    refined = {
      { "emote", "inscribes an exquisite, crystalline lattice of golden Light around %t. \"A most civilized precaution -- bruises are dreadfully untidy, %t.\"", nil },
      { "say", "Allow this calibrated aegis of Light to preserve your composure.", nil },
      { "emote", "observes the flawless golden sheen wrapping %t with cool poise. \"Precision geometry, immaculate protection.\"", nil },
    },
    eccentric = {
      { "emote", "twists both wrists like winding a watch and pings a shimmering Light-dome onto %t. \"BLOOP! Harmonic deflection dome calibrated to two decimal places!\"", nil },
      { "say", "Do you hear that tiny hum inside the Light-bubble, %t? That means the facets are happy!", nil },
      { "emote", "bounces eagerly as pale golden hexagons sparkle around %t. \"Certified trogg-proof, dragon-resistant, and delightfully shiny!\"", nil },
    },
    zealous = {
      { "emote", "ignites a blazing dome of golden Light squarely around %t. \"The Light stands as an unyielding bastion over %t -- let every blow shatter!\"", nil },
      { "say", "Wrapped in radiant resolve! Strike back without flinching, %t!", nil },
      { "emote", "lifts a bright, defiant gaze as fierce gold facets seal over %t. \"None shall breach the Alliance's Light!\"", nil },
    },
    grizzled = {
      { "emote", "slams a thick, practical barrier of golden Light straight onto %t. \"Ward is on you, %t. Soak the burst and stay sharp.\"", nil },
      { "say", "Gnomeregan triage rule one: cushion the hit before it opens a vein.", nil },
      { "emote", "nods curtly as sturdy gold facets click around %t. \"Held. Watch your timing.\"", nil },
    },
    humble = {
      { "emote", "weaves a soft, steady shell of warm golden Light around %t. \"Please take this little cushion of Light, %t -- I want you safe.\"", nil },
      { "say", "It only lasts a short while, yet I hope this small ward keeps the worst sting away.", nil },
      { "emote", "smiles gently as calm amber light cradles %t. \"Glad I caught that in time for you.\"", nil },
    },
  })

  appendRaceVoices("PRIEST", "resurrect", "Gnome", {
    honorable = {
      { "emote", "drops neatly to one knee beside %t as luminous golden triage-runes align cleanly. \"Pulse returning, spirit anchored -- rise again in the Light, %t!\"", "KNEEL" },
      { "say", "Gnomeregan's medics never write off an ally, %t. Welcome back to the Alliance line!", "BOW" },
      { "emote", "channels steady, disciplined golden warmth over %t with calm dignity. \"Return cleanly from the edge, comrade -- your work endures.\"", "KNEEL" },
    },
    boisterous = {
      { "emote", "drops to a knee beside %t, goggles gleaming in a burst of golden Light. \"CLEAR! Full Tinkertown Light-revival -- hop right up, %t!\"", "KNEEL" },
      { "say", "Not on this gnome's triage watch, %t! Back on your feet and back in the fight!", "BOW" },
      { "emote", "beams wide as swirling amber sparks lift briskly around %t. \"Recharged, recalibrated, and ready to roll!\"", "KNEEL" },
    },
    mystic = {
      { "emote", "sinks gently onto one knee beside %t, weaving golden threads into quiet symmetry. \"Where spirit parts from form, calibrated Light draws the seam closed once more.\"", "KNEEL" },
      { "say", "The silence releases you, %t; return gently along this bright thread.", "BOW" },
      { "emote", "holds serene focus while pale amber geometry coalesces above %t. \"Restored to breath and balance.\"", "KNEEL" },
    },
    spiritual = {
      { "emote", "lowers onto both knees beside %t with heartfelt devotion as warm Light blooms. \"Merciful Light, guide dear %t gently home to our company.\"", "KNEEL" },
      { "say", "Grace and gentle renewal upon you, %t -- the Light holds you precious.", "BOW" },
      { "emote", "inclines a tender smile over %t as healing radiance gathers soft and bright. \"Breathe easy, ally -- you are safe among friends.\"", "KNEEL" },
    },
    cunning = {
      { "emote", "crouches briskly beside %t and snaps a crisp golden revival matrix into place. \"Up you get, %t -- walking back from the graveyard wastes precious minutes!\"", "KNEEL" },
      { "say", "Full field revival complete, %t. Send the gratitude straight to Tinkertown's medical corps.", "BOW" },
      { "emote", "adjusts brass spectacles with a dry smirk as golden Light restores %t. \"Back online in record time -- zero paperwork required.\"", "KNEEL" },
    },
    grim = {
      { "emote", "sets one knee on the floor beside %t as stark white-gold Light surges. \"Not today, %t. Open your eyes and stand.\"", "KNEEL" },
      { "say", "We already buried too many in Gnomeregan. You are getting back up, %t.", "BOW" },
      { "emote", "channels crisp, relentless golden Light over %t without flinching. \"Restored. Stay sharp this round.\"", "KNEEL" },
    },
    jovial = {
      { "emote", "drops happily onto a knee beside %t as cheerful golden sparks swirl bright. \"Wakey-wakey, %t! Tinkertown's finest Light-medic has you sorted!\"", "KNEEL" },
      { "say", "All patched up and shiny as new, %t! Shake off that nap and rejoin the fun!", "BOW" },
      { "emote", "grins warmly behind round brass lenses while amber radiance lifts %t. \"Back among the living -- let us keep it that way!\"", "KNEEL" },
    },
    explorer = {
      { "emote", "drops to a knee beside %t, projecting clean Gnomeregan recall-Light. \"Field revival protocol engaged, %t -- we still have corridors left to map!\"", "KNEEL" },
      { "say", "Welcome back to the expedition, %t! Every scout deserves a second stride!", "BOW" },
      { "emote", "watches steady golden radiance restore %t with bright satisfaction. \"Vitals nominal -- back on the trail!\"", "KNEEL" },
    },
    refined = {
      { "emote", "descends gracefully to one knee beside %t as luminous golden filigree unfolds. \"Pray return to us, %t -- lying upon dusty stone hardly befits our company.\"", "KNEEL" },
      { "say", "Restored with Gnomeregan poise and clinical elegance, %t. Take a measured breath.", "BOW" },
      { "emote", "completes a flawless radiant cadence above %t with calm dignity. \"Immaculately recalled to vigor.\"", "KNEEL" },
    },
    eccentric = {
      { "emote", "plops onto a knee beside %t and hums a sparkly Tinkertown cadence as gold light swirls. \"Boop! Spirit re-seated cleanly inside the chassis -- wiggle your toes, %t!\"", "KNEEL" },
      { "say", "Aha! Caught your spirit right before it floated off toward Ironforge, %t -- smooth re-entry!", "BOW" },
      { "emote", "peers excitedly through oversized goggles as bright amber sparks dance around %t. \"Full harmonic Light-reboot complete!\"", "KNEEL" },
    },
    zealous = {
      { "emote", "drops firmly to one knee beside %t as radiant golden fire erupts bright. \"By the Light's unyielding mercy, RISE, %t -- the Alliance stands unbroken!\"", "KNEEL" },
      { "say", "The dark holds zero claim over our allies, %t! Stand radiant and fight on!", "BOW" },
      { "emote", "channels fierce white-gold splendor over %t with shining conviction. \"Called back in triumph -- Gnomeregan never abandons its own!\"", "KNEEL" },
    },
    grizzled = {
      { "emote", "drops a stiff knee beside %t and pours steady, practiced golden Light downward. \"Come on, %t. Take a breath and climb back up.\"", "KNEEL" },
      { "say", "Pulled tougher cases back in Tinkertown's triage ward. You will be fine, %t.", "BOW" },
      { "emote", "checks %t's steady return with weathered, relieved eyes. \"Back on deck. Mind your footing.\"", "KNEEL" },
    },
    humble = {
      { "emote", "sinks gently onto a knee beside %t as soft, comforting gold light gathers. \"Please come back gently, %t -- I am so glad the Light answered in time.\"", "KNEEL" },
      { "say", "Rest a moment before standing, %t; there is zero rush after a hard knock.", "BOW" },
      { "emote", "offers a warm, relieved smile while gentle golden rays surround %t. \"So happy to have you back with us.\"", "KNEEL" },
    },
  })

  appendRaceVoices("PRIEST", "prayers", "Gnome", {
    honorable = {
      { "emote", "lifts steady golden radiance in crisp symmetry across the whole company. \"May calibrated Light fortify every ally under the Alliance banner!\"", nil },
      { "say", "From Ironforge's halls to the furthest frontier, Gnomeregan's medics share the Light with all.", nil },
      { "emote", "traces an orderly golden arc that settles evenly across nearby teammates. \"Disciplined grace for every stalwart soul here.\"", nil },
    },
    boisterous = {
      { "emote", "hops brightly as a wide sunburst of Tinkertown Light washes across the whole crew. \"GROUP BLESSING! Everybody gets a golden boost -- zero folk left out!\"", nil },
      { "say", "One pint-sized priest, full-party radiant coverage -- now THAT is Gnomeregan scaling!", nil },
      { "emote", "grins wide beneath glowing goggles while bright amber motes shower the squad. \"Blessed from head to toe -- let us roll!\"", nil },
    },
    mystic = {
      { "emote", "opens both tiny palms as a quiet concentric ring of pale gold expands across the group. \"Harmonic Light links every ally in a single balanced chord.\"", nil },
      { "say", "When many minds share one calm radiance, even heavy shadows grow thin.", nil },
      { "emote", "murmurs a gentle Gnomish cadence while silver-gold ripples connect the party. \"One measure of Light, shared evenly by all.\"", nil },
    },
    spiritual = {
      { "emote", "bows the head warmly as compassionate golden radiance spreads over every ally. \"Kind Light, hold this entire fellowship safe beneath your gentle warmth.\"", nil },
      { "say", "United in hope as Tinkertown and Ironforge stood together -- may the Light bless us all.", nil },
      { "emote", "smiles serenely while golden grace settles gently over each companion. \"Peace and steadfast mercy upon the whole party.\"", nil },
    },
    cunning = {
      { "emote", "sweeps a single streamlined golden wave across the entire party at once. \"Why buff one ally at a time when batch-casting saves half the mana?\"", nil },
      { "say", "Full-squad Light distribution in one clean cast -- peak Gnomeregan throughput.", nil },
      { "emote", "taps a pocket ledger with a crisp smirk as amber light coats the crew. \"Everyone covered, zero wasted seconds.\"", nil },
    },
    grim = {
      { "emote", "releases a stark, bright pulse of white-gold Light across the formation. \"Group ward is up. Keep tight and stay alive.\"", nil },
      { "say", "Gnomeregan fell when the ranks fractured. Stand together inside the Light.", nil },
      { "emote", "sweeps flinty eyes over every fortified teammate. \"All covered. Move.\"", nil },
    },
    jovial = {
      { "emote", "scatters twinkling golden prayer-sparks across the whole squad with a bright chuckle. \"Light-blessings for you, and you, and you -- everybody gets the deluxe package!\"", nil },
      { "say", "Nothing lifts morale faster than a warm Tinkertown group blessing!", nil },
      { "emote", "beams warmly as cheerful golden light rings every companion. \"All shiny, all steady, all set!\"", nil },
    },
    explorer = {
      { "emote", "channels a crisp wide-beam expedition blessing across the entire party. \"Standard Gnomeregan survey prayer -- keeps every teammate sharp on long delves!\"", nil },
      { "say", "Broad-spectrum Light coverage makes uncharted halls far friendlier!", nil },
      { "emote", "checks the even amber shimmer across the squad with eager delight. \"Uniform field coverage across every member!\"", nil },
    },
    refined = {
      { "emote", "conducts an effortless golden sweep that graces each ally in smooth succession. \"Collective blessing, delivered with Tinkertown precision and serene poise.\"", nil },
      { "say", "May every member of our company walk beneath clean, balanced radiance.", nil },
      { "emote", "observes the tidy golden gleam resting on the party with refined satisfaction. \"Orderly, luminous, and complete.\"", nil },
    },
    eccentric = {
      { "emote", "spins a little circle while radiant golden chimes ripple over every teammate. \"Ping, ping, ping! Sympathetic Light-resonance synchronized across the entire team!\"", nil },
      { "say", "Broadcast-mode prayers are ninety percent shinier than single-target ones -- scientifically speaking!", nil },
      { "emote", "giggles as bright amber sparkles pop gently above each companion. \"Everyone calibrated to matching luminous frequency!\"", nil },
    },
    zealous = {
      { "emote", "lifts a blazing sunburst high as fierce golden radiance crowns the whole company. \"Shine together in the Light -- for Gnomeregan, Ironforge, and the Alliance!\"", nil },
      { "say", "One radiant banner, one unbroken line! Let the Light arm every soul here!", nil },
      { "emote", "stands tall on tiny heels as bold gold fire sweeps across the ranks. \"Blessed in unity -- march without hesitation!\"", nil },
    },
    grizzled = {
      { "emote", "sends a solid, workmanlike golden wave across the squad. \"Group prayers are up. Stay in range if you want the next round.\"", nil },
      { "say", "Keep the whole patrol blessed before the first pull -- saves grief later.", nil },
      { "emote", "nods once as steady gold radiance settles over the company. \"Full coverage. Ready when you are.\"", nil },
    },
    humble = {
      { "emote", "shares a gentle, warm blanket of golden Light softly over every teammate. \"Glad the Light stretches wide enough to shelter everyone at once.\"", nil },
      { "say", "May this quiet little prayer bring steadiness and comfort to every soul in our group.", nil },
      { "emote", "offers a shy, warm smile as soft amber glow wraps the company. \"Looking out for each other is what matters most.\"", nil },
    },
  })
end

do
  appendRaceVoices("PRIEST", "spirit", "Gnome", {
    honorable = {
      { "emote", "weaves a crisp blue-gold nimbus of clarity around %t's brow. \"May sharpened intellect and calm Light keep your mana steady, %t.\"", nil },
      { "say", "Clarity of mind is Gnomeregan's proudest heritage; I lend that disciplined grace to you, %t.", nil },
      { "emote", "anchors a serene cerulean rune above %t with formal care. \"Steady spirit, steady casting for the Alliance.\"", nil },
    },
    boisterous = {
      { "emote", "snaps tiny fingers and crowns %t with a bright chime of Tinkertown spirit-light. \"BRAIN BOOST! Crystal-clear focus and sizzling mana regen for %t!\"", nil },
      { "say", "Nothing fuels crisp spellcraft like a pint-sized blessing of pure Gnomeregan clarity!", nil },
      { "emote", "grins huge beneath brass goggles as silver-blue sparkles ring %t. \"Spirit tuned to peak output -- cast away!\"", nil },
    },
    mystic = {
      { "emote", "traces a silent silver-white spiral around %t until serene radiance settles. \"Still water reflects the Light cleanly; let your spirit settle into stillness.\"", nil },
      { "say", "When thought aligns with Light, %t, exhaustion loses its grasp.", nil },
      { "emote", "murmurs a gentle Gnomish ratio while pale azure light steadies %t's focus. \"Calm resonance, lasting clarity.\"", nil },
    },
    spiritual = {
      { "emote", "offers a tender prayer as cool ivory-gold light graces %t. \"Gentle Light, refresh %t's spirit and soothe every weary thought.\"", nil },
      { "say", "May peace and bright clarity walk beside you through every cast, %t.", nil },
      { "emote", "smiles warmly while tranquil silver-gold motes drift round %t. \"Restored in spirit and serene of heart.\"", nil },
    },
    cunning = {
      { "emote", "clicks a tidy white-gold spirit-ward onto %t with clinical speed. \"Faster mana recovery means fewer drinking pauses -- pure Tinkertown optimization.\"", nil },
      { "say", "Keep the spells flowing and the flasks packed away, %t -- spirit blessing active.", nil },
      { "emote", "adjusts brass lenses with a sly wink as pale blue clarity settles over %t. \"Peak mental throughput at zero extra cost.\"", nil },
    },
    grim = {
      { "emote", "sets a stark silver-gold rune cleanly upon %t. \"Spirit ward up. Keep your head clear and your mana topped.\"", nil },
      { "say", "Panic drains casters faster than enemies do. Stay sharp, %t.", nil },
      { "emote", "fixes quiet, focused eyes behind scratched goggles while pale light steadies %t. \"Clarity locked. Hold steady.\"", nil },
    },
    jovial = {
      { "emote", "flicks a bubbly halo of silver-gold spirit-sparks onto %t with a bright smile. \"Fresh Tinkertown clarity tonic -- without the bitter aftertaste, %t!\"", nil },
      { "say", "Clear mind, crisp focus, happy mana bar -- Gnomeregan's favorite combo!", nil },
      { "emote", "beams up at %t as bright pale-gold sparkles twinkle neatly. \"Spirit topped right up!\"", nil },
    },
    explorer = {
      { "emote", "projects a clean survey-grade spirit-blessing around %t. \"Essential field blessing from Kharanos to Blackrock -- keeps every mind crisp!\"", nil },
      { "say", "Long expeditions test focus first; let this Light keep your wits sharp, %t!", nil },
      { "emote", "checks the bright ivory-blue sheen around %t with keen delight. \"Clean cognitive calibration!\"", nil },
    },
    refined = {
      { "emote", "composes an elegant silver-gold aura of lucidity around %t. \"Unclouded intellect paired with serene Light -- the true Gnomeregan ideal, %t.\"", nil },
      { "say", "Pray enjoy this refined infusion of clarity and poise.", nil },
      { "emote", "observes the luminous pearl sheen resting over %t with understated grace. \"Lucid, measured, and impeccable.\"", nil },
    },
    eccentric = {
      { "emote", "taps both temples and sends a fizzy ribbon of silver-gold sparks spiraling onto %t. \"Ding-ding! Mental cogs oiled and spirit harmonics buzzing at pure pitch!\"", nil },
      { "say", "My pocket prism says your mana flow just gained seventeen percent extra sparkle, %t!", nil },
      { "emote", "bounces merrily as bright ivory motes orbit %t's crown. \"Super-crisp thinking cap engaged!\"", nil },
    },
    zealous = {
      { "emote", "raises gleaming white-gold radiance and seals it fiercely onto %t. \"By the Light's crystal truth, sharpen your spirit for the Alliance, %t!\"", nil },
      { "say", "Unclouded purpose and tireless Light -- let every cast strike true!", nil },
      { "emote", "lifts a blazing gaze as bright silver-gold fire steadies %t. \"Clear spirit, unyielding resolve!\"", nil },
    },
    grizzled = {
      { "emote", "slaps a clean, steady spirit-ward onto %t with a curt nod. \"Spirit is up, %t. Keeps the mana ticking when pulls drag long.\"", nil },
      { "say", "Learned in Tinkertown triage: a sharp head saves more lives than frantic casting.", nil },
      { "emote", "grunts once as calm silver light locks cleanly onto %t. \"Set. Pace your casts.\"", nil },
    },
    humble = {
      { "emote", "sends a soft, cool veil of ivory-gold clarity gently over %t. \"Hope this little breath of Light keeps your thoughts rested and bright, %t.\"", nil },
      { "say", "Just a quiet Tinkertown spirit-blessing so the long hours feel lighter.", nil },
      { "emote", "smiles kindly as serene silver-gold warmth settles around %t. \"May your spirit stay refreshed.\"", nil },
    },
  })

  appendRaceVoices("PRIEST", "shadowprot", "Gnome", {
    honorable = {
      { "emote", "inscribes a crisp violet-gold dampening seal smoothly around %t. \"Dark magic breaks upon calibrated Light -- walk safely past shadow, %t.\"", nil },
      { "say", "Gnomeregan's medics studied dread and blight firsthand; this ward turns shadow aside cleanly.", nil },
      { "emote", "steadies a disciplined amethyst-rimmed barrier over %t. \"Fortified against dark arts in the Alliance's service.\"", nil },
    },
    boisterous = {
      { "emote", "snaps a sparkling violet-gold grounding ward straight onto %t with a loud grin. \"ZAP! Shadow-proof coating applied -- dark hexes bounce right off %t!\"", nil },
      { "say", "Tinkertown insulation against nasty dark curses -- guaranteed to fizzle shadow bolts!", nil },
      { "emote", "beams wide behind brass goggles as bright amethyst-and-gold rings lock over %t. \"Shadow ward up! Laugh in the dark's face!\"", nil },
    },
    mystic = {
      { "emote", "balances twin threads of golden Light and calm violet stillness around %t. \"To repel shadow, one must know its wavelength and quiet its echo.\"", nil },
      { "say", "Dark craft seeks uneven seams, %t -- this serene seal leaves it nowhere to cling.", nil },
      { "emote", "traces a delicate protective lattice while muted violet sparks dissolve cleanly. \"Anchored against every whispering curse.\"", nil },
    },
    spiritual = {
      { "emote", "offers a gentle prayer as luminous amber-violet grace wraps %t. \"Kind Light, turn every dark torment harmlessly away from %t.\"", nil },
      { "say", "Even in the deepest gloom, the Light keeps a warm lantern around your heart, %t.", nil },
      { "emote", "smiles serenely while soft protective radiance steadies over %t. \"Safe from dark whispers and bitter hexes.\"", nil },
    },
    cunning = {
      { "emote", "clicks a slick shadow-dampening matrix onto %t with surgical briskness. \"Insulated against dark magic upfront -- far tidier than cleansing curses mid-fight.\"", nil },
      { "say", "Consider this Gnomeregan surge-protection against nasty shadow bolts, %t.", nil },
      { "emote", "checks brass lenses with a knowing smirk as pale violet runes lock over %t. \"Dark-spell resistance dialed right up.\"", nil },
    },
    grim = {
      { "emote", "anchors a stark, tight shadow-ward across %t's shoulders. \"Shadow protection up. Do not let dark casters catch you bare.\"", nil },
      { "say", "Curses chew through the careless. Keep this ward fresh, %t.", nil },
      { "emote", "locks sharp eyes on the crisp violet-gold seal settling over %t. \"Insulated. Move out.\"", nil },
    },
    jovial = {
      { "emote", "pops a neat lilac-and-gold shimmer around %t with a cheerful chuckle. \"One coat of Tinkertown shadow-varnish! Dark curses slide right off like water!\"", nil },
      { "say", "Zero spooky gloom getting past this pint-sized priest's ward, %t!", nil },
      { "emote", "grins brightly as sparkling violet-gold bands wrap %t. \"Shadow-proofed and shiny!\"", nil },
    },
    explorer = {
      { "emote", "channels a field-tested shadow-insulation ward around %t. \"Essential gear for dark crypts from Duskwood to Scholomance -- keeps shadow bites mild!\"", nil },
      { "say", "Calibrated this exact refraction pattern studying dark ruins -- rock-solid defense, %t!", nil },
      { "emote", "examines the tidy amethyst-gold shimmer encircling %t with eager approval. \"Clean spectral dampening!\"", nil },
    },
    refined = {
      { "emote", "drapes an immaculate filigree of gold and pale violet over %t. \"Dark sorcery is dreadfully uncouth; this calibrated ward ensures it keeps its distance, %t.\"", nil },
      { "say", "Pray walk untouched by crude shadow craft beneath this disciplined veil.", nil },
      { "emote", "observes the poised amethyst luster settling over %t with crisp satisfaction. \"Refined insulation against the gloom.\"", nil },
    },
    eccentric = {
      { "emote", "twirls a shimmering purple-gold ring onto %t and listens to a tiny hum. \"Aha! Anti-gloom polarity reversed! Shadow bolts will tickle at best, %t!\"", nil },
      { "say", "Tinkertown physics meets sacred Light: bounce dark frequencies straight back into static!", nil },
      { "emote", "giggles softly as cheerful lilac sparks snap neatly around %t. \"Officially insulated against spooky business!\"", nil },
    },
    zealous = {
      { "emote", "seals blazing gold-rimmed runes fiercely over %t to rebuke every dark art. \"Stand untouched by shadow, %t -- the Alliance's Light burns brighter than every curse!\"", nil },
      { "say", "Dark magic shatters against steadfast Light! Press forward unafraid, %t!", nil },
      { "emote", "fixes bright, defiant eyes behind gleaming goggles as crisp wards lock over %t. \"Purified against every shadow!\"", nil },
    },
    grizzled = {
      { "emote", "slaps a dense shadow-ward cleanly onto %t with seasoned calm. \"Shadow protection is set, %t. Takes the sting out of dark casters.\"", nil },
      { "say", "Walked through enough cursed halls to know: insulate first, ask questions after.", nil },
      { "emote", "nods once as firm violet-gold light steadies over %t. \"Covered. Stay alert.\"", nil },
    },
    humble = {
      { "emote", "weaves a quiet, gentle veil of warm gold and pale lilac over %t. \"May this modest little ward keep dark chills far away from you, %t.\"", nil },
      { "say", "Shadow magic feels awfully unkind -- glad I can soften its bite for you.", nil },
      { "emote", "offers a comforting smile as soft protective radiance hugs %t. \"Walk safely through the dim halls.\"", nil },
    },
  })

  appendRaceVoices("PRIEST", "fearward", "Gnome", {
    honorable = {
      { "emote", "anchors a crystal-clear golden anchor-sigil over %t's brow. \"Steady nerves and steadfast Light -- terror finds zero footing against %t!\"", nil },
      { "say", "Gnomeregan endured panic once and vowed never again; stand unshaken beneath this ward, %t.", nil },
      { "emote", "steadies a luminous amber compass-rune beside %t with quiet dignity. \"Clear mind, steady stance for the Alliance.\"", nil },
    },
    boisterous = {
      { "emote", "bounces up and stamps a dazzling golden bravery-seal right onto %t. \"ZERO PANIC! Tinkertown anti-fright ward locked tight -- go glare down a dragon, %t!\"", nil },
      { "say", "Big scary roar? Ha! Watch %t stand dead still like an Ironforge anvil!", nil },
      { "emote", "grins huge beneath brass goggles as bright amber chimes shimmer over %t. \"Nerves of pure Gnomeregan brass!\"", nil },
    },
    mystic = {
      { "emote", "suspends a silent golden plumb-line of Light above %t's crown until stillness settles. \"Terror is only noise; anchored in calibrated Light, the mind remains still.\"", nil },
      { "say", "When dread tries to scatter thought, %t, this quiet beacon holds your center true.", nil },
      { "emote", "traces a calm symmetrical ward over %t with serene concentration. \"Rooted in clarity, untouched by fright.\"", nil },
    },
    spiritual = {
      { "emote", "folds tiny palms warmly as reassuring golden radiance embraces %t. \"Gracious Light, guard %t's courage and keep every dark panic far away.\"", nil },
      { "say", "You walk in bright company, %t -- may peace steady your heart when dread roars.", nil },
      { "emote", "smiles gently while warm golden stillness settles softly over %t. \"Courage and calm rest safely upon you.\"", nil },
    },
    cunning = {
      { "emote", "clicks a crisp golden stabilizer rune onto %t with brisk clinical flair. \"Running in circles pulls extra packs -- consider this cheap insurance against chaos, %t.\"", nil },
      { "say", "Anti-panic lock deployed, %t. Stay put, keep swinging, and skip the wild sprint.", nil },
      { "emote", "taps brass frames with a sharp wink as steady amber light grips %t. \"Rational composure maintained under fire.\"", nil },
    },
    grim = {
      { "emote", "locks a stark, unyielding golden seal straight over %t's brow. \"Fear ward set. Hold your ground when the roar hits.\"", nil },
      { "say", "Panic kills squads faster than claws do. Stand iron-still, %t.", nil },
      { "emote", "fixes flinty, unwavering eyes behind scratched goggles while amber runes hold %t. \"Anchored. Do not flinch.\"", nil },
    },
    jovial = {
      { "emote", "pops a cheerful golden bravery-sparkle right above %t with a bright grin. \"Instant Tinkertown nerve-tonic! Spooky bellows bounce straight off %t!\"", nil },
      { "say", "Keep calm and grin right back at the monster, %t -- fear ward has your back!", nil },
      { "emote", "chuckles warmly as steady amber radiance rings %t's shoulders. \"Cool as a Kharanos frost-drop!\"", nil },
    },
    explorer = {
      { "emote", "channels a crisp field-tested steadiness ward over %t. \"Gnomeregan expedition standard -- keeps every scout cool when subterranean horrors howl!\"", nil },
      { "say", "Charted caves full of shrieking beasts -- a calibrated fear ward is worth its weight in gold, %t!", nil },
      { "emote", "checks the bright golden gyro-sigil hovering calmly over %t. \"Rock-steady composure locked!\"", nil },
    },
    refined = {
      { "emote", "inscribes an impeccably balanced golden composure-seal around %t. \"Fleeing in disarray is dreadfully undignified; this ward preserves crisp decorum, %t.\"", nil },
      { "say", "Pray maintain serene poise regardless of whatever uncouth bellow greets us.", nil },
      { "emote", "observes the poised golden glow steadying %t with cool approval. \"Unruffled, centered, and immaculate.\"", nil },
    },
    eccentric = {
      { "emote", "spins a miniature luminous gyro-ring right onto %t's aura with delight. \"Click! Emotional gyroscope engaged! Even a howling horror will merely earn a polite eyebrow raise, %t!\"", nil },
      { "say", "I modeled this fear ward on my favorite Tinkertown pendulum -- zero wobble, maximum chill!", nil },
      { "emote", "giggles merrily as crisp golden sparkles chime gently around %t. \"Certified spook-resistant to three decimal places!\"", nil },
    },
    zealous = {
      { "emote", "seals blazing golden conviction squarely upon %t with ringing fervor. \"Courage of the Light, anchor %t -- an Alliance champion never yields to dread!\"", nil },
      { "say", "Let terror break upon unwavering Light! Stand tall and strike true, %t!", nil },
      { "emote", "lifts shining eyes behind bright brass frames as fierce amber light crowns %t. \"Fearless in the Light -- forward!\"", nil },
    },
    grizzled = {
      { "emote", "slaps a sturdy golden fear-ward cleanly onto %t. \"Fear ward is up, %t. Plant your stance and shrug off the screech.\"", nil },
      { "say", "Seen rookies bolt into three extra rooms. Not happening on my triage shift, %t.", nil },
      { "emote", "nods once as firm amber light locks over %t. \"Solid anchor. Hold the line.\"", nil },
    },
    humble = {
      { "emote", "settles a gentle, steady golden lantern-ward warmly over %t. \"Even brave hearts get startled -- hope this little Light keeps you calm, %t.\"", nil },
      { "say", "Just a quiet Tinkertown steadiness charm so nothing rattles your stride.", nil },
      { "emote", "smiles kindly as serene amber light comforts %t. \"You have got this -- stay calm and steady.\"", nil },
    },
  })
end

-- ======================================= 1C. Human Hunter (WoW Forever 1.60.1) ==
do
  appendRaceVoices("HUNTER", "aspects", "Human", {
    honorable = {
      { "emote", "steadies breath and adopts the disciplined hunter's stance taught along Redridge's borders. \"Stormwind's woodsmen study nature with respect, never arrogance.\"", nil },
      { "say", "Keen focus and loyal craft -- every frontier scout learns to read the beast's discipline.", nil },
      { "emote", "squares lean shoulders as crisp golden hunter-focus settles around the brow. \"Aspect aligned -- ready to guard the Alliance's flank.\"", nil },
    },
    boisterous = {
      { "emote", "grins wide and snaps into a springy Elwynn ranger stance as bright spirit-sparks swirl. \"HA! Frontier instinct switched right on -- try keeping up now!\"", nil },
      { "say", "Raised tracking wolves out past Goldshire and gnolls in Redridge -- watch a human hunter work!", nil },
      { "emote", "lets out a sharp two-note woodsman whistle as lively aspect-light rings the shoulders. \"Senses sharp and ready for action!\"", nil },
    },
    mystic = {
      { "emote", "closes both eyes for one quiet heartbeat while pale animal-focus settles softly. \"Even human rangers hear the older rhythms when the noise fades.\"", nil },
      { "say", "Between Northshire's abbey bells and Duskwood's deep trails, the wild speaks to those who listen.", nil },
      { "emote", "shifts stance silently as faint luminous threads trace the hunter's posture. \"Attuned to instinct and patience alike.\"", nil },
    },
    spiritual = {
      { "emote", "offers a quiet nod of gratitude as warm wild-focus settles over the shoulders. \"Light guide our eyes, and nature lend its quiet grace to our watch.\"", nil },
      { "say", "Every creature of Elwynn and Arathi carries a lesson worth honoring.", nil },
      { "emote", "centers a calm gaze while gentle golden light rings the hunter's stance. \"Balanced in spirit, vigilant for every ally.\"", nil },
    },
    cunning = {
      { "emote", "shifts posture smoothly into a sharp, calculating frontier stance. \"Adapt the stance to the fight -- that is how Lakeshire rangers outlive careless foes.\"", nil },
      { "say", "Wrong aspect wastes effort; right aspect turns a brawl into clean profit.", nil },
      { "emote", "taps a weathered leather strap with a sly smirk as aspect-light clicks in. \"Tuned for whatever surprises wait around the corner.\"", nil },
    },
    grim = {
      { "emote", "drops into a tight, watchful Darkshire border-scout stance without a word. \"Aspect shifted. Keep your eyes open.\"", nil },
      { "say", "Duskwood taught me to match the predator's patience or end up as its supper.", nil },
      { "emote", "locks hard grey eyes ahead while muted focus settles over the shoulders. \"Stance set. Move.\"", nil },
    },
    jovial = {
      { "emote", "bounces lightly on trail-worn heels as cheerful aspect-light sparkles around the cloak. \"Switching gears, Elwynn ranger style -- always dressed for the occasion!\"", nil },
      { "say", "Best part of frontier scouting? You borrow the cleverest tricks from half the kingdom's wildlife!", nil },
      { "emote", "flashes an easy grin as crisp hunter-focus locks cleanly into place. \"Tuned up and smiling -- let us see what turns up!\"", nil },
    },
    explorer = {
      { "emote", "adjusts stance cleanly as vibrant expedition aspect-light rings the shoulders. \"Studied these stances across Arathi, Westfall, and Redridge -- each one fits a different trail!\"", nil },
      { "say", "A proper human ranger reads terrain and shifts aspect before trouble even smells us!", nil },
      { "emote", "scans the room with bright frontier curiosity while sharp instincts engage. \"Field aspect calibrated -- onward!\"", nil },
    },
    refined = {
      { "emote", "assumes an immaculate, composed Stormwind falconer's posture. \"True hunting craft is quiet mastery, never clumsy haste.\"", nil },
      { "say", "Even Stromgarde's old lords admired a woodsman who shifted stance with effortless poise.", nil },
      { "emote", "settles into balanced readiness as pale golden focus aligns cleanly. \"Poised, attentive, and thoroughly prepared.\"", nil },
    },
    eccentric = {
      { "emote", "tilts the head curiously like a watchful kestrel as sparkly aspect-light pops around the shoulders. \"Ooh, click! Switched straight from scholar-brain to woodland-instinct!\"", nil },
      { "say", "Folks in Stormwind think hunters only chase rabbits until they see proper aspect-craft in motion!", nil },
      { "emote", "hums a jaunty Lakeshire trail tune while vivid instinct-runes shimmer neatly. \"Brain synced with wilderness reflexes!\"", nil },
    },
    zealous = {
      { "emote", "snaps into fierce frontier readiness as blazing amber focus flares sharp. \"Vigilant for Stormwind and the Alliance -- every sense honed for the hunt!\"", nil },
      { "say", "From Stromgarde's walls to Redridge's passes, human rangers hold the border unbroken!", nil },
      { "emote", "fixes intense, bright eyes ahead as crisp hunter-light crowns the stance. \"Aspect awakened -- strike true!\"", nil },
    },
    grizzled = {
      { "emote", "settles into a low, practiced Redridge scout's crouch with a curt grunt. \"Aspect changed. Read the fight and stay alive.\"", nil },
      { "say", "Thirty seasons patrolling Elwynn and Westfall teach you which stance saves your skin.", nil },
      { "emote", "checks the footing with weathered calm as steady focus clicks into place. \"Set. Keep eyes front.\"", nil },
    },
    humble = {
      { "emote", "quietly adjusts posture as soft, steady hunter-focus settles around the shoulders. \"The creatures of the woods know far more about patience than I do -- glad to borrow a little.\"", nil },
      { "say", "Just simple frontier habits learned back near Lakeshire, happy to put them to work.", nil },
      { "emote", "offers a calm, modest smile as gentle aspect-light steadies. \"Ready to watch the flank whenever needed.\"", nil },
    },
  })

  appendRaceVoices("HUNTER", "hawk", "Human", {
    honorable = {
      { "emote", "narrows steady eyes as the sharp golden focus of the hawk settles across the brow. \"Steady sightline, true aim -- Stormwind's marksmen waste neither breath nor shot.\"", nil },
      { "say", "Patience of the highland falcon, discipline of the Lion banner -- locked on target.", nil },
      { "emote", "aligns posture in crisp stillness while pale amber focus sharpens every glance. \"Aspect of the Hawk -- clean shots for the Alliance.\"", nil },
    },
    boisterous = {
      { "emote", "grins fiercely as dazzling golden hawk-light snaps around sharp eyes. \"HA! Hawk-sight locked in -- I could thread a copper coin across Lakeshire right now!\"", nil },
      { "say", "Clear the sightline, folks -- Stormwind's sharpest marksmanship coming right up!", nil },
      { "emote", "lets out a bold, ringing whistle while fierce amber focus flares crisp. \"Eyes like a Redridge raptor -- watch these shots fly!\"", nil },
    },
    mystic = {
      { "emote", "stills every breath until pale gold vision narrows to one crystal point. \"The hawk sees the seam between motion and stillness before the quarry stirs.\"", nil },
      { "say", "Distance is only an illusion to a focused hunter's sight.", nil },
      { "emote", "holds serene, unblinking calm as golden raptor-focus settles cleanly. \"One clear line, zero wasted motion.\"", nil },
    },
    spiritual = {
      { "emote", "offers a quiet breath of thanks as serene golden hawk-sight sharpens the gaze. \"May clear sight and steady grace guide every shot to protect our allies.\"", nil },
      { "say", "Sharp eyes serve best when defending the innocent -- hawk focus set.", nil },
      { "emote", "steadies a calm, purposeful stance in warm amber radiance. \"Clear vision, faithful aim.\"", nil },
    },
    cunning = {
      { "emote", "slips smoothly into hawk-focus with a cold, measuring smirk. \"Long range, high accuracy, zero bruises taken -- finest deal on the frontier.\"", nil },
      { "say", "Why wrestle a bruiser up close when hawk-sight lets you pick them apart cleanly?", nil },
      { "emote", "measures the chamber sightline with razor-sharp precision. \"Hawk engaged. Every shot counts double.\"", nil },
    },
    grim = {
      { "emote", "locks stark, unblinking eyes downrange as tight amber hawk-focus clicks in. \"Hawk up. Keep them off me and watch them drop.\"", nil },
      { "say", "One clean shot beats ten wild swings. Sightline locked.", nil },
      { "emote", "breathes out slow and cold while golden focus narrows to a pinpoint. \"Marked range. Ready.\"", nil },
    },
    jovial = {
      { "emote", "winks brightly as crisp golden hawk-sparks ring keen eyes. \"Hawk-sight on! Could spot a kobold's candle from three halls away!\"", nil },
      { "say", "Redridge falconers taught me that trick -- makes every shot feel twice as smooth!", nil },
      { "emote", "grins cheerfully while settling into an easy, sharp firing stance. \"Hawk aspect ready -- let us put on a show!\"", nil },
    },
    explorer = {
      { "emote", "engages crisp hawk-focus and sweeps the far corners with eager precision. \"Best scouting lens in Elwynn -- sharpens both range and accuracy in one breath!\"", nil },
      { "say", "Every veteran Hillsbrad ranger swears by hawk-sight when trouble sits far across the room!", nil },
      { "emote", "tracks distant angles smoothly with bright frontier focus. \"Sightlines calibrated and crystal clear!\"", nil },
    },
    refined = {
      { "emote", "adopts an impeccable royal Stormwind falconer's poise as pale gold clarity steadies. \"Exacting sight, measured cadence -- true marksmanship is an art.\"", nil },
      { "say", "Allow me to demonstrate the crisp precision of Stromgarde's hunting halls.", nil },
      { "emote", "holds cool, unhurried focus while refined amber radiance outlines the gaze. \"Aspect of the Hawk, impeccably composed.\"", nil },
    },
    eccentric = {
      { "emote", "squints dramatically as fizzy golden hawk-sparks zoom around both brows. \"Whoa! Everything just snapped into double-sharp focus -- I can count the dust motes!\"", nil },
      { "say", "Hawk-sight makes aiming so crisp it feels like cheating at the Goldshire fair!", nil },
      { "emote", "bobs eagerly into a keen, quirky sighting stance. \"Optics maxed! Raptor-grade precision engaged!\"", nil },
    },
    zealous = {
      { "emote", "locks blazing golden hawk-focus downrange with fierce Alliance pride. \"True sight and relentless aim -- none escape a hunter of Stormwind!\"", nil },
      { "say", "By the Lion banner and the falcon's eye, every volley strikes home!", nil },
      { "emote", "stands sharp and unwavering as fierce amber radiance crowns the brow. \"Hawk-sight awakened -- bring them down!\"", nil },
    },
    grizzled = {
      { "emote", "settles chin down and lets crisp hawk-focus narrow weathered eyes. \"Hawk's up. Keep the lane clear and I will drop them fast.\"", nil },
      { "say", "Old Westfall border rule: hit hard from afar before they ever close distance.", nil },
      { "emote", "checks breathing with seasoned steadiness as amber sight locks tight. \"Locked in. Firing.\"", nil },
    },
    humble = {
      { "emote", "takes a quiet, gentle breath as warm golden hawk-sight steadies the gaze. \"Hope my aim does right by everyone today -- hawk focus set.\"", nil },
      { "say", "Just steady Elwynn practice, glad to lend clear shots from the back line.", nil },
      { "emote", "smiles modestly while calm amber clarity settles over keen eyes. \"Ready to help keep the pressure steady.\"", nil },
    },
  })

  appendRaceVoices("HUNTER", "monkey", "Human", {
    honorable = {
      { "emote", "drops weight low and nimble as agile golden-green monkey-focus settles. \"When foes press close, balance and swift footwork keep a Stormwind scout upright!\"", nil },
      { "say", "Yielding a step to turn aside a heavy blow is discipline, never weakness.", nil },
      { "emote", "shifts smoothly onto springy balance with calm frontier composure. \"Aspect of the Monkey -- ready to sidestep the storm.\"", nil },
    },
    boisterous = {
      { "emote", "bounces playfully onto the balls of both feet with a wide grin. \"HA! Try tagging me now -- slicker than a Stranglethorn ape in a fruit cart!\"", nil },
      { "say", "Swing all day, brute -- monkey-footwork turns heavy blows into empty air!", nil },
      { "emote", "weaves lightly side to side as lively emerald sparks flicker around the stance. \"Catch me if you can!\"", nil },
    },
    mystic = {
      { "emote", "loosens every joint into fluid silence as agile monkey-focus wraps the frame. \"The supple reed survives the blow that snaps stiff timber.\"", nil },
      { "say", "Move where the strike is not, and brute force exhausts itself.", nil },
      { "emote", "glides half a pace sideways in quiet, effortless balance. \"Nimble stillness amid close quarters.\"", nil },
    },
    spiritual = {
      { "emote", "centers a calm, light stance as gentle agile radiance settles. \"Grace and nimbleness preserve life when danger closes near.\"", nil },
      { "say", "Thank you for nimble balance -- better to step aside gently than take a needless bruise.", nil },
      { "emote", "moves with peaceful, poised agility while soft wild-focus hums. \"Light-footed and serene.\"", nil },
    },
    cunning = {
      { "emote", "slips into a loose, deceptive dodge-stance with a dry smirk. \"Let them swing at shadows while I save on repair coin -- smart monkey-craft.\"", nil },
      { "say", "Every whiffed swing buys me two clean counter-moves.", nil },
      { "emote", "tests a slick side-step with practiced Stormwind alley-smarts. \"Aspect of the Monkey. Hard target to pin down.\"", nil },
    },
    grim = {
      { "emote", "drops low and loose as tight defensive instinct clicks in. \"Close quarters. Aspect of the Monkey -- do not get cornered.\"", nil },
      { "say", "Standing flat-footed gets rangers killed. Stay light and dodge.", nil },
      { "emote", "fixes sharp, guarded eyes on the nearest threat with ready footwork. \"Evasive stance set.\"", nil },
    },
    jovial = {
      { "emote", "does a cheerful little sidestep shuffle as nimble sparks dance around the stance. \"Monkey mode engaged! Watch these fancy Lakeshire dance moves!\"", nil },
      { "say", "Nothing spoils a monster's mood faster than swinging straight through thin air!", nil },
      { "emote", "grins brightly while bobbing lightly on springy balance. \"Slippery, snappy, and bruise-free!\"", nil },
    },
    explorer = {
      { "emote", "shifts cleanly into an agile climber's stance with keen enthusiasm. \"Learned this dodge rhythm watching jungle monkeys down past Booty Bay -- works wonders in tight ruins!\"", nil },
      { "say", "Nimble footing saves more expeditions than thick plate ever did!", nil },
      { "emote", "checks balance smoothly on uneven stone with bright satisfaction. \"Evasive reflexes dialed right in!\"", nil },
    },
    refined = {
      { "emote", "adopts an effortlessly fluid duelist's balance as agile focus settles. \"Crude brawlers rely on weight; civilized rangers rely on immaculate footwork.\"", nil },
      { "say", "Observe how cleanly a measured sidestep undoes clumsy aggression.", nil },
      { "emote", "glides smoothly into poised readiness without disturbing a thread. \"Aspect of the Monkey -- agile and composed.\"", nil },
    },
    eccentric = {
      { "emote", "springs up and down lightly like a coiled watch-spring with a bright giggle. \"Boing! Wobble left, duck right -- full acrobatic monkey-reflexes engaged!\"", nil },
      { "say", "Wait until you see how fast a human ranger can duck when something big swings!", nil },
      { "emote", "wiggles shoulders merrily in exuberant evasive balance. \"Officially too squirmy to swat!\"", nil },
    },
    zealous = {
      { "emote", "drops into fierce, lightning-quick readiness as vibrant monkey-focus flares. \"Uncatchable and unbroken -- Stormwind's rangers dance straight through danger!\"", nil },
      { "say", "Strike at the air all you wish, foes -- the Alliance stands untouched!", nil },
      { "emote", "pivots sharp and bright with unwavering battle poise. \"Agile defiance -- hold the line!\"", nil },
    },
    grizzled = {
      { "emote", "bends knees into a tough, springy veteran's crouch. \"Monkey stance is up. Means something got too close -- stay sharp.\"", nil },
      { "say", "Best way to survive a heavy hit is not standing where it lands.", nil },
      { "emote", "shifts weight easily with seasoned calm. \"Light on the feet. Ready to dodge.\"", nil },
    },
    humble = {
      { "emote", "settles lightly into a modest, nimble balance. \"Not built to soak giant blows like a knight, so quick footwork will have to do!\"", nil },
      { "say", "Just trying to stay nimble and spare our healers extra trouble.", nil },
      { "emote", "smiles gently while stepping smoothly onto steady toes. \"Staying light and careful.\"", nil },
    },
  })

  appendRaceVoices("HUNTER", "cheetah", "Human", {
    honorable = {
      { "emote", "leans forward into a lean, swift runner's stride as golden cheetah-focus sparks. \"Swiftness serves duty -- a Stormwind courier reaches the line before trouble does!\"", nil },
      { "say", "Fast stride and clear purpose; no league is too long for an Alliance scout.", nil },
      { "emote", "glides cleanly into rapid pace with crisp frontier poise. \"Aspect of the Cheetah -- covering ground with honor.\"", nil },
    },
    boisterous = {
      { "emote", "bursts into a brisk, grinning sprint as bright amber speed-lines trail behind. \"WHOOSH! Cheetah-pace kicked in -- eat Elwynn dust, slowpokes!\"", nil },
      { "say", "Who needs a fancy charger when a human hunter runs like a greased thunderbolt?!", nil },
      { "emote", "laughs brightly while bouncing forward in exuberant strides. \"Full sprint -- see you at the far end!\"", nil },
    },
    mystic = {
      { "emote", "lightens every footstep until pale golden swiftness seems to carry the stride. \"Borrow the cheetah's breath, and long miles fold quietly beneath you.\"", nil },
      { "say", "Speed without haste is the cleanest way across distant lands.", nil },
      { "emote", "moves with silent, fluid velocity as muted amber focus trails softly. \"Swift as shadow, light as dust.\"", nil },
    },
    spiritual = {
      { "emote", "offers quiet thanks as graceful cheetah-swiftness lightens every step. \"May fleet steps bring us swiftly wherever aid is needed most.\"", nil },
      { "say", "Swift grace is a gift best spent reaching allies in time.", nil },
      { "emote", "strides smoothly ahead in serene golden focus. \"Light-footed and grateful for the pace.\"", nil },
    },
    cunning = {
      { "emote", "clicks cleanly into cheetah-pace with a slick, calculating smirk. \"Faster travel, faster escapes, zero stable upkeep -- smartest aspect in the book.\"", nil },
      { "say", "Just remember not to take a stray tap while sprinting -- dazed runners look foolish.", nil },
      { "emote", "glides ahead swiftly with sharp awareness of every angle. \"Cheetah on. Outpacing trouble cleanly.\"", nil },
    },
    grim = {
      { "emote", "drops into a hard, ground-eating scout's stride. \"Cheetah up. Move fast and avoid stray hits.\"", nil },
      { "say", "Distance kills patrols that linger. Pick up the pace.", nil },
      { "emote", "sets flinty eyes on the path ahead as lean speed-focus engages. \"Double time.\"", nil },
    },
    jovial = {
      { "emote", "springs cheerfully into a zippy cheetah-trot with a bright grin. \"Zoom-zoom! Fastest dispatch runner between Goldshire and Lakeshire!\"", nil },
      { "say", "Cheetah stride makes long halls feel half the size -- try catching me now!", nil },
      { "emote", "skips lightly ahead in sparkling golden swiftness. \"Swift stride activated -- onward!\"", nil },
    },
    explorer = {
      { "emote", "locks into smooth cheetah-stride with bright expedition excitement. \"Best way to map long corridors from Stormwind to Stranglethorn -- pure sustained speed!\"", nil },
      { "say", "Every frontier cartographer dreams of cheetah-pace when covering twenty miles before dusk!", nil },
      { "emote", "tests a sleek, rapid stride with keen delight. \"High-velocity scouting engaged!\"", nil },
    },
    refined = {
      { "emote", "glides into an effortlessly swift, unhurried lope as pale gold focus steadies. \"Swift transit need never appear frantic -- poise accompanies every stride.\"", nil },
      { "say", "Allow me to proceed with brisk Stromgarde elegance.", nil },
      { "emote", "moves rapidly ahead with immaculate balance and calm breath. \"Aspect of the Cheetah, gracefully engaged.\"", nil },
    },
    eccentric = {
      { "emote", "zips forward in a fizzy golden blur, grinning wildly. \"Wheee! Instant cheetah-zoomies -- watch the corners so I do not skid!\"", nil },
      { "say", "If I jog any faster in cheetah stance my cloak might flap clean off my shoulders!", nil },
      { "emote", "prances briskly ahead with gleaming amber speed-sparks. \"Maximum frontier velocity achieved!\"", nil },
    },
    zealous = {
      { "emote", "surges forward in blazing cheetah-focus with ringing Alliance determination. \"Swift as the vanguard's trumpet -- no league slows a hunter of Stormwind!\"", nil },
      { "say", "Onward at cheetah-speed! Triumph waits for the swift and resolute!", nil },
      { "emote", "drives ahead in bright golden stride with fierce conviction. \"Fast and fearless!\"", nil },
    },
    grizzled = {
      { "emote", "breaks into a steady, seasoned frontier lope with a short grunt. \"Cheetah's on. Good for covering ground, bad if you eat a hit.\"", nil },
      { "say", "Saved my hide running dispatches out of Arathi more times than I can count.", nil },
      { "emote", "keeps a sharp veteran eye out while holding brisk pace. \"Moving fast. Stay clear.\"", nil },
    },
    humble = {
      { "emote", "slips quietly into a light, swift cheetah-jog. \"Glad for a little extra speed so I never keep everyone waiting.\"", nil },
      { "say", "Just hurrying along gently so we reach the next stop right on time.", nil },
      { "emote", "glides softly forward with a warm smile. \"Quick steps, easy pace.\"", nil },
    },
  })

  appendRaceVoices("HUNTER", "pack", "Human", {
    honorable = {
      { "emote", "lets out a crisp frontier rally-whistle as golden pack-swiftness sweeps across the entire company. \"We march as one Alliance band -- let every ally share the swift stride!\"", nil },
      { "say", "Aspect of the Pack -- together we cover the miles cleaner and faster, comrades.", nil },
      { "emote", "aligns pace steadily beside nearby teammates as bright amber speed settles over all. \"No ally left trailing behind.\"", nil },
    },
    boisterous = {
      { "emote", "lets loose a joyful hunting whistle as sparkling golden speed rings the whole squad. \"PACK PACE, EVERYBODY! Double-time march -- last one there buys the rounds!\"", nil },
      { "say", "Fast feet for the whole crew! Just dodge the pokes so nobody trips!", nil },
      { "emote", "grins wide while trotting briskly beside the sped-up party. \"Stormwind express coming right through!\"", nil },
    },
    mystic = {
      { "emote", "draws a quiet rhythmic breath until luminous pack-cadence links every teammate's stride. \"When the pack moves in one rhythm, long distances dissolve.\"", nil },
      { "say", "Share the swift pulse, allies -- stay mindful before the next clash.", nil },
      { "emote", "glides smoothly alongside the party in harmonized amber focus. \"One silent pace shared by all.\"", nil },
    },
    spiritual = {
      { "emote", "shares a warm blessing of swiftness across every nearby companion. \"May fleet, gentle steps carry our whole fellowship safely onward.\"", nil },
      { "say", "Traveling together lightens every mile -- pack swiftness for all.", nil },
      { "emote", "smiles serenely as bright golden grace lifts the company's pace. \"United in swift harmony.\"", nil },
    },
    cunning = {
      { "emote", "snaps pack-swiftness cleanly over the group with a knowing smirk. \"Cutting travel time in half -- and yes, I will flick it off before anyone gets clipped.\"", nil },
      { "say", "Group speed boost active. Do not pick a fight until I drop Pack.", nil },
      { "emote", "keeps a sharp eye on the vanguard while everyone glides ahead swiftly. \"Smart transit, zero dazed disasters.\"", nil },
    },
    grim = {
      { "emote", "signals double-time as stark golden pack-focus locks across the squad. \"Pack is up. Move fast, pull nothing until I drop it.\"", nil },
      { "say", "Swift march through dead ground. Keep tight and watch the flanks.", nil },
      { "emote", "sets a brisk, disciplined pace with flinty vigilance. \"Double-time. Stay sharp.\"", nil },
    },
    jovial = {
      { "emote", "whistles a bouncy Elwynn marching tune as bright pack-sparks zip over every ally. \"Pack aspect on! Everybody gets free speedy legs for the hallway jog!\"", nil },
      { "say", "Promise I will switch it off before the next fight -- enjoy the effortless sprint!", nil },
      { "emote", "chuckles warmly while cruising briskly beside the squad. \"All aboard the Stormwind speed-pack!\"", nil },
    },
    explorer = {
      { "emote", "engages crisp expedition pack-cadence across the entire company. \"Essential frontier convoy trick -- moves a whole survey team across massive ruins in minutes!\"", nil },
      { "say", "Aspect of the Pack turns long hikes into easy strolls for the whole expedition!", nil },
      { "emote", "checks the party's brisk rhythm with eager frontier satisfaction. \"Full convoy speed -- onward!\"", nil },
    },
    refined = {
      { "emote", "extends an immaculate golden cadence of swiftness across the assembled company. \"Brisk, synchronized transit -- far more civilized than straggling behind.\"", nil },
      { "say", "Pray enjoy this shared acceleration; I shall conclude it promptly prior to combat.", nil },
      { "emote", "leads smoothly at poised, rapid pace. \"Aspect of the Pack, cleanly conducted.\"", nil },
    },
    eccentric = {
      { "emote", "claps twice and splashes fizzy golden pack-speed over the entire party. \"Zoom-squad assemble! Everybody is running thirty percent zippier -- mind the sharp turns!\"", nil },
      { "say", "Group cheetah-magic! I call it the Lakeshire Express -- zero tickets required!", nil },
      { "emote", "bounces joyfully at brisk pace alongside teammates. \"Whole crew zooming in sync!\"", nil },
    },
    zealous = {
      { "emote", "sounds a ringing frontier call as blazing golden pack-swiftness lifts every ally. \"March swift as Stormwind's vanguard -- the Alliance sweeps forward as one!\"", nil },
      { "say", "Aspect of the Pack! Close the distance and claim the day together!", nil },
      { "emote", "surges briskly beside the company with bright conviction. \"Swift unity -- forward!\"", nil },
    },
    grizzled = {
      { "emote", "waves the squad forward as steady pack-swiftness clicks on. \"Pack's up. Jog clean, and yell if you spot a patrol so I drop it fast.\"", nil },
      { "say", "Fast march beats sore legs -- just do not let a stray shot tag anyone.", nil },
      { "emote", "watches every corner like a hawk while keeping the group moving crisp. \"Keep moving. I have got the toggle ready.\"", nil },
    },
    humble = {
      { "emote", "quietly shares gentle golden pack-swiftness with every companion nearby. \"Hope this makes the long walk a bit easier on everyone's feet.\"", nil },
      { "say", "Happy to share the swift stride -- I will be sure to switch it off before trouble starts.", nil },
      { "emote", "smiles warmly while jogging smoothly beside allies. \"Easy miles together.\"", nil },
    },
  })
end

do
  appendRaceVoices("HUNTER", "wild", "Human", {
    honorable = {
      { "emote", "steadies a calm frontier stance as resilient emerald-green aura sweeps over the company. \"Aspect of the Wild -- may woodland hardiness turn aside venom and blight for every ally!\"", nil },
      { "say", "Elwynn's woodsmen know every herb and sting; let wild resilience guard our whole squad.", nil },
      { "emote", "anchors crisp forest-green light across nearby teammates with quiet resolve. \"Shielded against nature's bite in the Alliance's name.\"", nil },
    },
    boisterous = {
      { "emote", "grins wide as vibrant green wild-sparks wash across the entire crew. \"WILD ASPECT UP! Poison, acid, or nasty spores -- shrug it all right off, folks!\"", nil },
      { "say", "Raised chasing spiders out of Duskwood and Redridge -- a little venom never stopped a Stormwind scout!", nil },
      { "emote", "thumps a stout chest merrily while bright emerald light rings the squad. \"Nature-proofed from head to heel!\"", nil },
    },
    mystic = {
      { "emote", "draws a slow, grounded breath while muted forest-green stillness settles over the party. \"What grows from nature yields to one who honors its quiet rhythm.\"", nil },
      { "say", "Venom and tempest lose their sting when the spirit stands rooted in the wild.", nil },
      { "emote", "weaves calm leaf-green radiance softly across every nearby ally. \"Rooted in quiet endurance.\"", nil },
    },
    spiritual = {
      { "emote", "offers a serene blessing as soothing emerald radiance wraps the whole fellowship. \"May nature's gentle resilience keep poison and storm from harming any ally.\"", nil },
      { "say", "We honor the wilds of Elwynn and Arathi, and in return their hardiness shelters us.", nil },
      { "emote", "smiles warmly while soft green light steadies every teammate. \"Protected in calm harmony.\"", nil },
    },
    cunning = {
      { "emote", "flips cleanly into wild-focus with a knowing smirk. \"Free poison and nature resistance for the entire team -- beats chugging pricey antidotes!\"", nil },
      { "say", "Aspect of the Wild active. Stay within earshot and save your potions.", nil },
      { "emote", "checks the bright green ward humming around the party with shrewd satisfaction. \"Smart preparation wins ugly fights.\"", nil },
    },
    grim = {
      { "emote", "locks into stark woodland-focus as muted green radiance settles over the formation. \"Wild is up. Keep tight against venom and nature blasts.\"", nil },
      { "say", "Duskwood spiders taught me not to trust thin leather against poison. Stay in range.", nil },
      { "emote", "fixes flinty, watchful eyes ahead while steady emerald wards hold. \"Nature ward locked.\"", nil },
    },
    jovial = {
      { "emote", "whistles cheerfully as sparkling green wild-aura sweeps across every ally. \"Aspect of the Wild on! Spider venom and nasty slime just bounce right off!\"", nil },
      { "say", "Elwynn trail trick number four: turn poison bites into harmless tickles!", nil },
      { "emote", "grins brightly while vibrant forest-green sparkles drift round the group. \"Everybody nice and nature-resistant!\"", nil },
    },
    explorer = {
      { "emote", "engages crisp expedition wild-focus across the whole team. \"Lifesaver in Stranglethorn, Maraudon, and Silithus alike -- full party nature resilience!\"", nil },
      { "say", "Never trek into venomous ruins without a Stormwind ranger running Aspect of the Wild!", nil },
      { "emote", "surveys the even emerald glow across nearby allies with keen delight. \"Full field resistance active!\"", nil },
    },
    refined = {
      { "emote", "extends a poised, serene aura of woodland resilience over the assembled company. \"Venomous creatures are dreadfully uncouth; let us ensure their bite goes unheeded.\"", nil },
      { "say", "Pray stand comfortably within this measured sanctuary of wild endurance.", nil },
      { "emote", "maintains calm Stromgarde bearing as crisp green light settles cleanly. \"Aspect of the Wild, impeccably composed.\"", nil },
    },
    eccentric = {
      { "emote", "snaps both fingers as lively emerald sparkles fizz across every teammate. \"Poof! Anti-ooze, anti-venom, anti-zappy woodland coating for the whole crew!\"", nil },
      { "say", "Wild aspect smells faintly like crushed Elwynn pine needles and stubborn survival!", nil },
      { "emote", "bounces merrily while bright green rings hum around the party. \"Nature-hardened and feeling spry!\"", nil },
    },
    zealous = {
      { "emote", "calls forth bold emerald radiance across the line with fierce frontier resolve. \"No venom, no blight, no wild fury halts the Alliance -- Aspect of the Wild!\"", nil },
      { "say", "Hardened by Elwynn and Stromgarde alike! Stand steadfast through every poison storm!", nil },
      { "emote", "lifts a bright, defiant gaze while rich green light crowns the company. \"Unshaken by nature's wrath -- press forward!\"", nil },
    },
    grizzled = {
      { "emote", "settles stoutly into wild-aspect with a seasoned nod. \"Wild's up. Takes the bite out of acid, poison, and nature spells -- stay close.\"", nil },
      { "say", "Walked out of Duskwood swamps on pure grit and this exact aspect.", nil },
      { "emote", "checks the steady emerald shimmer across the squad with calm eyes. \"Good hold. Keep pushing.\"", nil },
    },
    humble = {
      { "emote", "quietly spreads a warm, gentle green veil of wild hardiness across nearby allies. \"Hope this little bit of woodland grit softens any poison heading our way.\"", nil },
      { "say", "Glad a simple frontier lesson from Redridge can help keep everyone safer.", nil },
      { "emote", "smiles kindly as calm emerald radiance steadies the company. \"Stay close and stay well.\"", nil },
    },
  })

  appendRaceVoices("HUNTER", "huntersmark", "Human", {
    honorable = {
      { "emote", "sights cleanly downrange as a stark crimson hunter's sigil locks above %t. \"Marked for the Alliance -- every ally knows where the line strikes first!\"", "POINT" },
      { "say", "Quarry marked, comrades: %t will find neither cover nor escape from Stormwind's watch.", "POINT" },
      { "emote", "tracks %t with unwavering frontier discipline while bright red runes flare overhead. \"Target designated -- focus fire with honor!\"", "POINT" },
    },
    boisterous = {
      { "emote", "grins huge and snaps a glowing red bullseye straight over %t's head. \"TAGGED! Hey everybody, %t just volunteered to be first on the trophy wall!\"", "POINT" },
      { "say", "Big bright red marker on %t -- even a blindfolded recruit cannot miss that target!", "POINT" },
      { "emote", "lets out a sharp Elwynn hunting whistle as crimson light pins %t cleanly. \"Right there! Drop everything you have on %t!\"", "POINT" },
    },
    mystic = {
      { "emote", "traces a silent crimson line through the air until a stark hunter's seal settles over %t. \"Once named in the hunt, the quarry leaves no unseen step.\"", "POINT" },
      { "say", "A red omen hangs over %t -- every shadow yields its secret now.", "POINT" },
      { "emote", "fixes quiet, unblinking eyes on %t as a crisp scarlet rune hovers above. \"Marked cleanly; the trail ends here.\"", "POINT" },
    },
    spiritual = {
      { "emote", "steadies a calm gaze as a clear crimson marker illuminates %t for the whole company. \"See the threat clearly, allies -- %t is marked so none are caught off guard.\"", "POINT" },
      { "say", "May clear sight guide every strike toward %t and keep our companions safe.", "POINT" },
      { "emote", "sets a faithful watch on %t while steady red light crowns the foe. \"Marked for clarity and swift defense.\"", "POINT" },
    },
    cunning = {
      { "emote", "snaps a sharp crimson mark directly onto %t with a sly smirk. \"Priority target tagged: %t. Extra ranged punch and zero hiding in the dark.\"", "POINT" },
      { "say", "Look at the big shiny red sign over %t -- that means focus fire, folks.", "POINT" },
      { "emote", "tracks %t smoothly with keen Stormwind scout eyes. \"Marked and metered. Take %t down first.\"", "POINT" },
    },
    grim = {
      { "emote", "locks cold grey eyes onto %t as a stark scarlet rune snaps overhead. \"Marked: %t. Drop them fast.\"", "POINT" },
      { "say", "Red mark on %t. No stealth, no retreat, no mercy.", "POINT" },
      { "emote", "sets a terse, deadly sightline straight onto %t. \"Target tagged. Kill %t first.\"", "POINT" },
    },
    jovial = {
      { "emote", "winks brightly as a crisp red hunter's mark pops right above %t. \"There is our lucky winner! Everybody say hi to %t with your hardest hits!\"", "POINT" },
      { "say", "Pinned a nice bright scarlet lantern right over %t so nobody loses track!", "POINT" },
      { "emote", "grins cheerfully while tracking %t under the vivid red sigil. \"Marked clean as a Redridge deer -- have at %t!\"", "POINT" },
    },
    explorer = {
      { "emote", "tags %t briskly with a bright scarlet ranger-sigil. \"Target acquired and logged: %t! Keeps full sightline even in dim corridors!\"", "POINT" },
      { "say", "Standard Stromgarde scouting protocol -- mark %t first, then concentrate fire!", "POINT" },
      { "emote", "checks the clear red marker hovering over %t with keen frontier focus. \"Sightline locked onto %t!\"", "POINT" },
    },
    refined = {
      { "emote", "designates %t with cool Stromgarde precision as a crisp scarlet emblem gleams above. \"Allow me to indicate our primary quarry: %t.\"", "POINT" },
      { "say", "Kindly direct your attention toward %t; I have marked them most unmistakably.", "POINT" },
      { "emote", "holds immaculate sighting poise while the crimson sigil crowns %t. \"Elegantly designated for swift resolution.\"", "POINT" },
    },
    eccentric = {
      { "emote", "sights along a thumb and snaps a glowing red beacon-sign right over %t's crown. \"Boop! Big floating scarlet neon tag on %t -- impossible to misplace now!\"", "POINT" },
      { "say", "Look! %t gets the fancy floating red hat -- that means everyone poke %t first!", "POINT" },
      { "emote", "beams merrily while watching the vivid crimson mark track %t's every move. \"Quarry highlighted in glorious red!\"", "POINT" },
    },
    zealous = {
      { "emote", "seals a blazing crimson mark fiercely above %t with ringing conviction. \"Behold the foe of Stormwind: %t! Strike down the marked quarry!\"", "POINT" },
      { "say", "Marked for Alliance justice! Focus every strike upon %t until none remain!", "POINT" },
      { "emote", "locks blazing eyes onto %t beneath the fierce scarlet sigil. \"Judgment marked -- bring %t down!\"", "POINT" },
    },
    grizzled = {
      { "emote", "tags %t cleanly with a weathered flick and stark red sigil. \"Mark is on %t. Burn that one down first.\"", "POINT" },
      { "say", "Keep your eyes on the red mark over %t and do not split damage.", "POINT" },
      { "emote", "sights steadily on %t with seasoned calm. \"Tagged. Drop %t clean.\"", "POINT" },
    },
    humble = {
      { "emote", "quietly sets a bright crimson marker above %t to help the team focus. \"Marked %t right there -- hope that makes spotting our first target easier for everyone.\"", "POINT" },
      { "say", "Just put a clear red sightline on %t so nobody loses track in the scuffle.", "POINT" },
      { "emote", "keeps a steady, supportive gaze on %t beneath the glowing mark. \"Ready to follow everyone's lead on %t.\"", "POINT" },
    },
  })

  appendRaceVoices("HUNTER", "feign", "Human", {
    honorable = {
      { "emote", "collapses cleanly onto the floor in a textbook Stormwind ranger decoy drop. \"Tactical stillness -- let the foe look elsewhere while the line resets.\"", nil },
      { "say", "A disciplined woodsman knows when to drop flat and let a charging beast rush right past.", nil },
      { "emote", "lies utterly motionless with calm frontier restraint. \"Holding still until threat shifts cleanly back to the vanguard.\"", nil },
    },
    boisterous = {
      { "emote", "flops dramatically sprawled onto the floor with one eye slyly cracked open. \"AUGH! Tell Goldshire I died heroically -- ha, fooled them clean!\"", nil },
      { "say", "Nothing beats the classic Elwynn possum-flop when a giant brute turns your way!", nil },
      { "emote", "hits the deck in a grand theatrical tumble and freezes dead still. \"Nothing to see here, big ugly -- just a very convincing rug!\"", nil },
    },
    mystic = {
      { "emote", "stills heartbeat and breath in one seamless motion, folding motionless against the stone. \"To the frantic hunter, stillness looks indistinguishable from the grave.\"", nil },
      { "say", "Become empty dust for one heartbeat, and fury passes harmlessly overhead.", nil },
      { "emote", "sinks silently flat to the floor without disturbing a pebble. \"Gone from sight, present in stillness.\"", nil },
    },
    spiritual = {
      { "emote", "drops peacefully flat in quiet stillness so danger passes without needless harm. \"Patience and humility save lives when brute clamor cannot.\"", nil },
      { "say", "Resting quiet on the ground for one moment -- let the storm pass over cleanly.", nil },
      { "emote", "lies serene and motionless, waiting calmly for the vanguard to reclaim attention. \"Stillness in the middle of turmoil.\"", nil },
    },
    cunning = {
      { "emote", "hits the floor smoothly with textbook fake-collapse timing. \"Cheapest repair-bill insurance in Stormwind -- zero scratches, zero threat!\"", nil },
      { "say", "Play dead for three seconds, let the tank grab it back, collect full loot. Easy math.", nil },
      { "emote", "freezes flat with a hidden smirk while foes stomp right past. \"Works every single time.\"", nil },
    },
    grim = {
      { "emote", "drops dead-flat onto cold stone without a sound. \"Dropping threat. Do not heal a decoy.\"", nil },
      { "say", "Duskwood lesson: live rangers fake a fall; proud ones fill graves.", nil },
      { "emote", "lies rigid and silent until the threat peels away. \"Threat dumped.\"", nil },
    },
    jovial = {
      { "emote", "tumbles down onto the floor with theatrical flair and freezes like a statue. \"Oh no, you got me -- psyche! Best parlor trick from Lakeshire to Westfall!\"", nil },
      { "say", "Quick floor nap! Wake me when the big nasty stops staring my way!", nil },
      { "emote", "sprawls cheerfully flat and peeks sideways with a silent grin. \"Ten out of ten acting -- fooled them completely!\"", nil },
    },
    explorer = {
      { "emote", "executes a clean Redridge predator-evasion drop straight onto the floor. \"Classic backcountry survival trick -- big beasts ignore motionless quarry!\"", nil },
      { "say", "Tested this exact possum-drop against Stranglethorn tigers -- works like magic!", nil },
      { "emote", "holds motionless against the stone with practiced wilderness poise. \"Threat shed cleanly -- textbook evasion!\"", nil },
    },
    refined = {
      { "emote", "reclines swiftly and impeccably onto the stone in a most convincing swoon. \"A calculated theatrical collapse -- far more dignified than an actual wound.\"", nil },
      { "say", "Pray disregard my brief recumbency; merely persuading an uncouth brute to look elsewhere.", nil },
      { "emote", "lies utterly composed in flawless feigned repose. \"Threat gracefully redirected.\"", nil },
    },
    eccentric = {
      { "emote", "plops straight down flat like a dropped sack of Elwynn turnips and freezes solid. \"Beep! Turnip mode activated -- totally not a delicious ranger lying right here!\"", nil },
      { "say", "Shhh! I am pretending to be decorative flagstones until that scary thing walks away!", nil },
      { "emote", "stiffens comically flat with both eyes squeezed tightly shut. \"Oscar-worthy fake fainting right here!\"", nil },
    },
    zealous = {
      { "emote", "drops flat in crisp tactical discipline so the enemy's fury shatters upon the frontline. \"Strategic stillness -- then I rise and strike twice as hard for Stormwind!\"", nil },
      { "say", "Yield one heartbeat to outwit the foe, then shatter them in the Alliance's name!", nil },
      { "emote", "holds iron-still on the floor, coiled to spring right back up. \"Threat broken -- preparing counter-volley!\"", nil },
    },
    grizzled = {
      { "emote", "hits the dirt hard and goes completely limp like a seasoned Redridge scout. \"Dropping threat. Keep swinging, tank -- I am fine.\"", nil },
      { "say", "Ain't prideful enough to eat a cleave when dropping flat dumps aggro clean.", nil },
      { "emote", "lies dead still for three beats with veteran discipline. \"Worked again. Never gets old.\"", nil },
    },
    humble = {
      { "emote", "quietly drops flat onto the floor to let the threat pass harmlessly by. \"Sorry for the sudden flop -- just trying not to give our healers extra work!\"", nil },
      { "say", "Playing quiet for a second so the big brute goes right back to our sturdy frontline.", nil },
      { "emote", "rests motionless and calm until the danger turns away. \"All right -- all clear in a moment.\"", nil },
    },
  })

  appendRaceVoices("HUNTER", "revive", "Human", {
    honorable = {
      { "emote", "drops to one knee beside a loyal hound as warm golden hunter-mending gathers. \"Up again, faithful companion -- a ranger of Stormwind never leaves a partner behind!\"", "KNEEL" },
      { "say", "Stand strong beside me once more, steadfast friend -- our watch is not over.", "BOW" },
      { "emote", "rests a steady hand over a battered companion while soothing light restores its vigor. \"Loyal in battle, honored in recovery.\"", "KNEEL" },
    },
    boisterous = {
      { "emote", "drops heavily to a knee, calling a lively Elwynn whistle as bright mending sparks lift. \"UP YOU GET, CHAMP! Best hunting buddy in Stormwind does not nap on the job!\"", "KNEEL" },
      { "say", "Shake off that knock, pal -- double jerky rations waiting back in Goldshire!", "BOW" },
      { "emote", "grins huge as warm golden sparks bring a loyal beast bounding back up. \"That is the spirit -- back in the scrap!\"", "KNEEL" },
    },
    mystic = {
      { "emote", "sinks silently to one knee and weaves calm green-gold vitality into a fallen beast. \"The bond between ranger and companion does not break so lightly; breathe again.\"", "KNEEL" },
      { "say", "Hear the quiet whistle across the veil, loyal spirit, and return to my side.", "BOW" },
      { "emote", "murmurs an old Arathi woodsman call while soft amber light knits broken strength. \"Restored to stride and instinct.\"", "KNEEL" },
    },
    spiritual = {
      { "emote", "lowers gently to both knees with warm compassion as gentle golden Light mends a fallen companion. \"Blessings of grace upon you, dear beast -- rise whole and unharmed.\"", "KNEEL" },
      { "say", "Thank you for standing so bravely beside us; let warm light restore every bit of your vigor.", "BOW" },
      { "emote", "offers quiet gratitude while soothing radiance lifts a loyal friend back upright. \"Safe and whole once more.\"", "KNEEL" },
    },
    cunning = {
      { "emote", "crouches briskly and channels crisp revival magic into a downed beast. \"Back on your paws, partner -- you are the best bargain bodyguard in all of Elwynn!\"", "KNEEL" },
      { "say", "Up you get -- somebody has to keep those teeth off my cloak, and you do it cheapest.", "BOW" },
      { "emote", "snaps a sharp whistle as golden mending clicks a trusty beast back into action. \"Patched up and back on payroll.\"", "KNEEL" },
    },
    grim = {
      { "emote", "sets one knee on cold stone and channels tight, steady revival craft. \"Up, hound. We are not done here.\"", "KNEEL" },
      { "say", "Duskwood beasts take worse knocks and keep prowling. Get back on your paws.", "BOW" },
      { "emote", "steadies a loyal companion's return with flinty, silent care. \"Standing. Hold the flank.\"", "KNEEL" },
    },
    jovial = {
      { "emote", "drops cheerfully onto a knee as bright amber sparkles tickle a fallen pet awake. \"Rise and shine, fuzzball! Promise I have prime Lakeshire treats in my pack!\"", "KNEEL" },
      { "say", "Whoa, rough tumble there, buddy -- shake it off and let us show them who is boss!", "BOW" },
      { "emote", "beams warmly while warm light pops a loyal companion right back onto four paws. \"Good as new and twice as eager!\"", "KNEEL" },
    },
    explorer = {
      { "emote", "drops to a knee and applies crisp Redridge field-revival craft. \"Hang tight, trail-partner -- patching you right back into expedition shape!\"", "KNEEL" },
      { "say", "No human ranger finishes a survey without their trusty four-legged scout upright!", "BOW" },
      { "emote", "guides vibrant green-gold vitality cleanly into a loyal companion. \"Back on four paws -- ready to track again!\"", "KNEEL" },
    },
    refined = {
      { "emote", "descends gracefully to one knee while luminous amber care restores a prized companion. \"Come now, noble hound -- let us restore that immaculate Stromgarde bearing.\"", "KNEEL" },
      { "say", "Back on your paws with quiet poise, faithful partner; a rough knock need not linger.", "BOW" },
      { "emote", "completes a serene revival weave with dignified affection. \"Restored and admirably steady.\"", "KNEEL" },
    },
    eccentric = {
      { "emote", "plops onto a knee and coos a funny Elwynn whistle as fizzy gold sparkles pop awake. \"Boop on the snoot, splash of ranger magic -- hop right back up, trusty fuzz-pal!\"", "KNEEL" },
      { "say", "All fixed! Zero dented whiskers and extra bounce restored to every paw!", "BOW" },
      { "emote", "giggles softly as a loyal beast shakes off bright amber sparks. \"Back in full zoom-shape!\"", "KNEEL" },
    },
    zealous = {
      { "emote", "drops firmly to one knee as blazing golden restoration lifts a loyal companion. \"Rise again, faithful beast -- Stormwind's hunt marches unbroken!\"", "KNEEL" },
      { "say", "No foe keeps a true Alliance companion down! Stand fierce beside me once more!", "BOW" },
      { "emote", "channels fierce, warm devotion until a trusty partner surges back upright. \"Restored for the vanguard!\"", "KNEEL" },
    },
    grizzled = {
      { "emote", "drops a stiff knee and works rough, practiced revival craft over a fallen hound. \"Come on, old pal. Shake the dust off and climb back up.\"", "KNEEL" },
      { "say", "Pulled you through tougher scraps out in Westfall. On your paws now.", "BOW" },
      { "emote", "gives a quiet, relieved pat as steady mending sets a partner upright. \"That's it. Stay close.\"", "KNEEL" },
    },
    humble = {
      { "emote", "sinks gently onto a knee with tender care as warm mending light lifts a loyal friend. \"So sorry you took that hit, dear companion -- let me help you back up gently.\"", "KNEEL" },
      { "say", "Take a quiet second to catch your footing, faithful friend -- I have extra treats waiting.", "BOW" },
      { "emote", "offers a soft, grateful smile as gentle amber light restores a trusty beast. \"Glad to see you upright again.\"", "KNEEL" },
    },
  })
end

-- ========================================== 2A. Human SHARED (9 keys x 13v) ==
do
  appendSharedRace("Human", {
    group = {
      honorable = {
        { "say", "By Stormwind's oath and the Lion banner, I stand ready to join this company!", "SALUTE" },
        { "emote", "draws tall beside %t with steady Stormwind poise. \"Your flank is mine to guard, ally -- lead with honor.\"", "NOD" },
      },
      boisterous = {
        { "say", "Room for one loud citizen of Elwynn?! Count me all in -- let us pack this squad!", "CHEER" },
        { "emote", "grins huge and claps a broad shoulder near %t. \"Now THIS looks like a proper Stormwind crew!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Northshire's old bell tolls when worthy paths converge -- I step willingly into your circle.", "BOW" },
        { "emote", "meets %t's gaze with calm, measured serenity. \"Our roads weave together cleanly today.\"", "NOD" },
      },
      spiritual = {
        { "say", "The Light binds strangers into steadfast fellowship -- glad to stand among you all.", "BOW" },
        { "emote", "inclines a warm brow toward %t. \"May grace steady every step we share in this party.\"", "WAVE" },
      },
      cunning = {
        { "say", "Solid lineup, tidy odds, and Stormwind grit -- count me in before the good spots fill.", "CHUCKLE" },
        { "emote", "sizes up %t with a sharp, approving smirk. \"Smart crew. Let us turn this venture into profit.\"", "NOD" },
      },
      grim = {
        { "say", "Lordaeron taught us that lone stragglers perish. I fall in with the line.", "NOD" },
        { "emote", "locks steady grey eyes with %t. \"Standing beside you. Hold formation.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Save a spot for a cheerful soul from Goldshire! Nothing beats traveling in lively company!", "WAVE" },
        { "emote", "beams brightly at %t with warm Elwynn mirth. \"Always glad to team up with fine folk like you!\"", "CHEER" },
      },
      explorer = {
        { "say", "A fresh expedition crew! From Westfall to Arathi, every trail goes better with partners!", "WAVE" },
        { "emote", "checks a leather trail-satchel eagerly beside %t. \"Ready to chart whatever awaits us ahead!\"", "POINT" },
      },
      refined = {
        { "say", "It is a distinct pleasure to lend Stormwind poise to such a capable company.", "BOW" },
        { "emote", "inclines the chin gracefully toward %t. \"At your disposal -- let us conduct this venture impeccably.\"", "NOD" },
      },
      eccentric = {
        { "say", "Oh, splendid! A proper adventuring roster -- I brought snacks, chalk, and wild theories!", "CHEER" },
        { "emote", "hops brightly onto tiptoe beside %t. \"Teamwork makes the oddest plans work twice as fast!\"", "WAVE" },
      },
      zealous = {
        { "say", "Shoulder to shoulder beneath the Lion banner! Together we sweep every threat aside!", "SALUTE" },
        { "emote", "lifts a blazing gaze beside %t. \"United for Stormwind and the Alliance -- forward!\"", "ROAR" },
      },
      grizzled = {
        { "say", "Seen plenty of patrols fall apart; this one looks sturdy enough. Count me in.", "NOD" },
        { "emote", "gives %t a crisp veteran look-over. \"I will watch the rear. Keep your eyes front.\"", "SALUTE" },
      },
      humble = {
        { "say", "Thank you for making space for me -- glad to pitch in however I can help.", "BOW" },
        { "emote", "offers %t a gentle, encouraging smile. \"Happy to walk alongside you on this journey.\"", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand firm for Stormwind and the Alliance! Hold the line and strike true!", "SALUTE" },
        { "emote", "squares proud shoulders facing %t. \"Face the Lion banner squarely -- we yield nothing!\"", "POINT" },
      },
      boisterous = {
        { "say", "NOW we are talking! Show these troublemakers how Elwynn settles a brawl!", "ROAR" },
        { "emote", "grins fiercely straight at %t. \"Step right up -- Stormwind grit coming straight down the middle!\"", "CHEER" },
      },
      mystic = {
        { "say", "Every clash reveals who stayed calm before the first blow. Hold your center.", "NOD" },
        { "emote", "fixes quiet, unblinking eyes upon %t. \"Your noise betrays your balance already.\"", "POINT" },
      },
      spiritual = {
        { "say", "By the Light's steadfast grace, stand courageous and defend every innocent soul!", "SALUTE" },
        { "emote", "lifts a serene, resolute gaze toward %t. \"May righteousness turn your malice aside!\"", "NOD" },
      },
      cunning = {
        { "say", "Watch their angles, drop the casters first, and let Stormwind wits win clean!", "CHUCKLE" },
        { "emote", "measures %t with a cool, calculating smirk. \"Predictable stance -- this ends quickly.\"", "POINT" },
      },
      grim = {
        { "say", "Enough talk. Hit hard and keep moving until nothing stirs.", "NOD" },
        { "emote", "stares coldly across at %t with stark resolve. \"Duskwood bred tougher beasts than you.\"", "POINT" },
      },
      jovial = {
        { "say", "Lively scrap ahead! Keep smiling, watch your footing, and give them an Elwynn welcome!", "CHEER" },
        { "emote", "winks brightly across at %t. \"Hope you stretched properly -- Stormwind folk fight all day!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Hostiles sighted ahead! Keep lanes clean and read their moves fast!", "POINT" },
        { "emote", "drops into keen Redridge frontier focus facing %t. \"New challenger logged -- engage cleanly!\"", "SALUTE" },
      },
      refined = {
        { "say", "Pray maintain crisp Stromgarde form -- disorderly brawling is beneath us.", "NOD" },
        { "emote", "regards %t with icy royal composure. \"How uncouth. Let us conclude this swiftly.\"", "POINT" },
      },
      eccentric = {
        { "say", "Oh boy, combat time! Watch closely -- I have three bold tricks and zero hesitation!", "CHEER" },
        { "emote", "bounces eagerly toward %t with a gleaming grin. \"Pop quiz: how fast can you dodge?!\"", "LAUGH" },
      },
      zealous = {
        { "say", "FOR STORMWIND! FOR THE ALLIANCE! Shatter every enemy before our vanguard!", "ROAR" },
        { "emote", "fixes blazing eyes upon %t with fierce devotion. \"By the Light and the Crown, fall!\"", "POINT" },
      },
      grizzled = {
        { "say", "Keep tight, focus fire, and save the speeches for after they drop.", "NOD" },
        { "emote", "levels a weathered glare at %t. \"Seen worse in Arathi. Come on then.\"", "POINT" },
      },
      humble = {
        { "say", "Stay safe everyone -- I will do my steady best to hold our side together!", "NOD" },
        { "emote", "braces calmly opposite %t. \"Wish this could end peacefully, yet I will not step aside.\"", "SALUTE" },
      },
    },
    wish = {
      honorable = {
        { "say", "May the Light reward honest courage with worthy fortune for every ally here!", "SALUTE" },
        { "emote", "inclines the brow warmly toward %t. \"Fair fortune and high honors upon your next roll!\"", "BOW" },
      },
      boisterous = {
        { "say", "COME ON, STORMWIND LUCK! Drop something shiny enough to dazzle the whole Trade District!", "CHEER" },
        { "emote", "grins huge and nudges %t's shoulder. \"Calling a massive winning roll for you right now!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Fortune answers quiet patience far oftener than frantic clamor -- watch the omen turn.", "NOD" },
        { "emote", "gazes calmly toward %t with serene foresight. \"A favorable tide gathers quietly around your name.\"", "BOW" },
      },
      spiritual = {
        { "say", "May the Light smile kindly upon our efforts and bless this company with fair spoils.", "BOW" },
        { "emote", "offers a warm, hopeful glance toward %t. \"Praying bright grace crowns your hopes today.\"", "NOD" },
      },
      cunning = {
        { "say", "Here is hoping the treasure weighs heavier than Stormwind's tax ledger!", "CHUCKLE" },
        { "emote", "winks slyly toward %t. \"May the odds tilt squarely into your pocket this round.\"", "NOD" },
      },
      grim = {
        { "say", "Hard work rarely pays fair -- still, here is hoping the drop proves worth the scars.", "NOD" },
        { "emote", "gives %t a brief, earnest look. \"May fortune hold steadier for you than it did in Lordaeron.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Spirits bright and hopes high for shiny treasure and huge numbers all around!", "CHEER" },
        { "emote", "beams brightly at %t. \"Wishing you pure Goldshire festival luck on that drop!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every expedition dreams of that rare relic -- let today be our lucky discovery!", "CHEER" },
        { "emote", "eyes the path ahead eagerly beside %t. \"Hoping you snag a trophy worthy of Stromgarde's vaults!\"", "POINT" },
      },
      refined = {
        { "say", "May impeccable fortune reward our refined diligence with something truly exquisite.", "BOW" },
        { "emote", "inclines a poised chin toward %t. \"Wishing you the very finest outcome, comrade.\"", "NOD" },
      },
      eccentric = {
        { "say", "Sending triple sparkly Elwynn wishing-vibes straight at the treasure chest right now!", "CHEER" },
        { "emote", "wiggles eyebrows enthusiastically at %t. \"If lucky thoughts weighed coin, you would win twice!\"", "LAUGH" },
      },
      zealous = {
        { "say", "May the Light crown the Alliance's righteous labor with glorious spoils!", "SALUTE" },
        { "emote", "lifts a ringing gaze toward %t. \"Triumph and grand fortune attend your cause!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Never relied on luck alone, yet a decent drop sure softens sore knees.", "NOD" },
        { "emote", "gives %t a gruff, friendly tilt of the chin. \"Hope you pull the prize this time.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Wishing warm fortune for everyone here -- glad just to share the ride together.", "BOW" },
        { "emote", "smiles softly toward %t. \"Really hoping the exact treasure you want turns up today.\"", "WAVE" },
      },
    },
    allgood = {
      honorable = {
        { "say", "No harm done -- among Stormwind's folk, an honest word settles every slip cleanly.", "NOD" },
        { "emote", "meets %t's eyes with calm Alliance courtesy. \"Peace between us, ally; let us press forward together.\"", "BOW" },
      },
      boisterous = {
        { "say", "Pfft, forget it! Even the Stormwind Guard trips over a barrel once a week!", "LAUGH" },
        { "emote", "beams wide across at %t. \"All clear, pal -- shake it off and keep rolling!\"", "CHEER" },
      },
      mystic = {
        { "say", "Small ripples vanish swiftly on calm water; nothing of value was bruised.", "NOD" },
        { "emote", "offers %t a tranquil inclination of the head. \"All remains in harmony -- carry zero regret.\"", "BOW" },
      },
      spiritual = {
        { "say", "The Light teaches swift forgiveness and gentle patience -- truly, all is well.", "BOW" },
        { "emote", "smiles serenely toward %t. \"Peace upon your heart -- think nothing further of it.\"", "NOD" },
      },
      cunning = {
        { "say", "Cost us zero gold and taught us a tidy lesson -- call that square and move on.", "CHUCKLE" },
        { "emote", "gives %t a wry, relaxed wink. \"No ledger entry needed. We are completely even.\"", "NOD" },
      },
      grim = {
        { "say", "Still upright, still moving. That makes it settled.", "NOD" },
        { "emote", "gives %t a flat, steady look. \"We have survived far worse. Forget it.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Not a single worry! Goldshire folk laugh off bumps twice that size before noon!", "CHUCKLE" },
        { "emote", "grins warmly toward %t. \"All good, friend -- zero fuss and plenty of road left!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every real expedition hits a rough stone or two -- shrug it off and keep charting!", "NOD" },
        { "emote", "flashes an upbeat trail-grin at %t. \"No harm logged -- onward to better ground!\"", "WAVE" },
      },
      refined = {
        { "say", "Pray trouble yourself no further; a minor slip scarcely merits a second thought.", "BOW" },
        { "emote", "inclines the brow politely toward %t. \"Entirely forgiven and gracefully forgotten.\"", "NOD" },
      },
      eccentric = {
        { "say", "Hah! A tiny wobble just proves we are improvising with real Stormwind flair!", "LAUGH" },
        { "emote", "bounces cheerily near %t. \"Zero stress! Half my best discoveries started as a silly stumble!\"", "WAVE" },
      },
      zealous = {
        { "say", "Minor setbacks cannot slow the Alliance! Eyes forward -- all is right between us!", "SALUTE" },
        { "emote", "locks proud, encouraging eyes with %t. \"Stand strong -- nothing dims our resolve!\"", "NOD" },
      },
      grizzled = {
        { "say", "Nobody died and nothing broke. That counts as smooth in my book.", "NOD" },
        { "emote", "gives %t a gruff, reassuring nod of the chin. \"Water under Redridge Bridge. Carry on.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Please do not fret for even a heartbeat -- we all slip now and then.", "BOW" },
        { "emote", "offers %t a kind, gentle smile. \"Truly, all is completely fine -- glad you are here.\"", "WAVE" },
      },
    },
    joke = {
      honorable = {
        { "say", "A Stormwind guard bade me halt and state my business. I said I had none. We have both been standing there since Winter Veil.", "CHUCKLE" },
        { "emote", "regards %t with grave dignity. \"I wrote your name in the Cathedral's book of heroes, {pal}. They have asked me to stop bringing a pencil.\"", "LAUGH" },
      },
      boisterous = {
        { "say", "What did the Goldshire baker yell at the kobold? YOU NO TAKE CROISSANT!", "LAUGH" },
        { "emote", "grins huge across at %t. \"They put up a statue of you in Stormwind, {pal}! It fell over! It is the most accurate statue in the WHOLE CITY!\"", "LAUGH" },
      },
      mystic = {
        { "say", "A Northshire novice asked me to read the omens in the soup. I saw doom, despair and a carrot. It was the carrot that worried me.", "CHUCKLE" },
        { "emote", "studies %t through half-closed eyes. \"You will soon meet a tall, dark stranger, {pal}. It is a crocolisk. It is standing up.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "The bishop told me that confession lightens the soul. I confessed for two hours. Now the bishop needs somebody to talk to.", "LAUGH" },
        { "emote", "offers %t a saintly smile. \"I prayed for you in the Cathedral, {pal}. The choir stopped singing to ask what you had done.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "How do you spot a Stormwind tax collector? Tell a joke. They will count the laughs and take a third.", "CHUCKLE" },
        { "emote", "smiles at %t like a freshly counted coin. \"I know somebody in Old Town who can make you disappear, {pal}. You only asked for a haircut, I know.\"", "LAUGH" },
      },
      grim = {
        { "say", "Nobody in Darkshire tells ghost stories. The ghosts kept interrupting to correct them.", "CHUCKLE" },
        { "emote", "looks %t over without much hope. \"The Night Watch is hiring, {pal}. The Night Watch is always hiring. It is best not to ask why.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Why did the sheep cross Elwynn? Ask the mage! Five minutes ago it was the mayor!", "LAUGH" },
        { "emote", "beams merrily at %t. \"I told a gnoll you were my bodyguard, {pal}! It fell over laughing! I got clean away!\"", "LAUGH" },
      },
      explorer = {
        { "say", "I drew a map of Westfall while a harvest golem was chasing me! It is one very long, very wobbly line!", "LAUGH" },
        { "emote", "shows %t a page of hasty scribbles. \"My field notes on Redridge gnolls, {pal}! Page one says friendly! The gnolls ate page two!\"", "LAUGH" },
      },
      refined = {
        { "say", "A Stromgarde noble never admits that the castle is a ruin. One says that it has excellent ventilation.", "CHUCKLE" },
        { "emote", "inclines a poised brow toward %t. \"You must come to supper in Stormwind, {pal}. We have been so short of amusement since the jester resigned.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "I taught a Westfall chicken algebra! Now it lays square eggs and will not look me in the eye!", "LAUGH" },
        { "emote", "tugs at %t with tremendous urgency. \"The fountain in Stormwind WINKED at me, %t! Twice! Once is manners! Twice is a PLOT!\"", "LAUGH" },
      },
      zealous = {
        { "say", "I polished the Lion of Stormwind until it SHONE! It was a house cat! IT SHINES NONETHELESS!", "LAUGH" },
        { "emote", "stares at %t with burning devotion. \"I told the whole Cathedral of your deeds, {pal}! They WEPT! They wept and BOLTED THE DOORS!\"", "LAUGH" },
      },
      grizzled = {
        { "say", "Old Stromgarde barracks wisdom: never trust a stew that stirs back.", "CHUCKLE" },
        { "emote", "gives %t a scarred, lopsided look. \"Stormwind drilled me for nine years, {pal}. First day in Westfall, I lost to a chicken.\"", "LAUGH" },
      },
      humble = {
        { "say", "My family has farmed turnips in Westfall for nine generations. We keep hoping something else will come up.", "CHUCKLE" },
        { "emote", "smiles shyly at %t. \"I nearly met the king once, {pal}! I met the door. The king was behind it. It was a very nice door.\"", "CHUCKLE" },
      },
    },
    death = {
      honorable = {
        { "say", "Stormwind's oath holds to the final hour -- carry the Lion banner onward.", "SALUTE" },
        { "emote", "lowers a steady gaze toward %t as strength fades. \"Hold the line for Elwynn and the Alliance, %t.\"", "BOW" },
      },
      boisterous = {
        { "say", "WHOA -- that hit packed a wallop! Tell Goldshire I went down loud!", "KNEEL" },
        { "emote", "slumps dramatically near %t with stubborn grit. \"Do not let them gloat over my fall, %t!\"", "NOD" },
      },
      mystic = {
        { "say", "Silence claims the candle at last -- let the quiet hush endure.", "BOW" },
        { "emote", "lets calm eyes close peacefully beside %t. \"Only a brief veil separates our paths, %t.\"", "KNEEL" },
      },
      spiritual = {
        { "say", "Into the Light's serene keeping I commend this spirit.", "BOW" },
        { "emote", "offers one quiet, peaceful glance toward %t. \"May grace shelter you through the storm, %t.\"", "KNEEL" },
      },
      cunning = {
        { "say", "Well, that ruined a perfectly tidy budget -- expensive floor inspection.", "KNEEL" },
        { "emote", "gives %t a dry final wink as vision dims. \"Collect the spoils before anyone else claims them, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Cold stone at last. Finish them cleanly.", "KNEEL" },
        { "emote", "fixes one stark, unyielding look toward %t. \"Do not join me on this floor, %t.\"", "NOD" },
      },
      jovial = {
        { "say", "Ouch! Tell the Lakeshire elders the pavement won this round!", "KNEEL" },
        { "emote", "topples onto the stone beside %t with wry good humor. \"Keep the party rolling without me for a minute, %t!\"", "NOD" },
      },
      explorer = {
        { "say", "Note for the expedition journal: avoid whatever just flattened me!", "KNEEL" },
        { "emote", "drops to the floor beside %t, eyes dimming. \"Mark this hazard on the map for the next patrol, %t.\"", "NOD" },
      },
      refined = {
        { "say", "How dreadfully undignified -- collapsing upon unpolished stone.", "BOW" },
        { "emote", "sinks gracefully downward near %t with crisp Stromgarde poise. \"Pray avenge this slight cleanly, %t.\"", "KNEEL" },
      },
      eccentric = {
        { "say", "Whoa, dizzy ceiling! Turns out gravity won that debate decisively!", "KNEEL" },
        { "emote", "flops dramatically beside %t with wide eyes. \"Tell Stormwind my final experiment was very loud, %t!\"", "NOD" },
      },
      zealous = {
        { "say", "For Stormwind and the Light -- strike them down in my name!", "SALUTE" },
        { "emote", "drops hard to one knee facing %t with fierce pride. \"Carry the Alliance's fury forward, %t!\"", "KNEEL" },
      },
      grizzled = {
        { "say", "Rough blow. Finish the pull and keep your heads down.", "KNEEL" },
        { "emote", "hits the stone hard beside %t without complaint. \"Watch that cleave next round, %t.\"", "NOD" },
      },
      humble = {
        { "say", "Sorry to slip away early -- please stay safe out there, everyone.", "BOW" },
        { "emote", "sinks gently downward near %t. \"Forgive the trouble, %t -- keep yourself unharmed.\"", "KNEEL" },
      },
    },
    welcome = {
      honorable = {
        { "say", "Be warmly welcomed beneath Stormwind's banner -- honor binds every ally who steps forward!", "BOW" },
        { "emote", "draws proud and straight before %t. \"Welcome to our fellowship, %t -- stand tall among friends!\"", "SALUTE" },
      },
      boisterous = {
        { "say", "HUZZAH! Fresh faces! Pull up beside us -- Stormwind throws the loudest welcomes in the kingdom!", "CHEER" },
        { "emote", "beams huge across at %t. \"Welcome aboard, %t! Ready for grand adventures and louder stories?!\"", "APPLAUD" },
      },
      mystic = {
        { "say", "Well met inside our circle -- every new voice enriches the quiet harmony of the realm.", "BOW" },
        { "emote", "inclines a serene brow toward %t. \"Your arrival was well timed, %t -- step comfortably into our midst.\"", "NOD" },
      },
      spiritual = {
        { "say", "The Light welcomes every sincere heart into fellowship -- peace and joy upon your arrival!", "BOW" },
        { "emote", "offers warm, radiant hospitality toward %t. \"Blessed to greet you here, %t -- walk in kind company.\"", "WAVE" },
      },
      cunning = {
        { "say", "Welcome in -- sharpest company this side of the Trade District, and zero membership tax!", "CHUCKLE" },
        { "emote", "sizes up %t with an approving smirk. \"Glad you signed on, %t -- smart folk recognize winning teams early.\"", "NOD" },
      },
      grim = {
        { "say", "Good to see another sturdy ally join the line. Stormwind needs every one.", "NOD" },
        { "emote", "gives %t a brief, steady look of respect. \"Welcome, %t. Watch our flank and we watch yours.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Welcome, welcome! Warm smiles, fine tales, and pure Elwynn cheer for every newcomer!", "WAVE" },
        { "emote", "grins brightly across at %t. \"So glad you dropped in, %t -- the company just got twice as lively!\"", "CHEER" },
      },
      explorer = {
        { "say", "Welcome to the expedition! Plenty of uncharted roads from Arathi to Stranglethorn left to share!", "WAVE" },
        { "emote", "brightens eagerly greeting %t. \"Always thrilling adding a sharp Stormwind trail-partner like you, %t!\"", "APPLAUD" },
      },
      refined = {
        { "say", "Allow me to extend Stormwind's most gracious hospitality upon your arrival.", "BOW" },
        { "emote", "inclines the chin with impeccable Stromgarde courtesy toward %t. \"A true privilege welcoming you, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "OH, HOORAY! A brand-new teammate! Wait until you see how wonderfully odd our adventures get!", "CHEER" },
        { "emote", "bounces merrily welcoming %t. \"Welcome, %t! Pick your favorite marching song right away!\"", "WAVE" },
      },
      zealous = {
        { "say", "Stand proud, newcomer! Beneath the Lion banner, unity turns every trial into triumph!", "SALUTE" },
        { "emote", "lifts a bold, ringing greeting toward %t. \"Welcome to the Alliance's finest ranks, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Welcome in. Keep your gear mended, listen sharp, and you will fit right in.", "NOD" },
        { "emote", "gives %t a gruff, approving tilt of the chin. \"Glad to have you along, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "So warm and lovely to welcome a new friend -- please make yourself right at home!", "BOW" },
        { "emote", "smiles gently across at %t. \"Truly glad you are with us, %t -- ask anytime if you need anything.\"", "WAVE" },
      },
    },
    recruit = {
      honorable = {
        { "say", "Fantasy Force stands by Stormwind's finest ideals: loyalty, fair craft, and steadfast comradeship!", "SALUTE" },
        { "emote", "meets %t's eyes with noble sincerity. \"Will you stand beneath Fantasy Force's banner alongside us, %t?\"", "BOW" },
      },
      boisterous = {
        { "say", "HEY ALLIANCE! Fantasy Force wants bold heroes, hearty laughs, and stout hearts -- step right up!", "CHEER" },
        { "emote", "calls enthusiastically across to %t. \"Come join Fantasy Force, %t -- finest crew between Elwynn and Arathi!\"", "WAVE" },
      },
      mystic = {
        { "say", "Those who seek worthy fellowship find steady shelter beneath Fantasy Force's lantern.", "BOW" },
        { "emote", "regards %t with calm, thoughtful clarity. \"Our circle holds an open place for you, %t, should you wish it.\"", "NOD" },
      },
      spiritual = {
        { "say", "Fantasy Force welcomes kind hearts who lift one another up in the Light's fellowship!", "WAVE" },
        { "emote", "smiles warmly toward %t. \"Come walk in gracious company with Fantasy Force, %t.\"", "BOW" },
      },
      cunning = {
        { "say", "Smart adventurers join Fantasy Force: reliable crews, sharp crafters, and zero foolish drama!", "CHUCKLE" },
        { "emote", "winks sharply at %t. \"Best guild bargain in Stormwind, %t -- come check out Fantasy Force.\"", "POINT" },
      },
      grim = {
        { "say", "Lone travelers vanish in dark halls. Fantasy Force watches its own and holds the line.", "NOD" },
        { "emote", "locks steady grey eyes with %t. \"Need dependable allies who never bolt, %t? Ask about Fantasy Force.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Looking for warm company, brisk delves, and real Goldshire cheer? Fantasy Force is calling!", "WAVE" },
        { "emote", "grins brightly across at %t. \"Jump into Fantasy Force with us, %t -- the jokes alone are worth it!\"", "CHEER" },
      },
      explorer = {
        { "say", "Fantasy Force charts every dungeon and frontier from Westfall to Blackrock -- come scout with us!", "POINT" },
        { "emote", "brightens enthusiastically facing %t. \"Ready for grand Stormwind frontier expeditions with Fantasy Force, %t?\"", "WAVE" },
      },
      refined = {
        { "say", "Discerning Alliance adventurers find most distinguished fellowship within Fantasy Force.", "BOW" },
        { "emote", "inclines a poised brow courteously toward %t. \"Might I interest you in Fantasy Force's company, %t?\"", "NOD" },
      },
      eccentric = {
        { "say", "Fantasy Force seeks curious minds, lively spirits, and folks who enjoy grand Azeroth mischief!", "CHEER" },
        { "emote", "bounces excitedly facing %t. \"Join Fantasy Force, %t -- we have wild quests and stellar camaraderie!\"", "WAVE" },
      },
      zealous = {
        { "say", "RALLY TO FANTASY FORCE! Stand united for Stormwind, Ironforge, Darnassus, and Gnomeregan!", "ROAR" },
        { "emote", "fixes blazing Alliance pride upon %t. \"Answer the banner of Fantasy Force, %t!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "No nonsense, steady teammates, fair shares -- that is Fantasy Force in plain words.", "NOD" },
        { "emote", "gives %t a weathered, straightforward look. \"Want a guild that actually backs you up, %t? Join Fantasy Force.\"", "SALUTE" },
      },
      humble = {
        { "say", "If you ever want warm, helpful folks to travel with, Fantasy Force always keeps the door open.", "BOW" },
        { "emote", "offers %t a gentle, welcoming smile. \"You would be warmly welcomed in Fantasy Force anytime, %t.\"", "WAVE" },
      },
    },
    lore = {
      honorable = {
        { "say", "From Arathor's first kings to Stormwind's rebuilt walls, human kingdoms endured by keeping faith with allies.", "SALUTE" },
        { "emote", "shares steady Stromgarde history with %t. \"Remember Anduin Lothar's sacrifice, %t -- unity saved our realm once and shall again.\"", "NOD" },
      },
      boisterous = {
        { "say", "HA! Folks forget Stormwind rose straight out of ashes twice and came back louder than ever!", "CHEER" },
        { "emote", "grins proudly addressing %t. \"Tell me a single kingdom in Azeroth with grit tougher than human folk, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Before the violet dome rose around Dalaran, early human scholars learned the ley-threads from quiet ancient tutors.", "NOD" },
        { "emote", "speaks softly with reflective gaze toward %t. \"Every stone of Lordaeron and Stormwind remembers the oaths whispered beside it, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "Clerics of Northshire carried compassion into the darkest wars, proving the Light outlasts every ruin.", "BOW" },
        { "emote", "inclines a reverent brow toward %t. \"The Cathedral of Light stands because humble pilgrims refused to surrender hope, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Stormwind's masons rebuilt the whole city in record time -- and the noble house dispute over their pay birthed the Defias.", "CHUCKLE" },
        { "emote", "tilts a sharp, knowing gaze at %t. \"Read the fine print of Stormwind's history, %t -- unpaid invoices start half our wars.\"", "POINT" },
      },
      grim = {
        { "say", "Lordaeron fell from within before the Scourge finished it; Stormwind remembers how swiftly trust breaks.", "NOD" },
        { "emote", "fixes quiet, weathered eyes on %t. \"Every survivor from Southshore to Darkshire carries that warning, %t.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Fun bit of Elwynn history: Goldshire started as a humble crossroads rest stop and turned into the kingdom's favorite hub!", "CHUCKLE" },
        { "emote", "beams brightly toward %t. \"Half the great ballads of Stormwind began over Westfall cider and Lakeshire fish pies, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "Ancient Arathi's Thoradin Wall once linked Stromgarde's borderlands all the way toward Hillsbrad -- remarkable stonework!", "POINT" },
        { "emote", "gestures eagerly sharing field lore with %t. \"Every ruined watchtower in Redridge and Arathi tells a chapter of the Seven Kingdoms, %t!\"", "NOD" },
      },
      refined = {
        { "say", "The Seven Kingdoms of humanity -- Stormwind, Lordaeron, Stromgarde, Kul Tiras, Dalaran, Alterac, and Gilneas -- shaped Eastern history.", "BOW" },
        { "emote", "shares crisp historical poise with %t. \"True heritage resides in honoring what endured without repeating old folly, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Did you know early Kirin Tor scholars in Dalaran argued for decades over whether conjured pies count as real pastry?!", "LAUGH" },
        { "emote", "bounces with scholarly delight beside %t. \"History is way livelier once you read the silly footnotes in Stormwind's library, %t!\"", "CHUCKLE" },
      },
      zealous = {
        { "say", "Stromgarde held the Highlands, Kul Tiras ruled the tides, and Stormwind raises the Alliance's Lion high today!", "SALUTE" },
        { "emote", "lifts a blazing gaze addressing %t. \"By the blood of Arathor and the Light of Northshire, humanity never bows to ruin, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "First War burned Stormwind flat; Second War pushed them back past Blackrock. We learned not to blink twice.", "NOD" },
        { "emote", "gives %t a weathered, steady glance. \"History is written by folk stubborn enough to outlast the smoke, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "Kings get statues in the Valley of Heroes, yet ordinary Westfall farmers and Redridge builders kept the kingdom breathing.", "BOW" },
        { "emote", "smiles gently sharing quiet lore with %t. \"Always moved by how everyday folk carried Stormwind through its hardest seasons, %t.\"", "NOD" },
      },
    },
  })
end

-- ========================================== 2B. Dwarf SHARED (9 keys x 13v) ==
do
  appendSharedRace("Dwarf", {
    group = {
      honorable = {
        { "say", "By King Magni's hall and Khaz Modan's bedrock, count a Bronzebeard ally in your ranks!", "SALUTE" },
        { "emote", "squares stout shoulders proudly beside %t. \"My clan oath stands with you, %t -- lead cleanly!\"", "NOD" },
      },
      boisterous = {
        { "say", "MAKE ROOM FOR IRONFORGE! Every proper expedition gets twice as stout with a dwarf aboard!", "CHEER" },
        { "emote", "grins hugely through a thick braided beard beside %t. \"Count me in, %t -- let us shake some stone!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Deep mountain veins draw sturdy folk together; I join your company willingly.", "BOW" },
        { "emote", "meets %t's eyes with calm Titan-warded stillness. \"Our path through the stone aligns neatly, %t.\"", "NOD" },
      },
      spiritual = {
        { "say", "May the Titans and the Light bless this fellowship -- glad to march beside you all!", "BOW" },
        { "emote", "inclines a braided brow warmly toward %t. \"Fellowship is Khaz Modan's finest treasure, %t.\"", "WAVE" },
      },
      cunning = {
        { "say", "Smart crew, fair odds, and sturdy dwarven grit -- deal me straight into the lineup.", "CHUCKLE" },
        { "emote", "sizes up %t with a sharp Kharanos smirk. \"Looks like a profitable outing, %t -- count me in.\"", "NOD" },
      },
      grim = {
        { "say", "Deep tunnels swallow loners whole. I fall in with the company.", "NOD" },
        { "emote", "locks flinty eyes with %t. \"Standing beside you, %t. Keep formation tight.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Save a spot for a cheerful mountaineer from Kharanos! Best stories happen in good company!", "WAVE" },
        { "emote", "beams brightly across at %t, beard bouncing with mirth. \"Always a treat adventuring alongside you, %t!\"", "CHEER" },
      },
      explorer = {
        { "say", "Hall of Explorers spirit! Every dig and delve goes smoother with a stout crew!", "POINT" },
        { "emote", "checks a notched survey satchel eagerly beside %t. \"Ready to chart fresh stone with you, %t!\"", "WAVE" },
      },
      refined = {
        { "say", "Ironforge's finest traditions prize steadfast company; I am pleased to join you.", "BOW" },
        { "emote", "inclines a neatly braided chin toward %t. \"At your service, %t -- let us proceed with crisp poise.\"", "NOD" },
      },
      eccentric = {
        { "say", "HOO-RAY! A proper delving squad! I packed chalk, compasses, and three mysterious cheeses!", "CHEER" },
        { "emote", "bounces merrily on stout heels beside %t. \"Watch how fast a dwarf turns a stroll into an adventure, %t!\"", "LAUGH" },
      },
      zealous = {
        { "say", "FOR KHAZ MODAN AND THE ALLIANCE! Shoulder to shoulder, nothing shifts dwarven bedrock!", "ROAR" },
        { "emote", "fixes fierce, proud eyes beside %t. \"United beneath Ironforge's anvil, %t -- forward!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "Seen shakier outfits walk out of the Wetlands. This one holds -- count me in.", "NOD" },
        { "emote", "gives %t a crisp veteran look-over. \"I will anchor the middle, %t. Stay sharp.\"", "SALUTE" },
      },
      humble = {
        { "say", "Grateful for the invite -- always happy to lend sturdy dwarven backing wherever needed.", "BOW" },
        { "emote", "offers %t a warm, modest smile beneath bushy brows. \"Glad to walk alongside you today, %t.\"", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Hold the line like Ironforge's foundations! For Khaz Modan and the Alliance!", "SALUTE" },
        { "emote", "plants a rock-steady stance facing %t. \"Come meet dwarven honor head-on, %t!\"", "POINT" },
      },
      boisterous = {
        { "say", "FINALLY, A PROPER SCRAP! Let us rattle their teeth all the way back to Dun Morogh!", "ROAR" },
        { "emote", "grins fiercely through thick braids straight at %t. \"Step up, %t -- mountain thunder coming through!\"", "CHEER" },
      },
      mystic = {
        { "say", "Granite outlasts every frantic blow; stand centered and watch their balance crack.", "NOD" },
        { "emote", "locks quiet, unblinking mountain eyes upon %t. \"Your fury breaks against calm stone, %t.\"", "POINT" },
      },
      spiritual = {
        { "say", "By the Light and the patience of our forebears, defend the weak and stand firm!", "SALUTE" },
        { "emote", "sets a calm, unyielding gaze upon %t. \"Righteous courage holds fast against you, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Low center of gravity, sharp timing, zero wasted effort -- let us fold them clean!", "CHUCKLE" },
        { "emote", "measures %t with a sly Loch Modan smirk. \"Top-heavy stance, %t -- easy pickings.\"", "POINT" },
      },
      grim = {
        { "say", "Dig in. Take the hit. Break them back.", "NOD" },
        { "emote", "levels a hard, iron-cold glare straight at %t. \"Dark Iron brutes hit harder than you, %t.\"", "POINT" },
      },
      jovial = {
        { "say", "Nothing warms up cold dwarven joints quicker than a lively tussle -- have at them!", "CHEER" },
        { "emote", "winks brightly across at %t. \"Hope your shins are padded, %t -- dwarves fight with gusto!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Hostiles ahead! Watch the terrain, hold high footing, and hit them sharp!", "POINT" },
        { "emote", "drops into brisk Hinterlands scout focus facing %t. \"Unfriendly specimen logged: %t!\"", "SALUTE" },
      },
      refined = {
        { "say", "Maintain immaculate Bronzebeard form -- uncouth brawlers fold swiftly before poise.", "NOD" },
        { "emote", "regards %t with cool Ironforge dignity. \"How tiresome, %t. Let us settle this tidily.\"", "POINT" },
      },
      eccentric = {
        { "say", "OH, BRAWL TIME! Watch my fancy footwork -- learned it dodging mountain rams in Anvilmar!", "CHEER" },
        { "emote", "bounces eagerly opposite %t with a bright grin. \"Ready for dwarven chaos, %t?!\"", "LAUGH" },
      },
      zealous = {
        { "say", "KHAZ MODAN STANDS UNBROKEN! Shatter every foe before the Alliance's might!", "ROAR" },
        { "emote", "fixes blazing eyes upon %t with fierce pride. \"By Ironforge and Aerie Peak, fall, %t!\"", "POINT" },
      },
      grizzled = {
        { "say", "Quit yammering and hit them squarely. Keep your footing on solid rock.", "NOD" },
        { "emote", "glares steadily across at %t. \"Seen uglier scraps in the Wetlands, %t. Come on.\"", "POINT" },
      },
      humble = {
        { "say", "Stay steady everyone -- I will keep my stubborn dwarven frame right between us and harm.", "NOD" },
        { "emote", "braces calmly facing %t. \"Would rather share an ale, %t, yet I will not back down.\"", "SALUTE" },
      },
    },
    wish = {
      honorable = {
        { "say", "May the mountain's favor grant honest fortune and worthy spoils to every ally here!", "SALUTE" },
        { "emote", "inclines a braided brow respectfully toward %t. \"May Khaz Modan's finest luck crown your roll, %t!\"", "BOW" },
      },
      boisterous = {
        { "say", "COME ON, IRONFORGE FORTUNE! Roll high enough to make King Magni's vault jealous!", "CHEER" },
        { "emote", "grins huge nudging near %t. \"Calling a monster prize straight into your pack, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Deep veins hide their richest gems for those who wait with calm eyes.", "NOD" },
        { "emote", "gazes serenely toward %t. \"A bright golden seam turns quietly toward your name, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "May bright grace bless our earnest labor with fair rewards for all.", "BOW" },
        { "emote", "offers %t a warm, hopeful smile. \"Praying kind fortune shines on your hopes today, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "May the treasure chest outweigh an Ironforge bullion cart and roll clean our way!", "CHUCKLE" },
        { "emote", "winks slyly across at %t. \"Hoping the numbers tilt neatly into your favor, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Stone rarely gives gifts for free -- still, here is hoping the prize earns its bruises.", "NOD" },
        { "emote", "gives %t a brief, earnest nod of the chin. \"May fortune treat you fair this round, %t.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Wishing pure Kharanos festival luck, high numbers, and gleaming treasure for everyone!", "CHEER" },
        { "emote", "beams brightly at %t, braids bobbing. \"Hope the finest drop lands straight on you, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every Explorers' League crew lives for that rare relic -- let this be the jackpot!", "CHEER" },
        { "emote", "eyes the room eagerly beside %t. \"Wishing you a genuine museum-grade find today, %t!\"", "POINT" },
      },
      refined = {
        { "say", "May discerning fortune reward our steadfast craft with treasure of impeccable quality.", "BOW" },
        { "emote", "inclines a composed brow toward %t. \"Wishing you the most splendid outcome, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Tossing lucky mountain pebbles into the air for mega-sparkly treasure odds right now!", "CHEER" },
        { "emote", "wiggles bushy eyebrows gleefully at %t. \"My lucky beard-bead is humming -- huge roll incoming, %t!\"", "LAUGH" },
      },
      zealous = {
        { "say", "May the Titans' favor and Alliance might crown our company with grand spoils!", "SALUTE" },
        { "emote", "lifts a bold, ringing call of pride toward %t. \"Glory and grand fortune upon your roll, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Never trusted dice much, yet a solid prize sure pays for mended gear.", "NOD" },
        { "emote", "gives %t a gruff, encouraging look. \"Hope you win the good bit this time, %t.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Wishing warm fortune on everyone here -- always a joy watching allies win big.", "BOW" },
        { "emote", "smiles gently toward %t. \"Really rooting for your dream prize to drop today, %t.\"", "WAVE" },
      },
    },
    allgood = {
      honorable = {
        { "say", "Think nothing of it -- among Ironforge's clans, honest company clears every bump cleanly.", "NOD" },
        { "emote", "meets %t's gaze with stout Bronzebeard warmth. \"All settled in honor, %t; onward together.\"", "BOW" },
      },
      boisterous = {
        { "say", "HAH, FORGET IT! Takes way more than a wee hiccup to rattle a dwarf of Khaz Modan!", "LAUGH" },
        { "emote", "beams wide across at %t. \"All right as mountain granite, %t -- keep rolling!\"", "CHEER" },
      },
      mystic = {
        { "say", "A loose pebble never unsettles the mountain; calm endures undisturbed.", "NOD" },
        { "emote", "offers %t a serene inclination of the head. \"All rests in balance, %t -- carry zero burden.\"", "BOW" },
      },
      spiritual = {
        { "say", "Grace and patience mend small stumbles faster than pride ever could -- all is well.", "BOW" },
        { "emote", "smiles warmly beneath thick brows toward %t. \"Peace between us, %t -- not a worry in sight.\"", "NOD" },
      },
      cunning = {
        { "say", "Zero gold lost, zero beards singed -- call that even and keep our eyes on the prize.", "CHUCKLE" },
        { "emote", "gives %t a crisp, knowing wink. \"Clean ledger, %t. Consider it completely squared.\"", "NOD" },
      },
      grim = {
        { "say", "Still standing, still breathing. Nothing to fuss over.", "NOD" },
        { "emote", "gives %t a flat, steady look. \"We have walked out of worse messes, %t. Forget it.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Not a single bother! Back in Thelsamar we laugh off spills twice as noisy before breakfast!", "CHUCKLE" },
        { "emote", "grins cheerily across at %t. \"All good, %t -- plenty of ale and adventure left ahead!\"", "WAVE" },
      },
      explorer = {
        { "say", "No real dig ever ran spotless from start to finish -- dust off and keep mapping!", "NOD" },
        { "emote", "flashes an upbeat scout-grin at %t. \"Minor trail bump logged and forgotten, %t!\"", "WAVE" },
      },
      refined = {
        { "say", "Pray concern yourself no further; a trivial misstep scarcely merits a frown.", "BOW" },
        { "emote", "inclines a neatly braided brow politely toward %t. \"Gracefully overlooked and settled, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Ooh, barely a wobble! Half the best recipes in Kharanos came from accidental spills!", "LAUGH" },
        { "emote", "bounces merrily near %t. \"Zero stress, %t -- crooked paths turn up the funniest stories!\"", "WAVE" },
      },
      zealous = {
        { "say", "Trivial stumbles cannot slow Ironforge's march! Eyes ahead -- all stands square!", "SALUTE" },
        { "emote", "locks proud, encouraging eyes with %t. \"Chin up, %t -- our cause burns bright!\"", "NOD" },
      },
      grizzled = {
        { "say", "Nobody bled and the roof stayed up. That counts as tidy work.", "NOD" },
        { "emote", "gives %t a gruff, reassuring tilt of the chin. \"No harm done, %t. Carry on.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Please do not fret a moment -- sturdy folk make mistakes and help each other onward.", "BOW" },
        { "emote", "offers %t a kind, gentle smile. \"Truly all fine here, %t -- glad you are walking with us.\"", "WAVE" },
      },
    },
    joke = {
      honorable = {
        { "say", "A Bronzebeard's word is carved in stone. That is why we take so long to answer. Somebody is still chiseling.", "CHUCKLE" },
        { "emote", "regards %t with solemn pride. \"I named a keg in your honor, {pal}. It is round, it is loud, and it was empty by noon.\"", "LAUGH" },
      },
      boisterous = {
        { "say", "How do you stop a gryphon from stealing your mutton? EAT THE MUTTON! How do you stop a dwarf? YOU DO NOT!", "LAUGH" },
        { "emote", "beams hugely across at %t. \"I told my ram you were the better climber, {pal}! It has not spoken to me since! It never spoke BEFORE, but now it MEANS it!\"", "LAUGH" },
      },
      mystic = {
        { "say", "The runes took me two centuries to decipher. They read: wet paint.", "CHUCKLE" },
        { "emote", "reads the future of %t in the foam of an ale. \"I see a great darkness, {pal}. Ah. No. That is the stout.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "I went deep beneath the mountain to hear the voice of the Titans. It said: mind your head. I did not hear it in time.", "LAUGH" },
        { "emote", "lifts a reverent mug toward %t. \"I drank to your health, {pal}. Then to your family's. Then to your ram's. I am told I also married a barrel.\"", "LAUGH" },
      },
      cunning = {
        { "say", "Never haggle with a Kharanos brewer. By the third free sample you are paying double, and apologizing.", "CHUCKLE" },
        { "emote", "appraises %t with a jeweler's squint. \"I have seen a flawed gem or two, {pal}. You are the first to walk into the display case.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "My clan has an old saying about mine shafts. Nobody knows how it ends. Nobody ever got to the end of it.", "CHUCKLE" },
        { "emote", "considers %t in flinty silence. \"I carved your headstone, {pal}. It was a slow day. I left the date blank, to be polite.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Why did the dwarf bring a ladder to the bar? Somebody said the drinks were on the house!", "LAUGH" },
        { "emote", "grins wide at %t, braids bouncing. \"My granny says you are far too thin, {pal}! Mind you, granny says that about the MOUNTAIN!\"", "LAUGH" },
      },
      explorer = {
        { "say", "What does the Explorers' League call a dig site that starts moving? Somebody else's dig site!", "LAUGH" },
        { "emote", "unrolls a soot-stained chart for %t. \"Three years we dug, {pal}, and we broke into a secret vault full of gold! It was the Ironforge bank! They were LIVID!\"", "LAUGH" },
      },
      refined = {
        { "say", "The label promised an ale aged twelve years in oak. I met the oak. It was a wardrobe.", "CHUCKLE" },
        { "emote", "considers %t over the rim of a fine mug. \"A complex character, {pal}. Rough at first, smoky in the middle, and gone before the bill arrives.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "I braided copper wire into my hair and got struck by lightning! Now I can hear Gnomeregan! They want their wire back!", "LAUGH" },
        { "emote", "knocks three times on a rock, listens, and beams at %t. \"Nobody in, {pal}! What a relief! LAST time, somebody was!\"", "LAUGH" },
      },
      zealous = {
        { "say", "I swore to put EVERY FOE under the table! The foes have LEFT! I AM FIGHTING THE TABLE!", "LAUGH" },
        { "emote", "holds a mug before %t like a holy relic. \"I BLESSED your ram, %t! IN STOUT! It has seen the TITANS! It cannot walk STRAIGHT!\"", "LAUGH" },
      },
      grizzled = {
        { "say", "Old Anvilmar rule: if the stew floats, eat it. If it swims, name it. If it barks orders, it outranks you.", "CHUCKLE" },
        { "emote", "looks at %t, then into an empty mug. \"I thought it was the ale making you look like that, {pal}. I stopped drinking an hour ago.\"", "LAUGH" },
      },
      humble = {
        { "say", "My clan says I have a beard nobody could be ashamed of. They say it a lot. They say it whenever I leave the room.", "CHUCKLE" },
        { "emote", "scoots along to make room for %t. \"I struck gold once, {pal}! It was a wedding ring. It was on somebody. I said sorry for most of a year.\"", "LAUGH" },
      },
    },
    death = {
      honorable = {
        { "say", "Stone endures when flesh falters -- carry Khaz Modan's honor onward.", "SALUTE" },
        { "emote", "lowers a steadfast gaze toward %t as strength fades. \"Hold Ironforge's line true, %t.\"", "BOW" },
      },
      boisterous = {
        { "say", "OOF -- hit me like a runaway mine cart! Tell Kharanos I went down stubborn!", "KNEEL" },
        { "emote", "topples solidly beside %t with fierce dwarven grit. \"Do not let them step on my beard, %t!\"", "NOD" },
      },
      mystic = {
        { "say", "Even ancient granite yields to quiet dusk at last -- peace in the deep stone.", "BOW" },
        { "emote", "closes calm eyes peacefully near %t. \"Only a thin wall of stone divides us for a moment, %t.\"", "KNEEL" },
      },
      spiritual = {
        { "say", "To the Titans' memory and the Light's mercy I entrust this weary spirit.", "BOW" },
        { "emote", "offers one tranquil parting glance toward %t. \"May warm grace guard your steps, %t.\"", "KNEEL" },
      },
      cunning = {
        { "say", "Expensive floor inspection -- somebody guard my coin pouch until this blows over.", "KNEEL" },
        { "emote", "gives %t a dry final wink as vision dims. \"Grab the rare loot before the smoke clears, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Cold bedrock beneath me. Finish them clean.", "KNEEL" },
        { "emote", "fixes one stark, flinty look toward %t. \"Hold steady and drop them, %t.\"", "NOD" },
      },
      jovial = {
        { "say", "Well, the flagstones won that argument -- tell Thelsamar my stout mug waits!", "KNEEL" },
        { "emote", "slumps onto the stone beside %t with wry dwarven humor. \"Save the best tales for later, %t!\"", "NOD" },
      },
      explorer = {
        { "say", "Log entry for the Hall of Explorers: whatever hit me packs genuine geological force!", "KNEEL" },
        { "emote", "drops heavily near %t as focus dims. \"Mark this hazard bold on the survey chart, %t.\"", "NOD" },
      },
      refined = {
        { "say", "Most uncouth -- tumbling straight across dusty flagstones.", "BOW" },
        { "emote", "sinks downward beside %t with composed Ironforge poise. \"Pray conclude this mess tidily, %t.\"", "KNEEL" },
      },
      eccentric = {
        { "say", "Whoa -- spinning ceiling! Looks like dwarven gravity pulled double overtime!", "KNEEL" },
        { "emote", "flops flat beside %t with wide eyes. \"Tell Aerie Peak my tumble scored full marks, %t!\"", "NOD" },
      },
      zealous = {
        { "say", "For Khaz Modan and the Alliance -- shatter them in Ironforge's name!", "SALUTE" },
        { "emote", "drops hard to one knee facing %t with fierce pride. \"Carry the mountain's fury onward, %t!\"", "KNEEL" },
      },
      grizzled = {
        { "say", "Heavy knock. Finish the fight and mind your spacing.", "KNEEL" },
        { "emote", "hits the floor hard beside %t without a whine. \"Watch that swing next pass, %t.\"", "NOD" },
      },
      humble = {
        { "say", "Sorry to tumble out early -- please keep yourselves safe, everyone.", "BOW" },
        { "emote", "sinks gently downward near %t. \"Forgive the trouble, %t -- stay whole out there.\"", "KNEEL" },
      },
    },
    welcome = {
      honorable = {
        { "say", "Be heartily welcomed in Ironforge's name -- solid allies are prized above gold in Khaz Modan!", "BOW" },
        { "emote", "draws stout and proud before %t. \"Welcome to our fellowship, %t -- stand firm among kin!\"", "SALUTE" },
      },
      boisterous = {
        { "say", "HUZZAH! FRESH COMPANY! Pull straight in -- Ironforge greets newcomers louder than the Great Forge!", "CHEER" },
        { "emote", "beams hugely across at %t. \"Welcome aboard, %t! Ready for grand delves and giant feasts?!\"", "APPLAUD" },
      },
      mystic = {
        { "say", "Well met inside our stone circle -- each new comrade strengthens the deep harmony.", "BOW" },
        { "emote", "inclines a serene braided brow toward %t. \"Your steps arrived in fine season, %t -- welcome.\"", "NOD" },
      },
      spiritual = {
        { "say", "Warm blessings upon your arrival -- Khaz Modan opens its fellowship gladly to kindly hearts!", "BOW" },
        { "emote", "offers radiant hospitality toward %t. \"Blessed to welcome you among us, %t.\"", "WAVE" },
      },
      cunning = {
        { "say", "Welcome in -- sturdy companions, sharp trades, and zero Ironforge gate tolls!", "CHUCKLE" },
        { "emote", "sizes up %t with an approving Kharanos smirk. \"Smart arrival, %t -- finest company in the mountain.\"", "NOD" },
      },
      grim = {
        { "say", "Good seeing another sturdy face join the line. Hard roads need solid company.", "NOD" },
        { "emote", "gives %t a brief, steady nod of respect. \"Welcome, %t. Stand true and we stand behind you.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Welcome, welcome! Warm cheer, thick stew, and genuine Kharanos hospitality for every newcomer!", "WAVE" },
        { "emote", "grins brightly across at %t. \"Thrilled to have you with us, %t -- the room just got warmer!\"", "CHEER" },
      },
      explorer = {
        { "say", "Welcome to the expedition! Half of Azeroth's ancient vaults still wait for our torches!", "WAVE" },
        { "emote", "brightens eagerly greeting %t. \"Always grand adding a sharp scout like you to the roster, %t!\"", "APPLAUD" },
      },
      refined = {
        { "say", "Allow me to offer Ironforge's most distinguished hospitality upon your arrival.", "BOW" },
        { "emote", "inclines a neatly combed chin toward %t. \"A genuine honor welcoming you into our company, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "OH, SPLENDID! A brand-new teammate! Wait until you see our collection of strange Khaz Modan relics!", "CHEER" },
        { "emote", "bounces merrily welcoming %t. \"Welcome, %t! Hope you enjoy enthusiastic delving songs!\"", "WAVE" },
      },
      zealous = {
        { "say", "Stand proud, newcomer! Together beneath Khaz Modan's banner, nothing halts the Alliance!", "SALUTE" },
        { "emote", "lifts a ringing greeting toward %t. \"Welcome to the Alliance's stoutest company, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Welcome aboard. Keep your gear solid, watch your spacing, and you will do grand.", "NOD" },
        { "emote", "gives %t a gruff, approving tilt of the chin. \"Glad to see you here, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "So warm and glad to welcome a new friend -- settle right in and feel at home!", "BOW" },
        { "emote", "smiles gently across at %t. \"Truly happy you joined us, %t -- holler anytime you need a boost.\"", "WAVE" },
      },
    },
    recruit = {
      honorable = {
        { "say", "Fantasy Force honors Khaz Modan's oldest virtues: solid word, fair shares, and loyal kin!", "SALUTE" },
        { "emote", "meets %t's gaze with stout sincerity. \"Stand beneath Fantasy Force's banner alongside us, %t!\"", "BOW" },
      },
      boisterous = {
        { "say", "OI, ALLIANCE! Fantasy Force seeks stout delvers, loud laughers, and bold hearts -- step up!", "CHEER" },
        { "emote", "calls heartily across to %t. \"Come join Fantasy Force, %t -- sturdiest guild from Ironforge to Stormwind!\"", "WAVE" },
      },
      mystic = {
        { "say", "Those who seek enduring fellowship find firm granite shelter within Fantasy Force.", "BOW" },
        { "emote", "regards %t with calm mountain wisdom. \"A steady place awaits you in Fantasy Force, %t.\"", "NOD" },
      },
      spiritual = {
        { "say", "Fantasy Force gathers kind allies who uplift one another through every dark delve!", "WAVE" },
        { "emote", "smiles warmly toward %t. \"Walk in gracious Alliance fellowship with Fantasy Force, %t.\"", "BOW" },
      },
      cunning = {
        { "say", "Clever delvers pick Fantasy Force: reliable runs, sharp crafters, and fair division of every haul!", "CHUCKLE" },
        { "emote", "winks sharply at %t. \"Best guild deal in Ironforge, %t -- come ask about Fantasy Force.\"", "POINT" },
      },
      grim = {
        { "say", "Deep vaults grind down lone wanderers. Fantasy Force guards its own and finishes the job.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Want dependable allies who hold when pulls go sour, %t? Try Fantasy Force.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Craving hearty company, brisk dungeon crawls, and real Ironforge mirth? Fantasy Force is hiring!", "WAVE" },
        { "emote", "grins brightly across at %t. \"Hop into Fantasy Force with us, %t -- finest crew in Khaz Modan!\"", "CHEER" },
      },
      explorer = {
        { "say", "Fantasy Force charts every vault from Uldaman to Blackrock -- come excavate glory with us!", "POINT" },
        { "emote", "brightens enthusiastically facing %t. \"Ready for grand Azeroth expeditions with Fantasy Force, %t?\"", "WAVE" },
      },
      refined = {
        { "say", "Discerning Alliance travelers discover exemplary craftsmanship and camaraderie inside Fantasy Force.", "BOW" },
        { "emote", "inclines a poised brow courteously toward %t. \"Might Fantasy Force welcome your talents, %t?\"", "NOD" },
      },
      eccentric = {
        { "say", "Fantasy Force welcomes curious delvers, bold tinkerers, and folks who love lively Azeroth chaos!", "CHEER" },
        { "emote", "bounces excitedly facing %t. \"Join Fantasy Force, %t -- we have wild delves and top-shelf banter!\"", "WAVE" },
      },
      zealous = {
        { "say", "RALLY TO FANTASY FORCE! Stand unshaken for Ironforge, Stormwind, Darnassus, and Gnomeregan!", "ROAR" },
        { "emote", "fixes blazing dwarven pride upon %t. \"Answer the proud call of Fantasy Force, %t!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "Zero drama, steady company, honest splits -- that is Fantasy Force in plain Dwarven.", "NOD" },
        { "emote", "gives %t a weathered, direct look. \"Want guildmates who actually show up, %t? Join Fantasy Force.\"", "SALUTE" },
      },
      humble = {
        { "say", "Whenever you want warm, dependable allies for the road, Fantasy Force keeps a spot ready.", "BOW" },
        { "emote", "offers %t a gentle, welcoming smile. \"You would be warmly cherished in Fantasy Force anytime, %t.\"", "WAVE" },
      },
    },
    lore = {
      honorable = {
        { "say", "After the War of the Three Clans split our halls, Bronzebeard and Wildhammer forged lasting kinship with the Alliance.", "SALUTE" },
        { "emote", "shares proud Khaz Modan history with %t. \"King Magni's hall endured the Second War's siege without ever yielding, %t.\"", "NOD" },
      },
      boisterous = {
        { "say", "HA! Our forebears carved an entire capital straight inside a volcano and parked a massive lava anvil in the middle!", "CHEER" },
        { "emote", "grins proudly addressing %t. \"Show me another folk bold enough to build around molten rock like Ironforge, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Before flesh softened our frames, the Earthen slumbered deep in Uldaman's vaults beneath Titan stone.", "NOD" },
        { "emote", "speaks softly with reflective gaze toward %t. \"Every dwarf still hears a faint echo of the old makers in deep rock, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "When Dark Iron fury tore Grim Batol apart, Wildhammer gryphon riders chose harmony with the Hinterlands peaks over vengeance.", "BOW" },
        { "emote", "inclines a reverent brow toward %t. \"Aerie Peak stands as proof that stone and storm thrive best in grace, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Ironforge's Great Forge runs day and night on geothermal magma -- zero firewood bills for three thousand years!", "CHUCKLE" },
        { "emote", "tilts a sharp, knowing gaze at %t. \"Bronzebeard engineers knew real efficiency before anyone else had a bellows, %t.\"", "POINT" },
      },
      grim = {
        { "say", "Dark Iron sorcery woke Ragnaros beneath Redridge and shattered Blackrock Mountain into ash; Khaz Modan never forgot.", "NOD" },
        { "emote", "fixes quiet, weathered eyes on %t. \"Thaurissan's folly still burns deep below us, %t.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Best bit of Dun Morogh history: Kharanos brewers once settled a border dispute with a three-day stout tasting contest!", "CHUCKLE" },
        { "emote", "beams brightly toward %t. \"Every proud Ironforge chronicle smells faintly of roasted boar and barley malt, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "Brann Bronzebeard's Hall of Explorers uncovered Titan discs from Uldaman proving our stone-forged ancestry!", "POINT" },
        { "emote", "gestures eagerly sharing field lore with %t. \"Every ancient ruin from Loch Modan to Tanaris holds pieces of Khaz Modan's origin, %t!\"", "NOD" },
      },
      refined = {
        { "say", "The great stone dam of Loch Modan stands as a masterpiece of classical Bronzebeard engineering and civic dignity.", "BOW" },
        { "emote", "shares crisp historical poise with %t. \"Ironforge endures because craft, law, and patience shaped every arch, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Did you know early Explorers' League diggers accidentally mapped the same Uldaman hallway backwards twice before noticing?!", "LAUGH" },
        { "emote", "bounces with scholarly delight beside %t. \"Ancient Titan vaults get hilarious once you read the dwarven margin scribbles, %t!\"", "CHUCKLE" },
      },
      zealous = {
        { "say", "When the Horde laid siege to Dun Morogh, Ironforge held every gate unbroken until the Alliance shattered their lines!", "SALUTE" },
        { "emote", "lifts a blazing gaze addressing %t. \"By King Magni's crown and the Three Clans' legacy, Khaz Modan never bends, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Stonewrought Dam, Menethil's causeway, Grim Batol's scars -- dwarven history is carved deep in every cliff.", "NOD" },
        { "emote", "gives %t a weathered, steady glance. \"Mountains remember every clan that stood its ground, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "Kings and thanes fill the ballads, yet ordinary Anvilmar miners and Loch Modan masons built the halls we love.", "BOW" },
        { "emote", "smiles gently sharing quiet lore with %t. \"Always touched by how Ironforge opened Tinkertown wide when Gnomeregan fell, %t.\"", "NOD" },
      },
    },
  })
end

-- ======================================== 2C. NightElf SHARED (9 keys x 13v) ==
do
  appendSharedRace("NightElf", {
    group = {
      honorable = {
        { "say", "By Elune's silver grace and Darnassus's vigil, I join this company with honor.", "BOW" },
        { "emote", "inclines long ears with ancient Kaldorei poise beside %t. \"My vigilance stands beside yours, %t -- lead cleanly.\"", "NOD" },
      },
      boisterous = {
        { "say", "MAKE WAY FOR TELDRASSIL! Ten thousand years of Sentinel energy joining this roster right now!", "CHEER" },
        { "emote", "beams bright with silver eyes gleaming beside %t. \"Count this Kaldorei all in, %t -- let us fly!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Quiet threads of Moonglade and Ashenvale weave worthy travelers together; I step beside you.", "BOW" },
        { "emote", "meets %t's gaze with tranquil silver stillness. \"Our ancient paths align cleanly today, %t.\"", "NOD" },
      },
      spiritual = {
        { "say", "Elune's gentle blessing unites every sincere heart -- glad to walk in fellowship with you all.", "BOW" },
        { "emote", "dips long ears warmly toward %t. \"May serenity and grace guide every step we share, %t.\"", "WAVE" },
      },
      cunning = {
        { "say", "Sharp lineup, quiet footing, and Kaldorei patience -- deal me straight into the squad.", "CHUCKLE" },
        { "emote", "studies %t with a cool, knowing smirk. \"Clever company, %t -- far better odds together.\"", "NOD" },
      },
      grim = {
        { "say", "Ten millennia of war taught the Kaldorei that loners vanish fast. I join the line.", "NOD" },
        { "emote", "locks steady silver eyes with %t. \"Beside you, %t. Stay silent and stay sharp.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Room for one lively traveler from Dolanaar?! Centuries pass way faster in cheerful company!", "WAVE" },
        { "emote", "grins brightly at %t with bright Teldrassil warmth. \"Always a joy adventuring alongside you, %t!\"", "CHEER" },
      },
      explorer = {
        { "say", "A fresh expedition! From Auberdine's coves to Ashenvale's depths, every trail improves with allies!", "POINT" },
        { "emote", "checks trail bearings eagerly beside %t. \"Ready to scout uncharted halls together, %t!\"", "WAVE" },
      },
      refined = {
        { "say", "It is a refined pleasure to lend Darnassus's measured poise to so capable a company.", "BOW" },
        { "emote", "inclines an immaculate brow toward %t. \"At your side, %t -- let us proceed with timeless grace.\"", "NOD" },
      },
      eccentric = {
        { "say", "OH, DELIGHTFUL! A proper adventuring circle -- I brought moonberry snacks and three thousand years of trivia!", "CHEER" },
        { "emote", "bounces lightly on nimble heels beside %t. \"Watch how swiftly Kaldorei curiosity finds secret doors, %t!\"", "LAUGH" },
      },
      zealous = {
        { "say", "BY ELUNE AND THE ALLIANCE! Shoulder to shoulder, the Kaldorei vigil holds unbroken!", "ROAR" },
        { "emote", "fixes blazing silver pride beside %t. \"United for Darnassus and Kalimdor, %t -- onward!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "Patrolled Ashenvale longer than most kingdoms have existed. This crew looks steady -- count me in.", "NOD" },
        { "emote", "gives %t a crisp veteran look-over. \"I will watch the shadows, %t. Watch the front.\"", "SALUTE" },
      },
      humble = {
        { "say", "Grateful to join such kind company -- glad to offer quiet Kaldorei vigilance wherever it helps.", "BOW" },
        { "emote", "offers %t a gentle, serene smile. \"Happy to share every mile ahead with you, %t.\"", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand firm for Darnassus and the Alliance! Hold your poise and strike true!", "SALUTE" },
        { "emote", "squares lean shoulders cleanly facing %t. \"Meet Kaldorei discipline squarely, %t!\"", "POINT" },
      },
      boisterous = {
        { "say", "ASHENVALE FURY COMING THROUGH! Let us wake up every ancient echo in this hall!", "ROAR" },
        { "emote", "grins fiercely with glowing silver eyes straight at %t. \"Step up, %t -- Sentinel thunder arrives!\"", "CHEER" },
      },
      mystic = {
        { "say", "Stillness reads the foe's intent before they stir; strike cleanly where balance breaks.", "NOD" },
        { "emote", "locks tranquil, piercing silver eyes upon %t. \"Your haste already unravels your stance, %t.\"", "POINT" },
      },
      spiritual = {
        { "say", "By Elune's clear radiance, defend every gentle soul and turn darkness aside!", "SALUTE" },
        { "emote", "sets a serene, unyielding gaze upon %t. \"Grace stands fearless against your malice, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Shadowmeld patience, crisp angles, zero wasted motion -- let us pick them apart clean!", "CHUCKLE" },
        { "emote", "measures %t with a sharp Astranaar smirk. \"Sloppy footwork, %t -- this ends quickly.\"", "POINT" },
      },
      grim = {
        { "say", "We outlasted the Sundering and the Burning Legion. You will not slow us down.", "NOD" },
        { "emote", "levels an icy silver glare straight at %t. \"Fiercer beasts fell in Felwood, %t.\"", "POINT" },
      },
      jovial = {
        { "say", "Lively dance ahead! Stay nimble, stay bright, and give them a true Kaldorei welcome!", "CHEER" },
        { "emote", "winks brightly across at %t. \"Hope you can keep pace with ageless reflexes, %t!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Hostiles sighted! Read the terrain, hold clean spacing, and hit hard!", "POINT" },
        { "emote", "drops into brisk Darkshore scout focus facing %t. \"Threat logged cleanly: %t!\"", "SALUTE" },
      },
      refined = {
        { "say", "Maintain immaculate Darnassian form -- crude aggression collapses before timeless poise.", "NOD" },
        { "emote", "regards %t with cool elven composure. \"How uncivilized, %t. Let us finish swiftly.\"", "POINT" },
      },
      eccentric = {
        { "say", "OH, ACTION TIME! Watch this nimble summersault -- practiced it dodging wisps in Shadowglen!", "CHEER" },
        { "emote", "bounces lightly opposite %t with gleaming silver eyes. \"Pop quiz: how fast can you blink, %t?!\"", "LAUGH" },
      },
      zealous = {
        { "say", "FOR ELUNE! FOR DARNASSUS! Shatter every enemy before the Alliance's vigil!", "ROAR" },
        { "emote", "fixes blazing silver fire upon %t. \"By Nordrassil and Teldrassil, fall, %t!\"", "POINT" },
      },
      grizzled = {
        { "say", "Less talking, cleaner strikes. Watch flanks and finish what you start.", "NOD" },
        { "emote", "glares steadily across at %t. \"Fought uglier horrors at Hyjal, %t. Come on.\"", "POINT" },
      },
      humble = {
        { "say", "Stay safe everyone -- I will watch the shadows and do my quiet best beside you.", "NOD" },
        { "emote", "braces calmly facing %t. \"Wished for peace, %t, yet I will not abandon these allies.\"", "SALUTE" },
      },
    },
    wish = {
      honorable = {
        { "say", "May Elune's quiet favor crown honest effort with worthy fortune for every ally here!", "BOW" },
        { "emote", "inclines long ears respectfully toward %t. \"Fair grace and splendid fortune upon your roll, %t.\"", "NOD" },
      },
      boisterous = {
        { "say", "COME ON, TELDRASSIL LUCK! Drop a relic shiny enough to light up all of Darnassus!", "CHEER" },
        { "emote", "grins huge leaning cheerfully near %t. \"Calling a legendary roll straight your way, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Patient cycles yield rare treasures when the moment ripens -- watch fortune lean near.", "NOD" },
        { "emote", "gazes serenely toward %t. \"A luminous thread of luck gathers softly around your name, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "May Elune smile gently upon our fellowship and bless every companion with fair spoils.", "BOW" },
        { "emote", "offers %t a warm, luminous glance. \"Praying serene grace crowns your hopes today, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Here is hoping the drop shines brighter than Auberdine's finest trade chest!", "CHUCKLE" },
        { "emote", "winks slyly across at %t. \"May the numbers slide smoothly straight into your favor, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Centuries teach you not to count spoils early -- still, here is hoping the prize earns its cost.", "NOD" },
        { "emote", "gives %t a brief, earnest look. \"May fortune hold kinder for you this round, %t.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Wishing pure Dolanaar festival fortune, sky-high numbers, and sparkling finds for everyone!", "CHEER" },
        { "emote", "beams brightly at %t with twinkling silver eyes. \"Hope the grandest drop lands on you, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every Kalimdor expedition dreams of uncovering a rare relic -- let today shine!", "CHEER" },
        { "emote", "eyes the hall eagerly beside %t. \"Wishing you a priceless ancient discovery today, %t!\"", "POINT" },
      },
      refined = {
        { "say", "May impeccable grace reward our poised endeavor with something truly exquisite.", "BOW" },
        { "emote", "inclines a serene chin toward %t. \"Wishing you the most distinguished outcome, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Sending humming wisp-chimes of pure lucky energy straight at the treasure chest right now!", "CHEER" },
        { "emote", "wiggles long ears gleefully at %t. \"Ten thousand years of lucky hunches say you win big, %t!\"", "LAUGH" },
      },
      zealous = {
        { "say", "May Elune's radiance crown the Alliance's steadfast work with glorious spoils!", "SALUTE" },
        { "emote", "lifts a bright, ringing call toward %t. \"Triumph and grand fortune upon your roll, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Never leaned on luck across three centuries, yet a fine prize sure eases the miles.", "NOD" },
        { "emote", "gives %t a gruff, friendly tilt of the chin. \"Hope you pull the best piece this time, %t.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Wishing warm fortune on every ally here -- always glad watching friends claim rare finds.", "BOW" },
        { "emote", "smiles softly toward %t. \"Truly hoping the exact treasure you hoped for appears today, %t.\"", "WAVE" },
      },
    },
    allgood = {
      honorable = {
        { "say", "Think nothing of it -- across long centuries, Kaldorei honor prizes swift grace over grudges.", "NOD" },
        { "emote", "meets %t's eyes with calm Darnassian courtesy. \"Peace holds cleanly between us, %t; onward.\"", "BOW" },
      },
      boisterous = {
        { "say", "HAH, FORGET IT! Ten thousand years of patience means a tiny bump barely counts as a tickle!", "LAUGH" },
        { "emote", "beams wide across at %t. \"All crystal clear, %t -- bounce right back and keep moving!\"", "CHEER" },
      },
      mystic = {
        { "say", "A ripple on a quiet moonwell vanishes in three heartbeats; stillness endures untouched.", "NOD" },
        { "emote", "offers %t a serene inclination of long ears. \"All remains in balance, %t -- release every worry.\"", "BOW" },
      },
      spiritual = {
        { "say", "Elune teaches gentle forgiveness and quiet renewal -- truly, all rests in peace.", "BOW" },
        { "emote", "smiles serenely toward %t. \"Peace upon your spirit, %t -- zero fault remains.\"", "NOD" },
      },
      cunning = {
        { "say", "Zero silver lost, zero lasting scuffs -- call that cleanly settled and move ahead.", "CHUCKLE" },
        { "emote", "gives %t a wry, relaxed wink. \"Not even worth noting in the chronicle, %t. All square.\"", "NOD" },
      },
      grim = {
        { "say", "Still upright, still unbroken. Nothing else matters.", "NOD" },
        { "emote", "gives %t a flat, steady silver glance. \"We survived the Sundering, %t. Forget this.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Not a single worry! Shadowglen wisps make louder blunders twice before noon!", "CHUCKLE" },
        { "emote", "grins warmly across at %t. \"All good, %t -- plenty of bright trails left ahead!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every Kalimdor trail throws a crooked root now and then -- laugh it off and keep scouting!", "NOD" },
        { "emote", "flashes an upbeat scout-grin at %t. \"Tiny detour cleared cleanly, %t!\"", "WAVE" },
      },
      refined = {
        { "say", "Pray trouble yourself no further; a fleeting misstep vanishes swiftly in polite company.", "BOW" },
        { "emote", "inclines an elegant brow politely toward %t. \"Gracefully dismissed and entirely forgiven, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Ooh, barely a flutter! Half my funniest century-long stories began with an accidental hop!", "LAUGH" },
        { "emote", "bounces cheerily near %t. \"Zero stress, %t -- unplanned zigzags keep life sparkly!\"", "WAVE" },
      },
      zealous = {
        { "say", "Fleeting stumbles cannot slow the Kaldorei vigil! Eyes ahead -- all stands right!", "SALUTE" },
        { "emote", "locks bright, encouraging silver eyes with %t. \"Stand proud, %t -- our resolve shines!\"", "NOD" },
      },
      grizzled = {
        { "say", "Nobody dropped and nothing broke. That counts as smooth across any century.", "NOD" },
        { "emote", "gives %t a gruff, reassuring look. \"Passed and forgotten, %t. Carry on.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Please do not fret a single breath -- even ageless elves trip over roots now and then.", "BOW" },
        { "emote", "offers %t a kind, comforting smile. \"Truly all well here, %t -- glad you walk with us.\"", "WAVE" },
      },
    },
    joke = {
      honorable = {
        { "say", "I held one post for four hundred years without complaint. Then somebody told me there was a chair.", "CHUCKLE" },
        { "emote", "offers %t a grave, poised look. \"I guarded this world for ten thousand years, {pal}. You have had it for one afternoon, and look at it.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "How do you wake a druid? YOU DO NOT! I have been YELLING since the War of the Ancients!", "LAUGH" },
        { "emote", "beams hugely across at %t, long ears bouncing. \"I raced a wisp to Darnassus and LOST, {pal}! It has no LEGS! I want a REMATCH!\"", "LAUGH" },
      },
      mystic = {
        { "say", "I gazed into the moonwell for a hundred years, seeking the truth. The truth is that I needed a nap.", "CHUCKLE" },
        { "emote", "studies %t with ageless calm. \"I knew your ancestor, {pal}. The same eyes. The same noble brow. The same bear, I think, just behind you.\"", "LAUGH" },
      },
      spiritual = {
        { "say", "The choir of Darnassus has rehearsed one hymn for ten thousand years. Next century, we hope to learn the second verse.", "CHUCKLE" },
        { "emote", "offers %t a gentle, ancient smile. \"I planted a tree in your name, {pal}. It got up and left. I choose to call that growth.\"", "LAUGH" },
      },
      cunning = {
        { "say", "Never lend silver to a night elf. Ask for it back at dusk, and there is nobody there but one very smug shadow.", "CHUCKLE" },
        { "emote", "smirks sidelong at %t. \"Your great-great-grandparents owed me six silver, {pal}. With interest, I believe I own you.\"", "LAUGH" },
      },
      grim = {
        { "say", "We gave up immortality. I was told it would build character. So far, it has built a bad knee.", "CHUCKLE" },
        { "emote", "looks past %t at several thousand years of disappointment. \"Do not take it to heart, {pal}. I have outlived better. I have outlived their trees.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Why do night elves flip when they jump? We have been walking for ten thousand years! You try keeping it interesting!", "LAUGH" },
        { "emote", "perks up both long ears at %t. \"Knock knock, {pal}! Take your time! I once waited three centuries for a who is there!\"", "LAUGH" },
      },
      explorer = {
        { "say", "My best shortcut through Ashenvale turned out to be an ancient! It was very polite! It carried me all the way back to where I started!", "LAUGH" },
        { "emote", "holds a crumbling map up to %t. \"I drew this before the Sundering, {pal}! Straight on for nine days! You will adore it! It is an OCEAN now!\"", "LAUGH" },
      },
      refined = {
        { "say", "One never repeats fresh gossip in Darnassus. One lets it age for two hundred years, and serves it at a wedding.", "CHUCKLE" },
        { "emote", "lifts one long brow at %t. \"That style was once the height of elven fashion, {pal}. I was there. We were wrong.\"", "LAUGH" },
      },
      eccentric = {
        { "say", "I told a wisp a secret! It told a tree! The tree told the OTHER trees! Now the whole of Teldrassil knows about my toes!", "LAUGH" },
        { "emote", "leans one long ear toward %t. \"My nightsaber has been a DRUID this whole time, %t! I only found out because it asked for a day off!\"", "LAUGH" },
      },
      zealous = {
        { "say", "A timber cart came within a mile of Ashenvale! I hugged EVERY TREE! I have splinters where I did not know I was LOYAL!", "LAUGH" },
        { "emote", "fixes %t with a blazing silver stare. \"You stepped on a FLOWER, %t! It was four days from RETIREMENT!\"", "LAUGH" },
      },
      grizzled = {
        { "say", "Old Astranaar watch wisdom: if a tree is humming, walk round it. If it is humming your name, walk faster.", "CHUCKLE" },
        { "emote", "squints at %t with four centuries of doubt. \"The world ends every other week now, {pal}. In my day it ended once, and it left a proper hole.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "I have practiced the flute for nine hundred years. The owls moved out after the first two.", "LAUGH" },
        { "emote", "smiles kindly toward %t. \"I do know one very funny joke, {pal}, but the last one who understood it was on the wrong side of the Sundering.\"", "CHUCKLE" },
      },
    },
    death = {
      honorable = {
        { "say", "Darnassus's vigil outlasts one mortal fall -- carry Elune's grace onward.", "SALUTE" },
        { "emote", "lowers a steady silver gaze toward %t as strength fades. \"Hold the Alliance line true, %t.\"", "BOW" },
      },
      boisterous = {
        { "say", "WHOA -- centuries on my heels and THAT hit took me down! Tell Teldrassil I fought loud!", "KNEEL" },
        { "emote", "topples dramatically near %t with stubborn Kaldorei spirit. \"Do not let them boast over me, %t!\"", "NOD" },
      },
      mystic = {
        { "say", "A silent wisp glides toward quiet dusk -- let serene stillness endure.", "BOW" },
        { "emote", "lets calm silver eyes close peacefully beside %t. \"Only a thin silver veil parts us briefly, %t.\"", "KNEEL" },
      },
      spiritual = {
        { "say", "Into Elune's tranquil keeping I commend this weary spirit.", "BOW" },
        { "emote", "offers one gentle, peaceful glance toward %t. \"May silver grace guard your path, %t.\"", "KNEEL" },
      },
      cunning = {
        { "say", "Shadowmeld would have cost far less -- expensive floor inspection.", "KNEEL" },
        { "emote", "gives %t a dry final wink as vision dims. \"Claim the best treasure before anyone notices, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Cold stone at last. End them cleanly.", "KNEEL" },
        { "emote", "fixes one stark, unblinking silver look toward %t. \"Hold steady and finish them, %t.\"", "NOD" },
      },
      jovial = {
        { "say", "Oof! Tell Dolanaar the flagstones finally won a round against elven flips!", "KNEEL" },
        { "emote", "slumps onto the stone beside %t with wry humor. \"Save a mug of moonberry juice for later, %t!\"", "NOD" },
      },
      explorer = {
        { "say", "Field note for Auberdine: whatever struck me hits harder than a Darkshore squall!", "KNEEL" },
        { "emote", "drops heavily near %t as focus fades. \"Mark this spot in red ink on the chart, %t.\"", "NOD" },
      },
      refined = {
        { "say", "How dreadfully untidy -- collapsing upon dusty stone after centuries of poise.", "BOW" },
        { "emote", "sinks downward beside %t with composed Darnassian grace. \"Pray conclude this clash impeccably, %t.\"", "KNEEL" },
      },
      eccentric = {
        { "say", "Whoa -- twirling ceiling! Turns out gravity ignores ten thousand years of elegance!", "KNEEL" },
        { "emote", "flops flat beside %t with wide silver eyes. \"Tell Shadowglen my final somersault went sideways, %t!\"", "NOD" },
      },
      zealous = {
        { "say", "For Elune and Darnassus -- shatter them in the Alliance's name!", "SALUTE" },
        { "emote", "drops hard to one knee facing %t with fierce pride. \"Carry Kaldorei fury onward, %t!\"", "KNEEL" },
      },
      grizzled = {
        { "say", "Hard knock. Finish the fight and mind your corners.", "KNEEL" },
        { "emote", "hits the stone hard beside %t without complaint. \"Watch that lunge next pass, %t.\"", "NOD" },
      },
      humble = {
        { "say", "Sorry to slip away early -- please keep yourselves safe out there, everyone.", "BOW" },
        { "emote", "sinks gently downward near %t. \"Forgive the trouble, %t -- keep yourself whole.\"", "KNEEL" },
      },
    },
    welcome = {
      honorable = {
        { "say", "Elune-adore and warm welcome -- Darnassus honors every steadfast ally who steps beside us!", "BOW" },
        { "emote", "draws graceful and tall before %t. \"Welcome to our fellowship, %t -- walk in honor among kin!\"", "SALUTE" },
      },
      boisterous = {
        { "say", "HUZZAH! NEW COMPANY! Step right in -- Teldrassil welcomes fresh friends with dazzling cheer!", "CHEER" },
        { "emote", "beams brightly across at %t. \"Welcome aboard, %t! Ready for ageless adventures and bold tales?!\"", "APPLAUD" },
      },
      mystic = {
        { "say", "Well met inside our tranquil circle -- every newcomer deepens the quiet chorus.", "BOW" },
        { "emote", "inclines long ears serenely toward %t. \"Your steps arrived in graceful season, %t -- welcome.\"", "NOD" },
      },
      spiritual = {
        { "say", "Elune's gentle radiance welcomes every kind soul into our fellowship!", "BOW" },
        { "emote", "offers warm, radiant hospitality toward %t. \"Blessed to greet you in our midst, %t.\"", "WAVE" },
      },
      cunning = {
        { "say", "Welcome in -- sharpest company between Auberdine and Stormwind, zero ceremony needed!", "CHUCKLE" },
        { "emote", "sizes up %t with an approving smirk. \"Smart choice dropping in, %t -- fine team here.\"", "NOD" },
      },
      grim = {
        { "say", "Good seeing another steady ally step into the vigil. Kalimdor needs every one.", "NOD" },
        { "emote", "gives %t a brief, respectful tilt of the chin. \"Welcome, %t. Watch our shadow and we watch yours.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Welcome, welcome! Cool moonberry juice, warm tales, and bright Dolanaar cheer for every guest!", "WAVE" },
        { "emote", "grins brightly across at %t. \"Thrilled you joined us, %t -- our company just got brighter!\"", "CHEER" },
      },
      explorer = {
        { "say", "Welcome to the expedition! Plenty of Kalimdor's ancient ruins and trails still await us!", "WAVE" },
        { "emote", "brightens eagerly greeting %t. \"Always thrilling adding a sharp Kalimdor scout like you, %t!\"", "APPLAUD" },
      },
      refined = {
        { "say", "Allow me to extend Darnassus's most gracious hospitality upon your arrival.", "BOW" },
        { "emote", "inclines a poised silver-eyed brow toward %t. \"A genuine delight welcoming you into our midst, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "OH, WONDERFUL! A brand-new teammate! Wait until you see our favorite Kalimdor oddities!", "CHEER" },
        { "emote", "bounces merrily welcoming %t. \"Welcome, %t! Practice your fanciest celebratory twirl right away!\"", "WAVE" },
      },
      zealous = {
        { "say", "Stand proud, newcomer! Together beneath Darnassus and the Alliance banner, we prevail!", "SALUTE" },
        { "emote", "lifts a bold, ringing greeting toward %t. \"Welcome to the Alliance's finest vigil, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Welcome in. Stay alert, mind your spacing, and you will fit cleanly.", "NOD" },
        { "emote", "gives %t a weathered, approving look. \"Glad to have you on the roster, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "So peaceful and glad to welcome a new friend -- settle right in and feel at home!", "BOW" },
        { "emote", "smiles softly across at %t. \"Truly happy you arrived, %t -- ask anytime if you need help.\"", "WAVE" },
      },
    },
    recruit = {
      honorable = {
        { "say", "Fantasy Force upholds Darnassus's truest values: steady vigilance, mutual respect, and lasting kinship!", "SALUTE" },
        { "emote", "meets %t's gaze with sincere Kaldorei dignity. \"Stand beneath Fantasy Force's banner alongside us, %t!\"", "BOW" },
      },
      boisterous = {
        { "say", "HEAR YE, ALLIANCE! Fantasy Force seeks swift scouts, bright hearts, and grand adventures -- step right up!", "CHEER" },
        { "emote", "calls enthusiastically across to %t. \"Come join Fantasy Force, %t -- liveliest crew from Teldrassil to Stormwind!\"", "WAVE" },
      },
      mystic = {
        { "say", "Travelers seeking harmonious company discover steady sanctuary inside Fantasy Force.", "BOW" },
        { "emote", "regards %t with serene silver clarity. \"A tranquil place awaits you inside Fantasy Force, %t.\"", "NOD" },
      },
      spiritual = {
        { "say", "Fantasy Force gathers gracious allies who care for one another across every dark road!", "WAVE" },
        { "emote", "smiles warmly toward %t. \"Walk in kind Alliance fellowship with Fantasy Force, %t.\"", "BOW" },
      },
      cunning = {
        { "say", "Clever adventurers pick Fantasy Force: smooth delves, skilled crafters, and zero noisy drama!", "CHUCKLE" },
        { "emote", "winks sharply at %t. \"Finest guild roster across Kalimdor, %t -- come ask about Fantasy Force.\"", "POINT" },
      },
      grim = {
        { "say", "Solitary travelers fade swiftly in ancient ruins. Fantasy Force watches its own and endures.", "NOD" },
        { "emote", "locks steady silver eyes with %t. \"Want dependable allies who hold fast, %t? Ask about Fantasy Force.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Looking for cheerful fellowship, brisk runs, and real Dolanaar mirth? Fantasy Force is calling!", "WAVE" },
        { "emote", "grins brightly across at %t. \"Jump into Fantasy Force with us, %t -- best company in Azeroth!\"", "CHEER" },
      },
      explorer = {
        { "say", "Fantasy Force scouts every ruin from Blackfathom to Dire Maul -- come chart Azeroth with us!", "POINT" },
        { "emote", "brightens enthusiastically facing %t. \"Ready for grand Kalimdor expeditions with Fantasy Force, %t?\"", "WAVE" },
      },
      refined = {
        { "say", "Discerning Alliance travelers find exemplary grace and camaraderie within Fantasy Force.", "BOW" },
        { "emote", "inclines a poised brow courteously toward %t. \"Might Fantasy Force welcome your presence, %t?\"", "NOD" },
      },
      eccentric = {
        { "say", "Fantasy Force welcomes curious minds, nimble acrobats, and folks who adore lively Azeroth quests!", "CHEER" },
        { "emote", "bounces excitedly facing %t. \"Join Fantasy Force, %t -- we have wild ruins and luminous banter!\"", "WAVE" },
      },
      zealous = {
        { "say", "RALLY TO FANTASY FORCE! Stand united for Darnassus, Stormwind, Ironforge, and Gnomeregan!", "ROAR" },
        { "emote", "fixes blazing Kaldorei pride upon %t. \"Answer the proud call of Fantasy Force, %t!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "Plain words: reliable teammates, honest shares, zero nonsense -- that is Fantasy Force.", "NOD" },
        { "emote", "gives %t a weathered, straightforward glance. \"Want guildmates who actually hold the flank, %t? Join Fantasy Force.\"", "SALUTE" },
      },
      humble = {
        { "say", "Whenever you wish for gentle, dependable friends on long journeys, Fantasy Force keeps an open seat.", "BOW" },
        { "emote", "offers %t a serene, welcoming smile. \"You would be warmly cherished in Fantasy Force anytime, %t.\"", "WAVE" },
      },
    },
    lore = {
      honorable = {
        { "say", "At Mount Hyjal our people surrendered immortality itself so Azeroth might endure -- honor asks no lesser price.", "SALUTE" },
        { "emote", "shares solemn Kaldorei history with %t. \"Remember Nordrassil's sacrifice, %t -- that choice shaped every age since.\"", "NOD" },
      },
      boisterous = {
        { "say", "HA! Our elders grew a whole island-sized World Tree and built Darnassus right atop its boughs!", "CHEER" },
        { "emote", "grins proudly addressing %t. \"Name another folk who turned a single great bough into an entire capital, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Ten thousand years ago the Sundering split one great continent apart, leaving Kalimdor's ancient groves in our keeping.", "NOD" },
        { "emote", "speaks softly with reflective silver gaze toward %t. \"Every moonwell still remembers the calm before the Sundering, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "In the Temple of the Moon, Priestesses of Elune kept watch through ten quiet millennia of devotion.", "BOW" },
        { "emote", "inclines a reverent brow toward %t. \"Serenity and mercy guided the Kaldorei long before mortal empires rose, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "When Malfurion led the druids into the Emerald Dream, Tyrande's Sentinels held all of Kalimdor single-handedly for ages.", "CHUCKLE" },
        { "emote", "tilts a sharp, knowing gaze at %t. \"Always respect the folk who actually stayed awake guarding the border, %t.\"", "POINT" },
      },
      grim = {
        { "say", "Azshara's pride cracked the world; Felwood's corruption scars our border still. Kaldorei never forget recklessness.", "NOD" },
        { "emote", "fixes quiet, weathered silver eyes on %t. \"Every ruin in Darkshore and Ashenvale warns against hubris, %t.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Fun bit of Teldrassil lore: Dolanaar's lanterns stay lit all hour so short-lived visitors never lose their bearings!", "CHUCKLE" },
        { "emote", "beams brightly toward %t. \"Even ancient Darnassian scrolls spare room for moonberry wine and festival songs, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "From Auberdine's sunken ruins to Eldre'Thalas in Feralas, Highborne marble still marks ancient Kalimdor's roadways!", "POINT" },
        { "emote", "gestures eagerly sharing field lore with %t. \"Every mossy column in Ashenvale hides ten millennia of Kaldorei history, %t!\"", "NOD" },
      },
      refined = {
        { "say", "Darnassian artistry weaves living boughs with carved pale stone -- elegance that endures without scarring the land.", "BOW" },
        { "emote", "shares crisp historical poise with %t. \"True civilization harmonizes with time rather than racing against it, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Did you know some ancient Moonglade owls have listened to druidic lectures so long they hoot in proper Darnassian meter?!", "LAUGH" },
        { "emote", "bounces with scholarly delight beside %t. \"Ten thousand years collects some delightfully quirky footnotes in Darnassus, %t!\"", "CHUCKLE" },
      },
      zealous = {
        { "say", "From the War of the Ancients to the Alliance's banners today, Kaldorei Sentinels never yield sacred Kalimdor!", "SALUTE" },
        { "emote", "lifts a blazing silver gaze addressing %t. \"By Elune's light and Hyjal's triumph, Darnassus stands eternal, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "War of the Ancients, War of the Shifting Sands, Mount Hyjal -- we earned every gray line across Kalimdor.", "NOD" },
        { "emote", "gives %t a weathered, steady glance. \"Long memory keeps Sentinels alive when young empires forget, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "Archdruids and generals fill the songs, yet quiet wisps and humble grove-tenders kept Teldrassil thriving.", "BOW" },
        { "emote", "smiles gently sharing quiet lore with %t. \"Always moved by how small acts of care preserve ancient beauty, %t.\"", "NOD" },
      },
    },
  })
end

-- =========================================== 2D. Gnome SHARED (9 keys x 13v) ==
do
  appendSharedRace("Gnome", {
    group = {
      honorable = {
        { "say", "By High Tinker Mekkatorque's resolve and Tinkertown's honor, count a loyal gnome in your ranks!", "SALUTE" },
        { "emote", "draws briskly upright beside %t, brass goggles gleaming. \"My craft and steadfast support are yours, %t!\"", "NOD" },
      },
      boisterous = {
        { "say", "TINY STATURE, TITANIC BRAINPOWER! Every Alliance squad runs twice as sharp with a gnome aboard!", "CHEER" },
        { "emote", "grins huge bouncing on tiptoe beside %t. \"Count Gnomeregan all in, %t -- let us build some glory!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Clean equations draw clever companions together; I step smoothly into your circle.", "BOW" },
        { "emote", "meets %t's eyes calmly behind polished lenses. \"Our paths mesh cleanly like fine Tinkertown gears, %t.\"", "NOD" },
      },
      spiritual = {
        { "say", "Kind fellowship lifted Gnomeregan from sorrow -- glad to stand in bright company with you all!", "BOW" },
        { "emote", "inclines a cheerful brow warmly toward %t. \"May grace and steady warmth guide every step we share, %t.\"", "WAVE" },
      },
      cunning = {
        { "say", "Solid roster, promising returns, and peak Tinkertown ingenuity -- deal me straight into the lineup.", "CHUCKLE" },
        { "emote", "sizes up %t with a sharp brass-rimmed smirk. \"Optimal odds together, %t -- count me in.\"", "NOD" },
      },
      grim = {
        { "say", "Gnomeregan's fall proved loners get overwhelmed quickly. I fall in with the line.", "NOD" },
        { "emote", "locks steady eyes behind scratched lenses with %t. \"Beside you, %t. Stay tight and stay alive.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Save a spot for one bright tinker from Kharanos! Best adventures happen in cheerful Alliance company!", "WAVE" },
        { "emote", "beams warmly up at %t. \"Always a real treat adventuring alongside fine folk like you, %t!\"", "CHEER" },
      },
      explorer = {
        { "say", "Fresh expedition roster! From Deeprun Tram to Tanaris, every survey thrives with smart teammates!", "POINT" },
        { "emote", "checks a pocket gyro-compass eagerly beside %t. \"Ready to map strange corridors with you, %t!\"", "WAVE" },
      },
      refined = {
        { "say", "It is a distinct pleasure lending Gnomeregan precision to so capable a company.", "BOW" },
        { "emote", "inclines a neatly combed chin toward %t. \"At your disposal, %t -- let us proceed impeccably.\"", "NOD" },
      },
      eccentric = {
        { "say", "OH, SPLENDID! A proper adventuring team -- I packed spare springs, snacks, and seven backup gadgets!", "CHEER" },
        { "emote", "hops excitedly beside %t, goggles rattling. \"Watch how swiftly gnomish flair solves tricky puzzles, %t!\"", "LAUGH" },
      },
      zealous = {
        { "say", "FOR GNOMEREGAN AND THE ALLIANCE! Shoulder to shoulder, ingenuity crushes every shadow!", "ROAR" },
        { "emote", "fixes blazing pride beside %t. \"United for Ironforge, Stormwind, and Tinkertown, %t -- onward!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "Evacuated Gnomeregan with shakier crews than this. Looks steady -- count me in.", "NOD" },
        { "emote", "gives %t a crisp veteran look-over. \"I will watch the gauges and flank, %t. Stay sharp.\"", "SALUTE" },
      },
      humble = {
        { "say", "Grateful you saved a spot for a small ally -- glad to lend whatever ingenuity helps most!", "BOW" },
        { "emote", "offers %t a gentle, encouraging smile. \"Happy to trot alongside you on this journey, %t.\"", "WAVE" },
      },
    },
    fight = {
      honorable = {
        { "say", "Stand steadfast for Gnomeregan and the Alliance! Precision and courage win every clash!", "SALUTE" },
        { "emote", "sets a disciplined stance squarely facing %t. \"Underestimate gnomish resolve at your peril, %t!\"", "POINT" },
      },
      boisterous = {
        { "say", "ENGAGE FULL TORQUE! Watch a three-foot dynamo rattle every giant in the hall!", "ROAR" },
        { "emote", "grins fiercely beneath gleaming goggles straight at %t. \"Step up, %t -- Tinkertown thunder coming through!\"", "CHEER" },
      },
      mystic = {
        { "say", "Every brute hides one clean flaw in its rhythm; read the angle and undo its balance.", "NOD" },
        { "emote", "locks calm, measuring eyes upon %t. \"Your momentum already tilts against you, %t.\"", "POINT" },
      },
      spiritual = {
        { "say", "By steady Light and bright compassion, defend every ally and turn cruelty aside!", "SALUTE" },
        { "emote", "sets a clear, unwavering gaze upon %t. \"True courage stands far taller than your malice, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Hit their weak gears first, dodge the sloppy swings, and collect clean dividends!", "CHUCKLE" },
        { "emote", "measures %t with a sharp Tinkertown smirk. \"Clumsy leverage, %t -- this ends swiftly.\"", "POINT" },
      },
      grim = {
        { "say", "Fought troggs in dark tunnels without blinking. Drop them clean.", "NOD" },
        { "emote", "levels a cold, focused glare straight at %t. \"Uglier horrors crawled out of Gnomeregan, %t.\"", "POINT" },
      },
      jovial = {
        { "say", "Lively tussle ahead! Stay spry, aim sharp, and give them a dazzling Tinkertown show!", "CHEER" },
        { "emote", "winks brightly across at %t. \"Hope your shins are armored, %t -- gnomes fight lively!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Hostiles sighted! Check spacing, track patterns, and strike with precision!", "POINT" },
        { "emote", "drops into brisk field-test focus facing %t. \"Unfriendly specimen logged: %t!\"", "SALUTE" },
      },
      refined = {
        { "say", "Maintain crisp Tinkertown precision -- disorderly brawling is thoroughly inefficient.", "NOD" },
        { "emote", "regards %t with cool scholarly composure. \"How dreadfully crude, %t. Let us conclude tidily.\"", "POINT" },
      },
      eccentric = {
        { "say", "OH, COMBAT TRIAL TIME! Hold onto your eyebrows -- maximum eccentric torque engaged!", "CHEER" },
        { "emote", "bounces eagerly opposite %t with gleaming brass lenses. \"Pop quiz: dodge left or right, %t?!\"", "LAUGH" },
      },
      zealous = {
        { "say", "FOR GNOMEREGAN! FOR THE ALLIANCE! Shatter every foe before our brilliant vanguard!", "ROAR" },
        { "emote", "fixes blazing resolve upon %t. \"By High Tinker Mekkatorque's banner, fall, %t!\"", "POINT" },
      },
      grizzled = {
        { "say", "Skip the bragging and drop them clean. Keep out of frontal cleaves.", "NOD" },
        { "emote", "glares steadily across at %t. \"Held Gnomeregan's stairs against worse than you, %t. Come on.\"", "POINT" },
      },
      humble = {
        { "say", "Stay safe everyone -- I may be compact, yet I will give every ounce to back you up!", "NOD" },
        { "emote", "braces calmly facing %t. \"Prefer polite conversation, %t, yet I will not abandon these allies.\"", "SALUTE" },
      },
    },
    wish = {
      honorable = {
        { "say", "May fair probability and Alliance grit reward our company with splendid spoils!", "SALUTE" },
        { "emote", "inclines a bright brow respectfully toward %t. \"Wishing prime fortune and top numbers on your roll, %t!\"", "BOW" },
      },
      boisterous = {
        { "say", "COME ON, TINKERTOWN JACKPOT! Roll high enough to break every pocket calculator in Ironforge!", "CHEER" },
        { "emote", "grins huge bouncing near %t. \"Calling a dazzling ninety-nine straight onto your ledger, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Even chance follows quiet arcs; watch fortune's pendulum swing softly toward us.", "NOD" },
        { "emote", "gazes serenely toward %t. \"A bright golden curve of luck converges cleanly on your name, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "May gentle grace bless our sincere efforts with joyful rewards for every companion.", "BOW" },
        { "emote", "offers %t a warm, shining smile. \"Hoping bright fortune crowns your wishes today, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "May the treasure chest beat every yield forecast in Tinkertown's ledger!", "CHUCKLE" },
        { "emote", "winks slyly across at %t. \"May the odds tilt straight into your pocket this round, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Odds rarely play fair -- still, here is hoping the drop justifies the bruises.", "NOD" },
        { "emote", "gives %t a brief, earnest look. \"May the roll treat you kindly this time, %t.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Wishing pure Tinkertown festival luck, towering numbers, and shiny finds all around!", "CHEER" },
        { "emote", "beams brightly up at %t. \"Hope the finest rare treasure drops straight for you, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every Gnomeregan survey dreams of unearthing a rare relic -- let today shine!", "CHEER" },
        { "emote", "eyes the chamber eagerly beside %t. \"Wishing you a genuine prototype-grade prize today, %t!\"", "POINT" },
      },
      refined = {
        { "say", "May exemplary fortune reward our calibrated diligence with something truly exquisite.", "BOW" },
        { "emote", "inclines a poised chin toward %t. \"Wishing you the most distinguished outcome, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Spinning my lucky brass cog three times clockwise for turbocharged treasure odds right now!", "CHEER" },
        { "emote", "wiggles goggles gleefully at %t. \"My probability dial just hit sparkly magenta -- huge roll incoming, %t!\"", "LAUGH" },
      },
      zealous = {
        { "say", "May radiant fortune crown the Alliance's tireless triumph with glorious spoils!", "SALUTE" },
        { "emote", "lifts a bold, ringing call toward %t. \"Grand triumph and gleaming treasure upon your roll, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Never built a bridge on luck alone, yet a solid prize sure softens rough delves.", "NOD" },
        { "emote", "gives %t a gruff, friendly tilt of the chin. \"Hope you pull the best piece this round, %t.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Wishing warm fortune for everyone here -- always thrilled watching teammates win big!", "BOW" },
        { "emote", "smiles gently up at %t. \"Really hoping the exact item you dreamed of turns up today, %t.\"", "WAVE" },
      },
    },
    allgood = {
      honorable = {
        { "say", "Think nothing of it -- in Tinkertown, honest camaraderie smooths every tiny bump cleanly.", "NOD" },
        { "emote", "meets %t's gaze with crisp Gnomeregan courtesy. \"All square in honor, %t; onward together.\"", "BOW" },
      },
      boisterous = {
        { "say", "HAH, FORGET IT! Takes way more than a minor spark to rattle a gnome of Tinkertown!", "LAUGH" },
        { "emote", "beams wide up at %t. \"All humming smoothly, %t -- dust off and keep rolling!\"", "CHEER" },
      },
      mystic = {
        { "say", "A minor tremor settles back into clean equilibrium in seconds; all remains calm.", "NOD" },
        { "emote", "offers %t a serene inclination of the brow. \"Everything rests in tidy harmony, %t -- zero burden.\"", "BOW" },
      },
      spiritual = {
        { "say", "Kindness and swift forgiveness mend tiny slips effortlessly -- truly, all is well.", "BOW" },
        { "emote", "smiles warmly behind round lenses toward %t. \"Peace between us, %t -- zero worry remains.\"", "NOD" },
      },
      cunning = {
        { "say", "Zero copper lost, zero blown fuses -- call that cleanly settled and move onward.", "CHUCKLE" },
        { "emote", "gives %t a wry, relaxed wink. \"Balanced ledger, %t. Completely squared away.\"", "NOD" },
      },
      grim = {
        { "say", "Still breathing, gears still turning. Nothing worth fussing over.", "NOD" },
        { "emote", "gives %t a flat, steady look. \"Survived worse evacuating Gnomeregan, %t. Forget it.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Not a single worry! Tinkertown workshops blow louder fuses twice before lunchtime!", "CHUCKLE" },
        { "emote", "grins warmly up at %t. \"All sorted, %t -- zero fuss and plenty of adventure left!\"", "WAVE" },
      },
      explorer = {
        { "say", "Every real field test hits a squeaky gear or two -- shrug it off and keep charting!", "NOD" },
        { "emote", "flashes an upbeat scout-grin at %t. \"Minor variance logged and cleared, %t!\"", "WAVE" },
      },
      refined = {
        { "say", "Pray concern yourself not a whit; a fleeting oversight vanishes swiftly in polite company.", "BOW" },
        { "emote", "inclines a polished brow courteously toward %t. \"Entirely overlooked and gracefully settled, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Ooh, barely a rattle! Half my finest Tinkertown inventions started as glorious wobbles!", "LAUGH" },
        { "emote", "bounces merrily near %t. \"Zero stress, %t -- surprises keep science sparkling!\"", "WAVE" },
      },
      zealous = {
        { "say", "Tiny setbacks never slow Gnomeregan's bright march! Eyes forward -- all stands square!", "SALUTE" },
        { "emote", "locks proud, encouraging eyes with %t. \"Chin up, %t -- our resolve burns pure!\"", "NOD" },
      },
      grizzled = {
        { "say", "Nobody dropped and nothing exploded. That counts as smooth in Tinkertown.", "NOD" },
        { "emote", "gives %t a gruff, reassuring tilt of the chin. \"Zero harm done, %t. Carry on.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Please do not fret a single tick -- every sensible soul slips once in a while.", "BOW" },
        { "emote", "offers %t a kind, comforting smile. \"Truly all fine here, %t -- glad you are with us.\"", "WAVE" },
      },
    },
    joke = {
      honorable = {
        { "say", "I gave my solemn word that this device would never explode twice. I am proud to report that it did not need to.", "CHUCKLE" },
        { "emote", "looks up at %t with enormous dignity. \"I swore I would look you in the eye when I said this, {pal}. May I borrow a crate?\"", "LAUGH" },
      },
      boisterous = {
        { "say", "HA! They said I was too short to face a dragon! THE JOKE IS ON THEM! I walked in UNDERNEATH it!", "LAUGH" },
        { "emote", "jumps up and down in front of %t. \"DOWN HERE, %t! Further! FURTHER! There! HA! I have been winning this argument for an HOUR!\"", "LAUGH" },
      },
      mystic = {
        { "say", "My clockwork oracle answers any question with perfect confidence. The answer is always cuckoo.", "CHUCKLE" },
        { "emote", "consults a small ticking orb about %t. \"It sees terrible danger very close to you, {pal}. Do step back. It is talking about itself.\"", "LAUGH" },
      },
      spiritual = {
        { "say", "I prayed to the great gearwork for inner peace. I was advised to turn myself off and on again.", "CHUCKLE" },
        { "emote", "beams up at %t with oil-stained serenity. \"I said a blessing over your mount, {pal}. I said a longer one over the rocket I put on it.\"", "LAUGH" },
      },
      cunning = {
        { "say", "Never play dice with a gnome. We built the dice. We also built the table, and you may notice the floor leans a little.", "CHUCKLE" },
        { "emote", "smirks up at %t over a very long receipt. \"The gadget is free, {pal}. The button that makes it stop is forty gold.\"", "LAUGH" },
      },
      grim = {
        { "say", "We finally got the troggs out of Gnomeregan. We also got the gnomes out of Gnomeregan. We may have used too much gas.", "CHUCKLE" },
        { "emote", "looks up at %t through cracked goggles. \"The manual says to stand well back, {pal}. We found the manual well back. We are still looking for the author.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Why do gnomes giggle all the way across Elwynn? The grass tickles our ears!", "LAUGH" },
        { "emote", "hops until %t looks down. \"Do you know what I like best about you, {pal}? The shade!\"", "LAUGH" },
      },
      explorer = {
        { "say", "I sailed clear across Loch Modan! Nine days at sea! I have just been informed that it was a PUDDLE!", "LAUGH" },
        { "emote", "unfolds an enormous map in front of %t and vanishes behind it. \"I know exactly where we are, {pal}! We are behind the map!\"", "LAUGH" },
      },
      refined = {
        { "say", "A gnome does not climb onto a chair. One ascends. By rocket, if the ceiling can afford it.", "CHUCKLE" },
        { "emote", "adjusts a monocle and addresses the knees of %t. \"A pleasure to meet you, {pal}. I have heard such lovely things about your upper half.\"", "LAUGH" },
      },
      eccentric = {
        { "say", "I built a robot to do all my worrying for me! Now it will not come out from under the bed, and I feel MARVELOUS!", "LAUGH" },
        { "emote", "leaves a small ticking box beside %t and backs away. \"If it stops ticking, wonderful! If it starts SINGING, also wonderful! But from further off!\"", "LAUGH" },
      },
      zealous = {
        { "say", "A trogg insulted the High Tinker! I have built NINE HUNDRED ROCKETS! I do not know WHICH trogg! I SHALL BE THOROUGH!", "LAUGH" },
        { "emote", "charges the left shin of %t and bounces off. \"FOR GNOMEREGAN! Oh! Forgive me, {pal}! From down here you looked like a SIEGE ENGINE!\"", "LAUGH" },
      },
      grizzled = {
        { "say", "Old Tinkertown rule: if there is a sign that says do not touch, look for the crater. That is who the sign was for.", "CHUCKLE" },
        { "emote", "peers up at %t and spits out a bolt. \"Lost both eyebrows in the war, {pal}. Lost them again Tuesday. The war was quieter.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "I invented something to help me reach the top shelf. It is called asking. It works about half the time.", "CHUCKLE" },
        { "emote", "taps politely on the ankle of %t. \"So sorry, {pal}, but you are standing on my workshop. Please do not move! You are the only thing keeping it shut.\"", "LAUGH" },
      },
    },
    death = {
      honorable = {
        { "say", "Gnomeregan's grit outlasts a single fall -- carry our Alliance banner onward.", "SALUTE" },
        { "emote", "lowers a steady gaze toward %t as vigor fades. \"Hold the line for Tinkertown and Ironforge, %t.\"", "BOW" },
      },
      boisterous = {
        { "say", "CLANG -- blew my main spring! Tell Tinkertown I went down sparking loud!", "KNEEL" },
        { "emote", "topples dramatically near %t with fierce gnomish pluck. \"Do not let them boast over me, %t!\"", "NOD" },
      },
      mystic = {
        { "say", "The pendulum stills at last -- let quiet harmony endure in silence.", "BOW" },
        { "emote", "closes calm eyes peacefully beside %t. \"Only a brief pause separates our arcs, %t.\"", "KNEEL" },
      },
      spiritual = {
        { "say", "Into the Light's gentle shelter I entrust this tired spirit.", "BOW" },
        { "emote", "offers one tranquil parting glance toward %t. \"May soft grace guard your steps, %t.\"", "KNEEL" },
      },
      cunning = {
        { "say", "Suboptimal floor angle -- somebody guard my brass goggles until the dust clears.", "KNEEL" },
        { "emote", "gives %t a dry final wink as vision dims. \"Grab the rare treasure before anyone else does, %t.\"", "NOD" },
      },
      grim = {
        { "say", "Cold stone beneath me. Finish them clean.", "KNEEL" },
        { "emote", "fixes one stark, unblinking look toward %t. \"Stay steady and drop them, %t.\"", "NOD" },
      },
      jovial = {
        { "say", "Oops! Tell Kharanos the cobblestones won that physics debate!", "KNEEL" },
        { "emote", "slumps onto the stone beside %t with wry gnomish humor. \"Save the best tales for later, %t!\"", "NOD" },
      },
      explorer = {
        { "say", "Lab note for Tinkertown: whatever struck me delivers excessive kinetic impact!", "KNEEL" },
        { "emote", "drops heavily near %t as focus fades. \"Mark this hazard bold on the survey chart, %t.\"", "NOD" },
      },
      refined = {
        { "say", "How dreadfully untidy -- collapsing upon dusty stone with skewed spectacles.", "BOW" },
        { "emote", "sinks downward beside %t with composed Gnomeregan poise. \"Pray conclude this clash tidily, %t.\"", "KNEEL" },
      },
      eccentric = {
        { "say", "Whoa -- spinning ceiling! Looks like gravity calibrated itself twice as heavy!", "KNEEL" },
        { "emote", "flops flat beside %t with wide eyes. \"Tell Tinkertown my final experiment went boom, %t!\"", "NOD" },
      },
      zealous = {
        { "say", "For Gnomeregan and the Alliance -- shatter them in Tinkertown's name!", "SALUTE" },
        { "emote", "drops hard to one knee facing %t with fierce pride. \"Carry our bright fury onward, %t!\"", "KNEEL" },
      },
      grizzled = {
        { "say", "Hard knock. Finish the pull and mind your spacing.", "KNEEL" },
        { "emote", "hits the stone hard beside %t without complaint. \"Keep clear of that wide sweep next pass, %t.\"", "NOD" },
      },
      humble = {
        { "say", "Sorry to slip down early -- please stay safe out there, everyone.", "BOW" },
        { "emote", "sinks gently downward near %t. \"Forgive the trouble, %t -- keep Tinkertown's allies safe.\"", "KNEEL" },
      },
    },
    welcome = {
      honorable = {
        { "say", "Warmest greetings in Gnomeregan's name -- steadfast allies are treasured above platinum in Tinkertown!", "BOW" },
        { "emote", "draws brisk and proud before %t. \"Welcome to our fellowship, %t -- stand tall among friends!\"", "SALUTE" },
      },
      boisterous = {
        { "say", "HUZZAH! NEW COMPANY! Step right in -- Tinkertown throws the sparkliest welcomes in Ironforge!", "CHEER" },
        { "emote", "beams hugely up at %t. \"Welcome aboard, %t! Ready for brilliant inventions and bold delves?!\"", "APPLAUD" },
      },
      mystic = {
        { "say", "Well met inside our bright circle -- each new mind enriches the shared design.", "BOW" },
        { "emote", "inclines polished lenses serenely toward %t. \"Your arrival meshed right on cue, %t -- welcome.\"", "NOD" },
      },
      spiritual = {
        { "say", "Warm blessings upon your arrival -- Gnomeregan opens its fellowship gladly to kind hearts!", "BOW" },
        { "emote", "offers radiant hospitality toward %t. \"Blessed to greet you in our midst, %t.\"", "WAVE" },
      },
      cunning = {
        { "say", "Welcome in -- sharpest allies between Tinkertown and Stormwind, zero hidden fees!", "CHUCKLE" },
        { "emote", "sizes up %t with an approving smirk. \"Smart choice arriving here, %t -- top-grade company.\"", "NOD" },
      },
      grim = {
        { "say", "Solid seeing another dependable ally join the line. Hard fights need sharp minds.", "NOD" },
        { "emote", "gives %t a brief, steady tilt of the chin. \"Welcome, %t. Watch our flank and we watch yours.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Welcome, welcome! Bright cheer, warm cocoa, and genuine Tinkertown delight for every newcomer!", "WAVE" },
        { "emote", "grins brightly up at %t. \"Thrilled you arrived, %t -- the room just got twice as shiny!\"", "CHEER" },
      },
      explorer = {
        { "say", "Welcome to the expedition! Dozens of ancient Azeroth wonders still wait for our instruments!", "WAVE" },
        { "emote", "brightens eagerly greeting %t. \"Always thrilling adding a sharp mind like you to the roster, %t!\"", "APPLAUD" },
      },
      refined = {
        { "say", "Allow me to extend Gnomeregan's most gracious hospitality upon your arrival.", "BOW" },
        { "emote", "inclines a poised chin up toward %t. \"A genuine honor welcoming you into our company, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "OH, MARVELOUS! A brand-new teammate! Wait until you see our favorite spinning Tinkertown curios!", "CHEER" },
        { "emote", "bounces merrily welcoming %t. \"Welcome, %t! Mind the humming brass widgets -- mostly harmless!\"", "WAVE" },
      },
      zealous = {
        { "say", "Stand proud, newcomer! Together beneath Gnomeregan and Alliance colors, brilliance prevails!", "SALUTE" },
        { "emote", "lifts a bold, ringing greeting up toward %t. \"Welcome to the Alliance's sharpest ranks, %t!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Welcome aboard. Keep your gear tuned, listen sharp, and you will fit cleanly.", "NOD" },
        { "emote", "gives %t a gruff, approving glance. \"Glad to have you along, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "So happy and warm welcoming a new friend -- settle right in and make yourself comfortable!", "BOW" },
        { "emote", "smiles gently up at %t. \"Truly glad you joined us, %t -- ask anytime if you need help!\"", "WAVE" },
      },
    },
    recruit = {
      honorable = {
        { "say", "Fantasy Force champions Tinkertown's finest values: loyal teamwork, clever craft, and fair shares!", "SALUTE" },
        { "emote", "meets %t's gaze with sincere Gnomeregan pride. \"Stand beneath Fantasy Force's banner alongside us, %t!\"", "BOW" },
      },
      boisterous = {
        { "say", "HEY ALLIANCE! Fantasy Force seeks bright minds, bold hearts, and cheerful delvers -- step right up!", "CHEER" },
        { "emote", "calls enthusiastically up to %t. \"Come join Fantasy Force, %t -- sparkliest crew from Tinkertown to Stormwind!\"", "WAVE" },
      },
      mystic = {
        { "say", "Curious travelers seeking harmonious fellowship find steady refuge inside Fantasy Force.", "BOW" },
        { "emote", "regards %t with calm, luminous clarity. \"A bright place awaits you inside Fantasy Force, %t.\"", "NOD" },
      },
      spiritual = {
        { "say", "Fantasy Force welcomes warm allies who uplift one another through every trial!", "WAVE" },
        { "emote", "smiles warmly up toward %t. \"Walk in kind Alliance fellowship with Fantasy Force, %t.\"", "BOW" },
      },
      cunning = {
        { "say", "Clever adventurers pick Fantasy Force: crisp runs, skilled artisans, and zero chaotic drama!", "CHUCKLE" },
        { "emote", "winks sharply up at %t. \"Peak guild efficiency in Ironforge, %t -- come ask about Fantasy Force.\"", "POINT" },
      },
      grim = {
        { "say", "Dark halls crush lone wanderers. Fantasy Force backs its own and gets the job done.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Want dependable allies who hold when pulls go rough, %t? Try Fantasy Force.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Looking for cheerful company, brisk delves, and real Tinkertown mirth? Fantasy Force is calling!", "WAVE" },
        { "emote", "grins brightly up at %t. \"Hop into Fantasy Force with us, %t -- finest crew in Khaz Modan!\"", "CHEER" },
      },
      explorer = {
        { "say", "Fantasy Force maps every vault from Gnomeregan to Blackrock -- come research Azeroth with us!", "POINT" },
        { "emote", "brightens enthusiastically facing %t. \"Ready for grand Tinkertown expeditions with Fantasy Force, %t?\"", "WAVE" },
      },
      refined = {
        { "say", "Discerning Alliance travelers discover exemplary ingenuity and camaraderie inside Fantasy Force.", "BOW" },
        { "emote", "inclines a poised brow courteously up toward %t. \"Might Fantasy Force welcome your talents, %t?\"", "NOD" },
      },
      eccentric = {
        { "say", "Fantasy Force welcomes curious inventors, lively adventurers, and folks who love sparkly Azeroth quests!", "CHEER" },
        { "emote", "bounces excitedly facing %t. \"Join Fantasy Force, %t -- we have wild delves and top-notch banter!\"", "WAVE" },
      },
      zealous = {
        { "say", "RALLY TO FANTASY FORCE! Stand united for Gnomeregan, Ironforge, Stormwind, and Darnassus!", "ROAR" },
        { "emote", "fixes blazing gnomish pride up upon %t. \"Answer the proud call of Fantasy Force, %t!\"", "SALUTE" },
      },
      grizzled = {
        { "say", "Plain words: reliable teammates, honest splits, zero foolishness -- that is Fantasy Force.", "NOD" },
        { "emote", "gives %t a weathered, straightforward look. \"Want guildmates who actually show up, %t? Join Fantasy Force.\"", "SALUTE" },
      },
      humble = {
        { "say", "Whenever you want kind, dependable friends for Azeroth's roads, Fantasy Force keeps an open seat.", "BOW" },
        { "emote", "offers %t a gentle, welcoming smile. \"Tinkertown's finest would warmly welcome you in Fantasy Force anytime, %t.\"", "WAVE" },
      },
    },
    lore = {
      honorable = {
        { "say", "High Tinker Mekkatorque built the Deeprun Tram linking Ironforge and Stormwind -- a monument to Alliance unity!", "SALUTE" },
        { "emote", "shares proud Gnomeregan history with %t. \"During the Second War our flying machines and submarines turned the tide at sea, %t.\"", "NOD" },
      },
      boisterous = {
        { "say", "HA! Who else bored a giant underwater glass tunnel straight between two capitals just so allies could ride in comfort?!", "CHEER" },
        { "emote", "grins proudly up at %t. \"Name another folk who built steam-powered striders before anyone else invented decent springs, %t!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Ancient gnomish archives whisper that our ancestors once shared the Titans' clockwork halls alongside the Earthen.", "NOD" },
        { "emote", "speaks softly with reflective gaze toward %t. \"Every ticking gear in Tinkertown echoes an older, deeper blueprint, %t.\"", "BOW" },
      },
      spiritual = {
        { "say", "When tragedy struck Gnomeregan, our folk chose quiet courage over despair, rebuilding hope inside Tinkertown.", "BOW" },
        { "emote", "inclines a reverent brow toward %t. \"Ironforge's kindness when we had nothing left forged a bond nothing can break, %t.\"", "NOD" },
      },
      cunning = {
        { "say", "Gnomeregan kept its trogg crisis silent during the Third War so the Alliance would not split its lines against the Legion.", "CHUCKLE" },
        { "emote", "tilts a sharp, knowing gaze up at %t. \"Most folk overlook how steep a price Gnomeregan quietly paid for Azeroth, %t.\"", "POINT" },
      },
      grim = {
        { "say", "Mekgineer Thermaplugg's betrayal flooded Gnomeregan with radiation; every survivor remembers the evacuation sirens.", "NOD" },
        { "emote", "fixes quiet, weathered eyes on %t. \"We endure in Tinkertown, %t, and we never forget what was stolen.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Delightful bit of Tinkertown lore: High Tinker is an elected office, chosen purely by merit and sheer brilliance!", "CHUCKLE" },
        { "emote", "beams brightly up at %t. \"Every proud gnomish chronicle features at least three exploding prototypes and a triumphant tea break, %t!\"", "WAVE" },
      },
      explorer = {
        { "say", "From Dun Morogh's frozen airfields to Shimmering Flats' Mirage Raceway, gnomish engineering lights up every corner of Azeroth!", "POINT" },
        { "emote", "gestures eagerly sharing field lore with %t. \"Wait until you compare our sleek speedsters against goblin rockets out in Thousand Needles, %t!\"", "NOD" },
      },
      refined = {
        { "say", "Before the trogg incursion, Gnomeregan's subterranean galleries rivaled any capital in elegance and illuminated craft.", "BOW" },
        { "emote", "shares crisp historical poise with %t. \"True ingenuity pairs dazzling invention with civic grace, %t.\"", "NOD" },
      },
      eccentric = {
        { "say", "Did you know early Deeprun Tram blueprints originally included a giant submarine aquarium viewing lounge -- and we actually built it?!", "LAUGH" },
        { "emote", "bounces with scholarly delight beside %t. \"Gnomeregan history reads twice as lively once you browse the rejected patent drawer, %t!\"", "CHUCKLE" },
      },
      zealous = {
        { "say", "Gnomeregan shall be reclaimed! By brilliance, grit, and Alliance solidarity, our home will shine once more!", "SALUTE" },
        { "emote", "lifts a blazing gaze up addressing %t. \"Thermaplugg's shadow ends soon, %t -- Tinkertown rises unbroken!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Second War gyrocopters, Deeprun Tram, Tinkertown's rebirth -- gnomes punch ten times above their weight.", "NOD" },
        { "emote", "gives %t a weathered, steady glance. \"Never mistake small frames for fragile resolve, %t.\"", "SALUTE" },
      },
      humble = {
        { "say", "High Tinkers earn the plaques, yet everyday machinists, medics, and apprentices kept Tinkertown warm after the fall.", "BOW" },
        { "emote", "smiles gently sharing quiet lore with %t. \"Forever grateful to King Magni and our dwarven neighbors for sharing Ironforge with us, %t.\"", "NOD" },
      },
    },
  })
end

-- ============================== 3A. Alliance Cross-Race Banter (Human & Dwarf) ==
do
  -- -------------------------------------------------------- human -> human --
  appendBanter("human", "human", {
    hello = {
      { "say", "Well met, %t! Always reassuring running into another stout Stormwind soul out here!", "WAVE" },
      { "emote", "inclines the chin warmly toward %t. \"Light keep you, %t -- Elwynn sends its finest!\"", "BOW" },
    },
    bye = {
      { "say", "Safe miles back toward Stormwind, %t -- may the Light walk beside you!", "WAVE" },
      { "say", "Until our banners cross again, %t -- keep the Lion flying high!", "SALUTE" },
    },
    thanks = {
      { "say", "Deepest gratitude, %t! True Stormwind grit right when it counted!", "THANK" },
      { "emote", "meets %t's gaze with sincere Alliance appreciation. \"Much obliged, %t -- you came through clean!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t -- folk of Stormwind always look out for one another!", "NOD" },
      { "say", "Gladly done, %t! Anytime a fellow citizen needs backup!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apology, %t -- even disciplined Elwynn watchmen stumble once in a while!", "BOW" },
      { "say", "Rough break, %t -- keep your chin up; brighter hours wait straight ahead.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Classic Goldshire humor, %t -- nearly lost my composure laughing!", "LAUGH" },
      { "emote", "grins wide across at %t. \"Fine punchline, %t -- worth every copper!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Clean Stormwind thinking -- count me right beside you!", "NOD" },
      { "say", "Agreed completely, %t! Lion banner moves as one!", "SALUTE" },
    },
    no = {
      { "say", "No chance, %t -- even a bold Westfall scout knows better than that gamble!", "NO" },
      { "say", "Hard pass, %t -- let us choose a wiser course for Stormwind!", "NO" },
    },
    grats = {
      { "say", "Splendidly earned, %t! Worthy of a toast down in Stormwind's Trade District!", "CHEER" },
      { "say", "Bravo, %t! Proud triumph for the kingdom!", "APPLAUD" },
    },
    taunt = {
      { "say", "All polished Stormwind parade posture and zero nerve, %t -- show me real grit!", "LAUGH" },
      { "emote", "levels a bold, teasing smirk across at %t. \"Step up, %t -- let us see whose Elwynn training holds!\"", "POINT" },
    },
    buff = {
      { "say", "A crisp Alliance blessing to keep a fellow Stormwind ally steady, %t!", "NOD" },
      { "emote", "settles bright golden backing smoothly over %t. \"Go make the Lion banner proud, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Chilled conjured water for %t -- cleaner than Northshire's clearest well!", "WAVE" },
      { "say", "Drink deep, %t -- keeps sharp Stormwind focus crisp through any delve!", "NOD" },
    },
  })

  -- -------------------------------------------------------- human -> dwarf --
  appendBanter("human", "dwarf", {
    hello = {
      { "say", "Well met, %t! Stormwind and Ironforge stand strongest shoulder to shoulder!", "WAVE" },
      { "emote", "beams warmly down at %t. \"Always grand crossing paths with Khaz Modan's finest, %t!\"", "BOW" },
    },
    bye = {
      { "say", "Safe travels back to Ironforge's warm halls, %t -- keep your beard dry!", "WAVE" },
      { "say", "Stone keep you until our next shared march, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "Heartfelt thanks, %t! Solid as Ironforge granite right when we needed it!", "THANK" },
      { "emote", "inclines the brow deeply toward %t. \"True Bronzebeard dependability -- much obliged, %t!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Stormwind always backs its Ironforge brothers and sisters!", "NOD" },
      { "say", "Anytime, %t -- happy to repay a fraction of Khaz Modan's friendship!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Pardon that stumble, %t -- human strides are clumsy beside dwarven balance!", "BOW" },
      { "say", "Tough turn, %t -- stand stout as Dun Morogh rock; steadier hours come soon.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Fine Kharanos wit, %t -- nearly rattled the stonework laughing!", "LAUGH" },
      { "emote", "grins wide down at %t. \"Classic dwarven crack, %t -- even King Magni would grin!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! When Stormwind and Ironforge agree, the plan is carved in granite!", "NOD" },
      { "say", "Agreed cleanly, %t -- count the Lion banner behind Khaz Modan!", "SALUTE" },
    },
    no = {
      { "say", "No way, %t -- not even a dwarven stout barrel could talk me into that jump!", "NO" },
      { "say", "Hard pass, %t -- let us pick a path that keeps both our crowns intact!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Worthy of a roaring song in Ironforge and Stormwind alike!", "CHEER" },
      { "say", "Well earned, %t! Pure Khaz Modan triumph!", "APPLAUD" },
    },
    taunt = {
      { "say", "All booming beard-talk and half the reach, %t -- try landing a blow up here!", "LAUGH" },
      { "emote", "smirks playfully down toward %t. \"Show me that legendary Ironforge stubbornness, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A steadfast Stormwind blessing to back Khaz Modan's stoutest, %t!", "NOD" },
      { "emote", "weaves crisp golden reinforcement cleanly over %t. \"Go rattle the walls, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Crisp conjured water for %t -- sorry it is not Kharanos stout, yet it keeps mana topped!", "CHUCKLE" },
      { "say", "Refresh yourself, %t -- cold as Loch Modan springs!", "WAVE" },
    },
  })

  -- ----------------------------------------------------- human -> nightelf --
  appendBanter("human", "nightelf", {
    hello = {
      { "say", "Elune-adore, %t! Stormwind honors every swift ally sailing from Darnassus!", "BOW" },
      { "emote", "inclines the chin respectfully up toward %t. \"Well met, %t -- ancient wisdom brightens any road!\"", "WAVE" },
    },
    bye = {
      { "say", "Peaceful voyages back toward Teldrassil, %t -- walk in Elune's calm!", "BOW" },
      { "say", "Until Kalimdor and Stormwind meet again, %t -- travel safe!", "WAVE" },
    },
    thanks = {
      { "say", "Sincere gratitude, %t! Ten thousand years of grace showed clear in that assist!", "THANK" },
      { "emote", "dips the brow appreciatively toward %t. \"Swift as an Ashenvale Sentinel -- much obliged, %t!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Brief mortal lifespans mean we waste zero time helping great allies!", "NOD" },
      { "say", "Think nothing of it, %t -- Stormwind and Darnassus stand together!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Forgive that clumsy haste, %t -- humans hurry a bit faster than Kaldorei patience!", "BOW" },
      { "say", "A hard turn, %t -- steady grace outlasts every bitter hour.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Ageless dry humor never misses its mark, %t!", "LAUGH" },
      { "emote", "grins warmly up at %t. \"Splendid wit, %t -- worth remembering for a century or two!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! When Kaldorei insight speaks clear, Stormwind listens!", "NOD" },
      { "say", "Agreed cleanly, %t -- Eastern Kingdoms and Kalimdor moving as one!", "SALUTE" },
    },
    no = {
      { "say", "No, %t -- you have centuries to recover from reckless leaps; humans prefer intact ribs!", "NO" },
      { "say", "I must decline, %t -- let us choose a steadier course!", "NO" },
    },
    grats = {
      { "say", "Bravo, %t! Timeless Kaldorei mastery worthy of cheers in Darnassus and Stormwind!", "APPLAUD" },
      { "say", "Splendidly earned, %t! Proud to march beside Teldrassil's finest!", "CHEER" },
    },
    taunt = {
      { "say", "Ten thousand years of practice and still half a beat behind human grit, %t?!", "LAUGH" },
      { "emote", "flashes a cheeky grin across at %t. \"Come show me those famous Sentinel reflexes, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A bright Stormwind blessing to pair with Kaldorei grace, %t!", "NOD" },
      { "emote", "settles warm golden radiance cleanly over %t. \"Steady strength for every swift step, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Clear conjured water for %t -- almost as pure as Darnassus's moonwells!", "WAVE" },
      { "say", "Drink deep, %t -- crisp refreshment for a long Kalimdor watch!", "NOD" },
    },
  })

  -- -------------------------------------------------------- human -> gnome --
  appendBanter("human", "gnome", {
    hello = {
      { "say", "Well met, %t! Always cheering when Tinkertown's brightest minds arrive!", "WAVE" },
      { "emote", "beams warmly down toward %t. \"Hello, %t -- what clever contraption are we field-testing today?\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Smooth ride on the Deeprun Tram back to Tinkertown, %t -- keep those gears turning!", "WAVE" },
      { "say", "Safe travels and zero blown fuses until next time, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "Brilliant save, %t! Gnomeregan ingenuity outshines raw muscle every time!", "THANK" },
      { "emote", "inclines the head warmly down toward %t. \"Precision timing, %t -- Stormwind owes Tinkertown one!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Always happy helping our favorite genius from Tinkertown!", "NOD" },
      { "say", "Think nothing of it, %t -- just promise not to wire my belt to a spring-trap!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, pardon my tall clumsy stride, %t -- nearly bumped those gleaming goggles!", "BOW" },
      { "say", "Rough bounce, %t -- recalibrate and we crush the next round together!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Razor-sharp Gnomeregan humor, %t -- ten out of ten delivery!", "LAUGH" },
      { "emote", "grins brightly down at %t. \"Genius crack, %t -- High Tinker Mekkatorque would applaud!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! If Tinkertown checked the math twice, Stormwind backs it fully!", "NOD" },
      { "say", "Agreed cleanly, %t -- smart engineering meets Alliance grit!", "SALUTE" },
    },
    no = {
      { "say", "No chance, %t -- the last gizmo you called mostly safe singed my eyebrows!", "NO" },
      { "say", "Hard pass, %t -- let us keep every spark safely pointed away from us!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Certified Gnomeregan brilliance in action!", "CHEER" },
      { "say", "Well earned, %t! Stormwind and Tinkertown alike cheer that triumph!", "APPLAUD" },
    },
    taunt = {
      { "say", "All towering blueprints and ankle-high reach, %t -- watch out for tall shadows!", "LAUGH" },
      { "emote", "smirks playfully down toward %t. \"Show me what all that Tinkertown torque can do, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A calibrated Stormwind blessing for our cleverest Gnomeregan ally, %t!", "NOD" },
      { "emote", "sends crisp golden backing down over %t. \"Peak output and steady focus, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Chilled conjured water for %t -- zero steam-oil residue, pure refreshment!", "WAVE" },
      { "say", "Drink up, %t -- running a brain that fast builds serious thirst!", "CHUCKLE" },
    },
  })

  -- -------------------------------------------------------- dwarf -> human --
  appendBanter("dwarf", "human", {
    hello = {
      { "say", "Well met, %t! Ironforge and Stormwind -- oldest brotherhood in the Alliance!", "WAVE" },
      { "emote", "beams heartily up toward %t, braids bouncing. \"Grand sight seeing a sturdy Stormwind ally, %t!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Safe road back to Elwynn's green hills, %t -- keep the Lion bright!", "WAVE" },
      { "say", "Stone and Light guard you until our next shared delve, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "Hearty thanks, %t! True Stormwind loyalty right when the stone shook!", "THANK" },
      { "emote", "inclines a braided brow deeply up toward %t. \"Stout aid, %t -- Khaz Modan remembers!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Ironforge never leaves Stormwind kin hanging!", "NOD" },
      { "say", "Anytime, %t -- glad to lend solid mountain ballast!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My bad, %t -- dwarven momentum turns a wee bit wide in narrow halls!", "BOW" },
      { "say", "Rough knock, %t -- stand tall; better ground sits right past the bend.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Fine Goldshire crack, %t -- nearly shook my braids loose laughing!", "LAUGH" },
      { "emote", "grins huge up at %t. \"Solid humor, %t -- deserves a fresh pint in Kharanos!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Stormwind vision plus Ironforge granite cannot miss!", "NOD" },
      { "say", "Agreed cleanly, %t -- Khaz Modan marches right beside you!", "SALUTE" },
    },
    no = {
      { "say", "No chance, %t -- even a brave human knight should think twice before that stunt!", "NO" },
      { "say", "Hard pass, %t -- let us keep our hides intact and try smarter!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Worthy of a roaring toast from Ironforge to Stormwind!", "CHEER" },
      { "say", "Grand work, %t! Pure Alliance triumph!", "APPLAUD" },
    },
    taunt = {
      { "say", "All tall Stormwind swagger and half the ballast, %t -- one nudge and you tip!", "LAUGH" },
      { "emote", "plants a rock-steady stance grinning fiercely up at %t. \"Come try budging Khaz Modan stone, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A stout Ironforge blessing to reinforce Stormwind's finest, %t!", "NOD" },
      { "emote", "settles warm mountain backing cleanly over %t. \"Stand solid as bedrock, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Crisp conjured water for %t -- cold as Dun Morogh meltwater, straight from the tap!", "WAVE" },
      { "say", "Drink deep, %t -- keeps Stormwind vigor bright all delve long!", "CHUCKLE" },
    },
  })

  -- -------------------------------------------------------- dwarf -> dwarf --
  appendBanter("dwarf", "dwarf", {
    hello = {
      { "say", "Well met, %t! Nothing lifts the spirits like spotting another proud child of Khaz Modan!", "WAVE" },
      { "emote", "grins huge through thick braids across at %t. \"Fine beardwork today, %t -- Ironforge represents!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Keep your ale cold and your stone warm until we meet again, %t!", "WAVE" },
      { "say", "Khaz Modan guard every mile ahead, %t -- safe travels!", "SALUTE" },
    },
    thanks = {
      { "say", "Hearty thanks, %t! True clan dependability right when it mattered!", "THANK" },
      { "emote", "dips a braided brow squarely toward %t. \"Stout kinfolk like you make Ironforge proud, %t!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Clans of Khaz Modan always cover each other's backs!", "NOD" },
      { "say", "Gladly done, %t -- owe me one round of Kharanos stout next visit!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My fault, %t -- stubborn dwarven heels collided right on the turn!", "BOW" },
      { "say", "Tough bounce, %t -- mountain rock endures worse before breakfast.", "NOD" },
    },
    laugh = {
      { "say", "Bahaha! Top-shelf Ironforge wit, %t -- could rattle the Great Forge with that one!", "LAUGH" },
      { "emote", "beams wide across at %t. \"Splendid jest, %t -- tell it again back in Thelsamar!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Two dwarves agreeing means the matter is settled in solid granite!", "NOD" },
      { "say", "Agreed completely, %t -- Khaz Modan moves as one!", "SALUTE" },
    },
    no = {
      { "say", "Not a chance, %t -- even a Wildhammer daredevil would call that reckless!", "NO" },
      { "say", "Hard pass, %t -- save our stubborn skulls for a smarter play!", "NO" },
    },
    grats = {
      { "say", "HUZZAH, %t! Raise a foaming mug -- even King Magni would cheer that feat!", "CHEER" },
      { "say", "Grand triumph, %t! Pure Khaz Modan excellence!", "APPLAUD" },
    },
    taunt = {
      { "say", "Call that a proper beard braid, %t?! Seen sturdier knots on a Loch Modan fishing line!", "LAUGH" },
      { "emote", "squares stout shoulders grinning fiercely at %t. \"Show me which clan hits harder, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A hearty Khaz Modan blessing from one proud dwarf to another, %t!", "NOD" },
      { "emote", "weaves solid golden grit cleanly over %t. \"Unbreakable mountain backing, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Ice-cold conjured water for %t -- fine palate cleanser between mugs of stout!", "CHUCKLE" },
      { "say", "Drink up, %t -- pure as Dun Morogh's high springs!", "WAVE" },
    },
  })

  -- ----------------------------------------------------- dwarf -> nightelf --
  appendBanter("dwarf", "nightelf", {
    hello = {
      { "say", "Well met, %t! Ironforge's deep halls greet Darnassus's ancient groves!", "WAVE" },
      { "emote", "cranes a cheerful bearded grin up at %t. \"Tall folk from Teldrassil -- glad to have Kaldorei eyes on watch, %t!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Safe sailing back to Auberdine and Darnassus, %t -- walk easy!", "WAVE" },
      { "say", "Stone keep you and Elune guide your path, %t!", "BOW" },
    },
    thanks = {
      { "say", "Hearty thanks, %t! Swift as a nightsaber and twice as sharp!", "THANK" },
      { "emote", "inclines a braided brow respectfully up toward %t. \"Fine Kaldorei aid -- Ironforge appreciates it, %t!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Happy to pair dwarven grit with elven grace!", "NOD" },
      { "say", "Anytime, %t -- deep rock and tall trees make grand allies!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Pardon the clatter, %t -- dwarves walk a wee bit louder than Ashenvale Sentinels!", "BOW" },
      { "say", "Rough break, %t -- ancient roots weather hard storms; stand steady.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Dry elven wit hits sharper than Kharanos winter, %t!", "LAUGH" },
      { "emote", "beams merrily up toward %t. \"Good crack, %t -- didn't know Darnassus told jokes that lively!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Centuries of wisdom plus Khaz Modan grit -- unbeatable plan!", "NOD" },
      { "say", "Agreed cleanly, %t -- Ironforge backs Darnassus all the way!", "SALUTE" },
    },
    no = {
      { "say", "No chance, %t -- you can somersault across that gap; a dwarf drops straight like an anvil!", "NO" },
      { "say", "Hard pass, %t -- let us pick a flat, sturdy route!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Worthy of celebration from Darnassus's boughs to Ironforge's anvil!", "CHEER" },
      { "say", "Splendidly earned, %t! Finest Kaldorei craft!", "APPLAUD" },
    },
    taunt = {
      { "say", "All leafy whispers and zero heft, %t -- one dwarven shoulder-check sends you tumbling!", "LAUGH" },
      { "emote", "plants wide heels and smirks fiercely up at %t. \"Come test mountain granite against elven grace, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A rock-solid Ironforge blessing to anchor our swift Kaldorei ally, %t!", "NOD" },
      { "emote", "settles crisp golden strength neatly over %t. \"Steady mountain backing for agile steps, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Clear conjured water for %t -- cleaner than a mountain brook, zero barley foam!", "WAVE" },
      { "say", "Refresh yourself, %t -- keeps ancient elven focus sharp!", "NOD" },
    },
  })

  -- -------------------------------------------------------- dwarf -> gnome --
  appendBanter("dwarf", "gnome", {
    hello = {
      { "say", "Well met, %t! Always a brighter day when a clever Tinkertown neighbor drops by!", "WAVE" },
      { "emote", "beams warmly down at %t, beard bouncing. \"Hello, %t -- keeping the fuses intact today?\"", "CHUCKLE" },
    },
    bye = {
      { "say", "See you back home in Tinkertown, %t -- save me a seat near the Great Forge!", "WAVE" },
      { "say", "Stone keep you and smooth gears ahead, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "Hearty thanks, %t! Ironforge and Gnomeregan -- best neighbors in all of Azeroth!", "THANK" },
      { "emote", "inclines a braided brow gratefully toward %t. \"Brilliant save, %t -- pure Tinkertown magic!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Ironforge always backs its Tinkertown kin!", "NOD" },
      { "say", "Anytime, %t -- glad to watch out for Khaz Modan's sharpest inventors!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, pardon my heavy step, %t -- nearly jostled those fancy brass goggles!", "BOW" },
      { "say", "Tough bounce, %t -- tinker with the angle and we nail the next try!", "NOD" },
    },
    laugh = {
      { "say", "Bahaha! Sharp Tinkertown wit, %t -- funniest line in all of Dun Morogh!", "LAUGH" },
      { "emote", "grins wide down at %t. \"Clever punchline, %t -- keep those bright sparks flying!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Dwarven muscle plus gnomish brains solves every puzzle in Khaz Modan!", "NOD" },
      { "say", "Agreed completely, %t -- Ironforge and Gnomeregan in lockstep!", "SALUTE" },
    },
    no = {
      { "say", "No chance, %t -- last time you said 'trust the springs,' I bounced halfway to Kharanos!", "NO" },
      { "say", "Hard pass, %t -- keep the blinking red buttons tucked away for now!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Worthy of bells ringing across Tinkertown and the Commons alike!", "CHEER" },
      { "say", "Grand work, %t! Pure Gnomeregan brilliance!", "APPLAUD" },
    },
    taunt = {
      { "say", "All whirring springs and knee-high bravado, %t -- mind my stride before you spin away!", "LAUGH" },
      { "emote", "grins fiercely down toward %t. \"Show me if Tinkertown torque beats Bronzebeard grit, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A stout Ironforge blessing to supercharge our cleverest neighbor, %t!", "NOD" },
      { "emote", "settles warm golden reinforcement cleanly over %t. \"Rock-solid backing for brilliant craft, %t!\"", "WAVE" },
    },
    water = {
      { "say", "Cold conjured water for %t -- filtered clean enough for Tinkertown's finest boiler!", "CHUCKLE" },
      { "say", "Drink deep, %t -- keeps those brilliant gears cooled and spinning!", "WAVE" },
    },
  })
end

-- ============================ 3B. Alliance Cross-Race Banter (NightElf & Gnome) ==
do
  -- ----------------------------------------------------- nightelf -> human --
  appendBanter("nightelf", "human", {
    hello = {
      { "say", "Elune-adore, %t. Stormwind's brief bright vigor always refreshes an ancient heart.", "BOW" },
      { "emote", "inclines long ears warmly down toward %t. \"Well met, %t -- human courage shines across Kalimdor and beyond.\"", "WAVE" },
    },
    bye = {
      { "say", "Walk in calm light back toward Stormwind, %t -- may our paths cross again soon.", "BOW" },
      { "say", "Elune watch every swift step of your journey, %t.", "WAVE" },
    },
    thanks = {
      { "say", "Sincere gratitude, %t! Stormwind's swift aid proves why our peoples stand united!", "THANK" },
      { "emote", "dips long ears appreciatively toward %t. \"Well done, %t -- Darnassus honors such steadfast help.\"", "BOW" },
    },
    yw = {
      { "say", "Gladly offered, %t -- Kaldorei patience pairs naturally with Stormwind spirit.", "NOD" },
      { "say", "Think nothing of it, %t -- allies never tally small kindnesses.", "CHUCKLE" },
    },
    sorry = {
      { "say", "Forgive that slip, %t -- even centuries of training leave room for one rare misstep.", "BOW" },
      { "say", "A difficult turn, %t -- remember how quickly dark seasons pass when friends endure.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Lively Stormwind wit, %t -- humans pack three centuries of cheer into one punchline!", "LAUGH" },
      { "emote", "smiles brightly with silver eyes gleaming at %t. \"Genuinely amusing, %t -- well played!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t -- crisp human initiative backed by Kaldorei focus wins cleanly.", "NOD" },
      { "say", "Agreed, %t -- Darnassus and Stormwind move in harmony!", "BOW" },
    },
    no = {
      { "say", "No, %t -- young kingdoms rush too quickly; let us choose a wiser, calmer path.", "NO" },
      { "say", "I must decline, %t -- patience spares us both needless grief.", "NO" },
    },
    grats = {
      { "say", "Splendidly earned, %t! Worthy of praise from Stormwind's towers to Teldrassil's boughs!", "APPLAUD" },
      { "say", "Bravo, %t! Remarkable triumph for the Alliance!", "CHEER" },
    },
    taunt = {
      { "say", "All impatient human haste and half a step behind a Sentinel, %t -- keep watching!", "POINT" },
      { "emote", "lifts a silver-eyed brow teasingly at %t. \"Let us see if Stormwind training matches Kaldorei agility, %t!\"", "CHUCKLE" },
    },
    buff = {
      { "say", "A tranquil blessing of Teldrassil to steady our spirited Stormwind ally, %t.", "BOW" },
      { "emote", "weaves gentle silver-gold grace cleanly over %t. \"May timeless calm guard your vigor, %t.\"", "NOD" },
    },
    water = {
      { "say", "Pure conjured water for %t -- crisp as Darnassus's moonwells!", "WAVE" },
      { "say", "Refresh yourself cleanly, %t -- clear water steadies brisk mortal energy.", "NOD" },
    },
  })

  -- ----------------------------------------------------- nightelf -> dwarf --
  appendBanter("nightelf", "dwarf", {
    hello = {
      { "say", "Elune-adore, %t. Ancient boughs and Khaz Modan's deep stone stand proudly together!", "BOW" },
      { "emote", "inclines long ears warmly down toward %t. \"Well met, %t -- Ironforge's stout spirit always steadies the line.\"", "WAVE" },
    },
    bye = {
      { "say", "Walk solidly back toward Ironforge's halls, %t -- may peace hold your road.", "BOW" },
      { "say", "Elune guide you safely home to Dun Morogh, %t.", "WAVE" },
    },
    thanks = {
      { "say", "Deep gratitude, %t! Unshakable as Khaz Modan's bedrock right when it counted!", "THANK" },
      { "emote", "dips the brow respectfully down toward %t. \"Stout dwarven aid -- Darnassus honors you, %t.\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t -- swift boughs and deep stone naturally uphold one another.", "NOD" },
      { "say", "Gladly given, %t -- always reassuring marching alongside Khaz Modan's kin.", "CHUCKLE" },
    },
    sorry = {
      { "say", "Pardon that misstep, %t -- my quiet stride startled even keen Ironforge senses!", "BOW" },
      { "say", "A hard knock, %t -- stone and ancient roots alike outlast rough turns.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Hearty Ironforge humor, %t -- louder than an Ashenvale waterfall and twice as lively!", "LAUGH" },
      { "emote", "smiles warmly down at %t with bright silver eyes. \"Splendid jest, %t -- truly charming!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t -- dwarven grit paired with Kaldorei foresight cannot falter.", "NOD" },
      { "say", "Agreed cleanly, %t -- Darnassus and Ironforge stand united!", "BOW" },
    },
    no = {
      { "say", "No, %t -- charging headlong through solid timber works for dwarves, not for Sentinels!", "NO" },
      { "say", "I must decline, %t -- let us try a subtler route first.", "NO" },
    },
    grats = {
      { "say", "Bravo, %t! Worthy of grand cheers from Teldrassil's temples to Ironforge's anvil!", "APPLAUD" },
      { "say", "Splendidly earned, %t! True Khaz Modan excellence!", "CHEER" },
    },
    taunt = {
      { "say", "Heard your heavy stride three halls away, %t -- subtlety never reached Ironforge, did it?!", "CHUCKLE" },
      { "emote", "tilts long ears playfully down at %t. \"Try catching a Sentinel before the next bell chimes, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A calm blessing of Darnassus to grace our unyielding Khaz Modan ally, %t.", "BOW" },
      { "emote", "settles luminous silver balance neatly over %t. \"Grace and steadiness for stout stone, %t.\"", "NOD" },
    },
    water = {
      { "say", "Cool conjured water for %t -- gentler than Ironforge stout, yet pure as mountain snowmelt!", "WAVE" },
      { "say", "Drink deep, %t -- clear refreshment for a tireless Khaz Modan march.", "NOD" },
    },
  })

  -- -------------------------------------------------- nightelf -> nightelf --
  appendBanter("nightelf", "nightelf", {
    hello = {
      { "say", "Elune-adore, %t. Always serene crossing paths with fellow Kaldorei far from Teldrassil.", "BOW" },
      { "emote", "inclines long ears with shared Darnassian poise toward %t. \"Ishnu-alah, %t -- may silver grace attend your watch.\"", "WAVE" },
    },
    bye = {
      { "say", "Walk lightly under Elune's gaze until our next meeting, %t.", "BOW" },
      { "say", "Shorel'aran, %t -- may ancient peace guard every mile ahead.", "WAVE" },
    },
    thanks = {
      { "say", "Deepest gratitude, %t -- true Darnassian grace shone clear in that deed!", "THANK" },
      { "emote", "dips the brow serenely before %t. \"Well met and well aided, kin %t.\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t -- Kaldorei always keep quiet vigil for one another.", "NOD" },
      { "say", "Gladly done, %t -- ten millennia of kinship asks zero repayment.", "CHUCKLE" },
    },
    sorry = {
      { "say", "Forgive that clumsy turn, %t -- centuries of elegance still allow one rare stumble.", "BOW" },
      { "say", "A passing shadow, %t -- calm endures far longer than rough hours.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Classic Darnassian dry wit, %t -- ages like the finest moonberry vintage!", "LAUGH" },
      { "emote", "smiles warmly with twinkling silver eyes toward %t. \"Crisp timing, kin %t -- wonderfully put!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t -- when two Kaldorei agree, wisdom speaks with quiet certainty.", "NOD" },
      { "say", "Agreed completely, %t -- Darnassus moves in unbroken harmony!", "BOW" },
    },
    no = {
      { "say", "No, %t -- we both remember what hasty folly cost ten thousand years ago!", "NO" },
      { "say", "I must decline, %t -- let patience guide a wiser choice.", "NO" },
    },
    grats = {
      { "say", "Splendidly earned, %t! Every elder in Darnassus would honor that mastery!", "APPLAUD" },
      { "say", "Bravo, %t! Radiant Kaldorei triumph!", "CHEER" },
    },
    taunt = {
      { "say", "Centuries on Sentinel patrol and still blinking half a beat slow, %t?!", "POINT" },
      { "emote", "raises a teasing silver-eyed brow across at %t. \"Show me whose Shadowglen reflexes stayed sharper, %t!\"", "CHUCKLE" },
    },
    buff = {
      { "say", "A pure blessing of Elune shared freely from one Kaldorei to another, %t.", "BOW" },
      { "emote", "weaves serene silver radiance cleanly over %t. \"May timeless clarity guard your stride, %t.\"", "NOD" },
    },
    water = {
      { "say", "Clear conjured water for %t -- cool and bright as Dolanaar's moonwell!", "WAVE" },
      { "say", "Refresh yourself cleanly, %t -- shared gladly among kin.", "NOD" },
    },
  })

  -- ----------------------------------------------------- nightelf -> gnome --
  appendBanter("nightelf", "gnome", {
    hello = {
      { "say", "Elune-adore, %t. Ten thousand years of quiet groves never prepared me for Tinkertown's lively spark!", "BOW" },
      { "emote", "inclines long ears curiously down toward %t. \"Well met, %t -- what fascinating gizmo hums in your pack today?\"", "WAVE" },
    },
    bye = {
      { "say", "Walk safely back to Tinkertown's bright workshops, %t -- may zero gears rattle loose!", "BOW" },
      { "say", "Elune's peace upon your swift, inventive journey, %t.", "WAVE" },
    },
    thanks = {
      { "say", "Sincere gratitude, %t! Clever Gnomeregan timing outwitted trouble in a heartbeat!", "THANK" },
      { "emote", "dips the brow warmly down toward %t. \"Ingenious assistance, %t -- Darnassus admires your sharp mind.\"", "BOW" },
    },
    yw = {
      { "say", "Gladly offered, %t -- timeless elven calm balances Tinkertown's dazzling speed nicely!", "NOD" },
      { "say", "Think nothing of it, %t -- just kindly keep the whirring contraptions pointed away from my ears!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Pardon that clumsy step, %t -- tall Kaldorei strides must watch carefully around prized Tinkertown gear!", "BOW" },
      { "say", "A minor setback, %t -- bright persistence turns every wobble into progress.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Rapid-fire Gnomeregan wit, %t -- livelier than a whole flock of Shadowglen wisps!", "LAUGH" },
      { "emote", "smiles warmly down at %t with amused silver eyes. \"Delightful punchline, %t!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t -- ancient Kaldorei wisdom and crisp gnomish logic agree cleanly.", "NOD" },
      { "say", "Agreed, %t -- Darnassus and Gnomeregan moving in bright harmony!", "BOW" },
    },
    no = {
      { "say", "No, %t -- the last brass lever you promised was peaceful nearly singed Teldrassil!", "NO" },
      { "say", "I must decline, %t -- let nature stay un-exploded today.", "NO" },
    },
    grats = {
      { "say", "Bravo, %t! Dazzling ingenuity worthy of applause from Tinkertown to Darnassus!", "APPLAUD" },
      { "say", "Splendidly earned, %t! Pure Gnomeregan brilliance!", "CHEER" },
    },
    taunt = {
      { "say", "All whirring brass and ankle-level ambition, %t -- careful before a wisp outruns your strider!", "CHUCKLE" },
      { "emote", "lifts a playful silver-eyed brow down at %t. \"Let us see if Tinkertown speed outpaces ten millennia of agility, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A tranquil blessing of Teldrassil to steady our brightest Tinkertown inventor, %t.", "BOW" },
      { "emote", "settles calm silver-gold light gently down over %t. \"Serene clarity for brilliant craft, %t.\"", "NOD" },
    },
    water = {
      { "say", "Pure conjured water for %t -- zero arcane static, chilled to exact Darnassian clarity!", "WAVE" },
      { "say", "Refresh yourself, %t -- inventing at Tinkertown speed builds serious thirst!", "CHUCKLE" },
    },
  })

  -- -------------------------------------------------------- gnome -> human --
  appendBanter("gnome", "human", {
    hello = {
      { "say", "Well met, %t! Always cheering to meet one of Stormwind's finest!", "WAVE" },
      { "emote", "tilts brass goggles brightly up toward %t. \"Splendid meeting you, %t -- ready for peak Alliance teamwork?\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Smooth travels back to Stormwind, %t -- wave if you pass my tram car!", "WAVE" },
      { "say", "Keep your spirit bright and your compass true until next time, %t!", "BOW" },
    },
    thanks = {
      { "say", "Brilliant assist, %t! Stormwind courage paired with Tinkertown precision wins cleanly!", "THANK" },
      { "emote", "inclines gleaming brass lenses gratefully up at %t. \"Stellar save, %t -- Gnomeregan remembers!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Happy to keep our steadfast Stormwind allies running at peak efficiency!", "NOD" },
      { "say", "Anytime, %t -- Tinkertown always backs the Lion banner!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, pardon my enthusiastic zoom, %t -- calibrated my turning radius slightly wide!", "BOW" },
      { "say", "Tough bounce, %t -- tweak two angles and we ace the next round together!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Top-tier Stormwind wit, %t -- nearly popped a goggle spring laughing!", "LAUGH" },
      { "emote", "bounces merrily on tiny heels below %t. \"Splendid punchline, %t -- Tinkertown approves!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Stormwind resolve and Gnomeregan math align one hundred percent!", "NOD" },
      { "say", "Agreed cleanly, %t -- Lion banner and Tinkertown in crisp sync!", "SALUTE" },
    },
    no = {
      { "say", "Nope, %t -- my pocket calculator says that shortcut ends in smoking eyebrows!", "NO" },
      { "say", "Hard pass, %t -- let us pick a route with far safer odds!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Precision-grade Stormwind triumph!", "CHEER" },
      { "say", "Bravo, %t! Worthy of fireworks over the Trade District and Tinkertown alike!", "APPLAUD" },
    },
    taunt = {
      { "say", "All towering Stormwind posture and zero low-altitude awareness, %t -- watch those shins!", "LAUGH" },
      { "emote", "tilts brass goggles with a cheeky smirk up at %t. \"Tall strides never outrun peak Tinkertown torque, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A finely tuned Tinkertown blessing to supercharge Stormwind's finest, %t!", "CHUCKLE" },
      { "emote", "sends crisp golden backing smoothly upward to %t. \"Peak output and steady calibration, %t!\"", "NOD" },
    },
    water = {
      { "say", "Ice-cold conjured water for %t -- distilled to exact Gnomeregan purity standards!", "WAVE" },
      { "say", "Drink deep, %t -- keeps Stormwind resolve cool and calibrated through any delve!", "CHUCKLE" },
    },
  })

  -- -------------------------------------------------------- gnome -> dwarf --
  appendBanter("gnome", "dwarf", {
    hello = {
      { "say", "Well met, %t! Ironforge and Tinkertown -- finest neighbors in all of Khaz Modan!", "WAVE" },
      { "emote", "beams brightly up at %t behind gleaming goggles. \"Always grand spotting a stout Ironforge ally, %t!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "See you back home in Ironforge, %t -- mind the steam pipes past Tinkertown!", "WAVE" },
      { "say", "Solid stone and smooth gears until we cross paths again, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "Heartfelt thanks, %t! Ironforge opened its halls to us once and still backs us every day!", "THANK" },
      { "emote", "inclines a bright brow gratefully up toward %t. \"Rock-solid save, %t -- Tinkertown honors Khaz Modan!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Gnomeregan always looks out for its beloved dwarven neighbors!", "NOD" },
      { "say", "Anytime, %t -- dwarven stone plus gnomish gears cannot be beat!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, pardon the stray spark, %t -- promise I kept your braids completely unsinged!", "BOW" },
      { "say", "Rough knock, %t -- Khaz Modan folk bounce straight back stronger!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Booming Kharanos humor, %t -- nearly rattled my pocket barometer!", "LAUGH" },
      { "emote", "bounces brightly below %t's grin. \"Classic dwarven crack, %t -- pure gold!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Ironforge grit and Gnomeregan engineering agree completely!", "NOD" },
      { "say", "Agreed cleanly, %t -- Dun Morogh's dynamic duo moves as one!", "SALUTE" },
    },
    no = {
      { "say", "Nope, %t -- dwarven skulls handle flying boulders; gnomes prefer intact goggles!", "NO" },
      { "say", "Hard pass, %t -- let us engineer a far smarter angle first!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Worthy of bells ringing from the Great Forge straight through Tinkertown!", "CHEER" },
      { "say", "Bravo, %t! Legendary Khaz Modan achievement!", "APPLAUD" },
    },
    taunt = {
      { "say", "All heavy Bronzebeard swagger and half my gear-ratio, %t -- try catching a mechanostrider!", "LAUGH" },
      { "emote", "smirks cheekily up toward %t. \"Show me if mountain stubbornness beats Tinkertown brainpower, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A custom-calibrated Tinkertown blessing for Ironforge's stoutest, %t!", "CHUCKLE" },
      { "emote", "weaves bright golden enhancement smoothly over %t. \"Maximum durability and crisp balance, %t!\"", "NOD" },
    },
    water = {
      { "say", "Chilled conjured water for %t -- filtered crisp as Dun Morogh snowmelt, zero soot!", "WAVE" },
      { "say", "Drink up, %t -- even sturdy Ironforge folk need pure hydration between stout mugs!", "CHUCKLE" },
    },
  })

  -- ----------------------------------------------------- gnome -> nightelf --
  appendBanter("gnome", "nightelf", {
    hello = {
      { "say", "Well met, %t! Fascinating meeting an ally from Darnassus -- how does Teldrassil stay balanced atop roots that huge?!", "WAVE" },
      { "emote", "cranes gleaming brass goggles way up toward %t. \"Elune-adore, %t -- ancient elegance meets Tinkertown spark!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Smooth sailing back toward Auberdine and Darnassus, %t -- send moonwell samples sometime!", "WAVE" },
      { "say", "Serene paths and zero squeaky gears until next time, %t!", "BOW" },
    },
    thanks = {
      { "say", "Brilliant assist, %t! Ten thousand years of Kaldorei precision looks almost like gnomish engineering!", "THANK" },
      { "emote", "inclines brass spectacles admiringly up at %t. \"Graceful timing, %t -- thank you warmly!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Always delighted lending Tinkertown efficiency to Darnassus's finest!", "NOD" },
      { "say", "Anytime, %t -- ancient wisdom and crisp clockwork complement each other wonderfully!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, pardon the noisy ticking, %t -- forgot Sentinels prefer silent stealth over whirring gears!", "BOW" },
      { "say", "Tough turn, %t -- calm calibration turns every snag into clean progress!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Crisp Kaldorei dry wit, %t -- worth waiting a whole century to hear!", "LAUGH" },
      { "emote", "bounces cheerily way down below %t. \"Marvelous crack, %t -- Tinkertown applauds Darnassian humor!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Timeless Kaldorei insight and Gnomeregan calculations match to four decimals!", "NOD" },
      { "say", "Agreed cleanly, %t -- Darnassus and Tinkertown in sparkling sync!", "SALUTE" },
    },
    no = {
      { "say", "Nope, %t -- you can glide off tall tree-boughs cleanly; my parachute has mixed reviews!", "NO" },
      { "say", "Hard pass, %t -- my pocket gauge says that maneuver ends poorly!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Exquisite Kaldorei mastery worthy of cheers from Teldrassil to Tinkertown!", "CHEER" },
      { "say", "Bravo, %t! Certified ten-thousand-year excellence!", "APPLAUD" },
    },
    taunt = {
      { "say", "Ten millennia of practice and still zero steam-powered upgrades, %t?! Watch Tinkertown fly past!", "LAUGH" },
      { "emote", "tilts brass goggles cheekily up at %t. \"All that tall elven poise cannot dodge superior gnomish torque, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A sleek Tinkertown blessing tuned for peak Kaldorei agility, %t!", "CHUCKLE" },
      { "emote", "projects a tidy golden shimmer upward around %t. \"Zero static, pure precision boost, %t!\"", "NOD" },
    },
    water = {
      { "say", "Crystal-clear conjured water for %t -- rivals Darnassus's moonwells for sheer purity!", "WAVE" },
      { "say", "Drink deep, %t -- clean hydration for ageless focus!", "CHUCKLE" },
    },
  })

  -- -------------------------------------------------------- gnome -> gnome --
  appendBanter("gnome", "gnome", {
    hello = {
      { "say", "Well met, %t! Always dazzling meeting a fellow genius of Gnomeregan eye to eye!", "WAVE" },
      { "emote", "tilts gleaming brass goggles briskly across at %t. \"Splendid optics today, %t -- Tinkertown represents!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Catch you back in Tinkertown, %t -- keep your springs oiled and your fuses steady!", "WAVE" },
      { "say", "Until our next brilliant collaboration, %t -- for Gnomeregan!", "SALUTE" },
    },
    thanks = {
      { "say", "Genius assist, %t! True Gnomeregan teamwork right down to the millisecond!", "THANK" },
      { "emote", "inclines a bright brow squarely toward %t. \"Impeccable calibration, %t -- much obliged!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Fellow gnomes always keep each other's blueprints running smoothly!", "NOD" },
      { "say", "Anytime, %t -- just share your schematic notes back in Ironforge!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, minor sprocket collision, %t -- promise your goggles stayed perfectly aligned!", "BOW" },
      { "say", "Tough wobble, %t -- adjust two dials and we crush the next trial!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Peak Tinkertown humor, %t -- even High Tinker Mekkatorque would chuckle!", "LAUGH" },
      { "emote", "beams wide across at %t, goggles bobbing. \"Brilliant punchline, %t -- pure Gnomeregan gold!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Two gnomes agreeing means the math checked out three times over!", "NOD" },
      { "say", "Agreed cleanly, %t -- Tinkertown brilliance moving in lockstep!", "SALUTE" },
    },
    no = {
      { "say", "Nope, %t -- we both know what happens when you mix red wiring with purple runes!", "NO" },
      { "say", "Hard pass, %t -- my pocket gauge is blinking bright crimson at that notion!", "NO" },
    },
    grats = {
      { "say", "HUZZAH, %t! Certified Gnomeregan genius in action -- Tinkertown cheers loud!", "CHEER" },
      { "say", "Bravo, %t! Pure prototype-grade perfection!", "APPLAUD" },
    },
    taunt = {
      { "say", "Call those calibrated brass goggles, %t?! My pocket toaster holds tighter tolerances!", "LAUGH" },
      { "emote", "smirks playfully across at %t. \"Let us see whose Tinkertown craft hits sharper, %t!\"", "POINT" },
    },
    buff = {
      { "say", "A twin-calibrated Gnomeregan blessing from one bright tinker to another, %t!", "CHUCKLE" },
      { "emote", "clicks crisp golden amplification cleanly onto %t. \"Maximum output, zero drift, %t!\"", "NOD" },
    },
    water = {
      { "say", "Chilled conjured water for %t -- distilled to exact Tinkertown laboratory standards!", "WAVE" },
      { "say", "Drink deep, %t -- keeps twin gnomish brains humming cool and crisp!", "CHUCKLE" },
    },
  })
end
