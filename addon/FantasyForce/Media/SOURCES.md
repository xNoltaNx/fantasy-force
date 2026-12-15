# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.

## Toxic.ogg (a toxic player nearby)

A "womp womp wooomp" with gas sizzling and popping up to its last beat, played together with the game's own coughs, which the
addon asks the game for by their ids and never ships. Ours is recordings only, cut, slowed, smoothed and bent down at the end
by `tools/make-toxic-sound.mjs`. The script holds three candidates, each darker than the last; this one's made with
`node tools/make-toxic-sound.mjs <src> <game> a`. All checked 15 December 2026:

- **Recording, CC0:** "Womp Womp on Muted Cornet", played and recorded by Paloma.SSSS (Freesound 841370,
  https://freesound.org/people/Paloma.SSSS/sounds/841370/). From Freesound's high-quality preview.
- **Recordings, PDSounds** (public domain):
  - `oil.ogg`: "Oil boiling", by ezwa (https://commons.wikimedia.org/wiki/File:Oil_boiling.ogg), the pops and some of the sizzle.
  - `chortling.ogg`: "water bubbles chortling", by stephan (https://commons.wikimedia.org/wiki/File:Water_bubbles_chortling.ogg).
- **Recording, National Park Service** (Yellowstone's Sound Library, "in the public domain"; credit asked for,
  https://www.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm): `fumlarge.mp3`, a fumarole at Norris Geyser Basin,
  NPS/Jennifer Jerrett (`yell-NorrisPorcelainBasinFumerole.mp3`, sounds-fumaroles.htm).

Only candidates B and C use these, in place of the game's coughs, so they aren't shipped. All CC0, by Reitanna, from
Freesound's high-quality previews: `choke.ogg` "real choking cough.wav" (https://freesound.org/people/Reitanna/sounds/252242/),
`choke2.ogg` "real choking cough2.wav" (.../252241/) and `cough.ogg` "real cough.wav" (.../252240/).

## Goat.ogg (the GOATED bleat)

- **Recording:** "Herd of goats bleating", by stephan, recorded for PDSounds (record 161).
- **Licence:** public domain (the file's page carries `PD-author` / `PD-pdsounds.org`), checked 14 December 2026.
- **File's page:** https://commons.wikimedia.org/wiki/File:Herd_of_goats_bleating.ogg
- **What was done to it:** one bleat cut out, the background tone and hiss turned down, faded and normalized
  (`tools/make-goat-bleat.mjs`), then tuned and scored by `tools/make-goat-sound.mjs`, candidate A (the Director's
  pick, 14 December 2026): a celesta twinkle in D major that the goat answers, landing on D4, with sparkle. The
  music and sparkle are synthesized by that script.
