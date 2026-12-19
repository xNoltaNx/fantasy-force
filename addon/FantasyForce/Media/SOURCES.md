# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.
The RP wheel's ring and soft disc (`RpRing.tga`, `RpDisc.tga`), and the pie's bubble for nested choices
(`RpBubble.tga`), and the tapped pie's Say/Group chip and glyphs (`RpChip.tga`, `RpChipIcons.tga`), are drawn by `tools/make-rp-wheel-art.mjs`; its pictures
are the game's own icons, named by path, never shipped. Its open and close sounds are our own (RpOpen*.ogg, RpClose*.ogg,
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

Eleven true-stereo 44.1 kHz OGG Vorbis cues (`-q:a 6`, ~156–222 kbps VBR, 191.7 KB total, mastered to -20.3 to -22.8 LUFS integrated / -20.8 to -22.6 LUFS 200 ms K-weighted, true peaks <= -7.5 dBTP, bass below 120 Hz centered mono, wide stereo cathedral/hall tails decaying smoothly below -63 dBFS) built offline by `tools/make-combat-juice-sound.mjs` using `tools/sound-kit.mjs`. Raw source recordings stay out of git (their licences forbid passing the raw files on):

- `JuiceFireRelease1.ogg`, `JuiceFireRelease2.ogg`: snappy stereo flame-whoosh and warm molten release on Pyroblast / Fireball / Scorch completion.
- `JuiceCrit1.ogg`, `JuiceCrit2.ogg`: weighty centered low impact + wide molten ember blast and solar ring on Fire Crits / Ignite / Impact.
- `JuiceClearcast.ogg`: ethereal D-add9 crystalline glass/bowl/bell harmonic bloom + velvety cathedral arcane swell + subtle ascending harp shimmer on Clearcasting proc.
- `JuicePom.ogg`: crisp silky time-snap transient + wide shimmering arcane chime and warm cathedral tail on Presence of Mind.
- `JuiceArcanePower.ogg`: deep resonant astral surge with huge wide cathedral sound stage and rising crystalline arcane overtones on Arcane Power activation.
- `JuiceKill1.ogg`, `JuiceKill2.ogg`: weighted low resonant kill thump + wide heroic ember-brass/bell cathedral ring on Killing Blow.
- `JuiceInterrupt.ogg`: crisp stereo crystalline spell shatter + descending glass fizzle on interrupt or fizzled cast.
- `JuiceLowMana.ogg`: deep hollow sapphire crystal/singing-bowl resonance in a wide cavernous space when crossing below 20% mana in combat.

Source recordings layered inside these designed sounds:

- **Sonniss #GameAudioGDC bundles** (royalty-free, no attribution required; raw files not redistributed):
  - "SINGING_BOWL_Strike_Sustain_D_02" (Prismo Sound - Singing Bowls, GDC 2019);
  - "Crystal, Glass, Tall Narrow, Tone, Rubbing, Musical_01" and "Crystal, Glass, Red Wine, Tone, Rubbing, Musical_07" (Raconteur Sound - Crystal Glasses: Tones and Drones, GDC 2017);
  - "33 FX3184 Ascending Harp Glissando" (Sounds Visual - 50 Flat Design Sound Effects, GDC 2018);
  - "Bluezone_BC0270_heaven_synth_pad_atmosphere_009" (Bluezone - Heaven: Ethereal Ambient Samples, GDC 2020);
  - "Magic_Spells_CastLong_Air_Charm02" and "Magic_Spells_CastShort_Air_Whistling04" (David Dumais Audio - Air Magic 1, GDC 2020);
  - "Arcane_Spell_Doppler_Shift_03" (Sound Spark LLC - Magic Spells, Buffs and Attacks, GDC 2019);
  - "casting_charge_matter_grow_04" (Gamemaster Audio - Magic and Spell Sounds, GDC 2018);
  - "Magic_Explosion_Short19" and "Magic_Transformation03" (David Dumais Audio - Magic Sound FX Pack 1, GDC 2020);
  - "Bell_10_b" (CB_Sounddesign - ACTIVATION UI & HUD, GDC 2018);
  - "Nocked,archery,firing,loose,crossbow1,carbonbolt,atbow,snap,buzz,airy,bright,alt" (Eiravaein Works - Nocked, GDC 2019);
  - "torch_whoosh_20" (Soundrangers - Whooshes And Transitions, GDC 2018);
  - "Bluezone_BC0261_mountain_dweller_texture_fire_whoosh_003" (Bluezone, GDC 2020);
  - "WHOOSH Ball Crackle Small 02" (SmartSoundFX - Medieval, GDC 2020);
  - "FIREWhsh_Whoosh Fire Deep Growl Monster Saturated Crisp 03_ESM_EMWI" (Epic Stock Media, GDC 2026);
  - "Distant Blast 17" (Lukas Tvrdon - Distant Blast, GDC 2018);
  - "shatter_ice_001" (3maze - IMPACTUS, GDC 2019);
  - "Ice_smash_light_02" (Stuart Duffield - Ice SFX, GDC 2016);
  - "Window,Small,Crack,Medium Impact,Bright" (Chris Skyes - Shards Broken Glass, GDC 2017);
  - "drinks_glasses_touching_003" (3maze - Kitchenware, GDC 2019);
  - "Timpani_Hit_Fienup_001" (Soundopolis - Percussion 01, GDC 2015).
- **Native Instruments** (Maschine 2 Factory Library single-note instrument & percussion samples, strictly layered inside our designed sounds, never shipped raw):
  - "Celesta D3", "Celesta F3", "Celesta Ab3", "Sunsyn Tibetian A2", "Sunsyn Tibetian E3", "Sunsyn Tibetian A3", "Ambibella d#3", "Ambibella d#4", "Chrystal c3", "Chrystal c4", "Heaven c3", "Heaven c4", "FingerCym Kingdom", "LowTaiko 1", "LowTaiko 2".
- **Kenney** (CC0, kenney.nl): "impactBell_heavy_002" (Impact Sounds).
