# Draws snap.mjs's scenes (the addon's shown frames, textures and texts) with the installed game's own textures and
# fonts, and prints every text under 4.5 to 1 on what is behind it. With --frame (a screenshot of the real window) each
# tab is shown inside that window, the lit tab moved to the one drawn; without it the window's frame is drawn plain.
#   python draw.py <folder of snaps> <scene,scene...> --art <cache> --media <addon Media> --icons <jpg icons> [--frame png]
import argparse
import json
import math
import os
import re

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

args = argparse.ArgumentParser()
for a in ("folder", "names"):
    args.add_argument(a)
for a in ("--art", "--media", "--icons", "--frame"):
    args.add_argument(a)
ARGS = args.parse_args()

FONTS = {
    "GameFontNormal": (12, "#ffd100"), "GameFontHighlight": (12, "#ffffff"), "GameFontDisable": (12, "#808080"),
    "GameFontNormalSmall": (10, "#ffd100"), "GameFontHighlightSmall": (10, "#ffffff"), "GameFontDisableSmall": (10, "#808080"),
    "GameFontNormalLarge": (16, "#ffd100"), "GameFontHighlightLarge": (16, "#ffffff"), "ChatFontNormal": (14, "#ffffff", True),
    "NumberFontNormal": (13, "#ffffff", True), "NumberFontNormalSmall": (11, "#ffffff", True),
    "GameTooltipHeaderText": (14, "#ffffff"), "GameTooltipText": (12, "#ffffff"),
}
WIDE = 1.05  # the game spaces letters on whole pixels: 1.05 times the font's own widths on a real screenshot
S = 2.0
SW, SH = 1440, 870
img = None
CLIP = None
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
    ix, iy = int(round(x)), int(round(y))
    if CLIP is not None:
        cx0, cy0, cx1, cy1 = (int(round(v * S)) for v in CLIP)
        lx0, ly0 = max(ix, cx0), max(iy, cy0)
        lx1, ly1 = min(ix + im.width, cx1), min(iy + im.height, cy1)
        if lx1 <= lx0 or ly1 <= ly0:
            return
        if lx0 != ix or ly0 != iy or lx1 != ix + im.width or ly1 != iy + im.height:
            im = im.crop((lx0 - ix, ly0 - iy, lx1 - ix, ly1 - iy))
            ix, iy = lx0, ly0
    if alpha < 1:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    img.alpha_composite(im, (ix, iy))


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


def game_file(path):
    """A texture from the game's cache; a flat stand-in if it isn't there (still.mjs names what's missing)."""
    if path not in _cache:
        p = os.path.join(ARGS.art, *path.split("\\")) + ".blp"
        _cache[path] = Image.open(p).convert("RGBA") if os.path.exists(p) else Image.new("RGBA", (64, 64), (96, 88, 76, 140))
    return _cache[path]


def stock(path):
    """A texture by its path in the game (None: nothing to draw)."""
    p = str(path).lower().replace("/", "\\")
    p = re.sub(r"\.(blp|tga)$", "", p)
    if "previewportraitring" in p:
        return None
    if p.endswith("white8x8"):
        return Image.new("RGBA", (8, 8), (255, 255, 255, 255))
    m = re.match(r"^interface\\addons\\fantasyforce\\media\\([^.]+)", p)
    if m:
        for name in os.listdir(ARGS.media):
            if name.lower() == m.group(1) + ".tga":
                return Image.open(os.path.join(ARGS.media, name)).convert("RGBA")
        return None
    m = re.match(r"^interface\\icons\\(.+)$", p)
    if m and not os.path.exists(os.path.join(ARGS.art, "interface", "icons", m.group(1) + ".blp")):
        for name in (m.group(1), "inv_misc_questionmark"):  # the browser preview's icons, if it has been built
            f = os.path.join(ARGS.icons, name + ".jpg")
            if os.path.exists(f):
                return Image.open(f).convert("RGBA")
    if p == "interface\\buttons\\checkbuttonhilight" and not os.path.exists(os.path.join(ARGS.art, *p.split("\\")) + ".blp"):
        return glow_square()
    m = re.match(r"^interface\\moneyframe\\ui-(gold|silver|copper)icon$", p)
    if m and not os.path.exists(os.path.join(ARGS.art, *p.split("\\")) + ".blp"):
        return coin_disc(m.group(1))
    return game_file(p)


COIN = {"gold": ((255, 215, 0), (150, 110, 0)), "silver": ((215, 215, 225), (110, 110, 120)), "copper": ((215, 120, 60), (120, 60, 25))}


def coin_disc(kind):
    """A stand-in for the game's coin (UI-GoldIcon and the rest): a small disc in its metal, darker at its rim."""
    key = "coin_" + kind
    if key not in _cache:
        face, rim = COIN[kind]
        big = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(big)
        d.ellipse((6, 6, 58, 58), fill=rim + (255,))
        d.ellipse((12, 12, 52, 52), fill=face + (255,))
        _cache[key] = big
    return _cache[key]


def glow_square():
    """A stand-in for the game's square glow (CheckButtonHilight): warm white, brightest at the edges, a third in the middle."""
    if "glow_square" not in _cache:
        im = Image.new("RGBA", (64, 64))
        px = im.load()
        for y in range(64):
            for x in range(64):
                d = min(x, y, 63 - x, 63 - y) / 16
                px[x, y] = (255, 244, 214, int(255 * (0.33 + 0.67 * (1 - min(d, 1)) ** 2)))
        _cache["glow_square"] = im
    return _cache["glow_square"]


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


# ---- text: the game's font, letter by letter, its colour codes applied
_fonts = {}


def pil_font(chat, size):
    """The game's font (chat: Arial Narrow, else Friz Quadrata), or a font the addon ships (chat: its file name)."""
    k = (chat, size)
    if k not in _fonts:
        if isinstance(chat, str):
            p = os.path.join(ARGS.media, chat)
        else:
            p = os.path.join(ARGS.art, "fonts", "arialn.ttf" if chat else "frizqt__.ttf")
        _fonts[k] = ImageFont.truetype(p if os.path.exists(p) else r"C:\Windows\Fonts\arial.ttf", size)
    return _fonts[k]


def own_font(n):
    """A text's font the addon ships (SetFont): its file name in the addon's Media, and its size; None for the game's."""
    ff = n.get("ff")
    if not ff:
        return None
    name = re.split(r"[\\/]", str(ff))[-1]
    found = next((f for f in os.listdir(ARGS.media) if f.lower() == name.lower()), None)
    return (found, n.get("fz") or 12) if found and found.lower() in WIDTHS.get("media", {}) else None


def game_font(n):
    """A text set by file to one of the game's own fonts: "friz" (Friz Quadrata) or "chat" (Arial Narrow), else None."""
    name = re.split(r"[\\/]", str(n.get("ff") or ""))[-1].lower()
    return {"frizqt__.ttf": "friz", "arialn.ttf": "chat"}.get(name)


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
    size, color, chat = f[0], f[1], len(f) > 2
    base = tuple(round(v * 255) for v in n["c"][:3]) if n.get("c") else hexrgb(color)
    fw = 1.0 if chat else WIDE
    table = WIDTHS["chat" if chat else "friz"]
    own = own_font(n)
    if own:  # measured as snap.mjs measured it, drawn in that font
        chat, size, fw = own[0], own[1], 1.0
        table = WIDTHS["media"][own[0].lower()]
    elif game_font(n):  # the game's own font set by its file (SetFont): that font at that size
        chat = game_font(n) == "chat"
        size, fw, table = n.get("fz") or 12, 1.0 if chat else WIDE, WIDTHS["chat" if chat else "friz"]
    cw = lambda ch: table.get(str(ord(ch)), table["63"]) * size / 100 * fw
    gsize = lambda g: float((g[0][1:].split(":") + ["", "", ""])[2] or (g[0][1:].split(":") + ["", ""])[1] or size)
    width = lambda gs: sum(gsize(g) if g[0].startswith("\t") else cw(g[0]) for g in gs)
    lh = round(size * 1.25) + (n.get("sp") or 0)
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
        # at most its max lines (SetMaxLines), the last ending in the game's "..." when there's more
        ml = n.get("ml") or 0
        if ml and len(lines) > ml:
            # the last line runs on with the rest (a wrapped row keeps its trailing space), cut where "..." fits
            ln = [g for row in lines[ml - 1:] for g in row]
            lines = lines[:ml - 1]
            while ln and width(ln) + cw(".") * 3 > maxw:
                ln = ln[:-1]
            while ln and ln[-1][0] == " ":
                ln = ln[:-1]
            lines.append(ln + [(".", ln[-1][1] if ln else base)] * 3)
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
    placed, lh, size, chat, cw, gsize = text_lines(n)
    alpha = n.get("a", 1) * (n["c"][3] if n.get("c") and len(n["c"]) > 3 else 1)
    font = pil_font(chat, int(round(size * S)))
    asc, desc = font.getmetrics()
    for lx, ly, lw, ln in placed:
        im = layer((int((lw + 8) * S), int((lh + 8) * S)))
        d = ImageDraw.Draw(im)
        ox, oy = int(math.floor((lx - 2) * S)), int(math.floor((ly - 2) * S))
        base_y = ly * S - oy + (lh * S - (asc + desc)) / 2 + asc
        x = lx * S - ox
        for ch, rgb in ln:
            if ch.startswith("\t"):
                gw = gsize((ch, rgb))
                t = stock(ch[1:].split(":")[0])
                if t is not None:
                    t = t.resize((int(gw * S), int(gw * S)), Image.LANCZOS)
                    im.alpha_composite(t, (int(x), max(0, int(base_y - gw * S * 0.85))))
                x += gw * S
                continue
            d.text((x + S, base_y + S), ch, font=font, fill=(0, 0, 0, 255), anchor="ls")
            d.text((x, base_y), ch, font=font, fill=rgb + (255,), anchor="ls")
            x += cw(ch) * S
        paste(im, ox, oy, alpha)


# ---- frames: stand-ins for the game's templates
def draw_frame(n):
    tp = n.get("tp") or ""
    b = box(n)
    a = n.get("a", 1)
    x0, y0, x1, y1 = b
    w, h = int(round(x1 - x0)), int(round(y1 - y0))
    if tp == "BasicFrameTemplateWithInset":  # the Chronicle's window: a plain dark frame with a title bar
        fill(b, (30, 27, 24, 255), a, outline=(120, 92, 46, 255), width=2)
        fill((x0 + 2 * S, y0 + 2 * S, x1 - 2 * S, y0 + 22 * S), (52, 43, 33, 255), a)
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
        e = int(w * 0.35)
        paste(template("buttons\\ui-quickslot2").resize((w + 2 * e, h + 2 * e), Image.LANCZOS), x0 - e, y0 - e, a)
        return
    if "InputBoxTemplate" in tp or (n.get("k") == "EditBox" and "SearchBox" not in tp):
        fill((x0 - 5 * S, y0, x1, y1), (8, 7, 6, 235), a, radius=3, outline=(104, 84, 56, 255), width=1)
        if n.get("txt"):
            draw_text({"x": n["x"], "y": n["y"], "w": n["w"] - 4, "h": n["h"], "text": n["txt"],
                       "font": n.get("font") or "ChatFontNormal", "jh": "LEFT", "a": a, "fw": True, "nw": True})
        return
    if "ButtonFrameTemplate" in tp or "PortraitFrameTemplate" in tp:
        fill(b, (24, 21, 18, 255), a, outline=(96, 72, 36, 255), width=2)
    elif tp == "Inset":
        paste(tiled(template("framegeneral\\ui-background-marble"), w, h), x0, y0, a)
        fill(b, (0, 0, 0, 0), a, outline=(52, 48, 42, 255), width=1)
    elif "UIPanelButtonTemplate" in tp:
        paste(three_slice(template("buttons\\ui-panel-button-disabled" if n.get("dis") else "buttons\\ui-panel-button-up"), w, h), x0, y0, a)
    elif "UICheckButtonTemplate" in tp:
        paste(template("buttons\\ui-checkbox-up").resize((w, h), Image.LANCZOS), x0, y0, a)
        if n.get("chk"):
            paste(template("buttons\\ui-checkbox-check").resize((w, h), Image.LANCZOS), x0, y0, a)
    elif "SearchBoxTemplate" in tp:
        fill(b, (8, 7, 6, 235), a, radius=3, outline=(104, 84, 56, 255), width=1)
        t = template("common\\ui-searchbox-icon").resize((int(14 * S), int(14 * S)), Image.LANCZOS)
        paste(ImageChops.multiply(t, Image.new("RGBA", t.size, (190, 190, 190, 255))), x0 + 4 * S, y0 + 4 * S, a)
        if not n.get("txt"):
            draw_text({"x": n["x"] + 20, "y": n["y"], "w": n["w"], "h": n["h"], "text": "Search", "font": "GameFontDisable", "jh": "LEFT", "a": a})
    bd = str(n.get("bd") or "").lower()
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
    edge_path = re.sub(r"\.(blp|tga)$", "", bd.replace("/", "\\"))
    if edge_path.startswith("interface\\") and "sliderbar" not in edge_path and n.get("bde") is not None or "ui-tooltip-border" in bd:
        # a backdrop (SetBackdrop): its fill inset from the edge in its colour, then its edge art, e px a piece,
        # tinted (SetBackdropBorderColor)
        i = n.get("bdi") if n.get("bdi") is not None else 3
        c = n.get("bdc") or [14 / 255, 14 / 255, 16 / 255, 1]
        if len(c) < 4 or c[3] > 0:
            fill((x0 + i * S, y0 + i * S, x1 - i * S, y1 - i * S), rgba(c), a)
        edge = nine(game_file(edge_path), w, h, n.get("bde") or 16)
        if n.get("bdb"):  # its tint (SetBackdropBorderColor)
            edge = ImageChops.multiply(edge, Image.new("RGBA", edge.size, tuple(int(v * 255) for v in n["bdb"])))
        paste(edge, x0, y0, a)


def circle_mask(w, h):
    """A round mask, soft at its edge (drawn large, then shrunk)."""
    big = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(big).ellipse((0, 0, w * 4 - 1, h * 4 - 1), fill=255)
    return big.resize((w, h), Image.LANCZOS)


# the game's class circles sheet (UI-Classes-Circles): each class's corner, as CLASS_ICON_TCOORDS has them
CLASS_CORNERS = {(0, 0): "warrior", (1, 0): "mage", (2, 0): "rogue", (3, 0): "druid", (0, 1): "hunter", (1, 1): "shaman",
                 (2, 1): "priest", (3, 1): "warlock", (0, 2): "paladin"}


def class_circle(tex, tc):
    """The class crest when the game's class circles aren't cached: the class's own icon (the browser preview's), round."""
    if not isinstance(tex, str) or "ui-classes-circles" not in tex.lower() or not tc or len(tc) < 4:
        return None
    if os.path.exists(os.path.join(ARGS.art, "interface", "targetingframe", "ui-classes-circles.blp")):
        return None
    cls = CLASS_CORNERS.get((int(min(tc[0], tc[1]) * 4 + 0.01), int(min(tc[2], tc[3]) * 4 + 0.01)))
    f = cls and os.path.join(ARGS.icons, "classicon_" + cls + ".jpg")
    if not f or not os.path.exists(f):
        return None
    im = Image.open(f).convert("RGBA")
    im.putalpha(circle_mask(im.width, im.height))
    return im


def draw_texture(n):
    if n.get("hl"):
        return
    a = n.get("a", 1)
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
        g = gradient(w, h, n["gr"])
        if n.get("vc"):  # the game multiplies a gradient by the texture's colour too
            vc = n["vc"]
            al = g.getchannel("A")
            g = ImageChops.multiply(g, Image.new("RGBA", g.size, tuple(round(v * 255) for v in vc[:3]) + (255,)))
            g.putalpha(al.point(lambda v: int(v * (vc[3] if len(vc) > 3 else 1))))
        paste(g, x, y, a)
        return
    tc = n.get("tc")
    circles = class_circle(tex, tc)
    if circles is not None:  # the class crest, drawn from the class's icon when the game's sheet isn't cached
        im, tc = circles, None
    else:
        im = stock("interface\\icons\\inv_misc_questionmark" if isinstance(tex, (int, float)) else tex)
    if im is None:
        return
    if tc and len(tc) >= 8:
        # the game's corner form (upper left, lower left, upper right, lower right, each x and y): the texture's
        # quadrilateral there drawn onto the rectangle, so a turned or mirrored piece comes out as the game draws it
        ulx, uly, llx, lly, urx, ury, lrx, lry = tc[:8]
        W, H = im.width, im.height
        im = im.transform((max(1, round(abs(urx - ulx) * W + abs(ury - uly) * H)),
                           max(1, round(abs(llx - ulx) * W + abs(lly - uly) * H))), Image.QUAD,
                          (ulx * W, uly * H, llx * W, lly * H, lrx * W, lry * H, urx * W, ury * H), Image.BILINEAR)
    elif tc and len(tc) >= 4:
        l, r, t, bt = min(tc[0], tc[1]), max(tc[0], tc[1]), min(tc[2], tc[3]), max(tc[2], tc[3])
        im = im.crop((int(l * im.width), int(t * im.height), max(int(l * im.width) + 1, int(r * im.width)), max(int(t * im.height) + 1, int(bt * im.height))))
        if tc[1] < tc[0]:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if tc[3] < tc[2]:
            im = im.transpose(Image.FLIP_TOP_BOTTOM)
    im = im.resize((w, h), Image.LANCZOS)
    if n.get("mk"):  # SetMask: the game's round masks show it as a circle
        im.putalpha(ImageChops.multiply(im.getchannel("A"), circle_mask(w, h)))
    if n.get("rot"):  # SetRotation: turned about its centre, counter-clockwise
        im = im.rotate(math.degrees(n["rot"]), resample=Image.BICUBIC)
    if n.get("ds"):
        al = im.getchannel("A")
        im = im.convert("L").convert("RGBA")
        im.putalpha(al)
    if n.get("vc"):
        vc = n["vc"]
        al = im.getchannel("A")
        im = ImageChops.multiply(im, Image.new("RGBA", im.size, tuple(round(v * 255) for v in vc[:3]) + (255,)))
        im.putalpha(al.point(lambda v: int(v * (vc[3] if len(vc) > 3 else 1))))
    if n.get("bl") == "ADD":
        region = img.crop((x, y, x + w, y + h)).convert("RGB")
        add = Image.composite(im.convert("RGB"), Image.new("RGB", im.size), im.getchannel("A").point(lambda v: int(v * a)))
        img.paste(ImageChops.add(region, add), (x, y))
        return
    paste(im, x, y, a)


#: the stand-in's pose for each animation the hero page plays (AnimationData ids): how far its upper body drops
#: (kneeling, sitting), the staff hand and its elbow, the free hand and its elbow, the head's tilt, the feet's spread
POSES = {
    0: dict(staff=(-0.19, 0.5), selbow=(-0.16, 0.33), hand=(0.2, 0.49), elbow=(0.17, 0.33)),  # standing calm
    25: dict(staff=(-0.2, 0.38), selbow=(-0.2, 0.3), hand=(0.2, 0.38), elbow=(0.22, 0.3), feet=0.1, drop=0.03),
    51: dict(hand=(0.3, 0.3), elbow=(0.22, 0.3)),  # casting (ReadySpellDirected): the free hand held out, glowing
    53: dict(hand=(0.38, 0.24), elbow=(0.28, 0.25), lean=0.02),  # the spell let go (SpellCastDirected): thrust out
    52: dict(hand=(0.25, 0.12), elbow=(0.2, 0.28)),  # channelling (ReadySpellOmni): the free hand raised, glowing
    55: dict(staff=(-0.27, 0.12), selbow=(-0.24, 0.2), hand=(0.3, 0.1), elbow=(0.26, 0.2), head=(0, -0.01), feet=0.1),
    113: dict(hand=(0.05, 0.06), elbow=(0.2, 0.16)),  # salute: the hand at the brow
    82: dict(staff=(-0.2, 0.06), selbow=(-0.27, 0.2), hand=(0.2, 0.06), elbow=(0.27, 0.2)),  # flex
    68: dict(staff=(-0.19, 0.0), selbow=(-0.2, 0.1), hand=(0.2, -0.04), elbow=(0.19, 0.08)),  # cheer: both up
    70: dict(hand=(0.04, 0.36), elbow=(0.16, 0.32), head=(0.0, -0.02), tilt=True),  # laugh: a hand at the belly
    69: dict(staff=(-0.25, 0.28), selbow=(-0.22, 0.24), hand=(0.24, 0.02), elbow=(0.22, 0.14), lean=0.04),  # dance
    115: dict(drop=0.2, spread=0.08, hand=(0.18, 0.52), elbow=(0.17, 0.4)),  # kneel
    97: dict(drop=0.36, spread=0.16, hand=(0.2, 0.62), elbow=(0.18, 0.5), staff=(-0.2, 0.62), selbow=(-0.17, 0.48)),  # sit
}
POSES[26] = POSES[27] = POSES[25]


def draw_model(n):
    """A 3D model frame: only the game draws the character, so a stand-in figure full length in its frame (a robed
    caster with a staff), framed as the game frames a player's model (centred, its soles C.FEET = 0.384 of the frame's
    height below the middle at zoom 1, nearer the middle as the camera goes back), posed for its animation (POSES),
    lit as the frame's light says: its key light on the front, the all-round colour as a rim. Casting (51, its let-go
    53) holds the free hand out, Channelling (52) raises it, glowing softly."""
    m = n["mdl"]
    b = box(n)
    x0, y0, x1, y1 = b
    w, h = int(round(x1 - x0)), int(round(y1 - y0))
    if w <= 0 or h <= 0:
        return
    key = tuple(m.get("key") or (1, 0.88, 0.7))
    amb = tuple(m.get("amb") or (0.7, 0.7, 0.9))
    zoom = m.get("zoom") or 1
    feet = h / 2 + 0.384 * h / zoom  # the soles, down from the frame's top
    fh = 0.768 * h / zoom  # the figure's height
    cx, top = w * 0.5, feet - fh
    pose = POSES.get(m.get("anim"), POSES[0])
    drop, spread, lean = pose.get("drop", 0), pose.get("spread", 0), pose.get("lean", 0)
    P = lambda px, py: (cx + px * fh, top + py * fh)
    U = lambda px, py: P(px + lean, py + drop)  # the upper body, dropped when kneeling or sitting
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    casting = m.get("anim") in (51, 52, 53)
    poly = lambda pts, f=U: d.polygon([f(*p) for p in pts], fill=255)
    ell = lambda px, py, rx, ry, f=U: d.ellipse([f(px - rx, py - ry), f(px + rx, py + ry)], fill=255)
    line = lambda pts, wd, f=U: d.line([f(*p) for p in pts], fill=255, width=max(1, int(wd * fh)), joint="curve")
    poly([(-0.12, 0.17), (0.12, 0.17), (0.2 + spread, 0.95 - drop), (0.02, 0.985 - drop), (-0.21 - spread, 0.96 - drop)])  # the cloak
    hx, hy = pose.get("head", (0, 0))
    ell(hx, 0.075 + hy, 0.04, 0.05)  # the head
    poly([(-0.055 + hx, 0.1 + hy), (hx + (0.02 if pose.get("tilt") else 0), -0.01 + hy), (0.055 + hx, 0.1 + hy)])  # the hood
    ell(-0.105, 0.17, 0.065, 0.04)  # the shoulders
    ell(0.105, 0.17, 0.065, 0.04)
    poly([(-0.11, 0.16), (0.11, 0.16), (0.075, 0.42), (-0.075, 0.42)])  # the chest
    # the robe, from the waist to the ground (wider when kneeling or sitting)
    d.polygon([U(-0.075, 0.41), U(0.075, 0.41), P(0.15 + spread, 0.95), P(0.07 + spread, 0.975), P(-0.07 - spread, 0.975),
               P(-0.15 - spread, 0.95)], fill=255)
    fx = pose.get("feet", 0.065)
    ell(-fx - spread, 0.978, 0.04, 0.014, P)  # the feet
    ell(fx + 0.005 + spread, 0.978, 0.04, 0.014, P)
    sh, se = pose.get("staff", (-0.19, 0.5)), pose.get("selbow", (-0.16, 0.33))
    line([(-0.12, 0.18), se, sh], 0.042)  # the staff arm
    line([(sh[0] - 0.01, sh[1] - 0.475), (sh[0] + 0.005, min(sh[1] + 0.49, 0.99 - drop))], 0.014)  # the staff
    ell(sh[0] - 0.01, sh[1] - 0.475, 0.022, 0.022)
    hand, elbow = pose.get("hand", (0.22, 0.47)), pose.get("elbow", (0.2, 0.33))
    line([(0.12, 0.18), elbow, hand], 0.042)  # the free arm
    hand = U(*hand)
    P = lambda px, py: (px, py)  # the hand is placed already
    # light: lit from behind, so the body is near black; a thin warm edge on the key light's side (left, low in front)
    # and a thin rim in the spec's colour on the far side
    k = max(1, int(fh * 0.012))
    rim = ImageChops.subtract(mask, ImageChops.offset(mask, -k, k)).filter(ImageFilter.GaussianBlur(k * 0.5))
    lit = ImageChops.subtract(mask, ImageChops.offset(mask, k, -k)).filter(ImageFilter.GaussianBlur(k * 0.8))
    fig = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    body = tuple(round(v * 255 * 0.05 + 12) for v in amb)
    fig.paste(Image.new("RGBA", (w, h), body + (255,)), (0, 0), mask)
    warm = Image.new("RGBA", (w, h), tuple(round(v * 255) for v in key) + (255,))
    fig = Image.composite(Image.blend(fig, warm, 0.45), fig, lit.point(lambda v: int(v * 0.8)))
    cool = Image.new("RGBA", (w, h), tuple(round(v * 255) for v in amb) + (255,))
    fig = Image.composite(Image.blend(fig, cool, 0.7), fig, rim)
    fig.putalpha(mask)
    paste(fig, x0, y0, n.get("a", 1))
    if casting:  # a soft light in the raised hand
        g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        hx, hy = P(*hand)
        r = fh * 0.05
        for i in range(10, 0, -1):
            rr = r * i / 4
            ImageDraw.Draw(g).ellipse([hx - rr, hy - rr, hx + rr, hy + rr],
                                      fill=tuple(round(v * 255) for v in amb) + (int(14 + 6 * (10 - i)),))
        g = g.filter(ImageFilter.GaussianBlur(r * 0.6))
        paste(g, x0, y0, 0.8)


def draw(snap, texts=True):
    """A snapshot, drawn; texts=False leaves them out (for the contrast check)."""
    global img, CLIP
    img = Image.new("RGBA", (int(SW * S), int(SH * S)), (30, 22, 18, 255))
    for n in snap["nodes"]:
        CLIP = n.get("clip")
        if n["t"] == "F" and n.get("mdl"):
            draw_model(n)
        elif n["t"] == "F":
            draw_frame(n)
        elif n["t"] == "T":
            draw_texture(n)
        elif n["t"] == "S" and n.get("text") and texts:
            draw_text(n)
    CLIP = None
    if texts and snap.get("tooltip"):
        draw_tooltip(snap["tooltip"])
    return img


# ---- the game's tooltip (GameTooltip), where its owner put it: its title, its lines, a line's right side right-aligned
def coins(text):
    """A coin picture in text sized 0 is as tall as the text."""
    return re.sub(r"(MoneyFrame\\UI-\w+Icon):0:0:", r"\1:11:11:", str(text))


def text_width(text, font):
    return max((lw for _, _, lw, _ in text_lines({"x": 0, "y": 0, "w": 9999, "h": 20, "text": text, "font": font})[0]), default=0)


def draw_tooltip(tt):
    pad, gap = 10, 20
    rows = [("GameTooltipHeaderText", coins(tt.get("title") or ""), None, tt.get("color") or [1, 1, 1])] if tt.get("title") else []
    for ln in tt.get("lines") or []:
        if ln.get("right") is not None:
            rows.append(("GameTooltipText", coins(ln["left"]), (coins(ln["right"]), [ln["rr"], ln["rg"], ln["rb"]]), [ln["r"], ln["g"], ln["b"]]))
        else:
            rows.append(("GameTooltipText", coins(ln["text"]), None, [ln["r"], ln["g"], ln["b"]]))
    if not rows:
        return
    lh = lambda font: round(FONTS[font][0] * 1.25)
    w = max(text_width(t, f) + ((gap + text_width(r[0], f)) if r else 0) for f, t, r, _ in rows) + 2 * pad
    h = sum(lh(f) for f, _, _, _ in rows) + 2 * pad - 2
    o = tt.get("owner") or [SW / 2, SH / 2, 0, 0]
    anchor = tt.get("anchor") or "ANCHOR_RIGHT"
    if anchor == "ANCHOR_TOP":
        x, y = o[0] + o[2] / 2 - w / 2, o[1] - h
    elif anchor == "ANCHOR_LEFT":
        x, y = o[0] - w, o[1] - h
    elif anchor == "ANCHOR_BOTTOMLEFT":
        x, y = o[0] - w, o[1] + o[3]
    else:
        x, y = o[0] + o[2], o[1] - h
    x, y = max(0, min(SW - w, x)), max(0, min(SH - h, y))
    b = (x * S, y * S, (x + w) * S, (y + h) * S)
    fill((b[0] + 3 * S, b[1] + 3 * S, b[2] - 3 * S, b[3] - 3 * S), (23, 23, 48, 235))
    paste(nine(game_file("interface\\tooltips\\ui-tooltip-border"), int(round(w * S)), int(round(h * S)), 16), b[0], b[1])
    ty = y + pad - 1
    for font, text, right, c in rows:
        draw_text({"x": x + pad, "y": ty, "w": w - 2 * pad, "h": lh(font), "text": text, "font": font, "c": c, "jh": "LEFT"})
        if right:
            draw_text({"x": x + pad, "y": ty, "w": w - 2 * pad, "h": lh(font), "text": right[0], "font": font, "c": right[1], "jh": "RIGHT"})
        ty += lh(font)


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
    return pic.crop(tuple(int(v * S) for v in (f["x"] - 8, f["y"] - 8, f["x"] + f["w"] + 8, f["y"] + f["h"] + below)))


# ---- contrast
def lum(c):
    f = lambda v: v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (f(v / 255) for v in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    a, b = sorted((lum(a), lum(b)), reverse=True)
    return (a + 0.05) / (b + 0.05)


def check(snap, bare):
    """Every shown text in the window's well (or the cropped panel) on what's behind it, the faintest first."""
    frames = {n["i"]: n for n in snap["nodes"] if n["t"] == "F"}
    region = frames.get(snap.get("crop")) or find(snap, "Inset")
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
    names = ARGS.names.split(",")
    worst = 99
    for name in names:
        with open(os.path.join(ARGS.folder, name + ".json"), encoding="utf-8") as f:
            s = json.load(f)
        for n in s["nodes"]:  # a picture in text sized 0 is as tall as the text (the coins)
            if "UI-" in str(n.get("text")):
                n["text"] = re.sub(r"(MoneyFrame\\UI-\w+Icon):0:0:", r"\1:11:11:", n["text"])
        pic = draw(s)
        crop = next((n for n in s["nodes"] if n["t"] == "F" and n["i"] == s.get("crop")), None) if s.get("crop") else None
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
