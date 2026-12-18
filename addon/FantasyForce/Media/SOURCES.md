# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.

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
