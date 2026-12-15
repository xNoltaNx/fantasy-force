# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.

## Toxic.ogg (a toxic player nearby)

Real mud, bubbles and steam, cut, slowed and layered by `tools/make-toxic-sound.mjs`. The script holds three candidates;
it's made with `node tools/make-toxic-sound.mjs <src> a`.

- **Recordings, National Park Service** (Yellowstone's Sound Library, "in the public domain"; credit asked for, checked 15
  December 2026, https://www.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm):
  - `mudpot.mp3`: Fountain Paint Pot, NPS/Jennifer Jerrett (`yell-FountainPaintPot.mp3`, sounds-fountainpaintpots.htm).
  - `fumlarge.mp3`: a fumarole at Norris Geyser Basin, NPS/Jennifer Jerrett (`yell-NorrisPorcelainBasinFumerole.mp3`,
    sounds-fumaroles.htm).
  - `dragon.mp3`: the Dragon's Mouth, NPS/David Restivo (`yell-DragonsMouth.mp3`, sounds-dragonsmouth.htm).
- **Recording, CC0:** `toberbreedia.opus`, "Toberbreedia water bubbling", by A.-K. D.
  (https://commons.wikimedia.org/wiki/File:Toberbreedia_water_bubbling.opus).

## Goat.ogg (the GOATED bleat)

- **Recording:** "Herd of goats bleating", by stephan, recorded for PDSounds (record 161).
- **Licence:** public domain (the file's page carries `PD-author` / `PD-pdsounds.org`), checked 14 December 2026.
- **File's page:** https://commons.wikimedia.org/wiki/File:Herd_of_goats_bleating.ogg
- **What was done to it:** one bleat cut out, the background tone and hiss turned down, faded and normalized
  (`tools/make-goat-bleat.mjs`), then tuned and scored by `tools/make-goat-sound.mjs`, candidate A (the Director's
  pick, 14 December 2026): a celesta twinkle in D major that the goat answers, landing on D4, with sparkle. The
  music and sparkle are synthesized by that script.
