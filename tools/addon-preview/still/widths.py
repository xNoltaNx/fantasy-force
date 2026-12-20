# The game fonts' advance widths at 100 px, for snap.mjs's text measuring; Arial stands in for a missing one. With the
# addon's Media folder, each font the addon ships (*.ttf) too, under "media" by its file name in lower case.
#   python widths.py <art cache> <out json> [<addon Media>]
import json
import os
import sys

from PIL import ImageFont

art, out = sys.argv[1], sys.argv[2]
media = sys.argv[3] if len(sys.argv) > 3 else None
widths = {}
for key, name, fallback in (
    ("friz", "frizqt__.ttf", r"C:\Windows\Fonts\arial.ttf"),
    ("chat", "arialn.ttf", r"C:\Windows\Fonts\arial.ttf"),
    ("morpheus", "morpheus.ttf", r"C:\Windows\Fonts\palab.ttf"),
):
    path = os.path.join(art, "fonts", name)
    font = ImageFont.truetype(path if os.path.exists(path) else fallback, 100)
    widths[key] = {str(c): font.getlength(chr(c)) for c in range(32, 0x2030)}
if media and os.path.isdir(media):
    widths["media"] = {}
    for name in sorted(os.listdir(media)):
        if name.lower().endswith(".ttf"):
            font = ImageFont.truetype(os.path.join(media, name), 100)
            widths["media"][name.lower()] = {str(c): font.getlength(chr(c)) for c in range(32, 0x2030)}
with open(out, "w") as f:
    json.dump(widths, f)
