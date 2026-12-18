// The character page's own textures (tools/make-char-art.mjs into addon/FantasyForce/Media), read back as the game
// gets them: the rank badge (CharBadge), a round coin whose face, where the numeral sits, is flat white (tinted bright
// gold in the game, so the numeral's contrast is the tint's: char-panel.test.lua measures it), with no bevel or
// engraving under the numeral.
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, it, expect } from 'vitest';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// a 32-bit uncompressed TGA, bottom-left origin (icon-kit's): { w, h, at(x, y) -> [r, g, b, a] 0..255, top-down y }
function readTga(name) {
  const b = readFileSync(join(media, name));
  const w = b.readUInt16LE(12), h = b.readUInt16LE(14), n = b[16] / 8;
  expect(b[2]).toBe(2);
  expect(n).toBe(4);
  const at = (x, y) => {
    const i = 18 + ((h - 1 - y) * w + x) * 4;
    return [b[i + 2], b[i + 1], b[i], b[i + 3]];
  };
  return { w, h, at };
}

describe('the character page textures', () => {
  it('the rank badge: round, its face flat white under the numeral, nothing past its rim', () => {
    const t = readTga('CharBadge.tga');
    expect(t.w).toBeGreaterThanOrEqual(64);
    let face = 0;
    for (let y = 0; y < t.h; y++) {
      for (let x = 0; x < t.w; x++) {
        const r = Math.hypot((x + 0.5) / t.w - 0.5, (y + 0.5) / t.h - 0.5) * 2;
        const [R, G, B, A] = t.at(x, y);
        if (r <= 0.66) {
          // where the numeral sits: flat white, solid
          face++;
          expect(Math.min(R, G, B), `face at ${x},${y}`).toBeGreaterThanOrEqual(250);
          expect(A, `face at ${x},${y}`).toBe(255);
        }
        if (r >= 1.02) expect(A, `past the rim at ${x},${y}`).toBe(0);
      }
    }
    expect(face).toBeGreaterThan(t.w * t.h * 0.3);
    // its rim darker than the face (a coin's edge, tinted with it)
    const [R] = t.at(Math.round(t.w * 0.5), Math.round(t.h * 0.04));
    expect(R).toBeLessThan(200);
  });

  // The hero's backdrop darkened with a radial falloff (the Director, 17 Dec: "something more like this with radial
  // falloff", an oval drawn round the figure from x 0.22 to 0.82, y 0.24 to 0.89 of the box): black, its alpha the
  // share of the knob's darkening each pixel gets. None inside the oval (the painting x1 round the figure, centred across
  // the box as the model stands), all of it at every edge and corner, easing between with no ring.
  const OVAL = { cx: 0.5, cy: 0.5605, rx: 0.301, ry: 0.324 };
  it('the backdrop falloff: none round the figure, full at every edge, smooth between', () => {
    const t = readTga('CharFalloff.tga');
    expect(t.w).toBeGreaterThanOrEqual(256);
    expect(t.h).toBeGreaterThanOrEqual(256);
    const alpha = (x, y) => t.at(x, y)[3];
    let inside = 0;
    for (let y = 0; y < t.h; y++) {
      for (let x = 0; x < t.w; x++) {
        const [R, G, B, A] = t.at(x, y);
        // black everywhere: it only ever darkens
        expect(Math.max(R, G, B), `black at ${x},${y}`).toBe(0);
        const r = Math.hypot(((x + 0.5) / t.w - OVAL.cx) / OVAL.rx, ((y + 0.5) / t.h - OVAL.cy) / OVAL.ry);
        if (r <= 1) {
          inside++;
          expect(A, `none inside the oval at ${x},${y}`).toBe(0);
        }
        // the edges and corners: the whole of it
        if (x === 0 || y === 0 || x === t.w - 1 || y === t.h - 1) expect(A, `full at the edge ${x},${y}`).toBeGreaterThanOrEqual(250);
      }
    }
    expect(inside).toBeGreaterThan(t.w * t.h * 0.25);
    // outward from the oval's centre it only grows, and smoothly: no step, no ring (along every row and column its
    // slope changes by under 2 levels a pixel, at 256 across)
    const cx = Math.floor(OVAL.cx * t.w), cy = Math.floor(OVAL.cy * t.h);
    for (let y = 0; y < t.h; y++) {
      for (let x = 1; x < t.w - 1; x++) {
        const out = x >= cx ? 1 : -1;
        if (x !== cx) expect(alpha(x + out, y) - alpha(x, y), `outward along row ${y} at ${x}`).toBeGreaterThanOrEqual(0);
        const bend = alpha(x - 1, y) - 2 * alpha(x, y) + alpha(x + 1, y);
        expect(Math.abs(bend), `smooth along row ${y} at ${x}`).toBeLessThanOrEqual(2 * 256 / t.w + 1);
      }
    }
    for (let x = 0; x < t.w; x++) {
      for (let y = 1; y < t.h - 1; y++) {
        const out = y >= cy ? 1 : -1;
        if (y !== cy) expect(alpha(x, y + out) - alpha(x, y), `outward down column ${x} at ${y}`).toBeGreaterThanOrEqual(0);
        const bend = alpha(x, y - 1) - 2 * alpha(x, y) + alpha(x, y + 1);
        expect(Math.abs(bend), `smooth down column ${x} at ${y}`).toBeLessThanOrEqual(2 * 256 / t.h + 1);
      }
    }
  });
});
