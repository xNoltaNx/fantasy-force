# Puts a painting in as a race's backdrop on the character panel's hero page: cuts the picture to the hero page's box
# (392 x 450, centred; a 3:4 painting loses a little off its top and foot) and squeezes it into the 512 x 512 24-bit TGA
# the panel reads (Media/CharLand<Race>.tga), so the panel shows it whole and in proportion. Replacing a painting needs
# only a /reload; a new file (a race's second place) needs the game restarted.
#   python tools/char-painting.py <painting.png> <Troll|TrollStranglethorn|Orc|Tauren|Forsaken|Skyborne|Neutral>
# A race's second place is its race and the place (CharData's RACE_ART names each place's file).
import os
import sys

from PIL import Image

RACES = ("Troll", "TrollStranglethorn", "Orc", "Tauren", "Forsaken", "Skyborne", "Neutral")
ASPECT = 392 / 450  # the hero page's box, as CharPanel.lua lays it out

src, race = sys.argv[1], sys.argv[2]
if race not in RACES:
    sys.exit(f"race is one of {', '.join(RACES)}")
im = Image.open(src).convert("RGB")
w, h = im.size
if w / h > ASPECT:  # wider than the box: the middle, the box's width
    cw = round(h * ASPECT)
    im = im.crop(((w - cw) // 2, 0, (w - cw) // 2 + cw, h))
else:  # taller: the middle, the box's height
    ch = round(w / ASPECT)
    im = im.crop((0, (h - ch) // 2, w, (h - ch) // 2 + ch))
im = im.resize((512, 512), Image.LANCZOS)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "addon", "FantasyForce", "Media", f"CharLand{race}.tga")
im.save(out)  # Pillow writes an uncompressed 24-bit TGA, bottom-left origin, as the game reads
print("wrote", os.path.normpath(out), os.path.getsize(out), "bytes")
