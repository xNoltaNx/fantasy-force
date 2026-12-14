// Draws the addon's GOATED mark: addon/FantasyForce/Media/Goat.tga, a golden goat head with curled horns on a round
// deep-blue badge (the kill-on-sight skull's family: a dark rim and a thin ring). 64x64, 32-bit TGA, drawn from
// shapes with tools/icon-kit.mjs.
//   node tools/make-goat-icon.mjs                  writes the file above
//   node tools/make-goat-icon.mjs --preview <dir>  also writes <dir>/goat-preview.png: the mark large and at the
//                                                  sizes the game shows it (enlarged 4x), with the kill-on-sight
//                                                  and toxic marks on the rows below to compare
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { SIZE, len, ellipse, tri, segDist, render, tga, writeFile, previewSheet } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');

const CX = 32, CY = 32; // the badge's centre
const RIM = [0.09, 0.05, 0.02, 1];
const LINE = [0.16, 0.08, 0.01, 1]; // the head's outline

const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, 1];
const clamp = (t) => Math.max(0, Math.min(1, t));

// ---- the right horn (the left is its mirror): a thick curl from the brow, up, out, down and back in, tapering
const KNOTS = [[36.5, 22], [39.5, 15], [45, 10.6], [51.5, 10.8], [56, 15.5], [57.2, 22.5], [54.5, 28.5], [49.5, 30.5],
  [46, 28], [46, 24.2], [48.6, 22.4]];
const KNOT_W = [4.6, 4.5, 4.3, 4.0, 3.7, 3.3, 2.8, 2.3, 1.8, 1.4, 0.9];
// a smooth curve through the knots (Catmull-Rom), the width running evenly between them
const HORN = [], HORN_W = [];
for (let i = 0; i < KNOTS.length - 1; i++) {
  const p = [KNOTS[Math.max(0, i - 1)], KNOTS[i], KNOTS[i + 1], KNOTS[Math.min(KNOTS.length - 1, i + 2)]];
  for (let s = 0; s < 5; s++) {
    const t = s / 5;
    HORN.push([0, 1].map((c) => 0.5 * (2 * p[1][c] + (p[2][c] - p[0][c]) * t
      + (2 * p[0][c] - 5 * p[1][c] + 4 * p[2][c] - p[3][c]) * t * t + (3 * (p[1][c] - p[2][c]) + p[3][c] - p[0][c]) * t * t * t)));
    HORN_W.push(KNOT_W[i] + (KNOT_W[i + 1] - KNOT_W[i]) * t);
  }
}
HORN.push(KNOTS[KNOTS.length - 1]);
HORN_W.push(KNOT_W[KNOT_W.length - 1]);

// how deep inside the horn (x, y) is (positive inside), and how far along it (0 at the brow, 1 at the tip)
function horn(x, y) {
  let best = -Infinity, along = 0;
  for (let i = 0; i < HORN.length - 1; i++) {
    const [ax, ay] = HORN[i], [bx, by] = HORN[i + 1];
    const dx = bx - ax, dy = by - ay;
    const t = clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy));
    const d = HORN_W[i] + (HORN_W[i + 1] - HORN_W[i]) * t - segDist(x, y, ax, ay, bx, by);
    if (d > best) { best = d; along = (i + t) / (HORN.length - 1); }
  }
  return { depth: best, along };
}

// ---- the face: wide at the brow, narrowing to a rounded muzzle
function face(x, y) {
  const ax = Math.abs(x - CX);
  if (ellipse(x, y, CX, 29, 10.5, 9.5)) return true; // the crown
  if (y >= 29 && y <= 46) {
    const t = (y - 29) / 17;
    if (ax <= 10.5 - 4.6 * t) return true;
  }
  return ellipse(x, y, CX, 45.5, 7, 5.6); // the muzzle
}
// ears: long leaves out to the sides
const ear = (x, y) => {
  const mx = CX + Math.abs(x - CX);
  return tri(mx, y, [40, 28], [53, 36.5], [40, 35.5]) || ellipse(mx, y, 44, 33.3, 5.2, 3.1);
};
// the beard: three points under the chin
const beard = (x, y) => tri(x, y, [26.5, 47], [37.5, 47], [32, 59]) || tri(x, y, [26.5, 46], [32, 49], [27.5, 55])
  || tri(x, y, [37.5, 46], [32, 49], [36.5, 55]);

const solid = (x, y) => {
  const mx = CX + Math.abs(x - CX);
  return face(x, y) || ear(x, y) || beard(x, y) || horn(mx, y).depth >= 0;
};

function head(x, y) {
  const mx = CX + Math.abs(x - CX); // mirrored onto the right side
  const side = Math.abs(x - CX);
  const h = horn(mx, y);
  if (face(x, y)) {
    // eyes: amber-white almonds with the goat's flat pupil
    if (ellipse(mx, y, 37.6, 32, 3.4, 2.7)) {
      if (ellipse(mx, y, 37.6, 32, 2.4, 0.9)) return LINE;
      return [1, 0.97, 0.78, 1];
    }
    // a heavy brow over each eye
    if (segDist(mx, y, 34.6, 27.6, 41.4, 28.4) <= 0.8) return LINE;
    // nostrils and mouth
    if (ellipse(mx, y, 34.6, 44.8, 1.5, 1.1)) return LINE;
    if (segDist(mx, y, 32, 47, 32, 49.2) <= 0.6 || segDist(mx, y, 32, 49.2, 35, 49.8) <= 0.6) return LINE;
    // the muzzle paler, the blaze down the middle bright
    const gold = mix([1, 0.84, 0.25], [0.83, 0.55, 0.07], clamp((side - 2) / 9));
    if (ellipse(x, y, CX, 46, 6.2, 4.6)) return mix(gold, [1, 0.94, 0.6], 0.6);
    const shine = clamp(1 - len(x - 28.5, y - 25) / 9);
    return mix(gold, [1, 0.96, 0.66], shine * 0.8);
  }
  if (h.depth >= 0) {
    // ridged, pale gold at the brow deepening to the tip, lit along the middle
    const ridge = h.along > 0.08 && h.along < 0.86 && (h.along * 9.5) % 1 < 0.2;
    const base = mix([1, 0.93, 0.62], [0.9, 0.62, 0.14], h.along);
    if (ridge) return mix(base, [0.45, 0.25, 0.02], 0.55);
    return mix(mix(base, [0.6, 0.38, 0.04], 0.45), base, clamp(h.depth / 2));
  }
  if (ear(x, y)) {
    return ellipse(mx, y, 45, 33.6, 3.6, 1.4) ? [0.62, 0.36, 0.05, 1] : mix([0.98, 0.76, 0.18], [0.76, 0.5, 0.06], clamp((y - 29) / 9));
  }
  // beard: strands
  const strand = segDist(x, y, 30.3, 51, 31.2, 56) <= 0.45 || segDist(x, y, 34, 51, 32.8, 56) <= 0.45;
  return strand ? [0.55, 0.33, 0.02, 1] : mix([0.99, 0.8, 0.22], [0.78, 0.52, 0.06], clamp((y - 48) / 10));
}

function sample(x, y) {
  const d = len(x - CX, y - CY);
  if (solid(x, y)) {
    // where a horn meets the brow, a dark line keeps them apart
    const h = horn(CX + Math.abs(x - CX), y);
    if (face(x, y) && h.depth < 0 && h.depth >= -1.1 && y < 27) return LINE;
    return head(x, y);
  }
  // the head's dark outline, over badge and ring alike
  for (let a = 0; a < 16; a++) {
    if (solid(x + 1.35 * Math.cos((a * Math.PI) / 8), y + 1.35 * Math.sin((a * Math.PI) / 8))) return LINE;
  }
  if (d > 30) return [0, 0, 0, 0];
  if (d > 27.8) return RIM; // dark rim
  if (d > 25.8) return mix([1, 0.9, 0.45], [0.72, 0.48, 0.06], clamp((y - 8) / 48)); // gold ring
  if (d > 24.8) return RIM;
  // deep blue, a glow behind the head, so the gold stands out
  const glow = clamp(1 - len(x - 32, y - 28) / 30);
  return [0.05 + 0.1 * glow, 0.09 + 0.22 * glow, 0.22 + 0.4 * glow, 1];
}

writeFile(join(media, 'Goat.tga'), tga(render(SIZE, sample)));

// another mark as it is in Media (tga's layout: BGRA, rows bottom-up), for the preview's family rows
function drawn(name) {
  const data = readFileSync(join(media, name)).subarray(18);
  return (x, y) => {
    const i = ((SIZE - 1 - Math.floor(y)) * SIZE + Math.floor(x)) * 4;
    return [data[i + 2] / 255, data[i + 1] / 255, data[i] / 255, data[i + 3] / 255];
  };
}

const previewAt = process.argv.indexOf('--preview');
if (previewAt > 0 && process.argv[previewAt + 1]) {
  previewSheet([sample, drawn('Kos.tga'), drawn('Toxic.tga')], process.argv[previewAt + 1], 'goat-preview.png');
}
