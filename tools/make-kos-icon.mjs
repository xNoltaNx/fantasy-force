// Draws the addon's kill-on-sight marks, two of them:
//   addon/FantasyForce/Media/Kos.tga       a bone-white skull on a blood-red badge with a dark rim and crosshair ticks
//   addon/FantasyForce/Media/KosDread.tga  the next level, for a player who has killed guildmates many times: the
//                                          badge burnt near-black, a fiery ring, eyes glowing red, crossbones behind
// 64x64, 32-bit TGA (what the game reads), drawn from shapes with 4x4 supersampling, so they stay crisp at the
// 20-32 px the addon shows them. The first mark at 256x256 as a PNG, public/discord/kos.png, is what the Discord
// bot's kill-on-sight posts and the site's KOS page show.
//   node tools/make-kos-icon.mjs                  writes the files above
//   node tools/make-kos-icon.mjs --preview <dir>  also writes <dir>/kos-preview.png: both marks large and at the
//                                                 sizes the game shows them (enlarged 4x so the pixels can be seen)
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { deflateSync } from 'node:zlib';

const SIZE = 64; // the shapes below are drawn on a 64x64 grid
const SS = 4;
const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');
const outPng = join(root, 'public', 'discord', 'kos.png');

const C = 32; // centre
const len = (x, y) => Math.hypot(x, y);
const ellipse = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1;
const roundRect = (x, y, x0, y0, x1, y1, r) => {
  const qx = Math.max(x0 + r - x, 0, x - (x1 - r));
  const qy = Math.max(y0 + r - y, 0, y - (y1 - r));
  return x >= x0 && x <= x1 && y >= y0 && y <= y1 && len(qx, qy) <= r;
};
const tri = (x, y, [ax, ay], [bx, by], [cx, cy]) => {
  const s = (px, py, qx, qy, rx, ry) => (px - rx) * (qy - ry) - (qx - rx) * (py - ry);
  const d1 = s(x, y, ax, ay, bx, by), d2 = s(x, y, bx, by, cx, cy), d3 = s(x, y, cx, cy, ax, ay);
  return !((d1 < 0 || d2 < 0 || d3 < 0) && (d1 > 0 || d2 > 0 || d3 > 0));
};
// distance from (x, y) to the segment a-b
const segDist = (x, y, ax, ay, bx, by) => {
  const dx = bx - ax, dy = by - ay;
  const t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
  return len(x - (ax + t * dx), y - (ay + t * dy));
};

// One bone from a to b, grown by `grow` (for its outline): a shaft with two knobs at each end.
const BONE_SHAFT = 2.7, BONE_KNOB = 3.6, BONE_SPREAD = 2.7;
function bone(x, y, ax, ay, bx, by, grow) {
  if (segDist(x, y, ax, ay, bx, by) <= BONE_SHAFT + grow) return true;
  const l = len(bx - ax, by - ay), nx = -(by - ay) / l, ny = (bx - ax) / l;
  for (const [ex, ey] of [[ax, ay], [bx, by]]) {
    if (len(x - ex - nx * BONE_SPREAD, y - ey - ny * BONE_SPREAD) <= BONE_KNOB + grow) return true;
    if (len(x - ex + nx * BONE_SPREAD, y - ey + ny * BONE_SPREAD) <= BONE_KNOB + grow) return true;
  }
  return false;
}
const BONES = [[7.5, 7.5, 56.5, 56.5], [56.5, 7.5, 7.5, 56.5]];

const RIM = [0.08, 0.02, 0.02, 1];

// The colour (r, g, b, a in 0..1) at one sample point of a mark, top-left origin.
function sample(x, y, dread) {
  const d = len(x - C, y - C);
  // crosshair ticks over the rim, top/bottom/left/right
  const tick = (Math.abs(x - C) <= 1.6 && d >= 22 && d <= 31.5) || (Math.abs(y - C) <= 1.6 && d >= 22 && d <= 31.5);
  if (tick) return RIM;
  if (d > 30) {
    if (!dread) return [0, 0, 0, 0];
    // the crossbones' ends, out past the badge at the corners
    if (BONES.some(([ax, ay, bx, by]) => bone(x, y, ax, ay, bx, by, 0))) {
      const shade = 1 - Math.max(0, (y - 8) / 200);
      return [0.95 * shade, 0.9 * shade, 0.8 * shade, 1];
    }
    if (BONES.some(([ax, ay, bx, by]) => bone(x, y, ax, ay, bx, by, 1.3))) return RIM;
    return [0, 0, 0, 0];
  }
  if (d > 27.5) return RIM; // dark rim
  if (d > 26) return dread ? [1, 0.42, 0.08, 1] : [0.85, 0.62, 0.25, 1]; // thin ring: gold, or fire
  // skull (bone white, a little warm), shaded towards the bottom
  const cranium = ellipse(x, y, C, 27, 14.5, 13.5);
  const jaw = roundRect(x, y, C - 9, 33, C + 9, 46, 4);
  const cheek = roundRect(x, y, C - 12, 30, C + 12, 38, 5);
  if (cranium || jaw || cheek) {
    const eye = ellipse(x, y, C - 6, 29.5, 4.4, 4.9) || ellipse(x, y, C + 6, 29.5, 4.4, 4.9);
    const nose = tri(x, y, [C, 33.5], [C - 2.6, 38.5], [C + 2.6, 38.5]);
    const teethGap = y >= 41 && y <= 46 && [C - 4.5, C, C + 4.5].some((tx) => Math.abs(x - tx) <= 0.7);
    const mouth = y >= 40.4 && y <= 41.3 && Math.abs(x - C) <= 7;
    if (eye && dread) {
      // a red fire in each socket, white-hot at its heart
      const e = Math.min(len(x - (C - 6), y - 30), len(x - (C + 6), y - 30)) / 4.6;
      const heat = Math.max(0, 1 - e);
      return [0.35 + 0.65 * Math.min(1, heat * 1.6), 0.02 + 0.6 * heat ** 2.2, 0.02 + 0.35 * heat ** 3, 1];
    }
    if (eye || nose) return [0.12, 0.02, 0.02, 1];
    if (teethGap || mouth) return [0.35, 0.18, 0.12, 1];
    const shade = 1 - Math.max(0, (y - 22) / 60);
    return [0.97 * shade, 0.93 * shade, 0.84 * shade, 1];
  }
  if (dread) {
    // burnt near-black, with an ember glow rising from the bottom edge
    const ember = Math.max(0, (d - 14) / 12) * Math.max(0, (y - 26) / 30);
    return [0.13 + 0.55 * ember, 0.02 + 0.08 * ember, 0.02, 1];
  }
  // blood-red badge, brighter at the top-left
  const light = 1 - len(x - 22, y - 18) / 55;
  return [0.45 + 0.4 * light, 0.03 + 0.05 * light, 0.03 + 0.04 * light, 1];
}

// A mark at `size` px: straight-alpha RGBA, rows top-down.
function render(size, dread) {
  const k = SIZE / size;
  const px = Buffer.alloc(size * size * 4);
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      let r = 0, g = 0, b = 0, a = 0;
      for (let sy = 0; sy < SS; sy++) {
        for (let sx = 0; sx < SS; sx++) {
          const [cr, cg, cb, ca] = sample((x + (sx + 0.5) / SS) * k, (y + (sy + 0.5) / SS) * k, dread);
          r += cr * ca; g += cg * ca; b += cb * ca; a += ca;
        }
      }
      const i = (y * size + x) * 4;
      px[i] = a ? Math.round((r / a) * 255) : 0;
      px[i + 1] = a ? Math.round((g / a) * 255) : 0;
      px[i + 2] = a ? Math.round((b / a) * 255) : 0;
      px[i + 3] = Math.round((a / (SS * SS)) * 255);
    }
  }
  return px;
}

// TGA: BGRA, rows bottom-up, as the addon's other TGAs.
function tga(rgba) {
  const px = Buffer.alloc(SIZE * SIZE * 4);
  for (let y = 0; y < SIZE; y++) {
    for (let x = 0; x < SIZE; x++) {
      const from = (y * SIZE + x) * 4;
      const to = ((SIZE - 1 - y) * SIZE + x) * 4;
      px[to] = rgba[from + 2]; px[to + 1] = rgba[from + 1]; px[to + 2] = rgba[from]; px[to + 3] = rgba[from + 3];
    }
  }
  const header = Buffer.alloc(18);
  header[2] = 2; // uncompressed true colour
  header.writeUInt16LE(SIZE, 12);
  header.writeUInt16LE(SIZE, 14);
  header[16] = 32;
  header[17] = 8; // 8 alpha bits, bottom-left origin (like Icon.tga)
  return Buffer.concat([header, px]);
}

for (const [file, dread] of [['Kos.tga', false], ['KosDread.tga', true]]) {
  const out = join(media, file);
  writeFileSync(out, tga(render(SIZE, dread)));
  console.log('wrote', out);
}

// PNG: 8-bit RGBA, no filtering, one IDAT.
const CRC = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let j = 0; j < 8; j++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc32 = (buf) => {
  let c = 0xffffffff;
  for (const byte of buf) c = CRC[(c ^ byte) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
};
const chunk = (type, data) => {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(body));
  return Buffer.concat([len, body, crc]);
};
function png(w, h, pixels) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8; ihdr[9] = 6; // 8 bits, RGBA
  const raw = Buffer.alloc(h * (w * 4 + 1));
  for (let y = 0; y < h; y++) pixels.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}
mkdirSync(dirname(outPng), { recursive: true });
writeFileSync(outPng, png(256, 256, render(256, false)));
console.log('wrote', outPng);

// The preview sheet: each mark on a row, at 256 px, then 64, 32, 28 and 20 px enlarged 4x, on the dark grey of the
// game's frames.
const previewAt = process.argv.indexOf('--preview');
if (previewAt > 0 && process.argv[previewAt + 1]) {
  const dir = process.argv[previewAt + 1];
  const SIZES = [64, 32, 28, 20], ZOOM = 4, GAP = 24, ROW = 256;
  const W = GAP + ROW + SIZES.reduce((n, s) => n + GAP + s * ZOOM, 0) + GAP;
  const H = GAP + 2 * (ROW + GAP);
  const sheet = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) sheet.set([38, 36, 34, 255], i * 4);
  const paste = (img, size, zoom, ox, oy) => {
    for (let y = 0; y < size * zoom; y++) {
      for (let x = 0; x < size * zoom; x++) {
        const s = (Math.floor(y / zoom) * size + Math.floor(x / zoom)) * 4, d = ((oy + y) * W + ox + x) * 4;
        const a = img[s + 3] / 255;
        for (let c = 0; c < 3; c++) sheet[d + c] = Math.round(img[s + c] * a + sheet[d + c] * (1 - a));
      }
    }
  };
  [false, true].forEach((dread, row) => {
    const oy = GAP + row * (ROW + GAP);
    paste(render(ROW, dread), ROW, 1, GAP, oy);
    let ox = GAP + ROW + GAP;
    for (const s of SIZES) {
      paste(render(s, dread), s, ZOOM, ox, oy + (ROW - s * ZOOM) / 2);
      ox += s * ZOOM + GAP;
    }
  });
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, 'kos-preview.png'), png(W, H, sheet));
  console.log('wrote', join(dir, 'kos-preview.png'));
}
