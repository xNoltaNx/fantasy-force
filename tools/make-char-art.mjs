// Draws the character panel's textures (CharPanel.lua) into addon/FantasyForce/Media: the gear rows' chevron, the
// stats' rank badge, the hero backdrop's falloff, and the hero page's ember, snowflake, wisp and rune ring (light drawn
// white, tinted in the game),
// as power-of-two 32-bit TGAs. With --stand-ins it also draws a stand-in for each race's painting (CharLand*.tga,
// 512 x 512, 24-bit): simple layered landscapes, to be replaced by the painted ones under the same names (see
// Media/SOURCES.md), so the addon needs only a /reload when they come. Drawn with tools/icon-kit.mjs.
//   node tools/make-char-art.mjs                  the small textures (the paintings are left alone)
//   node tools/make-char-art.mjs --stand-ins      the paintings' stand-ins too (overwrites CharLand*.tga)
//   node tools/make-char-art.mjs --preview <dir>  also writes <dir>/char-art-preview.png: each texture on the game's
//                                                 dark grey, light ones tinted gold so they can be seen
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { paint, tga, png, writeFile } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');
const args = process.argv.slice(2);

const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * clamp(t));
const smooth = (a, b, x) => { const u = clamp((x - a) / (b - a)); return u * u * (3 - 2 * u); };
const segDist = (x, y, ax, ay, bx, by) => {
  const dx = bx - ax, dy = by - ay, t = clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy || 1));
  return Math.hypot(x - ax - dx * t, y - ay - dy * t);
};

// ---- noise: value noise and its sum over octaves, seeded
function hash(x, y, s) {
  let h = (Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(s, 1442695041)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
function vnoise(x, y, s) {
  const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi;
  const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  const a = hash(xi, yi, s), b = hash(xi + 1, yi, s), c = hash(xi, yi + 1, s), d = hash(xi + 1, yi + 1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
function fbm(x, y, s, oct = 5) {
  let t = 0, amp = 0.5, f = 1, n = 0;
  for (let i = 0; i < oct; i++) { t += amp * vnoise(x * f, y * f, s + i * 17); n += amp; amp *= 0.5; f *= 2; }
  return t / n;
}
// a seeded random list
function rng(seed) {
  let s = seed >>> 0;
  return () => { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; return s / 4294967296; };
}

// ---- small textures
// a right-pointing chevron, white with a soft dark edge (the gear rows tint it amber or gold)
const CHEVRON = paint(32, 32, (nx, ny) => {
  const d = Math.min(segDist(nx, ny, 0.36, 0.22, 0.64, 0.5), segDist(nx, ny, 0.64, 0.5, 0.36, 0.78));
  const core = 1 - smooth(0.075, 0.095, d), shade = 1 - smooth(0.1, 0.17, d);
  const a = Math.max(core, shade * 0.55);
  const c = core > 0.01 ? [1, 1, 1].map((v) => v * (0.25 + 0.75 * core / Math.max(a, 1e-6))) : [0.05, 0.04, 0.03];
  return [...c, a];
});
// the rank's badge (Option C, Warcraft Enamel Crest Plaque, picked by the Director on qr_01MA5SKJQS7RXPAAWQS2Z6):
// a 128x128 bevelled heraldic shield-octagon crest with jewel-cut faceted gold bevels, a top-center keystone crown
// stud, and a deep royal-slate enamel well that gives luminous Cinzel serif numerals >= 12.6:1 contrast across all tiers
const mix1 = (a, b, t) => a + (b - a) * clamp(t);
function goldRamp(t) {
  t = clamp(t);
  const c0 = [0.19, 0.105, 0.022]; // deep forged bronze shadow
  const c1 = [0.66, 0.43, 0.11];   // rich antique gold
  const c2 = [0.97, 0.77, 0.27];   // imperial bright gold
  const c3 = [1.00, 0.96, 0.79];   // champagne specular glint
  if (t < 0.42) return mix(c0, c1, t / 0.42);
  if (t < 0.78) return mix(c1, c2, (t - 0.42) / 0.36);
  return mix(c2, c3, (t - 0.78) / 0.22);
}
const norm3 = ([x, y, z]) => { const l = Math.hypot(x, y, z) || 1; return [x / l, y / l, z / l]; };
const dot3 = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const L1 = norm3([-0.55, -0.78, 0.56]);
const H1 = norm3([L1[0], L1[1], L1[2] + 1]);
const L2 = norm3([0.52, 0.74, 0.34]);
function shadeMetal(nx, ny, nz, specPow = 20, specAmt = 0.56) {
  const N = norm3([nx, ny, nz]);
  const diff1 = clamp(dot3(N, L1));
  const diff2 = clamp(dot3(N, L2)) * 0.26;
  const spec = Math.pow(clamp(dot3(N, H1)), specPow) * specAmt;
  return goldRamp(clamp(0.15 + diff1 * 0.64 + diff2 + spec));
}
function smax(a, b, k) {
  const h = clamp(0.5 + 0.5 * (b - a) / k, 0, 1);
  return mix1(a, b, h) + k * h * (1 - h);
}
function crestSDF(x, y) {
  const ax = Math.abs(x);
  const top = -y - 0.91 + 0.04 * ax * ax;
  const side = ax - 0.88 + 0.04 * y * y;
  const upperChamfer = (ax * 0.707 + (-y) * 0.707) - 0.965;
  const lowerTaper = (ax * 0.73 + y * 0.684) - 0.925;
  const bottom = y - 0.95 + 0.05 * ax * ax;
  const k = 0.055;
  let d = smax(top, side, k);
  d = smax(d, upperChamfer, k);
  d = smax(d, lowerTaper, k);
  d = smax(d, bottom, k);
  return d;
}
function crestGrad(x, y) {
  const e = 0.004;
  const gx = crestSDF(x + e, y) - crestSDF(x - e, y);
  const gy = crestSDF(x, y + e) - crestSDF(x, y - e);
  const l = Math.hypot(gx, gy) || 1;
  return [gx / l, gy / l];
}
const BADGE = paint(128, 128, (nx, ny) => {
  const x = (nx - 0.5) * 2;
  const y = (ny - 0.5) * 2;
  const d = crestSDF(x, y);
  const alpha = 1 - smooth(-0.014, 0.024, d);
  if (d > 0.05) return [0.10, 0.07, 0.03, 0];

  const [gx, gy] = crestGrad(x, y);
  const depth = -d;
  const outerEdge = 0.042;
  const bezelEnd = 0.228;
  const lipEnd = 0.285;

  let col;
  if (depth > lipEnd) {
    // deep royal-slate enamel well
    const vGrad = smooth(-0.55, 0.65, y);
    const centerGlow = Math.exp(-(x * x + (y + 0.02) * (y + 0.02)) / 0.52);
    col = mix([0.068, 0.088, 0.135], [0.138, 0.175, 0.255], vGrad * 0.30 + centerGlow * 0.70);
    const wallProx = smooth(lipEnd + 0.17, lipEnd, depth);
    const inShadow = clamp((-gx * L1[0] - gy * L1[1]) * 0.65 + 0.35);
    col = mix(col, [0.020, 0.026, 0.048], wallProx * (0.32 + 0.58 * inShadow));
  } else if (depth > bezelEnd) {
    // recessed inner bevel drop into enamel well
    const u = (depth - bezelEnd) / (lipEnd - bezelEnd);
    const lipCol = shadeMetal(-gx * 0.90, -gy * 0.90, 0.44, 16, 0.50);
    const seam = smooth(1.0, 0.52, u);
    col = mix([0.025, 0.032, 0.055], lipCol, 0.22 + 0.78 * seam);
  } else if (depth > outerEdge) {
    // planar jewel-cut faceted gold bevel frame
    const u = (depth - outerEdge) / (bezelEnd - outerEdge);
    const ridge = 0.50;
    let N;
    if (u < ridge) {
      const f = 0.78 + 0.12 * (1 - u / ridge);
      N = [gx * f, gy * f, 0.52];
    } else {
      const f = 0.72 + 0.14 * ((u - ridge) / (1 - ridge));
      N = [-gx * f, -gy * f, 0.56];
    }
    const Nn = norm3(N);
    const diff1 = clamp(dot3(Nn, L1));
    const diff2 = clamp(dot3(Nn, L2)) * 0.18;
    const spec = Math.pow(clamp(dot3(Nn, H1)), 22) * 0.64;
    col = goldRamp(clamp(0.14 + diff1 * 0.68 + diff2 + spec));

    const peak = Math.exp(-Math.pow((u - ridge) / 0.10, 2));
    const lit = clamp((-gx * L1[0] - gy * L1[1]) * 0.45 + 0.58);
    col = mix(col, [1.0, 0.97, 0.82], peak * lit * 0.26);

    // sculpted heraldic top-center keystone crown stud at (0, -0.785)
    const sx = x / 1.15, sy = (y + 0.785) / 0.95;
    const studD = Math.abs(sx) + Math.abs(sy);
    if (studD < 0.135) {
      const sU = 1 - studD / 0.135;
      const fnx = sx >= 0 ? 0.6 : -0.6;
      const fny = sy >= 0 ? 0.6 : -0.6;
      const studCol = shadeMetal(fnx * 0.75, fny * 0.75, 0.72, 26, 0.75);
      col = mix(col, studCol, smooth(0.0, 0.30, sU));
    }
  } else {
    // dark forged bronze outer outline
    const uOut = smooth(outerEdge, 0.0, depth);
    const edgeBase = shadeMetal(gx * 0.90, gy * 0.90, 0.28, 10, 0.14);
    col = mix(edgeBase, [0.09, 0.06, 0.02], 0.55 + 0.45 * uOut);
  }
  return [col[0], col[1], col[2], alpha];
}, 4);
// The hero backdrop's falloff (the Director, 17 Dec: "something more like this with radial falloff", an oval drawn round
// the figure, x 0.22 to 0.82 and y 0.24 to 0.89 of the box; centred across, where the model stands): black, its alpha
// the share of the darkening each pixel gets. None inside the oval; outside, along each line out from its centre, from
// the oval to the box's edge (a rectangle with softly rounded corners, so no crease runs to them) the share eases from
// none to all on a smoothstep, flat at both ends, so no ring shows; all of it at the edges and in the corners. The
// game stretches it over the box, so the oval stays in the box's own proportions.
const OVAL = { cx: 0.5, cy: 0.5605, rx: 0.301, ry: 0.324 };
const FALLOFF = paint(256, 256, (nx, ny) => {
  const u = nx - OVAL.cx, v = ny - OVAL.cy;
  const r = Math.hypot(u / OVAL.rx, v / OVAL.ry); // 1 on the oval
  if (r <= 1) return [0, 0, 0, 0];
  const p = 4; // the box, as a rounded rectangle: 1 on its edges, past 1 in its corners
  const b = ((Math.abs(u) / (u < 0 ? OVAL.cx : 1 - OVAL.cx)) ** p + (Math.abs(v) / (v < 0 ? OVAL.cy : 1 - OVAL.cy)) ** p) ** (1 / p);
  // how far out between the oval (0) and the box's edge (1) along this line: both grow alike along it
  const t = (b * (r - 1)) / Math.max(1e-6, r - b);
  return [0, 0, 0, b >= 1 ? 1 : smooth(0, 1, t)];
});
// an ember: a hot core with a short soft tail upward (tinted by the spec)
const EMBER = paint(32, 32, (nx, ny) => {
  const x = nx - 0.5, y = ny - 0.56;
  const core = Math.exp(-(x * x + y * y) / 0.006);
  const tail = Math.exp(-(x * x) / 0.004) * Math.exp(-((Math.min(0, y) / 0.22) ** 2)) * smooth(0.05, -0.05, y) * 0.5;
  const halo = Math.exp(-(x * x + y * y) / 0.03) * 0.35;
  return [1, 1, 1, clamp(core + tail + halo)];
});
// a six-armed snowflake
const SNOW = paint(32, 32, (nx, ny) => {
  const x = nx - 0.5, y = ny - 0.5;
  let d = 1;
  for (let i = 0; i < 6; i++) {
    const a = (i * Math.PI) / 3, cx = Math.cos(a), cy = Math.sin(a);
    d = Math.min(d, segDist(x, y, 0, 0, cx * 0.4, cy * 0.4));
    for (const t of [0.2, 0.3]) {
      const px = cx * t, py = cy * t, b = 0.09;
      d = Math.min(d, segDist(x, y, px, py, px + Math.cos(a + 0.8) * b, py + Math.sin(a + 0.8) * b));
      d = Math.min(d, segDist(x, y, px, py, px + Math.cos(a - 0.8) * b, py + Math.sin(a - 0.8) * b));
    }
  }
  const glow = Math.exp(-(x * x + y * y) / 0.01) * 0.5;
  return [1, 1, 1, clamp(1 - smooth(0.02, 0.045, d) + glow)];
});
// a wisp of smoke or mist: a soft cloud, ragged at its edge, clear at the borders (tiles nothing)
const WISP = paint(128, 128, (nx, ny) => {
  const x = (nx - 0.5) * 2, y = (ny - 0.5) * 2, r = Math.hypot(x, y * 1.15);
  const n = fbm(nx * 5, ny * 5, 7, 5);
  const body = 1 - smooth(0.35 + n * 0.5, 0.95, r + (n - 0.5) * 0.35);
  return [1, 1, 1, clamp(body * (0.55 + 0.6 * n)) * (1 - smooth(0.85, 1, Math.max(Math.abs(x), Math.abs(y))))];
}, 2);
// the rune ring: two thin circles with twelve glyphs of our own between them (strokes on a 3 x 3 grid, from a seed)
const GLYPHS = (() => {
  const rand = rng(1601), pts = [];
  for (let gy = 0; gy < 3; gy++) for (let gx = 0; gx < 3; gx++) pts.push([gx - 1, gy - 1]);
  return Array.from({ length: 12 }, () => {
    const strokes = [], used = new Set();
    let at = Math.floor(rand() * 9);
    for (let s = 0; s < 3 + Math.floor(rand() * 2); s++) {
      let to = Math.floor(rand() * 9);
      if (to === at || used.has(`${at}-${to}`)) to = (to + 4) % 9;
      used.add(`${at}-${to}`);
      strokes.push([pts[at], pts[to]]);
      at = rand() < 0.6 ? to : Math.floor(rand() * 9);
    }
    return strokes;
  });
})();
const RUNES = paint(256, 256, (nx, ny) => {
  const x = nx - 0.5, y = ny - 0.5, r = Math.hypot(x, y), th = Math.atan2(y, x) + Math.PI;
  const ring = Math.exp(-(((r - 0.44) / 0.006) ** 2)) + Math.exp(-(((r - 0.33) / 0.005) ** 2)) * 0.8;
  const step = (Math.PI * 2) / 12, i = Math.min(11, Math.floor(th / step)), mid = (i + 0.5) * step;
  const u = ((th - mid) * 0.385) / 0.032, v = (r - 0.385) / 0.032; // glyph space, about -1..1
  let d = 9;
  for (const [[ax, ay], [bx, by]] of GLYPHS[i]) d = Math.min(d, segDist(u, v, ax * 0.8, ay * 0.8, bx * 0.8, by * 0.8));
  const glyph = (1 - smooth(0.1, 0.2, d)) * (Math.abs(u) < 1.2 ? 1 : 0);
  const glow = Math.exp(-(((r - 0.385) / 0.06) ** 2)) * 0.12;
  return [1, 1, 1, clamp(ring + glyph + glow) * (1 - smooth(0.47, 0.5, r))];
}, 3);

// ---- the race paintings' stand-ins: sky, then ridges back to front, each lost into the fog with distance
// ridge(nx) -> the ridge's top (0 top .. 1 bottom); a layer is { top, color(nx, ny), fog (0..1) }
// A painting's file holds the picture cut to the hero page's box (392 x 450: CharPanel.lua's HERO_W by its height
// under the title) squeezed into 512 x 512, so the panel shows it whole and in proportion. The scenes below are drawn
// on a square; the file takes the middle of it, the box's width.
const HERO_ASPECT = 392 / 450;
function land({ sky, layers, extra, fog, seed }) {
  return paint(512, 512, (px, ny) => {
    const nx = 0.5 + (px - 0.5) * HERO_ASPECT;
    let c = sky(nx, ny);
    for (const L of layers) {
      const top = L.top(nx);
      if (ny >= top) {
        const lc = L.color(nx, ny, ny - top);
        c = mix(lc, fog, L.fog);
      }
    }
    if (extra) c = extra(nx, ny, c);
    // a little paint grain so it isn't flat
    const g = (fbm(nx * 90, ny * 90, seed + 99, 2) - 0.5) * 0.04;
    return [...c.map((v) => clamp(v + g)), 1];
  }, 2);
}
const ridge = (base, amp, freq, seed, oct = 5) => (nx) => base - amp * (fbm(nx * freq, 0.37, seed, oct) - 0.5) * 2;
const glowAt = (nx, ny, x, y, size) => Math.exp(-(((nx - x) ** 2 + (ny - y) ** 2) / (size * size)));
// a palm: a curved trunk and drooping fronds, as a distance (for silhouettes)
function palm(nx, ny, bx, by, h, lean) {
  let d = 9;
  let px = bx, py = by;
  const n = 8;
  for (let i = 1; i <= n; i++) {
    const t = i / n, qx = bx + lean * t * t, qy = by - h * t;
    d = Math.min(d, segDist(nx, ny, px, py, qx, qy) - 0.006 * (1.4 - t));
    px = qx; py = qy;
  }
  for (let f = 0; f < 7; f++) {
    const a = -Math.PI + (f / 6) * Math.PI, len = 0.07 + 0.02 * Math.sin(f * 2.3);
    let fx = px, fy = py;
    for (let s = 1; s <= 4; s++) {
      const t = s / 4, gx = px + Math.cos(a) * len * t, gy = py + Math.sin(a) * len * t * 0.6 + t * t * 0.035;
      d = Math.min(d, segDist(nx, ny, fx, fy, gx, gy) - 0.006 * (1 - t));
      fx = gx; fy = gy;
    }
  }
  return d;
}
// a dead tree: a trunk splitting into crooked branches, from a seed
function deadTree(seed, bx, by, h) {
  const rand = rng(seed), segs = [];
  const grow = (x, y, a, len, w, depth) => {
    const x2 = x + Math.cos(a) * len, y2 = y + Math.sin(a) * len;
    segs.push([x, y, x2, y2, w]);
    if (depth <= 0) return;
    const n = depth > 2 ? 2 : 1 + Math.floor(rand() * 2);
    for (let i = 0; i < n; i++) grow(x2, y2, a + (rand() - 0.5) * 1.3, len * (0.6 + rand() * 0.2), w * 0.65, depth - 1);
  };
  grow(bx, by, -Math.PI / 2 + (rand() - 0.5) * 0.2, h * 0.4, 0.012, 5);
  return (nx, ny) => {
    let d = 9;
    for (const [x, y, x2, y2, w] of segs) d = Math.min(d, segDist(nx, ny, x, y, x2, y2) - w);
    return d;
  };
}

const LANDS = {
  // a jungle shore at dusk: a teal sky going amber at the sea, far islands, the sea with the sun's track, palms
  Troll: (() => {
    const fog = [0.36, 0.55, 0.52];
    const palms = [[0.06, 0.8, 0.36, 0.08], [0.16, 0.84, 0.3, 0.05], [0.93, 0.82, 0.38, -0.09]];
    return land({
      seed: 11, fog,
      sky: (nx, ny) => {
        let c = mix([0.1, 0.26, 0.32], [0.98, 0.6, 0.32], smooth(0.15, 0.62, ny));
        c = mix(c, [1, 0.86, 0.55], glowAt(nx, ny, 0.62, 0.55, 0.12) * 0.9);
        const cl = smooth(0.55, 0.75, fbm(nx * 4, ny * 9, 3)) * (1 - smooth(0.3, 0.55, ny));
        return mix(c, [0.98, 0.7, 0.55], cl * 0.5);
      },
      layers: [
        { top: ridge(0.585, 0.03, 3, 21), fog: 0.55, color: () => [0.16, 0.3, 0.3] },
        { top: () => 0.62, fog: 0, color: (nx, ny, d) => {
          const base = mix([0.55, 0.45, 0.4], [0.06, 0.2, 0.24], smooth(0, 0.25, d));
          const track = Math.exp(-(((nx - 0.62) / (0.03 + d * 0.3)) ** 2)) * (vnoise(nx * 60, ny * 400, 5) > 0.55 ? 1 : 0.25);
          return mix(base, [1, 0.85, 0.55], track * 0.8);
        } },
        { top: (nx) => 0.86 + 0.02 * Math.sin(nx * 9) , fog: 0, color: (nx, ny) => mix([0.55, 0.45, 0.32], [0.3, 0.24, 0.17], (ny - 0.86) * 5) },
      ],
      extra: (nx, ny, c) => {
        let d = 9;
        for (const [bx, by, h, lean] of palms) d = Math.min(d, palm(nx, ny, bx, by, h, lean));
        // low jungle growth at either side, its top ragged, falling away towards the middle
        const side = Math.min(nx, 1 - nx);
        const brush = ny > 0.7 + 0.08 * fbm(nx * 14, 1, 4) + 0.9 * Math.max(0, side - 0.1) ? 1 : 0;
        const s = Math.max(1 - smooth(0, 0.004, d), brush);
        return mix(c, [0.04, 0.08, 0.07], s);
      },
    });
  })(),
  // red canyons under a hot sky: layered red walls, flat tops, dust in the air
  Orc: (() => {
    const fog = [0.78, 0.45, 0.28];
    const mesa = (base, amp, freq, seed) => (nx) => base - amp * smooth(0.45, 0.55, fbm(nx * freq, 0.2, seed, 3));
    return land({
      seed: 12, fog,
      sky: (nx, ny) => {
        const c = mix([0.5, 0.2, 0.12], [1, 0.62, 0.3], smooth(0, 0.6, ny));
        return mix(c, [1, 0.9, 0.62], glowAt(nx, ny, 0.3, 0.35, 0.16) * 0.8);
      },
      layers: [
        { top: mesa(0.56, 0.1, 3, 31), fog: 0.62, color: () => [0.5, 0.2, 0.12] },
        { top: mesa(0.62, 0.14, 2.2, 32), fog: 0.38, color: (nx, ny, d) => mix([0.62, 0.24, 0.12], [0.42, 0.14, 0.08], fbm(nx * 3, ny * 30, 6, 3)) },
        // the near canyon walls, either side, the middle left open behind the hero
        { top: (nx) => (nx < 0.26 ? 0.28 + nx * 0.9 : nx > 0.74 ? 0.28 + (1 - nx) * 0.9 : 1) + 0.02 * fbm(nx * 12, 0.3, 33, 3), fog: 0.05,
          color: (nx, ny) => mix([0.42, 0.14, 0.07], [0.22, 0.07, 0.04], fbm(nx * 4, ny * 40, 7, 3)) },
        { top: (nx) => 0.84 + 0.02 * fbm(nx * 6, 0, 8), fog: 0.1, color: (nx, ny) => mix([0.55, 0.28, 0.15], [0.32, 0.14, 0.07], (ny - 0.84) * 5) },
      ],
    });
  })(),
  // golden plains and tall mesas: wide sky, far flat-topped hills, grass running to the foot
  Tauren: (() => {
    const fog = [0.82, 0.72, 0.52];
    return land({
      seed: 13, fog,
      sky: (nx, ny) => {
        let c = mix([0.38, 0.55, 0.75], [0.98, 0.86, 0.6], smooth(0.05, 0.62, ny));
        const cl = smooth(0.52, 0.72, fbm(nx * 3, ny * 7, 9)) * (1 - smooth(0.35, 0.6, ny));
        c = mix(c, [1, 0.96, 0.88], cl * 0.7);
        return mix(c, [1, 0.95, 0.8], glowAt(nx, ny, 0.75, 0.5, 0.15) * 0.6);
      },
      layers: [
        { top: (nx) => 0.6 - 0.11 * smooth(0.5, 0.56, fbm(nx * 4, 0.1, 41, 3)), fog: 0.6, color: () => [0.55, 0.38, 0.3] },
        { top: (nx) => 0.64 - 0.035 * Math.sin(nx * 5 + 1), fog: 0.35, color: () => [0.62, 0.55, 0.28] },
        { top: (nx) => 0.7 - 0.03 * Math.sin(nx * 3.5 + 2), fog: 0.12, color: (nx, ny) =>
          mix([0.72, 0.6, 0.28], [0.42, 0.36, 0.14], smooth(0.7, 1, ny) + (fbm(nx * 40, ny * 8, 12, 3) - 0.5) * 0.5) },
      ],
      extra: (nx, ny, c) => {
        // a lone rock pillar on the left
        const inP = Math.abs(nx - 0.12 - (0.62 - ny) * 0.02) < 0.028 + (ny - 0.3) * 0.02 && ny > 0.3 + 0.01 * Math.sin(nx * 300);
        return inP ? mix(mix([0.5, 0.3, 0.22], [0.3, 0.17, 0.12], fbm(nx * 30, ny * 50, 14, 3)), fog, 0.25) : c;
      },
    });
  })(),
  // a gloomy forest of dead trees: a grey-green sky, a pale moon, mist between the trunks
  Forsaken: (() => {
    const fog = [0.36, 0.42, 0.37];
    const trees = [deadTree(71, 0.1, 0.92, 0.62), deadTree(72, 0.88, 0.9, 0.7), deadTree(73, 0.24, 0.78, 0.36),
      deadTree(74, 0.74, 0.76, 0.32)];
    return land({
      seed: 14, fog,
      sky: (nx, ny) => {
        let c = mix([0.12, 0.14, 0.13], [0.42, 0.48, 0.42], smooth(0, 0.7, ny));
        c = mix(c, [0.85, 0.9, 0.8], glowAt(nx, ny, 0.68, 0.2, 0.035) * 0.9 + glowAt(nx, ny, 0.68, 0.2, 0.12) * 0.2);
        const cl = smooth(0.45, 0.7, fbm(nx * 3, ny * 6, 15));
        return mix(c, [0.25, 0.3, 0.27], cl * 0.5);
      },
      layers: [
        { top: ridge(0.6, 0.04, 6, 51, 4), fog: 0.6, color: () => [0.12, 0.15, 0.13] },
        { top: ridge(0.68, 0.03, 8, 52, 4), fog: 0.35, color: () => [0.1, 0.12, 0.1] },
        { top: (nx) => 0.82 + 0.02 * fbm(nx * 7, 0, 53), fog: 0.1, color: (nx, ny) => mix([0.16, 0.18, 0.15], [0.07, 0.08, 0.07], (ny - 0.82) * 5) },
      ],
      extra: (nx, ny, c) => {
        let d = 9;
        for (const t of trees) d = Math.min(d, t(nx, ny));
        c = mix(c, [0.05, 0.06, 0.05], 1 - smooth(0, 0.004, d));
        const mist = smooth(0.45, 0.7, fbm(nx * 4 + 3, ny * 10, 16)) * Math.exp(-(((ny - 0.74) / 0.08) ** 2));
        return mix(c, [0.55, 0.62, 0.56], mist * 0.55);
      },
    });
  })(),
  // a floating isle high above the clouds: bright sky, a sea of cloud below, far floating rocks, thin spires
  Skyborne: (() => {
    const fog = [0.7, 0.8, 0.95];
    const rock = (cx, cy, w, h) => (nx, ny) => {
      const x = (nx - cx) / w;
      if (Math.abs(x) > 1) return false;
      const top = cy - 0.01 * Math.sqrt(1 - x * x);
      const bottom = cy + h * (1 - x * x) * (0.7 + 0.3 * fbm(nx * 30, 0.5, 61, 3));
      return ny >= top && ny <= bottom;
    };
    const isles = [[rock(0.16, 0.42, 0.08, 0.12), 0.5], [rock(0.86, 0.36, 0.06, 0.09), 0.55], [rock(0.7, 0.52, 0.03, 0.05), 0.65]];
    return land({
      seed: 15, fog,
      sky: (nx, ny) => {
        let c = mix([0.2, 0.42, 0.78], [0.78, 0.88, 1], smooth(0, 0.7, ny));
        c = mix(c, [1, 0.97, 0.88], glowAt(nx, ny, 0.5, 0.22, 0.2) * 0.55);
        const streak = smooth(0.55, 0.75, fbm(nx * 2, ny * 14, 17)) * (1 - smooth(0.4, 0.6, ny));
        return mix(c, [1, 1, 1], streak * 0.5);
      },
      layers: [
        { top: (nx) => 0.7 + 0.03 * (fbm(nx * 5, 0.2, 62) - 0.5), fog: 0, color: (nx, ny, d) =>
          mix([0.98, 0.98, 1], [0.7, 0.78, 0.92], smooth(0.4, 0.8, fbm(nx * 8, ny * 14, 63)) * 0.8 + d * 0.6) },
        // the isle the hero stands on: grass at its rim, rock below, cut off by the frame's foot
        { top: (nx) => 0.86 + 0.012 * (fbm(nx * 9, 0.6, 66, 3) - 0.5), fog: 0, color: (nx, ny, d) =>
          d < 0.008 + 0.006 * fbm(nx * 40, 0.2, 67, 2) ? [0.3, 0.48, 0.3]
            : mix([0.5, 0.46, 0.5], [0.3, 0.27, 0.32], fbm(nx * 20, ny * 30, 64, 3)) },
      ],
      extra: (nx, ny, c) => {
        for (const [inside, f] of isles) {
          if (inside(nx, ny)) c = mix(mix([0.45, 0.42, 0.48], [0.28, 0.26, 0.3], fbm(nx * 40, ny * 40, 65, 3)), fog, f);
        }
        // two thin spires on the far isles
        for (const [sx, sy, h] of [[0.16, 0.41, 0.12], [0.86, 0.355, 0.08]]) {
          const w = 0.004 * (1 - (sy - ny) / h);
          if (ny < sy && ny > sy - h && Math.abs(nx - sx) < w + 0.0015) c = mix([0.85, 0.85, 0.95], fog, 0.4);
          c = mix(c, [0.7, 0.9, 1], glowAt(nx, ny, sx, sy - h, 0.012) * 0.8);
        }
        return c;
      },
    });
  })(),
  // mountains under a twilight sky: for every other race
  Neutral: (() => {
    const fog = [0.42, 0.42, 0.56];
    return land({
      seed: 16, fog,
      sky: (nx, ny) => {
        let c = mix([0.08, 0.1, 0.22], [0.75, 0.5, 0.55], smooth(0.05, 0.65, ny));
        const star = hash(Math.floor(nx * 300), Math.floor(ny * 300), 3) > 0.996 ? (1 - smooth(0.1, 0.45, ny)) : 0;
        c = mix(c, [1, 1, 1], star * 0.8);
        return mix(c, [1, 0.8, 0.6], glowAt(nx, ny, 0.5, 0.62, 0.18) * 0.5);
      },
      layers: [
        { top: ridge(0.52, 0.12, 2.5, 81), fog: 0.6, color: () => [0.25, 0.25, 0.38] },
        { top: ridge(0.62, 0.1, 3.5, 82), fog: 0.38, color: () => [0.18, 0.17, 0.28] },
        { top: ridge(0.74, 0.06, 5, 83), fog: 0.15, color: (nx, ny) => mix([0.15, 0.14, 0.2], [0.08, 0.07, 0.1], fbm(nx * 10, ny * 10, 84, 3)) },
        { top: (nx) => 0.86 + 0.01 * Math.sin(nx * 14), fog: 0.05, color: () => [0.1, 0.09, 0.12] },
      ],
    });
  })(),
};

const FILES = [
  ['CharChevron', CHEVRON, 32, 32, true],
  ['CharBadge', BADGE, 128, 128],
  ['CharFalloff', FALLOFF, 256, 256],
  ['CharEmber', EMBER, 32, 32, true],
  ['CharSnow', SNOW, 32, 32, true],
  ['CharWisp', WISP, 128, 128, true],
  ['CharRunes', RUNES, 256, 256, true],
];
const PAINTINGS = Object.entries(LANDS).map(([race, px]) => [`CharLand${race}`, px, 512, 512]);

for (const [name, px, w, h] of FILES) writeFile(join(media, `${name}.tga`), tga(px, w, h));
if (args.includes('--stand-ins')) for (const [name, px, w, h] of PAINTINGS) writeFile(join(media, `${name}.tga`), tga(px, w, h, 24));

// The preview: the small ones in a row, then the paintings in two rows, on the game's dark grey; light (drawn white)
// shown in gold.
const pv = args.indexOf('--preview');
if (pv >= 0) {
  const GAP = 16, ZOOM = 2, W = 3 * 512 + 4 * GAP, H = GAP + 256 + GAP + 2 * (512 + GAP);
  const sheet = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) sheet.set([38, 36, 34, 255], i * 4);
  const put = (px, w, h, ox, oy, light, z = 1) => {
    for (let y = 0; y < h * z; y++) for (let x = 0; x < w * z; x++) {
      const s = (Math.floor(y / z) * w + Math.floor(x / z)) * 4, d = ((oy + y) * W + ox + x) * 4, a = px[s + 3] / 255;
      const tint = light ? [1, 0.84, 0.52] : [1, 1, 1];
      for (let c = 0; c < 3; c++) {
        const v = px[s + c] * tint[c];
        sheet[d + c] = Math.round(light ? Math.min(255, sheet[d + c] + v * a) : v * a + sheet[d + c] * (1 - a));
      }
    }
  };
  let ox = GAP;
  for (const [, px, w, h, light] of FILES) {
    const z = w <= 32 ? 4 : w <= 128 ? ZOOM : 1;
    put(px, w, h, ox, GAP, light, z);
    ox += w * z + GAP;
  }
  PAINTINGS.forEach(([, px], i) => put(px, 512, 512, GAP + (i % 3) * (512 + GAP), GAP + 256 + GAP + Math.floor(i / 3) * (512 + GAP)));
  writeFile(join(args[pv + 1], 'char-art-preview.png'), png(W, H, sheet));
}
