# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.
The RP wheel's ring and soft disc (`RpRing.tga`, `RpDisc.tga`) are drawn by `tools/make-rp-wheel-art.mjs`; its pictures
and its open and close sounds are the game's own icons and stock sounds, named by path, never shipped.

## The voice wizard's pictures (RpCard*.tga, RpVoice*.tga)

Sixteen cards (`RpCard<Key>.tga`, the wizard's questions) and seven portraits (`RpVoice<Name>.tga`, one per voice), 256x256,
24-bit, written by `tools/make-rp-wizard-art.mjs`. **Stand-ins for now** (a dusk gradient and a glow in each picture's own
colour, painted by that script, ours). The paintings come once their style is settled (16 Dec: the Director is trying
an upscaled look in the game's own colours), from Proofer's image tool on a plan (the generator's own original work,
ours to ship); `node tools/make-rp-wizard-art.mjs --from <dir>` then cuts each to the wizard's shape (a card 3:4, a
portrait square) and scales it over its stand-in, so they swap in with a `/reload`. Each painting's full prompt goes
here when it's made.

What each picture shows (the subjects the prompts start from):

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
- **Honorable** (portrait): A portrait of an honourable champion: a tall armoured warrior standing on a hilltop at dawn, a banner on a pole in one hand and a sword point-down before them in the other, a cape stirring, the sunrise behind making a halo of gold light. The face hidden by a closed helm. The figure centred, from the waist up.
- **Boisterous** (portrait): A portrait of a boisterous brawler: a huge figure mid-roar, one fist raising an overflowing tankard, the other hefting a great axe over the shoulder, foam and sparks flying, a roaring feast hall behind. The face in deep shadow under a horned helm. The figure centred, from the waist up.
- **Mystic** (portrait): A portrait of a mystic: a robed figure floating cross-legged above a ring of standing stones at night, two eyes glowing beneath a deep hood, swirling spirit lights, a crescent moon and drifting carved totems around them. The figure centred.
- **Spiritual** (portrait): A portrait of a devout spirit-speaker: a robed figure standing with arms lifted in open praise before a sacred fire at a carved shrine, garlands, beads and feathers hung from the staff in one hand, sparks of warm golden light rising like a blessing, a dawn sky behind. The face hidden under a hood. The figure centred, from the waist up.
- **Cunning** (portrait): A portrait of a cunning rogue: a hooded figure leaning in a shadowed stone archway, flipping a gold coin off one thumb, a dagger half-hidden behind the back, only a sly glint of eyes under the hood, lantern light and rooftops behind. The figure centred, from the waist up.
- **Grim** (portrait): A portrait of a grim warrior: a dark armoured figure alone in cold rain on a battlefield at dusk, a notched greatsword resting on one shoulder, a tattered cloak, ravens circling, the eye slits of a skull-faced helm glowing faintly. The figure centred, from the waist up.
- **Jovial** (portrait): A portrait of a jovial adventurer: a cheerful robed figure laughing with head thrown back, juggling three small glowing orbs of fire, frost and arcane light, lanterns strung overhead and bright sparks around, a busy festival market behind. The face hidden under a wide hood. The figure centred, from the waist up.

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
