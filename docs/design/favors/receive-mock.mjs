// Force Favors, polish loop 4: the receive moment (an award, one in combat, several at once) and the rank banner,
// drawn frame by frame and encoded by ffmpeg. Every element is a flat sprite that is moved, scaled, rotated, faded,
// tinted or blended additively: what a WoW addon can do with textures and font strings. Words are rendered once to
// sprites by ffmpeg's drawtext. Timings and sizes are written up for the addon in build-notes.md.
//   node mock-v4.mjs                     renders favors-receive-v4.mp4 beside this file
//   node mock-v4.mjs --stills 0.5,1.2    writes stills/v4-<t>.png for those times instead (quick checks)
import { spawn, spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { render, png } from 'file:///E:/ai-projects/fantasy-force/tools/icon-kit.mjs';
import { sample } from 'file:///E:/ai-projects/fantasy-force/tools/make-favor-icon.mjs';

const VERSION = 'v4';
const here = dirname(fileURLToPath(import.meta.url));
const W = 1280, H = 720, FPS = 30;

// ---- maths
const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const seg = (t, a, b) => clamp((t - a) / (b - a));
const smooth = (a, b, x) => { const u = clamp((x - a) / (b - a)); return u * u * (3 - 2 * u); };
const E = {
  outBack: (u, k = 1.70158) => 1 + (k + 1) * (u - 1) ** 3 + k * (u - 1) ** 2,
  outCubic: (u) => 1 - (1 - u) ** 3,
  outQuad: (u) => 1 - (1 - u) ** 2,
  inQuad: (u) => u * u,
  inCubic: (u) => u * u * u,
  inOutSine: (u) => 0.5 - 0.5 * Math.cos(Math.PI * u),
  launch: (u) => 0.3 * u + 0.7 * u * u, // leaves at a third of its average speed, accelerates into the target
};
const hash = (x, y = 0) => { const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); };
const hex = (h) => [(h >> 16) & 255, (h >> 8) & 255, h & 255].map((v) => v / 255);

// the logo's pastel rainbow, for sparkles
const PASTELS = [0xF4889E, 0xF9B27A, 0xF7DC82, 0x9FD9A4, 0x8CC8EE, 0xBCA6E6].map(hex);
const WARM = [1, 0.84, 0.52];

// ---- textures: premultiplied RGBA floats in 0..1, with mips for clean minification
const blank = (w, h) => ({ w, h, d: new Float32Array(w * h * 4) });
function mips(base) {
  const list = [base];
  let m = base;
  while (m.w >= 16 && m.h >= 16) {
    const n = blank(m.w >> 1, m.h >> 1);
    for (let y = 0; y < n.h; y++) for (let x = 0; x < n.w; x++) {
      for (let c = 0; c < 4; c++) {
        let s = 0;
        for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) s += m.d[((2 * y + dy) * m.w + 2 * x + dx) * 4 + c];
        n.d[(y * n.w + x) * 4 + c] = s / 4;
      }
    }
    list.push(n); m = n;
  }
  return list;
}
function fromRGBA8(buf, w, h) {
  const o = blank(w, h);
  for (let i = 0; i < w * h; i++) {
    const a = buf[i * 4 + 3] / 255;
    o.d[i * 4] = buf[i * 4] / 255 * a; o.d[i * 4 + 1] = buf[i * 4 + 1] / 255 * a; o.d[i * 4 + 2] = buf[i * 4 + 2] / 255 * a; o.d[i * 4 + 3] = a;
  }
  return mips(o);
}
function crop(buf, w, x0, y0, cw, ch) {
  const out = Buffer.alloc(cw * ch * 4);
  for (let y = 0; y < ch; y++) buf.copy(out, y * cw * 4, ((y0 + y) * w + x0) * 4, ((y0 + y) * w + x0 + cw) * 4);
  return out;
}
// a texture from f(nx, ny, x, y) -> [r, g, b, a] straight, nx/ny in 0..1 across it, supersampled
function paint(w, h, f, ss = 2) {
  const o = blank(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let r = 0, g = 0, b = 0, a = 0;
    for (let sy = 0; sy < ss; sy++) for (let sx = 0; sx < ss; sx++) {
      const px = x + (sx + 0.5) / ss, py = y + (sy + 0.5) / ss;
      const [cr, cg, cb, ca] = f(px / w, py / h, px, py);
      r += cr * ca; g += cg * ca; b += cb * ca; a += ca;
    }
    const n = ss * ss, i = (y * w + x) * 4;
    o.d[i] = r / n; o.d[i + 1] = g / n; o.d[i + 2] = b / n; o.d[i + 3] = a / n;
  }
  return mips(o);
}

// ---- the frame and sprite drawing
const frame = new Float32Array(W * H * 3);
// draw a sprite centred at (x, y), w x h px (negative w mirrors), rotated rot radians clockwise.
// o: { alpha, add (additive blend), tint [r, g, b] (multiplies; above 1 brightens) }
function sprite(spr, x, y, w, h, o = {}) {
  const alpha = o.alpha ?? 1;
  if (alpha <= 0.003) return;
  const aw = Math.abs(w), ah = Math.abs(h);
  if (aw < 0.5 || ah < 0.5) return;
  const rot = o.rot || 0, add = !!o.add, flip = w < 0, t = o.tint || [1, 1, 1];
  const lvl = clamp(Math.floor(Math.log2(Math.min(spr[0].w / aw, spr[0].h / ah))), 0, spr.length - 1);
  const m = spr[lvl], d = m.d, mw = m.w, mh = m.h;
  const c = Math.cos(rot), s = Math.sin(rot), hw = aw / 2, hh = ah / 2;
  const ex = Math.abs(c) * hw + Math.abs(s) * hh, ey = Math.abs(s) * hw + Math.abs(c) * hh;
  const x0 = Math.max(0, Math.floor(x - ex)), x1 = Math.min(W - 1, Math.ceil(x + ex));
  const y0 = Math.max(0, Math.floor(y - ey)), y1 = Math.min(H - 1, Math.ceil(y + ey));
  const kx = mw / aw, ky = mh / ah, f = 255 * alpha;
  for (let py = y0; py <= y1; py++) {
    const dy = py + 0.5 - y;
    for (let px = x0; px <= x1; px++) {
      const dx = px + 0.5 - x;
      let lx = c * dx + s * dy;
      const ly = -s * dx + c * dy;
      if (flip) lx = -lx;
      const u = (lx + hw) * kx - 0.5, v = (ly + hh) * ky - 0.5;
      if (u <= -1 || v <= -1 || u >= mw || v >= mh) continue;
      const iu = Math.floor(u), iv = Math.floor(v), fu = u - iu, fv = v - iv;
      let r = 0, g = 0, b = 0, a = 0;
      for (let k = 0; k < 4; k++) {
        const uu = iu + (k & 1), vv = iv + (k >> 1);
        if (uu < 0 || vv < 0 || uu >= mw || vv >= mh) continue;
        const wt = (k & 1 ? fu : 1 - fu) * (k >> 1 ? fv : 1 - fv), j = (vv * mw + uu) * 4;
        r += d[j] * wt; g += d[j + 1] * wt; b += d[j + 2] * wt; a += d[j + 3] * wt;
      }
      if (a <= 0.0004) continue;
      const i = (py * W + px) * 3;
      if (add) {
        frame[i] += r * t[0] * f; frame[i + 1] += g * t[1] * f; frame[i + 2] += b * t[2] * f;
      } else {
        const ia = 1 - a * alpha;
        frame[i] = r * t[0] * f + frame[i] * ia; frame[i + 1] = g * t[1] * f + frame[i + 1] * ia; frame[i + 2] = b * t[2] * f + frame[i + 2] * ia;
      }
    }
  }
}

// ---- the sprites (each one a TGA the addon would ship)
const COIN_RGBA = render(256, sample);
const COIN = fromRGBA8(COIN_RGBA, 256, 256);
// the disc alone, for small sizes: the same texture cropped by texture coordinates (no ribbon tails)
const COIN_DISC = fromRGBA8(crop(COIN_RGBA, 256, 40, 26, 176, 176), 176, 176);
const DISC = { cy: 28.5 / 64, r: 21.7 / 64 }; // the coin's disc within its sprite: centre y and radius, as fractions
const SPARKLE_AT = [50 / 64, 11 / 64]; // the coin's own sparkle
// a plain disc, the far face of the coin while it turns
const DISCTEX = paint(128, 128, (nx, ny) => {
  const d = Math.hypot(nx - 0.5, ny - 0.5) * 2;
  return [0.55, 0.34, 0.08, 1 - smooth(0.96, 1, d)];
});
// the coin's rim seen side-on: a gold bar with a milled edge
const EDGE = paint(16, 128, (nx, ny) => {
  const across = Math.abs(nx - 0.5) * 2, mill = 0.85 + 0.15 * Math.cos(ny * 128 * 0.9);
  const c = mix([1, 0.86, 0.45], [0.6, 0.38, 0.1], across).map((v) => v * mill);
  return [...c, 1 - smooth(0.97, 1, Math.abs(ny - 0.5) * 2)];
});
const GLOW = paint(128, 128, (nx, ny) => { const r = Math.hypot(nx - 0.5, ny - 0.5) * 2; return [1, 1, 1, Math.exp(-r * r * 4.5) * (1 - smooth(0.9, 1, r))]; });
const RING = paint(256, 256, (nx, ny) => { const r = Math.hypot(nx - 0.5, ny - 0.5) * 2; return [1, 1, 1, Math.exp(-(((r - 0.84) / 0.06) ** 2))]; });
// a soft four-point twinkle, additive
const TWINKLE = paint(64, 64, (nx, ny) => {
  const x = nx * 2 - 1, y = ny * 2 - 1, r = Math.hypot(x, y);
  const a = Math.exp(-r * r * 30) + Math.exp(-y * y * 600) * (1 - Math.abs(x)) ** 2 + Math.exp(-x * x * 600) * (1 - Math.abs(y)) ** 2;
  return [1, 1, 1, clamp(a)];
});
// a solid four-point star like the logo's sparkles, tinted pastel
const STAR = paint(64, 64, (nx, ny) => {
  const x = Math.abs(nx * 2 - 1), y = Math.abs(ny * 2 - 1), s = 1 - (Math.sqrt(x) + Math.sqrt(y));
  return [1, 1, 1, smooth(-0.04, 0.04, s)];
});
// slow gold rays behind the crest
const RAYS = paint(256, 256, (nx, ny) => {
  const x = nx * 2 - 1, y = ny * 2 - 1, r = Math.hypot(x, y), th = Math.atan2(y, x);
  const ray = (0.5 + 0.5 * Math.cos(th * 14)) ** 5;
  return [1, 1, 1, ray * (1 - smooth(0.2, 1, r)) * smooth(0.05, 0.25, r)];
});

// the minimap button: the guild icon in a gold ring
function readTga(path) {
  const b = readFileSync(path);
  const w = b.readUInt16LE(12), h = b.readUInt16LE(14), top = (b[17] & 0x20) !== 0, off = 18 + b[0];
  const out = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const s = off + ((top ? y : h - 1 - y) * w + x) * 4, d = (y * w + x) * 4;
    out[d] = b[s + 2]; out[d + 1] = b[s + 1]; out[d + 2] = b[s]; out[d + 3] = b[s + 3];
  }
  return { px: out, w, h };
}
const ICON = readTga('E:/ai-projects/fantasy-force/addon/FantasyForce/Media/Icon.tga');
const BUTTON = paint(64, 64, (nx, ny) => {
  const x = (nx - 0.5) * 37, y = (ny - 0.5) * 37, d = Math.hypot(x, y);
  if (d <= 14) {
    const u = clamp(Math.floor((x / 28 + 0.5) * ICON.w), 0, ICON.w - 1), v = clamp(Math.floor((y / 28 + 0.5) * ICON.h), 0, ICON.h - 1);
    const j = (v * ICON.w + u) * 4, a = ICON.px[j + 3] / 255;
    return [...mix([0.08, 0.06, 0.05], [ICON.px[j] / 255, ICON.px[j + 1] / 255, ICON.px[j + 2] / 255], a), 1];
  }
  if (d <= 17) return [...mix([0.85, 0.7, 0.4], [0.55, 0.4, 0.16], (y + 17) / 34), 1];
  return [0.05, 0.04, 0.03, 1 - smooth(18, 18.5, d)];
}, 3);

// ---- words: rendered once to sprites by ffmpeg's drawtext
const FONT = 'palab.ttf'; // Palatino Linotype Bold stands in for Friz Quadrata: lining figures, flared serifs
if (!existsSync(join(here, FONT))) copyFileSync(`C:/Windows/Fonts/${FONT}`, join(here, FONT));
const baseCache = {};
function rasterText(str, size, color, border) {
  writeFileSync(join(here, '_text.txt'), str);
  const pad = Math.ceil(border + 4), cw = Math.ceil(size * str.length * 0.8 + 2 * pad + 20), ch = Math.ceil(size * 1.6 + 2 * pad);
  const vf = `drawtext=fontfile=${FONT}:textfile=_text.txt:expansion=none:fontsize=${size}:fontcolor=${color}`
    + (border ? `:borderw=${border}:bordercolor=black@0.9` : '') + `:x=${pad}:y=${pad}`;
  const r = spawnSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-f', 'lavfi', '-i', `color=c=black@0.0:s=${cw}x${ch},format=rgba`,
    '-vf', vf, '-frames:v', '1', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], { cwd: here, maxBuffer: 1 << 28 });
  if (r.status !== 0) throw new Error(`drawtext failed: ${r.stderr}`);
  return { buf: r.stdout, cw, ch };
}
// a word sprite: { spr, w, h, base } where base is the baseline's y within it
function text(str, size, color, border = 2) {
  const { buf, cw, ch } = rasterText(str, size, color, border);
  let minX = cw, maxX = -1, minY = ch, maxY = -1;
  for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) if (buf[(y * cw + x) * 4 + 3] > 0) {
    minX = Math.min(minX, x); maxX = Math.max(maxX, x); minY = Math.min(minY, y); maxY = Math.max(maxY, y);
  }
  const key = `${size}/${border}`;
  if (baseCache[key] === undefined) {
    const h = rasterText('H', size, 'white', 0);
    let b = 0;
    for (let y = 0; y < h.ch; y++) for (let x = 0; x < h.cw; x++) if (h.buf[(y * h.cw + x) * 4 + 3] > 100) b = Math.max(b, y + 1);
    baseCache[key] = b;
  }
  minX = Math.max(0, minX - 1); maxX = Math.min(cw - 1, maxX + 1); minY = Math.max(0, minY - 1); maxY = Math.min(ch - 1, maxY + 1);
  const w = maxX - minX + 1, h = maxY - minY + 1;
  return { spr: fromRGBA8(crop(buf, cw, minX, minY, w, h), w, h), w, h, base: baseCache[key] - minY };
}
// draw a word sprite: ax 0 left, 0.5 centre, 1 right of x; y is the baseline. scale about the word's centre.
function word(t, x, y, o = {}) {
  const sc = o.scale ?? 1, ax = o.ax ?? 0.5;
  sprite(t.spr, x + (0.5 - ax) * t.w, y - t.base + t.h / 2, t.w * sc, t.h * sc, o);
}

// ---- the scene: a dusky field, placeholder HUD (player frame, action bar), a figure, and the minimap
const MC = [1165, 115], MR = 80;
const BC = [Math.round(MC[0] - 0.707 * (MR + 10)), Math.round(MC[1] + 0.707 * (MR + 10))], BSIZE = 37;
const PORTRAIT = [62, 58];
const bg = new Float32Array(W * H * 3);
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  let c = mix([24, 30, 48], [52, 42, 34], y / H);
  const hill = H * 0.7 + 34 * Math.sin(x / 150) + 16 * Math.sin(x / 57 + 1.3);
  if (y > hill) c = mix([30, 36, 28], [18, 20, 16], clamp((y - hill) / 160));
  const vx = (x - W / 2) / (W / 2), vy = (y - H / 2) / (H / 2);
  const v = 1 - 0.35 * (vx * vx + vy * vy), n = (hash(x, y) - 0.5) * 5;
  const d = Math.hypot(x - MC[0], y - MC[1]);
  if (d <= MR) c = mix([50, 68, 40], [92, 96, 60], 0.5 + 0.5 * Math.sin(x / 23) * Math.cos(y / 31));
  else if (d <= MR + 6) c = mix([170, 136, 70], [96, 70, 32], (y - MC[1] + MR) / (2 * MR));
  else if (d <= MR + 8) c = [14, 10, 8];
  const i = (y * W + x) * 3, f = d <= MR + 8 ? 1 : v;
  bg[i] = c[0] * f + n; bg[i + 1] = c[1] * f + n; bg[i + 2] = c[2] * f + n;
}
const put = (x, y, col, a = 1) => {
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  const i = (y * W + x) * 3;
  for (let k = 0; k < 3; k++) bg[i + k] = col[k] * a + bg[i + k] * (1 - a);
};
const rect = (x0, y0, x1, y1, col, a = 1) => { for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) put(x, y, col, a); };
const disc = (cx, cy, r, col, a = 1) => {
  for (let y = Math.floor(cy - r - 1); y <= cy + r + 1; y++) for (let x = Math.floor(cx - r - 1); x <= cx + r + 1; x++) {
    const k = clamp(r + 0.5 - Math.hypot(x + 0.5 - cx, y + 0.5 - cy));
    if (k > 0) put(x, y, col, a * k);
  }
};
// the player arrow on the minimap
for (let y = MC[1] - 7; y <= MC[1] + 5; y++) for (let x = MC[0] - 6; x <= MC[0] + 6; x++) if (Math.abs(x - MC[0]) * 2 <= y - (MC[1] - 7)) put(x, y, [250, 230, 120]);
// player frame, top left
disc(...PORTRAIT, 36, [12, 10, 8]); disc(...PORTRAIT, 33, [120, 104, 80]); disc(...PORTRAIT, 30, [44, 38, 40]);
rect(96, 32, 252, 50, [10, 10, 12], 0.85); rect(96, 50, 252, 64, [40, 140, 52]); rect(96, 64, 252, 74, [40, 70, 170]);
rect(96, 74, 252, 76, [10, 10, 12], 0.85);
// action bar, bottom middle
for (let k = 0; k < 12; k++) {
  const x0 = 390 + k * 42, col = mix([70, 60, 50], [60, 70, 90], hash(k, 7)).map((v, j) => v + 40 * hash(k, j));
  rect(x0, 660, x0 + 38, 698, [12, 10, 8]); rect(x0 + 2, 662, x0 + 36, 696, [96, 86, 66]); rect(x0 + 4, 664, x0 + 34, 694, col);
}
rect(390, 704, 890, 710, [12, 10, 8]); rect(391, 705, 691, 709, [130, 70, 160]);
// a figure seen from behind, standing in the field
for (const [cx, cy, r] of [[640, 452, 12], [618, 472, 11], [662, 472, 11]]) disc(cx, cy, r, [16, 14, 18]);
for (let y = 466; y < 545; y++) { const half = lerp(24, 32, (y - 466) / 79); rect(Math.round(640 - half), y, Math.round(640 + half), y + 1, [16, 14, 18]); }
rect(622, 540, 636, 570, [14, 12, 16]); rect(644, 540, 658, 570, [14, 12, 16]);
for (let y = 566; y < 576; y++) for (let x = 600; x < 680; x++) { const k = 1 - ((x - 640) / 40) ** 2 - ((y - 571) / 5) ** 2; if (k > 0) put(x, y, [8, 8, 8], 0.5 * k); }

// ---- the rank banner's pieces: the band (front), two swallowtail ends (behind), the folds between
const BAN = { x: 640, y: 200, w: 600, h: 112, tail: 74, drop: 18, tuck: 24 };
const CRIMSON_TOP = [176, 30, 40], CRIMSON_BOT = [104, 12, 22], TRIM = [236, 190, 96], TAN = [214, 184, 134];
function pawShape(x, y) { // a little tan paw print, x/y in a 24 px box around 0
  const e = (cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1;
  return e(0, 4, 6.5, 5.2) || e(-7.5, -2, 2.6, 3.2) || e(-2.6, -7, 2.7, 3.3) || e(2.6, -7, 2.7, 3.3) || e(7.5, -2, 2.6, 3.2);
}
const BAND = paint(BAN.w, BAN.h, (nx, ny, x, y) => {
  let c = mix(CRIMSON_TOP, CRIMSON_BOT, ny);
  c = c.map((v) => v + 26 * Math.exp(-(((ny - 0.26) / 0.1) ** 2))); // a soft sheen across the cloth
  const fromEdge = Math.min(y, BAN.h - y);
  if (fromEdge > 7 && fromEdge < 10) c = TRIM;
  else if (fromEdge >= 10 && fromEdge < 11) c = [90, 40, 20];
  if (fromEdge < 2) c = [40, 6, 10];
  for (const px of [46, BAN.w - 46]) if (pawShape(x - px, y - BAN.h / 2)) c = TAN;
  return [...c.map((v) => v / 255), 1];
});
const TAILTEX = paint(BAN.tail + BAN.tuck, Math.round(BAN.h * 0.8), (nx, ny, x, y) => {
  const tw = BAN.tail + BAN.tuck, th = BAN.h * 0.8, notch = 28 * (1 - Math.abs(ny - 0.5) * 2);
  if (x > tw - notch) return [0, 0, 0, 0];
  let c = mix([120, 18, 28], [70, 8, 14], ny);
  const fromEdge = Math.min(y, th - y);
  if (fromEdge > 6 && fromEdge < 8.5) c = mix(TRIM, [120, 80, 30], 0.35);
  if (fromEdge < 2 || x > tw - notch - 1.5) c = [36, 5, 9];
  return [...c.map((v) => v / 255), 1];
});
const FOLD = paint(BAN.tuck, BAN.drop, (nx, ny) => (ny >= nx ? [0.16, 0.02, 0.04, 1] : [0, 0, 0, 0]), 3);
// a thin gold rule that fades toward its outer end (drawn mirrored for the left side)
const RULE = paint(64, 4, (nx, ny) => [0.93, 0.75, 0.38, (1 - smooth(0.35, 1, nx)) * (1 - smooth(0.25, 0.5, Math.abs(ny - 0.5)))], 4);
// a light sweep for the band: a soft diagonal streak, as tall as the band
const SWEEP = paint(80, BAN.h, (nx, ny) => { const d = nx - 0.5 + (ny - 0.5) * 0.35; return [1, 0.95, 0.85, Math.exp(-((d / 0.16) ** 2))]; });

// ws: the band's width as a share of full (scaled out from the middle); hs: its height share. The ends travel with
// the band's edges.
function drawBanner(ws, hs, alpha, tailAlpha = alpha) {
  if (ws <= 0 || alpha <= 0) return;
  const half = (BAN.w / 2) * ws, bh = BAN.h * hs, top = BAN.y - bh / 2, tailH = bh * 0.8, drop = BAN.drop * hs;
  for (const side of [-1, 1]) {
    const tw = BAN.tail + BAN.tuck, cx = BAN.x + side * (half - BAN.tuck + tw / 2);
    sprite(TAILTEX, cx, top + bh - tailH / 2 + drop, side * tw, tailH, { alpha: tailAlpha });
    sprite(FOLD, BAN.x + side * (half - BAN.tuck / 2), top + bh + drop / 2, side * BAN.tuck, drop, { alpha: tailAlpha });
  }
  sprite(BAND, BAN.x, BAN.y, BAN.w * ws, bh, { alpha });
}

// ---- the timeline
// deeds: what each award paid, one entry per deed. Several deeds at once make one moment: up to three coins.
const AWARDS = [
  { at: 0.4, deeds: [1], line: 'Tithed 20 Peacebloom to the Alchemy cause.' },
  { at: 3.5, deeds: [2], line: 'Struck down Itz Shifty, marked kill on sight.', combat: [2.9, 5.3] },
  { at: 6.0, deeds: [2, 1, 2], line: 'Honoured by Mira Dawnfeather for leading the Onyxia run.', more: 'and 2 more deeds in your Chronicle' },
  { at: 9.3, deeds: [2], line: 'Made 10 Thorium Grenades for Grukka Bonesaw.', rank: 'Knight of the Force' },
];
const CAPTIONS = [[0.1, 2.9, 'An award'], [2.9, 5.6, 'An award in combat'], [5.6, 8.9, 'Several awards at once'], [8.9, 99, 'A new rank']];
const START_TOTAL = 30;
const C0 = [640, 200], S0 = 112; // the routine coin: its disc's centre (the pin it sways on) and sprite size
const R = { pop: 0.2, fan: [0.06, 0.26], glint: [0.22, 0.46], twinkle: [0.3, 0.6], labelIn: 0.1, antic: [0.62, 0.7], fly: [0.7, 1.1], stagger: 0.06 };
const FAN = [{ dx: -30, dy: 7, rot: -0.24, s: 0.84, shade: 0.8 }, { dx: 30, dy: 7, rot: 0.24, s: 0.84, shade: 0.8 }]; // coins behind the first
const Q = { at: [BC[0] - 68, BC[1] - 4], s: 0.36, pop: 0.15, hop: [0.3, 0.55] }; // combat: a small coin beside the button
const K = { // rank award phases
  lift: [0.6, 0.95], burst: 0.95, unfurl: [0.95, 1.3], kicker: [1.12, 1.27], title: [1.15, 1.4], sweep: [1.5, 2.1],
  out: [4.25, 4.4], furl: [4.32, 4.58], pulse: [4.5, 4.7], fly: [4.68, 5.1],
};
const CREST = [640, 106], CREST_S = 1.2;

// each award's coins: index 0 lands first; the last is the front coin
for (const aw of AWARDS) {
  aw.n = aw.deeds.reduce((a, b) => a + b, 0);
  const k = aw.combat || aw.rank ? 1 : Math.min(3, aw.deeds.length);
  aw.coins = Array.from({ length: k }, (_, i) => ({ fan: i < k - 1 ? FAN[i] : null }));
  // what each coin carries: one deed each, the front coin carries the rest
  aw.coins.forEach((c, i) => { c.n = i < k - 1 ? aw.deeds[i] : aw.deeds.slice(i).reduce((a, b) => a + b, 0); });
}
// the landings, in order: each ticks the count
const LANDINGS = [];
{
  let total = START_TOTAL;
  for (const aw of AWARDS) {
    aw.from = total;
    aw.coins.forEach((c, i) => {
      const t = aw.at + (aw.rank ? K.fly[1] : aw.combat ? Q.hop[1] : R.fly[1] + i * R.stagger);
      LANDINGS.push({ t, aw, from: total, to: total + c.n, first: i === 0, last: i === aw.coins.length - 1 });
      total += c.n;
    });
    aw.total = total;
  }
}
const CHIP = { hold: 3.0, fade: 0.3 };
const DUR = LANDINGS.at(-1).t + CHIP.hold + CHIP.fade + 0.3;

// the flight: a quadratic arc from `from` to the button
const arc = (from, u) => {
  const p1 = [lerp(from[0], BC[0], 0.55), Math.min(from[1], BC[1]) - 140];
  const a = (1 - u) * (1 - u), b = 2 * (1 - u) * u, c = u * u;
  return [a * from[0] + b * p1[0] + c * BC[0], a * from[1] + b * p1[1] + c * BC[1]];
};

// where coin i is: { x, y (its disc's centre), s (scale of S0), phi (spin), rot (sway), alpha, shade, flying } or null
function coinAt(aw, tau, i = aw.coins.length - 1) {
  if (tau < 0) return null;
  if (aw.combat) {
    const u = seg(tau, 0, Q.pop), sway = -0.25 * Math.exp(-tau * 7) * Math.cos(2 * Math.PI * 2.6 * tau);
    const st = { x: Q.at[0], y: Q.at[1], s: Q.s * (0.4 + 0.6 * E.outBack(u, 2.4)), phi: 0, rot: sway, alpha: clamp(0.4 + tau / 0.05), shade: 1 };
    if (tau < Q.hop[0]) return st;
    if (tau >= Q.hop[1]) return null;
    const v = seg(tau, Q.hop[0], Q.hop[1]), e = E.launch(v);
    return { ...st, x: lerp(Q.at[0], BC[0], e), y: lerp(Q.at[1], BC[1], e) - 26 * Math.sin(Math.PI * v), s: lerp(Q.s, 0.24, e), rot: 0.3 * e, flying: e };
  }
  // pop: drops in from 14 px above with an overshoot, swaying on its pin and settling; coins behind fan out
  const u = seg(tau, 0, R.pop);
  const sway = -0.3 * Math.exp(-tau * 5.5) * Math.cos(2 * Math.PI * 2.3 * tau);
  let st = { x: C0[0], y: C0[1] - 14 * (1 - E.outBack(u, 1.5)), s: 0.4 + 0.6 * E.outBack(u, 2.4), phi: 0, rot: sway, alpha: clamp(0.4 + tau / 0.05), shade: 1 };
  const fan = aw.coins[i].fan;
  if (fan) {
    const f = E.outBack(seg(tau, R.fan[0], R.fan[1]), 2);
    st = { ...st, x: st.x + fan.dx * f, y: st.y + fan.dy * f, rot: st.rot * 0.5 + fan.rot * f, s: st.s * lerp(0.9, fan.s, f), shade: lerp(0.6, fan.shade, f), alpha: st.alpha * clamp(f * 3) };
  }
  const fly = (from, fromS, fromRot, [f0, f1]) => {
    if (tau < f1) {
      const w = E.launch(seg(tau, f0, f1)), [x, y] = arc(from, w);
      return { ...st, x, y, s: lerp(fromS, 0.24, w), rot: lerp(fromRot, 0.35, w), phi: 0, shade: lerp(st.shade, 1, w), flying: w };
    }
    return null;
  };
  if (!aw.rank) {
    const f0 = R.fly[0] + i * R.stagger, f1 = R.fly[1] + i * R.stagger;
    if (tau < R.antic[0]) return st;
    // the wind-up: a dip and a squeeze, held until this coin's turn to leave
    const w = E.inOutSine(seg(tau, R.antic[0], R.antic[1]));
    const held = { ...st, y: st.y + 8 * w, s: st.s * (1 - 0.12 * w), rot: st.rot - 0.08 * w };
    if (tau < f0) return held;
    return fly([held.x, held.y], held.s, held.rot, [f0, f1]);
  }
  if (tau < K.lift[0]) return st;
  if (tau < K.fly[0]) {
    // the lift to the crest, with one full turn that lands face-on; a gentle bob; then a breath as the banner furls
    // into it: a swell, and a dip it leaves from
    const v = seg(tau, K.lift[0], K.lift[1]), e = E.outCubic(v);
    const bob = 2 * Math.sin((tau - K.lift[1]) * 2.4) * seg(tau, K.lift[1], K.lift[1] + 0.4);
    const pv = seg(tau, K.pulse[0], K.pulse[1]), breath = 0.1 * Math.sin(Math.PI * Math.min(pv / 0.6, 1)) - 0.08 * smooth(0.6, 1, pv);
    return { ...st, x: lerp(C0[0], CREST[0], e), y: lerp(C0[1], CREST[1], e) + bob, s: lerp(1, CREST_S, e) * (1 + breath), phi: 2 * Math.PI * E.inOutSine(v), rot: st.rot * (1 - v) };
  }
  return fly(CREST, CREST_S * 0.92, 0, K.fly);
}

function drawCoin(st) {
  const S = S0 * st.s, dd = (0.5 - DISC.cy) * S;
  const cx = st.x - Math.sin(st.rot) * dd, cy = st.y + Math.cos(st.rot) * dd; // the sprite's centre, hung from the pin
  const c = Math.cos(st.phi), sn = Math.sin(st.phi), T = S * 0.07, D = 2 * DISC.r * S, near = c >= 0 ? 1 : -1;
  if (Math.abs(sn) > 0.02) { // the far face and the rim, while it turns
    sprite(DISCTEX, st.x - near * (T / 2) * sn, st.y, D * Math.abs(c), D, { alpha: st.alpha });
    sprite(EDGE, st.x, st.y, T * Math.abs(sn) + 1, D * 0.98, { alpha: st.alpha });
  }
  const shade = (0.62 + 0.38 * Math.abs(c)) * st.shade;
  sprite(COIN, cx + near * (T / 2) * sn, cy, near * S * Math.abs(c), S, { alpha: st.alpha, rot: st.rot, tint: [shade, shade, shade * (near > 0 ? 1 : 0.9)] });
}
// a light sweep across the coin's disc (in the game, a flipbook drawn clipped to the disc)
function glint(st, pos, a) {
  if (a <= 0) return;
  const S = S0 * st.s, cx = st.x, cy = st.y, r = DISC.r * S * 0.93;
  for (let y = Math.floor(cy - r); y <= cy + r; y++) for (let x = Math.floor(cx - r); x <= cx + r; x++) {
    const dx = (x + 0.5 - cx) / r, dy = (y + 0.5 - cy) / r, d = Math.hypot(dx, dy);
    if (d > 1 || x < 0 || y < 0 || x >= W || y >= H) continue;
    const b = dx * 0.8 + dy * 0.6, k = a * Math.exp(-(((b - pos) / 0.2) ** 2)) * (1 - smooth(0.9, 1, d)), i = (y * W + x) * 3;
    frame[i] += 255 * k; frame[i + 1] += 240 * k; frame[i + 2] += 200 * k;
  }
}

// the wake of coin i: a short comet of soft glows along the last 0.09 s of its path, and pastel stars shed off it
function drawTrail(aw, tau, i, [f0, f1]) {
  for (let k = 1; k <= 12; k++) {
    const te = tau - k * 0.0075;
    if (te < f0 || te >= f1) continue;
    const p = coinAt(aw, te, i);
    if (!p) continue;
    const f = 1 - k / 13, z = (34 * p.s + 12) * f;
    sprite(GLOW, p.x, p.y, z, z, { add: true, alpha: 0.42 * f, tint: WARM });
  }
  for (let k = 0, te = f0 + 0.03; te < f1; k++, te += 1 / 30) {
    const age = tau - te, life = 0.16 + 0.12 * hash(k + i * 50, 11);
    if (age < 0 || age > life) continue;
    const p = coinAt(aw, te, i);
    if (!p) continue;
    const q = age / life, h = (j) => hash(k + i * 50, j), col = PASTELS[Math.floor(h(13) * 6)];
    const x = p.x + (h(1) - 0.5) * 26 + (h(3) - 0.5) * 140 * age, y = p.y + (h(5) - 0.5) * 26 + (h(4) - 0.3) * 100 * age + 160 * age * age;
    const sz = (6 + 10 * h(7)) * (0.5 + 0.5 * p.s) * (1 - q) ** 0.7;
    sprite(STAR, x, y, sz, sz, { alpha: 1 - q, tint: col, rot: h(9) * 1.5 + age * 5 });
    sprite(GLOW, x, y, sz * 2.4, sz * 2.4, { add: true, alpha: 0.3 * (1 - q), tint: col });
  }
}

// a landing at the button: flash, ring, pastel sparks; the last landing of an award also floats "+n"
function drawLanding(L, t) {
  const it = t - L.t;
  if (it < 0 || it >= 1.2) return;
  const big = L.aw.combat ? 0.75 : L.last ? 1 : 0.7;
  sprite(GLOW, BC[0], BC[1], 100 * big, 100 * big, { add: true, alpha: 1.1 * (1 - seg(it, 0, 0.4)) ** 2, tint: WARM });
  const ru = seg(it, 0, 0.36);
  if (ru < 1) sprite(RING, BC[0], BC[1], (30 + 90 * E.outCubic(ru)) * big, (30 + 90 * E.outCubic(ru)) * big, { add: true, alpha: 0.8 * (1 - ru) ** 1.5, tint: WARM });
  for (let k = 0; k < 6; k++) {
    const u = seg(it, 0, 0.38), ang = k * Math.PI / 3 + 0.3 + L.from, rr = (14 + 34 * E.outCubic(u)) * big, z = 14 * (1 - u);
    if (u < 1) sprite(TWINKLE, BC[0] + Math.cos(ang) * rr, BC[1] + Math.sin(ang) * rr, z, z, { add: true, alpha: 1 - u, tint: PASTELS[k] });
  }
  const pu = seg(it, 0, 0.9);
  if (L.last && pu < 1) word(L.aw.plusT, BC[0], BC[1] - 24 - 26 * E.outCubic(pu), { alpha: seg(it, 0, 0.06) * (1 - seg(it, 0.6, 0.9)) });
}

function drawAward(aw, t) {
  const tau = t - aw.at;
  if (tau < 0) return;
  const front = aw.coins.length - 1, st = coinAt(aw, tau, front);
  if (aw.combat) {
    if (st && !st.flying) sprite(GLOW, st.x, st.y, 70, 70, { add: true, alpha: 0.6 * Math.exp(-(((tau - 0.06) / 0.12) ** 2)) + 0.2, tint: WARM });
    if (st) drawCoin(st);
    return;
  }
  // flare behind the pop: peaks a frame after the coin shows
  if (tau < 1.0 && st && !st.flying) {
    const ga = 0.8 * Math.exp(-(((tau - 0.08) / 0.12) ** 2)) + 0.28 * seg(tau, 0, 0.15) * (1 - seg(tau, 0.5, 0.7));
    sprite(GLOW, st.x, st.y, 230, 230, { add: true, alpha: ga, tint: [1, 0.8, 0.45] });
  }
  const ru = seg(tau, 0.03, 0.28);
  if (ru > 0 && ru < 1) {
    const z = S0 * (0.8 + 0.85 * E.outCubic(ru));
    sprite(RING, C0[0], C0[1], z, z, { add: true, alpha: 0.55 * (1 - ru) ** 2, tint: [1, 0.85, 0.55] });
  }
  if (aw.rank) drawRank(aw, tau, st);
  aw.coins.forEach((c, i) => {
    drawTrail(aw, tau, i, aw.rank ? K.fly : [R.fly[0] + i * R.stagger, R.fly[1] + i * R.stagger]);
    const s = i === front ? st : coinAt(aw, tau, i);
    if (s && !s.drawn) drawCoin(s); // drawRank draws the front coin under the banner while the banner is up
  });
  if (st) {
    const g = seg(tau, R.glint[0], R.glint[1]);
    if (g > 0 && g < 1) glint(st, lerp(-1.4, 1.4, E.inOutSine(g)), 0.6 * Math.sin(Math.PI * g));
    const tw = seg(tau, R.twinkle[0], R.twinkle[1]);
    if (tw > 0 && tw < 1) {
      const S = S0 * st.s, ox = (SPARKLE_AT[0] - 0.5) * S, oy = (SPARKLE_AT[1] - DISC.cy) * S;
      const c = Math.cos(st.rot), s = Math.sin(st.rot), z = 34 * Math.sin(Math.PI * tw);
      sprite(TWINKLE, st.x + c * ox - s * oy, st.y + s * ox + c * oy, z, z, { add: true, rot: tw * 0.8, alpha: 0.95 });
    }
  }
  // "+n Favor(s)" under the coin, stamped in; "for 3 deeds" under it when several came at once
  const lin = seg(tau, R.labelIn, R.labelIn + 0.08), outAt = aw.rank ? K.lift[0] : R.antic[0], lout = seg(tau, outAt, outAt + 0.12);
  if (lin > 0 && lout < 1) {
    const sc = 1 + 0.3 * (1 - E.outBack(seg(tau, R.labelIn, R.labelIn + 0.2)));
    word(aw.labelT, C0[0], C0[1] + 98 - 6 * lout, { alpha: lin * (1 - lout), scale: sc });
    if (aw.deedsT) word(aw.deedsT, C0[0], C0[1] + 120 - 6 * lout, { alpha: seg(tau, R.labelIn + 0.08, R.labelIn + 0.18) * (1 - lout) });
  }
}

function drawRank(aw, tau, st) {
  // rays and a glow behind the crest
  const ra = 0.32 * seg(tau, 0.9, 1.3) * (1 - seg(tau, K.furl[0], K.furl[1]));
  if (ra > 0) {
    sprite(RAYS, CREST[0], CREST[1], 340, 340, { add: true, alpha: ra, rot: tau * 0.2, tint: [1, 0.82, 0.45] });
    sprite(GLOW, CREST[0], CREST[1], 220, 220, { add: true, alpha: ra * 1.2, tint: [1, 0.8, 0.45] });
  }
  // light from behind the medal, never on it: a flash as it lands at the crest, and one as it takes the banner in
  const bt = tau - K.burst, pv = seg(tau, K.pulse[0], K.pulse[1]);
  if (bt > 0 && bt < 0.35) sprite(GLOW, CREST[0], CREST[1], 230, 230, { add: true, alpha: 0.8 * (1 - seg(bt, 0, 0.35)) ** 2, tint: WARM });
  if (pv > 0 && pv < 1) sprite(GLOW, CREST[0], CREST[1], 200, 200, { add: true, alpha: 0.8 * Math.sin(Math.PI * pv), tint: WARM });
  // the band unfurls from the coin's width with its ends showing, and a little give in its height; it furls back
  // with its ends folding away first, so the band collapses alone into the coin
  let ws = 0, hs = 1, ba = 1, ta = 1;
  if (tau >= K.unfurl[0] && tau < K.furl[0]) {
    const u = seg(tau, K.unfurl[0], K.unfurl[1]);
    ws = lerp(0.16, 1, E.outBack(u, 1.2)); hs = lerp(0.7, 1, E.outBack(u, 2.2)); ba = ta = seg(u, 0, 0.2);
  } else if (tau >= K.furl[0] && tau < K.furl[1]) {
    const lin = seg(tau, K.furl[0], K.furl[1]), u = E.inCubic(lin);
    ws = lerp(1, 0.14, u); hs = lerp(1, 0.75, u); ba = 1 - seg(u, 0.55, 1); ta = ba * (1 - seg(lin, 0, 0.5));
  }
  if (ws > 0 && st && !st.flying) { drawCoin(st); st.drawn = true; }
  drawBanner(ws, hs, ba, ta);
  // pastel burst from the crest as the coin lands face-on
  if (bt > 0 && bt < 1.6) {
    for (let k = 0; k < 22; k++) {
      const life = 1.0 + 0.5 * hash(k, 1), q = bt / life;
      if (q >= 1) continue;
      // they start at the medal's rim, not its middle, so their glows never stack on its face
      const ang = -Math.PI / 2 + (hash(k, 2) - 0.5) * 3.4, sp = 170 + 190 * hash(k, 4), r0 = DISC.r * S0 * CREST_S;
      const x = CREST[0] + Math.cos(ang) * (r0 + sp * bt), y = CREST[1] + Math.sin(ang) * (r0 + sp * bt) + 360 * bt * bt;
      const sz = (10 + 9 * hash(k, 6)) * (1 - q * q), col = PASTELS[k % 6], fin = seg(bt, 0, 0.06);
      sprite(STAR, x, y, sz, sz, { alpha: fin * (1 - q * q), tint: col, rot: bt * (hash(k, 8) - 0.5) * 8 });
      sprite(GLOW, x, y, sz * 2.2, sz * 2.2, { add: true, alpha: fin * 0.3 * (1 - q), tint: col });
    }
  }
  // words
  const wa = 1 - seg(tau, K.out[0], K.out[1]);
  const ka = seg(tau, K.kicker[0], K.kicker[1]) * wa;
  word(aw.kickerT, BAN.x, BAN.y - 18, { alpha: ka });
  // thin gold rules either side of the kicker, growing outward from it
  const rl = 54 * E.outCubic(seg(tau, K.kicker[0], K.kicker[1] + 0.15));
  for (const side of [-1, 1]) {
    const inner = BAN.x + side * (aw.kickerT.w / 2 + 10);
    sprite(RULE, inner + side * rl / 2, BAN.y - 23, side * rl, 3, { alpha: ka });
  }
  const tla = seg(tau, K.title[0], K.title[0] + 0.1) * wa, tsc = 1 + 0.35 * (1 - E.outBack(seg(tau, K.title[0], K.title[1])));
  word(aw.titleT, BAN.x, BAN.y + 24, { alpha: tla, scale: tsc });
  // a light sweep across the band, once
  const su = seg(tau, K.sweep[0], K.sweep[1]);
  if (su > 0 && su < 1) {
    const x = lerp(BAN.x - BAN.w / 2 + 40, BAN.x + BAN.w / 2 - 40, E.inOutSine(su));
    sprite(SWEEP, x, BAN.y, 80, BAN.h - 4, { add: true, alpha: 0.32 * Math.sin(Math.PI * su) });
  }
  // twinkles around the banner while it holds
  if (tau > K.title[0] && tau < K.out[1]) {
    const TW = [[-280, -40, 0.0], [300, -46, 0.7], [-160, 58, 1.4], [190, 62, 2.1], [345, 22, 0.35], [-350, 10, 1.75], [-90, -60, 2.6], [110, -64, 1.1]];
    TW.forEach(([dx, dy, ph], k) => {
      const p = Math.max(0, Math.sin((tau - K.title[0]) * 3.2 + ph * 2.7)) ** 6, z = 22 * p;
      sprite(TWINKLE, BAN.x + dx, BAN.y + dy, z, z, { add: true, alpha: p * wa, tint: PASTELS[k % 6] });
    });
  }
}

// the chip under the minimap: the total, rolling up at each landing, the deed line, and a third row when there's
// more to say
const CHIP_RIGHT = 1262, CHIP_TOP = 210;
const plates = {};
function plate(w, h) {
  const key = `${w}x${h}`;
  if (!plates[key]) plates[key] = paint(w, h, (nx, ny, x, y) => {
    const r = 5, qx = Math.max(r - x, 0, x - (w - r)), qy = Math.max(r - y, 0, y - (h - r)), out = Math.hypot(qx, qy) - r;
    const inner = Math.min(x, y, w - x, h - y);
    if (out > 0) return [0, 0, 0, 0];
    if (inner < 1.6 || out > -1.6) return [0.66, 0.5, 0.24, 1];
    return [0.05, 0.04, 0.06, 0.88];
  });
  return plates[key];
}
const numT = {};
const num = (n) => (numT[n] ||= text(String(n), 20, '0xFFD36A', 1));
function drawChip(t) {
  const done = LANDINGS.filter((L) => L.t <= t);
  if (!done.length) return;
  const L = done.at(-1), aw = L.aw, since = t - L.t;
  // the chip stays up while landings keep coming; it slides in only when it was gone
  const firstOfRun = done.findLastIndex((x, i) => i === 0 || x.t - done[i - 1].t >= CHIP.hold + CHIP.fade);
  const shown = t - done[firstOfRun].t, a = E.outCubic(seg(shown, 0, 0.2)) * (1 - seg(since, CHIP.hold, CHIP.hold + CHIP.fade));
  if (a <= 0) return;
  // the line changes at an award's first landing: the old lifts out, then the new rises in
  const awFirst = LANDINGS.find((x) => x.aw === aw), lineSince = t - awFirst.t;
  const prevAw = done.indexOf(awFirst) > firstOfRun ? done[done.indexOf(awFirst) - 1].aw : null;
  const rows = aw.extraT ? 3 : 2;
  const fromN = num(L.from), toN = num(L.to), numW = Math.max(fromN.w, toN.w);
  const row1 = 20 + 7 + numW + 6 + aw.labelSmallT.w;
  const row2 = Math.max(aw.lineT.w, aw.extraT ? aw.extraT.w : 0, prevAw && lineSince < 0.25 ? prevAw.lineT.w : 0);
  const w = Math.ceil(Math.max(row1, row2) + 22), h = rows === 3 ? 80 : 62, x0 = CHIP_RIGHT - w + 14 * (1 - E.outCubic(seg(shown, 0, 0.2))), y0 = CHIP_TOP;
  sprite(plate(w, h), x0 + w / 2, y0 + h / 2, w, h, { alpha: a });
  sprite(COIN_DISC, x0 + 11 + 10, y0 + 20, 20, 20, { alpha: a });
  const nx = x0 + 11 + 20 + 7 + numW, by = y0 + 27;
  const roll = E.outCubic(seg(since, 0.02, 0.26)), flash = 1 + 0.6 * (1 - seg(since, 0.05, 0.45));
  word(fromN, nx, by - 12 * roll, { ax: 1, alpha: a * (1 - roll) });
  word(toN, nx, by + 12 * (1 - roll), { ax: 1, alpha: a * roll, tint: [flash, flash, flash] });
  word(aw.labelSmallT, nx + 6, by, { ax: 0, alpha: a });
  if (prevAw && lineSince < 0.12) {
    const o = seg(lineSince, 0, 0.12);
    word(prevAw.lineT, x0 + 11, y0 + 51 - 5 * o, { ax: 0, alpha: a * (1 - o) });
  }
  const li = prevAw ? seg(lineSince, 0.1, 0.25) : 1;
  word(aw.lineT, x0 + 11, y0 + 51 + 5 * (1 - li), { ax: 0, alpha: a * li });
  if (aw.extraT) word(aw.extraT, x0 + 11, y0 + 70, { ax: 0, alpha: a * seg(lineSince, 0.15, 0.3), tint: aw.rank ? [1, 1, 1] : [0.85, 0.85, 0.85] });
}

// the mock's combat mark: the player frame's ring goes red and pulses (the game shows its own)
function drawCombatMark(t) {
  for (const aw of AWARDS) {
    if (!aw.combat) continue;
    const [a, b] = aw.combat, k = seg(t, a, a + 0.2) * (1 - seg(t, b - 0.3, b));
    if (k <= 0) continue;
    sprite(RING, ...PORTRAIT, 84, 84, { add: true, alpha: k * (0.7 + 0.3 * Math.sin(t * 9)), tint: [1, 0.15, 0.1] });
    sprite(GLOW, ...PORTRAIT, 120, 120, { add: true, alpha: k * 0.35, tint: [1, 0.1, 0.05] });
  }
}

// ---- make the word sprites
for (const aw of AWARDS) {
  aw.labelT = text(`+${aw.n} Favor${aw.n > 1 ? 's' : ''}`, 30, '0xFFD36A', 2);
  if (aw.deeds.length > 1) aw.deedsT = text(`for ${aw.deeds.length} deeds`, 17, '0xF4EBD8', 2);
  aw.plusT = text(`+${aw.n}`, 20, '0xFFD36A', 2);
  aw.labelSmallT = text('Force Favors', 15, '0xF4EBD8', 1);
  aw.lineT = text(aw.line, 14, '0xD9D0BE', 1);
  if (aw.more) aw.extraT = text(aw.more, 13, '0xB8B0A0', 1);
  if (aw.rank) {
    aw.kickerT = text('NEW RANK', 15, '0xF4E2B8', 1);
    aw.titleT = text(aw.rank, 42, '0xFFD36A', 2);
    aw.extraT = text(`New rank: ${aw.rank}`, 14, '0xFFD36A', 1);
  }
}
const captionT = Object.fromEntries(CAPTIONS.map(([, , s]) => [s, text(s, 15, '0x9C978C', 0)]));

function draw(t) {
  frame.set(bg);
  drawCombatMark(t);
  for (const aw of AWARDS) drawAward(aw, t);
  for (const L of LANDINGS) drawLanding(L, t);
  // the minimap button, punching at each landing
  let bs = 1;
  for (const L of LANDINGS) { const it = t - L.t; if (it >= 0 && it < 1) bs += (L.aw.combat ? 0.28 : L.last ? 0.38 : 0.22) * Math.exp(-it * 11) * Math.cos(it * 24); }
  sprite(BUTTON, BC[0], BC[1], BSIZE * bs, BSIZE * bs);
  drawChip(t);
  for (const [a, b, s] of CAPTIONS) if (t >= a && t < b) word(captionT[s], 24, 700, { ax: 0, alpha: 0.9 });
}

// ---- output
const args = process.argv.slice(2), si = args.indexOf('--stills');
if (si >= 0) {
  const dir = join(here, 'stills');
  mkdirSync(dir, { recursive: true });
  for (const ts of args[si + 1].split(',')) {
    const t = Number(ts);
    draw(t);
    const rgba = Buffer.alloc(W * H * 4);
    for (let i = 0; i < W * H; i++) for (let c = 0; c < 4; c++) rgba[i * 4 + c] = c === 3 ? 255 : clamp(Math.round(frame[i * 3 + c]), 0, 255);
    writeFileSync(join(dir, `${VERSION}-${t.toFixed(2)}.png`), png(W, H, rgba));
  }
  console.log(`stills written to ${dir}`);
} else {
  const out = join(here, `favors-receive-${VERSION}.mp4`);
  const ff = spawn('ffmpeg', ['-y', '-hide_banner', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', `${W}x${H}`,
    '-r', String(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '16', '-g', '15', '-pix_fmt', 'yuv420p',
    '-movflags', '+faststart', out], { cwd: here, stdio: ['pipe', 'inherit', 'inherit'] });
  const frames = Math.round(DUR * FPS), buf = Buffer.alloc(W * H * 3);
  for (let f = 0; f < frames; f++) {
    draw(f / FPS);
    for (let i = 0; i < buf.length; i++) buf[i] = clamp(Math.round(frame[i]), 0, 255);
    if (!ff.stdin.write(buf)) await new Promise((r) => ff.stdin.once('drain', r));
  }
  ff.stdin.end();
  ff.on('close', (code) => console.log(code === 0 ? `wrote ${out} (${frames} frames, ${DUR.toFixed(2)} s)` : `ffmpeg failed: ${code}`));
}
