// The character page's own textures (tools/make-char-art.mjs into addon/FantasyForce/Media), read back as the game
// gets them:
// - the rank badge (CharBadge): a round coin whose face, where the numeral sits, is flat white (tinted bright gold in
//   the game, so the numeral's contrast is the tint's: char-panel.test.lua measures it), with no bevel or engraving
//   under the numeral;
// - the hero's vignette (CharVignette): no hard edge and no ring, so from the middle out its dark only grows and its
//   veil of air only fades, a little at a time.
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

  it('the vignette: from the middle out, the dark only grows and the veil only fades, a little at a time', () => {
    const t = readTga('CharVignette.tga');
    const cy = Math.round(t.h * 0.52);
    // along rays to each corner and each side's middle
    const ends = [[0, 0], [t.w - 1, 0], [0, t.h - 1], [t.w - 1, t.h - 1], [0, cy], [t.w - 1, cy], [t.w >> 1, 0], [t.w >> 1, t.h - 1]];
    for (const [ex, ey] of ends) {
      let dark0 = -1, veil0 = 2;
      const steps = 120;
      for (let i = 0; i <= steps; i++) {
        const x = Math.round(t.w / 2 + (ex - t.w / 2) * (i / steps)), y = Math.round(cy + (ey - cy) * (i / steps));
        const [R, , , A] = t.at(Math.min(t.w - 1, x), Math.min(t.h - 1, y));
        const a = A / 255, white = R / 255;
        const veil = a * white, dark = a * (1 - white);
        expect(dark, `dark grows to ${ex},${ey} (step ${i})`).toBeGreaterThanOrEqual(dark0 - 0.012);
        expect(veil, `veil fades to ${ex},${ey} (step ${i})`).toBeLessThanOrEqual(veil0 + 0.012);
        if (i > 0) {
          expect(Math.abs(dark - dark0), `no hard edge at step ${i}`).toBeLessThan(0.03);
          expect(Math.abs(veil - veil0), `no hard edge at step ${i}`).toBeLessThan(0.03);
        }
        dark0 = dark; veil0 = veil;
      }
    }
    // the corners darker than the sides, the middle the most veiled
    const [, , , ac] = t.at(0, 0);
    const [, , , as] = t.at(0, cy);
    expect(ac).toBeGreaterThan(as);
    const [Rm, , , Am] = t.at(t.w >> 1, cy);
    expect(Rm).toBe(255);
    expect(Am).toBeGreaterThan(40);
  });
});
