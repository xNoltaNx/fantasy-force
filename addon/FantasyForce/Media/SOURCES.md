# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.

## Toxic.ogg (a toxic player nearby)

A "womp womp wooomp", played together with the game's own acid sound (a hiss to open it, and again on the last womp), which
the addon asks the game for by its id and never ships. Ours is recordings only, cut, slowed and bent down at the end by
`tools/make-toxic-sound.mjs`. The script holds five candidates, the same womps with different hisses; this one's made with
`node tools/make-toxic-sound.mjs <src> <game> a`.

- **Recording, CC0:** "Womp Womp on Muted Cornet", played and recorded by Paloma.SSSS (Freesound 841370, checked 15 December
  2026, https://freesound.org/people/Paloma.SSSS/sounds/841370/). From Freesound's high-quality preview.
- **Recording, National Park Service** (Yellowstone's Sound Library, "in the public domain"; credit asked for, checked 15
  December 2026, https://www.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm): `mudpot.mp3`, Fountain Paint Pot,
  NPS/Jennifer Jerrett (`yell-FountainPaintPot.mp3`, sounds-fountainpaintpots.htm), one plop under the last womp.

Only candidate E uses these, for its own steam hiss, so they aren't shipped:

- `fumlarge.mp3`: a fumarole at Norris Geyser Basin, NPS/Jennifer Jerrett (`yell-NorrisPorcelainBasinFumerole.mp3`,
  sounds-fumaroles.htm, the same library).
- `oil.ogg`: "Oil boiling", by ezwa, recorded for PDSounds, public domain
  (https://commons.wikimedia.org/wiki/File:Oil_boiling.ogg).

## Goat.ogg (the GOATED bleat)

- **Recording:** "Herd of goats bleating", by stephan, recorded for PDSounds (record 161).
- **Licence:** public domain (the file's page carries `PD-author` / `PD-pdsounds.org`), checked 14 December 2026.
- **File's page:** https://commons.wikimedia.org/wiki/File:Herd_of_goats_bleating.ogg
- **What was done to it:** one bleat cut out, the background tone and hiss turned down, faded and normalized
  (`tools/make-goat-bleat.mjs`), then tuned and scored by `tools/make-goat-sound.mjs`, candidate A (the Director's
  pick, 14 December 2026): a celesta twinkle in D major that the goat answers, landing on D4, with sparkle. The
  music and sparkle are synthesized by that script.
