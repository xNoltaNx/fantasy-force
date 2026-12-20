# Draws snap.mjs's scenes (the addon's shown frames, textures and texts) with the installed game's own textures and
# fonts, and prints every text under 4.5 to 1 on what is behind it. With --frame (a screenshot of the real window) each
# tab is shown inside that window, the lit tab moved to the one drawn; without it the window's frame is drawn plain.
#   python draw.py <folder of snaps> <scene,scene...> --art <cache> --media <addon Media> --icons <jpg icons> [--frame png]
import argparse
import json
import math
import os
import re

from PIL import Image, ImageChops, ImageDraw, ImageFont

args = argparse.ArgumentParser()
for a in ("folder", "names"):
    args.add_argument(a)
for a in ("--art", "--media", "--icons", "--frame"):
    args.add_argument(a)
args.add_argument("--no-check", action="store_true")
args.add_argument("--tavern-bg", action="store_true")
ARGS = args.parse_args()

FONTS = {
    "GameFontNormal": (12, "#ffd100"), "GameFontHighlight": (12, "#ffffff"), "GameFontDisable": (12, "#808080"),
    "GameFontNormalSmall": (10, "#ffd100"), "GameFontHighlightSmall": (10, "#ffffff"), "GameFontDisableSmall": (10, "#808080"),
    "GameFontNormalLarge": (16, "#ffd100"), "GameFontHighlightLarge": (16, "#ffffff"), "GameFontNormalHuge": (20, "#ffd100"),
    "ChatFontNormal": (14, "#ffffff", True),
    "NumberFontNormal": (13, "#ffffff", True), "NumberFontNormalSmall": (11, "#ffffff", True),
    "GameTooltipHeaderText": (14, "#ffffff"), "GameTooltipText": (12, "#ffffff"),
}
WIDE = 1.05  # the game spaces letters on whole pixels: 1.05 times the font's own widths on a real screenshot
S = 2.0
SW, SH = 1440, 870
img = None
# the widths snap.mjs measured with, so text lands where the addon laid it out
_standin = not all(os.path.exists(os.path.join(ARGS.art, "fonts", f)) for f in ("frizqt__.ttf", "arialn.ttf"))
with open(os.path.join(ARGS.art, "..", "widths-standin.json" if _standin else "widths.json"), encoding="utf-8") as _f:
    WIDTHS = json.load(_f)


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgba(c, a=1.0):
    return (round(c[0] * 255), round(c[1] * 255), round(c[2] * 255), round(255 * (c[3] if len(c) > 3 else 1) * a))


def box(n):
    return (n["x"] * S, n["y"] * S, (n["x"] + n["w"]) * S, (n["y"] + n["h"]) * S)


def layer(size):
    return Image.new("RGBA", size, (0, 0, 0, 0))


def paste(im, x, y, alpha=1.0):
    if alpha <= 0.001:
        return
    if alpha < 1:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    img.alpha_composite(im, (max(0, int(round(x))), max(0, int(round(y)))), (max(0, -int(round(x))), max(0, -int(round(y)))))


def fill(b, color, alpha=1.0, radius=0, outline=None, width=0):
    x0, y0, x1, y1 = (int(round(v)) for v in b)
    im = layer((max(1, x1 - x0), max(1, y1 - y0)))
    ImageDraw.Draw(im).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius=radius * S, fill=color, outline=outline,
                                         width=int(width * S) if width else 0)
    paste(im, x0, y0, alpha)


def gradient(w, h, g):
    """The game's SetGradient: 'VERTICAL' runs bottom to top, 'HORIZONTAL' left to right."""
    a, b = [round(v * 255) for v in g[1:5]], [round(v * 255) for v in g[5:9]]
    up = g[0] == "VERTICAL"
    n = h if up else w
    strip = Image.new("RGBA", (1, h) if up else (w, 1))
    for i in range(n):
        t = (1 - i / max(1, n - 1)) if up else i / max(1, n - 1)
        strip.putpixel((0, i) if up else (i, 0), tuple(round(a[k] + (b[k] - a[k]) * t) for k in range(4)))
    return strip.resize((w, h))


_cache = {}


def stand_in(path):
    """What's drawn for a game file that isn't there: a flat box; a check box's tick drawn as a gold stroke, so a
    ticked box and an unticked one still differ."""
    if path.endswith("ui-chaticon-chat-up"):
        im = Image.new("RGBA", (64, 64), (36, 28, 20, 255))
        d = ImageDraw.Draw(im)
        d.rounded_rectangle((14, 18, 50, 41), radius=5, fill=(243, 227, 181, 255), outline=(90, 74, 42, 255), width=2)
        d.polygon([(22, 40), (17, 50), (31, 40)], fill=(243, 227, 181, 255))
        return im
    if path.endswith("ui-checkbox-check"):
        im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        ImageDraw.Draw(im).line([(16, 33), (28, 46), (50, 17)], fill=(255, 209, 0, 255), width=8, joint="curve")
        return im
    return Image.new("RGBA", (64, 64), (96, 88, 76, 140))


def game_file(path):
    """A texture from the game's cache; a stand-in if it isn't there (still.mjs names what's missing)."""
    if path not in _cache:
        p = os.path.join(ARGS.art, *path.split("\\")) + ".blp"
        _cache[path] = Image.open(p).convert("RGBA") if os.path.exists(p) else stand_in(path)
    return _cache[path]


def have(path):
    """Whether the game's own file is in the cache."""
    return os.path.exists(os.path.join(ARGS.art, *path.lower().split("\\")) + ".blp")


def disc():
    """A soft white disc: TempPortraitAlphaMask's stand-in (the round mask our badges' glow and rings are drawn with)."""
    im = layer((64, 64))
    ImageDraw.Draw(im).ellipse((2, 2, 61, 61), fill=(255, 255, 255, 255))
    return im


def stock(path):
    """A texture by its path in the game (None: nothing to draw)."""
    p = str(path).lower().replace("/", "\\")
    p = re.sub(r"\.(blp|tga)$", "", p)
    if "previewportraitring" in p:
        return None
    if p.endswith("tempportraitalphamask") and not have(p):
        return disc()
    if p.endswith("white8x8"):
        return Image.new("RGBA", (8, 8), (255, 255, 255, 255))
    m = re.match(r"^interface\\addons\\fantasyforce\\media\\([^.]+)", p)
    if m:
        key = "media:" + m.group(1)
        if key not in _cache:
            found = None
            for name in os.listdir(ARGS.media):
                if name.lower() == m.group(1) + ".tga":
                    found = Image.open(os.path.join(ARGS.media, name)).convert("RGBA")
                    break
            _cache[key] = found
        return _cache[key]
    m = re.match(r"^interface\\icons\\(.+)$", p)
    if m and not os.path.exists(os.path.join(ARGS.art, "interface", "icons", m.group(1) + ".blp")):
        for name in (m.group(1), "inv_misc_questionmark"):  # the browser preview's icons, if it has been built
            f = os.path.join(ARGS.icons, name + ".jpg")
            if os.path.exists(f):
                return Image.open(f).convert("RGBA")
    return game_file(p)


def tiled(tex, w, h):
    t = tex.resize((int(tex.width * S), int(tex.height * S)), Image.BICUBIC)
    out = layer((w, h))
    for y in range(0, h, t.height):
        for x in range(0, w, t.width):
            out.paste(t, (x, y))
    return out


def three_slice(tex, w, h, v=0.6875):
    H = int(tex.height * v)
    a, b, c = (tex.crop((int(l * tex.width), 0, int(r * tex.width), H)) for l, r in ((0, 0.09375), (0.09375, 0.53125), (0.53125, 0.625)))
    e = int(12 * S)
    out = layer((w, h))
    out.paste(b.resize((max(1, w - 2 * e), h), Image.LANCZOS), (e, 0))
    out.paste(a.resize((e, h), Image.LANCZOS), (0, 0))
    out.paste(c.resize((e, h), Image.LANCZOS), (w - e, 0))
    return out


def nine(tex, w, h, e):
    """A backdrop edge (8 square pieces in a row: left, right, top, bottom, corners), e px a piece."""
    n = tex.height
    pc = [tex.crop((i * n, 0, i * n + n, n)) for i in range(8)]
    q = int(e * S)
    out = layer((w, h))
    up = lambda im, sz: im.resize((max(1, sz[0]), max(1, sz[1])), Image.LANCZOS)
    out.alpha_composite(up(pc[0], (q, h - 2 * q)), (0, q))
    out.alpha_composite(up(pc[1], (q, h - 2 * q)), (w - q, q))
    out.alpha_composite(up(pc[2].rotate(-90), (w - 2 * q, q)), (q, 0))
    out.alpha_composite(up(pc[3].rotate(-90), (w - 2 * q, q)), (q, h - q))
    for im, at in ((pc[4], (0, 0)), (pc[5], (w - q, 0)), (pc[6], (0, h - q)), (pc[7], (w - q, h - q))):
        out.alpha_composite(up(im, (q, q)), at)
    return out


def template(name):
    return game_file("interface\\" + name)


def edge_tiled(tex, w, h, e):
    """A backdrop's edge as the game draws it: 8 square pieces in a row (left, right, top, bottom, the corners), e px
    each; the sides repeated along their length, the top and bottom pieces turned."""
    n = tex.height
    pc = [tex.crop((i * n, 0, i * n + n, n)) for i in range(8)]
    q = max(1, int(round(e * S)))
    up = lambda im: im.resize((q, q), Image.LANCZOS)
    left, right, top, bottom = up(pc[0]), up(pc[1]), up(pc[2].rotate(-90)), up(pc[3].rotate(-90))
    out = layer((w, h))
    for y in range(q, max(q, h - q), q):
        hh = min(q, h - q - y)
        out.alpha_composite(left.crop((0, 0, q, hh)), (0, y))
        out.alpha_composite(right.crop((0, 0, q, hh)), (w - q, y))
    for x0 in range(q, max(q, w - q), q):
        ww = min(q, w - q - x0)
        out.alpha_composite(top.crop((0, 0, ww, q)), (x0, 0))
        out.alpha_composite(bottom.crop((0, 0, ww, q)), (x0, h - q))
    for im, at in ((pc[4], (0, 0)), (pc[5], (w - q, 0)), (pc[6], (0, h - q)), (pc[7], (w - q, h - q))):
        out.alpha_composite(up(im), at)
    return out


def backdrop(n, b, a):
    """Any other backdrop (SetBackdrop): its background inside the insets, tinted, then its edge."""
    bd = n["bdi"]
    x0, y0, x1, y1 = b
    w, h = int(round(x1 - x0)), int(round(y1 - y0))
    ins = bd.get("insets") or {}
    if bd.get("bgFile"):
        l, r, t, bt = (float(ins.get(k, 0)) * S for k in ("left", "right", "top", "bottom"))
        bw, bh = max(1, int(w - l - r)), max(1, int(h - t - bt))
        bg = stock(bd["bgFile"])
        if bg is not None:
            bg = bg.resize((bw, bh), Image.LANCZOS)
            c = n.get("bdc")
            if c:
                al = bg.getchannel("A")
                bg = ImageChops.multiply(bg, Image.new("RGBA", bg.size, tuple(round(v * 255) for v in c[:3]) + (255,)))
                bg.putalpha(al.point(lambda v: int(v * (c[3] if len(c) > 3 else 1))))
            paste(bg, x0 + l, y0 + t, a)
    if bd.get("edgeFile"):
        e = edge_tiled(stock(bd["edgeFile"]) or Image.new("RGBA", (256, 32)), w, h, float(bd.get("edgeSize") or 16))
        if n.get("bdb"):
            e = ImageChops.multiply(e, Image.new("RGBA", e.size, tuple(int(v * 255) for v in n["bdb"])))
        paste(e, x0, y0, a)


# ---- text: the game's font, letter by letter, its colour codes applied
_fonts = {}


def pil_font(chat, size):
    k = (chat, size)
    if k not in _fonts:
        p = os.path.join(ARGS.art, "fonts", "arialn.ttf" if chat else "frizqt__.ttf")
        _fonts[k] = ImageFont.truetype(p if os.path.exists(p) else r"C:\Windows\Fonts\arial.ttf", size)
    return _fonts[k]


def file_font(ff, size):
    """A font set by its file (SetFont): addon Media .ttf (CharHeading, CharItemBold, etc.), Morpheus, or ArialN."""
    low = str(ff or "").lower()
    size = max(1, int(size))
    if "arialn" in low:
        return pil_font(True, size)
    base = os.path.basename(low.replace("\\", "/"))
    if base.endswith(".ttf") and ARGS.media:
        k = ("media:" + base, size)
        if k in _fonts:
            return _fonts[k]
        if os.path.isdir(ARGS.media):
            for name in os.listdir(ARGS.media):
                if name.lower() == base:
                    _fonts[k] = ImageFont.truetype(os.path.join(ARGS.media, name), size)
                    return _fonts[k]
    if "charitembold" in low:
        k = ("charitembold", size)
        if k not in _fonts:
            p = os.path.join(ARGS.media, "CharItemBold.ttf")
            _fonts[k] = ImageFont.truetype(p if os.path.exists(p) else r"C:\Windows\Fonts\arialbd.ttf", size)
        return _fonts[k]
    if "frizqt" in low and size >= int(round(15 * S)):
        k = ("friz_hero", size)
        if k not in _fonts:
            p = os.path.join(ARGS.art, "fonts", "frizqt__.ttf")
            _fonts[k] = ImageFont.truetype(p if os.path.exists(p) else r"C:\Windows\Fonts\arialbd.ttf", size)
        return _fonts[k]
    if "morpheus" not in low:
        return None
    k = ("morpheus", size)
    if k not in _fonts:
        p = os.path.join(ARGS.art, "fonts", "morpheus.ttf")
        _fonts[k] = ImageFont.truetype(p if os.path.exists(p) else r"C:\Windows\Fonts\palab.ttf", size)
    return _fonts[k]


def runs(text, base):
    out, stack, i = [], [base], 0
    s = str(text)
    while i < len(s):
        ch = s[i]
        if ch == "|" and i + 1 < len(s):
            n = s[i + 1]
            if n == "|":
                out.append(("|", stack[-1])); i += 2; continue
            if n == "c" and re.match(r"^[0-9a-fA-F]{8}$", s[i + 2:i + 10] or ""):
                stack.append(hexrgb(s[i + 4:i + 10])); i += 10; continue
            if n == "r":
                if len(stack) > 1:
                    stack.pop()
                i += 2; continue
            if n == "H":
                e = s.find("|h", i + 2)
                if e > 0:
                    i = e + 2; continue
            if n == "h":
                i += 2; continue
            if n == "n":
                out.append(("\n", None)); i += 2; continue
            if n == "T":
                e = s.find("|t", i + 2)
                if e > 0:
                    out.append(("\t" + s[i + 2:e], None)); i = e + 2; continue
        out.append(("\n", None) if ch == "\n" else (ch, stack[-1]))
        i += 1
    return out


def text_lines(n):
    """The text's lines as laid out (wrapped or cut at its width): [(x, top, width, glyphs)], and their font."""
    f = FONTS.get(n.get("font")) or FONTS["GameFontNormal"]
    # "@28": a font set by size (SetFont), the game's font at 28
    if str(n.get("font") or "").startswith("@") and str(n["font"])[1:].isdigit():
        f = (int(n["font"][1:]), "#ffd100")
    sc = float(n.get("sc") or 1.0)
    size, color, chat = f[0] * sc, f[1], len(f) > 2 or "arialn" in str(n.get("ff") or "").lower()
    base = tuple(round(v * 255) for v in n["c"][:3]) if n.get("c") else hexrgb(color)
    fw = 1.0 if chat else WIDE
    table = WIDTHS["chat" if chat else "friz"]
    cw = lambda ch: table.get(str(ord(ch)), table["63"]) * size / 100 * fw
    mf = file_font(n.get("ff"), max(1, int(round(size * S))))
    if mf:  # a font set by file: spaced by its own widths
        cw = lambda ch: mf.getlength(ch) / S
    gsize = lambda g: float((g[0][1:].split(":") + ["", "", ""])[2] or (g[0][1:].split(":") + ["", ""])[1] or size)
    width = lambda gs: sum(gsize(g) if g[0].startswith("\t") else cw(g[0]) for g in gs)
    lh = size * 1.25 + (n.get("sp") or 0) * sc
    maxw = n["w"]
    lines, cur = [], []
    for g in runs(n.get("text", ""), base):
        if g[0] == "\n":
            lines.append(cur); cur = []
        else:
            cur.append(g)
    lines.append(cur)
    if n.get("fw") and not n.get("nw"):
        wrapped = []
        for ln in lines:
            words, w = [], []
            for g in ln:
                if g[0] == " ":
                    if w:
                        words.append(w)
                    words.append([g]); w = []
                else:
                    w.append(g)
            if w:
                words.append(w)
            row, roww = [], 0
            for wd in words:
                ww = width(wd)
                if row and roww + ww > maxw + 0.5 and wd[0][0] != " ":
                    wrapped.append(row); row, roww = [], 0
                row += wd; roww += ww
            wrapped.append(row)
        lines = wrapped
    elif n.get("fw"):
        out = []
        for ln in lines:
            if width(ln) > maxw + 0.5:
                while ln and width(ln) + cw(".") * 3 > maxw:
                    ln = ln[:-1]
                ln = ln + [(".", ln[-1][1] if ln else base)] * 3
            out.append(ln)
        lines = out
    jv, jh = n.get("jv") or "MIDDLE", n.get("jh") or "CENTER"
    total = len(lines) * lh
    top = n["y"] + (0 if jv == "TOP" else (n["h"] - total) if jv == "BOTTOM" else (n["h"] - total) / 2)
    placed = []
    for i, ln in enumerate(lines):
        while ln and ln[-1][0] == " ":
            ln = ln[:-1]
        lw = width(ln)
        placed.append((n["x"] + (0 if jh == "LEFT" else (n["w"] - lw) if jh == "RIGHT" else (n["w"] - lw) / 2), top + i * lh, lw, ln))
    return placed, lh, size, chat, cw, gsize


def draw_text(n):
    alpha = n.get("a", 1) * (n["c"][3] if n.get("c") and len(n["c"]) > 3 else 1)
    if alpha <= 0.001:
        return
    sc = float(n.get("sc") or 1.0)
    placed, lh, size, chat, cw, gsize = text_lines(n)
    px_size = max(1, int(round(size * S)))
    font = file_font(n.get("ff"), px_size) or pil_font(chat, px_size)
    asc, desc = font.getmetrics()
    # its letters writing in (SetAlphaGradient, ag = [start, len]): whole before start, fading out over the next len
    ag, k = n.get("ag"), 0
    for lx, ly, lw, ln in placed:
        im = layer((max(1, int((lw + 8) * S)), max(1, int((lh + 8) * S))))
        d = ImageDraw.Draw(im)
        ox, oy = int(math.floor((lx - 2) * S)), int(math.floor((ly - 2) * S))
        base_y = ly * S - oy + (lh * S - (asc + desc)) / 2 + asc
        x = lx * S - ox
        for ch, rgb in ln:
            if ch.startswith("\t"):
                gw = gsize((ch, rgb))
                t = stock(ch[1:].split(":")[0])
                if t is not None:
                    t = t.resize((max(1, int(gw * S)), max(1, int(gw * S))), Image.LANCZOS)
                    im.alpha_composite(t, (int(x), max(0, int(base_y - gw * S * 0.85))))
                x += gw * S
                continue
            ca = 255
            if ag:
                ca = 255 if k < ag[0] else int(255 * max(0.0, 1.0 - (k - ag[0] + 1) / max(ag[1], 1e-6)))
            k += 1
            if ca > 0:
                outline = "OUTLINE" in str(n.get("fl") or "").upper()
                sw = max(1, int(round(S * 0.75 * sc))) if outline else 0
                sh = max(1, int(round(S * sc)))
                d.text((x + sh, base_y + sh), ch, font=font, fill=(0, 0, 0, ca), anchor="ls",
                       stroke_width=sw, stroke_fill=(0, 0, 0, ca))
                d.text((x, base_y), ch, font=font, fill=rgb + (ca,), anchor="ls",
                       stroke_width=sw, stroke_fill=(0, 0, 0, ca))
            x += cw(ch) * S
        paste(im, ox, oy, alpha)


# ---- Forever's target frame (target-scenes.mjs's PreviewTargetFrame): the Director's screenshot of it, target.png
# in the cache (never in git: the game's art), copied from Scratch the first time, with our old grey skull button
# taken off its portrait, on the screenshot's own ground carried on round it
SHOT_SEED = "E:/Proofer/Scratch/wow-mage-macros/2026-12-18-marks/director-target-frame.png"
SHOT_PX = 1.16  # the screenshot's pixels to one of the game's units
SHOT_AT = (20.8, 21.5)  # the frame's top left corner in it
SHOT_SKULL = (199.5, 50.5, 17)  # the old skull button in it, and its shadow
SHOT_RING_X = 229.5  # the ring's upright axis: what's under the skull is the ring's other side, mirrored
SHOT_PORTRAIT = (226, 77, 33)  # the portrait's circle: inside it, the model's black background
SHOT_BAR = (185, 47, 65)  # the name bar's last column clear of the skull, and the rows it runs over


def target_png():
    """The screenshot's path in the cache, None when there's none."""
    import shutil
    p = os.path.join(ARGS.art, "..", "target.png")
    if not os.path.exists(p) and os.path.exists(SHOT_SEED):
        shutil.copyfile(SHOT_SEED, p)
    return p if os.path.exists(p) else None


def target_shot(hostile):
    im = Image.open(target_png()).convert("RGB")
    px, out = im.load(), im.copy()
    o = out.load()
    cx, cy, r = SHOT_SKULL
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 > r * r:
                continue
            if (x - SHOT_PORTRAIT[0]) ** 2 + (y - SHOT_PORTRAIT[1]) ** 2 < (SHOT_PORTRAIT[2] - 1) ** 2:
                o[x, y] = (0, 0, 0)
            elif x < SHOT_BAR[0] + 7 and SHOT_BAR[1] <= y <= SHOT_BAR[2]:
                o[x, y] = px[SHOT_BAR[0], y]
            else:
                o[x, y] = px[int(2 * SHOT_RING_X - x), y]
    if hostile:  # an enemy's name bar is red
        for y in range(36, 72):
            for x in range(20, 196):
                rr, gg, bb = o[x, y]
                if gg > rr + 12 and gg > bb + 12:
                    o[x, y] = (min(255, int(gg * 1.5)), rr // 2, bb)
    return out


def draw_dialog(n):
    """The game's dialog look (a UI-DialogBox backdrop: the box that asks why, the attacked-by notice): its dark
    background and its gold edge."""
    x0, y0, x1, y1 = box(n)
    a = n.get("a", 1)
    fill((x0 + 4 * S, y0 + 4 * S, x1 - 4 * S, y1 - 4 * S), (10, 9, 9, 240), a)
    if have("interface\\dialogframe\\ui-dialogbox-gold-border"):
        paste(nine(template("dialogframe\\ui-dialogbox-gold-border"), int(x1 - x0), int(y1 - y0), 16), x0, y0, a)
    else:
        fill((x0 + 2 * S, y0 + 2 * S, x1 - 2 * S, y1 - 2 * S), (0, 0, 0, 0), a, radius=4, outline=(70, 52, 20, 255), width=4)
        fill((x0 + 2 * S, y0 + 2 * S, x1 - 2 * S, y1 - 2 * S), (0, 0, 0, 0), a, radius=4, outline=(222, 178, 72, 255), width=2)


def draw_target(n, hostile):
    if not target_png():  # a plain stand-in: bars and a ringed portrait
        x, y = n["x"], n["y"]
        fill((x * S, y * S, (x + 560) * S, (y + 160) * S), (84, 64, 48, 255))
        fill(((x + 22) * S, (y + 26) * S, (x + 156) * S, (y + 60) * S), (40, 90, 40, 255))
        fill(((x + 146) * S, (y + 17) * S, (x + 208) * S, (y + 79) * S), (0, 0, 0, 255), radius=31, outline=(190, 150, 70, 255), width=3)
        return
    shot = target_shot(hostile)
    z = S / SHOT_PX
    big = shot.resize((int(shot.width * z), int(shot.height * z)), Image.LANCZOS).convert("RGBA")
    x0, y0 = n["x"] * S - SHOT_AT[0] * z, n["y"] * S - SHOT_AT[1] * z
    edge = [shot.getpixel((x, y)) for x in range(shot.width) for y in (0, 1, shot.height - 2, shot.height - 1)]
    edge += [shot.getpixel((x, y)) for y in range(shot.height) for x in (0, 1, shot.width - 2, shot.width - 1)]
    ground = tuple(sorted(c[i] for c in edge)[len(edge) // 2] for i in range(3)) + (255,)
    fill((x0 - 60 * S, y0 - 60 * S, x0 + 620 * S, y0 + 240 * S), ground)
    # the screenshot's edges faded into that ground
    f = int(16 * S)
    mask = Image.new("L", big.size, 255)
    d = ImageDraw.Draw(mask)
    for i in range(f):
        d.rectangle((i, i, big.width - 1 - i, big.height - 1 - i), outline=int(255 * i / f))
    big.putalpha(mask)
    paste(big, x0, y0)


# ---- frames: stand-ins for the game's templates
def draw_frame(n):
    tp = n.get("tp") or ""
    b = box(n)
    a = n.get("a", 1)
    if a <= 0.001:
        return
    sc = float(n.get("sc") or 1.0)
    x0, y0, x1, y1 = b
    w, h = int(round(x1 - x0)), int(round(y1 - y0))
    if "PreviewTargetFrame" in tp:
        draw_target(n, "Hostile" in tp)
        return
    if "ui-dialogbox" in str(n.get("bd") or "").lower() and not tp.strip(", ").replace("BackdropTemplate", ""):
        draw_dialog(n)
        return
    if tp == "BasicFrameTemplateWithInset":  # the Chronicle's window: a plain dark frame with a title bar
        fill(b, (30, 27, 24, 255), a, outline=(120, 92, 46, 255), width=max(1, 2 * sc))
        fill((x0 + 2 * S * sc, y0 + 2 * S * sc, x1 - 2 * S * sc, y0 + 22 * S * sc), (52, 43, 33, 255), a)
        return
    if "UIRadioButtonTemplate" in tp:
        t = template("buttons\\ui-radiobutton")
        pc = lambda l, r: t.crop((int(l * t.width), 0, int(r * t.width), t.height)).resize((w, h), Image.LANCZOS)
        paste(pc(0, 0.25), x0, y0, a)
        if n.get("chk"):
            paste(pc(0.25, 0.49609375), x0, y0, a)
        return
    if "UIPanelCloseButton" in tp:
        paste(template("buttons\\ui-panel-minimizebutton-up").resize((w, h), Image.LANCZOS), x0, y0, a)
        return
    if "ItemButtonTemplate" in tp:
        if os.path.exists(os.path.join(ARGS.art, "interface", "buttons", "ui-quickslot2.blp")):
            e = int(w * 0.35)
            paste(template("buttons\\ui-quickslot2").resize((w + 2 * e, h + 2 * e), Image.LANCZOS), x0 - e, y0 - e, a)
        else:
            fill((x0 - S, y0 - S, x1 + S, y1 + S), (16, 14, 12, 220), a, radius=2, outline=(96, 82, 58, 220), width=1)
        return
    if "InputBoxTemplate" in tp or (n.get("k") == "EditBox" and "SearchBox" not in tp):
        fill((x0 - 5 * S * sc, y0, x1, y1), (8, 7, 6, 235), a, radius=3 * sc, outline=(104, 84, 56, 255), width=1)
        if n.get("txt"):
            draw_text({"x": n["x"], "y": n["y"], "w": n["w"] - 4 * sc, "h": n["h"], "text": n["txt"],
                       "font": n.get("font") or "ChatFontNormal", "jh": "LEFT", "a": a, "fw": True, "nw": True, "sc": sc})
        return
    if tp == "PortraitNineSlice":  # a portrait window's gold-trimmed edge; its dark fill is its own Bg texture
        fill(b, (0, 0, 0, 0), a, outline=(96, 72, 36, 255), width=2)
    elif tp == "Inset":
        paste(tiled(template("framegeneral\\ui-background-marble"), w, h), x0, y0, a)
        fill(b, (0, 0, 0, 0), a, outline=(52, 48, 42, 255), width=1)
    elif "UIPanelButtonTemplate" in tp:
        art = "interface\\buttons\\ui-panel-button-disabled" if n.get("dis") else "interface\\buttons\\ui-panel-button-up"
        if have(art):
            paste(three_slice(game_file(art), w, h), x0, y0, a)
        else:  # the game's red button, drawn plain
            fill(b, (92, 64, 52, 255) if n.get("dis") else (128, 18, 8, 255), a, radius=3, outline=(176, 136, 64, 255), width=1)
    elif "UICheckButtonTemplate" in tp:
        paste(template("buttons\\ui-checkbox-up").resize((w, h), Image.LANCZOS), x0, y0, a)
        if n.get("chk"):
            paste(template("buttons\\ui-checkbox-check").resize((w, h), Image.LANCZOS), x0, y0, a)
    elif "PanelTabButtonTemplate" in tp or "CharacterFrameTabButtonTemplate" in tp:
        sel = bool(n.get("sel"))
        tb = (x0, y0 - (2 * S if sel else 0), x1, y1 + (2 * S if sel else 0))
        fill(tb, (38, 32, 22, 255) if sel else (20, 18, 16, 255), a, radius=4,
             outline=(152, 122, 62, 255) if sel else (84, 74, 60, 255), width=1)
        if sel:
            fill((x0 + 2 * S, tb[3] - 3 * S, x1 - 2 * S, tb[3] - S), (218, 170, 44, 255), a)
    elif "SearchBoxTemplate" in tp:
        fill(b, (8, 7, 6, 235), a, radius=3, outline=(104, 84, 56, 255), width=1)
        t = template("common\\ui-searchbox-icon").resize((int(14 * S), int(14 * S)), Image.LANCZOS)
        paste(ImageChops.multiply(t, Image.new("RGBA", t.size, (190, 190, 190, 255))), x0 + 4 * S, y0 + 4 * S, a)
        if not n.get("txt"):
            draw_text({"x": n["x"] + 20, "y": n["y"], "w": n["w"], "h": n["h"], "text": "Search", "font": "GameFontDisable", "jh": "LEFT", "a": a})
    bd = str(n.get("bd") or "").lower()
    if n.get("bdi") and "sliderbar" not in bd and "ui-tooltip-border" not in bd:
        backdrop(n, b, a)
    if "sliderbar" in bd:
        fill((x0 + 3 * S, y0 + 4 * S, x1 - 3 * S, y1 - 4 * S), (0, 0, 0, 255), a)
        e = template("buttons\\ui-sliderbar-border")
        n8 = e.height
        pc = [e.crop((i * n8, 0, i * n8 + n8, n8)) for i in range(8)]
        q = int(8 * S)
        up = lambda im, sz: im.resize((max(1, sz[0]), max(1, sz[1])), Image.LANCZOS)
        paste(up(pc[0], (q, h - 2 * q)), x0, y0 + q, a)
        paste(up(pc[1], (q, h - 2 * q)), x1 - q, y0 + q, a)
        for i, (px, py) in {4: (x0, y0), 5: (x1 - q, y0), 6: (x0, y1 - q), 7: (x1 - q, y1 - q)}.items():
            paste(up(pc[i], (q, q)), px, py, a)
    if "ui-tooltip-border" in bd:
        fill((x0 + 3 * S, y0 + 3 * S, x1 - 3 * S, y1 - 3 * S), (14, 14, 16, 255), a)
        edge = nine(template("tooltips\\ui-tooltip-border"), w, h, 16)
        if n.get("bdb"):  # its tint (SetBackdropBorderColor)
            edge = ImageChops.multiply(edge, Image.new("RGBA", edge.size, tuple(int(v * 255) for v in n["bdb"])))
        paste(edge, x0, y0, a)


def draw_texture(n):
    if n.get("hl"):
        return
    a = n.get("a", 1)
    if a <= 0.001:
        return
    b = box(n)
    x, y = int(round(b[0])), int(round(b[1]))
    w, h = int(round(b[2])) - x, int(round(b[3])) - y
    if w <= 0 or h <= 0:
        return
    if n.get("col") and n.get("tex") is None:
        fill(b, rgba(n["col"]), a)
        return
    tex = n.get("tex")
    if tex is None:
        return
    if n.get("gr"):
        paste(gradient(w, h, n["gr"]), x, y, a)
        return
    im = stock("interface\\icons\\inv_misc_questionmark" if isinstance(tex, (int, float)) else tex)
    if im is None:
        return
    tc = n.get("tc")
    def crop_wrap_u(src_im, u_lo, u_hi, v_lo, v_hi):
        iw, ih = src_im.size
        y0 = max(0, min(ih - 1, int(v_lo * ih)))
        y1 = max(y0 + 1, min(ih, int(v_hi * ih)))
        band = src_im.crop((0, y0, iw, y1))
        if u_lo >= 0.0 and u_hi <= 1.0001:
            x0 = max(0, min(iw - 1, int(u_lo * iw)))
            x1 = max(x0 + 1, min(iw, int(u_hi * iw)))
            return band.crop((x0, 0, x1, band.height))
        base = math.floor(u_lo)
        s_lo, s_hi = u_lo - base, u_hi - base
        reps = max(1, int(math.ceil(s_hi)))
        tiled_band = Image.new("RGBA", (iw * reps, band.height), (0, 0, 0, 0))
        for k in range(reps):
            tiled_band.paste(band, (k * iw, 0))
        x0 = max(0, int(round(s_lo * iw)))
        x1 = max(x0 + 1, min(tiled_band.width, int(round(s_hi * iw))))
        return tiled_band.crop((x0, 0, x1, band.height))
    if tc and len(tc) >= 8:
        ulx, uly, llx, lly, urx, ury, lrx, lry = tc[:8]
        u0, u1 = min(ulx, llx, urx, lrx), max(ulx, llx, urx, lrx)
        v0, v1 = min(uly, lly, ury, lry), max(uly, lly, ury, lry)
        im = crop_wrap_u(im, u0, u1, v0, v1)
        if abs(uly - lly) < 1e-4 and abs(ulx - urx) < 1e-4:
            im = im.transpose(Image.TRANSPOSE)
            if llx < ulx:
                im = im.transpose(Image.FLIP_TOP_BOTTOM)
            if ury < uly:
                im = im.transpose(Image.FLIP_LEFT_RIGHT)
        else:
            if urx < ulx:
                im = im.transpose(Image.FLIP_LEFT_RIGHT)
            if lly < uly:
                im = im.transpose(Image.FLIP_TOP_BOTTOM)
    elif tc and len(tc) >= 4:
        l, r, t, bt = min(tc[0], tc[1]), max(tc[0], tc[1]), min(tc[2], tc[3]), max(tc[2], tc[3])
        im = crop_wrap_u(im, l, r, t, bt)
        if tc[1] < tc[0]:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if tc[3] < tc[2]:
            im = im.transpose(Image.FLIP_TOP_BOTTOM)
    im = im.resize((w, h), Image.LANCZOS)
    if n.get("rd"):  # SetPortraitToTexture: the picture cut round
        mask = Image.new("L", (w * 4, h * 4), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, w * 4 - 1, h * 4 - 1), fill=255)
        im.putalpha(ImageChops.multiply(im.getchannel("A"), mask.resize((w, h), Image.LANCZOS)))
    if n.get("ds"):
        al = im.getchannel("A")
        grey = im.convert("L").convert("RGBA")
        ds = n["ds"]
        # SetDesaturation(amount): partly grey; SetDesaturated: all the way
        im = grey if ds is True or ds >= 1 else Image.blend(im.convert("RGBA"), grey, float(ds))
        im.putalpha(al)
    if n.get("vc"):
        vc = n["vc"]
        al = im.getchannel("A")
        im = ImageChops.multiply(im, Image.new("RGBA", im.size, tuple(round(v * 255) for v in vc[:3]) + (255,)))
        im.putalpha(al.point(lambda v: int(v * (vc[3] if len(vc) > 3 else 1))))
    rot = n.get("rot")
    if rot:
        im = im.rotate(math.degrees(rot), resample=Image.BICUBIC, expand=True)
        nw, nh = im.size
        x -= (nw - w) // 2
        y -= (nh - h) // 2
        w, h = nw, nh
    if n.get("bl") == "ADD":
        ix0, iy0 = max(0, x), max(0, y)
        ix1, iy1 = min(img.width, x + w), min(img.height, y + h)
        if ix1 <= ix0 or iy1 <= iy0:
            return
        sub = im.crop((ix0 - x, iy0 - y, ix1 - x, iy1 - y))
        region = img.crop((ix0, iy0, ix1, iy1)).convert("RGB")
        add = Image.composite(sub.convert("RGB"), Image.new("RGB", sub.size), sub.getchannel("A").point(lambda v: int(v * a)))
        img.paste(ImageChops.add(region, add), (ix0, iy0))
        return
    paste(im, x, y, a)


TIP_POINTS = {"TOPLEFT": (0, 1), "TOP": (0.5, 1), "TOPRIGHT": (1, 1), "LEFT": (0, 0.5), "CENTER": (0.5, 0.5),
              "RIGHT": (1, 0.5), "BOTTOMLEFT": (0, 0), "BOTTOM": (0.5, 0), "BOTTOMRIGHT": (1, 0)}


def draw_tooltip(t):
    """The game's tooltip, as the browser preview draws it: a dark box with a grey edge, the title, then each line
    (wrapped ones at most 302 wide, at least 200), placed by its anchor or by hand (t["at"])."""
    if not t or not t.get("title"):
        return
    px, pt, pb, most = 9, 7, 8, 302
    rows = [("GameTooltipHeaderText", t["title"], t.get("color"), False)]
    rows += [("GameTooltipText", ln["text"], [ln["r"], ln["g"], ln["b"], 1], ln.get("wrap")) for ln in t.get("lines", [])]

    def node(font, text, c, wrap, w):
        return {"x": 0, "y": 0, "w": w, "h": 0, "text": text, "font": font, "c": c, "fw": bool(wrap), "jh": "LEFT", "jv": "TOP"}

    w = 0
    for font, text, c, wrap in rows:
        placed = text_lines(node(font, text, c, False, 9999))[0]
        tw = max((p[2] for p in placed), default=0)
        w = max(w, max(min(tw, most), min(200, tw)) if wrap else tw)
    heights = []
    for font, text, c, wrap in rows:
        placed, lh = text_lines(node(font, text, c, wrap, w))[:2]
        heights.append(len(placed) * lh)
    bw, bh = w + px * 2, sum(heights) + pt + pb
    o = t.get("owner") or [SW / 2, SH / 2, 0, 0]
    at = t.get("at")
    if at and at.get("point") in TIP_POINTS:
        fx, fy = TIP_POINTS[at["point"]]
        x, y = at["x"] - fx * bw, at["y"] - (1 - fy) * bh
    elif t.get("anchor") == "ANCHOR_LEFT":
        x, y = o[0] - bw, o[1] - bh
    else:
        x, y = o[0] + o[2], o[1] - bh
    x, y = max(4, min(SW - bw - 4, x)), max(4, min(SH - bh - 4, y))
    fill((x * S, y * S, (x + bw) * S, (y + bh) * S), (6, 6, 14, 242), 1, 4, (178, 178, 178, 255), 1)
    top = y + pt
    for (font, text, c, wrap), h in zip(rows, heights):
        n = node(font, text, c, wrap, w)
        n.update(x=x + px, y=top, h=h)
        draw_text(n)
        top += h


def draw_cursor(at):
    """The mouse pointer (the clips' stand-in for the game's gauntlet): a white arrow with a dark edge, its tip on at."""
    x, y = at["x"] * S, at["y"] * S
    k = S * 1.1
    pts = [(0, 0), (0, 17), (4.2, 13.2), (7, 19.5), (9.6, 18.4), (6.9, 12.2), (12.2, 12.2)]
    im = layer((int(30 * k), int(30 * k)))
    d = ImageDraw.Draw(im)
    poly = [(2 * k + px * k, 2 * k + py * k) for px, py in pts]
    d.polygon(poly, fill=(255, 255, 255, 255), outline=(10, 8, 6, 255), width=max(1, int(1.4 * k)))
    paste(im, x - 2 * k, y - 2 * k)


_tavern_bg_cache = {}


def tavern_bg(crop):
    key = (int(round(crop["x"])), int(round(crop["y"])), int(round(crop["w"])), int(round(crop["h"]))) if crop else None
    if key in _tavern_bg_cache:
        return _tavern_bg_cache[key].copy()
    base = Image.new("RGBA", (int(SW * S), int(SH * S)), (22, 16, 13, 255))
    if crop:
        x0, y0 = max(0, int((crop["x"] - 16) * S)), max(0, int((crop["y"] - 16) * S))
        x1, y1 = min(base.width, int((crop["x"] + crop["w"] + 16) * S)), min(base.height, int((crop["y"] + crop["h"] + 16) * S))
        rw, rh = max(1, x1 - x0), max(1, y1 - y0)
        # Render subtle radial warm tavern glow at 1/8 scale and upscale smoothly
        sw, sh = max(2, rw // 8), max(2, rh // 8)
        glow = Image.new("RGBA", (sw, sh))
        px = glow.load()
        for j in range(sh):
            dy = (j / max(1, sh - 1) - 0.52) * 2.0
            for i in range(sw):
                dx = (i / max(1, sw - 1) - 0.50) * 2.0
                d = min(1.0, math.hypot(dx * 0.9, dy * 0.95))
                t = (1.0 - d * d) ** 1.5
                px[i, j] = (int(16 + 26 * t), int(12 + 19 * t), int(10 + 13 * t), 255)
        base.paste(glow.resize((rw, rh), Image.BICUBIC), (x0, y0))
    _tavern_bg_cache[key] = base
    return base.copy()


def draw(snap, texts=True):
    """A snapshot, drawn; texts=False leaves them out (for the contrast check)."""
    global img
    if ARGS.tavern_bg:
        img = tavern_bg(crop_box(snap))
    else:
        img = Image.new("RGBA", (int(SW * S), int(SH * S)), (30, 22, 18, 255))
    def draw_node(n):
        if n["t"] == "F":
            draw_frame(n)
        elif n["t"] == "T":
            draw_texture(n)
        elif n["t"] == "S" and n.get("text") and texts:
            draw_text(n)

    for n in snap["nodes"]:
        cl = n.get("clip")
        if cl:
            cx0, cy0, cx1, cy1 = [int(round(v * S)) for v in cl]
            cx0, cy0 = max(0, cx0), max(0, cy0)
            cx1, cy1 = min(img.width, cx1), min(img.height, cy1)
            if cx1 <= cx0 or cy1 <= cy0:
                continue
            bx0, by0, bx1, by1 = box(n)
            if bx1 <= cx0 or bx0 >= cx1 or by1 <= cy0 or by0 >= cy1:
                continue
            if bx0 >= cx0 and by0 >= cy0 and bx1 <= cx1 and by1 <= cy1:
                draw_node(n)
            else:
                saved = img
                layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
                layer.paste(saved.crop((cx0, cy0, cx1, cy1)), (cx0, cy0))
                img = layer
                draw_node(n)
                saved.paste(img.crop((cx0, cy0, cx1, cy1)), (cx0, cy0))
                img = saved
        else:
            draw_node(n)
    if texts and snap.get("showTooltip"):
        draw_tooltip(snap.get("tooltip"))
    if texts and snap.get("cursor"):
        draw_cursor(snap["cursor"])
    return img


def find(snap, part):
    return next((n for n in snap["nodes"] if n["t"] == "F" and part in (n.get("tp") or "")), None)


# ---- the screenshot round a tab: at K pixels to the game's one, with its marble well filled with ours
K = 1.4034
SHOT_INSET = (135, 187)  # the well's top left corner in the screenshot
TABS = {"Bank": 145, "Crafting": 250, "Guild": 355, "Tithe": 461, "Marked": 565, "Website": 670, "Options": 775}
TOP, LOW, TABW = 838, 890, 102


def blank(im, x, rows):
    """A tab's art without its label: a clean column beside the label stretched over it."""
    t = im.crop((x - 3, TOP, x - 3 + TABW + 2, LOW))
    col = t.crop((16, rows[0], 17, rows[1])).resize((TABW - 30, rows[1] - rows[0]))
    t.paste(col, (16, rows[0]))
    return t


def label(im, x, y, text, color):
    d = ImageDraw.Draw(im)
    for dx, c in ((1, (0, 0, 0)), (0, color)):
        d.text((x + dx, y + dx), text, font=pil_font(False, 14), fill=c, anchor="mm")


def screenshot(tab):
    """The screenshot (taken on Tithe), with the lit tab moved to the one drawn."""
    im = Image.open(ARGS.frame).convert("RGB")
    if tab and tab != "Tithe":
        plain, lit = blank(im, TABS["Guild"], (10, 26)), blank(im, TABS["Tithe"], (14, 34))
        im.paste(plain, (TABS["Tithe"] - 3, TOP))
        label(im, TABS["Tithe"] + 49, TOP + 18, "Tithe", (255, 209, 0))
        im.paste(lit, (TABS[tab] - 3, TOP))
        label(im, TABS[tab] + 49, TOP + 25, tab, (255, 255, 255))
    return im


def in_window(snap, pic):
    ins = find(snap, "Inset")
    z = S / K
    s = screenshot(snap.get("tab"))
    big = s.resize((int(s.width * z), int(s.height * z)), Image.LANCZOS)
    e = 1
    well = pic.crop(tuple(int(round(v * S)) for v in (ins["x"] + e, ins["y"] + e, ins["x"] + ins["w"] - e, ins["y"] + ins["h"] - e)))
    big.paste(well.convert("RGB"), (int(SHOT_INSET[0] * z + e * S), int(SHOT_INSET[1] * z + e * S)))
    return big.crop((int(112 * z), int(80 * z), int(1198 * z), int(892 * z)))


def around(pic, f, below=8):
    x0 = int(round((f["x"] - 8) * S))
    y0 = int(round((f["y"] - 8) * S))
    x1 = int(round((f["x"] + f["w"] + 8) * S))
    y1 = int(round((f["y"] + f["h"] + below) * S))
    if (x1 - x0) % 2:
        x1 += 1
    if (y1 - y0) % 2:
        y1 += 1
    return pic.crop((x0, y0, x1, y1))


# ---- contrast
def lum(c):
    f = lambda v: v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (f(v / 255) for v in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    a, b = sorted((lum(a), lum(b)), reverse=True)
    return (a + 0.05) / (b + 0.05)


def crop_box(s):
    c = s.get("crop")
    if isinstance(c, list):
        fs = [n for n in s["nodes"] if n["t"] == "F" and n["i"] in c]
        if not fs:
            return None
        x0, y0 = min(f["x"] for f in fs), min(f["y"] for f in fs)
        x1, y1 = max(f["x"] + f["w"] for f in fs), max(f["y"] + f["h"] for f in fs)
        return {"x": x0, "y": y0, "w": x1 - x0, "h": y1 - y0}
    if c:
        return next((n for n in s["nodes"] if n["t"] == "F" and n["i"] == c), None)
    return None


def check(snap, bare):
    """Every shown text in the window's well (or the cropped panel) on what's behind it, the faintest first."""
    frames = {n["i"]: n for n in snap["nodes"] if n["t"] == "F"}
    region = crop_box(snap) or find(snap, "Inset")
    out = []
    for n in snap["nodes"]:
        if n["t"] != "S" or not n.get("text") or n.get("a", 1) < 0.1 or not region:
            continue
        if not (region["x"] <= n["x"] <= region["x"] + region["w"] and region["y"] <= n["y"] < region["y"] + region["h"]):
            continue
        host = frames.get(n.get("p"), {})
        if "UIPanelButtonTemplate" in (host.get("tp") or ""):
            continue  # the game's own red buttons, their labels its own
        # only what isn't covered by a popup in front of it
        if any(f["z"] > n["z"] and "ui-tooltip-border" in str(f.get("bd") or "").lower() and f["x"] <= n["x"] <= f["x"] + f["w"]
               and f["y"] <= n["y"] + 4 <= f["y"] + f["h"] for f in frames.values()):
            continue
        for lx, ly, lw, ln in text_lines(n)[0]:
            b = bare.crop((int(lx * S), int((ly + 1) * S), max(int(lx * S) + 1, int((lx + lw) * S)), int((ly + 11) * S)))
            # the lightest tenth of what's behind: the worst case on a texture or a gradient
            px = sorted(b.getdata(), key=lum)
            ground = px[int(len(px) * 0.9)] if px else (0, 0, 0)
            seen = {}
            for ch, rgb in ln:
                if rgb and ch.strip():
                    seen[rgb] = seen.get(rgb, "") + ch
            for rgb, t in seen.items():
                out.append((round(contrast(rgb, ground), 2), t, rgb, ground))
    return sorted(out)


def main():
    if ARGS.names.startswith("@"):
        with open(ARGS.names[1:], encoding="utf-8") as lf:
            names = [line.strip() for line in lf if line.strip()]
    else:
        names = ARGS.names.split(",")
    worst = 99
    for name in names:
        with open(os.path.join(ARGS.folder, name + ".json"), encoding="utf-8") as f:
            s = json.load(f)
        for n in s["nodes"]:  # a picture in text sized 0 is as tall as the text (the coins)
            if "UI-" in str(n.get("text")):
                n["text"] = re.sub(r"(MoneyFrame\\UI-\w+Icon):0:0:", r"\1:11:11:", n["text"])
        pic = draw(s)
        crop = crop_box(s)
        window = find(s, "ButtonFrameTemplate")
        if crop:
            out = around(pic, crop)
        elif window and ARGS.frame and find(s, "Inset"):
            out = in_window(s, pic)
        elif window:
            out = around(pic, window, 40)  # the tabs hang below the window
        else:
            out = pic
        out.convert("RGB").save(os.path.join(ARGS.folder, name + ".png"))
        if not ARGS.no_check:
            rows = check(s, draw(s, texts=False).convert("RGB"))
            seen = set()
            for r, t, c, g in rows:
                if r < 4.5 and (c, g) not in seen:
                    seen.add((c, g))
                    print(f"  {name}: faint {r}: {t[:40]!r} #{'%02x%02x%02x' % c} on #{'%02x%02x%02x' % g}")
            if rows:
                worst = min(worst, rows[0][0])
    print(len(names), "drawn; the faintest text is", worst, "to 1")


main()
