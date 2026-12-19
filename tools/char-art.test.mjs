// The character page's own textures (tools/make-char-art.mjs into addon/FantasyForce/Media), read back as the game
// gets them: the rank badge (CharBadge), Option C (Warcraft Enamel Crest Plaque, picked by the Director on
// qr_01MA5SKJQS7RXPAAWQS2Z6): a 128x128 bevelled heraldic shield-octagon crest with jewel-cut faceted gold bevels,
// a top-center keystone crown stud, and a deep royal-slate enamel well for high-contrast Cinzel serif numerals.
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

function srgbLum([r, g, b]) {
  const lin = (v) => {
    const x = v / 255;
    return x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4;
  };
  return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b);
}

function contrastRatio(a, b) {
  const [hi, lo] = [srgbLum(a), srgbLum(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
}

describe('the character page textures', () => {
  it('the rank badge: 128x128 bevelled heraldic shield-octagon crest with gold bevels and royal-slate enamel well', () => {
    const t = readTga('CharBadge.tga');
    expect(t.w).toBe(128);
    expect(t.h).toBe(128);

    // Outer corners well outside the chamfered shield-octagon are transparent
    for (const [cx, cy] of [[2, 2], [125, 2], [2, 125], [125, 125], [12, 12], [115, 115]]) {
      expect(t.at(cx, cy)[3], `outside corner (${cx},${cy})`).toBe(0);
    }

    // Heraldic shield-octagon silhouette: opaque along cardinal edges inside the frame, and tapered at the lower corners
    // (lower diagonal at r~0.95 is outside the tapered crest, distinguishing it from both a circle and a square)
    expect(t.at(64, 10)[3], 'top center inside crest').toBe(255);
    expect(t.at(64, 118)[3], 'bottom center inside crest').toBe(255);
    expect(t.at(12, 64)[3], 'left center inside crest').toBe(255);
    expect(t.at(115, 64)[3], 'right center inside crest').toBe(255);
    expect(t.at(20, 110)[3], 'lower-left heraldic taper cut').toBe(0);
    expect(t.at(107, 110)[3], 'lower-right heraldic taper cut').toBe(0);

    // Deep royal-slate enamel well in the center (r <= 0.50): solid, cool slate (B > R), calm & dark for numerals
    const wellPixels = [];
    for (let y = 0; y < t.h; y++) {
      for (let x = 0; x < t.w; x++) {
        const dx = ((x + 0.5) / t.w - 0.5) * 2;
        const dy = ((y + 0.5) / t.h - 0.5) * 2;
        const r = Math.hypot(dx, dy);
        if (r <= 0.50) {
          const [R, G, B, A] = t.at(x, y);
          expect(A, `enamel well solid at ${x},${y}`).toBe(255);
          expect(B, `royal-slate cool tone B > R at ${x},${y}`).toBeGreaterThan(R);
          expect(Math.max(R, G, B), `enamel well dark at ${x},${y}`).toBeLessThan(80);
          wellPixels.push([R, G, B]);
        }
      }
    }
    expect(wellPixels.length).toBeGreaterThan(2500);

    // Jewel-cut faceted gold bevel frame: warm metallic gold (R > G > B), brighter on upper-left key-lit facets than bottom-right
    const topBevel = t.at(48, 12);
    const leftBevel = t.at(14, 48);
    const bottomRightBevel = t.at(104, 96);
    for (const [label, px] of [['top bevel', topBevel], ['left bevel', leftBevel]]) {
      expect(px[3], `${label} opaque`).toBe(255);
      expect(px[0], `${label} warm gold R > G`).toBeGreaterThan(px[1]);
      expect(px[1], `${label} warm gold G > B`).toBeGreaterThan(px[2]);
      expect(px[0], `${label} bright gold`).toBeGreaterThan(150);
    }
    expect(srgbLum(topBevel), 'upper-left lit bevel brighter than shaded lower-right').toBeGreaterThan(srgbLum(bottomRightBevel));

    // Top-center keystone crown stud at (0, -0.785) -> pixel (~63.5, ~13.8): 4-facet metallic gold diamond, lit upper-left > shaded lower-right
    const studLit = t.at(62, 12);
    const studShade = t.at(65, 15);
    expect(studLit[3], 'keystone stud lit facet opaque').toBe(255);
    expect(studLit[0], 'keystone stud lit facet bright warm gold').toBeGreaterThan(200);
    expect(studLit[0]).toBeGreaterThan(studLit[2]);
    expect(srgbLum(studLit), 'keystone stud upper-left facet brighter than lower-right').toBeGreaterThan(srgbLum(studShade));

    // WCAG contrast of all 3 Option C numeral tiers against the enamel well (worst pixel >= 8:1)
    const tiers = [
      { rim: [1.00, 1.00, 1.00], ink: [255, 240, 184] }, // #1
      { rim: [0.86, 0.81, 0.75], ink: [245, 232, 199] }, // #2-3
      { rim: [0.67, 0.61, 0.55], ink: [224, 217, 199] }, // #4-6
    ];
    for (const { rim, ink } of tiers) {
      let minContrast = Infinity;
      for (const [R, G, B] of wellPixels) {
        const tinted = [Math.round(R * rim[0]), Math.round(G * rim[1]), Math.round(B * rim[2])];
        minContrast = Math.min(minContrast, contrastRatio(ink, tinted));
      }
      expect(minContrast, `worst enamel contrast for tier rim=${rim}`).toBeGreaterThanOrEqual(8);
    }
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

  it('the gear-slot swap tab: 64x128 uncompressed 32-bit RGBA antique-bronze & obsidian capsule + ADD highlight', () => {
    const raw = readFileSync(join(media, 'CharSwapTab.tga'));
    expect(raw.length).toBe(18 + 64 * 128 * 4);
    expect(raw[2]).toBe(2); // uncompressed true-color
    expect(raw.readUInt16LE(12)).toBe(64);
    expect(raw.readUInt16LE(14)).toBe(128);
    expect(raw[16]).toBe(32); // 32-bit RGBA
    expect(raw[17]).toBe(8);  // bottom-left origin, 8-bit alpha

    const t = readTga('CharSwapTab.tga');
    // Clean transparent perimeter and center u=0.5 seam gutter (zero box bleed / zero UV seam leak)
    for (let y = 0; y < t.h; y++) {
      for (const x of [0, 31, 32, 63]) {
        expect(t.at(x, y)[3], `transparent seam/gutter at (${x},${y})`).toBe(0);
      }
    }
    for (let x = 0; x < t.w; x++) {
      for (const y of [0, 127]) {
        expect(t.at(x, y)[3], `transparent top/bottom margin at (${x},${y})`).toBe(0);
      }
    }
    // Chamfered corners outside the octagonal silhouette are transparent
    for (const [cx, cy] of [[3, 6], [28, 6], [3, 121], [28, 121]]) {
      expect(t.at(cx, cy)[3], `chamfered corner (${cx},${cy}) transparent`).toBe(0);
    }

    // Normal half (left: x=0..31): muted antique-bronze rim (warm R > G > B, NOT garish neon yellow)
    const topRim = t.at(16, 10);
    expect(topRim[3], 'normal top rim opaque').toBeGreaterThan(220);
    expect(topRim[0], 'antique bronze warm R > G').toBeGreaterThan(topRim[1]);
    expect(topRim[1], 'antique bronze warm G > B').toBeGreaterThan(topRim[2]);
    expect(topRim[0], 'muted antique bronze, not neon yellow').toBeLessThan(190);

    // Normal half recessed dark obsidian interior well (above chevron)
    const well = t.at(16, 36);
    expect(well[3], 'obsidian well opaque').toBe(255);
    expect(Math.max(well[0], well[1], well[2]), 'obsidian well dark').toBeLessThan(55);

    // Normal half crisp warm-gold right-pointing chevron ('>') centered at y=64:
    // tip sits right of center (~x=19-20), while center-left (~x=12, y=64) is dark obsidian behind the arms
    const tip = t.at(19, 64);
    const behindTip = t.at(12, 64);
    expect(tip[3], 'chevron tip opaque').toBe(255);
    expect(tip[0], 'chevron warm gold brighter than well').toBeGreaterThan(140);
    expect(tip[0], 'chevron warm gold R > G').toBeGreaterThan(tip[1]);
    expect(tip[1], 'chevron warm gold G > B').toBeGreaterThan(tip[2]);
    expect(srgbLum(tip), 'chevron tip clearly brighter than obsidian behind it').toBeGreaterThan(srgbLum(behindTip) * 4);

    // Highlight half (right: x=32..63): warm champagne-gold ADD glow on rim & chevron tip, zero at outer corners
    const litTip = t.at(32 + 19, 64);
    expect(litTip[3], 'highlight chevron tip glowing').toBeGreaterThan(80);
    expect(litTip[0], 'highlight warm gold R >= G').toBeGreaterThanOrEqual(litTip[1]);
    expect(litTip[1], 'highlight warm gold G > B').toBeGreaterThan(litTip[2]);
    expect(t.at(33, 2)[3], 'highlight outer corner transparent').toBe(0);
  });
});
