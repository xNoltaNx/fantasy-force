// Draws the guild currency's coin, a Force Favor: addon/FantasyForce/Media/Favor.tga. A gold coin with a pink heart
// in the middle wearing the guild's golden unicorn horn (the kitty's, from the logo), hung on two pink ribbon tails,
// the way a knight wore a lady's favor, with a sparkle. A placeholder until the art pass.
// 64x64, 32-bit TGA, drawn from shapes with tools/icon-kit.mjs.
//   node tools/make-favor-icon.mjs                     writes the file above
//   node tools/make-favor-icon.mjs --preview <dir>     also writes <dir>/favor-preview.png: the coin large and at the
//                                                      sizes the game shows it (enlarged 4x so the pixels can be seen)
//   node tools/make-favor-icon.mjs --png <size> <file> also writes the coin at <size> px as a PNG
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { len, segDist, tri, render, tga, png, writeFile, previewSheet } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');

const clamp01 = (t) => Math.max(0, Math.min(1, t));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * clamp01(t));

const CX = 32, CY = 28.5, R = 20.5; // the coin
const OUTLINE = [0.2, 0.11, 0.05, 1];

const GOLD_LIGHT = [1, 0.9, 0.5, 1], GOLD_DARK = [0.85, 0.58, 0.15, 1];
const RIM_LIGHT = [0.93, 0.7, 0.24, 1], RIM_DARK = [0.62, 0.38, 0.08, 1];
const PINK = [0.95, 0.42, 0.64, 1], PINK_LIGHT = [1, 0.74, 0.85, 1], PINK_DARK = [0.62, 0.17, 0.37, 1];
const RIBBON = [0.94, 0.46, 0.66, 1], RIBBON_DARK = [0.7, 0.22, 0.44, 1];
const HORN = [1, 0.95, 0.74, 1], HORN_BAND = [0.96, 0.73, 0.3, 1], HORN_EDGE = [0.58, 0.36, 0.08, 1];
const SPARKLE = [1, 0.98, 0.86, 1];

// The heart: (u^2 + v^2 - 1)^3 - u^2 v^3 <= 0, centred under the horn.
const HX = 32, HY = 31.5, HS = 8.2;
const heartF = (x, y, grow = 0) => {
  const s = HS + grow, u = (x - HX) / s, v = (HY - y) / s;
  const q = u * u + v * v - 1;
  return q * q * q - u * u * v * v * v;
};
const inHeart = (x, y, grow = 0) => heartF(x, y, grow) <= 0;

// The horn rises out of the heart's cleft, leaning a little right, with a spiral of bands.
const HORN_BASE_L = [27.9, 25], HORN_BASE_R = [35.1, 25], HORN_TIP = [35.4, 8.6];
// the horn's axis, base middle to tip, for its spiral bands
const HA = [(HORN_BASE_L[0] + HORN_BASE_R[0]) / 2, HORN_BASE_L[1]];
const HL = len(HORN_TIP[0] - HA[0], HORN_TIP[1] - HA[1]);
const HU = [(HORN_TIP[0] - HA[0]) / HL, (HORN_TIP[1] - HA[1]) / HL];
const hornBand = (x, y) => {
  const along = (x - HA[0]) * HU[0] + (y - HA[1]) * HU[1];
  const across = -(x - HA[0]) * HU[1] + (y - HA[1]) * HU[0];
  return ((along + across * 0.75) / 2.9 % 2 + 2) % 2 < 1;
};
const inHorn = (x, y, grow = 0) => {
  if (tri(x, y, HORN_BASE_L, HORN_BASE_R, HORN_TIP)) return true;
  if (!grow) return false;
  return segDist(x, y, ...HORN_BASE_L, ...HORN_TIP) <= grow || segDist(x, y, ...HORN_BASE_R, ...HORN_TIP) <= grow
    || segDist(x, y, ...HORN_BASE_L, ...HORN_BASE_R) <= grow;
};

// Two ribbon tails from behind the coin's bottom, each ending in a V notch.
const TAILS = [[[27, 40], [17.5, 60]], [[37, 40], [46.5, 60]]];
const TAIL_W = 3.4;
function inTail(x, y, grow = 0) {
  for (const [[ax, ay], [bx, by]] of TAILS) {
    if (segDist(x, y, ax, ay, bx, by) > TAIL_W + grow) continue;
    // the V notch: cut a triangle into the end
    const dx = bx - ax, dy = by - ay, l = len(dx, dy), ux = dx / l, uy = dy / l;
    const along = (x - ax) * ux + (y - ay) * uy, across = Math.abs(-(x - ax) * uy + (y - ay) * ux);
    if (along > l - 4.2 + across * 1.1 - grow) continue;
    if (along > l + grow) continue;
    return { shade: across / (TAIL_W + grow) };
  }
  return null;
}

// A four-point sparkle.
const SPX = 50, SPY = 11, SPR = 6;
const inSparkle = (x, y) => Math.sqrt(Math.abs(x - SPX)) + Math.sqrt(Math.abs(y - SPY)) <= Math.sqrt(SPR);
const nearSparkle = (x, y) => Math.sqrt(Math.abs(x - SPX)) + Math.sqrt(Math.abs(y - SPY)) <= Math.sqrt(SPR) + 0.45;

// The paw from the guild's tabard: four toes in an arc over a wide pad with three soft lobes along its bottom.
const PX = 32, PY = 28.5;
const TOES = [[-10.4, -2.6, 2.4, 3.2, -0.5], [-4.1, -8.6, 2.6, 3.4, -0.15], [4.1, -8.6, 2.6, 3.4, 0.15], [10.4, -2.6, 2.4, 3.2, 0.5]];
function pawDist(x, y) {
  // < 0 inside, in pixels (roughly)
  let best = Infinity;
  for (const [dx, dy, rx, ry, rot] of TOES) {
    const ux = x - (PX + dx), uy = y - (PY + dy), c = Math.cos(rot), s = Math.sin(rot);
    const lx = ux * c + uy * s, ly = -ux * s + uy * c;
    best = Math.min(best, (len(lx / rx, ly / ry) - 1) * Math.min(rx, ry));
  }
  // the pad: a middle lobe and two lower side lobes, blended into one soft shape
  const lobe = (cx, cy, rx, ry) => (len((x - cx) / rx, (y - cy) / ry) - 1) * Math.min(rx, ry);
  const a = lobe(PX, PY + 4.6, 6.4, 5.4), b = lobe(PX - 4.6, PY + 7.2, 4.6, 4.2), c = lobe(PX + 4.6, PY + 7.2, 4.6, 4.2);
  const k = 2.2, h = Math.exp(-a / k * 2) + Math.exp(-b / k * 2) + Math.exp(-c / k * 2);
  return Math.min(best, -Math.log(h) * k / 2);
}

const PAW = [0.62, 0.1, 0.12, 1], PAW_LIGHT = [0.85, 0.24, 0.22, 1], PAW_EDGE = [0.36, 0.05, 0.07, 1];
const RIBBON_RED = [0.72, 0.1, 0.13, 1], RIBBON_RED_DARK = [0.42, 0.04, 0.07, 1], RIBBON_GOLD = [0.95, 0.66, 0.2, 1];

// style: 'heart' (the first try: a pink heart wearing the unicorn horn) or 'paw' (the tabard's paw, crimson)
export const STYLE = { emblem: 'paw' };

export function sample(x, y) {
  const d = len(x - CX, y - CY);
  if (inSparkle(x, y)) return SPARKLE;
  if (nearSparkle(x, y) && d > R + 1) return OUTLINE;
  if (STYLE.emblem === 'paw') {
    const p = pawDist(x, y);
    if (p <= 0) {
      // lit from the top left: lighter near each shape's upper-left
      return mix(PAW_LIGHT, PAW, clamp01((x - PX + y - PY + 18) / 30));
    }
    if (p <= 1.0) return PAW_EDGE;
  } else {
    // the horn over the heart over the coin
    if (inHorn(x, y)) return hornBand(x, y) ? HORN : HORN_BAND;
    if (inHorn(x, y, 0.9)) return HORN_EDGE;
    if (inHeart(x, y)) {
      const hl = len(x - (HX - 3.6), y - (HY - 3.2));
      if (hl < 2.6) return PINK_LIGHT;
      return mix(PINK, PINK_DARK, (y - HY) / 14 + (x - HX) / 30);
    }
    if (inHeart(x, y, 1.0)) return PINK_DARK;
  }
  if (d <= R) {
    if (d > R - 2.4) return mix(RIM_LIGHT, RIM_DARK, ((x - CX) + (y - CY)) / (2 * R) + 0.5);
    if (Math.abs(d - (R - 4.2)) < 0.55) return mix(RIM_LIGHT, RIM_DARK, ((x - CX) + (y - CY)) / (2 * R) + 0.6);
    const hl = len(x - (CX - 7), y - (CY - 8)) / (R * 1.5);
    return mix(GOLD_LIGHT, GOLD_DARK, hl);
  }
  if (d <= R + 1.2) return OUTLINE;
  const tail = inTail(x, y);
  if (tail && STYLE.emblem === 'paw') {
    // the tabard's crimson with its gold stripe down the middle
    if (tail.shade < 0.28) return RIBBON_GOLD;
    return mix(RIBBON_RED, RIBBON_RED_DARK, (tail.shade - 0.28) * 1.2);
  }
  if (tail) return mix(RIBBON, RIBBON_DARK, tail.shade * 0.9);
  if (inTail(x, y, 1.1)) return OUTLINE;
  return [0, 0, 0, 0];
}

const isMain = process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1];
if (isMain) {
  writeFile(join(media, 'Favor.tga'), tga(render(64, sample)));
  const args = process.argv.slice(2);
  const pv = args.indexOf('--preview');
  if (pv >= 0) previewSheet([sample], args[pv + 1], 'favor-preview.png');
  const pn = args.indexOf('--png');
  if (pn >= 0) {
    const size = Number(args[pn + 1]);
    writeFile(args[pn + 2], png(size, size, render(size, sample)));
  }
}
