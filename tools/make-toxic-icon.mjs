// Draws the addon's toxic mark: addon/FantasyForce/Media/Toxic.tga, a black biohazard sign on a round acid-green
// badge (the kill-on-sight skull's family: a dark rim and a thin ring), with stink lines rising off the top and slime
// dripping from the bottom. 64x64, 32-bit TGA, drawn from shapes with tools/icon-kit.mjs.
//   node tools/make-toxic-icon.mjs                  writes the file above
//   node tools/make-toxic-icon.mjs --preview <dir>  also writes <dir>/toxic-preview.png: the mark large and at the
//                                                   sizes the game shows it (enlarged 4x so the pixels can be seen)
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { SIZE, len, segDist, render, tga, writeFile, previewSheet } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');

const CX = 32, CY = 32; // the badge's centre
const RIM = [0.03, 0.09, 0.02, 1];
const INK = [0.05, 0.11, 0.03, 1];

// Three stink lines rising off the top, wavy, the middle one tallest: [x at the bottom, top y, phase, lean].
const STINK = [[22.5, 3.5, 0.6, -0.12], [32, 0.8, 2.2, 0], [41.5, 3.5, 3.9, 0.12]];
const STINK_BOTTOM = 14;
function stinkDist(x, y) {
  let best = Infinity;
  for (const [x0, top, phase, lean] of STINK) {
    if (y < top - 3 || y > STINK_BOTTOM + 3) continue;
    // a polyline down the wave, fine enough to read as a curve
    let px, py;
    for (let t = 0; t <= 24; t++) {
      const wy = top + ((STINK_BOTTOM - top) * t) / 24;
      const wx = x0 + 2.1 * Math.sin(wy * 0.85 + phase) + lean * (STINK_BOTTOM - wy);
      if (t > 0) best = Math.min(best, segDist(x, y, px, py, wx, wy));
      px = wx; py = wy;
    }
  }
  return best;
}

// Slime drips hanging off the bottom of the badge, fat teardrops: [x, the drop's centre y, drop radius].
const DRIPS = [[25, 59.6, 3.2], [38.5, 57.8, 2.3]];
function dripDist(x, y) {
  let best = Infinity;
  for (const [dx, cy, r] of DRIPS) {
    const top = CY + 21;
    // the goo thick where it leaves the rim, pinching in, then the round drop
    const t = Math.max(0, Math.min(1, (y - top) / (cy - top)));
    const width = r * (1.25 - 0.55 * Math.sin(t * Math.PI * 0.85));
    const stem = y >= top && y <= cy ? Math.abs(x - dx) - width : Infinity;
    const drop = len(x - dx, y - cy) - r;
    best = Math.min(best, stem, drop);
  }
  return best;
}

// The biohazard sign: three crescents opening outwards, a broken ring round a hole in the middle.
const AXES = [-90, 30, 150].map((deg) => [Math.cos((deg * Math.PI) / 180), Math.sin((deg * Math.PI) / 180)]);
function biohazard(x, y) {
  const bx = x - CX, by = y - (CY + 1);
  const d = len(bx, by);
  if (d < 2.3) return false; // the hole
  // the ring, broken where it meets each crescent's axis
  if (d >= 3.4 && d <= 5.0) {
    const onAxis = AXES.some(([ax, ay]) => Math.abs(bx * ay - by * ax) < 0.9 && bx * ax + by * ay > 0);
    return !onAxis;
  }
  if (d > 5.0 && d < 6.0) return false; // a thin gap between the ring and the crescents
  return AXES.some(([ax, ay]) => len(bx - ax * 6.6, by - ay * 6.6) <= 8.0 && len(bx - ax * 9.6, by - ay * 9.6) > 5.4);
}

function sample(x, y) {
  // stink lines over everything: pale green with a dark outline
  const sd = stinkDist(x, y);
  if (sd <= 1.25) return [0.78, 1, 0.5, 1];
  if (sd <= 2.5) return RIM;
  const d = len(x - CX, y - CY);
  // slime drips: the badge's green, a little darker, with a dark outline
  const dd = dripDist(x, y);
  if (d > 24 && dd <= 0) {
    const shine = len(x - (DRIPS[0][0] - 1.1), y - (DRIPS[0][1] - 1.1)) < 1.0;
    return shine ? [0.85, 1, 0.6, 1] : [0.36, 0.8, 0.08, 1];
  }
  if (d > 24 && dd <= 1.3) return RIM;
  if (d > 27) return [0, 0, 0, 0];
  if (d > 25) return RIM; // dark rim
  if (d > 23.5) return [0.86, 0.95, 0.3, 1]; // thin sickly-yellow ring
  if (biohazard(x, y)) return INK;
  // a few bubbles rising in the slime, low down
  for (const [bx, by, r] of [[17, 40, 2.2], [46, 43, 1.6], [42, 15, 1.3], [20, 22, 1.1], [33, 50, 1.4]]) {
    const b = len(x - bx, y - by);
    if (b <= r) return b > r - 0.8 ? [0.72, 1, 0.42, 1] : [0.5, 0.92, 0.2, 1];
  }
  // acid green, glowing at the centre-top, darker towards the rim
  const glow = Math.max(0, 1 - len(x - 28, y - 24) / 30);
  return [0.18 + 0.4 * glow, 0.5 + 0.45 * glow, 0.04 + 0.1 * glow, 1];
}

writeFile(join(media, 'Toxic.tga'), tga(render(SIZE, sample)));

const previewAt = process.argv.indexOf('--preview');
if (previewAt > 0 && process.argv[previewAt + 1]) previewSheet([sample], process.argv[previewAt + 1], 'toxic-preview.png');
