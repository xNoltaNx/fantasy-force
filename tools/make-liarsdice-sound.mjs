// FantasyForce Tavern Liar's Dice audio suite (RpLd*.ogg): 14 cue families (21 stereo 44.1 kHz OGG Vorbis files)
// designed for multiplayer tavern pacing and dramatic showdown moments in Key of G (matching RpDr*.ogg v2: warm
// plucked/bowed Cello & Double Bass, Timpani, Djembe, Male Choir, and real foley — zero brass horns/trumpets).
// All real studio recordings from E:\SoundLibrary (Sonniss, Kenney CC0, and NI Maschine/Battery strictly layered
// inside designed composite SFX — never exported raw or solo, per NI EULA 3.7). Zero synthesized tones, offline render.
//
// Usage:
//   node tools/make-liarsdice-sound.mjs --work <dir-outside-repo> --media addon/FantasyForce/Media

import { existsSync, mkdirSync, mkdtempSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW2, add2, bal, biquad, both, dB, deinterleave, ease, ffmpeg, hp, hz, level2, limit2, loudness, lp, lu2,
  mulberry, readF32, reverb2, sideOverMid, soften, st, vari, width, writeF32,
} from './sound-kit.mjs';

const argv = process.argv.slice(2);
const opt = (name, dflt) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : dflt; };
const here = join(dirname(fileURLToPath(import.meta.url)), '..');

function work(sub = '') {
  const dir = opt('--work');
  if (!dir) throw new Error('--work <dir> is required (a folder outside this repo)');
  if (resolve(dir).toLowerCase().startsWith(resolve(here).toLowerCase())) {
    throw new Error('--work must be outside this repo');
  }
  return sub ? join(dir, sub) : dir;
}

const SL = 'E:\\SoundLibrary';
const NI_M = 'E:\\Native Instruments\\Maschine 2 Factory Library Library\\Samples\\Instruments\\Strings';
const NI_B = 'E:\\Native Instruments\\Battery 4 Factory Library\\Samples';
const SON17 = `${SL}\\sonniss\\2017\\x\\Sonniss.com - GDC 2017 - Game Audio Bundle Part 1of9\\Sonniss.com - GDC 2017 - Game Audio Bundle Part 1of9\\Articulated Sounds - Dice`;
const SON15 = `${SL}\\sonniss\\2015\\x\\sonniss`;
const SON19 = `${SL}\\sonniss\\2019\\x\\Part2\\Sonniss.com - GDC 2019 - Game Audio Bundle Part 2of8`;
const KEN_C = `${SL}\\kenney\\x\\casino-audio\\Audio`;
const KEN_R = `${SL}\\kenney\\x\\rpg-audio\\Audio`;
const KEN_I = `${SL}\\kenney\\x\\impact-sounds\\Audio`;

const SRC = {
  // Real dice & tavern foley (Sonniss + Kenney CC0)
  'dice-shake-1': `${KEN_C}\\dice-shake-1.ogg`,
  'dice-shake-2': `${KEN_C}\\dice-shake-2.ogg`,
  'dice-shake-3': `${KEN_C}\\dice-shake-3.ogg`,
  'dice-throw-1': `${KEN_C}\\dice-throw-1.ogg`,
  'dice-throw-2': `${KEN_C}\\dice-throw-2.ogg`,
  'dice-throw-3': `${KEN_C}\\dice-throw-3.ogg`,
  'dice-grab-1': `${KEN_C}\\dice-grab-1.ogg`,
  'dice-grab-2': `${KEN_C}\\dice-grab-2.ogg`,
  'dice-felt-5': `${SON17}\\DICE on Felt, Throw and Roll, Standard, 5 Five Dice, v2.wav`,
  'dice-wood-2': `${SON17}\\DICE on Hard Wood, Throw and Roll , Standard, 2 Two Dice, v1.wav`,
  'dice-one': `${SON17}\\DICE on Neoprene, Throw and Roll, Mini, 1 One Die, v2.wav`,
  'chip-lay-1': `${KEN_C}\\chip-lay-1.ogg`,
  'chip-lay-2': `${KEN_C}\\chip-lay-2.ogg`,
  'chip-lay-3': `${KEN_C}\\chip-lay-3.ogg`,
  'chips-col-1': `${KEN_C}\\chips-collide-1.ogg`,
  'chips-col-2': `${KEN_C}\\chips-collide-2.ogg`,
  'leather-drop': `${KEN_R}\\dropLeather.ogg`,
  'leather-belt1': `${KEN_R}\\beltHandle1.ogg`,
  'leather-belt2': `${KEN_R}\\beltHandle2.ogg`,
  'wood-heavy-0': `${KEN_I}\\impactWood_heavy_000.ogg`,
  'wood-heavy-1': `${KEN_I}\\impactWood_heavy_001.ogg`,
  'wood-heavy-2': `${KEN_I}\\impactWood_heavy_002.ogg`,
  'wood-light-0': `${KEN_I}\\impactWood_light_000.ogg`,
  'bell-0': `${KEN_I}\\impactBell_heavy_000.ogg`,
  'bell-2': `${KEN_I}\\impactBell_heavy_002.ogg`,
  'bell-3': `${KEN_I}\\impactBell_heavy_003.ogg`,
  'bone-crack-18': `${SON15}\\Membrans - Bone Crackings Sound Pack 01\\Bone Cracking 18.wav`,
  'bone-crack-34': `${SON15}\\Membrans - Bone Crackings Sound Pack 01\\Bone Cracking 34.wav`,
  'wood-snap-13': `${SON19}\\Matt Script - You Me & Debris\\wood_breaking_cracking_snapping_breaking_peeling_bones_break_snap_crack_13.wav`,

  // NI studio instruments — strictly layered inside composite foley+music tavern SFX (never raw/solo)
  'pizz-31': `${NI_M}\\Strings Pizzicato Samples\\CBass Pizzi 31.wav`,   // G1
  'pizz-38': `${NI_M}\\Strings Pizzicato Samples\\CFades Pizzi 38.wav`,  // D2
  'pizz-42': `${NI_M}\\Strings Pizzicato Samples\\Cello Pizzi 42.wav`,   // F#2
  'pizz-44': `${NI_M}\\Strings Pizzicato Samples\\Cello Pizzi 44.wav`,   // G#2
  'pizz-45': `${NI_M}\\Strings Pizzicato Samples\\Cello Pizzi 45.wav`,   // A2
  'pizz-47': `${NI_M}\\Strings Pizzicato Samples\\Cello Pizzi 47.wav`,   // B2
  'pizz-48': `${NI_M}\\Strings Pizzicato Samples\\Cello Pizzi 48.wav`,   // C3
  'pizz-50': `${NI_M}\\Strings Pizzicato Samples\\CFades Pizzi 50.wav`,  // D3
  'pizz-54': `${NI_M}\\Strings Pizzicato Samples\\CFades Pizzi 54.wav`,  // F#3
  'pizz-56': `${NI_M}\\Strings Pizzicato Samples\\Viola Pizzi 56.wav`,   // G#3
  'marc-g1': `${NI_M}\\Marcato Strings Samples\\Marcato Strings G1.wav`,
  'marc-g2': `${NI_M}\\Marcato Strings Samples\\Marcato Strings G2.wav`,
  'marc-d2': `${NI_M}\\Marcato Strings Samples\\Marcato Strings D2.wav`,
  'marc-c2': `${NI_M}\\Marcato Strings Samples\\Marcato Strings C2.wav`,
  'marc-a1': `${NI_M}\\Marcato Strings Samples\\Marcato Strings A1.wav`,
  'timp-1': `${NI_B}\\Drums\\Mallet Drum\\Timpani Dragon 1.wav`,
  'timp-2': `${NI_B}\\Drums\\Mallet Drum\\Timpani Dragon 2.wav`,
  'timp-4': `${NI_B}\\Drums\\Mallet Drum\\Timpani Dragon 4.wav`,
  'djembe-1': `${NI_B}\\Drums\\Hand Drum\\Djembe AfroShop 1.wav`,
  'djembe-3': `${NI_B}\\Drums\\Hand Drum\\Djembe AfroShop 3.wav`,
  'wood-slam-ni': `${NI_B}\\Drums\\Wooden\\Wood Slam.wav`,
  'choir-1': `${NI_B}\\One Shots\\Vocal\\Choir Exile 1.wav`,
  'choir-2': `${NI_B}\\One Shots\\Vocal\\Choir Exile 2.wav`,
};

let tmp;
const cache2 = new Map();
const WIDEST = -5.5;

function read2(key, from = 0, len = 1) {
  const ck = `${key}|${from}|${len}`;
  if (!cache2.has(ck)) {
    const srcPath = SRC[key];
    if (!srcPath || !existsSync(srcPath)) throw new Error(`Missing source ${key}: ${srcPath}`);
    const out = join(tmp, 'read2.f32');
    ffmpeg(['-ss', String(Math.max(0, from)), '-t', String(len), '-i', srcPath, ...RAW2.slice(2), ...RAW2.slice(0, 2), out]);
    cache2.set(ck, deinterleave(readF32(out)));
  }
  return cache2.get(ck);
}

const eqs = (x, list) => list.reduce((y, [f, q, db]) => biquad(y, 'peaking', f, q, db), x);

function lowSide([l, r], f = 500, g = -10) {
  const s = l.map((v, i) => (v - r[i]) / 2);
  const lo = lp(lp(s, f, 0.54), f, 1.31);
  const k = dB(g) - 1;
  return [l.map((v, i) => v + k * lo[i]), r.map((v, i) => v - k * lo[i])];
}

function shape2(p, a, h, e) {
  const n = Math.min(p[0].length, Math.round(e * R));
  const out = [new Float32Array(n), new Float32Array(n)];
  for (let i = 0; i < n; i++) {
    const t = i / R;
    const env = (a > 0 ? ease(t / a) : 1) * (t < h ? 1 : ease((e - t) / Math.max(1e-4, e - h)));
    out[0][i] = p[0][i] * env;
    out[1][i] = p[1][i] * env;
  }
  return out;
}

const NOTE = (name) => Math.round(69 + 12 * Math.log2(hz(name) / 440));

function instrument(samples, dflt = {}) {
  return (note, len, j = 0, o = {}) => {
    const m = NOTE(note);
    const s = samples.reduce((b, x) => (Math.abs(x[1] - m) < Math.abs(b[1] - m) ? x : b));
    const from = o.from ?? s[2] ?? dflt.from ?? 0;
    const a = o.a ?? dflt.a ?? 0.004;
    const hold = o.hold ?? dflt.hold ?? 0.45;
    const rate = st(m - s[1] + j);
    const readLen = len * rate * 1.15 + 0.10;
    return lowSide(shape2(both(read2(s[0], from, readLen), (x) => vari(x, rate)), a, len * hold, len));
  };
}

const foley = (key, from, len, { semis = 0, a = 0.003, hold = 0.65, lo = 50, hi = 8500, eq = null, crest = 0 } = {}) => {
  const rate = st(semis);
  let p = shape2(both(read2(key, from, len * rate + 0.06), (x) => vari(x, rate)), a, len * hold, len);
  p = both(p, (x) => {
    let y = lo > 0 ? hp(x, lo) : x;
    if (eq) y = eqs(y, eq);
    if (hi > 0) y = lp(lp(y, hi, 0.54), hi, 1.31);
    if (crest > 0) y = soften(y, crest);
    return y;
  });
  return p;
};

const drum = (key, len, semis = 0, from = 0, a = 0.001) =>
  width(shape2(both(read2(key, from, len * st(semis) * 1.15 + 0.1), (x) => hp(vari(x, st(semis)), 32)), a, len * 0.35, len), 0.45);

const put = (bus, at, rel, sig, p = 0) => add2(bus, bal(level2(sig, rel), p), at);

const PIZZ = instrument([
  ['pizz-31', 31], ['pizz-38', 38], ['pizz-42', 42], ['pizz-44', 44], ['pizz-45', 45],
  ['pizz-47', 47], ['pizz-48', 48], ['pizz-50', 50], ['pizz-54', 54], ['pizz-56', 56],
], { a: 0.003, hold: 0.40 });

const MARC = instrument([
  ['marc-g1', 31], ['marc-a1', 33], ['marc-c2', 36], ['marc-d2', 38], ['marc-g2', 43],
], { a: 0.012, hold: 0.50 });

const CUES = {
  // 1. Synchronized cup shake (3 multi-take variants: chunky bone dice inside thick stitched leather)
  cup_shake: {
    file: 'RpLdCupShake', takes: 3, spread: 0.45, len: 0.68, level: -17.4, room: [0.38, 0.11, 0.66], top: 6800,
    build(bus, take, j) {
      const kShake = `dice-shake-${take}`;
      put(bus, 0.000, 0, foley(kShake, 0.06, 0.62, { semis: j, lo: 130, hi: 5800, eq: [[620, 1.1, 2.2]] }), -0.10);
      put(bus, 0.030, -4, foley('leather-belt1', 0.00, 0.24, { semis: -1.5 + j * 0.5, lo: 110, hi: 4200 }), 0.15);
      put(bus, 0.220, -3, foley('dice-wood-2', 0.02, 0.36, { semis: -2.0 + j, lo: 200, hi: 5200 }), 0.08);
      put(bus, 0.380, -6, foley('leather-belt2', 0.02, 0.24, { semis: 1.0, lo: 120, hi: 4200 }), -0.14);
    },
  },

  // 2. Heavy synchronized oak-table leather cup slam at round start
  cup_slam: {
    file: 'RpLdCupSlam', takes: 1, len: 0.56, level: -15.6, room: [0.44, 0.14, 0.62], top: 7200,
    build(bus) {
      put(bus, 0.000, 0, foley('wood-heavy-0', 0.00, 0.30, { semis: -3.0, lo: 45, hi: 3800, eq: [[140, 0.9, 3.5]] }), 0);
      put(bus, 0.002, -2, foley('leather-drop', 0.00, 0.34, { semis: -1.5, lo: 80, hi: 4500 }), -0.10);
      put(bus, 0.000, -5, drum('wood-slam-ni', 0.32, -2.5), 0.08);
      put(bus, 0.004, -7, drum('timp-1', 0.42, -1.0), 0);
      // Muffled bone dice bouncing inside the slammed cup
      put(bus, 0.035, -5, foley('dice-felt-5', 0.04, 0.44, { semis: -1.0, lo: 220, hi: 4600 }), 0.14);
    },
  },

  // 3. Subtle private cup peek
  cup_peek: {
    file: 'RpLdCupPeek', takes: 1, len: 0.30, level: -22.8, room: [0.30, 0.09, 0.68], top: 6200,
    build(bus) {
      put(bus, 0.000, 0, foley('leather-belt1', 0.00, 0.22, { semis: 1.5, lo: 180, hi: 4800 }), -0.08);
      put(bus, 0.045, -5, foley('dice-one', 0.02, 0.18, { semis: 1.0, lo: 300, hi: 5600 }), 0.10);
    },
  },

  // 4. Bid placements: 3 escalating tension tiers (Low / Mid / High)
  bid_low: {
    file: 'RpLdBidLow', takes: 1, len: 0.44, level: -18.0, room: [0.38, 0.12, 0.65], top: 7200,
    build(bus) {
      put(bus, 0.000, 0, foley('chip-lay-1', 0.00, 0.22, { semis: -1.5, lo: 180, hi: 6000 }), -0.10);
      put(bus, 0.015, -4, foley('wood-light-0', 0.00, 0.20, { semis: -1.0, lo: 90, hi: 4400 }), 0.08);
      put(bus, 0.010, -6, PIZZ('G2', 0.38), -0.15);
      put(bus, 0.010, -10, PIZZ('G1', 0.40), 0);
    },
  },

  bid_mid: {
    file: 'RpLdBidMid', takes: 1, len: 0.50, level: -16.8, room: [0.42, 0.13, 0.64], top: 7400,
    build(bus) {
      put(bus, 0.000, 0, foley('chips-col-1', 0.00, 0.26, { semis: 0.5, lo: 220, hi: 6600 }), -0.12);
      put(bus, 0.008, -2, foley('wood-heavy-1', 0.00, 0.22, { semis: 0.0, lo: 80, hi: 4600 }), 0.10);
      put(bus, 0.012, -5, PIZZ('D3', 0.42), 0.18);
      put(bus, 0.012, -7, PIZZ('G2', 0.42), -0.16);
      put(bus, 0.000, -9, drum('djembe-1', 0.28, -1.0), 0);
    },
  },

  bid_high: {
    file: 'RpLdBidHigh', takes: 1, len: 0.68, level: -15.2, room: [0.48, 0.15, 0.60], top: 7600,
    build(bus) {
      put(bus, 0.000, 0, foley('wood-heavy-2', 0.00, 0.26, { semis: -2.0, lo: 55, hi: 4400, eq: [[180, 0.9, 3.0]] }), 0);
      put(bus, 0.010, -2, foley('chips-col-2', 0.00, 0.28, { semis: 2.0, lo: 260, hi: 7000 }), 0.16);
      put(bus, 0.005, -5, drum('timp-2', 0.52, 0.5), 0);
      put(bus, 0.020, -4, MARC('D2', 0.56), -0.18);
      put(bus, 0.020, -5, PIZZ('F#3', 0.48), 0.22);
      put(bus, 0.040, -9, MARC('G1', 0.58), 0);
    },
  },

  // 5. THE SIGNATURE MOMENT: Dramatic "LIAR!" tavern gavel slam + dark shock chord
  call_liar: {
    file: 'RpLdCallLiar', takes: 1, len: 1.15, level: -13.2, room: [0.56, 0.17, 0.58], top: 7800,
    build(bus) {
      // Heavy fist/gavel slam on oak table
      put(bus, 0.000, 0, foley('wood-heavy-0', 0.00, 0.34, { semis: -4.0, lo: 40, hi: 3600, eq: [[120, 0.8, 4.0]] }), 0);
      put(bus, 0.002, -1, drum('wood-slam-ni', 0.40, -3.5), -0.06);
      put(bus, 0.000, -2, drum('timp-1', 0.95, -2.0), 0);
      // Rattling coins/cups on the table from the shockwave
      put(bus, 0.035, -7, foley('chips-col-1', 0.00, 0.30, { semis: -1.5, lo: 300, hi: 6200 }), 0.25);
      put(bus, 0.045, -8, foley('dice-throw-2', 0.00, 0.32, { lo: 250, hi: 5200 }), -0.22);
      // Dramatic dark Warcraft tavern shock chord (G1 + Bb1 + C#2 tritone marcato strings, zero horns!)
      put(bus, 0.015, -3, MARC('G1', 0.95), 0);
      put(bus, 0.020, -4, MARC('A#1', 0.90), -0.26);
      put(bus, 0.025, -4.5, MARC('C#2', 0.88), 0.26);
      put(bus, 0.060, -8, foley('choir-1', 0.12, 0.85, { semis: -1.0, a: 0.05, hold: 0.50, lo: 110, hi: 3400 }), 0);
    },
  },

  // 6. THE CLUTCH MOMENT: "SPOT ON!" brass tavern bell + warm gilded chord
  call_exact: {
    file: 'RpLdCallExact', takes: 1, len: 1.05, level: -13.8, room: [0.54, 0.16, 0.60], top: 8200,
    build(bus) {
      // Crisp antique brass bell ring + table tap
      put(bus, 0.000, -1, foley('bell-2', 0.00, 0.70, { semis: 2.0, lo: 300, hi: 8000 }), 0.08);
      put(bus, 0.005, -4, foley('bell-0', 0.00, 0.90, { semis: 5.0, lo: 400, hi: 8000 }), -0.14);
      put(bus, 0.000, -4, foley('wood-heavy-1', 0.00, 0.24, { semis: -1.5, lo: 55, hi: 3600 }), 0);
      put(bus, 0.000, -6, drum('timp-4', 0.70, 0.0), 0);
      // Shimmering open fifth (G2 + D3 + G3 pizzicato + warm choir swell)
      put(bus, 0.015, -4, PIZZ('G2', 0.75), -0.22);
      put(bus, 0.035, -4, PIZZ('D3', 0.75), 0.22);
      put(bus, 0.065, -3.5, PIZZ('G3', 0.80), 0);
      put(bus, 0.050, -8, foley('choir-2', 0.15, 0.82, { semis: 1.0, a: 0.06, hold: 0.50, lo: 130, hi: 3800 }), 0);
    },
  },

  // 7. Cup Lift during seat-by-seat Showdown reveal
  cup_lift: {
    file: 'RpLdCupLift', takes: 1, len: 0.42, level: -17.8, room: [0.38, 0.11, 0.65], top: 7000,
    build(bus) {
      put(bus, 0.000, 0, foley('leather-belt2', 0.00, 0.26, { semis: 2.0, lo: 140, hi: 5200 }), -0.12);
      put(bus, 0.045, -2, foley('dice-felt-5', 0.00, 0.34, { semis: 1.5, lo: 220, hi: 6200 }), 0.14);
      put(bus, 0.055, -7, PIZZ('D2', 0.30), 0);
    },
  },

  // 8. 6-step Ascending Musical Pip-Count Ladder (G2 -> A2 -> Bb2 -> C3 -> D3 -> G3)
  count_1: {
    file: 'RpLdCount1', takes: 1, len: 0.34, level: -17.0, room: [0.40, 0.12, 0.66], top: 7600,
    build(bus) {
      put(bus, 0.000, -1, foley('dice-one', 0.00, 0.18, { semis: 0.0, lo: 260, hi: 6800 }), -0.08);
      put(bus, 0.006, -2, PIZZ('G2', 0.30), 0.06);
    },
  },
  count_2: {
    file: 'RpLdCount2', takes: 1, len: 0.34, level: -16.6, room: [0.40, 0.12, 0.66], top: 7800,
    build(bus) {
      put(bus, 0.000, -1, foley('dice-one', 0.00, 0.18, { semis: 1.5, lo: 260, hi: 7000 }), -0.08);
      put(bus, 0.006, -2, PIZZ('A2', 0.30), 0.06);
    },
  },
  count_3: {
    file: 'RpLdCount3', takes: 1, len: 0.36, level: -16.2, room: [0.42, 0.13, 0.65], top: 7800,
    build(bus) {
      put(bus, 0.000, -1, foley('chip-lay-2', 0.00, 0.18, { semis: 1.0, lo: 260, hi: 7200 }), -0.10);
      put(bus, 0.006, -1.5, PIZZ('A#2', 0.32), 0.08);
    },
  },
  count_4: {
    file: 'RpLdCount4', takes: 1, len: 0.36, level: -15.8, room: [0.44, 0.13, 0.64], top: 8000,
    build(bus) {
      put(bus, 0.000, -1, foley('chip-lay-3', 0.00, 0.18, { semis: 2.0, lo: 280, hi: 7400 }), -0.10);
      put(bus, 0.006, -1.5, PIZZ('C3', 0.32), 0.10);
    },
  },
  count_5: {
    file: 'RpLdCount5', takes: 1, len: 0.38, level: -15.4, room: [0.46, 0.14, 0.62], top: 8200,
    build(bus) {
      put(bus, 0.000, -1, foley('chips-col-1', 0.00, 0.20, { semis: 2.5, lo: 300, hi: 7600 }), -0.10);
      put(bus, 0.006, -1, PIZZ('D3', 0.34), 0.10);
      put(bus, 0.008, -7, PIZZ('G2', 0.32), -0.14);
    },
  },
  count_6: {
    file: 'RpLdCount6', takes: 1, len: 0.44, level: -14.8, room: [0.48, 0.15, 0.60], top: 8400,
    build(bus) {
      put(bus, 0.000, -1, foley('bell-3', 0.00, 0.26, { semis: 4.0, lo: 450, hi: 8200 }), 0.12);
      put(bus, 0.005, -2, foley('chips-col-2', 0.00, 0.20, { semis: 3.0, lo: 320, hi: 7800 }), -0.10);
      put(bus, 0.006, -1, PIZZ('G3', 0.38), 0.08);
      put(bus, 0.008, -5, PIZZ('D3', 0.36), -0.14);
    },
  },

  // 9. Die Shatter (losing a die after caught bluff / wrong call)
  die_shatter: {
    file: 'RpLdDieShatter', takes: 1, len: 0.86, level: -14.0, room: [0.48, 0.15, 0.62], top: 7600,
    build(bus) {
      // Crisp bone/stone crack + splintering debris
      put(bus, 0.000, 0, foley('bone-crack-18', 0.00, 0.42, { semis: 1.0, lo: 140, hi: 7200, eq: [[1800, 1.0, 2.5]] }), -0.06);
      put(bus, 0.025, -2, foley('wood-snap-13', 0.04, 0.45, { semis: 2.0, lo: 220, hi: 7400 }), 0.14);
      put(bus, 0.110, -5, foley('dice-throw-3', 0.00, 0.38, { semis: -2.0, lo: 220, hi: 5600 }), -0.18);
      // Heavy tragic low descending bass pizzicato (Bb1 -> G1) + timpani thump
      put(bus, 0.000, -5, drum('timp-2', 0.50, -3.0), 0);
      put(bus, 0.020, -4, PIZZ('A#1', 0.38), -0.14);
      put(bus, 0.230, -3, PIZZ('G1', 0.56), 0);
      put(bus, 0.230, -6, MARC('G1', 0.55), 0.12);
    },
  },

  // 10. Die Regain (Spot On! clutch rescue)
  die_gain: {
    file: 'RpLdDieGain', takes: 1, len: 0.88, level: -14.8, room: [0.50, 0.16, 0.60], top: 8200,
    build(bus) {
      put(bus, 0.000, -2, foley('bell-2', 0.00, 0.48, { semis: 5.0, lo: 450, hi: 8000 }), 0.14);
      put(bus, 0.030, -4, foley('dice-grab-1', 0.00, 0.32, { lo: 260, hi: 6200 }), -0.16);
      // Rising G-major warm cello triad (G2 -> B2 -> D3 -> G3)
      put(bus, 0.010, -4, PIZZ('G2', 0.45), -0.20);
      put(bus, 0.110, -3.5, PIZZ('B2', 0.45), 0.10);
      put(bus, 0.210, -3, PIZZ('D3', 0.55), 0.22);
      put(bus, 0.310, -2.5, PIZZ('G3', 0.52), 0);
      put(bus, 0.310, -6, drum('timp-4', 0.48, 2.0), 0);
    },
  },

  // 11. Subtle Tension Heartbeat Pulse (final 5s of candle fuse / 1v1 Sudden Death)
  tension_beat: {
    file: 'RpLdTensionBeat', takes: 1, len: 0.52, level: -20.5, room: [0.42, 0.12, 0.68], top: 3200,
    build(bus) {
      put(bus, 0.000, 0, drum('djembe-3', 0.22, -6.0), 0);
      put(bus, 0.175, -3.5, drum('djembe-3', 0.26, -7.5), 0);
      put(bus, 0.000, -8, drum('timp-1', 0.34, -5.0), 0);
    },
  },

  // 12. 1v1 Sudden Death Dramatic Banner Cue (down to the final two players!)
  sudden_death: {
    file: 'RpLdSuddenDeath', takes: 1, len: 1.35, level: -13.5, room: [0.58, 0.18, 0.56], top: 7400,
    build(bus) {
      put(bus, 0.000, -1, drum('timp-1', 0.42, -2.0), -0.10);
      put(bus, 0.220, 0, drum('timp-2', 1.05, -2.0), 0);
      put(bus, 0.220, -3, foley('wood-heavy-0', 0.00, 0.32, { semis: -4.0, lo: 45, hi: 3200 }), 0);
      put(bus, 0.230, -3, MARC('G1', 1.05), 0);
      put(bus, 0.240, -4.5, MARC('D2', 1.00), -0.22);
      put(bus, 0.260, -6, foley('choir-1', 0.10, 1.00, { semis: -2.0, a: 0.08, hold: 0.52, lo: 100, hi: 3200 }), 0.14);
    },
  },
};

function renderTake(name, cue, take) {
  const rnd = mulberry(7919 * name.length + 67 * take + 31);
  const bag = (cue.takes ?? 1) > 1;
  const j = bag && take > 1 ? (rnd() * 2 - 1) * (cue.spread ?? 0.3) : 0;
  const lift = bag && take > 1 ? (rnd() * 2 - 1) * 0.4 : 0;

  const n = Math.round(cue.len * R);
  const bus = [new Float32Array(n), new Float32Array(n)];
  cue.build(bus, take, j);

  const [room, wet, damp] = cue.room;
  const pre = Math.round(0.014 * R);
  const mono = bus[0].map((v, i) => (v + bus[1][i]) / 2);
  const hall = reverb2(mono, room, damp);
  let y = bus.map((x, c) => x.map((v, i) => v + (i >= pre ? wet * hall[c][i - pre] : 0)));

  const wide = sideOverMid(y);
  y = width(y, wide > WIDEST ? dB(WIDEST - wide) : 1, 120);
  y = both(y, (x) => lp(lp(hp(x, 28), cue.top, 0.54), cue.top, 1.31));

  const fi = Math.min(88, Math.floor(n * 0.1));
  const fo = Math.min(Math.floor(n * 0.3), Math.max(Math.round(0.035 * R), Math.round(0.18 * n)));
  for (const x of y) {
    for (let i = 0; i < fi; i++) x[i] *= ease(i / fi);
    for (let i = 0; i < fo; i++) x[n - 1 - i] *= ease(i / fo);
  }

  const targetLu = cue.level + lift;
  const ceil = dB(-1.1);
  for (let pass = 0; pass < 4; pass++) {
    y = limit2(level2(y, targetLu), ceil);
    if (Math.abs(lu2(y) - targetLu) <= 0.15) break;
  }
  return y;
}

function encodeStereoOgg(p, outPath) {
  const wav = join(tmp, 'enc2.f32');
  const n = p[0].length;
  const inter = new Float32Array(n * 2);
  for (let i = 0; i < n; i++) { inter[2 * i] = p[0][i]; inter[2 * i + 1] = p[1][i]; }
  writeF32(wav, inter);
  ffmpeg([...RAW2, '-i', wav, '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '6', outPath]);
  return measure2(outPath);
}

function measure2(path) {
  const out = join(tmp, 'dec2.f32');
  ffmpeg(['-i', path, ...RAW2.slice(2), ...RAW2.slice(0, 2), out]);
  const p = deinterleave(readF32(out));
  const mag = p[0].map((v, i) => Math.max(Math.abs(v), Math.abs(p[1][i])));
  const top = mag.reduce((m, v) => Math.max(m, v), 0);
  let end = mag.length - 1;
  while (end > 0 && mag[end] < top * dB(-50)) end--;
  return { lu: lu2(p), tp: loudness(path).tp, len: (end + 1) / R, wide: sideOverMid(p), bytes: statSync(path).size, pcm: p };
}

function cueFiles(cue) {
  const n = cue.takes ?? 1;
  if (n === 1) return [[1, `${cue.file}.ogg`]];
  return Array.from({ length: n }, (_, i) => [i + 1, `${cue.file}${i + 1}.ogg`]);
}

function main() {
  const media = opt('--media') ?? work('out');
  mkdirSync(media, { recursive: true });
  mkdirSync(work(), { recursive: true });

  console.log(`Rendering Tavern Liar's Dice Audio Suite -> ${media}\n`);
  console.log('File'.padEnd(24) + 'Bytes'.padStart(9) + '  LUFS(200ms)'.padStart(12) + '  TruePeak'.padStart(11) + '   Len'.padStart(8) + '   Width'.padStart(10));
  console.log('-'.repeat(76));

  const placements = [];
  let cursor = 0.25;
  const mapLines = ["FantasyForce Tavern Liar's Dice Audio Showcase", '===============================================', ''];

  for (const [name, cue] of Object.entries(CUES)) {
    const startAt = cursor;
    const files = [];
    for (const [take, file] of cueFiles(cue)) {
      const outPath = join(media, file);
      const pcm = renderTake(name, cue, take);
      const m = encodeStereoOgg(pcm, outPath);
      placements.push({ at: cursor, pcm: m.pcm });
      files.push(file);
      cursor += m.pcm[0].length / R + 0.14;
      console.log(
        file.padEnd(24) +
        String(m.bytes).padStart(9) +
        `${m.lu.toFixed(1)} LUFS`.padStart(12) +
        `${m.tp.toFixed(1)} dBTP`.padStart(11) +
        `${m.len.toFixed(2)}s`.padStart(8) +
        `${m.wide.toFixed(1)} dB`.padStart(10),
      );
    }
    mapLines.push(`${startAt.toFixed(2)}s  ${name.padEnd(14)}  (${files.join(', ')})`);
    cursor += 0.45;
  }

  const reelN = Math.round((cursor + 0.3) * R);
  const reel = [new Float32Array(reelN), new Float32Array(reelN)];
  for (const pl of placements) add2(reel, pl.pcm, pl.at);
  const reelPath = work('liarsdice-audio-showcase.ogg');
  const reelM = encodeStereoOgg(limit2(reel, dB(-1.5)), reelPath);
  writeFileSync(work('showcase-map.txt'), mapLines.join('\n') + '\n', 'utf8');
  console.log(`\nShowcase reel -> ${reelPath} (${reelM.bytes} bytes, ${reelM.tp.toFixed(1)} dBTP)`);
}

tmp = mkdtempSync(join(tmpdir(), 'ld-sound-'));
try {
  main();
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
