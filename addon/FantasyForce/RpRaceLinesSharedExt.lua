-- FantasyForce RP lines, shared extension (RpRaceLinesSharedExt.lua): additive sibling data file loaded right after
-- RpRaceLinesSkyborne.lua. Appends into ns.RpRaceLines.RACE_LINES.SHARED and ns.RpRaceLines.BANTER without editing
-- RpRaceLines.lua:
--   1. Missing 5 SHARED keys (laugh, yes, no, setting, vibe) for the 8 non-Skyborne races
--      (Troll, Orc, Tauren, Scourge, Human, Dwarf, NightElf, Gnome) x 13 voices x 2 lines = 1,040 lines
--   2. Alliance -> Skyborne cross-race banter (human, dwarf, nightelf, gnome -> skyborne x 12 kinds x 2 lines = 96 lines)
-- Pure 7-bit ASCII, gender-neutral, weapon-agnostic, indoor-safe, zero living-only Scourge leaks, zero avian-myth
-- Skyborne wording, zero ANIM_ECHO, Lua 5.1 safe.

local _, ns = ...
local RL = type(ns) == "table" and ns.RpRaceLines
if not RL then return end

RL.RACE_LINES = RL.RACE_LINES or {}
RL.RACE_LINES.SHARED = RL.RACE_LINES.SHARED or {}
RL.BANTER = RL.BANTER or {}

local function appendSharedRace(raceKey, byKey)
  for key, byVoice in pairs(byKey) do
    local byRace = RL.RACE_LINES.SHARED[key]
    if not byRace then byRace = {}; RL.RACE_LINES.SHARED[key] = byRace end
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

-- ------------------------------------------------------------------ Troll --
do
  appendSharedRace("Troll", {
    laugh = {
      honorable = {
        { "say", "Ha! A fine jest, {pal} -- even Vol'jin's council would smile at that!", "LAUGH" },
        { "emote", "taps a carved tusk with warm mirth toward %t. \"Well spoken! Good laughter steadies the Darkspear heart.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke rattled every mask in Sen'jin Village!", "LAUGH" },
        { "emote", "slaps both long knees and beams wide at %t. \"Oh, loud and golden! Tell another one right now!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... even the quiet loa found amusement in those words.", "CHUCKLE" },
        { "emote", "rattles a small strand of knucklebones softly toward %t. \"The spirits enjoy a sharp riddle when one lands.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Joy is good mojo -- let the loa hear how bright our spirits stay!", "LAUGH" },
        { "emote", "touches a belt charm with genuine warmth toward %t. \"Laughter blesses a gathering faster than incense.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- sly enough to make Bwonsamdi grin! I admire clean wit.", "CHUCKLE" },
        { "emote", "tilts the tusks with a knowing smirk at %t. \"Sharp punchline, {pal}. Worth at least three copper.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry shot. Rare enough in hard times.", "CHUCKLE" },
        { "emote", "lets a brief glint of amusement cross a weathered brow toward %t. \"Fair enough. Needed a laugh.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, my sides -- finest laugh since the last Echo Isles feast!", "LAUGH" },
        { "emote", "grins wide enough to show every tusk at %t. \"Classic! Keep that bright juju rolling, {pal}!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That line beats every wild tale from Stranglethorn to Durotar!", "LAUGH" },
        { "emote", "jots a grinning tally in a trail scroll beside %t. \"Gold-grade humor on the road!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- crisp Zandali timing, delivered with commendable poise.", "CHUCKLE" },
        { "emote", "inclines a painted brow with dry approval toward %t. \"Most entertaining, {pal}.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! My voodoo beads nearly hopped straight off my collar at that one!", "LAUGH" },
        { "emote", "wiggles long fingers merrily toward %t. \"Pure comedic mojo -- ten out of ten!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! Bold mirth shakes the halls and unnerves every foe of the Darkspear!", "LAUGH" },
        { "emote", "lifts a proud, grinning gaze toward %t. \"Fierce spirits and fierce laughter!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Solid crack. Better than half the grumbling on watch.", "CHUCKLE" },
        { "emote", "gives %t a scarred, lopsided grin. \"All right, {pal} -- you got me on that one.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for bringing such warm cheer to the company!", "LAUGH" },
        { "emote", "smiles gently beneath painted tusks toward %t. \"Kind laughter makes every mile easier, {pal}.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye, {pal}. A Darkspear oath holds true -- you have my word.", "NOD" },
        { "emote", "touches two fingers to a tusk and then the chest before %t. \"Agreed with honor.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Beat the drums and let us move -- count this troll all in!", "CHEER" },
        { "emote", "thumps a wide chest enthusiastically toward %t. \"You bet, {pal}! Full steam!\"", "NOD" },
      },
      mystic = {
        { "say", "Yes. The bones settled clean and true on that choice.", "NOD" },
        { "emote", "traces a calm mojo sign in the air toward %t. \"The loa agree -- so do I.\"", nil },
      },
      spiritual = {
        { "say", "Yes, with the blessing of the loa and a steady heart.", "NOD" },
        { "emote", "inclines the painted brow serenely toward %t. \"May good spirits walk beside our agreement.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- smart odds and clean profit. Count me in.", "NOD" },
        { "emote", "flicks a knucklebone neatly into a palm at %t. \"Deal, {pal}. Sharp thinking.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Enough talk -- let us get it done.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Agreed. Stay alert.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Ya, for sure! Sounds like a grand time from start to finish!", "NOD" },
        { "emote", "beams brightly and flashes a thumb up toward %t. \"Right beside you, {pal}!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes indeed! Mark that trail -- I am ready to go!", "NOD" },
        { "emote", "taps a weathered travel pouch eagerly at %t. \"Smart call, {pal}!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. A thoroughly sensible decision.", "NOD" },
        { "emote", "offers %t a composed, dignified tilt of the head. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Even my lucky shrunken charm is bobbing up and down!", "NOD" },
        { "emote", "snaps long fingers twice in bright delight toward %t. \"Brilliant plan, {pal}!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For the Darkspear and victory -- no hesitation!", "SALUTE" },
        { "emote", "raises a determined fist toward %t. \"Agreed! Let none stand in our way!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Solid plan, zero wasted steps.", "NOD" },
        { "emote", "gives %t a curt veteran tap to the brow. \"Copy that, {pal}.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your steady judgment, {pal}.", "NOD" },
        { "emote", "folds long hands warmly toward %t. \"Happy to stand with you on that.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No, {pal}. Darkspear honor demands a wiser choice than that.", "NO" },
        { "emote", "lifts an open, steady palm toward %t. \"I must refuse -- let us seek a cleaner path.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no way! Not even for a mountain of Echo Isles fish!", "NO" },
        { "emote", "crosses both long arms with a loud grin at %t. \"Hard pass, {pal}! Try again!\"", "NO" },
      },
      mystic = {
        { "say", "No. The bones rolled dark on that road.", "NO" },
        { "emote", "draws a quiet warding mark in the air before %t. \"Bad mojo waits down that turn -- step back.\"", nil },
      },
      spiritual = {
        { "say", "No -- the loa counsel patience over reckless haste.", "NO" },
        { "emote", "presses a calm hand over a tusk charm before %t. \"Forgive me, yet my spirit says turn aside.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Bad juju, worse payoff, and too many teeth in the trap.", "NO" },
        { "emote", "leans back with a sly smirk at %t. \"Nice try, {pal} -- this troll reads the fine print.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. That plan feeds Bwonsamdi early.", "NO" },
        { "emote", "holds %t's gaze with cold certainty. \"Pass. Think sharper.\"", "NO" },
      },
      jovial = {
        { "say", "Nah, {pal}! Even a cheerful troll knows when to walk the other way!", "NO" },
        { "emote", "raises both palms playfully toward %t. \"Let us skip that mess and keep our tusks intact!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like a quick trip into a raptor pit!", "NO" },
        { "emote", "draws an imaginary X in the air before %t. \"Nope -- better trails exist!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Far too clumsy an arrangement.", "NO" },
        { "emote", "raises one poised brow calmly at %t. \"Regrettably, no -- wholly unwise.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! My mojo beads just clacked together in loud protest!", "NO" },
        { "emote", "steps back a pace, flicking both wrists at %t. \"Abort, {pal}! That smells like hex-trouble!\"", "NO" },
      },
      zealous = {
        { "say", "NO! Darkspear strength does not bend to weak ideas!", "NO" },
        { "emote", "sets a proud jaw squarely before %t. \"Refused! Aim higher than that!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Seen that stunt end badly twice already.", "NO" },
        { "emote", "folds both arms with a flat veteran glare at %t. \"Hard pass. Next plan.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, {pal}, yet I think we stay safer choosing another way.", "NO" },
        { "emote", "offers a gentle, polite gesture toward %t. \"Pardon my caution -- perhaps a kinder option waits.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "scans the chamber walls with quiet Darkspear vigilance. \"Old stone holds old echoes -- keep your stance true.\"", "NOD" },
        { "say", "Look closely at this place, %t -- every corner tells what walked here before us.", "POINT" },
      },
      boisterous = {
        { "emote", "turns a wide circle, long arms spread to take in the whole hall. \"Now THIS is a proper stage for Darkspear glory!\"", "WAVE" },
        { "say", "Get a load of these surroundings, %t! Makes Sen'jin's huts look tiny!", "CHEER" },
      },
      mystic = {
        { "emote", "holds a carved charm still, listening to unseen whispers in the dust. \"The air here remembers every footstep that crossed it.\"", nil },
        { "say", "Do you feel the old mojo humming in these walls, %t? Listen before you speak.", "NOD" },
      },
      spiritual = {
        { "emote", "touches two fingers to the floor in quiet respect to the spirits of the place. \"Every ground belongs to the loa in its own way.\"", "BOW" },
        { "say", "Walk softly through this chamber, %t -- ancient places deserve steady manners.", "NOD" },
      },
      cunning = {
        { "emote", "measures every doorway, shadow, and ledge with sharp yellow eyes. \"Two good exits, three tight blind spots -- handy to know.\"", "POINT" },
        { "say", "Always size up the room before trouble knocks, %t -- watch who owns the high ground.", "CHUCKLE" },
      },
      grim = {
        { "emote", "sweeps a hard gaze across every dark corner and archway. \"Cold stone, stale air, plenty of ambush niches. Stay sharp.\"", "NOD" },
        { "say", "Tight space and heavy shadows, %t. Keep your back to solid rock.", "POINT" },
      },
      jovial = {
        { "emote", "looks all around with a cheerful, tusky grin. \"Quite the scenery we stumbled into today -- almost makes me want to hang a hammock!\"", "CHUCKLE" },
        { "say", "Look at the craft on these walls, %t! We Darkspear really get around!", "WAVE" },
      },
      explorer = {
        { "emote", "traces a weathered carving on a nearby pillar with bright curiosity. \"Fascinating stonework and strange acoustics -- logging every bit of it!\"", "POINT" },
        { "say", "Check out the layout around us, %t -- nothing back on the Echo Isles was built like this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the architecture with calm, measured poise. \"Not quite Zuldazar's golden terraces, yet the hall carries real weight.\"", "NOD" },
        { "say", "Observe the surroundings closely, %t -- a place always reveals its builders.", "BOW" },
      },
      eccentric = {
        { "emote", "taps a stone block twice and listens intently to the echo. \"Aha! Hollow resonance right there -- this room has fantastic dramatic acoustics!\"", "CHUCKLE" },
        { "say", "Smell that odd dusty draft drifting past, %t? Pure ancient-ruin seasoning!", "WAVE" },
      },
      zealous = {
        { "emote", "stands tall, scanning the arena with fierce Darkspear pride. \"Stone or sand, this ground answers to bold hearts today!\"", "SALUTE" },
        { "say", "Mark this hall well, %t -- soon it rings with our triumph!", "POINT" },
      },
      grizzled = {
        { "emote", "checks footing, choke points, and loose rubble with veteran calm. \"Decent floor, cramped doorway. Fought in far worse.\"", "NOD" },
        { "say", "Read the room before the fight starts, %t. Bad footing drops careless folk.", nil },
      },
      humble = {
        { "emote", "looks around with soft wonder beneath lowered tusks. \"So many grand, strange corners in Azeroth -- grateful to see them.\"", "BOW" },
        { "say", "Quietly taking this place in beside you feels special, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands poised, listening to the steady hush of the moment. \"Good company and honest air -- the calm before worthy deeds.\"", "NOD" },
        { "say", "The spirit feels true and steady right here, %t. Proud to share this watch.", "BOW" },
      },
      boisterous = {
        { "emote", "grins wide and lets energy crackle in both long arms. \"Can you feel that electric buzz in the air?! Good times are coming!\"", "CHEER" },
        { "say", "Wild energy right now, %t! My tusks are practically humming!", "WAVE" },
      },
      mystic = {
        { "emote", "tilts the head as if hearing distant drums beneath the floor. \"The veil sits quiet and bright right now -- a rare balance.\"", nil },
        { "say", "Do you sense that hush in the mojo, %t? Moments like this always precede something memorable.", "NOD" },
      },
      spiritual = {
        { "emote", "rests both palms gently together in quiet thankfulness. \"A gentle peace lingers here -- may the loa keep it warm.\"", "BOW" },
        { "say", "The mood feels kind and unhurried with you beside me, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a sly smile play across painted tusks. \"That prickle in the air? Means either shiny loot or sweet trouble is close.\"", "CHUCKLE" },
        { "say", "Sharp energy in the room today, %t -- prime weather for clever folk.", "NOD" },
      },
      grim = {
        { "emote", "stands still as carved granite, ears attuned to every quiet scrape. \"Still air before the storm. Never let your guard drop.\"", "NOD" },
        { "say", "Heavy quiet here, %t. Stay ready.", nil },
      },
      jovial = {
        { "emote", "rocks lightly on both toes with an easy, infectious grin. \"Oh, now THIS is top-shelf mojo -- warm company and bright spirits!\"", "WAVE" },
        { "say", "Tell me you feel these good vibes too, %t! Best crew in Azeroth!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the moment with sparkling, restless excitement. \"That unmistakable tingle right before a big discovery -- nothing beats it!\"", "CHEER" },
        { "say", "Whole place feels charged with adventure right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "folds both hands with serene poise. \"A remarkably pleasant hush -- composed, clear, and wholly agreeable.\"", "NOD" },
        { "say", "One savors an atmosphere this well-balanced, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "waves outstretched fingers through the air like testing soup steam. \"Ooh! Tingly mojo with a hint of mystery -- today's mood is deluxe!\"", "CHUCKLE" },
        { "say", "Hold still, %t -- do you feel that fizzy sparkle floating right past our ears?!", "WAVE" },
      },
      zealous = {
        { "emote", "draws upright, fierce conviction shining in bright eyes. \"Charged with purpose! This is the hush right before glory!\"", "SALUTE" },
        { "say", "Feel that fire rising in the air, %t! Nothing ahead can stand against us!", "CHEER" },
      },
      grizzled = {
        { "emote", "exhales slowly, shoulders relaxed yet watchful. \"Calm stretch. Take a quiet moment while nobody is swinging.\"", "NOD" },
        { "say", "Steady mood, steady boots, %t. Good enough for me.", nil },
      },
      humble = {
        { "emote", "smiles warmly, letting the peaceful pause settle in. \"Simply glad to share a quiet breath of calm with good folk.\"", "BOW" },
        { "say", "There is a kind, easy warmth in the air with you here, %t.", "WAVE" },
      },
    },
  })
end

-- -------------------------------------------------------------------- Orc --
do
  appendSharedRace("Orc", {
    laugh = {
      honorable = {
        { "say", "Ha! A worthy jest -- even Grommash Hold would ring with that!", "LAUGH" },
        { "emote", "strikes a fist lightly against the chest with warm mirth toward %t. \"Well struck! Honest laughter strengthens the clans.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke hit harder than a charging wolf!", "LAUGH" },
        { "emote", "slaps a massive thigh and roars with delight at %t. \"Oh, glorious! Say it louder for the back row!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... even the stern ancestors smile when true wit lands.", "CHUCKLE" },
        { "emote", "tilts a scarred brow with quiet amusement toward %t. \"Sharp words carry their own spark.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Glad hearts honor the ancestors as surely as bold deeds!", "LAUGH" },
        { "emote", "lays a warm palm over the heart toward %t. \"Laughter clears the dust from the spirit, {pal}.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- razor timing! Almost clever enough for the Cleft of Shadow.", "CHUCKLE" },
        { "emote", "shows a dry, tusky smirk toward %t. \"Not bad at all, {pal}. Sharp wit pays well.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry bite. Rare enough on this road.", "CHUCKLE" },
        { "emote", "lets a brief, weathered grin soften a hard jaw toward %t. \"All right. That earned a laugh.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, by my tusks -- best laugh since the last Orgrimmar feast!", "LAUGH" },
        { "emote", "beams wide, shoulders shaking merrily toward %t. \"Brilliant, {pal}! Keep those coming!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That joke beats every wild story from Durotar to Alterac!", "LAUGH" },
        { "emote", "grins brightly at %t while tapping a travel pack. \"Finest humor on the trail!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- crisp, disciplined wit. Most refreshing.", "CHUCKLE" },
        { "emote", "inclines the heavy brow politely with dry amusement toward %t. \"Well delivered, {pal}.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! Almost dropped my pack laughing at that one!", "LAUGH" },
        { "emote", "bounces eagerly on heavy boots toward %t. \"Pure comedic thunder -- bravo!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! Loud spirits shatter enemy morale before the first charge!", "LAUGH" },
        { "emote", "raises a proud, triumphant grin toward %t. \"Mirth fit for champions of the Horde!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Good crack. Beats listening to rookies whine about blisters.", "CHUCKLE" },
        { "emote", "gives %t a scarred veteran's smirk. \"Fair shot, {pal}. Needed that.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for lifting everyone's spirits so warmly!", "LAUGH" },
        { "emote", "smiles kindly beneath sturdy tusks toward %t. \"Good cheer is a rare blessing on a hard march.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye. My word stands as firm as Orgrimmar's iron gates.", "NOD" },
        { "emote", "strikes a fist firmly to the chest before %t. \"Agreed with honor -- Lok'tar!\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Full charge -- count this orc in twice over!", "CHEER" },
        { "emote", "slams both fists together with a fierce grin at %t. \"Zug zug! Let us smash it!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. The ancestors' silence confirms our path is true.", "NOD" },
        { "emote", "traces a quiet assenting sign toward %t. \"The spirits lean with us -- agreed.\"", nil },
      },
      spiritual = {
        { "say", "Yes, with honor and the ancestors' blessing.", "NOD" },
        { "emote", "inclines the brow solemnly toward %t. \"May the spirits strengthen our shared resolve.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- smart odds and clean leverage. Done.", "NOD" },
        { "emote", "taps a scarred knuckle thoughtfully toward %t. \"Clever call, {pal}. Count me in.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Less talking, more doing.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Agreed. Move sharp.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Zug zug! Sounds grand from start to finish!", "NOD" },
        { "emote", "flashes a broad tusky grin toward %t. \"Right behind you, {pal}!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes indeed! Plot the route -- I am ready!", "NOD" },
        { "emote", "adjusts a worn shoulder pack eagerly toward %t. \"Spot-on call, {pal}!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. A disciplined and sound judgment.", "NOD" },
        { "emote", "offers %t a measured inclination of the head. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Even my lucky Frostwolf tooth agrees!", "NOD" },
        { "emote", "claps both big hands excitedly toward %t. \"Brilliant idea, {pal} -- onward!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! Victory or glory -- never hesitation!", "SALUTE" },
        { "emote", "lifts a blazing, determined fist toward %t. \"Agreed! For the clans!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Plain clan plan, solid odds.", "NOD" },
        { "emote", "gives %t a curt Horde veteran tap to the temple. \"Copy that. Ready.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your steady lead, {pal}.", "NOD" },
        { "emote", "lays a respectful hand over the heart toward %t. \"Happy to do my part.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No. Clan honor demands a steadier course than that.", "NO" },
        { "emote", "lifts a firm, cautionary palm toward %t. \"I must decline -- choose a worthier path.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- NO chance! Even a sleepy peon sees that trap coming!", "NO" },
        { "emote", "crosses thick forearms with a booming grin at %t. \"Hard pass! Give me a real plan!\"", "NO" },
      },
      mystic = {
        { "say", "No. The ancestors warn against stepping that way.", "NO" },
        { "emote", "raises a steady palm to halt the thought before %t. \"That trail bends toward ruin -- turn back.\"", nil },
      },
      spiritual = {
        { "say", "No -- wisdom asks that we hold back from folly.", "NO" },
        { "emote", "presses a calm fist to the chest before %t. \"Forgive me, yet my oath forbids that step.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Sloppy angle, thin reward, heavy risk.", "NO" },
        { "emote", "leans back with a dry smirk at %t. \"Pass, {pal} -- I do not buy crooked bargains.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Reckless moves cost blood we cannot spare.", "NO" },
        { "emote", "meets %t's eyes with iron finality. \"Pass. Think cleaner.\"", "NO" },
      },
      jovial = {
        { "say", "Nope, {pal}! Even a bold orc knows when to dodge a bad idea!", "NO" },
        { "emote", "lifts both big hands cheerfully toward %t. \"Let us pick a road with fewer bruises!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like a canyon with no way back out!", "NO" },
        { "emote", "marks a quick cross in the air before %t. \"Nope -- smarter trails wait nearby!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Wholly unsuited to our purpose.", "NO" },
        { "emote", "raises one steady brow calmly at %t. \"Regrettably, no -- far too crude.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! My gut just growled louder than a Durotar boar in protest!", "NO" },
        { "emote", "steps back a pace, waving both hands at %t. \"Abort, {pal}! Bad vibes all over that one!\"", "NO" },
      },
      zealous = {
        { "say", "NO! True warriors do not settle for flawed tactics!", "NO" },
        { "emote", "sets a proud jaw squarely before %t. \"Refused! Demand cleaner discipline!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Tried that once in Alterac. Never again.", "NO" },
        { "emote", "folds thick arms with a flat veteran glare at %t. \"Hard pass. Next idea.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, {pal}, yet I believe we stay safer turning aside here.", "NO" },
        { "emote", "offers a respectful, quiet gesture toward %t. \"Pardon me -- perhaps another course serves us better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "surveys the surrounding stone with steady clan vigilance. \"Hard walls, honest ground -- worthy enough for warriors to stand upon.\"", "NOD" },
        { "say", "Take the measure of this place, %t -- know where you stand before steel rings.", "POINT" },
      },
      boisterous = {
        { "emote", "plants wide boots and grins at the towering room. \"Big halls, strong echoes, plenty of room to brawl -- love it!\"", "WAVE" },
        { "say", "Look around here, %t! Makes the Valley of Strength feel downright cozy!", "CHEER" },
      },
      mystic = {
        { "emote", "rests a calloused hand against cool stone, eyes half shut. \"Old battles leave a hum in the rock; this place remembers much.\"", nil },
        { "say", "Listen beneath the noise, %t -- even quiet halls speak to those who pay heed.", "NOD" },
      },
      spiritual = {
        { "emote", "inclines the head in solemn respect to the ground beneath. \"Far from Nagrand's grass, yet the spirits watch even here.\"", "BOW" },
        { "say", "Hold steady in these halls, %t -- the ancestors walk wherever our boots carry honor.", "NOD" },
      },
      cunning = {
        { "emote", "counts every archway, blind corner, and narrow choke with sharp eyes. \"Good ambush lines, tight retreat -- worth noting early.\"", "POINT" },
        { "say", "Read the walls before you read the enemy, %t -- terrain wins half the fight.", "CHUCKLE" },
      },
      grim = {
        { "emote", "scans dark corners and ceiling spans with a hard, silent eye. \"Cold stone, narrow exits. Keep your flank covered.\"", "NOD" },
        { "say", "Heavy air and tight walls, %t. Watch every shadow.", "POINT" },
      },
      jovial = {
        { "emote", "looks around with a broad, cheerful grin. \"Quite the grand hall we wandered into -- almost makes me miss Orgrimmar's red dust!\"", "CHUCKLE" },
        { "say", "Look at this backdrop, %t! A proper orc expedition always finds the best spots!", "WAVE" },
      },
      explorer = {
        { "emote", "studies the stonework and distant corridors with eager focus. \"Distinct masonry, crisp echoes -- every corner of Azeroth tells a new chapter!\"", "POINT" },
        { "say", "Check out the scale of this place, %t -- nothing in Durotar was carved like this!", "WAVE" },
      },
      refined = {
        { "emote", "takes in the hall with dignified, unhurried poise. \"Sturdy craftsmanship and solemn proportion -- respectable architecture indeed.\"", "NOD" },
        { "say", "Observe the structure around us, %t -- stone speaks plainly of its makers.", "BOW" },
      },
      eccentric = {
        { "emote", "thumps a fist gently on a nearby column to test the ring. \"Ooh, solid acoustic boom! Shout once in here and it echoes twice!\"", "CHUCKLE" },
        { "say", "Notice how the air curls around those pillars, %t? Fascinating draft patterns!", "WAVE" },
      },
      zealous = {
        { "emote", "stands tall, sweeping a fierce gaze across the arena. \"Whatever fortress stands before us, orcish resolve commands this floor!\"", "SALUTE" },
        { "say", "Look around and claim this ground, %t -- soon it rings with our warcry!", "POINT" },
      },
      grizzled = {
        { "emote", "checks the floor grit, doorways, and sightlines with practiced calm. \"Solid ground, tight choke. Worked in worse holds.\"", "NOD" },
        { "say", "Know your footing before the pull, %t. Slippery stone beats pride every time.", nil },
      },
      humble = {
        { "emote", "looks around quietly with grounded gratitude. \"Every distant hall reminds me how vast Azeroth truly is.\"", "BOW" },
        { "say", "It means much to see places like this alongside steady friends, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands steady as iron, eyes clear and calm. \"A resolute hush settles over us -- the quiet strength of sworn kin.\"", "NOD" },
        { "say", "The air feels honorable and steady right here, %t. Good company for any watch.", "BOW" },
      },
      boisterous = {
        { "emote", "cracks big knuckles with a bright, booming grin. \"Can you feel that battle-hum in the air?! My blood is singing!\"", "CHEER" },
        { "say", "Roaring good energy right now, %t! Ready to shake the walls!", "WAVE" },
      },
      mystic = {
        { "emote", "pauses with a lifted hand as if sensing distant thunder. \"The air sits taut and listening -- change gathers just out of sight.\"", nil },
        { "say", "Do you feel that quiet weight in the room, %t? The ancestors grow watchful before big turns.", "NOD" },
      },
      spiritual = {
        { "emote", "lays a calm palm over the chest, eyes peaceful. \"A grounded calm rests upon us -- let us hold that peace.\"", "BOW" },
        { "say", "The spirit feels warm and steady with you near, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "smirks dryly while reading the room's quiet tension. \"That sharp edge in the air? Means opportunity is ten paces ahead.\"", "CHUCKLE" },
        { "say", "Good tension here today, %t -- sharp folk thrive on moods like this.", "NOD" },
      },
      grim = {
        { "emote", "stands rigid and alert, jaw set against the silence. \"Too quiet. Calm never lasts long on a war road.\"", "NOD" },
        { "say", "Heavy stillness here, %t. Stay poised.", nil },
      },
      jovial = {
        { "emote", "grins warmly, shoulders loose and spirits sky-high. \"Oh, now THIS is a grand mood -- honest kin and bright energy!\"", "WAVE" },
        { "say", "Tell me you feel these fine spirits too, %t! Best company in the Horde!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the hushed moment with bright, restless curiosity. \"That sweet charge right before the next big turn -- love every second of it!\"", "CHEER" },
        { "say", "Whole room feels alive with mystery right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "stands composed with quiet, dignified stillness. \"A remarkably poised atmosphere -- steady, clear, and free of clamor.\"", "NOD" },
        { "say", "One welcomes a composed quiet like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "sniffs the air twice with an enthusiastic grin. \"Ooh! Crisp tension with a dash of pure adventure -- today's mood gets top marks!\"", "CHUCKLE" },
        { "say", "Wait, %t -- do you feel that buzzy spark dancing around us right now?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts a proud chin, fierce fire burning in the gaze. \"Electric with destiny! This is the hush before glorious conquest!\"", "SALUTE" },
        { "say", "Feel that surging fire in the room, %t! No foe can withstand our fury!", "CHEER" },
      },
      grizzled = {
        { "emote", "lets out a slow, steady sigh, alert yet easy. \"Quiet spell. Enjoy the calm while nobody is yelling.\"", "NOD" },
        { "say", "Steady mood, steady squad, %t. All a veteran asks.", nil },
      },
      humble = {
        { "emote", "smiles gently, appreciative of the calm company. \"Peaceful moments like this remind me what we fight to protect.\"", "BOW" },
        { "say", "There is a warm, welcome calm here with you, %t.", "WAVE" },
      },
    },
  })
end

-- ----------------------------------------------------------------- Tauren --
do
  appendSharedRace("Tauren", {
    laugh = {
      honorable = {
        { "say", "Ha! A warm jest -- even Cairne's elders on High Rise would smile at that!", "LAUGH" },
        { "emote", "dips the great horns with deep mirth toward %t. \"Well spoken! Honest laughter honors the Earth Mother.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke shook the dust clean off my hooves!", "LAUGH" },
        { "emote", "stamps a wide hoof and beams brightly down at %t. \"Oh, marvelous! Tell another one right now!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... even the quiet winds between the mesas carry a smile for that.", "CHUCKLE" },
        { "emote", "tilts a horned head with serene amusement toward %t. \"Wisdom often wears a playful mask.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Glad spirits bless the Earth Mother's children wherever we walk!", "LAUGH" },
        { "emote", "lays a broad palm over the heart with gentle warmth toward %t. \"Kind mirth heals weariness faster than herbs.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- dry as Barrens dust and twice as sharp! Fine timing.", "CHUCKLE" },
        { "emote", "rubs a curved horn tip with a sly grin toward %t. \"Cleverly turned, {pal}.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry shot. Needed that.", "CHUCKLE" },
        { "emote", "lets a brief rumble of quiet amusement pass beneath lowered horns toward %t. \"Fair hit.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, my ribs -- finest laugh since the last Mulgore harvest gathering!", "LAUGH" },
        { "emote", "swings broad shoulders merrily, horns bobbing toward %t. \"Splendid! Keep that warm cheer coming, {pal}!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That line tops every tall tale from Red Cloud Mesa to Feralas!", "LAUGH" },
        { "emote", "grins warmly down at %t while patting a trail satchel. \"Finest humor on the road!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- understated, warm, and impeccably timed.", "CHUCKLE" },
        { "emote", "inclines the broad brow with dignified amusement toward %t. \"Most diverting, {pal}.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! Almost rattled my braided beads straight off my horns!", "LAUGH" },
        { "emote", "hops lightly on wide hooves, eyes sparkling at %t. \"Pure comedic thunder -- bravo!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! Joyful hearts carry the Earth Mother's thunder into every fight!", "LAUGH" },
        { "emote", "lifts a proud, beaming gaze toward %t. \"Grand humor for steadfast kin!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Solid crack. Better than listening to centaur howling on watch.", "CHUCKLE" },
        { "emote", "gives %t a weathered, lopsided grin. \"All right, {pal} -- you earned that one.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for sharing such gentle warmth with us all!", "LAUGH" },
        { "emote", "smiles kindly beneath lowered horns toward %t. \"A warm laugh lightens every heavy pack.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye, {pal}. A shu'halo word holds like Thunder Bluff's mesas.", "NOD" },
        { "emote", "lays a broad hand over the heart before %t. \"Agreed with honor -- walk tall.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Stamp the floor and let us roll -- count this tauren all in!", "CHEER" },
        { "emote", "thumps a wide chest enthusiastically toward %t. \"You bet, {pal}! Full stampede!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. The Earth Mother's calm affirms our path.", "NOD" },
        { "emote", "traces a gentle spiral sign in the air toward %t. \"The spirits agree -- so do I.\"", nil },
      },
      spiritual = {
        { "say", "Yes, in harmony with the Earth Mother and our kin.", "NOD" },
        { "emote", "dips the horns serenely toward %t. \"May gentle peace walk beside our choice.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- steady odds and solid footing. Count me in.", "NOD" },
        { "emote", "taps a horn tip knowingly toward %t. \"Wise trail, {pal}. Settled.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Enough talk -- let us see it through.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Agreed. Hold firm.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Yes indeed! Sounds wonderful from start to finish!", "NOD" },
        { "emote", "beams down warmly and lifts a big thumb toward %t. \"Right beside you, {pal}!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes! Mark the trail -- these hooves are ready!", "NOD" },
        { "emote", "checks a leather map case eagerly toward %t. \"Smart call, {pal}!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. A thoughtful and balanced judgment.", "NOD" },
        { "emote", "offers %t a composed dip of the horns. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Even my favorite lucky totem charm agrees!", "NOD" },
        { "emote", "claps broad palms together brightly toward %t. \"Splendid plan, {pal}!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For the tribes and the Earth Mother -- no hesitation!", "SALUTE" },
        { "emote", "lifts a firm, proud fist toward %t. \"Agreed! Let us stand unshaken!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Plain plan, honest ground.", "NOD" },
        { "emote", "gives %t a curt veteran's tap to the brow. \"Copy that, {pal}.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your steady guidance, {pal}.", "NOD" },
        { "emote", "folds big hands gently toward %t. \"Always happy to help however I may.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No, {pal}. Shu'halo honor asks for a steadier road than that.", "NO" },
        { "emote", "raises a calm, steady palm toward %t. \"I must decline -- let us choose wiser footing.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no way! Not even a stampede of kodo could push me into that!", "NO" },
        { "emote", "crosses massive arms with a booming grin at %t. \"Hard pass, {pal}! Pick another trail!\"", "NO" },
      },
      mystic = {
        { "say", "No. The earth beneath our hooves warns against that step.", "NO" },
        { "emote", "holds a quiet warding palm before %t. \"That path leads off balance -- step aside.\"", nil },
      },
      spiritual = {
        { "say", "No -- the Earth Mother teaches patience over reckless haste.", "NO" },
        { "emote", "presses a serene hand over the heart before %t. \"Forgive me, yet my spirit turns from that.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Thin footing, bad angle, and zero reward.", "NO" },
        { "emote", "leans back with a dry smirk at %t. \"Nice try, {pal} -- a wise hunter spots the snare.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Careless steps cost lives we cannot replace.", "NO" },
        { "emote", "holds %t's gaze with heavy finality. \"Pass. Think steadier.\"", "NO" },
      },
      jovial = {
        { "say", "Nope, {pal}! Even an easygoing tauren draws the line right there!", "NO" },
        { "emote", "lifts both big hands playfully toward %t. \"Let us pick a gentler road and keep our horns whole!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like a cliffside ledge with loose gravel!", "NO" },
        { "emote", "marks a warning X in the air before %t. \"Nope -- better trails exist!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Wholly lacking in prudence.", "NO" },
        { "emote", "raises one calm brow gently at %t. \"Regrettably, no -- far too hasty.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! Both ears just swiveled straight back in protest!", "NO" },
        { "emote", "steps back a pace, waving wide hands at %t. \"Abort, {pal}! That plan smells like Grimtotem mischief!\"", "NO" },
      },
      zealous = {
        { "say", "NO! The tribes do not trade wisdom for sloppy folly!", "NO" },
        { "emote", "plants wide hooves squarely before %t. \"Refused! Demand better than that!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Watched that stunt go wrong in Thousand Needles once.", "NO" },
        { "emote", "folds broad arms with a flat veteran glare at %t. \"Hard pass. Next idea.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, {pal}, yet I think we stay safer choosing a quieter way.", "NO" },
        { "emote", "offers a gentle, respectful gesture toward %t. \"Pardon my hesitation -- perhaps another choice serves better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "rests steady hooves on the stone, ears alert to every subtle echo. \"Far from Mulgore's grass, yet honest ground holds our stance.\"", "NOD" },
        { "say", "Take the measure of these walls, %t -- even enclosed halls have a pulse of their own.", "POINT" },
      },
      boisterous = {
        { "emote", "looks up at the vaulted ceiling and grins broadly. \"Finally, a doorway tall enough that my horns do not scrape the beam!\"", "WAVE" },
        { "say", "Check out this grand hall, %t! Makes a Thunder Bluff longhouse look snug!", "CHEER" },
      },
      mystic = {
        { "emote", "presses one hoof gently against the stone, listening downward. \"Even carved rock remembers the mountain it came from.\"", nil },
        { "say", "Feel the quiet stillness beneath the floor, %t -- the Earth Mother's bones lie under every stone.", "NOD" },
      },
      spiritual = {
        { "emote", "lowers the horns gently in silent respect for this place. \"Every chamber rests upon the Earth Mother's patience.\"", "BOW" },
        { "say", "Walk mindfully through these halls, %t -- ancient places remember how guests tread.", "NOD" },
      },
      cunning = {
        { "emote", "measures the arches, narrow doorways, and blind corners with calm eyes. \"Good sightlines, tight bottlenecks -- handy to notice early.\"", "POINT" },
        { "say", "Read the walls before the rush begins, %t -- big frames need clear exits.", "CHUCKLE" },
      },
      grim = {
        { "emote", "sweeps a heavy, silent gaze across every darkened archway. \"Cold rock and tight walls. Keep your back clear.\"", "NOD" },
        { "say", "Cramped air and deep shadows, %t. Stay sharp.", "POINT" },
      },
      jovial = {
        { "emote", "looks all around with wide, warm curiosity, ears twitching. \"Quite the stonework we wandered into today -- sturdy enough to hold a whole herd!\"", "CHUCKLE" },
        { "say", "Look at this setting, %t! Never a boring mile when we travel together!", "WAVE" },
      },
      explorer = {
        { "emote", "examines the carved pillars and distant halls with bright interest. \"Remarkable masonry and clear acoustics -- logging every landmark!\"", "POINT" },
        { "say", "Take in the craft around us, %t -- nothing back on Red Cloud Mesa looks quite like this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the chamber with calm, dignified stillness. \"Measured proportions and timeless stonework -- deeply grounding.\"", "NOD" },
        { "say", "Observe the artistry of this hall, %t -- stone keeps the memory of patient hands.", "BOW" },
      },
      eccentric = {
        { "emote", "taps a hoof gently on the floor and listens to the thrum. \"Aha! Solid limestone echo -- gives our footsteps a marvelous drumbeat!\"", "CHUCKLE" },
        { "say", "Notice how the draft curls around those corners, %t? Like a miniature canyon in here!", "WAVE" },
      },
      zealous = {
        { "emote", "stands tall as a standing stone, eyes sweeping the hall. \"Mountain stone or deep vault, the tribes claim this ground with courage!\"", "SALUTE" },
        { "say", "Mark this arena well, %t -- soon it echoes with our stand!", "POINT" },
      },
      grizzled = {
        { "emote", "checks floor traction and doorway clearances with veteran calm. \"Firm floor, narrow choke. Held worse passes.\"", "NOD" },
        { "say", "Know the ground under your boots before the fight starts, %t.", nil },
      },
      humble = {
        { "emote", "gazes around with quiet reverence beneath lowered horns. \"Seeing new corners of Azeroth always reminds me how small we are.\"", "BOW" },
        { "say", "Grateful to share the quiet wonder of places like this with you, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands tall and unhurried, ears calm in the steady hush. \"A grounded peace settles over us -- the stillness of kin who trust one another.\"", "NOD" },
        { "say", "The mood feels steady and honest here, %t. Proud to walk beside you.", "BOW" },
      },
      boisterous = {
        { "emote", "inhales deeply and lets a bright grin rumble in the chest. \"Can you feel that grand energy rising in here?! Something memorable is coming!\"", "CHEER" },
        { "say", "Mighty good spirits right now, %t! Ready to shake the stone!", "WAVE" },
      },
      mystic = {
        { "emote", "closes both eyes briefly, attuning to the quiet rhythm of the room. \"The air rests in balance -- neither haste nor slumber.\"", nil },
        { "say", "Do you feel that gentle stillness around us, %t? The spirits watch calmly today.", "NOD" },
      },
      spiritual = {
        { "emote", "folds broad hands over the heart in serene gratitude. \"A warm tranquility fills this moment -- let us carry it kindly.\"", "BOW" },
        { "say", "There is a gentle peace in the air with you beside me, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a quiet smirk soften a watchful gaze. \"That faint hum of tension? Means good fortune is lurking close.\"", "CHUCKLE" },
        { "say", "Sharp mood in the room today, %t -- steady folk always come out ahead.", "NOD" },
      },
      grim = {
        { "emote", "stands immobile as mesa rock, listening to the hush. \"Too still. Calm never lasts long before trouble.\"", "NOD" },
        { "say", "Heavy quiet here, %t. Keep your wits close.", nil },
      },
      jovial = {
        { "emote", "sways cheerfully on sturdy hooves with a bright grin. \"Oh, now THIS is fine company -- warm hearts and easy laughter!\"", "WAVE" },
        { "say", "Tell me you feel these bright spirits too, %t! Best trail-kin in Azeroth!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the expectant hush with eager eyes. \"That crisp thrill right before discovering what lies round the bend!\"", "CHEER" },
        { "say", "Whole room feels charged with adventure right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "holds a serene, unhurried posture in the quiet air. \"A wonderfully composed atmosphere -- tranquil and unhurried.\"", "NOD" },
        { "say", "One truly values a calm stretch like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "twitches both ears cheerfully while tasting the quiet mood. \"Ooh! Cozy calm with a tiny spark of mystery -- top-notch atmosphere!\"", "CHUCKLE" },
        { "say", "Hold still a second, %t -- do you feel that warm hum floating through the room?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts the horns high with bright, resolute conviction. \"Charged with purpose! This is the calm right before triumph!\"", "SALUTE" },
        { "say", "Feel that rising strength in the air, %t! Nothing ahead can bend us!", "CHEER" },
      },
      grizzled = {
        { "emote", "lets shoulders drop slightly, alert yet relaxed. \"Quiet stretch. Enjoy the calm while nobody is charging.\"", "NOD" },
        { "say", "Steady mood, steady kin, %t. That is plenty.", nil },
      },
      humble = {
        { "emote", "smiles softly, letting the peaceful pause linger. \"Simply thankful for a quiet moment beside kind company.\"", "BOW" },
        { "say", "There is a comforting warmth in the air with you here, %t.", "WAVE" },
      },
    },
  })
end

-- ---------------------------------------------------------------- Scourge --
-- Strict Undead biology rule: ZERO living-only biology words (breath, breathe, breathing, lungs, heartbeat, pulse,
-- sweat, warm blood, blush, chest heaving, alive, tonight).
do
  appendSharedRace("Scourge", {
    laugh = {
      honorable = {
        { "say", "Ha! A sharp jest -- even Lordaeron's old court would have applauded that!", "LAUGH" },
        { "emote", "inclines a pale brow with dry courtesy toward %t. \"Well struck! Mirth outlives even the grave.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! Careful -- laugh any harder and my jaw hinge will pop loose!", "LAUGH" },
        { "emote", "claps bony hands together with loud delight at %t. \"Oh, splendid! Almost rattled a rib loose!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... dark irony still has a crisp echo in these cold halls.", "CHUCKLE" },
        { "emote", "lets pale eyes glint with quiet amusement toward %t. \"Even shadows appreciate a sharp turn of phrase.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Mirth endures even when mortality fades -- glad to hear it!", "LAUGH" },
        { "emote", "rests pale fingers over the chest in quiet warmth toward %t. \"A bright jest warms cold bones.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- dry as Apothecary powder and twice as wicked! Bravo.", "CHUCKLE" },
        { "emote", "tilts a skeletal grin toward %t. \"Sharp wit, {pal}. Worth keeping around.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Dark enough to amuse a corpse. Rare.", "CHUCKLE" },
        { "emote", "lets a thin, cold smirk cross a gaunt jaw toward %t. \"Fair hit. Needed that.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, my aching ribs -- best crack since the Undercity's last quiet evening!", "LAUGH" },
        { "emote", "grins brightly, bony shoulders shaking merrily toward %t. \"Marvelous, {pal}! Keep those coming!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That joke beats every grim rumor from Tirisfal to Stratholme!", "LAUGH" },
        { "emote", "taps a weathered travel journal with bright amusement beside %t. \"Peak gallows humor!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- deliciously mordant wit, delivered with Lordaeron polish.", "CHUCKLE" },
        { "emote", "inclines a poised, gaunt brow politely toward %t. \"Most diverting, {pal}.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! My collarbone just clicked in three-part harmony at that punchline!", "LAUGH" },
        { "emote", "wiggles bony fingers merrily toward %t. \"Pure necrotic comedy -- brilliant!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! Cold mirth strikes deeper dread into the living than any warhorn!", "LAUGH" },
        { "emote", "lifts a fierce, triumphant grin toward %t. \"Glorious dark cheer for the Forsaken!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Good dry shot. Better than listening to Scarlet zealots preach.", "CHUCKLE" },
        { "emote", "gives %t a scarred, lopsided smirk. \"All right, {pal} -- you got me.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for bringing such welcome brightness to cold company!", "LAUGH" },
        { "emote", "offers a gentle, crooked smile toward %t. \"Kind laughter reminds us of better days.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye. A Forsaken's oath holds past death itself -- you have my word.", "NOD" },
        { "emote", "presses a steady, pale hand to the chest before %t. \"Agreed with honor.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Rattle the bones and roll out -- count this corpse all in!", "CHEER" },
        { "emote", "snaps bony knuckles together with a wide grin at %t. \"You bet, {pal}! Let us wreck it!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. The shadows lean in quiet agreement.", "NOD" },
        { "emote", "traces a cool dark sigil in the air toward %t. \"The veil affirms it -- agreed.\"", nil },
      },
      spiritual = {
        { "say", "Yes, with steady will and unbroken purpose.", "NOD" },
        { "emote", "inclines a solemn brow toward %t. \"May enduring resolve guide our shared choice.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- clean leverage and zero wasted effort. Settled.", "NOD" },
        { "emote", "taps a gaunt temple with an approving glint at %t. \"Smart angle, {pal}. Count me in.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Done talking -- act.", "NOD" },
        { "emote", "locks pale, unflinching eyes with %t. \"Agreed. Move cleanly.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Yes indeed! Sounds grand -- count these rattling bones in!", "NOD" },
        { "emote", "flashes a cheerful skeletal thumb up toward %t. \"Right behind you, {pal}!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes! Mark the map -- zero fatigue means endless miles!", "NOD" },
        { "emote", "adjusts a travel satchel eagerly toward %t. \"Spot-on call, {pal}!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. A lucid and impeccably reasoned judgment.", "NOD" },
        { "emote", "offers %t a crisp, aristocratic tilt of the head. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Even my spare Apothecary vial rattled yes!", "NOD" },
        { "emote", "snaps bony fingers brightly toward %t. \"Brilliant plan, {pal} -- onward!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For the Forsaken and triumph -- never hesitation!", "SALUTE" },
        { "emote", "raises a resolute fist toward %t. \"Agreed! Nothing halts the undying!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Solid plan, clean odds.", "NOD" },
        { "emote", "gives %t a curt veteran tap to the brow. \"Copy that. Ready.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your thoughtful judgment, {pal}.", "NOD" },
        { "emote", "folds pale hands respectfully toward %t. \"Happy to do my part beside you.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No. Even the dead keep standards higher than that.", "NO" },
        { "emote", "raises a calm, cautionary pale hand toward %t. \"I must decline -- choose a sounder path.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no chance! I already died once, no rush to try for a second round!", "NO" },
        { "emote", "crosses gaunt arms with a wide grin at %t. \"Hard pass, {pal}! Try again!\"", "NO" },
      },
      mystic = {
        { "say", "No. The shadows recoil from that reckless turn.", "NO" },
        { "emote", "draws a cold barring line in the air before %t. \"Only folly waits down that corridor -- step back.\"", nil },
      },
      spiritual = {
        { "say", "No -- quiet resolve asks that we refuse such haste.", "NO" },
        { "emote", "presses a steady palm to the chest before %t. \"Forgive me, yet my will cannot consent.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Sloppy terms, rotten payout, and an obvious ambush.", "NO" },
        { "emote", "leans back with a razor smirk at %t. \"Nice try, {pal} -- Undercity veterans spot traps early.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Pointless waste.", "NO" },
        { "emote", "meets %t's gaze with cold finality. \"Pass. Think sharper.\"", "NO" },
      },
      jovial = {
        { "say", "Nope, {pal}! Even an undead joker knows when to dodge a mess!", "NO" },
        { "emote", "lifts both pale hands playfully toward %t. \"Let us pick a plan that keeps all my ribs attached!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like a one-way drop into a crypt!", "NO" },
        { "emote", "sketches a quick X in the air before %t. \"Nope -- smarter routes exist!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Thoroughly beneath Forsaken dignity.", "NO" },
        { "emote", "raises one pale brow calmly at %t. \"Regrettably, no -- dreadfully untidy.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! My elbow joint just squeaked in emphatic protest!", "NO" },
        { "emote", "steps back a pace, waving gaunt wrists at %t. \"Abort, {pal}! That smells like an Apothecary spill!\"", "NO" },
      },
      zealous = {
        { "say", "NO! The Forsaken do not bow to sloppy schemes!", "NO" },
        { "emote", "sets a stark jaw squarely before %t. \"Refused! Demand sharper discipline!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Seen that blunder end poorly in Silverpine already.", "NO" },
        { "emote", "folds bony arms with a flat veteran stare at %t. \"Hard pass. Next option.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, {pal}, yet I think we stay safer choosing another course.", "NO" },
        { "emote", "offers a quiet, polite gesture toward %t. \"Pardon my caution -- perhaps another approach serves better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "surveys the stone walls with quiet Lordaeron composure. \"Old arches, cold stone -- familiar enough to Forsaken eyes.\"", "NOD" },
        { "say", "Study this chamber closely, %t -- ancient halls always hide old history.", "POINT" },
      },
      boisterous = {
        { "emote", "turns a full circle, bony arms flung wide with a grin. \"Damp stone and spooky echoes -- practically feels like Undercity's nicer wing!\"", "WAVE" },
        { "say", "Take a look around this place, %t! Prime dramatic scenery for a Forsaken entrance!", "CHEER" },
      },
      mystic = {
        { "emote", "trails pale fingers lightly along weathered masonry. \"Stone keeps colder memories than flesh ever could.\"", nil },
        { "say", "Notice how the shadows cling to these corners, %t? Old places whisper to those who listen.", "NOD" },
      },
      spiritual = {
        { "emote", "inclines the head calmly toward the quiet stone. \"Walls outlast empires, yet steadfast will outlasts stone.\"", "BOW" },
        { "say", "Walk thoughtfully through this hall, %t -- every ruin holds a lesson.", "NOD" },
      },
      cunning = {
        { "emote", "measures doorways, shadow niches, and escape angles with cool pale eyes. \"Good cover, two exits, low visibility -- ideal terrain.\"", "POINT" },
        { "say", "Always map the shadows before the fight starts, %t -- they work best for us.", "CHUCKLE" },
      },
      grim = {
        { "emote", "sweeps a cold, methodical gaze across every archway and corner. \"Cold rock, grim shadows, stale dust. Feels ordinary.\"", "NOD" },
        { "say", "Tight quarters and blind turns, %t. Watch your back.", "POINT" },
      },
      jovial = {
        { "emote", "looks all around with bright, pale-eyed delight. \"Ooh, lovely gloomy stonework -- only missing a bubbling green canal!\"", "CHUCKLE" },
        { "say", "Quite the moody backdrop we found today, %t! Feels just like walking back through Tirisfal!", "WAVE" },
      },
      explorer = {
        { "emote", "inspects carved stonework and distant corridors with sharp curiosity. \"Fascinating masonry and crisp vault acoustics -- noting every detail!\"", "POINT" },
        { "say", "Look at the craft around us, %t -- nothing in Tirisfal was built quite like this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the hall with poised, aristocratic detachment. \"Austere proportion and weathered dignity -- most atmospheric.\"", "NOD" },
        { "say", "Observe the architecture around us, %t -- old stone carries real pedigree.", "BOW" },
      },
      eccentric = {
        { "emote", "knocks a bony knuckle twice on a stone pillar to test the chime. \"Aha! Hollow echo right behind there -- marvelous acoustics for dramatic monologues!\"", "CHUCKLE" },
        { "say", "Notice that chill draft threading through the stones, %t? Positively invigorating -- figuratively speaking!", "WAVE" },
      },
      zealous = {
        { "emote", "stands rigid and commanding, sweeping a fierce gaze over the hall. \"Crypt or citadel, Forsaken resolve claims every inch of this floor!\"", "SALUTE" },
        { "say", "Look around and mark this arena, %t -- soon it belongs to the Dark Lady's finest!", "POINT" },
      },
      grizzled = {
        { "emote", "checks floor rubble, sightlines, and chokes with veteran efficiency. \"Solid footing, tight doors. Held worse vaults.\"", "NOD" },
        { "say", "Read the terrain before moving, %t. Bad stone drops careless boots.", nil },
      },
      humble = {
        { "emote", "gazes quietly around the chamber with thoughtful calm. \"Even weathered halls hold a strange, quiet beauty.\"", "BOW" },
        { "say", "Glad to wander through storied corners like this beside you, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands poised in cold, composed stillness. \"A solemn hush settles here -- dignified, focused, and steady.\"", "NOD" },
        { "say", "The atmosphere feels crisp and resolute right here, %t. Good company for any watch.", "BOW" },
      },
      boisterous = {
        { "emote", "cracks bony knuckles with a bold, bright grin. \"Can you feel that wicked spark in the air?! Something fun is about to happen!\"", "CHEER" },
        { "say", "Splendid dark energy right now, %t! My bones are practically tingling!", "WAVE" },
      },
      mystic = {
        { "emote", "pauses motionless, pale eyes fixed on unseen drifts in the gloom. \"The veil hangs quiet and thin -- a rare stillness.\"", nil },
        { "say", "Do you sense that subtle hush settling around us, %t? Moments like this linger.", "NOD" },
      },
      spiritual = {
        { "emote", "folds pale hands serenely in the quiet air. \"A cool, unhurried peace rests here -- hold it while it lasts.\"", "BOW" },
        { "say", "There is a quiet steadiness in the room with you near, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a sly smirk touch gaunt cheeks as eyes scan the hush. \"That crisp edge in the air? Means either profit or mischief is close.\"", "CHUCKLE" },
        { "say", "Sharp mood in the room today, %t -- prime conditions for clever work.", "NOD" },
      },
      grim = {
        { "emote", "stands still as a tomb effigy, watchful in the silence. \"Dead quiet. Never lasts long.\"", "NOD" },
        { "say", "Cold stillness here, %t. Stay ready.", nil },
      },
      jovial = {
        { "emote", "rocks lightly on worn boots with an easy, crooked grin. \"Oh, now THIS is top-shelf mood -- fine company and zero Scarlet fuss!\"", "WAVE" },
        { "say", "Tell me you feel these fine spirits too, %t! Best crew in the Horde!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the hushed moment with bright, tireless curiosity. \"That crisp thrill right before turning an unknown corner -- unbeatable!\"", "CHEER" },
        { "say", "Whole room feels charged with old mystery right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "maintains impeccable Lordaeron posture in the tranquil air. \"A remarkably civilized hush -- cool, composed, and refreshingly quiet.\"", "NOD" },
        { "say", "One truly appreciates a poised silence like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "holds out bony fingers to gauge the ambient chill with delight. \"Ooh! Vintage crypt-crisp with a hint of ozone -- today's mood scores eleven!\"", "CHUCKLE" },
        { "say", "Hold still, %t -- do you feel that eerie tingle floating past us right now?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts a stark chin as cold conviction blazes in pale eyes. \"Charged with dark destiny! This is the stillness before Forsaken triumph!\"", "SALUTE" },
        { "say", "Feel that rising resolve in the air, %t! No foe endures our will!", "CHEER" },
      },
      grizzled = {
        { "emote", "rolls stiff shoulders once, alert yet unbothered. \"Calm stretch. Enjoy the silence while nobody is swinging.\"", "NOD" },
        { "say", "Steady mood, steady crew, %t. Works for me.", nil },
      },
      humble = {
        { "emote", "offers a gentle, appreciative smile in the quiet pause. \"Simply glad for a peaceful moment among kind companions.\"", "BOW" },
        { "say", "There is a comforting calm in the room with you here, %t.", "WAVE" },
      },
    },
  })
end

-- ------------------------------------------------------------------ Human --
do
  appendSharedRace("Human", {
    laugh = {
      honorable = {
        { "say", "Ha! A grand jest -- even Stormwind's Royal Gallery would smile at that!", "LAUGH" },
        { "emote", "lays a warm hand over the chest with genuine mirth toward %t. \"Well spoken! Honest laughter keeps morale bright.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke could wake half the Trade District!", "LAUGH" },
        { "emote", "slaps a knee and beams wide at %t. \"Oh, brilliant! Tell another one before I catch my footing!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... even Dalaran's quietest scholars appreciate wit that crisp.", "CHUCKLE" },
        { "emote", "tilts the head with thoughtful amusement toward %t. \"Sharp words carry real spark.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Glad hearts shine with the Light wherever good folk gather!", "LAUGH" },
        { "emote", "presses a warm palm over the heart toward %t. \"Kind laughter restores weary spirits.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- sly enough to earn a seat in Old Town! Fine delivery.", "CHUCKLE" },
        { "emote", "flashes a razor-sharp smirk toward %t. \"Cleverly turned, friend. Worth its weight in silver.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry bite. Rare enough on watch.", "CHUCKLE" },
        { "emote", "lets a brief, weathered grin cross a tired face toward %t. \"Fair hit. Needed that.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, my sides -- best laugh since the last Elwynn harvest fair!", "LAUGH" },
        { "emote", "grins ear to ear, shoulders shaking merrily toward %t. \"Classic! Keep those stories rolling!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That line tops every tall tale from Westfall to Redridge!", "LAUGH" },
        { "emote", "taps a well-worn trail journal with bright amusement beside %t. \"Peak road humor!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- wonderfully crisp wit, delivered with Stormwind poise.", "CHUCKLE" },
        { "emote", "inclines the chin politely with dry amusement toward %t. \"Most diverting indeed.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! Almost spilled my travel ink laughing at that punchline!", "LAUGH" },
        { "emote", "hops brightly on both heels toward %t. \"Pure comedic brilliance -- bravo!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! High spirits strengthen righteous courage across the whole line!", "LAUGH" },
        { "emote", "lifts a bold, radiant grin toward %t. \"Mirth fit for Stormwind's finest!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Solid crack. Better than listening to rookies grumble about rainboots.", "CHUCKLE" },
        { "emote", "gives %t a scarred veteran's smirk. \"All right, friend -- you got me on that one.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for brightening everyone's day so kindly!", "LAUGH" },
        { "emote", "smiles warmly with genuine delight toward %t. \"A cheerful laugh makes every road shorter.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye. My word stands as steady as Stormwind's stone.", "NOD" },
        { "emote", "lays a firm hand over the heart before %t. \"Agreed with honor -- count on me.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Full stride ahead -- count this Stormwind volunteer all in!", "CHEER" },
        { "emote", "claps both palms together with a bright grin at %t. \"You bet! Let us do this!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. Reason and intuition point the exact same way.", "NOD" },
        { "emote", "traces a calm assenting gesture toward %t. \"The pattern aligns -- agreed.\"", nil },
      },
      spiritual = {
        { "say", "Yes, with the Light's blessing and a willing heart.", "NOD" },
        { "emote", "inclines the brow serenely toward %t. \"May grace guide our shared step.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- solid odds and clean upside. Settled.", "NOD" },
        { "emote", "taps the side of the nose with an approving glint at %t. \"Smart angle. Count me in.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Enough talk -- let us move.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Agreed. Stay sharp.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Yes indeed! Sounds grand from start to finish!", "NOD" },
        { "emote", "flashes a cheerful thumb upward toward %t. \"Right beside you, friend!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes! Mark the map -- I am ready for the road!", "NOD" },
        { "emote", "adjusts a canvas trail pack eagerly toward %t. \"Spot-on call!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. A thoroughly sound judgment.", "NOD" },
        { "emote", "offers %t a composed, courtly inclination of the head. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Every hunch and compass needle agrees at once!", "NOD" },
        { "emote", "snaps both fingers brightly toward %t. \"Splendid plan -- onward!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For Stormwind and the Light -- never hesitation!", "SALUTE" },
        { "emote", "raises a resolute fist toward %t. \"Agreed! Forward to triumph!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Plain plan, clean odds.", "NOD" },
        { "emote", "gives %t a curt Stormwind veteran tap to the brow. \"Copy that. Ready.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your steady judgment.", "NOD" },
        { "emote", "folds both hands respectfully toward %t. \"Happy to lend a hand however I can.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No. Honor asks for a steadier course than that.", "NO" },
        { "emote", "raises a measured, cautionary palm toward %t. \"I must decline -- let us pick a sounder path.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no chance! Even a Westfall scarecrow spots that trap!", "NO" },
        { "emote", "crosses both forearms with a loud grin at %t. \"Hard pass! Give me a real plan!\"", "NO" },
      },
      mystic = {
        { "say", "No. Every sign warns against stepping that way.", "NO" },
        { "emote", "holds a quiet warding palm before %t. \"That path leads into needless folly -- step back.\"", nil },
      },
      spiritual = {
        { "say", "No -- the Light asks for wisdom over reckless haste.", "NO" },
        { "emote", "presses a calm hand over the heart before %t. \"Forgive me, yet my conscience turns aside.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Thin margin, loud risk, and zero exit strategy.", "NO" },
        { "emote", "leans back with a dry smirk at %t. \"Nice try -- Old Town folk read the fine print.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Sloppy calls get good folk buried.", "NO" },
        { "emote", "meets %t's gaze with cold finality. \"Pass. Think cleaner.\"", "NO" },
      },
      jovial = {
        { "say", "Nope! Even an optimistic traveler draws a bright line right there!", "NO" },
        { "emote", "lifts both hands playfully toward %t. \"Let us skip that headache and stay whole!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like a quick drop into a Defias ambush!", "NO" },
        { "emote", "sketches a quick X in the air before %t. \"Nope -- better trails wait nearby!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Wholly beneath our standards.", "NO" },
        { "emote", "raises one composed brow calmly at %t. \"Regrettably, no -- far too imprudent.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! Every sensible nerve in my body just rang an alarm bell!", "NO" },
        { "emote", "steps back a pace, flicking both wrists at %t. \"Abort! Abort! Bad omen written all over that!\"", "NO" },
      },
      zealous = {
        { "say", "NO! Righteous duty does not stoop to sloppy schemes!", "NO" },
        { "emote", "sets a firm jaw squarely before %t. \"Refused! Aim higher than that!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Watched that stunt go sideways in Redridge once.", "NO" },
        { "emote", "folds both arms with a flat veteran glare at %t. \"Hard pass. Next idea.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, yet I think we stay much safer choosing another way.", "NO" },
        { "emote", "offers a gentle, polite gesture toward %t. \"Pardon my caution -- perhaps a steadier plan serves better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "surveys the surrounding stonework with steady Stormwind vigilance. \"Solid walls and honest footing -- ready for whatever duty asks.\"", "NOD" },
        { "say", "Take the measure of this hall, %t -- good craft and old history live in every brick.", "POINT" },
      },
      boisterous = {
        { "emote", "turns a wide circle, arms spread to take in the whole chamber. \"What a grand stage! Makes the Valley of Heroes feel cozy!\"", "WAVE" },
        { "say", "Get a load of these surroundings, %t! Worth every mile out of Elwynn!", "CHEER" },
      },
      mystic = {
        { "emote", "rests fingertips gently against cool carved stone. \"Old rooms hold echoes of every oath and spell spoken within them.\"", nil },
        { "say", "Notice how still the air rests along these arches, %t? Old places always remember.", "NOD" },
      },
      spiritual = {
        { "emote", "inclines the brow in quiet reverence for the storied ground. \"Even far from Cathedral Square, grace watches over humble travelers.\"", "BOW" },
        { "say", "Walk mindfully through this place, %t -- every stone has seen many seasons.", "NOD" },
      },
      cunning = {
        { "emote", "counts every doorway, shadow alcove, and high ledge with keen eyes. \"Two solid exits, three blind angles -- useful to clock early.\"", "POINT" },
        { "say", "Always read the room before trouble arrives, %t -- sightlines save lives.", "CHUCKLE" },
      },
      grim = {
        { "emote", "sweeps a hard, silent gaze across every shadowy archway. \"Cold rock, tight corners, heavy dust. Stay alert.\"", "NOD" },
        { "say", "Narrow passages and deep shadows, %t. Watch your back.", "POINT" },
      },
      jovial = {
        { "emote", "looks all around with a cheerful, curious smile. \"Quite the grand scenery we wandered into today -- straight out of a storybook!\"", "CHUCKLE" },
        { "say", "Look at the details on these walls, %t! Never a dull mile on the road!", "WAVE" },
      },
      explorer = {
        { "emote", "examines weathered carvings and soaring arches with bright focus. \"Remarkable stonework and crisp acoustics -- sketching this straight into my journal!\"", "POINT" },
        { "say", "Take in the layout around us, %t -- nothing back in Elwynn was built quite like this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the chamber with calm, discerning taste. \"Balanced proportion and enduring masonry -- genuinely handsome architecture.\"", "NOD" },
        { "say", "Observe the craftsmanship around us, %t -- fine stone reflects fine discipline.", "BOW" },
      },
      eccentric = {
        { "emote", "taps a boot heel lightly on the floor to test the echo. \"Ooh, crisp double resonance! Fantastic room for grand declarations!\"", "CHUCKLE" },
        { "say", "Notice how that tiny draft winds around the pillars, %t? Fascinating airflow!", "WAVE" },
      },
      zealous = {
        { "emote", "stands tall, sweeping a proud gaze across the hall. \"Fortress or ruin, Stormwind courage commands this floor today!\"", "SALUTE" },
        { "say", "Look around and mark this arena, %t -- soon it rings with our triumph!", "POINT" },
      },
      grizzled = {
        { "emote", "checks floor traction, exits, and bottlenecks with veteran calm. \"Firm footing, narrow choke. Held worse posts.\"", "NOD" },
        { "say", "Know the terrain before the clash starts, %t. Bad stone drops careless folk.", nil },
      },
      humble = {
        { "emote", "gazes around with soft wonder and quiet appreciation. \"Every distant corner of Azeroth reminds me how much there is to learn.\"", "BOW" },
        { "say", "It is a real joy to see places like this alongside you, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands poised, calm eyes taking in the steady hush. \"A noble stillness settles here -- the calm of comrades who trust one another.\"", "NOD" },
        { "say", "The mood feels true and steadfast right here, %t. Proud to share this watch.", "BOW" },
      },
      boisterous = {
        { "emote", "inhales deeply and flashes an infectious grin. \"Can you feel that lively charge in the air?! Good fortune is knocking!\"", "CHEER" },
        { "say", "Grand energy right now, %t! Ready for anything ahead!", "WAVE" },
      },
      mystic = {
        { "emote", "pauses quietly, attuned to the subtle cadence of the room. \"The moment hangs poised like a held breath before a spell.\"", nil },
        { "say", "Do you sense that quiet weight around us, %t? Moments like this precede real turning points.", "NOD" },
      },
      spiritual = {
        { "emote", "folds both hands over the heart in serene gratitude. \"A gentle peace lingers here -- let us hold it warmly.\"", "BOW" },
        { "say", "There is a comforting grace in the air with you beside me, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a sly smirk touch the lips while reading the quiet tension. \"That crisp prickle in the air? Means opportunity sits just ahead.\"", "CHUCKLE" },
        { "say", "Sharp mood in the room today, %t -- clever folk thrive on moments like this.", "NOD" },
      },
      grim = {
        { "emote", "stands rigid and watchful in the silence. \"Too quiet. Calm never holds long.\"", "NOD" },
        { "say", "Heavy stillness here, %t. Stay ready.", nil },
      },
      jovial = {
        { "emote", "rocks lightly on both boots with an easy, cheerful grin. \"Oh, now THIS is top-notch company -- warm hearts and bright spirits!\"", "WAVE" },
        { "say", "Tell me you feel these grand spirits too, %t! Best crew in the Alliance!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the hushed moment with bright, restless excitement. \"That sweet thrill right before discovering what waits around the corner!\"", "CHEER" },
        { "say", "Whole place feels alive with adventure right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "maintains impeccable poise in the pleasant stillness. \"A remarkably agreeable atmosphere -- composed, clear, and civilized.\"", "NOD" },
        { "say", "One truly savors a well-balanced quiet like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "sniffs the air cheerfully with a wide grin. \"Ooh! Crisp intrigue with a pinch of pure heroics -- today's mood gets top marks!\"", "CHUCKLE" },
        { "say", "Hold still, %t -- do you feel that sparkly charge floating right through the room?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts a proud chin, radiant conviction shining in steady eyes. \"Electric with purpose! This is the calm right before glorious victory!\"", "SALUTE" },
        { "say", "Feel that rising resolve in the air, %t! Nothing ahead can stand against us!", "CHEER" },
      },
      grizzled = {
        { "emote", "exhales slowly, shoulders relaxed yet alert. \"Quiet stretch. Take a calm moment while nobody is charging.\"", "NOD" },
        { "say", "Steady mood, steady Stormwind squad, %t. All a veteran asks.", nil },
      },
      humble = {
        { "emote", "smiles softly, letting the peaceful moment settle in. \"Simply thankful for a quiet pause among kind friends.\"", "BOW" },
        { "say", "There is a warm, easy peace here with you, %t.", "WAVE" },
      },
    },
  })
end

-- ------------------------------------------------------------------ Dwarf --
do
  appendSharedRace("Dwarf", {
    laugh = {
      honorable = {
        { "say", "Ha! A hearty jest -- even King Magni's hall would echo with that!", "LAUGH" },
        { "emote", "tugs a braided beard with warm mirth toward %t. \"Well struck! Honest laughter keeps Khaz Modan strong.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke nearly shook the soot straight off the Great Forge!", "LAUGH" },
        { "emote", "slaps a sturdy knee and beams brightly at %t. \"Oh, glorious! Pour another story just like that!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... even ancient Titan runes could crack a smile at wit that crisp.", "CHUCKLE" },
        { "emote", "strokes a braided chin with quiet amusement toward %t. \"Sharp words ring true as tempered stone.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Warm mirth blesses sturdy hearts wherever mountain folk gather!", "LAUGH" },
        { "emote", "lays a broad hand over the chest with genuine warmth toward %t. \"Kind laughter warms better than forge embers.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- shrewd as an Ironforge banker and twice as funny! Bravo.", "CHUCKLE" },
        { "emote", "winks beneath bushy brows toward %t. \"Sharp punchline, friend. Worth a full mug of stout.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry dwarven shot. Needed that.", "CHUCKLE" },
        { "emote", "lets a brief, craggy grin soften a weathered face toward %t. \"Fair hit.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, my beard -- finest laugh since the ale feast in Dun Morogh!", "LAUGH" },
        { "emote", "grins wide, sturdy shoulders bouncing merrily toward %t. \"Splendid! Keep that cheer flowing!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That line tops every wild dig story from Loch Modan to Uldaman!", "LAUGH" },
        { "emote", "taps an Explorers' League notebook with bright amusement beside %t. \"Gold-grade humor!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- crisp, cultured Ironforge wit. Most refreshing.", "CHUCKLE" },
        { "emote", "inclines a neatly braided beard politely toward %t. \"Most diverting indeed.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! Almost dropped my excavation calipers laughing at that one!", "LAUGH" },
        { "emote", "hops merrily on heavy boots toward %t. \"Pure comedic bedrock -- ten out of ten!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! Booming spirits shake mountain walls and rattle every foe!", "LAUGH" },
        { "emote", "lifts a bold, radiant grin toward %t. \"Mirth worthy of Ironforge's finest!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Solid crack. Beats listening to troggs grumble in the tunnels.", "CHUCKLE" },
        { "emote", "gives %t a scarred veteran's smirk. \"All right, friend -- you got me.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for bringing such hearty warmth to everyone!", "LAUGH" },
        { "emote", "smiles kindly beneath bushy brows toward %t. \"A good laugh lightens the heaviest pack.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye! A dwarf's word holds as firm as Ironforge bedrock.", "NOD" },
        { "emote", "strikes a stout fist to the chest before %t. \"Agreed with honor -- count on me.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "AYE! Stomp the boots and roll out -- count this dwarf in twice over!", "CHEER" },
        { "emote", "slams thick palms together with a wide grin at %t. \"You bet! Let us crack it wide open!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. The deep stone hums in steady accord.", "NOD" },
        { "emote", "traces a quiet runic mark of assent toward %t. \"The old signs agree -- so do I.\"", nil },
      },
      spiritual = {
        { "say", "Yes, with steady grace and an honest heart.", "NOD" },
        { "emote", "inclines the brow serenely toward %t. \"May enduring strength bless our shared step.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- solid coin, clean margin, zero fluff. Settled.", "NOD" },
        { "emote", "taps a thick thumb thoughtfully toward %t. \"Smart angle, friend. Count me in.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Less yammering, more marching.", "NOD" },
        { "emote", "locks steady eyes with %t. \"Agreed. Hold the line.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Aye indeed! Sounds grand from first step to last!", "NOD" },
        { "emote", "flashes a cheerful stout thumb upward toward %t. \"Right beside you, friend!\"", "WAVE" },
      },
      explorer = {
        { "say", "Aye! Mark the dig chart -- my boots are ready!", "NOD" },
        { "emote", "pats an Explorers' League satchel eagerly toward %t. \"Spot-on call!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. A thoroughly solid and prudent judgment.", "NOD" },
        { "emote", "offers %t a composed Ironforge tilt of the head. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "AYE! Even my lucky rune-compass spun straight to yes!", "NOD" },
        { "emote", "snaps stout fingers brightly toward %t. \"Splendid plan -- onward!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For Khaz Modan and triumph -- never hesitation!", "SALUTE" },
        { "emote", "raises a resolute fist toward %t. \"Agreed! Nothing breaks mountain stone!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Plain dwarven plan, rock-solid odds.", "NOD" },
        { "emote", "gives %t a curt Khaz Modan veteran tap to the temple. \"Copy that. Ready.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your steady guidance, friend.", "NOD" },
        { "emote", "folds sturdy hands warmly toward %t. \"Happy to pull my weight beside you.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No. Dwarven honor demands steadier footing than that.", "NO" },
        { "emote", "raises a firm, cautionary palm toward %t. \"I must decline -- let us choose a wiser course.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no chance! Not for all the stout in Thelsamar!", "NO" },
        { "emote", "crosses thick forearms with a booming grin at %t. \"Hard pass! Try another plan!\"", "NO" },
      },
      mystic = {
        { "say", "No. The deep stone warns against stepping that way.", "NO" },
        { "emote", "holds a quiet warding palm before %t. \"That seam runs hollow -- step back.\"", nil },
      },
      spiritual = {
        { "say", "No -- steady wisdom bids us turn aside from haste.", "NO" },
        { "emote", "presses a calm hand over the chest before %t. \"Forgive me, yet my spirit cannot consent.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Bad weight, crooked scales, and thin payout.", "NO" },
        { "emote", "leans back with a dry smirk at %t. \"Nice try -- Ironforge merchants spot brass fast.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Foolish stunts collapse tunnels.", "NO" },
        { "emote", "meets %t's gaze with granite finality. \"Pass. Think cleaner.\"", "NO" },
      },
      jovial = {
        { "say", "Nope! Even a cheerful dwarf knows when to sidestep a mess!", "NO" },
        { "emote", "lifts both stout hands playfully toward %t. \"Let us pick a road that keeps our beards unsinged!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like an unstable shaft waiting to cave in!", "NO" },
        { "emote", "sketches a quick X in the air before %t. \"Nope -- better trails exist!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Wholly lacking in sound judgment.", "NO" },
        { "emote", "raises one bushy brow calmly at %t. \"Regrettably, no -- far too hasty.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! My braided beard practically bristled straight out in protest!", "NO" },
        { "emote", "steps back a pace, waving sturdy hands at %t. \"Abort! That smells like Dark Iron mischief!\"", "NO" },
      },
      zealous = {
        { "say", "NO! Khaz Modan's finest do not settle for sloppy tactics!", "NO" },
        { "emote", "plants heavy boots squarely before %t. \"Refused! Demand iron discipline!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Watched that blunder go sideways in Badlands once.", "NO" },
        { "emote", "folds stout arms with a flat veteran glare at %t. \"Hard pass. Next idea.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, friend, yet I think we stay safer choosing another way.", "NO" },
        { "emote", "offers a polite, steady gesture toward %t. \"Pardon my caution -- perhaps another course serves better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "plants sturdy boots and inspects the stonework with a practiced mountain eye. \"Honest masonry, firm floor -- fine ground to hold.\"", "NOD" },
        { "say", "Look closely at the stone here, %t -- a dwarf always reads a hall by its joints.", "POINT" },
      },
      boisterous = {
        { "emote", "turns a wide circle, thumbs hooked in the belt and grin broad. \"Sturdy walls, booming echo -- almost feels like home under Dun Morogh!\"", "WAVE" },
        { "say", "Get a load of this chamber, %t! Fine stone and room to spare!", "CHEER" },
      },
      mystic = {
        { "emote", "presses a rough palm against cool carved rock, listening intently. \"Ancient stone keeps the memory of the hands that shaped it.\"", nil },
        { "say", "Feel the deep grain in these walls, %t? Old vaults carry quiet secrets.", "NOD" },
      },
      spiritual = {
        { "emote", "inclines the brow in grounded respect for the ancient hall. \"Every vaulted ceiling rests on patient bedrock.\"", "BOW" },
        { "say", "Walk steady through this place, %t -- old stone honors those who respect it.", "NOD" },
      },
      cunning = {
        { "emote", "checks every corner, support column, and choke gap with sharp eyes. \"Solid cover, tight doorway, clean angles -- good to note early.\"", "POINT" },
        { "say", "Read the pillars before the brawl starts, %t -- stone blocks hits cheaper than armor.", "CHUCKLE" },
      },
      grim = {
        { "emote", "sweeps a hard gaze across every dark archway and ceiling seam. \"Cold rock, narrow exits. Keep your back to solid wall.\"", "NOD" },
        { "say", "Cramped air and tight corridors, %t. Stay sharp.", "POINT" },
      },
      jovial = {
        { "emote", "looks all around with bright mountain cheer. \"Not quite Ironforge's Great Forge, yet this place has real character!\"", "CHUCKLE" },
        { "say", "Quite the backdrop we marched into today, %t! Worth a round of tales later!", "WAVE" },
      },
      explorer = {
        { "emote", "examines the chisel marks on a nearby arch with sparkling League curiosity. \"Third-age masonry and crisp acoustics -- cataloging every detail!\"", "POINT" },
        { "say", "Check out the stonework around us, %t -- the Explorers' League would pay good coin for rubbings of this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the hall with calm Ironforge discernment. \"Solid proportion and clean stonework -- genuinely respectable craft.\"", "NOD" },
        { "say", "Observe the structure around us, %t -- true craft endures across centuries.", "BOW" },
      },
      eccentric = {
        { "emote", "raps a knuckle twice on a stone column and leans in eagerly. \"Aha! Dense granite resonance -- zero structural wobble! Marvelous!\"", "CHUCKLE" },
        { "say", "Notice that cool mineral tang in the air, %t? Prime ancient-vault atmosphere!", "WAVE" },
      },
      zealous = {
        { "emote", "stands stout and unyielding, sweeping a fierce gaze over the floor. \"Mountain hall or distant ruin, Khaz Modan's resolve owns this stone!\"", "SALUTE" },
        { "say", "Look around and mark this arena, %t -- soon it echoes with our triumph!", "POINT" },
      },
      grizzled = {
        { "emote", "tests floor grit and sightlines with veteran efficiency. \"Dry stone, narrow door. Held tighter tunnels.\"", "NOD" },
        { "say", "Know your footing before swinging, %t. Loose gravel beats pride every time.", nil },
      },
      humble = {
        { "emote", "gazes around with warm appreciation beneath bushy brows. \"So many grand halls across Azeroth -- grateful to see them.\"", "BOW" },
        { "say", "Always good sharing the wonder of places like this with you, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands solid as mountain granite, calm in the steady hush. \"An honest stillness settles here -- steady kin and clear duty.\"", "NOD" },
        { "say", "The mood feels stout and true right here, %t. Good company for any watch.", "BOW" },
      },
      boisterous = {
        { "emote", "claps thick hands together with a roaring grin. \"Can you feel that warm spark building in here?! Good times are right around the bend!\"", "CHEER" },
        { "say", "Hearty energy right now, %t! Ready to shake the stone!", "WAVE" },
      },
      mystic = {
        { "emote", "pauses still as bedrock, tuned to the quiet rhythm of the hall. \"The air sits balanced like a well-cut keystone.\"", nil },
        { "say", "Do you sense that quiet weight around us, %t? Old stone grows watchful before big turns.", "NOD" },
      },
      spiritual = {
        { "emote", "folds stout hands over the chest in quiet thankfulness. \"A steady peace rests upon us -- let us keep it warm.\"", "BOW" },
        { "say", "There is a grounded calm in the air with you beside me, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a shrewd smirk crease bushy brows while reading the hush. \"That crisp hum of tension? Means shiny treasure is close.\"", "CHUCKLE" },
        { "say", "Sharp mood in the room today, %t -- keen folk always come out ahead.", "NOD" },
      },
      grim = {
        { "emote", "stands motionless and alert in the silence. \"Too quiet. Never trust a silent tunnel for long.\"", "NOD" },
        { "say", "Heavy granite stillness here, %t. Stay ready.", nil },
      },
      jovial = {
        { "emote", "rocks lightly on heavy heels with an infectious mountain grin. \"Oh, now THIS is top-shelf mood -- fine company and warm cheer!\"", "WAVE" },
        { "say", "Tell me you feel these hearty mountain spirits too, %t! Best crew in Khaz Modan!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the hushed moment with bright, restless excitement. \"That unbeatable tingle right before uncovering something ancient!\"", "CHEER" },
        { "say", "Whole room feels charged with discovery right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "maintains composed dignity in the tranquil air. \"A remarkably poised atmosphere -- sturdy, clear, and free of clamor.\"", "NOD" },
        { "say", "One truly appreciates a steady quiet like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "sniffs the air twice with a beaming grin. \"Ooh! Crisp mineral static with a hint of glory -- today's mood scores eleven!\"", "CHUCKLE" },
        { "say", "Hold still a moment, %t -- do you feel that warm thrum humming through the floor?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts a proud chin, fierce fire glowing in steady eyes. \"Charged with mountain resolve! This is the stillness before triumph!\"", "SALUTE" },
        { "say", "Feel that iron determination rising in the air, %t! No foe bends us!", "CHEER" },
      },
      grizzled = {
        { "emote", "exhales slowly, shoulders relaxed yet watchful. \"Calm stretch. Enjoy the peace while nobody is swinging.\"", "NOD" },
        { "say", "Steady mood, steady mountain boots, %t. Good enough for me.", nil },
      },
      humble = {
        { "emote", "smiles gently, appreciative of the quiet pause. \"Simply thankful for a calm moment among kind companions.\"", "BOW" },
        { "say", "There is a hearty, welcome peace here with you, %t.", "WAVE" },
      },
    },
  })
end

-- --------------------------------------------------------------- NightElf --
do
  appendSharedRace("NightElf", {
    laugh = {
      honorable = {
        { "say", "Ha! A bright jest -- even Darnassus's eldest Sentinels would smile at that!", "LAUGH" },
        { "emote", "tilts long ears with warm Kaldorei mirth toward %t. \"Well spoken! Joy endures across millennia.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke echoed straight across the Temple of the Moon's terrace!", "LAUGH" },
        { "emote", "claps slender palms together with bright delight at %t. \"Oh, marvelous! Tell another one right now!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... even ancient whispers of Elune's groves lighten at crisp wit.", "CHUCKLE" },
        { "emote", "lets silver eyes shimmer with quiet amusement toward %t. \"Cleverness ages gracefully.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Glad hearts reflect Elune's serene grace wherever kin gather!", "LAUGH" },
        { "emote", "presses slender fingers over the heart with gentle warmth toward %t. \"Laughter refreshes the spirit like cool moonwell water.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- razor timing! Almost sharp enough to amuse a Kaldorei watcher.", "CHUCKLE" },
        { "emote", "curves a sly, silver-eyed smirk toward %t. \"Witty indeed, friend. Worth remembering.\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry shot. Ten thousand years, and humor still helps.", "CHUCKLE" },
        { "emote", "lets a rare, fleeting grin soften a sentinel's poise toward %t. \"Fair hit.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, by Elune -- finest laugh since the last Teldrassil festival!", "LAUGH" },
        { "emote", "grins warmly, long ears bobbing merrily toward %t. \"Splendid! Keep that light spirit rolling!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! That line tops every wild tale from Ashenvale to Winterspring!", "LAUGH" },
        { "emote", "taps a leaf-bound trail notebook with bright amusement beside %t. \"Finest humor on the road!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- exquisitely dry Kaldorei wit, delivered with grace.", "CHUCKLE" },
        { "emote", "inclines a poised, silver-lit brow politely toward %t. \"Most entertaining indeed.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! Nearly startled three nearby wisps laughing at that punchline!", "LAUGH" },
        { "emote", "spins lightly on soft boots toward %t. \"Pure comedic silver -- ten out of ten!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! Bright Kaldorei spirits outshine every creeping shadow ahead!", "LAUGH" },
        { "emote", "lifts a bold, radiant grin toward %t. \"Mirth worthy of Darnassus's finest!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Solid crack. Beats centuries of silent border watch.", "CHUCKLE" },
        { "emote", "gives %t a weathered Sentinel's smirk. \"All right, friend -- you earned that grin.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for bringing such gentle light to everyone!", "LAUGH" },
        { "emote", "smiles warmly beneath long, tilted ears toward %t. \"Kind laughter makes even long watches sweet.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye. A Kaldorei vow endures through the ages -- you have my word.", "NOD" },
        { "emote", "places a poised hand over the heart before %t. \"Agreed in Elune's name.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Swift stride ahead -- count this Kaldorei all in!", "CHEER" },
        { "emote", "lifts a lively fist with a bright silver-eyed grin at %t. \"You bet! Let us move!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. The quiet signs align without a ripple.", "NOD" },
        { "emote", "traces a serene silver arc of assent toward %t. \"Harmony confirms it -- agreed.\"", nil },
      },
      spiritual = {
        { "say", "Yes, by Elune's quiet grace and willing purpose.", "NOD" },
        { "emote", "inclines the brow serenely toward %t. \"May gentle peace bless our shared choice.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- clean path, clear advantage, zero wasted steps.", "NOD" },
        { "emote", "taps an ear tip knowingly toward %t. \"Sharp thinking, friend. Settled.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Words end -- action begins.", "NOD" },
        { "emote", "meets %t's gaze with silver-eyed steel. \"Agreed. Stay silent and swift.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Yes indeed! Sounds lovely from first step to last!", "NOD" },
        { "emote", "beams warmly and lifts a graceful thumb toward %t. \"Right beside you, friend!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes! Chart the course -- my boots are nimble and ready!", "NOD" },
        { "emote", "pats a woven scout pouch eagerly toward %t. \"Spot-on Kaldorei call!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. An impeccably balanced decision.", "NOD" },
        { "emote", "offers %t a composed, timeless inclination of the head. \"Wholly agreed.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Even my favorite carved owl charm agrees!", "NOD" },
        { "emote", "snaps slender fingers brightly toward %t. \"Splendid Kaldorei plan -- onward!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For Darnassus and Elune -- never hesitation!", "SALUTE" },
        { "emote", "raises a proud, steady fist toward %t. \"Agreed! No shadow halts our stride!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Clean Sentinel plan, minimal noise.", "NOD" },
        { "emote", "gives %t a brief veteran tap beneath the brow. \"Understood. Moving with you.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your calm guidance.", "NOD" },
        { "emote", "folds slender hands gently toward %t. \"Honored to walk beside you in this.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No. Kaldorei wisdom demands greater patience than that.", "NO" },
        { "emote", "lifts a calm, measured palm toward %t. \"I must decline -- let us choose a wiser course.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no chance! Not even a reckless nightsaber leaps into that!", "NO" },
        { "emote", "crosses lithe forearms with a bright grin at %t. \"Hard pass! Give me a sharper plan!\"", "NO" },
      },
      mystic = {
        { "say", "No. The quiet balance recoils from that reckless step.", "NO" },
        { "emote", "draws a faint silver warding line before %t. \"That path leads into old ruin -- turn aside.\"", nil },
      },
      spiritual = {
        { "say", "No -- Elune teaches stillness over rash haste.", "NO" },
        { "emote", "presses a calm hand over the heart before %t. \"Forgive me, yet my spirit cannot consent.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Clumsy angle, noisy approach, poor odds.", "NO" },
        { "emote", "leans back with a dry silver-eyed smirk at %t. \"Nice try -- ten thousand years taught us better.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Haste ruins centuries of vigilance.", "NO" },
        { "emote", "holds %t's gaze with ancient stillness. \"Pass. Think deeper.\"", "NO" },
      },
      jovial = {
        { "say", "Nope! Even a cheerful elf knows when to step quietly around trouble!", "NO" },
        { "emote", "lifts both slender hands playfully toward %t. \"Let us choose a smoother trail with fewer thorns!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- that looks like a trap straight out of Dire Maul!", "NO" },
        { "emote", "marks a neat X in the air before %t. \"Nope -- smarter paths wait nearby!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Far too hasty for Kaldorei sensibilities.", "NO" },
        { "emote", "raises one silver-lit brow calmly at %t. \"Regrettably, no -- wholly imprudent.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! Both long ears just flattened straight back in protest!", "NO" },
        { "emote", "steps back lightly, flicking both wrists at %t. \"Abort! That feels like a satyr prank!\"", "NO" },
      },
      zealous = {
        { "say", "NO! Darnassus's defenders do not stoop to reckless folly!", "NO" },
        { "emote", "sets a proud chin squarely before %t. \"Refused! Demand timeless discipline!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Watched that mistake unfold in Ashenvale decades ago.", "NO" },
        { "emote", "folds slender arms with a flat Sentinel glare at %t. \"Hard pass. Next choice.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, yet I believe we stay safer turning gently aside here.", "NO" },
        { "emote", "offers a soft, respectful gesture toward %t. \"Pardon my caution -- perhaps another way serves better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "surveys the carved stone with timeless Kaldorei poise. \"Far from Teldrassil's boughs, yet ancient walls still merit quiet respect.\"", "NOD" },
        { "say", "Read this hall closely, %t -- millennia leave subtle marks in every arch.", "POINT" },
      },
      boisterous = {
        { "emote", "turns lightly on soft boots, taking in the towering vault with a bright grin. \"Grand arches and crisp echoes -- splendid stage for Kaldorei agility!\"", "WAVE" },
        { "say", "Look around this chamber, %t! Quite a change of pace from Darnassus's quiet pools!", "CHEER" },
      },
      mystic = {
        { "emote", "brushes slender fingertips lightly across cool masonry. \"Stone keeps a slow dream of every age that passed within these walls.\"", nil },
        { "say", "Feel the quiet echo lingering here, %t? Old chambers remember every whisper.", "NOD" },
      },
      spiritual = {
        { "emote", "inclines the head serenely in Elune's quiet grace. \"Even within deep stone, peace finds those who walk gently.\"", "BOW" },
        { "say", "Tread respectfully through this place, %t -- ancient ground holds deep memory.", "NOD" },
      },
      cunning = {
        { "emote", "maps every shadow niche, balcony, and narrow doorway with keen silver eyes. \"Clean stealth angles and two crisp exits -- worth noting.\"", "POINT" },
        { "say", "Always read the shadows before the arrow flies, %t -- silence favors the watchful.", "CHUCKLE" },
      },
      grim = {
        { "emote", "sweeps a cold, vigilant Sentinel gaze across every dark arch. \"Cold rock, still air, deep shadow. Stay alert.\"", "NOD" },
        { "say", "Tight walls and quiet corners, %t. Guard your flank.", "POINT" },
      },
      jovial = {
        { "emote", "looks all around with bright, silver-eyed wonder. \"Fascinating stonework we wandered into -- not a single living bough, yet lovely in its own way!\"", "CHUCKLE" },
        { "say", "Take in this backdrop, %t! Even after centuries, Azeroth still surprises me!", "WAVE" },
      },
      explorer = {
        { "emote", "studies weathered reliefs and vaulted arches with sparkling curiosity. \"Ancient proportion and clean acoustics -- recording every line in my scout journal!\"", "POINT" },
        { "say", "Look at the craft around us, %t -- nothing in Teldrassil was shaped quite like this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the chamber with serene, ageless discernment. \"Measured grace and enduring stone -- most dignified architecture.\"", "NOD" },
        { "say", "Observe the craft around us, %t -- patient hands leave lasting beauty.", "BOW" },
      },
      eccentric = {
        { "emote", "listens intently with one tilted ear toward a distant arch. \"Ooh, silver-clear echo right off that vault -- marvelous acoustics!\"", "CHUCKLE" },
        { "say", "Notice that cool ancient draft winding past us, %t? Smells like three thousand years of stories!", "WAVE" },
      },
      zealous = {
        { "emote", "stands tall and luminous, sweeping a fierce gaze across the hall. \"Forest glade or deep citadel, Kaldorei vigilance claims this floor!\"", "SALUTE" },
        { "say", "Mark this arena well, %t -- soon it echoes with Elune's triumph!", "POINT" },
      },
      grizzled = {
        { "emote", "checks footing, sightlines, and shadow cover with veteran calm. \"Dry stone, narrow door. Kept watch in worse ruins.\"", "NOD" },
        { "say", "Know your ground before you step, %t. Careless boots betray good scouts.", nil },
      },
      humble = {
        { "emote", "gazes around with quiet wonder beneath long, gently tilted ears. \"Even after long years, Azeroth's halls still humble the heart.\"", "BOW" },
        { "say", "Grateful to share the quiet beauty of places like this with you, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands poised, silver eyes calm in the tranquil hush. \"A serene stillness settles over us -- ancient patience and clear duty.\"", "NOD" },
        { "say", "The spirit feels timeless and steady right here, %t. Honored to share this watch.", "BOW" },
      },
      boisterous = {
        { "emote", "inhales cleanly and flashes a luminous grin. \"Can you feel that lively shimmer in the air?! Something wondrous is about to unfold!\"", "CHEER" },
        { "say", "Splendid Kaldorei energy right now, %t! My boots are ready to fly!", "WAVE" },
      },
      mystic = {
        { "emote", "pauses motionless, listening to the silver hush of the chamber. \"The moment hangs poised like stillness over a moonwell.\"", nil },
        { "say", "Do you sense that calm current around us, %t? Old wisdom gathers in quiet hours.", "NOD" },
      },
      spiritual = {
        { "emote", "folds slender hands peacefully in Elune's quiet grace. \"A tranquil calm lingers here -- let us carry it gently onward.\"", "BOW" },
        { "say", "There is a soothing stillness in the room with you beside me, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a knowing silver-eyed smirk play in the quiet air. \"That delicate prickle of tension? Means opportunity is steps away.\"", "CHUCKLE" },
        { "say", "Keen mood in the room today, %t -- patient hunters thrive on silence like this.", "NOD" },
      },
      grim = {
        { "emote", "stands still as ancient marble, ears attuned to every whisper. \"Too hushed. Quiet never endures for long.\"", "NOD" },
        { "say", "Deep stillness here, %t. Keep your guard up.", nil },
      },
      jovial = {
        { "emote", "sways lightly on nimble boots with a radiant smile. \"Oh, now THIS is lovely company -- bright spirits and easy grace!\"", "WAVE" },
        { "say", "Tell me you feel these peaceful, bright spirits too, %t! Best trail-kin in Azeroth!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the hushed moment with sparkling curiosity. \"That crisp thrill right before uncovering a forgotten chamber!\"", "CHEER" },
        { "say", "Whole place feels alive with ancient wonder right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "maintains timeless Kaldorei poise in the calm stillness. \"A remarkably graceful atmosphere -- quiet, lucid, and civilized.\"", "NOD" },
        { "say", "One cherishes a serene interlude like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "twitches both long ears happily while sensing the ambient hush. \"Ooh! Cool moonwell calm with a dash of pure intrigue -- exquisite!\"", "CHUCKLE" },
        { "say", "Hold still a beat, %t -- do you feel that silvery tingle drifting past us?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts a proud chin, silver eyes blazing with Elune's resolve. \"Charged with sacred purpose! This is the hush before righteous victory!\"", "SALUTE" },
        { "say", "Feel that luminous resolve rising around us, %t! No shadow endures!", "CHEER" },
      },
      grizzled = {
        { "emote", "exhales softly, shoulders loose yet sentinel-sharp. \"Calm watch. Enjoy the quiet while no horns are sounding.\"", "NOD" },
        { "say", "Steady mood, steady kin, %t. All a Sentinel needs.", nil },
      },
      humble = {
        { "emote", "smiles tenderly, appreciative of the gentle stillness. \"Simply grateful for a peaceful moment among kind companions.\"", "BOW" },
        { "say", "There is a warm, serene comfort here with you, %t.", "WAVE" },
      },
    },
  })
end

-- ------------------------------------------------------------------ Gnome --
do
  appendSharedRace("Gnome", {
    laugh = {
      honorable = {
        { "say", "Ha! A splendid jest -- even High Tinker Mekkatorque's council would applaud that!", "LAUGH" },
        { "emote", "adjusts brass goggles with warm mirth toward %t. \"Well calibrated! Honest laughter keeps every gear turning smoothly.\"", "CHUCKLE" },
      },
      boisterous = {
        { "say", "BWAHAHA! That joke just popped two springs straight out of my pockets!", "LAUGH" },
        { "emote", "slaps both tiny knees and beams up at %t. \"Oh, genius! Tell another one before I overheat!\"", "LAUGH" },
      },
      mystic = {
        { "say", "Heh... crisp logic and sharp humor share the exact same spark.", "CHUCKLE" },
        { "emote", "taps a polished lens with quiet amusement toward %t. \"Cleverness is the finest magic of all.\"", "CHUCKLE" },
      },
      spiritual = {
        { "say", "Haha! Bright hearts keep Tinkertown's hope shining wherever we travel!", "LAUGH" },
        { "emote", "places a warm hand over the chest toward %t. \"Kind laughter mends tired spirits faster than any tonic.\"", "CHUCKLE" },
      },
      cunning = {
        { "say", "Heh -- slick enough to outwit a goblin auctioneer! Marvelous timing.", "CHUCKLE" },
        { "emote", "flashes a wickedly clever grin up at %t. \"Sharp punchline, friend. Patent-worthy!\"", "LAUGH" },
      },
      grim = {
        { "say", "Heh. Good dry spark. Even Gnomeregan survivors need a laugh.", "CHUCKLE" },
        { "emote", "lets a brief, sharp grin cross a soot-smudged cheek toward %t. \"Fair hit.\"", "CHUCKLE" },
      },
      jovial = {
        { "say", "Hahaha! Oh, my sprockets -- best laugh since the Deeprun Tram raced a mechanostrider!", "LAUGH" },
        { "emote", "bounces merrily on tiny boots toward %t. \"Brilliant! Keep that bright humor spinning!\"", "LAUGH" },
      },
      explorer = {
        { "say", "Haha! Logging that joke straight into my field schematics -- peak Azeroth comedy!", "LAUGH" },
        { "emote", "taps a brass-bound notebook with bright delight beside %t. \"Finest humor on the road!\"", "CHUCKLE" },
      },
      refined = {
        { "say", "Heh -- wonderfully precision-engineered wit, cleanly delivered.", "CHUCKLE" },
        { "emote", "inclines a neatly combed head politely toward %t. \"Most diverting indeed.\"", "CHUCKLE" },
      },
      eccentric = {
        { "say", "AHAHAHA! My pocket barometer just spun three full circles from laughing!", "LAUGH" },
        { "emote", "wiggles both gloved hands gleefully toward %t. \"Pure comedic torque -- eleven out of ten!\"", "LAUGH" },
      },
      zealous = {
        { "say", "HAHA! High spirits supercharge gnomish courage to maximum output!", "LAUGH" },
        { "emote", "lifts a bright, triumphant grin toward %t. \"Mirth worthy of Gnomeregan's boldest!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Heh. Solid crack. Beats listening to troggs clang on pipes.", "CHUCKLE" },
        { "emote", "gives %t a soot-streaked veteran's smirk. \"All right, friend -- you got me on that one.\"", "CHUCKLE" },
      },
      humble = {
        { "say", "Haha -- thank you for bringing such joyful sparkle to everyone!", "LAUGH" },
        { "emote", "smiles warmly beneath tilted goggles toward %t. \"A cheerful laugh makes every tall climb easier.\"", "CHUCKLE" },
      },
    },
    yes = {
      honorable = {
        { "say", "Aye! A gnomish promise holds tighter than a titanium rivet.", "NOD" },
        { "emote", "lays a brisk hand over the heart before %t. \"Agreed with full integrity -- count on me.\"", "SALUTE" },
      },
      boisterous = {
        { "say", "YES! Full throttle ahead -- count this gnome in at double speed!", "CHEER" },
        { "emote", "claps gloved palms together with a wide grin at %t. \"You bet! Let us engineer a win!\"", "NOD" },
      },
      mystic = {
        { "say", "Aye. Every variable and arcane omen converges on yes.", "NOD" },
        { "emote", "sketches a crisp geometric sign of assent toward %t. \"The math agrees -- so do I.\"", nil },
      },
      spiritual = {
        { "say", "Yes, with bright hope and steady purpose.", "NOD" },
        { "emote", "inclines the brow serenely toward %t. \"May good fortune bless our shared endeavor.\"", "BOW" },
      },
      cunning = {
        { "say", "Aye -- optimal odds, clean profit, minimal recoil. Settled.", "NOD" },
        { "emote", "taps brass goggles knowingly toward %t. \"Clever calculation, friend. Count me in.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "Aye. Specs are set -- execute.", "NOD" },
        { "emote", "meets %t's gaze with sharp, steady focus. \"Agreed. Move cleanly.\"", "SALUTE" },
      },
      jovial = {
        { "say", "Yes indeed! Sounds like a tip-top plan from gear one!", "NOD" },
        { "emote", "flashes an enthusiastic gloved thumb up toward %t. \"Right beside you, friend!\"", "WAVE" },
      },
      explorer = {
        { "say", "Yes! Coordinates locked -- my boots are ready to roll!", "NOD" },
        { "emote", "checks a miniature brass compass eagerly toward %t. \"Spot-on gnomish call!\"", "CHEER" },
      },
      refined = {
        { "say", "Quite so. An impeccably calculated decision.", "NOD" },
        { "emote", "offers %t a crisp, scholarly inclination of the head. \"Agreed cleanly.\"", "BOW" },
      },
      eccentric = {
        { "say", "YES! Every tiny dial in my vest pocket just dinged in harmony!", "NOD" },
        { "emote", "snaps gloved fingers excitedly toward %t. \"Eureka-grade plan -- onward!\"", "CHEER" },
      },
      zealous = {
        { "say", "AYE! For Gnomeregan and unstoppable ingenuity -- never hesitation!", "SALUTE" },
        { "emote", "raises a determined little fist toward %t. \"Agreed! Full power to victory!\"", "CHEER" },
      },
      grizzled = {
        { "say", "Aye. Tested plan, reliable tolerances.", "NOD" },
        { "emote", "gives %t a curt veteran tap to the goggle rim. \"Copy that. Good to go.\"", "SALUTE" },
      },
      humble = {
        { "say", "Yes, gladly -- I trust your clever guidance.", "NOD" },
        { "emote", "folds small hands respectfully toward %t. \"Happy to help however my craft fits.\"", "BOW" },
      },
    },
    no = {
      honorable = {
        { "say", "No. Sound engineering and honor both say step back.", "NO" },
        { "emote", "lifts a calm, cautionary palm toward %t. \"I must decline -- let us draft a safer approach.\"", "NO" },
      },
      boisterous = {
        { "say", "Hah -- no way! That looks three bolts short of a smoky blast!", "NO" },
        { "emote", "crosses small forearms with a loud grin at %t. \"Hard pass! Back to the drawing board!\"", "NO" },
      },
      mystic = {
        { "say", "No. The equation fails every safety check.", "NO" },
        { "emote", "draws a tidy canceling mark in the air before %t. \"Unstable variables ahead -- hold off.\"", nil },
      },
      spiritual = {
        { "say", "No -- gentle wisdom asks that we pause before risking harm.", "NO" },
        { "emote", "presses a steady hand over the heart before %t. \"Forgive me, yet I cannot endorse that step.\"", "BOW" },
      },
      cunning = {
        { "say", "No. Bad math, awful margins, and guaranteed scorch marks.", "NO" },
        { "emote", "leans back with a shrewd smirk at %t. \"Nice try -- Tinkertown veterans check the wiring first.\"", "CHUCKLE" },
      },
      grim = {
        { "say", "No. Reckless shortcuts lost us Gnomeregan once.", "NO" },
        { "emote", "holds %t's gaze with iron seriousness. \"Pass. Recalculate.\"", "NO" },
      },
      jovial = {
        { "say", "Nope! Even a fearless tinker knows when NOT to pull the big red lever!", "NO" },
        { "emote", "lifts both gloved hands playfully toward %t. \"Let us pick an idea with fewer singed eyebrows!\"", "WAVE" },
      },
      explorer = {
        { "say", "No thanks -- my pocket sensor says ninety-eight percent trap!", "NO" },
        { "emote", "marks a crisp X in the air before %t. \"Nope -- smarter detours exist!\"", "NO" },
      },
      refined = {
        { "say", "I must decline. Wholly unacceptable tolerances.", "NO" },
        { "emote", "adjusts a brass eyepiece calmly at %t. \"Regrettably, no -- far too imprecise.\"", "NO" },
      },
      eccentric = {
        { "say", "NOPE! My hair just stood on end and my calipers started humming in protest!", "NO" },
        { "emote", "hops back a pace, waving both wrists at %t. \"Abort! Abort! Catastrophic wobble detected!\"", "NO" },
      },
      zealous = {
        { "say", "NO! Gnomish brilliance never settles for sloppy design!", "NO" },
        { "emote", "plants tiny boots squarely before %t. \"Refused! Demand peak precision!\"", "NO" },
      },
      grizzled = {
        { "say", "No. Watched that shortcut blow a gasket in Tinkertown once.", "NO" },
        { "emote", "folds small arms with a flat veteran glare at %t. \"Hard pass. Next blueprint.\"", "NO" },
      },
      humble = {
        { "say", "Forgive me, yet I think we stay much safer testing another approach.", "NO" },
        { "emote", "offers a gentle, polite gesture toward %t. \"Pardon my caution -- perhaps a tidier plan serves better.\"", "BOW" },
      },
    },
    setting = {
      honorable = {
        { "emote", "inspects the surrounding arches and stonework through polished lenses. \"Remarkable structure -- solid foundations and honest proportion.\"", "NOD" },
        { "say", "Take a good look around this chamber, %t -- impressive engineering for non-gnomish hands!", "POINT" },
      },
      boisterous = {
        { "emote", "cranes upward with a huge grin, goggles gleaming. \"Whoa, towering ceilings! Makes a gnome feel extra aerodynamic in here!\"", "WAVE" },
        { "say", "Check out the scale of this room, %t! You could park twelve mechanostriders sideways!", "CHEER" },
      },
      mystic = {
        { "emote", "taps a pocket resonator gently against cool carved stone. \"Fascinating ambient resonance -- old masonry stores subtle energy.\"", nil },
        { "say", "Notice how cleanly sound travels across these walls, %t? Clever geometry at work.", "NOD" },
      },
      spiritual = {
        { "emote", "looks upward with quiet gratitude at the enduring arches. \"So many hands built wonders across Azeroth -- humbling to stand among them.\"", "BOW" },
        { "say", "Take a mindful look around this hall, %t -- every stone carries honest effort.", "NOD" },
      },
      cunning = {
        { "emote", "scans every corner, crawlspace, and knee-high cover spot with sharp eyes. \"Great low sightlines, neat blind corners -- height advantage is mine!\"", "POINT" },
        { "say", "Always map the choke points before sparks fly, %t -- small frames slip through tight gaps!", "CHUCKLE" },
      },
      grim = {
        { "emote", "measures doorways, air vents, and escape paths with crisp focus. \"Tight corridors, heavy stone, stale dust. Stay alert.\"", "NOD" },
        { "say", "Cramped angles and deep shadows, %t. Keep eyes forward.", "POINT" },
      },
      jovial = {
        { "emote", "spins cheerfully on tiny heels taking in every archway. \"Ooh, neat stonework -- only needs two brass lamps and a tiny conveyor belt!\"", "CHUCKLE" },
        { "say", "Quite the grand backdrop we found today, %t! Makes Tinkertown look positively pocket-sized!", "WAVE" },
      },
      explorer = {
        { "emote", "whips out mini brass calipers to eyeball a pillar's bevel with glee. \"Textbook classic stonework and crisp echo -- logging every measurement!\"", "POINT" },
        { "say", "Look at the architecture around us, %t -- nothing back in Dun Morogh was built quite like this!", "WAVE" },
      },
      refined = {
        { "emote", "appraises the hall with poised, scholarly precision. \"Balanced load-bearing arches and tidy masonry -- commendably constructed.\"", "NOD" },
        { "say", "Observe the symmetry around us, %t -- proper craft always shows.", "BOW" },
      },
      eccentric = {
        { "emote", "taps a tiny brass tuning fork on the floor and beams wildly. \"Aha! Exact B-flat stone resonance -- this room has DELUXE acoustics!\"", "CHUCKLE" },
        { "say", "Feel that quirky little draft curling past our ankles, %t? Fascinating fluid dynamics!", "WAVE" },
      },
      zealous = {
        { "emote", "stands tall on tiptoe, sweeping a bright, fierce gaze over the floor. \"Workshop or fortress, gnomish brilliance owns this arena today!\"", "SALUTE" },
        { "say", "Look around and mark this stage, %t -- soon it echoes with our triumph!", "POINT" },
      },
      grizzled = {
        { "emote", "checks floor traction, ledges, and doorway clearances with veteran calm. \"Dry stone, tight choke. Worked tighter vents in Gnomeregan.\"", "NOD" },
        { "say", "Know your footing before the pull, %t. Slick stone beats fancy gadgets every time.", nil },
      },
      humble = {
        { "emote", "gazes upward with bright, quiet appreciation beneath tilted goggles. \"Every new hall in Azeroth teaches a curious mind something fresh.\"", "BOW" },
        { "say", "So glad to explore grand places like this beside you, %t.", "WAVE" },
      },
    },
    vibe = {
      honorable = {
        { "emote", "stands poised, goggles reflecting steady, calm focus. \"A crisp equilibrium settles over us -- fine company and clear intent.\"", "NOD" },
        { "say", "The mood feels balanced and reliable right here, %t. Glad to share this watch.", "BOW" },
      },
      boisterous = {
        { "emote", "hops excitedly on tiny boots with a dazzling grin. \"Can you feel that high-voltage buzz in the air?! Something awesome is about to click!\"", "CHEER" },
        { "say", "Peak-output energy right now, %t! Every spring in my pack is humming!", "WAVE" },
      },
      mystic = {
        { "emote", "pauses still, attuned to the subtle hum of the quiet room. \"The moment balances like a perfectly weighted pendulum.\"", nil },
        { "say", "Do you sense that crisp stillness around us, %t? Big breakthroughs start in quiet moments.", "NOD" },
      },
      spiritual = {
        { "emote", "folds small hands peacefully with warm gratitude. \"A bright, gentle calm lingers here -- let us hold onto it.\"", "BOW" },
        { "say", "There is a comforting warmth in the air with you beside me, %t.", "WAVE" },
      },
      cunning = {
        { "emote", "lets a clever smirk shine beneath brass lenses while reading the hush. \"That sharp electric tickle? Means prime opportunity is inches away.\"", "CHUCKLE" },
        { "say", "Keen mood in the room today, %t -- bright minds always profit from stillness like this.", "NOD" },
      },
      grim = {
        { "emote", "stands motionless and alert in the quiet air. \"Too silent. Calm means something is winding up.\"", "NOD" },
        { "say", "Tense stillness here, %t. Stay sharp.", nil },
      },
      jovial = {
        { "emote", "rocks happily on polished boots with an upbeat grin. \"Oh, now THIS is A-plus company -- warm cheer and zero gear jams!\"", "WAVE" },
        { "say", "Tell me you feel these sparkling spirits too, %t! Best crew in the Alliance!", "CHUCKLE" },
      },
      explorer = {
        { "emote", "takes in the hushed moment with wide-eyed, restless excitement. \"That unbeatable spark right before discovering a brand-new marvel!\"", "CHEER" },
        { "say", "Whole place feels alive with invention right now, %t!", "WAVE" },
      },
      refined = {
        { "emote", "maintains neat, scholarly poise in the quiet stillness. \"A remarkably agreeable atmosphere -- tidy, lucid, and civilized.\"", "NOD" },
        { "say", "One truly enjoys a well-calibrated hush like this, %t.", "BOW" },
      },
      eccentric = {
        { "emote", "holds up a miniature copper coil that emits a tiny happy chirp. \"Ooh! Pure effervescent curiosity with a hint of ozone -- today's mood scores twelve!\"", "CHUCKLE" },
        { "say", "Hold still a second, %t -- do you feel that fizzy spark tingling around our eyebrows?!", "WAVE" },
      },
      zealous = {
        { "emote", "lifts a proud chin, eyes shining with fierce gnomish conviction. \"Charged to full capacity! This is the stillness before brilliant victory!\"", "SALUTE" },
        { "say", "Feel that unstoppable momentum building in the air, %t! No foe outthinks us!", "CHEER" },
      },
      grizzled = {
        { "emote", "exhales steadily, goggles resting easy yet watchful. \"Calm stretch. Enjoy the peace while nothing is sparking.\"", "NOD" },
        { "say", "Steady mood, steady squad, %t. Works for me.", nil },
      },
      humble = {
        { "emote", "smiles warmly, letting the gentle pause settle cleanly. \"Simply glad for a peaceful moment among kind friends.\"", "BOW" },
        { "say", "There is a bright, welcoming calm here with you, %t.", "WAVE" },
      },
    },
  })
end

-- ------------------------------- 2. Alliance -> Skyborne Cross-Race Banter --
do
  appendBanter("human", "skyborne", {
    hello = {
      { "say", "Well met, %t! Stormwind and Dalaran are glad to stand beside the High Order!", "WAVE" },
      { "emote", "lays a hand over the heart warmly toward %t. \"Good to see a Shen'dorei ally off the Dalaran skyboat!\"", "SALUTE" },
    },
    bye = {
      { "say", "Safe travels back toward Dalaran and Valanaar, %t! Fair winds!", "WAVE" },
      { "say", "Until next time, %t -- keep those High Order ley-lines steady!", "BOW" },
    },
    thanks = {
      { "say", "Many thanks, %t! Elaadrin Evengale sent Stormwind some mighty fine allies!", "THANK" },
      { "emote", "presses a grateful hand over the heart before %t. \"Crisp Shen'dorei teamwork -- much obliged!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Stormwind always looks after its High Order allies!", "NOD" },
      { "say", "Anytime, %t -- glad to help a traveler down from Zephras Isle!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My apologies, %t! Hope my heavy Stormwind boots did not jostle those neat hair-feathers!", "BOW" },
      { "say", "Tough turn, %t! Keep that Shen'dorei poise -- steadier ground waits ahead.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Sharp Highborne humor, %t -- even the Kirin Tor would crack a grin!", "LAUGH" },
      { "emote", "grins warmly at %t's jest. \"Splendid! Never knew Skywall folk were this funny!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Clear as Dalaran crystal -- I am right beside you!", "NOD" },
      { "say", "Agreed cleanly, %t! Stormwind and High Order in lockstep!", "SALUTE" },
    },
    no = {
      { "say", "No, %t! You can Walk on Air if that goes sideways -- I just hit the cobblestones!", "NO" },
      { "say", "I must pass, %t -- let us pick a safer angle for lowland boots!", "NO" },
    },
    grats = {
      { "say", "Bravo, %t! Making Valanaar and Stormwind alike proud today!", "APPLAUD" },
      { "say", "Huzzah, %t! Magnificent work for the High Order!", "CHEER" },
    },
    taunt = {
      { "say", "All fancy hair-feathers and Highborne airs, %t -- come test Stormwind steel!", "POINT" },
      { "emote", "smirks boldly at %t. \"Floating islands make soft fighters -- step up and prove me wrong!\"", "LAUGH" },
    },
    buff = {
      { "say", "A crisp Alliance blessing to keep our swift Shen'dorei ally sharp, %t!", "NOD" },
      { "emote", "weaves a bright blessing over %t. \"Steady strength for High Order stride!\"", "WAVE" },
    },
    water = {
      { "say", "Chilled conjured water for %t -- fresh enough to rival Zephras's high springs!", "WAVE" },
      { "say", "Drink deep, %t! Keeps High Order focus crisp all day!", "NOD" },
    },
  })

  appendBanter("dwarf", "skyborne", {
    hello = {
      { "say", "Well met, %t! From Ironforge's deep halls to Zephras's high spires -- good to see a Shen'dorei!", "WAVE" },
      { "emote", "tugs a braided beard with a hearty grin at %t. \"Fancy hair-feathers! Do they hold up near the Great Forge?\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Safe travels back to Dalaran's skyboat, %t -- keep your boots steady!", "WAVE" },
      { "say", "Fair winds and sturdy stone until we meet again, %t!", "SALUTE" },
    },
    thanks = {
      { "say", "Hearty thanks, %t! Swift as a gale and solid as Khaz Modan when it counts!", "THANK" },
      { "emote", "strikes a stout fist to the chest before %t. \"Fine High Order aid -- much obliged!\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, %t! Ironforge always backs its High Order allies!", "NOD" },
      { "say", "Anytime, %t -- happy to anchor a light-footed Shen'dorei!", "CHUCKLE" },
    },
    sorry = {
      { "say", "My bad, %t! Dwarven boots stomp a bit heavier than Valanaar's walkways!", "BOW" },
      { "say", "Rough knock, %t! Stand stout -- fairer currents wait round the corner.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Good dry wit, %t -- nearly as sharp as Dun Morogh frost!", "LAUGH" },
      { "emote", "beams up at %t, beard bouncing merrily. \"Splendid crack! Even King Magni would grin at that!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Deep stone and high spires agree completely!", "NOD" },
      { "say", "Agreed, %t! Solid High Order plan -- count Khaz Modan in!", "SALUTE" },
    },
    no = {
      { "say", "No chance, %t! Walk on Air works for you, not for a dwarf in heavy boots!", "NO" },
      { "say", "Hard pass, %t -- let us keep both heels firmly on solid rock!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Worthy of a toast in Ironforge and Valanaar alike!", "CHEER" },
      { "say", "Well earned, %t! Fine triumph for the High Order!", "APPLAUD" },
    },
    taunt = {
      { "say", "All windswept ears and zero ballast, %t -- one dwarven shove and you are gliding backward!", "LAUGH" },
      { "emote", "plants stout boots and grins fiercely at %t. \"Come try moving mountain stone, elf!\"", "POINT" },
    },
    buff = {
      { "say", "A stout Alliance blessing to pair with Shen'dorei speed, %t!", "NOD" },
      { "emote", "settles a bright blessing cleanly over %t. \"Solid backing for High Order craft!\"", "WAVE" },
    },
    water = {
      { "say", "Cold conjured water for %t -- cleaner than snowmelt, even without Ironforge stout!", "CHUCKLE" },
      { "say", "Drink up, %t! Keeps a swift Shen'dorei sharp through any delve!", "WAVE" },
    },
  })

  appendBanter("nightelf", "skyborne", {
    hello = {
      { "say", "Elune-adore, cousin %t. Ten thousand years since Eldre'Thalas, and the Shen'dorei walk beside us once more.", "BOW" },
      { "emote", "inclines long ears with ancient Darnassian grace toward %t. \"Well met, kin -- swept-back ears and hair-feathers suit you well.\"", "WAVE" },
    },
    bye = {
      { "say", "Walk lightly back to Valanaar's spires, cousin %t -- may our kin meet again soon.", "BOW" },
      { "say", "Fair winds and Elune's peace upon your path, %t.", "WAVE" },
    },
    thanks = {
      { "say", "Deepest gratitude, cousin %t -- Eldre'Thalas's discipline shines bright in your aid!", "THANK" },
      { "emote", "presses slender fingers over the heart before %t. \"Thank you, kin -- ancient rift fades before deeds like that.\"", "BOW" },
    },
    yw = {
      { "say", "Think nothing of it, cousin %t -- Kaldorei and Shen'dorei stand together now.", "NOD" },
      { "say", "Gladly given, %t -- ten millennia is long enough to keep score.", "CHUCKLE" },
    },
    sorry = {
      { "say", "Forgive that misstep, cousin %t -- even ageless elves stumble once a century.", "BOW" },
      { "say", "A hard turn, %t -- patience endures across ages; steadier hours await.", "NOD" },
    },
    laugh = {
      { "say", "Haha! Ten thousand years in Skywall and your dry Darnassian humor never faded, %t!", "LAUGH" },
      { "emote", "smiles warmly with silver eyes bright toward %t. \"Well struck, cousin -- genuinely amusing!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, cousin %t -- when Kaldorei and Shen'dorei agree, wisdom speaks clearly.", "NOD" },
      { "say", "Agreed cleanly, %t -- ancient kin moving as one!", "BOW" },
    },
    no = {
      { "say", "No, cousin %t -- Eldre'Thalas taught us both what hasty arcana risks!", "NO" },
      { "say", "I must decline, %t -- let us choose a calmer, wiser path.", "NO" },
    },
    grats = {
      { "say", "Splendidly earned, cousin %t! Darnassus and Zephras Isle alike honor that feat!", "APPLAUD" },
      { "say", "Bravo, %t! Timeless elven mastery -- proud to call you kin!", "CHEER" },
    },
    taunt = {
      { "say", "Still stubborn as the day you fled Eldre'Thalas, %t -- show me if Skywall sharpened your nerve!", "POINT" },
      { "emote", "lifts a silver-eyed brow mockingly at %t. \"All polished Highborne airs and half a step behind a Sentinel!\"", "CHUCKLE" },
    },
    buff = {
      { "say", "A calm blessing of Teldrassil to steady our Shen'dorei cousin, %t.", "BOW" },
      { "emote", "weaves gentle silver light cleanly over %t. \"May ancient grace guard every swift step, kin.\"", "NOD" },
    },
    water = {
      { "say", "Clear conjured water for you, cousin %t -- crisp as Darnassus's moonwells!", "WAVE" },
      { "say", "Refresh yourself, %t -- pure water shared freely between ancient kin.", "NOD" },
    },
  })

  appendBanter("gnome", "skyborne", {
    hello = {
      { "say", "Well met, %t! Quick question: what exact thrust ratio keeps Zephras Isle's ley-pylons floating?!", "WAVE" },
      { "emote", "tilts brass goggles all the way up toward %t with bright delight. \"Hello! Love the hair-feathers -- very aerodynamic!\"", "CHUCKLE" },
    },
    bye = {
      { "say", "Safe gliding back to Dalaran's skyboat, %t -- send me pylon blueprints if you find any!", "WAVE" },
      { "say", "Fair winds and smooth aerodynamics until next time, %t!", "BOW" },
    },
    thanks = {
      { "say", "Brilliant assist, %t! High Order precision plus gnomish ingenuity equals unstoppable!", "THANK" },
      { "emote", "tips brass goggles enthusiastically up toward %t. \"Peak teamwork -- thank you kindly!\"", "BOW" },
    },
    yw = {
      { "say", "Gladly done, %t! Happy to help keep our favorite High Order elf running smoothly!", "NOD" },
      { "say", "Anytime, %t -- just let me study Walk on Air's lift curve later!", "CHUCKLE" },
    },
    sorry = {
      { "say", "Oops, sorry, %t! My pocket stabilizer nearly bumped your Galestrider stirrup!", "BOW" },
      { "say", "Tough bounce, %t! Tweak the trim and we nail the next turn cleanly!", "NOD" },
    },
    laugh = {
      { "say", "Haha! Ten out of ten Shen'dorei wit, %t -- almost blew a goggle lens laughing!", "LAUGH" },
      { "emote", "bounces brightly on tiny heels below %t. \"Genius punchline -- Tinkertown approves!\"", "CHUCKLE" },
    },
    yes = {
      { "say", "Aye, %t! Your ley-logic and my schematics agree one hundred percent!", "NOD" },
      { "say", "Agreed cleanly, %t! High Order and Gnomeregan in perfect sync!", "SALUTE" },
    },
    no = {
      { "say", "Nope, %t! You can Walk on Air off that drop -- my parachute only opens seventy percent of the time!", "NO" },
      { "say", "Hard pass, %t -- my pocket calculator says that idea ends in sparks!", "NO" },
    },
    grats = {
      { "say", "Huzzah, %t! Precision-grade High Order triumph!", "CHEER" },
      { "say", "Bravo, %t! Every scholar in Tinkertown and Dalaran ought to cheer!", "APPLAUD" },
    },
    taunt = {
      { "say", "All tall Shen'dorei poise and zero low-altitude awareness, %t -- watch your kneecaps!", "LAUGH" },
      { "emote", "taps brass goggles with a cheeky smirk up at %t. \"Fancy hair-feathers do not stop superior gnomish torque!\"", "POINT" },
    },
    buff = {
      { "say", "A finely tuned Alliance blessing for %t -- calibrated for Wind Blessed output!", "CHUCKLE" },
      { "emote", "sends a neat shimmer of bright energy upward to %t. \"Boosted specs and zero static -- go shine!\"", "NOD" },
    },
    water = {
      { "say", "Ice-cold conjured water for %t -- filtered to exact Gnomeregan purity standards!", "WAVE" },
      { "say", "Drink up, %t! Reading leylines all day builds a serious arcane thirst!", "CHUCKLE" },
    },
  })
end
