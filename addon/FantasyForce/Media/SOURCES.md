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

## Trade Ledger Warcraft merchant art (`LedgerBg.tga`, `LedgerDrawerBg.tga`, `LedgerCrest.tga`, `LedgerTopSign.tga`, `LedgerDangle.tga`)

Five bespoke hand-painted Classic World of Warcraft UI textures for the Trade Ledger window and Live Trade Drawer (`TradeLedger.lua`, 19 Dec 2026), generated via Proofer's `gemini_plan_image` (Nano Banana on the Gemini plan; original generated work, ours to ship) and post-processed to uncompressed 32-bit RGBA TGA (bottom-left origin, 8-bit alpha):

- **`LedgerBg.tga` (`1024x512`, 32-bit RGBA):** Hand-painted Classic Warcraft open leather-bound Merchant's Counting Ledger frame with dark chestnut-and-mahogany tooled leather cover, heavy cream-gold saddle-stitching, riveted antique burnished-brass corner brackets and center clasps, darkened burnished-bronze header band, riveted horizontal moulding divider, narrow vertical stitched-leather & riveted-brass book spine separating the left partner index and right detail folio, and deeply darkened warm espresso-sepia ruled interior wells for high WCAG text contrast.
- **`LedgerDrawerBg.tga` (`512x512`, 32-bit RGBA):** Matching hand-painted compact leather-bound pocket Trade Ledger frame for the Live Trade Drawer beside Blizzard's TradeFrame, with matching dark chestnut saddle-stitched leather rim, riveted antique-brass corner brackets, top antique-brass keyhole book clasp, darkened embossed crimson-mahogany header band, riveted divider bar, and deeply darkened warm espresso-sepia ruled interior well.
- **`LedgerCrest.tga` (`128x128`, 32-bit RGBA):** Hand-painted circular antique burnished-brass and deep ruby-crimson enamel Merchant's Guild medallion emblem featuring balanced brass merchant scales, gleaming stacked gold Azeroth coins, and an ivory-and-gold feathered quill inside a riveted bronze ring, cleanly radially alpha-feathered with premultiplied downscaling to sit proudly on the top-left corner of both the main Trade Ledger and Live Trade Drawer.
- **`LedgerTopSign.tga` (`512x256`, 32-bit RGBA):** Hand-painted Classic Warcraft counting-house topper perched askew atop the Trade Ledger: a carved dark-oak & riveted antique-brass shelf with scrolled end brackets holding stacked gleaming gold coins, tiny brass balance scales, a rolled aged-parchment guild scroll cinched with a crimson silk ribbon and stamped crimson wax seal, a lush feathered ivory-and-gold merchant's quill, and a faceted brass-and-glass inkpot.
- **`LedgerDangle.tga` (`256x256`, 32-bit RGBA):** Hand-painted cluster of Classic WoW merchant trade tokens tied on a braided crimson-and-gold silk bow cord hanging off the Trade Ledger's top-right brass corner clasp: a stamped crimson wax guild seal medallion with raised gold scales-and-anvil emblem and frayed ribbon tails, a stitched chestnut-leather drawstring coin pouch overflowing with gleaming gold coins, and a tiny antique-brass ledger padlock with skeleton key.
