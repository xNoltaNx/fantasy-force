# Where the addon's media comes from

The `.tga` marks are drawn by the scripts in `tools/` (`make-kos-icon.mjs`, `make-toxic-icon.mjs`, `make-goat-icon.mjs`).
The Force Favors moment's textures (`Favor256.tga` and the other `Favor*.tga` but `Favor.tga`) are drawn by
`tools/make-favor-fx.mjs`; its sounds are the game's own (stock SOUNDKIT sounds), so there's nothing to license.

## Toxic.ogg (a toxic player nearby)

One swell and a foul hit, played together with the game's own acid sound, which the addon asks the game for by its id and never
ships. Ours is real mud, bubbles, steam and spitting oil, cut, slowed, reversed and layered by
`tools/make-toxic-sound.mjs` (the buzz in the groan and the rip, and the thump under them, are synthesized there). The script holds five candidates; this one's
made with `node tools/make-toxic-sound.mjs <src> <game> c`.

- **Recordings, National Park Service** (Yellowstone's Sound Library, "in the public domain"; credit asked for, checked 15
  December 2026, https://www.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm):
  - `mudpot.mp3`: Fountain Paint Pot, NPS/Jennifer Jerrett (`yell-FountainPaintPot.mp3`, sounds-fountainpaintpots.htm).
  - `fumlarge.mp3`: a fumarole at Norris Geyser Basin, NPS/Jennifer Jerrett (`yell-NorrisPorcelainBasinFumerole.mp3`,
    sounds-fumaroles.htm).
- **Recording, CC0:** `toberbreedia.opus`, "Toberbreedia water bubbling", by A.-K. D.
  (https://commons.wikimedia.org/wiki/File:Toberbreedia_water_bubbling.opus).
- **Recordings, PDSounds** (public domain, checked 15 December 2026):
  - `chortling.ogg`: "water bubbles chortling", by stephan (https://commons.wikimedia.org/wiki/File:Water_bubbles_chortling.ogg).
  - `oil.ogg`: "Oil boiling", by ezwa (https://commons.wikimedia.org/wiki/File:Oil_boiling.ogg).

## Goat.ogg (the GOATED bleat)

- **Recording:** "Herd of goats bleating", by stephan, recorded for PDSounds (record 161).
- **Licence:** public domain (the file's page carries `PD-author` / `PD-pdsounds.org`), checked 14 December 2026.
- **File's page:** https://commons.wikimedia.org/wiki/File:Herd_of_goats_bleating.ogg
- **What was done to it:** one bleat cut out, the background tone and hiss turned down, faded and normalized
  (`tools/make-goat-bleat.mjs`), then tuned and scored by `tools/make-goat-sound.mjs`, candidate A (the Director's
  pick, 14 December 2026): a celesta twinkle in D major that the goat answers, landing on D4, with sparkle. The
  music and sparkle are synthesized by that script.
