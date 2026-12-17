// The shared pieces of the addon's drawn marks (make-kos-icon.mjs, make-toxic-icon.mjs, make-favor-fx.mjs): shapes
// on a 64x64 grid, rendering with 4x4 supersampling (and painting any size), and the TGA (what the game reads) and
// PNG writers, plus a preview sheet that shows each mark large and at the sizes the game shows it.
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { deflateSync } from 'node:zlib';

export const SIZE = 64; // the shapes are drawn on a 64x64 grid
export const SS = 4;

export const len = (x, y) => Math.hypot(x, y);
export const ellipse = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1;
export const roundRect = (x, y, x0, y0, x1, y1, r) => {
  const qx = Math.max(x0 + r - x, 0, x - (x1 - r));
  const qy = Math.max(y0 + r - y, 0, y - (y1 - r));
  return x >= x0 && x <= x1 && y >= y0 && y <= y1 && len(qx, qy) <= r;
};
export const tri = (x, y, [ax, ay], [bx, by], [cx, cy]) => {
  const s = (px, py, qx, qy, rx, ry) => (px - rx) * (qy - ry) - (qx - rx) * (py - ry);
  const d1 = s(x, y, ax, ay, bx, by), d2 = s(x, y, bx, by, cx, cy), d3 = s(x, y, cx, cy, ax, ay);
  return !((d1 < 0 || d2 < 0 || d3 < 0) && (d1 > 0 || d2 > 0 || d3 > 0));
};
// distance from (x, y) to the segment a-b
export const segDist = (x, y, ax, ay, bx, by) => {
  const dx = bx - ax, dy = by - ay;
  const t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
  return len(x - (ax + t * dx), y - (ay + t * dy));
};

// A mark at `size` px from sample(x, y) -> [r, g, b, a] in 0..1 on the 64 grid: straight-alpha RGBA, rows top-down.
export function render(size, sample) {
  const k = SIZE / size;
  const px = Buffer.alloc(size * size * 4);
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      let r = 0, g = 0, b = 0, a = 0;
      for (let sy = 0; sy < SS; sy++) {
        for (let sx = 0; sx < SS; sx++) {
          const [cr, cg, cb, ca] = sample((x + (sx + 0.5) / SS) * k, (y + (sy + 0.5) / SS) * k);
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

// A picture w x h px from f(nx, ny, x, y) -> [r, g, b, a] in 0..1, straight alpha (nx, ny run 0..1 across it; x, y
// in px), supersampled ss x ss: straight-alpha RGBA, rows top-down. Where a pixel is clear its colour is still what
// f said (not black), so the game's filtering leaves no dark fringe at soft edges.
export function paint(w, h, f, ss = SS) {
  const px = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      let r = 0, g = 0, b = 0, a = 0, ur = 0, ug = 0, ub = 0;
      for (let sy = 0; sy < ss; sy++) {
        for (let sx = 0; sx < ss; sx++) {
          const fx = x + (sx + 0.5) / ss, fy = y + (sy + 0.5) / ss;
          const [cr, cg, cb, ca] = f(fx / w, fy / h, fx, fy);
          r += cr * ca; g += cg * ca; b += cb * ca; a += ca;
          ur += cr; ug += cg; ub += cb;
        }
      }
      const n = ss * ss, i = (y * w + x) * 4;
      const c = a > 1e-6 ? [r / a, g / a, b / a] : [ur / n, ug / n, ub / n];
      px[i] = Math.round(Math.max(0, Math.min(1, c[0])) * 255);
      px[i + 1] = Math.round(Math.max(0, Math.min(1, c[1])) * 255);
      px[i + 2] = Math.round(Math.max(0, Math.min(1, c[2])) * 255);
      px[i + 3] = Math.round(Math.max(0, Math.min(1, a / n)) * 255);
    }
  }
  return px;
}

// TGA: BGRA, rows bottom-up, as the addon's other TGAs. rgba is w x h (SIZE x SIZE unless said). bits 24: no alpha
// (a painting), a quarter smaller.
export function tga(rgba, w = SIZE, h = w, bits = 32) {
  const n = bits === 24 ? 3 : 4;
  const px = Buffer.alloc(w * h * n);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const from = (y * w + x) * 4;
      const to = ((h - 1 - y) * w + x) * n;
      px[to] = rgba[from + 2]; px[to + 1] = rgba[from + 1]; px[to + 2] = rgba[from];
      if (n === 4) px[to + 3] = rgba[from + 3];
    }
  }
  const header = Buffer.alloc(18);
  header[2] = 2; // uncompressed true colour
  header.writeUInt16LE(w, 12);
  header.writeUInt16LE(h, 14);
  header[16] = n * 8;
  header[17] = n === 4 ? 8 : 0; // 8 alpha bits (or none), bottom-left origin (like Icon.tga)
  return Buffer.concat([header, px]);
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
  const n = Buffer.alloc(4); n.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(body));
  return Buffer.concat([n, body, crc]);
};
export function png(w, h, pixels) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8; ihdr[9] = 6; // 8 bits, RGBA
  const raw = Buffer.alloc(h * (w * 4 + 1));
  for (let y = 0; y < h; y++) pixels.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk('IHDR', ihdr),
    chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

export function writeFile(path, data) {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, data);
  console.log('wrote', path);
}

// The preview sheet: each mark (a sample function) on a row, at 256 px, then 64, 32, 28 and 20 px enlarged 4x, on
// the dark grey of the game's frames. Written to dir/name.
export function previewSheet(samples, dir, name) {
  const SIZES = [64, 32, 28, 20], ZOOM = 4, GAP = 24, ROW = 256;
  const W = GAP + ROW + SIZES.reduce((n, s) => n + GAP + s * ZOOM, 0) + GAP;
  const H = GAP + samples.length * (ROW + GAP);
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
  samples.forEach((sample, row) => {
    const oy = GAP + row * (ROW + GAP);
    paste(render(ROW, sample), ROW, 1, GAP, oy);
    let ox = GAP + ROW + GAP;
    for (const s of SIZES) {
      paste(render(s, sample), s, ZOOM, ox, oy + (ROW - s * ZOOM) / 2);
      ox += s * ZOOM + GAP;
    }
  });
  writeFile(join(dir, name), png(W, H, sheet));
}
