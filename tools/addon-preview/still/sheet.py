# The contact sheet: pictures side by side, each under its name.
#   python sheet.py <out png> <columns> <width each> <png> [<png> ...]
import os
import sys

from PIL import Image, ImageDraw, ImageFont

font = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 20)
out, cols, w, files = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]
cols = min(cols, len(files))
ims = [Image.open(p).convert("RGB") for p in files]
ims = [i.resize((w, int(i.height * w / i.width)), Image.LANCZOS) if i.width > w else i for i in ims]
rows = [ims[i:i + cols] for i in range(0, len(ims), cols)]
heights = [max(i.height for i in r) + 30 for r in rows]
sheet = Image.new("RGB", (cols * (w + 8), sum(heights)), (60, 60, 60))
d, y, k = ImageDraw.Draw(sheet), 0, 0
for r, h in zip(rows, heights):
    for c, i in enumerate(r):
        d.text((c * (w + 8) + 6, y + 4), os.path.basename(files[k])[:-4], font=font, fill="white")
        sheet.paste(i, (c * (w + 8), y + 28))
        k += 1
    y += h
sheet.save(out)
print(out, sheet.size)
