// Draws the RP wheel's five textures (RpWheel.lua, RpPieRing.lua):
//   addon/FantasyForce/Media/RpRing.tga       the gold ring round every round button (the Fantasy Force icon and each
//                                             situation): a bevelled gold band in the game's minimap-button colours, a
//                                             dark rim outside and a dark line inside, the middle clear for the icon
//   addon/FantasyForce/Media/RpDisc.tga       a soft white disc, tinted in game: the dark backing behind the open wheel
//                                             and the warm glow behind a button under the mouse
//   addon/FantasyForce/Media/RpBubble.tga     the nested choices' bubble: a soft dark disc, a thin gold rim in the
//                                             ring's gold, a soft shadow outside it (256x256)
//   addon/FantasyForce/Media/RpChip.tga       the tapped pie's Say/Group pill: 3-slice horizontal capsule (128x64), the
//                                             bubble's dark interior, thin bevelled gold rim and soft outer shadow
//   addon/FantasyForce/Media/RpChipIcons.tga  two 64x64 monochrome glyphs (128x64), tinted in game by chat colour: left
//                                             half speech bubble (Say), right half two-person group (Party/Raid/Group)
// Power-of-two 32-bit TGAs (what the game reads), supersampled.
//   node tools/make-rp-wheel-art.mjs                  writes the files above
//   node tools/make-rp-wheel-art.mjs --preview <dir>  also writes <dir>/rp-wheel-art.png on the game's dark grey
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { paint, tga, png, writeFile, ellipse, roundRect, tri } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');
const N = 128;

// The ring's radii as fractions of the texture's half width; past RIM_OUT a soft shadow to its edge, as the bubble's and
// the pill's, so the circle never meets the texture's edge. RpWheel.lua's ICON_FRAC (the icon under it, as a fraction of
// the button's width) is chosen so the icon's square corners stay under the opaque band: its half side reaches past
// HOLE, its half diagonal stays inside RIM_OUT.
export const RING = { HOLE: 0.64, LINE: 0.68, BAND_OUT: 0.885, RIM_OUT: 0.945 };
// Half the width each of its edges eases over: about a texel, so it stays smooth drawn small.
const RING_AA = 1 / (N / 2);

const clamp01 = (v) => Math.max(0, Math.min(1, v));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const smooth = (a, b, x) => { const u = clamp01((x - a) / (b - a)); return u * u * (3 - 2 * u); };
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);

const GOLD_LIGHT = hex('#fff0b8'), GOLD = hex('#d9b25a'), GOLD_DARK = hex('#7a5a22'), GOLD_DEEP = hex('#4a3410');
const RIM = hex('#120d05'), LINE = hex('#2a1e08');

// A gold band's colour at (x, y) (-1..1, y down), across it from its inner edge (0) to its outer (1): lit from the top
// left, a rounded bevel across its width. The ring's band and the bubble's rim, one look.
function gold(x, y, across) {
  const light = clamp01(0.5 - (x + y) * 0.35); // top left bright, bottom right dark
  const bevel = Math.sin(across * Math.PI); // brightest in the band's middle
  let c = mix(GOLD_DEEP, GOLD_DARK, smooth(0, 0.35, light));
  c = mix(c, GOLD, smooth(0.25, 0.7, light));
  c = mix(c, GOLD_LIGHT, smooth(0.6, 1, light) * 0.85);
  c = mix(c, GOLD_LIGHT, bevel * 0.25 * light);
  c = mix(c, GOLD_DEEP, (1 - bevel) * 0.35);
  return c;
}

function ring(nx, ny) {
  const x = nx * 2 - 1, y = ny * 2 - 1, d = Math.hypot(x, y);
  const past = (edge) => smooth(edge - RING_AA, edge + RING_AA, d); // 0 inside edge, 1 outside it
  const band = gold(x, y, clamp01((d - RING.LINE) / (RING.BAND_OUT - RING.LINE)));
  const c = mix(mix(LINE, band, past(RING.LINE)), RIM, past(RING.BAND_OUT));
  const shadow = 0.45 * (1 - smooth(RING.RIM_OUT, 1, d));
  return [...c, past(RING.HOLE) * (1 - past(RING.RIM_OUT) * (1 - shadow))];
}

function disc(nx, ny) {
  const d = Math.hypot(nx * 2 - 1, ny * 2 - 1);
  return [1, 1, 1, 1 - smooth(0.62, 0.99, d)];
}

// The bubble's radii as fractions of the texture's half width: a dark line inside the gold, the thin gold rim, a dark
// rim outside it (RIM_OUT: the bubble's edge, RpPieRing.lua's B_RIM), and a soft shadow past it to the texture's edge.
export const BUBBLE = { LINE: 0.928, BAND_IN: 0.938, BAND_OUT: 0.96, RIM_OUT: 0.97 };
const FILL_MID = hex('#19130c'), FILL_EDGE = hex('#0b0805');
function bubble(nx, ny) {
  const x = nx * 2 - 1, y = ny * 2 - 1, d = Math.hypot(x, y);
  if (d > 1) return [0, 0, 0, 0];
  if (d > BUBBLE.RIM_OUT) return [0, 0, 0, 0.5 * (1 - smooth(BUBBLE.RIM_OUT, 1, d))];
  if (d > BUBBLE.BAND_OUT) return [...RIM, 1];
  if (d > BUBBLE.BAND_IN) return [...gold(x, y, (d - BUBBLE.BAND_IN) / (BUBBLE.BAND_OUT - BUBBLE.BAND_IN)), 1];
  if (d > BUBBLE.LINE) return [...LINE, 1];
  // the inside: dark and see-through, a little warmer and lighter toward the middle, darker by the rim
  const t = smooth(0.2, BUBBLE.LINE, d);
  return [...mix(FILL_MID, FILL_EDGE, t), 0.8 + 0.1 * t];
}

// The tapped pie's Say/Group pill (128x64, 3-slice capsule: left cap 0..32, straight middle 32..96, right cap 96..128):
// the bubble's warm dark interior, thin bevelled gold rim and soft drop shadow outside RIM_OUT (so the visible pill
// fills the button's height and the shadow blooms softly past it). Lighting is C1-continuous across the slice seams.
export const CHIP = { LINE: 0.635, BAND_IN: 0.675, BAND_OUT: 0.785, RIM_OUT: 0.82 };
function chip(_nx, _ny, fx, fy) {
  const cx = Math.max(32, Math.min(96, fx));
  const dx = fx - cx, dy = fy - 32;
  const d = Math.hypot(dx, dy) / 32;
  if (d > 1) return [0, 0, 0, 0];
  if (d > CHIP.RIM_OUT) return [0, 0, 0, 0.52 * (1 - smooth(CHIP.RIM_OUT, 1, d))];
  if (d > CHIP.BAND_OUT) return [...RIM, 1];
  if (d > CHIP.BAND_IN) {
    const r = 32 * CHIP.BAND_OUT;
    return [...gold((dx / r) * 0.6, dy / r, (d - CHIP.BAND_IN) / (CHIP.BAND_OUT - CHIP.BAND_IN)), 1];
  }
  if (d > CHIP.LINE) return [...LINE, 1];
  const t = smooth(0.15, CHIP.LINE, d);
  return [...mix(FILL_MID, FILL_EDGE, t), 0.86 + 0.08 * t];
}

// Two 64x64 white glyphs side by side (128x64), tinted in game by chat colour: left = speech bubble (Say), right = two
// silhouettes (Party / Raid / Group), each with a subtle vertical sheen and a dark drop shadow matching WoW text.
function sayGlyph(x, y) {
  return ellipse(x, y, 32, 27, 23, 17.5) || tri(x, y, [17, 36], [10, 53], [31, 40]);
}
function groupFront(x, y) {
  const head = ellipse(x, y, 38, 21, 9, 9);
  const body = ellipse(x, y, 38, 52, 18.5, 19.5) && roundRect(x, y, 19.5, 32, 56.5, 52.5, 4);
  return head || body;
}
function groupCut(x, y) {
  return ellipse(x, y, 38, 21, 12.5, 12.5) || (ellipse(x, y, 38, 52, 22, 23) && y <= 55);
}
function groupBack(x, y) {
  if (groupCut(x, y)) return false;
  const head = ellipse(x, y, 19.5, 25.5, 7.5, 7.5);
  const body = ellipse(x, y, 19.5, 51, 14.5, 15.5) && roundRect(x, y, 5, 34, 34, 50.5, 3.5);
  return head || body;
}
function chipIcons(_nx, _ny, fx, fy) {
  const right = fx >= 64;
  const x = right ? fx - 64 : fx, y = fy;
  const sheen = 1 - 0.14 * clamp01((y - 10) / 44);
  if (!right) {
    if (sayGlyph(x, y)) return [sheen, sheen, sheen, 1];
    if (sayGlyph(x - 2.5, y - 3)) return [0, 0, 0, 0.72];
    return [1, 1, 1, 0];
  }
  if (groupFront(x, y)) return [sheen, sheen, sheen, 1];
  if (groupBack(x, y)) return [sheen * 0.84, sheen * 0.84, sheen * 0.84, 1];
  if (groupFront(x - 2.5, y - 3) || groupBack(x - 2.5, y - 3)) return [0, 0, 0, 0.72];
  return [1, 1, 1, 0];
}

const ringPx = paint(N, N, ring, 4);
const discPx = paint(N, N, disc, 4);
const B = 256; // the bubble is drawn up to about 240 across: its rim stays a thin line
const bubblePx = paint(B, B, bubble, 4);
const chipPx = paint(128, 64, chip, 4);
const chipIconsPx = paint(128, 64, chipIcons, 4);
writeFile(join(media, 'RpRing.tga'), tga(ringPx, N, N));
writeFile(join(media, 'RpDisc.tga'), tga(discPx, N, N));
writeFile(join(media, 'RpBubble.tga'), tga(bubblePx, B, B));
writeFile(join(media, 'RpChip.tga'), tga(chipPx, 128, 64));
writeFile(join(media, 'RpChipIcons.tga'), tga(chipIconsPx, 128, 64));

const at = process.argv.indexOf('--preview');
if (at > 0 && process.argv[at + 1]) {
  // all wheel art on the game's dark grey, the disc tinted as the wheel's backing (black, 45%)
  const W = N * 3 + 64, H = N + 32, out = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) out.set([38, 36, 34, 255], i * 4);
  const put = (px, pw, ph, ox, oy, tint) => {
    for (let y = 0; y < ph; y++) {
      for (let x = 0; x < pw; x++) {
        const s = (y * pw + x) * 4, d = ((oy + y) * W + ox + x) * 4, a = (px[s + 3] / 255) * (tint ? tint[3] : 1);
        for (let c = 0; c < 3; c++) out[d + c] = Math.round((tint ? tint[c] * 255 : px[s + c]) * a + out[d + c] * (1 - a));
      }
    }
  };
  put(ringPx, N, N, 16, 16);
  put(discPx, N, N, N + 32, 16, [0, 0, 0, 0.45]);
  put(chipPx, 128, 64, N * 2 + 48, 16);
  put(chipIconsPx, 128, 64, N * 2 + 48, 16 + 64);
  writeFile(join(process.argv[at + 1], 'rp-wheel-art.png'), png(W, H, out));
}
