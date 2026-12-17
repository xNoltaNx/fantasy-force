# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.
The RP wheel's ring and soft disc (`RpRing.tga`, `RpDisc.tga`) are drawn by `tools/make-rp-wheel-art.mjs`; its pictures
and its open and close sounds are the game's own icons and stock sounds, named by path, never shipped.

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

- **Honorable:** Thunder Bluff's mesas seen across Mulgore's plains at sunrise. A lone warrior seen from behind, standing tall on a grassy rise with a war banner on a spear planted beside them, facing the sunrise over Thunder Bluff's tall flat-topped mesas, their rope bridges and tents, across Mulgore's golden grass plains and dark pines; slow golden god rays through the morning haze. Light: a golden dawn sun with slow, soft god rays.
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

## The character panel's fonts (CharBody.ttf, CharHeading.ttf)

Both under the SIL Open Font License 1.1, each licence beside it (`CharBody-OFL.txt`, `CharHeading-OFL.txt`). Taken
from the fontsource packages' latin WOFF files and repacked as TrueType unchanged (only the file's wrapper and name
differ; the font's own name and glyphs are the authors'). Checked 16 December 2026.

- **CharBody.ttf:** Nunito SemiBold (600), "Copyright 2014 The Nunito Project Authors
  (https://github.com/googlefonts/nunito)", from `@fontsource/nunito` 5.3.0, `nunito-latin-600-normal.woff`. The guild
  website's body font.
- **CharHeading.ttf:** Cinzel Bold (700), "Copyright 2020 The Cinzel Project Authors
  (https://github.com/NDISCOVER/Cinzel)", from `@fontsource/cinzel` 5.3.1, `cinzel-latin-700-normal.woff`.

## The character panel's textures (Char*.tga)

`CharChevron`, `CharBadge`, `CharEmber`, `CharSnow`, `CharWisp` and `CharRunes` (its glyphs are our own, strokes on a
grid from a seed, no real script's letters) are drawn by `tools/make-char-art.mjs`. The hero page also reuses the
Force Favors moment's glow, rays, ring and twinkle (`Favor*.tga`, above).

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
