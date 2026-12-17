// Draws the RP wheel's two textures (RpWheel.lua):
//   addon/FantasyForce/Media/RpRing.tga  the gold ring round every round button (the Fantasy Force icon and each
//                                        situation): a bevelled gold band in the game's minimap-button colours, a dark
//                                        rim outside and a dark line inside, the middle clear for the icon under it
//   addon/FantasyForce/Media/RpDisc.tga  a soft white disc, tinted in game: the dark backing behind the open wheel
//                                        and the warm glow behind a button under the mouse
// 128x128, 32-bit TGA (what the game reads), supersampled.
//   node tools/make-rp-wheel-art.mjs                  writes the files above
//   node tools/make-rp-wheel-art.mjs --preview <dir>  also writes <dir>/rp-wheel-art.png: both on the game's dark grey
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { paint, tga, png, writeFile } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');
const N = 128;

// The ring's radii as fractions of its outer radius. RpWheel.lua's ICON_FRAC (the icon under it, as a fraction of the
// button's width) is chosen so the icon's square corners stay under the opaque band: its half side reaches past HOLE,
// its half diagonal stays inside RIM_OUT.
export const RING = { HOLE: 0.66, LINE: 0.7, BAND_OUT: 0.93, RIM_OUT: 0.995 };

const clamp01 = (v) => Math.max(0, Math.min(1, v));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const smooth = (a, b, x) => { const u = clamp01((x - a) / (b - a)); return u * u * (3 - 2 * u); };
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);

const GOLD_LIGHT = hex('#fff0b8'), GOLD = hex('#d9b25a'), GOLD_DARK = hex('#7a5a22'), GOLD_DEEP = hex('#4a3410');
const RIM = hex('#120d05'), LINE = hex('#2a1e08');

function ring(nx, ny) {
  const x = nx * 2 - 1, y = ny * 2 - 1, d = Math.hypot(x, y);
  if (d < RING.HOLE || d > RING.RIM_OUT) return [0, 0, 0, 0];
  if (d < RING.LINE) return [...LINE, 1];
  if (d > RING.BAND_OUT) return [...RIM, 1];
  // the band: lit from the top left, a rounded bevel across its width
  const across = (d - RING.LINE) / (RING.BAND_OUT - RING.LINE); // 0 inner edge .. 1 outer edge
  const light = clamp01(0.5 - (x + y) * 0.35); // top left bright, bottom right dark
  const bevel = Math.sin(across * Math.PI); // brightest in the band's middle
  let c = mix(GOLD_DEEP, GOLD_DARK, smooth(0, 0.35, light));
  c = mix(c, GOLD, smooth(0.25, 0.7, light));
  c = mix(c, GOLD_LIGHT, smooth(0.6, 1, light) * 0.85);
  c = mix(c, GOLD_LIGHT, bevel * 0.25 * light);
  c = mix(c, GOLD_DEEP, (1 - bevel) * 0.35);
  return [...c, 1];
}

function disc(nx, ny) {
  const d = Math.hypot(nx * 2 - 1, ny * 2 - 1);
  return [1, 1, 1, 1 - smooth(0.62, 0.99, d)];
}

const ringPx = paint(N, N, ring, 4);
const discPx = paint(N, N, disc, 4);
writeFile(join(media, 'RpRing.tga'), tga(ringPx, N, N));
writeFile(join(media, 'RpDisc.tga'), tga(discPx, N, N));

const at = process.argv.indexOf('--preview');
if (at > 0 && process.argv[at + 1]) {
  // both on the game's dark grey, the disc tinted as the wheel's backing (black, 45%)
  const W = N * 2 + 48, H = N + 32, out = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) out.set([38, 36, 34, 255], i * 4);
  const put = (px, ox, tint) => {
    for (let y = 0; y < N; y++) {
      for (let x = 0; x < N; x++) {
        const s = (y * N + x) * 4, d = ((16 + y) * W + ox + x) * 4, a = (px[s + 3] / 255) * (tint ? tint[3] : 1);
        for (let c = 0; c < 3; c++) out[d + c] = Math.round((tint ? tint[c] * 255 : px[s + c]) * a + out[d + c] * (1 - a));
      }
    }
  };
  put(ringPx, 16);
  put(discPx, N + 32, [0, 0, 0, 0.45]);
  writeFile(join(process.argv[at + 1], 'rp-wheel-art.png'), png(W, H, out));
}
