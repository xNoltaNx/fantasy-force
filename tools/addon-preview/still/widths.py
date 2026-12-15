# The game fonts' advance widths at 100 px, for snap.mjs's text measuring; Arial stands in for a missing one.
#   python widths.py <art cache> <out json>
import json
import os
import sys

from PIL import ImageFont

art, out = sys.argv[1], sys.argv[2]
widths = {}
for key, name in (("friz", "frizqt__.ttf"), ("chat", "arialn.ttf")):
    path = os.path.join(art, "fonts", name)
    font = ImageFont.truetype(path if os.path.exists(path) else r"C:\Windows\Fonts\arial.ttf", 100)
    widths[key] = {str(c): font.getlength(chr(c)) for c in range(32, 0x2030)}
with open(out, "w") as f:
    json.dump(widths, f)
