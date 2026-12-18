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
});
