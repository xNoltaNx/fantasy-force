// Draws the textures of the Force Favors receive moment and rank banner (FavorsFx.lua) into
// addon/FantasyForce/Media: the coin at 256, its far face and rim, the glows, ring, twinkle, star, rays and glint
// flipbook, and the banner's band, ends, folds, sweep and rules. Each is what the approved mock drew
// (docs/design/favors/receive-mock.mjs, by the same names), as power-of-two 32-bit TGAs; a picture smaller than
// its file sits in its top left (the addon's texture coordinates crop to it). Drawn with tools/icon-kit.mjs.
//   node tools/make-favor-fx.mjs                  writes the files above
//   node tools/make-favor-fx.mjs --preview <dir>  also writes <dir>/favor-fx-preview.png: each texture on the game's
//                                                 dark grey, white ones tinted gold so they can be seen
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { paint, render, tga, png, writeFile } from './icon-kit.mjs';
import { sample as coin } from './make-favor-icon.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');

const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const smooth = (a, b, x) => { const u = clamp((x - a) / (b - a)); return u * u * (3 - 2 * u); };
const rgb = (c) => c.map((v) => v / 255);

// A picture w x h placed in the top left of a clear W x H file; the clear part takes the picture's nearest edge
// colour, so filtering at its edge brings no black in.
function place(W, H, pic, w, h) {
  const out = Buffer.alloc(W * H * 4);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const sx = Math.min(x, w - 1), sy = Math.min(y, h - 1), s = (sy * w + sx) * 4, d = (y * W + x) * 4;
    out[d] = pic[s]; out[d + 1] = pic[s + 1]; out[d + 2] = pic[s + 2];
    out[d + 3] = x < w && y < h ? pic[s + 3] : 0;
  }
  return out;
}

// ---- the coin and its turn
const FAVOR = render(256, coin);
const DISC = paint(128, 128, (nx, ny) => {
  const d = Math.hypot(nx - 0.5, ny - 0.5) * 2;
  return [0.55, 0.34, 0.08, 1 - smooth(0.96, 1, d)];
});
const EDGE = paint(16, 128, (nx, ny) => {
  const across = Math.abs(nx - 0.5) * 2, mill = 0.85 + 0.15 * Math.cos(ny * 128 * 0.9);
  const c = mix([1, 0.86, 0.45], [0.6, 0.38, 0.1], across).map((v) => v * mill);
  return [...c, 1 - smooth(0.97, 1, Math.abs(ny - 0.5) * 2)];
});

// ---- light: drawn white (tinted in the game), added
const GLOW = paint(128, 128, (nx, ny) => {
  const r = Math.hypot(nx - 0.5, ny - 0.5) * 2;
  return [1, 1, 1, Math.exp(-r * r * 4.5) * (1 - smooth(0.9, 1, r))];
});
const RING = paint(256, 256, (nx, ny) => {
  const r = Math.hypot(nx - 0.5, ny - 0.5) * 2;
  return [1, 1, 1, Math.exp(-(((r - 0.84) / 0.06) ** 2))];
});
const TWINKLE = paint(64, 64, (nx, ny) => {
  const x = nx * 2 - 1, y = ny * 2 - 1, r = Math.hypot(x, y);
  const a = Math.exp(-r * r * 30) + Math.exp(-y * y * 600) * (1 - Math.abs(x)) ** 2 + Math.exp(-x * x * 600) * (1 - Math.abs(y)) ** 2;
  return [1, 1, 1, clamp(a)];
});
// a solid four-point star like the logo's sparkles (blended, tinted pastel)
const STAR = paint(64, 64, (nx, ny) => {
  const x = Math.abs(nx * 2 - 1), y = Math.abs(ny * 2 - 1), s = 1 - (Math.sqrt(x) + Math.sqrt(y));
  return [1, 1, 1, smooth(-0.04, 0.04, s)];
});
const RAYS = paint(256, 256, (nx, ny) => {
  const x = nx * 2 - 1, y = ny * 2 - 1, r = Math.hypot(x, y), th = Math.atan2(y, x);
  const ray = (0.5 + 0.5 * Math.cos(th * 14)) ** 5;
  return [1, 1, 1, ray * (1 - smooth(0.2, 1, r)) * smooth(0.05, 0.25, r)];
});
// the glint: 8 frames of 128 (4 across, 2 down), a diagonal band of light crossing the coin's disc, clipped to it
const GLINT = paint(512, 256, (nx, ny) => {
  const col = Math.min(3, Math.floor(nx * 4)), row = Math.min(1, Math.floor(ny * 2)), k = row * 4 + col;
  const pos = -1.4 + 2.8 * k / 7;
  const dx = (nx * 4 - col) * 2 - 1, dy = (ny * 2 - row) * 2 - 1, d = Math.hypot(dx, dy);
  const b = dx * 0.8 + dy * 0.6;
  const a = d > 1 ? 0 : Math.exp(-(((b - pos) / 0.2) ** 2)) * (1 - smooth(0.9, 1, d));
  return [1, 240 / 255, 200 / 255, a];
});

// ---- the banner: the band (front), a swallowtail end (mirrored for the left), the fold under its corner
const BAN = { w: 600, h: 112, tail: 74, tuck: 24, drop: 18 };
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
  return [...rgb(c), 1];
}, 3);
const TW = BAN.tail + BAN.tuck, TH = Math.round(BAN.h * 0.8);
const END = paint(TW, TH, (nx, ny, x, y) => {
  const th = BAN.h * 0.8, notch = 28 * (1 - Math.abs(ny - 0.5) * 2);
  let c = mix([120, 18, 28], [70, 8, 14], ny);
  if (x > TW - notch) return [...rgb([36, 5, 9]), 0];
  const fromEdge = Math.min(y, th - y);
  if (fromEdge > 6 && fromEdge < 8.5) c = mix(TRIM, [120, 80, 30], 0.35);
  if (fromEdge < 2 || x > TW - notch - 1.5) c = [36, 5, 9];
  return [...rgb(c), 1];
}, 3);
const FOLD = paint(BAN.tuck, BAN.drop, (nx, ny) => [0.16, 0.02, 0.04, ny >= nx ? 1 : 0], 3);
// a soft diagonal streak of light for the band (drawn 80 x 108 px; its shape is in the picture's own units)
const SWEEP = paint(128, 128, (nx, ny) => {
  const d = nx - 0.5 + (ny - 0.5) * 0.35;
  return [1, 0.95, 0.85, Math.exp(-((d / 0.16) ** 2))];
});
// a thin gold rule fading toward its outer end (drawn mirrored for the left side)
const RULE = paint(64, 8, (nx, ny) => [0.93, 0.75, 0.38, (1 - smooth(0.35, 1, nx)) * (1 - smooth(0.25, 0.5, Math.abs(ny - 0.5)))], 4);

const FILES = [
  ['Favor256', FAVOR, 256, 256],
  ['FavorDisc', DISC, 128, 128],
  ['FavorEdge', EDGE, 16, 128],
  ['FavorGlow', GLOW, 128, 128, true],
  ['FavorRing', RING, 256, 256, true],
  ['FavorTwinkle', TWINKLE, 64, 64, true],
  ['FavorStar', STAR, 64, 64, true],
  ['FavorRays', RAYS, 256, 256, true],
  ['FavorGlint', GLINT, 512, 256, true],
  ['FavorBanner', place(1024, 128, BAND, BAN.w, BAN.h), 1024, 128],
  ['FavorBannerEnd', place(128, 128, END, TW, TH), 128, 128],
  ['FavorBannerFold', place(32, 32, FOLD, BAN.tuck, BAN.drop), 32, 32],
  ['FavorSweep', SWEEP, 128, 128, true],
  ['FavorRule', RULE, 64, 8],
];

for (const [name, px, w, h] of FILES) writeFile(join(media, `${name}.tga`), tga(px, w, h));

// The preview: every texture in a column on the game's dark grey; light (drawn white) shown in gold.
const args = process.argv.slice(2), pv = args.indexOf('--preview');
if (pv >= 0) {
  const GAP = 16, W = 1024 + 2 * GAP, H = FILES.reduce((n, f) => n + f[3] + GAP, GAP);
  const sheet = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) sheet.set([38, 36, 34, 255], i * 4);
  let oy = GAP;
  for (const [, px, w, h, light] of FILES) {
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const s = (y * w + x) * 4, d = ((oy + y) * W + GAP + x) * 4, a = px[s + 3] / 255;
      const tint = light ? [1, 0.84, 0.52] : [1, 1, 1];
      for (let c = 0; c < 3; c++) {
        const v = px[s + c] * tint[c];
        sheet[d + c] = Math.round(light ? Math.min(255, sheet[d + c] + v * a) : v * a + sheet[d + c] * (1 - a));
      }
    }
    oy += h + GAP;
  }
  writeFile(join(args[pv + 1], 'favor-fx-preview.png'), png(W, H, sheet));
}
