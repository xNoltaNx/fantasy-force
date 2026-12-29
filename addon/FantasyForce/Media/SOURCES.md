# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.
The RP wheel's ring and soft disc (`RpRing.tga`, `RpDisc.tga`), and the pie's bubble for nested choices
(`RpBubble.tga`), and the tapped pie's Say/Group chip and glyphs (`RpChip.tga`, `RpChipIcons.tga`), are drawn by `tools/make-rp-wheel-art.mjs`; its pictures
are the game's own icons, named by path, never shipped, except the Talk pie's seven hand-painted medallions —
Thumbs Up (`RpThumbUp.tga`, Yes: armored gold gauntlet with emerald arcane glow), Thumbs Down (`RpThumbDown.tga`, No:
armored gold gauntlet with crimson ember glow), Laugh (`RpLaugh.tga`, Laugh: laughing burnished-gold comedy mask with
amber mirth sparks), Hello (`RpHello.tga`, Hello: open-palm armored gold gauntlet waving with sky-blue and gold
sparkles), Sorry (`RpSorry.tga`, Sorry: two armored gold gauntlets pressed together in earnest apology with soft
misty-blue aura), Bye (`RpBye.tga`, Bye: open wooden arched tavern doorway glowing with golden sunset light and a bold gleaming ivory-and-gold curved exit arrow sweeping outward against deep twilight indigo),
and Victory (`RpVictory.tga`, Victory: single gleaming bright-gold champion's trophy chalice with sweeping handles and soft golden halo against uncluttered royal indigo)
— all 128x128 uncompressed 32-bit RGBA circular-cropped TGAs, bottom-left origin,
generated on 19 Dec via Proofer's Gemini plan image model at $0 in Classic WoW painterly ability-icon style (ours to
ship). Its open and close sounds are our own (RpOpen*.ogg, RpClose*.ogg,
below), and so are the voice wizard's (RpWiz*.ogg, below them).

## The voice wizard's pictures (RpCard*.tga, RpVoice*.tga)

Sixteen cards (`RpCard<Key>.tga`, the wizard's questions) and seven portraits (`RpVoice<Name>.tga`, one per voice), 256x256,
24-bit, written by `tools/make-rp-wizard-art.mjs`. **The portraits are paintings (17 Dec); the cards are stand-ins for
now** (a dusk gradient and a glow in each picture's own colour, painted by that script, ours) till theirs are painted.
The paintings are Proofer's image tool on a plan (Gemini; the generator's own original work, ours to ship), each
repainting in-game screenshots of a real place in the game's own look; `node tools/make-rp-wizard-art.mjs --from <dir>`
cuts each to the wizard's shape (a card 3:4, a portrait square) and scales it over its stand-in, so they swap in with a
`/reload`.

The portraits' shared style line: "Repaint this as an upscaled, painterly version of a World of Warcraft in-game
screenshot of <the place>, in the game's own colours, shapes and light: its chunky stylised forms,
saturated-but-soft hand-painted textures, warm sun with soft rays. Strong atmospheric depth: the far distance fades into
pale haze, and only the near ground carries detail. No text, no logos. Not photographic, not hyper-detailed, no HDR, no
glow, no high contrast. Soft, subdued and heroic, like the painted reference's brushwork. Square framing for a small
portrait: one clear focal figure or group in the game's chunky stylised proportions, seen from behind or in silhouette
with no face shown, so they could be any race; big simple shapes that still read when small, the mood carried by the
light." Each was given in-game screenshots of its place (and of its light), and a painted scene for the brushwork only.

- **Honorable:** Thunder Bluff's mesas seen across Mulgore's plains at sunrise. A lone warrior seen from behind, standing tall on a grassy rise with a war banner on a spear planted beside them, facing the sunrise over Thunder Bluff's tall flat-topped mesas, their rope bridges and tents, across Mulgore's golden grass plains and dark pines; slow golden god rays through the morning haze. Light: a golden dawn sun with slow, soft god rays. Then an edit of the figure only (17 Dec): a heavy hooded travelling cloak with a fur-trimmed mantle over the armour, no skin showing, an ordinary build, so the warrior could be any race rather than an orc.
- **Boisterous:** a Horde camp at the Crossroads in the Barrens. A rowdy Horde camp at the Crossroads: a big crackling bonfire in the middle, a small crowd of burly silhouetted figures around it raising tankards and axes and roaring with laughter, the spiked Horde watchtower, hide tents and red banners behind, the Barrens' savanna fading into hot dusty haze. Light: a hot, bright high sun, with warm firelight on the figures.
- **Mystic:** Mount Hyjal's moonlit woods and a still lake at night. A robed seer with a tall staff, seen from behind, standing at the edge of a still lake at night under a huge pale moon and a sky full of stars; faint blue-violet motes of light drift over the water, dark pines and great ancient trees fade into blue mist. Light: cool blue-violet moonlight and starlight, soft and dim.
- **Spiritual:** Spirit Rise, on Thunder Bluff's mesas, at first light. A robed figure seen from behind, arms raised in open praise toward the dawn sky, standing among tall painted tauren totem poles and hide tepees with crossed poles on the grassy mesa top, a rope bridge to the next mesa, pale spirit wisps rising softly into the sky, morning mist filling the plains far below. Light: pale pearl-and-rose first light before the sun, soft and calm.
- **Cunning:** a foggy village of dark pines in Silverpine Forest at night. A hooded figure in a dark cloak, half in shadow at the corner of a timber house, looking back over one shoulder with the face hidden in the hood, in a foggy night village of dark pines and steep pointed rooftops; one small warm lantern in a far window; cold blue fog swallows the distance. Light: cold blue night fog and low moonlight, one small warm lantern far off.
- **Grim:** Lordaeron's misty lakeshore in the rain. A lone cloaked figure seen from behind on a wet cliff road in grey rain, looking out over a misty lake to a ruined stone keep on a crag, dark pines along the shore, everything fading into grey fog. Light: flat overcast grey light, soft rain and fog.
- **Jovial:** a traveller's camp in the Barrens at sunset. A cosy traveller's camp in the Barrens at sunset: a canvas tent, a crackling campfire with a cooking pot and a roasting spit, two silhouetted friends sharing mugs and laughing beside it, a big spreading tree and the Barrens' flat-topped trees against a warm orange sunset. Light: a warm, low sunset sun and golden campfire light.

What each card shows (the subjects the cards' prompts start from):

- **Charge** (card): A lone warrior in heavy fur-and-iron armour charging headlong down a grassy hill toward a distant battle line, a great axe raised high, war banners streaming behind, dust and sparks flying. Seen from behind and below, the face never shown. Tall composition, the subject centred.
- **Hold** (card): A shield wall of battered round shields locked rim to rim in a narrow stone mountain pass, spear points bristling over the shields, one tall standard planted in the ground, enemy torches massing beyond in the dusk. Seen from just behind the defenders, no faces shown. Tall composition, the subject centred.
- **Unseen** (card): A hooded figure crouched on a thick moonlit jungle branch high above an enemy camp, two curved daggers glinting, the face lost in the hood's shadow, fireflies and mist drifting below, campfires far beneath. Tall composition, the subject centred.
- **Spirits** (card): A robed shaman with the face hidden under a deep hood, arms raised before a carved wooden totem crackling with lightning, glowing blue-green spirit wolves and ghostly ancestor figures rising out of the earth around them in a storm of light. Tall composition, the subject centred.
- **Tale** (card): A burly adventurer standing on a log beside a roaring campfire, arms flung wide in the middle of a story, a tankard sloshing, the firelight throwing a huge dragon-shaped shadow on the canyon wall behind, companions as dark silhouettes in the foreground. The storyteller seen from behind, face never shown. Tall composition, the subject centred.
- **Meal** (card): A close view of rough hands passing a steaming wooden bowl and a torn loaf of bread across a warm campfire, a roast turning on a spit and a battered kettle, several companions' hands reaching in, a cosy golden glow under a starry sky. No faces. Tall composition, the subject centred.
- **Flames** (card): A hooded seer kneeling close to a campfire at night, staring into the flames where glowing visions of a distant tower and a circling crow take shape in the rising smoke, embers swirling, the face hidden in the hood. Tall composition, the subject centred.
- **Coin** (card): A gloved hand stacking gold coins beside a flickering candle on an upturned crate, a small open ledger, a dagger stuck point-down in the wood, a shadowed hooded figure leaning behind with only a sly glint where the eyes are. Tall composition, the subject centred.
- **Faith** (card, "My faith"): A figure kneeling with head bowed before a great carved totem at a hilltop shrine at sunrise, both hands open and raised in praise, offerings of fruit, feathers and lit candles laid at its foot, warm golden light pouring down through the clouds onto them. The face hidden under a hood. Tall composition, the subject centred.
- **Friends** (card): Four adventurers of very different builds seen from behind, arm in arm on a cliff top at sunset, laughing, packs, a staff, a bow and an axe on their backs, a vast golden valley and a winding river below. No faces shown. Tall composition, the subject centred.
- **Secrets** (card): An ancient leather tome lying open on a carved stone altar, glowing runes lifting off its pages in spirals of violet light, guttering candles, rolled scrolls and a small carved idol, deep shadows of a forgotten library behind. No people. Tall composition, the subject centred.
- **Scars** (card): A close view of a battle-worn warrior's armoured shoulder and bare forearm crossed with old scars, a cracked pauldron with a broken arrow shaft still in it, the fist gripping a notched blade, rain and firelight. No face. Tall composition, the subject centred.
- **Laugh** (card): An adventurer seen from behind, head thrown back laughing, one hand on the hip, while a towering wraith of black smoke with a hooded skull shape looms over them and comes apart into harmless embers, bright sparks everywhere. The face never shown. Tall composition, the subject centred.
- **Stand** (card): A lone armoured warrior standing firm on a rocky outcrop, blade raised, facing a vast dark storm-tide of shadow with a great skeletal shape inside it, a break of golden light behind the warrior. Seen from behind, the face never shown. Tall composition, the subject centred.
- **Bargain** (card): A hooded figure seated at a small stone table in a crypt, rolling bone dice against a cloaked spectral figure made of pale mist with two glowing eyes, stacked coins and a lantern between them. The living figure's face hidden in the hood. Tall composition, the subject centred.
- **Walk** (card): A cloaked figure walking calmly between leaning gravestones under a huge pale moon, ravens perched on the stones, wisps of ghostly blue light drifting alongside like old companions. Seen from behind, the face never shown. Tall composition, the subject centred.

### The welcome's painting (RpWelcome.tga)

The wizard's welcome (17 Dec): the Crossroads in the Barrens at golden dusk, seen from far back, the whole camp small in a
wide landscape: the Crossroads' horned watchtower with its red Horde banners, a hide tent and a teepee, a spiked
palisade with torches, and just above the middle a small campfire with four Horde travellers round it (a troll, a
tauren, an orc and a Forsaken), flat golden savanna and far red mesas sinking into haze, the bottom third open ground
for the wizard's row of voices. Painted the same way (Gemini on a plan; ours to ship) from in-game shots of a Horde
camp's campfire at sunset in WoW Forever, the Crossroads from above, and a Horde camp in Forever's light (stacked on one
board), with an earlier take of the scene for its look, in the portraits' style line. `make-rp-wizard-art.mjs --from`
cuts it 16:9 and squeezes it to 1024x512; the wizard shows a 2.48:1 part of it.

### RP Talk custom icons (`RpWish.tga`)

- **`RpWish.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp wish` Talk situation (19 Dec 2026, v2 36px readability redesign), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan; original work, ours to ship): a single oversized chunky 3/4-view carved ivory-white and burnished-gold Warcraft gaming die with bold, deeply recessed jet-black pips (`5` top, `3` left, `2` right) popping off a clean dark emerald-teal vignette backdrop, circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`) so it sits cleanly inside `RpRing.tga` with zero corner bleed.
- **`CookFireArt.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft hearth campfire emblem (19 Dec 2026), generated at `$0` via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan; original work, ours to ship): blazing golden-orange campfire flames leaping from crossed charred logs over a glowing bed of embers framed in a dark wrought-iron hearth ring, cut to transparent exterior with soft un-premultiplied ember glow.
- **`CookFireHero.tga` (`256x256`, 32-bit uncompressed RGBA, bottom-left origin, `imgType=2`, `bpp=32`, `desc=0x08`, `border_max_alpha=0`):** Hand-painted Classic World of Warcraft borderless crackling hearth campfire illustration for CookingUI's big lower-right `"Start a Fire"` hearth stage (19 Dec 2026), generated at `$0` via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan; original work, ours to ship): chunky crossed charred dark-oak campfire logs resting on glowing molten embers and cozy dark hearth stones with tall lively golden-orange dancing flames and rising sparks — strictly borderless (zero ring/frame/box), extracted from chroma-green with flame-aware edge despill and premultiplied Lanczos downscaling to clean zero-halo transparent alpha.
- **`RpLore.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp lore` (`/rp scout`, `/rp boss`, `/rp bestiary`, `/rp tactics`, `/rp brief`, `/rp intel`) Talk situation (19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, `$0`; original work, ours to ship): a chunky riveted antique-brass scout spyglass with a gleaming faceted sapphire-teal crystal lens angled diagonally across an open leather-bound Warcraft bestiary tome with glowing golden-ivory pages and a crimson ribbon bookmark against an uncluttered deep midnight-emerald and dark indigo vignette backdrop (distinct at 36px from `RpOnward.tga`, `RpComfort.tga`, `RpJoke.tga`, `RpBreak.tga`, and `RpVictory.tga`), circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`, `752` partial-alpha pixels, `65,554` bytes) so it sits cleanly inside `RpRing.tga` with crisp 36px readability and zero corner bleed.
- **`RpAllGood.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp allgood` (`/rp np`, `/rp noworries`, `/rp noproblem`, `/rp alright`, `/rp itsalright`, `/rp fine`, `/rp forgive`, `/rp chill`, `/rp dontsweatit`) "No Worries" Talk situation (19 Dec 2026), generated at `$0` via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, job `job_01MA93TTW28784M1P620AJ`; original work, ours to ship): a calm, relaxed warm antique-gold and burnished-brass open palm framed by vibrant emerald-jade laurel olive branches with subtle golden peace sparkles over a deep dark forest-teal vignette backdrop, framed cleanly inside `RpRing.tga` with circular anti-aliased exterior alpha (`r=61..63px`, `752` partial-alpha pixels, `65,554` bytes) for crisp 36px readability and zero corner bleed.
- **`RpVibe.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp vibe` (`/rp vista`, `/rp view`, `/rp scenery`, `/rp mood`) Talk situation inside `World & Lore` (20 Dec 2026), generated at `$0` via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, job `job_01MAAP5G346W4FKTHYWQDQ`, style-anchored to `RpLore.tga`; original work, ours to ship): a luminous golden sunset mountain vista framed by two jagged dark-indigo Warcraft peaks over shimmering turquoise-amber water under warm rose-gold twilight clouds, circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`, `752` partial-alpha pixels, `65,554` bytes, `border_max_alpha=0`) for crisp 36px readability inside `RpRing.tga` and unmistakable silhouette beside `Setting` and `Experience & Lore`.
- **`RpTalk.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the main `Talk` radial slice (`RpPieTalk.lua`, replacing Blizzard's low-resolution 32x32 `UI-ChatIcon-Chat-Up`, 22 Dec 2026), generated at `$0` via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, job `job_01MAGF08MN55GRV6CM62BP`; original work, ours to ship): a bold glossy burnished-gold Warcraft speech bubble with rich amber bevel shading and a curved bottom-right tail over a deep dark charcoal-obsidian radial vignette, circular-cropped with clean anti-aliased exterior alpha (`r=60.5..63px`, `65,554` bytes) for crisp readability inside `RpRing.tga`.
- **`RpCheers.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp cheers` (`/rp toast`, `/rp gg`, `/rp nice`, `/rp kudos`, `/rp props`, `/rp huzzah`, `/rp woot`, `/rp yay`, `/rp gj`) Talk situation inside `Banter & Cheer` (25 Dec 2026, Director-approved in `qr_01MAQR82DDHP0H9JW7ZH9Z`), generated at `$0` via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan; original work, ours to ship): clinking tavern tankards/goblets with warm golden celebratory froth and amber sparks against a dark radial backdrop, circular-cropped (`65,554` bytes) for crisp 36px readability inside `RpRing.tga`.

## Toxic.ogg (a toxic player nearby)

A "womp womp wooomp" with gas sizzling and popping up to its last beat, played together with the game's own coughs, which the
addon asks the game for by their ids and never ships. Ours is recordings only, cut, slowed, smoothed and bent down at the end
by `tools/make-toxic-sound.mjs` (the Director's pick, 15 December 2026). All checked 15 December 2026:

- **Recording, CC0:** "Womp Womp on Muted Cornet", played and recorded by Paloma.SSSS (Freesound 841370,
  https://freesound.org/people/Paloma.SSSS/sounds/841370/). From Freesound's high-quality preview.
- **Recordings, PDSounds** (public domain):
  - `oil.ogg`: "Oil boiling", by ezwa (https://commons.wikimedia.org/wiki/File:Oil_boiling.ogg), the pops and some of the sizzle.
  - `chortling.ogg`: "water bubbles chortling", by stephan (https://commons.wikimedia.org/wiki/File:Water_bubbles_chortling.ogg).
- **Recording, National Park Service** (Yellowstone's Sound Library, "in the public domain"; credit asked for,
  https://www.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm): `fumlarge.mp3`, a fumarole at Norris Geyser Basin,
  NPS/Jennifer Jerrett (`yell-NorrisPorcelainBasinFumerole.mp3`, sounds-fumaroles.htm).

## Goat.ogg (the GOATED bleat)

- **Recording:** "Herd of goats bleating", by stephan, recorded for PDSounds (record 161).
- **Licence:** public domain (the file's page carries `PD-author` / `PD-pdsounds.org`), checked 14 December 2026.
- **File's page:** https://commons.wikimedia.org/wiki/File:Herd_of_goats_bleating.ogg
- **What was done to it:** one bleat cut out, the background tone and hiss turned down, faded and normalized
  (`tools/make-goat-bleat.mjs`), then tuned and scored by `tools/make-goat-sound.mjs`, candidate A (the Director's
  pick, 14 December 2026): a celesta twinkle in D major that the goat answers, landing on D4, with sparkle, as loud as the toxic sound. The
  music and sparkle are synthesized by that script.

## RpOpen1-5.ogg, RpClose1-4.ogg (the RP button: the wheel opening and closing)

A parchment flip with its crack rounded off, then a warm gold bell (a celesta note with a brass finger cymbal's colour under
it, kept under 4.5 kHz) as the wheel lands; the close is the page rolling back and a soft bell tick. Four opens with a small
pitch and level spread plus a rare fifth, and four closes, so a button pressed often doesn't tire. Recordings only, cut,
layered and levelled to the game's own menu-open sound by `tools/make-rp-sound.mjs --pick b` (the Director's pick,
17 December 2026, "parchment and gold"). Its sources stay out of git (their licences forbid passing the files on); the
script's sources list names each:

- **Sonniss #GameAudioGDC bundles** (royalty-free, no attribution required; the raw files may not be passed on):
  - "Page_Turn_14" (CB Sounddesign, Infographic SFX, GDC 2020);
  - "Paper_Pergament_Pages_Turn_Flip_20" (The Soundcatcher, Paperlife, GDC 2017);
  - "CATALOGUE_Page_Turn_9" (Touchdown Audio, The White Stuff, GDC 2019).
- **Native Instruments, Maschine 2 Factory Library:** "Celesta C6" and "FingerCym Kingdom", only ever inside this designed
  sound, never as files of their own (their licence).

## RpWiz*.ogg (the voice wizard)

The wizard's bigger moments (17 December 2026, the Director: "nice polished audio for the starting profile wizard"),
re-voiced the same day after their Notes on the first set ("too magical / bardish for wow"; the choir picked for the
result; "really hollow and lacking the full sound stage and impact"): the same foley in every direction under one of
three musical layers, all in G, in stereo in a stone hall, every result carried by a low choir.
`tools/make-rp-sound.mjs --wizard --direction <a|b|c> --media <Media dir>` writes any one; the files here are **C**, the
script's `WIRED`.

- `RpWizWelcome.ogg`: the welcome, laid on its animation's beats: a book opened on the painting with a parchment page,
  the music building into the crest's arrival, a note as each voice lands in its slot (rising through G minor's
  pentatonic) and a full chord as the red button comes.
- `RpWizBegin.ogg`: Find my voice, a page turned and two notes, G then D.
- `RpWizPick1-5.ogg`: a card picked, laid down with two notes, a different pair each take; the fifth, the rare one,
  adds a colour of its own.
- `RpWizSoFar1-3.ogg`: the voice so far, a pen writing the whole line as it's written in (1.1 s, no music): pieces of
  the one fountain pen recording, played as recorded, never stretched (`tools/rp-wizard-cues.mjs`'s `QUILL`).
- `RpWizResult.ogg`: the result, the reward: a pickup as the portrait comes, then the low choir's G major chord over the
  direction's big drums and low notes.
- `RpWizKeep.ogg`: Keep, the book shut on its clasp over a low drum and note (the button's own open plays over it when
  Keep opens the wheel).
- `RpWizAgain.ogg`: Try again, pages riffled back and the music falling home, D to G.

The three musical layers:

- **A, Horde drums and wood:** low taikos, djembes and a dununba, a struck log tuned to G minor's pentatonic, a gourd,
  shakers and a shekere, a wooden flute on the welcome's last chord; the choir over the drums on the result.
- **B, brass and metal:** trombones (doubling the trumpets an octave down, and on G1 and D2 in a tuba's place), trumpets
  and low horns, a timpani and an orchestral bass drum, an anvil's ring and a reversed cymbal swell; the choir under the
  brass chord on the result.
- **C, low strings and voices:** cellos and double basses plucked, struck and held (the basses bowed on D2 under the big
  moments), the male choir, an orchestral bass drum and a timpani.

Levels, each file's loudest 200 ms K-weighted, per speaker: the welcome -24, Find my voice -29.5, a card -31.5 (with a
small spread), the voice so far -34, the result -20.5 (the Director's Note, 17 Dec: "a bit quieter"; 5.2 dB under the
game's quest complete as it's heard, 6.7 under its level-up), Keep -26, Try again -32. Each at most 4 dB less wide than it is deep (its side under its middle), the bass
under 120 Hz in the middle.

Recordings only, cut, tuned, layered and levelled by `tools/make-rp-sound.mjs --wizard`, against the button's own levels
and the game's (measured over the Barrens' day music at the game's default music volume). Its sources stay out of git;
the script's sources list names each:

- **Sonniss #GameAudioGDC bundles** (royalty-free, no attribution required; the raw files may not be passed on):
  - "PM_BA_BOOK_0_29 Book, Open, Paper" (PMSFX, Books Alive, GDC 2019);
  - "Paper_Pergament_Pages_Turn_Flip_20" (The Soundcatcher, Paperlife, GDC 2017);
  - "Page_Turn_14" (CB Sounddesign, Infographic SFX, GDC 2020);
  - "PAPRMisc_Antique Books Flicking Through Pages 11" (344 Audio, Antique Books, GDC 2026);
  - "Handwriting_FountainPen_023" (SoundBits, Handwriting Sound Effects, GDC 2017);
  - "Ilmarinen, blacksmith, forge, hammer, anvil, strike, loose, ringing, splash, iron, thin" (Eiravaein Works,
    Ilmarinen, GDC 2015), in B.
- **Native Instruments**, only ever inside these designed sounds, never as files of their own (their licence):
  - Maschine 2 Factory Library: "Male Choir" (G1, B1, D2, G2) and "Mixed Choir B2" (every direction); "Kick OrchPerc 1
    V3", "Kick OrchPerc 2 V3", "Timpani G1 V1" and "Timpani G1 V2" (B and C); "LowTaiko 1", "LowTaiko 2", "Taiko 3",
    "Djembe 1 V2", "Djembe 3 V2", "Djembe 5 V2", "Gourd World V2", "Gourd World V3", "Shaker Warrior", "Shekere
    RollWith", "JungleWood" (f#2 to f#4) and "Wodden Flute" (G2, D3, G3) (A); "Trombone" (G1, Db2, E2, G2), "Trumpet"
    (G2, Bb2, Db3, G3) and "RevCrash Gold" (B);
  - Battery 4 Factory Library: "Dununba AfroShop 2" (A);
  - Caribbean Current Library: "Captains Horns" (F#2, C3) (B);
  - Marble Rims Library: "Cello Ens Pizzicato", "Cello Ens Stacc", "Cello Ens Sus", "Double Bass Pizzicato", "Double
    Bass Sus" and "Double Ens Stacc" (C).
- **Kenney** (CC0, kenney.nl): "card-place-1" to "card-place-4" (Casino Audio), "bookClose" and "metalLatch" (RPG Audio).

## The character panel's fonts (CharBody.ttf, CharItemBold.ttf, CharItemHeavy.ttf, CharHeading.ttf)

All under the SIL Open Font License 1.1, each family's licence beside it (`CharBody-OFL.txt` for the three Nunito
weights, `CharHeading-OFL.txt`). Taken from the fontsource packages' latin WOFF files and repacked as TrueType unchanged
(only the file's wrapper and name differ; the font's own name and glyphs are the authors'). Checked 16 December 2026;
the two item weights 17 December 2026.

- **CharBody.ttf:** Nunito SemiBold (600), "Copyright 2014 The Nunito Project Authors
  (https://github.com/googlefonts/nunito)", from `@fontsource/nunito` 5.3.0, `nunito-latin-600-normal.woff`. The guild
  website's body font.
- **CharItemBold.ttf, CharItemHeavy.ttf:** Nunito Bold (700) and ExtraBold (800), the same authors and package,
  `nunito-latin-700-normal.woff` and `nunito-latin-800-normal.woff`. The gear's names and enchants (two of the three
  item fonts; the third is the game's own).
- **CharHeading.ttf:** Cinzel Bold (700), "Copyright 2020 The Cinzel Project Authors
  (https://github.com/NDISCOVER/Cinzel)", from `@fontsource/cinzel` 5.3.1, `cinzel-latin-700-normal.woff`.

## The character panel's textures (Char*.tga)

`CharChevron`, `CharBadge`, `CharFalloff` (the hero backdrop's darkening, none round the figure), `CharEmber`,
`CharSnow`, `CharWisp` and `CharRunes` (its glyphs are our own, strokes on a
grid from a seed, no real script's letters) are drawn by `tools/make-char-art.mjs`. The hero page also reuses the
Force Favors moment's glow, rays, ring and twinkle (`Favor*.tga`, above).
`CharSwapTab.tga` (`64x128`, uncompressed 32-bit RGBA, bottom-left origin, descriptor `0x08`) is our bespoke Warcraft
antique-bronze & obsidian chamfered gear-slot swap tab (19 Dec 2026; left `32x128` half normal pointing right, right
`32x128` half warm champagne-gold `"ADD"` highlight pointing right, horizontally mirrored via `SetTexCoord` for left
states), rendered programmatically at 16x UI supersampling (`192x528` per half) and premultiplied-alpha Lanczos
downsampled with clean transparent margins (original procedural art, ours to ship).

The race paintings (512 x 512, 24-bit) are the real places of each race's home, painted in the game's own look:

| File | Place |
| --- | --- |
| `CharLandTroll` | Sen'jin Village, Durotar (the troll's default) |
| `CharLandTrollStranglethorn` | Stranglethorn's troll ruins, near Zul'Gurub (the troll's second place, picked on the hero page) |
| `CharLandOrc` | Razor Hill, Durotar |
| `CharLandTauren` | Mulgore and Thunder Bluff |
| `CharLandForsaken` | Tirisfal Glades (Bandarion Keep) |
| `CharLandSkyborne` | Zephras Isle |
| `CharLandNeutral` | The Stonetalon Mountains at dusk (any other race) |

Each was painted by Nano Banana (on the Gemini plan) from the place's own real in-game screenshots (warcraft.wiki.gg's
and Blizzard's WoW Forever press shots) and the picked painted look, with the place named and this style line:
"an upscaled, painterly version of a World of Warcraft in-game screenshot of <the place>, in the game's own colours,
shapes and light: its chunky stylised forms, saturated-but-soft hand-painted textures, <the place's light>. Strong
atmospheric depth: the far distance fades into pale haze, and only the near ground carries detail. Open, empty ground in
the middle foreground where a character will stand. No people, no text, no logos (banners plain, no Horde crest). Not
photographic, not hyper-detailed, no HDR, no glow, no high contrast." No screenshot is in the files themselves. Each file
holds its picture cut to the hero page's art box (392 x 450) and squeezed into 512 x 512, so the panel shows it whole
and in proportion (`python tools/char-painting.py <painting.png> <Race>` cuts and squeezes one; replacing one needs a
`/reload`, a new file a restart). `tools/make-char-art.mjs --stand-ins` would draw its old stand-ins over them.

## Fishing Mode Tacklebox & Cooler art (`FishTackleBg.tga`, `FishCrest.tga`, `FishSign.tga`, `FishDangle.tga`, `FishCoolerBg.tga`)

Five bespoke hand-painted Classic World of Warcraft UI textures for the Fishing Mode Tacklebox and docked Fishing Cooler (`FishingMode.lua`, 19 Dec 2026), generated via Proofer's `gemini_plan_image` (Nano Banana on the Gemini plan; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA TGA (bottom-left origin, 8-bit alpha):

- **`FishTackleBg.tga` (`512x512`, 32-bit RGBA):** Hand-painted weathered oak & coastal driftwood angler's tackle box frame with bevelled antique burnished-brass corner clasps, ornate top center brass latch, braided nautical hemp rope inner trim, twilight coastal-teal header wash separated by an oak/brass moulding divider, and a darkened espresso-stained vertical plank interior well for high UI contrast. Exterior pure-black border notches are cleanly alpha-cut; rendered as a 3-slice vertical frame in `FishingMode.lua` so clasps, latch, and header stay undistorted at any bait row count.
- **`FishCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular antique burnished-brass & sea-teal enamel angler's medallion emblem featuring a golden-copper leaping fish, red-and-white cork bobber, and curved brass hook inside a riveted brass crest ring with nautical rope trim, cleanly radially alpha-feathered with premultiplied downscaling to sit proudly over the top-left corner of the Tacklebox.
- **`FishSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted weathered driftwood `"GONE FISHIN'"` wooden plank sign tilted askew on top of the Tacklebox lid, complete with tied nautical hemp rope knots, iron rivets, a cheeky Nightcrawler worm peeking over the top-left plank, and a classic red-and-white cork bobber + brass hook + feathered fly dangling off the bottom-right nail.
- **`FishDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted cluster of iconic Classic WoW fishing lures tied to a braided hemp rope bow hanging off the Tacklebox's top-right brass corner clasp: a red-and-brass clockwork Aquadynamic Fish Attractor with wind-up key, a faceted sapphire-and-emerald Bright Bauble crystal lure, a curled Nightcrawler worm on a brass hook, and a crimson-and-gold feathered fly.
- **`FishCoolerBg.tga` (`512x512`, 32-bit RGBA):** Hand-painted weathered oak & coastal driftwood angler's fishing cooler icebox matching `FishTackleBg.tga`'s timber, riveted burnished-brass corner clasps, and braided hemp rope inner trim, topped with a chilled pale-glacier frost rim, tiny icicle crystals, and two antique burnished-brass & braided-rope docking strap clasps along the top rail so it hangs physically strapped beneath the Tacklebox. Deep chilled glacier-slate header wash separated by a frosted oak/brass moulding divider above a darkened frosty-slate and deep-espresso vertical wood plank interior well; rendered as a 3-slice vertical frame in `FishingMode.lua` so straps, frost rim, and bottom clasps never distort across 0, 1, or 2+ catch rows.

## Trade Ledger Warcraft merchant art (`LedgerBg.tga`, `LedgerDrawerBg.tga`, `LedgerCrest.tga`, `LedgerTopSign.tga`, `LedgerDangle.tga`)

Five bespoke hand-painted Classic World of Warcraft UI textures for the Trade Ledger window and Live Trade Drawer (`TradeLedger.lua`, 19 Dec 2026), generated via Proofer's `gemini_plan_image` (Nano Banana on the Gemini plan; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA TGA (bottom-left origin, 8-bit alpha):

- **`LedgerBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted Classic Warcraft open leather-bound Merchant's Counting Ledger frame with dark chestnut-and-mahogany tooled leather cover, heavy cream-gold saddle-stitching, riveted antique burnished-brass corner brackets and center clasps, darkened burnished-bronze header band, riveted horizontal moulding divider, narrow vertical stitched-leather & riveted-brass book spine separating the left partner index and right detail folio, and deeply darkened warm espresso-sepia ruled interior wells for high WCAG text contrast.
- **`LedgerDrawerBg.tga` (`512x512`, 32-bit RGBA):** Matching hand-painted compact leather-bound pocket Trade Ledger frame for the Live Trade Drawer beside Blizzard's TradeFrame, with matching dark chestnut saddle-stitched leather rim, riveted antique-brass corner brackets, top antique-brass keyhole book clasp, darkened embossed crimson-mahogany header band, riveted divider bar, and deeply darkened warm espresso-sepia ruled interior well.
- **`LedgerCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular antique burnished-brass and deep ruby-crimson enamel Merchant's Guild medallion emblem featuring balanced brass merchant scales, gleaming stacked gold Azeroth coins, and an ivory-and-gold feathered quill inside a riveted bronze ring, cleanly radially alpha-feathered with premultiplied downscaling to sit proudly on the top-left corner of both the main Trade Ledger and Live Trade Drawer.
- **`LedgerTopSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted Classic Warcraft counting-house topper perched askew atop the Trade Ledger: a carved dark-oak & riveted antique-brass shelf with scrolled end brackets holding stacked gleaming gold coins, tiny brass balance scales, a rolled aged-parchment guild scroll cinched with a crimson silk ribbon and stamped crimson wax seal, a lush feathered ivory-and-gold merchant's quill, and a faceted brass-and-glass inkpot.
- **`LedgerDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted cluster of Classic WoW merchant trade tokens tied on a braided crimson-and-gold silk bow cord hanging off the Trade Ledger's top-right brass corner clasp: a stamped crimson wax guild seal medallion with raised gold scales-and-anvil emblem and frayed ribbon tails, a stitched chestnut-leather drawstring coin pouch overflowing with gleaming gold coins, and a tiny antique-brass ledger padlock with skeleton key.

## Field Medic's Satchel First Aid UI art (`AidBg.tga`, `AidSign.tga`, `AidCrest.tga`, `AidDangle.tga`)

Four bespoke hand-painted Classic World of Warcraft UI textures for the **Field Medic's Satchel** custom First Aid crafting window (`FirstAidUI.lua`, 19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan at $0; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA bottom-left origin TGAs (`imgType=2`, `bpp=32`, descriptor `0x08`) with clean zero-halo alpha cutouts:

- **`AidBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted Classic Warcraft weathered olive-tan canvas & dark saddle-leather field medic's satchel frame with stitched crimson leather trim, riveted antique-brass corner buckles, top center brass satchel clasp, deeply darkened crimson-mahogany header band, riveted horizontal divider strap, stitched vertical divider seam, and deeply darkened warm slate-walnut interior wells (`p90 RGB <= [29, 22, 17]`) for high WCAG text contrast.
- **`AidSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted jaunty arched dark saddle-leather & riveted antique-brass satchel topper with scrolled end brackets holding rolled twine-tied white linen bandages, a bold crimson-enamel apothecary cross badge, antique brass medical shears, and a corked glowing emerald-green glass anti-venom vial on cleanly extracted transparent alpha.
- **`AidCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted antique-brass & deep-crimson enamel Field Medic's Cross medallion wreathed in crisp folded white linen bandage ribbon, cleanly radially alpha-feathered with premultiplied Lanczos downscaling to sit proudly over the satchel's top-left corner buckle.
- **`AidDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging field medic charm cluster suspended from a braided crimson cord loop & bow holding a tiny corked wax-sealed amber balm vial, rolled white linen bandage spool bound with red thread, and a stamped antique-brass cross medical tag on cleanly extracted transparent alpha.

## Hearth & Kettle Cooking UI art (`CookBg.tga`, `CookSign.tga`, `CookSpoon.tga`, `CookFlame.tga`, `CookCrest.tga`, `CookDangle.tga`)

Six bespoke hand-painted Classic World of Warcraft UI textures for the Hearth & Kettle Cooking UI (`CookingUI.lua`, 19 Dec 2026), generated via Proofer's `gemini_plan_image` (Nano Banana on the Gemini plan, $0; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA TGA (bottom-left origin, `imgType=2`, `bpp=32`, descriptor `0x08`):

- **`CookBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted charred dark-oak & hammered cast-iron kitchen recipe board frame with riveted antique-copper corner plates and bronze studs, darkened warm copper-oak header band, riveted horizontal antique-copper divider bar, vertical carved-wood & riveted-iron spine splitting the left recipe-scroll well and right active-cauldron detail well, and deeply darkened warm espresso interior wells (`p90 RGB <= [20, 16, 13]`) for WCAG AAA text readability.
- **`CookSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted Classic Warcraft tavern topper perched on top of the Hearth & Kettle board: a carved dark-oak & scrolled-iron shelf with copper straps holding a bubbling black cast-iron stewpot over glowing orange hearth embers and a tied bundle of braided garlic & fresh rosemary herbs (edited from the original high-res source so the stewpot is cleanly spoonless for the separate animated stirring spoon), cleanly chroma-keyed and despilled onto transparent alpha.
- **`CookSpoon.tga` (`128x128`, 32-bit RGBA):** Hand-painted Classic Warcraft rustic carved warm-oak wooden tavern ladle/spoon with a hanging hole and softly broth-submerged bottom meniscus centered near the texture pivot `(64, 68)` so WoW's center-pivot `SetRotation` stirs naturally inside the bubbling stewpot mouth while cooking, cleanly chroma-keyed and despilled onto transparent alpha.
- **`CookFlame.tga` (`128x128`, 32-bit RGBA):** Hand-painted Classic Warcraft hearth campfire flame cluster (bright gold-white core erupting into molten orange and fiery amber-red curling flame tongues and tiny rising sparks) extracted from pure black with luminance-derived alpha and smooth outer border fade (`border alpha = 0`) for zero-seam `"ADD"` blending underneath the cast-iron kettle belly while cooking.
- **`CookCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted antique-copper & burnished-gold Chef's Guild medallion enclosing a deep hearth-burgundy enamel disc featuring a gleaming hammered cast-iron skillet crossed with a carved wooden ladle over warm glowing hearth flames, cleanly radially alpha-feathered with premultiplied downscaling to sit proudly on the top-left corner.
- **`CookDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging kitchen charm cluster tied on a rustic braided twine bow off the top-right corner clasp: a tiny copper-clasped glass saffron spice jar, crimson dried chili pepper sprig, and antique-brass hearth dinner bell, cleanly chroma-keyed and despilled onto transparent alpha.
- **`CookBell.ogg` (`44.1 kHz` stereo OGG Vorbis, `0.78 s`, peak `-14.0 dBFS`):** Original procedurally synthesized antique-brass hearth dinner bell chime (physically-inspired warm G5 fundamental `784 Hz` with hum undertone, minor-third bell tierce, nominal overtones, soft clapper tap, gentle stereo beating, and smooth exponential decay below `-80 dBFS`, encoded with `ffmpeg libvorbis -q:a 6`; original work, ours to ship; played softly when a dish finishes cooking in `CookingUI.lua`).

## Combat Juice VFX (`JuiceEmberBurst.tga`, `JuiceArcaneSigil.tga`, `JuiceConduitFrame.tga`, `JuicePlasmaFlow.tga`, `JuiceArcaneCrescent.tga`, `JuiceFireCrescent.tga`, `JuiceSpellWave.tga`, `JuiceEdgeArcaneFlip.tga`, `JuiceEdgeFireFlip.tga`)

Nine 32-bit uncompressed RGBA (`imgType=2`, `bpp=32`, bottom-left origin `0x08`) textures for the Arcane/Fire Mage Combat Juice v4 overlay (`CombatJuice.lua`), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan; original work, ours to ship):

- **`JuiceEmberBurst.tga`** (`256x256`): hand-painted fiery solar-amber radial flame burst & molten sparks on pure black, radial edge-faded with luminance-derived alpha for zero-seam `"ADD"` blending (Fast Pyroblast flame crown, Flamestrike pillar blooms, Fire Crits, Killing Blow flares).
- **`JuiceArcaneSigil.tga`** (`256x256`): hand-painted luminous violet-gold Warcraft arcane rune circle with an open center on pure black, radial edge-faded with luminance-derived alpha (translucent peripheral Clearcasting and Presence of Mind wisps).
- **`JuiceConduitFrame.tga`** (`512x128`): hand-painted dark antique-bronze and runic tapered Warcraft arcane energy conduit frame with faceted crystal spearhead endcaps, generated on flat chroma-green (`#00FF00`) and post-processed with clean zero-fringe alpha extraction and a transparent hollow interior trough (`X=[0.152..0.848]`, `Y=[0.297..0.695]`) so fluid conduits never read as flat boxes.
- **`JuicePlasmaFlow.tga`** (`256x64`): seamlessly tileable (`128x64` X&Y-seamless silky plasma tile repeated `2x` horizontally) luminous monochrome silver-white swirling liquid magic plasma filaments ready for live `SetVertexColor` tinting and smooth `SetTexCoord` UV scrolling across royal-violet (Arcane), magenta-crimson (Overdrive), molten amber-gold (Fire/Pyro/Flamestrike), and lush jade-emerald (Rapid Regeneration).
- **`JuiceArcaneCrescent.tga`** (`256x512`): hand-painted organic left-curving Arcane spellcraft crescent (`(` silhouette) of flowing luminous violet-indigo runic calligraphy, ethereal energy tendrils, and 4 crystalline rune focal sockets on pure black, converted with clean black-to-alpha luminance extraction and feathered margins for zero-seam additive glow in the default Organic Arts HUD.
- **`JuiceFireCrescent.tga`** (`256x512`): hand-painted organic right-curving Fire spellcraft crescent (`)` silhouette) of licking solar-amber/molten flame wisps, incandescent cinder filigree, and 3 rising ember focal sockets curving up into a solar-flame crown on pure black, converted with clean black-to-alpha luminance extraction and feathered margins.
- **`JuiceSpellWave.tga`** (`256x256`): hand-painted monochrome silver-white & pale ice-blue swirling calligraphic shockwave & kinetic energy-tendril burst with an open dark center on pure black, circular radial-faded with black-to-alpha extraction for live color-tinted button-press bursts (Arcane Blast surge, Fire Blast whip, PoM reality-snap, Arcane Wrath detonation, Arcane Explosion ripple, Flamestrike plume).
- **`JuiceEdgeArcaneFlip.tga`** (`512x512`): 4x1 animated seamless flipbook (four `512x128` horizontal bands, each a `256x128` seamlessly X-tileable band repeated `2x` horizontally with smooth cosine inward transparency fade to `alpha=0` on the inner 6 px) of hand-painted swirling violet-magenta Dalaran arcane tendrils, drifting glowing runes, crackling astral wisps & stardust for animated dual-layer outer screen framing (live-tinted violet, cyan, sapphire, or emerald).
- **`JuiceEdgeFireFlip.tga`** (`512x512`): 4x1 animated seamless flipbook (four `512x128` horizontal bands, each a `256x128` seamlessly X-tileable band repeated `2x` horizontally with smooth cosine inward transparency fade to `alpha=0` on the inner 6 px) of hand-painted licking golden-amber, molten orange & crimson solar flames, curling fire tendrils, and rising embers for animated dual-layer outer screen framing.

(Vignettes, pips, timing notches, shockwave rings, and leading-edge sparks reuse the existing `FavorGlow.tga`, `FavorRing.tga`, `FavorTwinkle.tga`, `FavorDisc.tga`, and `FavorGlint.tga`.)

## Combat Juice Audio (`Juice*.ogg`)

Thirteen true-stereo 44.1 kHz OGG Vorbis cues (`-q:a 6`, 394.9 KB total, mastered to -16.2 to -17.4 LUFS integrated with crisp true peaks -1.9 to -3.5 dBTP, strong 0.00–0.08 s upfront reaction beats, mono-centered sub-bass below 110 Hz with 100–350 Hz speaker harmonics, wide stereo imaging `S/M` -2.3 to -7.2 dB, and clean tails decaying below -83 dBFS) built offline by `tools/make-combat-juice-audio.py` using `E:\SoundLibrary` (Sonniss #GameAudioGDC studio recordings layered with Native Instruments studio library recordings, processed through a two-bus `pedalboard` + `scipy` mastering chain). Zero celesta, toy bells, windchimes, harps, or Kenney UI clicks are used. Raw source recordings stay out of git (their licences forbid passing the raw files on):

- `JuiceClearcast.ogg` (`01-Clearcasting-Proc.ogg`, 1.38 s): strong upfront arcane-drum & crystalline reality-snap beat blossoming into twisting astral energy, warped harmonic shimmer, and dark cathedral air.
- `JuiceMissileBarrage.ogg` (`02-Missile-Barrage-Proc.ogg`, 1.20 s): sharp electrifying upfront arcane-kinetic slap-beat launching into a surging organic arcane doppler swirl and crackling violet magic vortex.
- `JuiceFastPyro.ogg` (`03-Fast-Pyroblast-Proc.ogg`, 1.28 s): explosive upfront molten-ignition punch-beat erupting into a roaring pressurized furnace fire-flare and sizzling solar ember vortex.
- `JuicePom.ogg` (`04-Presence-of-Mind-Ready.ogg`, 1.08 s): commanding upfront reality-snap / temporal freeze-crack with a taut, weighty warped arcane resonance tail.
- `JuiceArcanePower.ogg` (`05-Arcane-Power-Burst.ogg`, 1.52 s): colossal gravity-warping arcane shock-drop tearing open into a cathedral-wide roaring vortex of crackling eldritch discharge and dark arcane overtones.
- `JuiceCrit1.ogg`, `JuiceCrit2.ogg` (`06/07-Fire-Crit-Take1/2.ogg`, 0.88 s / 0.90 s): two distinct visceral solar-fire impact detonations with tight low-end chest thump, explosive flame crack, and sizzling molten ember tails.
- `JuiceFireRelease1.ogg`, `JuiceFireRelease2.ogg` (`08/09-Fire-Cast-Release-Take1/2.ogg`, 0.78 s / 0.80 s): two distinct pressurized fireball/pyroblast launch whoosh-ignitions with muscular rushing fire-jet thrust and hot crackle snap.
- `JuiceKill1.ogg`, `JuiceKill2.ogg` (`10/11-Killing-Blow-Take1/2.ogg`, 1.14 s / 1.16 s): two distinct authoritative archmage execution blows combining deep sub-gravity trailer booms, thunderous arcane-fire collapse, and lingering void-ember tails.
- `JuiceInterrupt.ogg` (`12-Cast-Interrupt-Shatter.ogg`, 0.82 s): violent arcane spell-barrier crystalline/glass fracture layered over a collapsing sub pitch-drop snap.
- `JuiceLowMana.ogg` (`13-Low-Mana-Warning.ogg`, 1.15 s): deep ominous hollow arcane power-drain pulse with descending dark crystalline resonance and sub-bass throb.

Source recordings layered inside these designed sounds:

- **Sonniss #GameAudioGDC bundles** (royalty-free, no attribution required; raw files not redistributed):
  - **Magic, Arcane & Electric Energy:** "Arcane_Spell_Doppler_Shift_03", "Dark_Spell_Life_Tap_03", "Fire_Spell_Dragon_Trap_03", and "Ice_Spell_Ice_Spell_Buff_Positive_02" (Sound Spark LLC - Magic Spells, Buffs and Attacks, GDC 2019); "MAGEvil_Dark Spell Dark Energy Attack_RogueWaves_DruidMagic" (Rogue Waves - Druid Magic, GDC 2023); "MagicPack2_ElectricitySpells_Spell2-002" (David Dumais Audio - Magic Sound FX Pack 2, GDC 2023); "Magic_Spells_CastShort_Electricity_General08" (David Dumais Audio - Electricity Magic 1, GDC 2020); "Magic_Explosion_Short19" and "Magic_Transformation03" (David Dumais Audio - Magic Sound FX Pack 1, GDC 2020); "Heavy Magical Explosion_SI 03" (Mechanical Wave - Sci-Fi-Invaders, GDC 2015); "W_a_P_Spell_Whoosh_19" and "W_a_P_Sci_Fi_Hit_3" (CB Sound Design - Whoosh And Push, GDC 2023); "electric_surge_blast_04" (Gamemaster Audio - Magic and Spell Sounds, GDC 2018); "ELECMisc_Impact Electric Tonal Deep Movement Motion Hiss Glitch 01_ESM_EMWI" (Epic Stock Media - Elemental Mutation Whooshes and Impacts, GDC 2026); "ELECArc_ArcDesign15_InMotionAudio_Arc" (InMotionAudio - Arc, GDC 2026); "SCIWeap_Shot Pulse YR 05_RSCPC_SFEW" (Rescopic Sound - Sci-Fi Energy Weapons, GDC 2024); "Weapon Bomb Explosion Sci-Fi Plasma-04" (MatiasMacSD - The Weapons: Sci-Fi Weapons, GDC 2017); "GLASTonl_Dark Tone Thrill_07_MWSFX_GL" and "GLASMisc_Reverse Glass Effect_04_MWSFX_GL" (Mechanical Wave - Glass, GDC 2024).
  - **Fire, Solar Ignition & Detonations:** "FIREWhsh_Whoosh Fire Deep Growl Monster Saturated Crisp 03_ESM_EMWI" (Epic Stock Media - Elemental Mutation Whooshes and Impacts, GDC 2026); "Bluezone_BC0261_mountain_dweller_texture_fire_whoosh_003" (Bluezone - Mountain Dweller, GDC 2020); "Steampunk Weapons - Firestorm Flamer - set_1" (SoundMorph - Steampunk Weapons, GDC 2018); "torch_whoosh_20" (Soundrangers - Whooshes And Transitions, GDC 2018); "WHOOSH Ball Crackle Small 02" (SmartSoundFX - Medieval, GDC 2020); "explosion_large_no_tail_03" (Gamemaster Audio - Explosion Sound Pack, GDC 2017); "EXPLReal_Medium Realistic Explosion 15_DDUMAIS_NONE" (David Dumais - Explosion SFX Pack, GDC 2024); "Bluezone_BC0271_explosion_outdoors_large_005" (Bluezone - Tank Explosion SFX, GDC 2020); "Bluezone_BC0277_explosion_urban_004_02" (BluezoneCorp - Detonation, GDC 2023); "CHEMICAL ACID Sizzle, Burn, Short 02" (Articulated Sounds - Magic Elements vol. 2, GDC 2020); "Ilmarinen,blacksmith,forge,hotiron,water,squelch,sizzle,rough,popping.M" (Eiravaein Works - Ilmarinen, GDC 2015).
  - **Cinematic Impacts, Sub Drops & Shatter:** "CINEMATIC - IMPACT - Hit - Upfront - 30 Warped Ripping Thundering Long Warbling tail" (Pole Position Production - Cinematic Transformation Library, GDC 2023); "Transition Frantic Shaker Snap" (Cinematic Sound Design - Colossal Impacts, GDC 2026); "IMPACT DARK Epic Punch_01" (SmartSoundFX - Impacts, Hits & Whooshes, GDC 2020); "Bluezone_BC0294_modern_cinematic_impact_boom_003" and "Bluezone_BC0294_modern_cinematic_impact_percussion_009" (BluezoneCorp - Modern Cinematic Impact, GDC 2024); "Bluezone_BC0267_cinematic_impact_011" and "Bluezone_BC0262_black_project_cinematic_impact_013" (Bluezone, GDC 2020); "Boom 040" and "Boom 091" (Federico Soler Fernández - Effective Trailer Booms, GDC 2019); "Low Boom 3" (344 Audio - Conspiracy Theory, GDC 2020); "DSGNBass_Bass Drop & Downer Fast 16", "DSGNBass_Bass Drop & Downer Medium 15", and "DSGNBass_Tone Downer (Reverb)" (344 Audio - Bass Drops & Downers Vol. 1–3, GDC 2026); "ICEBrk_Skill Freeze Whoosh Break Impact Layered Movement Shatter 03_ESM_TDG" (Epic Stock Media - Tower Defense Game, GDC 2026); "Bluezone_BC0274_glass_impact_break_002" (BluezoneCorp - Broken Glass, GDC 2023); "Glass_Break_Pane_702T_Fienup_005" (Soundopolis - Glass Smash Full, GDC 2015); "WEAPWhip_WHIP Snap Crack 05_DDUMAIS_MWP2" (David Dumais Audio - Melee Weapons SFX Pack 2, GDC 2026).
- **Native Instruments** (strictly layered inside our designed composite sounds, never shipped raw or standalone, per EULA 3.7):
  - Maschine 2 Factory Library: "Taiko Solidified", "Tom Warrior 2", "Kick Tempered 2", "Kick HitDown", "Strike Springed", "Impact BombAnalog", "Zap TestGround", "Drone Darko 7";
  - Battery 4 Factory Library: "Timpani Neuron", "Impact Sintheti 7", "Choir Exile 1", "Choir Exile 4", "Kick OpaSid 2";
  - Expansions: "Atmos C Pleiades PRSM 1" (Prismatic Bliss), "Synth Abm Knight" (Elastic Thump), "Stab Copper 2" & "Stab Weft" (Cavern Floor), "Explosion Blossom" (Opaline Drift), "Sub Artcore" (Halcyon Sky), "Ambience Julissa 1" & "Bass D Marisa" (Deep Matter).

## Shared UI Drop-Shadow Backdrop (`PanelShadow.tga`)

- **`PanelShadow.tga` (`128x128`, uncompressed 32-bit RGBA TGA, bottom-left origin, descriptor `0x08`):** Deterministically generated procedural 9-slice Gaussian drop-shadow texture (UV splits at `36/128` and `92/128`, pure deep warm shadow black `RGB=(8,6,4)` across every pixel for zero fringe, constant solid `alpha=255` center core `[36..92, 36..92]` with `4px` rounded-corner radius into the `36px` slice margin, smooth C1 Gaussian × quartic Hermite falloff to exact `alpha=0` across the outer `2px` border). Rendered behind all custom FantasyForce menus and popovers via `ui.addDropShadow(frame, opts)` so custom panels lift cleanly off bright/busy world backgrounds (19 Dec 2026; original procedural art, ours to ship).

### RP Talk custom icons (`RpBreak.tga`)

- **`RpBreak.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp break` (`rest`) Talk situation (19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan; original work, ours to ship): a single oversized chunky 3/4-view warm oak Warcraft tavern tankard bound in hammered burnished-gold iron bands with a bold right-side handle and a bright overflowing ivory foam crown, bathed in soft golden-amber glow against an uncluttered deep midnight-teal/indigo vignette backdrop, circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`) so it sits cleanly inside `RpRing.tga` with zero corner bleed.

## Primary Profession Studio UI art — Batch 1: Alchemy, Enchanting, Engineering, Blacksmithing (`Alch*.tga`, `Ench*.tga`, `Eng*.tga`, `Smith*.tga`)

Sixteen bespoke hand-painted Classic World of Warcraft UI textures for FantasyForce's Primary Profession Studio (`ProfStudio`, 19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan at `$0`; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA bottom-left origin TGAs (`imgType=2`, `bpp=32`, descriptor `0x08`) with clean zero-halo alpha cutouts and deeply darkened interior wells (`p90 RGB <= [28, 22, 18]`) and header strips (`p90 RGB <= [48, 36, 26]`) for WCAG AAA recipe-text contrast:

### Alchemy — *Alchemist's Apothecary* (`AlchBg.tga`, `AlchSign.tga`, `AlchCrest.tga`, `AlchDangle.tga`)

- **`AlchBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted weathered apothecary dark-walnut & tarnished antique-brass herbarium cabinet frame with faceted emerald-green glass corner rivets, compact top-center brass latch, deeply darkened bottle-green walnut header strip (`p90 RGB [25, 29, 21]`), riveted brass horizontal divider bar & vertical center spine, and deeply darkened espresso-slate interior wells (`p90 RGB [20, 17, 14]`).
- **`AlchSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted carved dark-oak & riveted tarnished-brass apothecary shelf topper with scrolled end brackets holding a bubbling emerald-and-violet glass alembic retort flask over a lit brass spirit burner, flanked by a stone mortar & pestle with glowing green herbs on the left and golden sungrass & corked herb jars on the right.
- **`AlchCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted antique-brass & dark-emerald enamel Alchemist's Guild medallion featuring a gleaming glowing emerald glass potion vial with cork stopper over a golden herbal leaf (`r=60.5..62.2px` circular alpha feather).
- **`AlchDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging charm cluster suspended from a braided emerald-and-gold cord loop & bow holding three glowing faceted corked elixir vials (crimson, cobalt, emerald) alongside a tied golden herb sprig.

### Enchanting — *Enchanter's Sanctum* (`EnchBg.tga`, `EnchSign.tga`, `EnchCrest.tga`, `EnchDangle.tga`)

- **`EnchBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted dark rune-carved obsidian & gilded-arcane-brass lectern frame with faceted amethyst corner gems, gilded arcane top clasp, deeply darkened midnight-indigo obsidian header strip (`p90 RGB [23, 19, 24]`), riveted gilded-brass horizontal divider & vertical center spine, and deeply darkened midnight-indigo velvet interior wells (`p90 RGB [14, 13, 16]` / `[14, 13, 17]`).
- **`EnchSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted ornate dark-iron & gold-filigree arcane pedestal arch supporting a levitating glowing violet-gold runic crystal orb framed by crossed runed enchanting rods and curving golden-violet rune arcs.
- **`EnchCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted gilded-brass & amethyst-inlaid Enchanter's Guild medallion featuring a glowing arcane eye/star sigil crossed by a runed golden enchanting wand (`r=60.5..62.2px` circular alpha feather).
- **`EnchDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging charm cluster suspended from a braided violet-and-gold silk cord loop, bow & tassels holding a gold-wrapped glowing faceted arcane shard crystal, carved brass talisman ring, and rolled parchment scroll tied with purple ribbon.

### Engineering — *Tinker's Workbench* (`EngBg.tga`, `EngSign.tga`, `EngCrest.tga`, `EngDangle.tga`)

- **`EngBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted bolted dark-gunmetal & riveted antique-copper drafting workbench frame with brass corner gears and hex bolts, compact riveted copper-and-brass top latch, deeply darkened oiled-gunmetal header strip (`p90 RGB [27, 25, 22]`), riveted copper horizontal divider & vertical center spine, and deeply darkened oiled-charcoal slate interior wells (`p90 RGB [18, 17, 15]`).
- **`EngSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted riveted antique-copper & burnished-brass tinker's arch housing interlocking brass clockwork gears, a central crackling cyan-blue glass tesla coil bulb, circular brass pressure gauge, and bolted steel spanner wrench.
- **`EngCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted antique-copper & burnished-brass Engineer's Guild cogwheel medallion featuring a crackling electric-cyan spark core crossed by chunky brass wrenches (`r=60.5..62.2px` circular alpha feather).
- **`EngDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging charm cluster suspended from an antique-copper chain loop & stitched dark-leather bow holding miniature brass goggles with cyan lenses, a ticking brass pocket-cogwheel, and a red-striped copper fuse bomb charm.

### Blacksmithing — *Master's Forge* (`SmithBg.tga`, `SmithSign.tga`, `SmithCrest.tga`, `SmithDangle.tga`)

- **`SmithBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted hammered dark-forged iron & riveted antique-bronze armorers' board frame with heavy iron corner straps and studs, hammered iron-and-bronze top clasp, deeply darkened soot-iron header strip (`p90 RGB [29, 22, 18]`), riveted bronze horizontal divider & vertical center spine, and deeply darkened soot-charcoal interior wells (`p90 RGB [19, 16, 14]` / `[20, 17, 14]`).
- **`SmithSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted heavy wrought-iron, riveted bronze & carved stone forge shelf arch holding a classic Warcraft horned iron anvil over glowing orange forge coals, a master smithing hammer resting across the face, and glowing hot-tipped iron tongs.
- **`SmithCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted forged-iron & molten-gold Smith's Guild medallion featuring an iron anvil and crossed golden/iron hammers over glowing ember-cracked charcoal (`r=60.5..62.2px` circular alpha feather).
- **`SmithDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging charm cluster suspended from a heavy dark-forged iron ring & braided dark-leather lanyard knot holding a miniature brass horseshoe, hammered iron smithing tongs, and a glowing ember-cracked stone whetstone charm.

## Primary Profession UI art — Batch 2: Tailoring, Leatherworking & Smelting (`Tailor*.tga`, `Leather*.tga`, `Smelt*.tga`)

Twelve bespoke hand-painted Classic World of Warcraft UI textures for the **Weaver's Loom** (Tailoring), **Tanner's Saddlebench** (Leatherworking), and **Smelter's Crucible** (Smelting / Mining) custom profession crafting windows (`ProfStudio`, 19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan at `$0`; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA bottom-left origin TGAs (`imgType=2`, `bpp=32`, descriptor `0x08`) with zero-halo alpha cutouts and high-contrast darkened interior wells:

### Tailoring — *Weaver's Loom* (`TailorBg.tga`, `TailorSign.tga`, `TailorCrest.tga`, `TailorDangle.tga`)

- **`TailorBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted Classic Warcraft polished mahogany & gilded-brass tailor's pattern board frame trimmed with crimson-and-gold embroidered brocade corner accents, riveted gilded-brass corner brackets, top center tailor's clasp, deeply darkened crimson-plum velvet header band (`p90 RGB = [36, 15, 19]`), riveted horizontal divider bar, vertical mahogany-and-brass spine (~42% from left), and deeply darkened plum-espresso velvet interior wells (`left p90 = [21, 14, 15]`, `right p90 = [22, 15, 16]`) for WCAG AAA (`>= 6:1`) UI text contrast.
- **`TailorSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted carved walnut & riveted gilded-brass arched weaver's rack with scrolled brackets draped with folded bolts of royal-crimson brocade and luminous pale-blue mooncloth silk, gilded tailor's shears, carved wooden gold-thread spool, and glowing golden sewing needle on cleanly extracted zero-halo transparent alpha.
- **`TailorCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted gilded-brass & deep crimson-enamel Tailor's Guild medallion featuring a crossed golden sewing needle and gilded shears over a chunky golden thread spool wreathed in gold brocade trim, radially anti-aliased (`r = 60..62px`) with premultiplied Lanczos downscaling.
- **`TailorDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging tailoring charm cluster suspended from a braided crimson-and-gold silk cord loop & bow tassel holding a miniature carved wooden thread bobbin, dimpled antique gilded-brass thimble, and quilted crimson velvet pincushion with gold-headed pins on cleanly extracted zero-halo transparent alpha.

### Leatherworking — *Tanner's Saddlebench* (`LeatherBg.tga`, `LeatherSign.tga`, `LeatherCrest.tga`, `LeatherDangle.tga`)

- **`LeatherBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted Classic Warcraft heavy saddle-stitched dark chestnut leather & riveted antique-brass harness frame with embossed corner straps, top antique-brass saddle buckle clasp, deeply darkened burnt-umber tooled leather header band (`p90 RGB = [36, 23, 15]`), riveted horizontal harness divider bar, vertical stitched-leather spine (~42% from left), and deeply darkened rawhide-espresso interior wells (`left p90 = [21, 15, 11]`, `right p90 = [22, 15, 12]`) for WCAG AAA (`>= 6:1`) UI text contrast.
- **`LeatherSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted sturdy weathered-oak & stitched-leather saddlebench arch with riveted antique-brass brackets displaying a rolled bundle of cured thick hide tied with rawhide cord, riveted brass-studded chestnut leather bracer centerpiece, curved steel skinning/trimming knife, and carved ivory bone-handled leatherworking awl on cleanly extracted zero-halo transparent alpha.
- **`LeatherCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted antique-brass & stitched-leather Tanner's Guild medallion featuring a bold embossed warm-tan and burnished-gold wolf-pelt emblem over a crossed curved skinning knife and bone-handled awl, radially anti-aliased (`r = 60..62px`) with premultiplied Lanczos downscaling.
- **`LeatherDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging leatherworking charm cluster suspended from a braided rawhide lace knot holding a miniature saddle-stitched chestnut leather drawstring pouch, carved bone lacing needle, and stamped antique-brass belt-buckle charm on cleanly extracted zero-halo transparent alpha.

### Smelting (Mining) — *Smelter's Crucible* (`SmeltBg.tga`, `SmeltSign.tga`, `SmeltCrest.tga`, `SmeltDangle.tga`)

- **`SmeltBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted Classic Warcraft heavy riveted cast-iron & dark-basalt foundry frame with subtle glowing ember-bronze corner grates, top heavy forge-iron furnace clasp, deeply darkened dark-soot basalt header band (`p90 RGB = [28, 25, 20]`), riveted horizontal iron-and-bronze foundry divider bar, vertical riveted iron spine (~40% from left), and deeply darkened charcoal-iron interior wells (`left p90 = [18, 17, 14]`, `right p90 = [22, 19, 16]`) for WCAG AAA (`>= 6:1`) UI text contrast.
- **`SmeltSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted carved dark-basalt stone & riveted cast-iron foundry hearth shelf with scrolled iron-and-bronze brackets holding a black cast-iron smelting crucible overflowing with bright molten-gold liquid ore over hot glowing coals, flanked by jagged dark iron/copper raw ore chunks and stacked gleaming dark-iron & gold ingots on cleanly extracted zero-halo transparent alpha.
- **`SmeltCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular riveted cast-iron & burnished-bronze Miner's Guild medallion enclosing charcoal basalt stone with two crossed forged-steel mining pickaxes framing a chunky glowing molten-gold ore bar, radially anti-aliased (`r = 60..62px`) with premultiplied Lanczos downscaling.
- **`SmeltDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted hanging mining charm cluster suspended from a riveted dark leather strap loop & forged iron chain holding a miniature antique-brass miner's lantern glowing warm amber, tiny stacked gleaming gold ingot charm, and rough basalt ore chunk veined with sparkling silver-white and pale-gold quartz crystals on cleanly extracted zero-halo transparent alpha.

## Shared Classic Warcraft Beveled & Riveted 9-Slice Button Kit (`Btn*.tga`)

Five bespoke hand-painted Classic World of Warcraft UI button textures shared across all 10 bespoke hand-painted panels via `BtnSkin.lua` (19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan at `$0`; original generated work, ours to ship) and post-processed to exact uncompressed 32-bit RGBA bottom-left origin TGAs (`imgType=2`, `bpp=32`, descriptor `0x08`) with zero-halo alpha cutouts and horizontal symmetry:

- **`BtnBevelFrame.tga` (`128x64`, 32-bit RGBA):** Refined slimmed Classic Warcraft forged metallic rectangular button frame (updated 19 Dec 2026 for Live Review Note 2: ~7px texel beveled rim -> ~3.0–3.5px crisp rendered edge, `16x16` corner slices `u=16/128, v=16/64`, pure transparent center `center_max_a=0`) with delicate antique-bronze corner rivets, dark forged outer hairline, brushed warm champagne-silver metalwork, and crisp inner bevel groove so `SetVertexColor` tints cleanly to muted antique gold, copper, emerald-bronze, arcane violet, ice blue, and disabled pewter.
- **`BtnFill.tga` (`128x64`, 32-bit RGBA):** Hand-painted Classic Warcraft glossy beveled lacquer/enamel interior fill featuring a bright top-crown specular highlight, delicate painterly brushwork, soft lower shade, and subtle side vignette in neutral high-value warm ivory-grayscale so `SetVertexColor` produces lush jewel-toned fills with high text contrast.
- **`BtnPillFrame.tga` (`128x48`, 32-bit RGBA):** Refined slimmed chamfered & beveled Warcraft metallic 9-slice trim (updated 19 Dec 2026 for Live Review Note 2: ~5.2px texel rim -> ~2.2px crisp rendered edge, `12x12` corner slices `u=12/128, v=12/48`, pure transparent center `center_max_a=0`) with tiny corner studs for compact filter pills, live Mats/Cloth chips, and footer plaques.
- **`BtnClose.tga` (`64x64`, 32-bit RGBA):** Sculpted round forged antique-gold medallion with four cardinal studs, recessed glossy deep-crimson enamel center, and bold raised metallic golden `X` emblem, circularly anti-aliased (`r=29.2..30.6px`, `border_max_alpha=0`) for crisp legibility at `20px`, `22px`, and `64px`.
- **`BtnHoverGlow.tga` (`128x64`, 32-bit RGBA):** Symmetrical soft warm-gold inner-rim hover gleam with pure zero-alpha outer border (`border_max_alpha=0`) for seamless `"ADD"` blend hover illumination.

## Shared Classic Warcraft Riveted Progress Bar Kit (`BarFrame.tga`, `BarFill.tga`)

Two bespoke hand-painted Classic World of Warcraft UI progress bar textures shared across all 10 bespoke hand-painted panels via `BtnSkin.lua` (`BS.skinBar`, 19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan at `$0`; original generated work, ours to ship) and post-processed to exact uncompressed 32-bit RGBA bottom-left origin TGAs (`imgType=2`, `bpp=32`, descriptor `0x08`) with zero-halo chroma extraction and horizontal symmetry:

- **`BarFrame.tga` (`256x32`, 32-bit RGBA):** Refined slimmed Classic Warcraft beveled antique-metal horizontal progress bar frame (updated 19 Dec 2026 for Live Review Note 2: sleek ~3.6px texel rails -> ~2.4px rendered rails, ~5.8px riveted end-caps `14x6` corner slices `u=14/256, v=6/32`, pure transparent center `center_max_a=0`) in brushed warm champagne-silver so `SetVertexColor` tints cleanly across all 10 profession panels without overpowering the bar fill or label.
- **`BarFill.tga` (`128x32`, 32-bit RGBA):** Hand-painted Classic Warcraft glossy cylindrical horizontal bar fill featuring a bright upper specular highlight crown, organic horizontal brushed/liquid brushstroke variation across the body, and a softly darkened lower bevel in neutral warm ivory-silver grayscale (`RGB mean [188, 186, 182]`, matching `BtnFill.tga`) so `SetVertexColor` produces jewel-rich molten copper, arcane purple, emerald, and crimson fills while maintaining `>= 6.5:1` bright-ivory label contrast.

## RP Talk Icons (`RpOnward.tga`)

- **`RpOnward.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp onward` (`/rp go`, `/rp letsgo`) Talk situation (19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, `$0`; original work, ours to ship): a chunky curved riveted burnished-gold and brass Warcraft warhorn angled dynamically forward-right with a bold crimson-and-gold rally pennant streaming cleanly behind it and warm golden-amber acoustic rally arcs bursting from the bell against an uncluttered deep dark-indigo slate vignette backdrop, circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`, `752` partial-alpha pixels, `65,554` bytes) so it sits cleanly inside `RpRing.tga` with crisp 36px readability and zero corner bleed.
- **`RpComfort.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp comfort` Talk situation (19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, `$0`; original work, ours to ship): a chunky 3/4-view riveted antique-brass hearth lantern with a curved carry ring and wide arched glass panes radiating warm golden-amber candlelight and tiny warmth motes against an uncluttered deep calm midnight-blue/plum vignette backdrop, circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`, `752` partial-alpha pixels, `65,554` bytes) so it sits cleanly inside `RpRing.tga` with crisp 36px readability and zero corner bleed.
- **`RpJoke.tga` (`128x128`, 32-bit uncompressed RGBA, bottom-left origin):** Hand-painted Classic World of Warcraft ability icon for the `/rp joke` Talk situation (19 Dec 2026), generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, `$0`; original work, ours to ship): a bold chunky 3/4-view Classic Warcraft riveted jester's cap with three curling stitched crimson-and-emerald horns, a hammered warm ivory-gold studded brow crown, and gleaming golden jingle bells against an uncluttered deep dark-indigo vignette backdrop (distinct at 36px from `RpLaugh.tga`'s burnished-gold comedy mask), circular-cropped with clean anti-aliased exterior alpha (`r=61..63px`, `752` partial-alpha pixels, `65,554` bytes) so it sits cleanly inside `RpRing.tga` with crisp 36px readability and zero corner bleed.

## Deathroll Tavern Audio (`RpDr*.ogg`)

19 true-stereo 44.1 kHz OGG Vorbis (`-q:a 6`) SFX cues across 12 cue families for the FantasyForce tavern deathroll game (`RpDeathrollAudio.lua`, `tools/make-deathroll-sound.mjs`, 20 Dec 2026). All real studio recordings only (zero synthesized tones), designed in the Key of G (matching `RpWiz*.ogg`) using Warcraft tavern instruments (timpani, orchestral bass drum, djembe, low cello/double-bass strings, trombones, trumpets, muted trumpet, low horns, subtle low male choir) layered with authentic dice, leather cup, oak box/table, gold coin, and mug foley inside a warm wooden tavern room (`reverb2`), mono-centered sub-bass (`< 120 Hz`), balanced stereo width (`sideOverMid <= -4.0 dB`), and clean soft limiting (`limit2`). Raw source recordings remain outside git.

### Measured Loudness (K-weighted loudest 200 ms) & True Peaks

| File | Cue | Size | LUFS (200 ms) | True Peak | Length |
| --- | --- | ---: | ---: | ---: | ---: |
| `RpDrOpen.ogg` | `open` | 20,007 B | -26.5 LUFS | -9.5 dBTP | 0.73 s |
| `RpDrClose.ogg` | `close` | 9,887 B | -32.0 LUFS | -13.1 dBTP | 0.34 s |
| `RpDrOffer.ogg` | `offer` | 21,005 B | -26.0 LUFS | -9.4 dBTP | 0.91 s |
| `RpDrAccept.ogg` | `accept` | 18,836 B | -26.2 LUFS | -10.1 dBTP | 0.75 s |
| `RpDrShake1.ogg` | `shake` (1/3) | 20,085 B | -26.9 LUFS | -8.2 dBTP | 0.59 s |
| `RpDrShake2.ogg` | `shake` (2/3) | 20,396 B | -26.7 LUFS | -8.3 dBTP | 0.59 s |
| `RpDrShake3.ogg` | `shake` (3/3) | 17,814 B | -26.7 LUFS | -8.0 dBTP | 0.60 s |
| `RpDrTick1.ogg` | `tick` (1/3) | 6,947 B | -32.1 LUFS | -12.6 dBTP | 0.14 s |
| `RpDrTick2.ogg` | `tick` (2/3) | 6,640 B | -31.9 LUFS | -15.6 dBTP | 0.14 s |
| `RpDrTick3.ogg` | `tick` (3/3) | 7,013 B | -32.0 LUFS | -14.8 dBTP | 0.14 s |
| `RpDrLandSafe1.ogg` | `land_safe` (1/3) | 17,631 B | -26.1 LUFS | -7.0 dBTP | 0.61 s |
| `RpDrLandSafe2.ogg` | `land_safe` (2/3) | 15,384 B | -26.0 LUFS | -7.2 dBTP | 0.64 s |
| `RpDrLandSafe3.ogg` | `land_safe` (3/3) | 16,475 B | -26.0 LUFS | -8.5 dBTP | 0.62 s |
| `RpDrLandTense1.ogg` | `land_tense` (1/2) | 24,080 B | -23.0 LUFS | -4.9 dBTP | 1.06 s |
| `RpDrLandTense2.ogg` | `land_tense` (2/2) | 23,407 B | -23.0 LUFS | -3.4 dBTP | 1.05 s |
| `RpDrCoinflip.ogg` | `land_coinflip` | 29,565 B | -22.4 LUFS | -5.3 dBTP | 1.31 s |
| `RpDrNudge.ogg` | `nudge` | 12,768 B | -26.5 LUFS | -10.0 dBTP | 0.52 s |
| `RpDrWin.ogg` | `win` | 44,160 B | -20.5 LUFS | -7.3 dBTP | 2.00 s |
| `RpDrLose.ogg` | `lose` | 38,136 B | -20.6 LUFS | -3.0 dBTP | 1.84 s |

### Source Bundles & Licence Compliance

- **Sonniss #GameAudioGDC bundles** (royalty-free, no attribution required; raw files never committed or redistributed):
  - Articulated Sounds, *Dice* (GDC 2017): "DICE on Hard Wood, Throw and Roll, Standard, 2 Two Dice, v1", "DICE on Felt, Throw and Roll, Standard, 5 Five Dice, v2";
  - George Karagioules, *SFX for Board Games* (GDC 2016): "Dice 9", "Domino Box 15", "Backgammon Piece 21", "Placing Pieces on the Board 2";
  - UberDuo, *Game Night Audio Props* (GDC 2024): "GAMEBoard_Dice, Contact, Die, Roll, On Table", "GAMEBoard_Scrabble, Shotgun, Tiles, Drop";
  - Epic Stock Media, *Board Game* (GDC 2026): "GAMEBoard_Game Play Piece Action Organic Connect Dots Fall Bounce 04";
  - 344 Audio, *Ultimate Chess SFX* (GDC 2023): "Closing Latches 4"; *Practical Doors* (GDC 2020): "Knocking On Heavy Door 1";
  - SoundFxwizard, *Closets Small Doors* (GDC 2020): "CST_Chest_Ancient_Close2_SFXWiz";
  - Sonic Bat, *Videogame Foley Essentials Vol. II* (GDC 2024): "SBvfe2_Shaking Small Wooden Box 030";
  - Griffin Sound Design, *Mugs* (GDC 2017): "MUG_Dull_Wood_Surface_Drop_Series";
  - Double Trouble Audio, *Medieval Armor and Impacts* (GDC 2017): "LeatherArmor_Rustle_03";
  - Effectsworks, *COINAGE* (GDC 2018): "Coin_Wood_Table_Singles_Drop_Spin_Takes_5", "Coins_Wood_Slide_Gather_Takes_10", "Coins_Hand_Jingle_Movement_Takes_6";
  - Shapeforms, *The Mint - Coins and Money* (GDC 2019): "Coins_In_Sack_Held_By_Drawstring_06";
  - 3maze, *Kitchenware* (GDC 2019): "drinks_glasses_touching_003";
  - Soundrangers, *Audience Reactions* (GDC 2018): "audience_cheers_13".
- **Native Instruments** (EULA section 3.7 compliant: strictly layered inside designed composite SFX with foley/reverb/EQ/limiting, never exported raw or solo):
  - Maschine 2 Factory Library: "Timpani G1 V1/V2/V3", "Timpani D2 V2", "Kick OrchPerc 1 V3", "Kick OrchPerc 2 V3", "Djembe 3 V2", "Trombone" (G1, Bb1, Db2, E2, G2), "Trumpet" (G2, Bb2, Db3, G3), "Muted Trumpet" (G2, Bb2, Db3), "Male Choir" (G1, B1, D2, G2);
  - Caribbean Current Library: "Captains Horns" (F#2, C3);
  - Marble Rims Library: "Cello Ens Pizzicato", "Cello Ens Stacc", "Cello Ens Sus", "Double Bass Pizzicato", "Double Ens Stacc", "Double Bass Sus", "Double Bass Tremolo".
- **Kenney** (CC0, kenney.nl):
  - Casino Audio: "dice-shake-1..3", "dice-throw-1", "die-throw-1..2", "chips-stack-1", "chips-stack-3";
  - RPG Audio: "handleCoins", "handleCoins2", "metalLatch", "bookClose", "dropLeather", "handleSmallLeather", "handleSmallLeather2";
  - Impact Sounds: "impactWood_heavy_000..001", "impactWood_medium_000..001", "impactWood_light_000".

(v2, 20 Dec 2026: after Live Review `qr_01MA9JBESVBPG1GCVG7M8S`, replaced brass horns/trombones/trumpets in `RpDrOffer`, `RpDrAccept`, `RpDrLandSafe1-3`, and `RpDrWin` with warm plucked/bowed Cello & Double Bass, Timpani/Orchestral Bass Drum, and Male Choir matching `RpWiz*.ogg` Direction C; approved in `qr_01MA9JJS2CAA94Y09YSV45`.)

## Build 46 Voice Wizard & Tavern Deathroll Art (20 Dec 2026)

Generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, `$0`; original work, ours to ship):

- **6 New Voice Scenes (`RpVoiceExplorer.tga`, `RpVoiceRefined.tga`, `RpVoiceEccentric.tga`, `RpVoiceZealous.tga`, `RpVoiceGrizzled.tga`, `RpVoiceHumble.tga`, `256x256` 24-bit uncompressed bottom-left TGA)** & **4 Question 5 Wizard Cards (`RpCardCompass.tga`, `RpCardChalice.tga`, `RpCardTinker.tga`, `RpCardCrusade.tga`, `256x256` 24-bit uncompressed bottom-left TGA, 3:4 center-cropped):** Repainted via `image_edit` directly over real WoW Forever gameplay screenshots (`forever-refs/ref-02..14`) + `game-a-same-scene.png` + existing shipped `RpVoice*.tga` / `RpCard*.tga` brushwork anchors (`STYLE.md` style line); approved in Live Review `qr_01MA9J6JZ8ZSE8T677EKWV`.
- **10 Deathroll Wager Coin-Stack Sprites (`RpDrPotCopper.tga`, `RpDrPotSilverLow.tga`, `RpDrPotSilverHigh.tga`, `RpDrPotGoldSingle.tga`, `RpDrPotGoldLow.tga`, `RpDrPotGold5.tga`, `RpDrPotGold10.tga`, `RpDrPotGold25.tga`, `RpDrPotGold50.tga`, `RpDrPotHoard.tga`, `128x128` 32-bit uncompressed RGBA bottom-left TGA):** Hand-painted Classic Warcraft escalating coin stacks anchored on `LedgerTopSign.tga` / `LedgerDangle.tga`, chroma-keyed and despilled onto clean transparent alpha (`borderMaxAlpha=0`); approved in Live Reviews `qr_01MA9J5YYQ9A8N7QY2ZD8N` / `qr_01MA9K1W8FT86TK2XMHEVA`.
- **4 Deathroll Tavern Table Window Textures (`RpDrBg.tga` `512x512`, `RpDrCrest.tga` `128x128`, `RpDrTopSign.tga` `512x256`, `RpDrDangle.tga` `256x256`, 32-bit uncompressed RGBA bottom-left TGA):** Hand-painted Classic Warcraft dark-oak & antique-brass tavern dice-box 3-slice window frame, crimson-and-brass dice medallion crest, arched oak-and-brass dice cup & tankard topper shelf, and hanging braided-cord gambler charm cluster anchored on `LedgerDrawerBg`/`FishTackleBg`/`LedgerCrest`/`LedgerTopSign`/`LedgerDangle` (`qr_01MA9K1W8FT86TK2XMHEVA`).

## Shared Sculpted Warcraft Sub-Panel Kit & Healed Workbench Backgrounds (20 Dec 2026)

- **`SubPanelFrame.tga` (`256x256`, 32-bit uncompressed RGBA, bottom-left origin, `imgType=2`, `bpp=32`, `desc=0x08`, hollow transparent center `alpha=0`):** Bespoke Classic Warcraft sculpted beveled metal-and-armor 9-slice sub-panel border (`u1=36/256, u2=220/256, v1=36/256, v2=220/256`) authored at 4x supersampling (`1024x1024`) and premultiplied-alpha Lanczos downsampled in neutral burnished pewter/ivory-silver grayscale (`highlights lum 215..254`, `mid-bevel ~150`, `recessed groove 35..58`, crisp `1px` dark outer contour) featuring a `14px` stepped bevel rail (outer highlight chamfer, brushed/hammered metallic crown, carved dark groove, inner catch-light lip) and symmetrical `36x36` chamfered corner armor brackets with stamped corner rivets and flanking end-pins so `SetVertexColor` tints faithfully to each profession's true material without muddying (original procedural art, ours to ship).
- **`SubPanelBg.tga` (`256x256`, 32-bit uncompressed RGBA, bottom-left origin, `imgType=2`, `bpp=32`, `desc=0x08`):** Subtle dark textured stone/parchment/woven workbench interior backing (`center lum ~24..29`, smoothly darkening via C1 vignette to `edge lum ~9..13` over the outer `20px` + gentle top recessed shadow) in neutral warm-grey so each profession applies a subtle material tint while guaranteeing `>10:1` WCAG AAA text contrast (original procedural art, ours to ship).
- **Healed Profession Workbench Backgrounds (`EnchBg.tga`, `AlchBg.tga`, `TailorBg.tga`, `SmithBg.tga`, `LeatherBg.tga`, `EngBg.tga`, `SmeltBg.tga`, `AidBg.tga`, `CookBg.tga`, all `1024x512` 32-bit RGBA):** Surgically healed ONLY the narrow baked vertical center divider spine (`u ≈ 0.34..0.48`) and its small bottom footplate using 1:1 native-scale local adjacent texture cloning with luminance-matched bridging (and phase-locked continuous stitch cloning on `LeatherBg.tga`) so all 9 outer frames render with 100% seamless native-scale bottom rails, warm recessed workbench cavities, and pixel-identical outer walls, corner gems, scrolls, brackets, Engineering's bottom-corner brass gears, and First Aid's crimson cloth trim.

## Smart Context Pip (`RpContextPip.tga`, 22 Dec 2026)

The Compass & Quill mark on the RP wheel's north Talk slice (`64x64` 32-bit uncompressed RGBA bottom-left TGA, drawn at 14 by 14): an antique-gold compass rose with a teal crystal star, crossed by an ivory-and-gold quill. Painted from text via Proofer's `try_models` (`gemini_plan_image`, `$0`; original work, ours to ship), cropped round, scaled down, and given a drawn gold rim and a soft cyan edge; approved in Live Review `qr_01MAEE3CVMEZJZVST3VRKK`.

## Combat Juice v5 Locked Visuals & Audio Cues (26 Dec 2026)

All 22 visual TGAs (32-bit uncompressed RGBA, `imgType=2`, `bpp=32`) and 6 Vorbis OGG audio cues (stereo 44.1 kHz, `libvorbis -q:a 5`) are original project art and sound design approved by the Director across Combat Juice v5 visual rounds R4–R9 and audio rounds R2/R4/R6/R7 (ours to ship).

### Visual TGAs (19 from v5-r4 + 3 from v5-r5)

- **Living Arcane & Fire Wings + Flowing Flipbooks:**
  - `JuiceArcaneWing.tga` (`256x512`) & `JuiceWingArcaneFlow.tga` (`256x256`, 4x2 8-frame flow flipbook): curved left Arcane living wing and animated plasma flow overlay (supports vertical draining fill under `< 8.0s` overstack warning).
  - `JuiceFireWing.tga` (`256x512`) & `JuiceWingFireFlow.tga` (`256x256`, 4x2 8-frame flow flipbook): curved right Fire living wing and animated ember flow overlay.
- **Polished Smooth Orbs & Ignite/Dormant Motifs (clean 3 flaming Fire orbs + 4 smooth Arcane orbs, zero retired Pyro rocks):**
  - `JuiceArcaneFlipbook.tga` (`512x512`, 4x4 16-frame), `JuiceArcaneCore.tga` (`128x128`), `JuiceArcaneOrb.tga` (`128x128`), `JuiceDormantRing.tga` (`128x128`).
  - `JuiceFireFlipbook.tga` (`512x512`, 4x4 16-frame), `JuiceFireCore.tga` (`128x128`), `JuiceFireIgniteBurst.tga` (`128x128`), `JuiceEmberMotes.tga` (`256x256`, 2x2 spark/coal/wisp/droplet sprite sheet).
- **Missile Barrage, Clearcasting & Cast Bar Motifs:**
  - `JuiceMbSigil.tga` (`256x256`) & `JuiceMbWisps.tga` (`512x128`): translucent flanking Missile Barrage cues.
  - `JuiceClearcastPrism.tga` (`128x128`) & `JuiceClearcastHalo.tga` (`256x128`): whisper-soft Clearcasting peripheral cues, Arcane Charge `< 8.0s` warning halo, and R9 cast-bar completion flare handoff.
  - `JuiceCastbarFrame.tga` (`512x128`) & `JuiceSpellFill.tga` (`256x64`): sculpted spell cast frame & flowing energy fill texture.
- **Arcane Wrath 4-Edge Wind-Up & R9 Release Flash / Forward Target Pulse + PoM Supernova:**
  - `JuiceEdgeMist.tga` (`1024x512`): scalloped organic billowing edge veil mist (approved in Live Review `qr_01MAXMNVBBSAQPH8PCABZY`).
  - `JuiceEdgePlume.tga` (`512x512`): billowing multi-lobe cloud plume sprite for organic screen-edge framing & corner eddies (approved in Live Review `qr_01MAXMNVBBSAQPH8PCABZY`).
  - `JuiceWrathTendril.tga` (`512x256`): curved organic arcane/fire/voodoo tendrils for perimeter framing, Wrath wind-up, and reversed forward target pulse.
  - `JuicePomSupernova.tga` (`256x256`) & `JuicePomFlipbook.tga` (`512x512`, 4x4 16-frame): PoM + Arcane Wrath braided starlight-gold & electric-violet release spectacle.

### Audio Cues (6 Vorbis OGGs, 44.1 kHz stereo, `-q:a 5`)

- `JuiceFastPyro.ogg`: v5-audio-r2 (`01-fast-pyro-ready.wav`) — Heating Up 3/3 Fast Pyroblast ready cue.
- `JuiceMissileBarrage.ogg`: v5-mb-fizzle-r7 (`A-rift-crisp-fizzle.wav`) — Missile Barrage proc rift/crisp fizzle cue.
- `JuiceAb4Overcharge.ogg`: v5-audio-r2 (`03-ab4-overcharge.wav`) — Arcane Charge 4/4 overcharge cue.
- `JuiceClearcast.ogg`: v5-overdrive-r4 (`clearcast-close/A-original-D-exact.wav`) — Clearcasting crystalline chime.
- `JuiceStopcastSnap.ogg`: v5-audio-r2 (`05-stopcast-pivot-snap.wav`) — `/stopcasting` macro pivot snap cue.
- `JuiceOverdrive.ogg`: v5-mb-rift-r6 (`overdrive/B-inferno-roar-belch.wav`) — Arcane Power + Berserking Overdrive cue (`JuiceArcanePower.ogg` kept intact for solo Arcane Power).

## Tavern Liar's Dice Art & Audio Suite (28 Dec 2026)

### Visual TGAs (6 uncompressed 32-bit RGBA bottom-left TGAs, `imgType=2`, `bpp=32`, `desc=0x08`)

Generated via Proofer's `try_models` (`gemini_plan_image`, Nano Banana on the Gemini plan, `$0`; anchored on shipped `RpDr*.tga` brushwork; original work, ours to ship) and chroma-keyed/composited with `borderMaxAlpha=0` on all transparent sprites:

- `RpLdTableStage.tga` (`1024x512` opaque): Hand-painted Classic Warcraft deep emerald-pine tavern tabletop with dark-oak rails, stitched leather inner trim, gilded corner filigree, brass corner brackets, and dead-center inlaid antique-brass circular medallion.
- `RpLdTopSign.tga` (`512x256`): Arched carved dark-oak topper shelf with brass straps, stitched leather dice cup spilling skull/bone dice, melting beeswax tavern candle in brass saucer, gold coins, and antique brass bell.
- `RpLdCrest.tga` (`128x128`): Circular riveted antique-brass medallion over deep emerald velvet with stitched leather dice cup, coins, and faceted obsidian-gold skull die.
- `RpLdCup.tga` & `RpLdCupLifted.tga` (`256x256`): Matching inverted and 35-degree lifted stitched dark-leather & riveted-brass dice shaker cups.
- `RpLdDiceSheet.tga` (`512x256`, 4x2 grid of `128x128` cells): `(0,0)` obsidian & molten-gold Wild 1 skull die, `(1,0)..(1,1)` carved aged-ivory bone faces 2–6 with 4x supersampled deeply recessed dark-bronze pips, `(2,1)` shattered/cracked ivory die with crimson fracture glow, `(3,1)` hidden riveted obsidian mystery die.

### Audio Cues (21 Vorbis OGGs, 44.1 kHz stereo, `-q:a 6`, `tools/make-liarsdice-sound.mjs`)

Rendered offline via `tools/make-liarsdice-sound.mjs` + `tools/sound-kit.mjs` in Key of G matching approved Deathroll v2 tavern instrumentation (warm plucked/marcato Cello & Contrabass, Timpani, Djembe, Male Choir layered strictly inside composite studio foley — Sonniss GDC dice/bone crack + Kenney CC0 casino/RPG/impact foley; zero brass horns, zero raw NI exports):

- `RpLdCupShake1..3.ogg` (3-take cup rattle), `RpLdCupSlam.ogg` (synchronized table slam), `RpLdCupPeek.ogg` (private cup lift)
- `RpLdBidLow.ogg`, `RpLdBidMid.ogg`, `RpLdBidHigh.ogg` (3-tier escalating bid placement)
- `RpLdCallLiar.ogg` (gavel slam + dark tritone shock), `RpLdCallExact.ogg` (brass tavern bell + open-fifth swell)
- `RpLdCupLift.ogg` (showdown clockwise cup reveal), `RpLdCount1..6.ogg` (6-step ascending Key-of-G pip-count ladder)
- `RpLdDieShatter.ogg` (bone/wood crack + tragic bass drop), `RpLdDieGain.ogg` (Spot On clutch die recovery)
- `RpLdTensionBeat.ogg` (final-5s candle fuse & Sudden Death pulse), `RpLdSuddenDeath.ogg` (Final Two showdown banner)
