// FantasyForce Tavern Deathroll audio suite (RpDr*.ogg): 12 cue families (19 stereo 44.1 kHz OGG Vorbis files) for
// the Warcraft tavern deathroll game. All real studio recordings (Sonniss #GameAudioGDC, Kenney CC0 Casino/RPG/Impact
// Audio, and Native Instruments orchestral/percussion libraries layered strictly inside our designed composite sounds —
// never exported raw or solo, per NI EULA 3.7). Zero synthesized tones, zero sound played out loud: everything renders
// offline via Node + ffmpeg + tools/sound-kit.mjs.
//
// Musical world: Key of G (matching RpWiz*.ogg) using Warcraft tavern instruments — drums (timpani, orchestral bass
// drum, djembe), low strings (pizzicato/staccato/sustain/tremolo cello and double bass), brass (trombones, muted
// trumpet, trumpets, low horns), subtle low male choir, plus authentic foley (bone/wood dice, leather cup, oak box lid
// and brass clasp, oak table knuckle knocks, gold coin stacks/spins/rakes, and tavern mug clink).
//
// Usage (work folder MUST be outside this repo; raw recordings never enter git):
//   node tools/make-deathroll-sound.mjs --gather --work <dir>
//   node tools/make-deathroll-sound.mjs --work <dir> --media addon/FantasyForce/Media

import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW2, add2, bal, biquad, both, dB, deinterleave, ease, ffmpeg, hp, hz, level2, limit2, loudness, lp, lu2,
  mulberry, readF32, reverb2, sideOverMid, soften, st, vari, width, writeF32,
} from './sound-kit.mjs';

const argv = process.argv.slice(2);
const opt = (name, dflt) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : dflt; };
const hasFlag = (name) => argv.includes(name);
const here = join(dirname(fileURLToPath(import.meta.url)), '..');

function work(sub = '') {
  const dir = opt('--work');
  if (!dir) throw new Error('--work <dir> is required (a folder outside this repo)');
  if (resolve(dir).toLowerCase().startsWith(resolve(here).toLowerCase())) {
    throw new Error('--work must be outside this repo');
  }
  return sub ? join(dir, sub) : dir;
}

// ---------------------------------------------------------------------------------------------------------------
// Stereo reading, EQ, panning, instruments (same proven architecture as make-rp-sound.mjs)

let tmp;
const cache2 = new Map();

function read2(name, from = 0, len = 1) {
  const key = `${name}|${from}|${len}`;
  if (!cache2.has(key)) {
    const out = join(tmp, 'read2.f32');
    const srcPath = work(join('src', name));
    if (!existsSync(srcPath)) throw new Error(`missing source in work/src: ${srcPath}`);
    ffmpeg(['-ss', String(Math.max(0, from)), '-t', String(len), '-i', srcPath, ...RAW2.slice(2), ...RAW2.slice(0, 2), out]);
    cache2.set(key, deinterleave(readF32(out)));
  }
  return cache2.get(key);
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

function panSweep([l, r], p0, p1) {
  const n = l.length;
  const ol = new Float32Array(n), or = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const u = n > 1 ? i / (n - 1) : 0;
    const p = p0 + (p1 - p0) * ease(u);
    const a = ((p + 1) * Math.PI) / 4;
    ol[i] = l[i] * Math.cos(a) * Math.SQRT2;
    or[i] = r[i] * Math.sin(a) * Math.SQRT2;
  }
  return [ol, or];
}

const NOTE = (name) => Math.round(69 + 12 * Math.log2(hz(name) / 440));

function instrument(samples, dflt = {}) {
  return (note, len, j = 0, o = {}) => {
    const m = NOTE(note);
    const s = samples.reduce((b, x) => (Math.abs(x[1] - m) < Math.abs(b[1] - m) ? x : b));
    const from = o.from ?? s[2] ?? dflt.from ?? 0;
    const a = o.a ?? dflt.a ?? 0.004;
    const hold = o.hold ?? dflt.hold ?? 0.48;
    const baseRate = st(m - s[1] + j);
    const rate = o.sag ? (t) => baseRate * st(-o.sag * ease((t - len * 0.35) / Math.max(0.05, len * 0.55))) : baseRate;
    const readLen = len * (typeof rate === 'number' ? rate : baseRate) * 1.15 + 0.12;
    return lowSide(shape2(both(read2(s[0], from, readLen), (x) => vari(x, rate)), a, len * hold, len));
  };
}

const drum = (file, len, semis = 0, from = 0, a = 0.001) =>
  width(shape2(both(read2(file, from, len * st(semis) * 1.15 + 0.1), (x) => hp(vari(x, st(semis)), 30)), a, len * 0.35, len), 0.45);

const timpani = (file, len, semis = 0.32) => drum(file, len, semis);

const foley = (file, from, len, { semis = 0, a = 0.003, hold = 0.65, lo = 50, hi = 8500, eq = null, crest = 0 } = {}) => {
  const rate = st(semis);
  let p = shape2(both(read2(file, from, len * rate + 0.06), (x) => vari(x, rate)), a, len * hold, len);
  p = both(p, (x) => {
    let y = lo > 0 ? hp(x, lo) : x;
    if (eq) y = eqs(y, eq);
    if (hi > 0) y = lp(lp(y, hi, 0.54), hi, 1.31);
    if (crest > 0) y = soften(y, crest);
    return y;
  });
  return p;
};

const put = (bus, at, rel, sig, p = 0) => add2(bus, bal(level2(sig, rel), p), at);

// ---------------------------------------------------------------------------------------------------------------
// Key-of-G Warcraft tavern instruments (NI samples, strictly layered inside designed composite SFX)

const PIZZ = instrument([
  ['bass-pizz-g1.wav', 31.05], ['bass-pizz-d2.wav', 38.05],
  ['cello-pizz-g1.wav', 42.95], ['cello-pizz-d2.wav', 50.05, 0.015],
  ['cello-pizz-g2.wav', 54.85, 0.008], ['cello-pizz-a2.wav', 57.1, 0.04],
  ['cello-pizz-b2.wav', 59.0, 0.02], ['cello-pizz-d3.wav', 61.95, 0.01],
], { a: 0.003, hold: 0.42 });

const STACC = instrument([
  ['bass-stacc-g1.wav', 31.1, 0.035],
  ['cello-stacc-g1.wav', 43.0], ['cello-stacc-d2.wav', 50.1, 0.02], ['cello-stacc-g2.wav', 55.1],
], { a: 0.003, hold: 0.42 });

const SUS = instrument([
  ['bass-sus-g1.wav', 31.05], ['bass-sus-d2.wav', 38.05],
  ['cello-sus-g1.wav', 43.0], ['cello-sus-a#1.wav', 46.0], ['cello-sus-b1.wav', 47.0],
  ['cello-sus-c2.wav', 48.0], ['cello-sus-d2.wav', 49.95], ['cello-sus-g2.wav', 55.05],
], { from: 0.30, a: 0.06, hold: 0.55 });

const TREM = instrument([
  ['bass-trem-g1.wav', 31.05], ['bass-trem-d2.wav', 38.05],
], { from: 0.25, a: 0.08, hold: 0.55 });

const TROMBONE = instrument([
  ['trombone-g1.wav', 42.95, 0.022], ['trombone-bb1.wav', 45.95, 0.02],
  ['trombone-db2.wav', 48.9, 0.008], ['trombone-e2.wav', 51.9, 0.024],
  ['trombone-g2.wav', 54.9, 0.02],
], { a: 0.008, hold: 0.50 });

const TRUMPET = instrument([
  ['trumpet-g2.wav', 55.0, 0.04], ['trumpet-bb2.wav', 57.9, 0.03],
  ['trumpet-db3.wav', 61.0, 0.08], ['trumpet-g3.wav', 67.0, 0.02],
], { from: 0.02, a: 0.005, hold: 0.50 });

const MTRUMPET = instrument([
  ['mtrumpet-g2.wav', 55.0, 0.03], ['mtrumpet-bb2.wav', 58.0, 0.03],
  ['mtrumpet-db3.wav', 61.0, 0.03],
], { a: 0.015, hold: 0.50 });

const HORN = instrument([
  ['horn-f#2.wav', 42.05], ['horn-c3.wav', 48.05],
], { from: 0.02, a: 0.012, hold: 0.55 });

const CHOIR = instrument([
  ['choir-male-g1.wav', 43.0], ['choir-male-b1.wav', 47.0],
  ['choir-male-d2.wav', 50.25], ['choir-male-g2.wav', 55.0],
], { from: 0.5, a: 0.06, hold: 0.55 });

// ---------------------------------------------------------------------------------------------------------------
// Cue definitions (12 cue families -> 19 OGG files)
// Every cue specifies its exact target K-weighted loudest-200ms LUFS, length, tavern room impulse, top cutoff,
// and layered build function.

const CUES = {
  open: {
    file: 'RpDrOpen', takes: 1, len: 0.78, level: -17.0, room: [0.46, 0.14, 0.62], top: 7500,
    build(bus) {
      // Brass latch unclicking + oak dice-box lid lifting
      put(bus, 0.000, -1, foley('box-latch-chess.wav', 0.055, 0.22, { lo: 180, hi: 6200, hold: 0.55 }), -0.15);
      put(bus, 0.030, -2, foley('box-domino.wav', 0.005, 0.42, { semis: -1.5, lo: 90, hi: 5800, eq: [[320, 0.9, 2.5]] }), 0.05);
      // Oak lid settling solidly on the tavern table
      put(bus, 0.120, -2, foley('wood-heavy-k0.ogg', 0.000, 0.24, { semis: -2.0, lo: 55, hi: 3800 }), -0.08);
      put(bus, 0.125, -5, foley('box-chest-close.wav', 1.050, 0.28, { semis: 1.5, lo: 70, hi: 3200 }), 0.08);
      // Soft leather pouch & coin rustle inside the opened box
      put(bus, 0.180, -7, foley('leather-handle-k1.ogg', 0.058, 0.26, { lo: 160, hi: 5200 }), 0.22);
      put(bus, 0.210, -10, foley('coins-sack.wav', 0.195, 0.25, { lo: 500, hi: 6500 }), 0.30);
      // Warm subtle G-minor plucked cello/bass pickup (Warcraft tavern low strings, no harp!)
      put(bus, 0.190, -7, PIZZ('G2', 0.45), -0.25);
      put(bus, 0.285, -8, PIZZ('A#2', 0.40), 0.15);
      put(bus, 0.370, -6, PIZZ('D3', 0.38), 0.28);
      put(bus, 0.190, -11, PIZZ('G1', 0.50), 0);
    },
  },

  close: {
    file: 'RpDrClose', takes: 1, len: 0.36, level: -22.5, room: [0.34, 0.09, 0.68], top: 6500,
    build(bus) {
      // Oak lid closing solidly
      put(bus, 0.000, 0, foley('book-close-k.ogg', 0.062, 0.18, { semis: -2.0, lo: 65, hi: 4200, eq: [[240, 0.9, 2.5]] }), -0.05);
      put(bus, 0.004, -3, foley('wood-med-k0.ogg', 0.000, 0.18, { semis: -2.5, lo: 60, hi: 3200 }), 0.05);
      // Crisp brass clasp clicking shut
      put(bus, 0.062, -1, foley('box-latch-chess.wav', 0.292, 0.18, { lo: 220, hi: 5600, hold: 0.45 }), 0.12);
      put(bus, 0.068, -6, foley('latch-metal-k.ogg', 0.036, 0.14, { semis: -1.0, lo: 350, hi: 5200, hold: 0.45 }), -0.10);
      // Tiny muted low-wood tail (grounded)
      put(bus, 0.010, -13, PIZZ('G1', 0.28), 0);
    },
  },

  offer: {
    file: 'RpDrOffer', takes: 1, len: 0.96, level: -16.5, room: [0.50, 0.15, 0.60], top: 7800,
    build(bus) {
      // Confident leather dice-cup thump onto heavy oak
      put(bus, 0.000, 0, foley('mug-wood-drop.wav', 2.648, 0.32, { semis: -2.5, lo: 55, hi: 4500, eq: [[180, 0.9, 3.0]] }), -0.15);
      put(bus, 0.004, -3, foley('leather-drop-k.ogg', 0.010, 0.26, { lo: 120, hi: 5000 }), -0.10);
      put(bus, 0.000, -9, drum('djembe-3-v2.wav', 0.30, -2.0), 0);
      // Crisp stack of gold coins dropped into the pot
      put(bus, 0.145, -1, foley('coins-drop-k1.ogg', 0.050, 0.45, { lo: 300, hi: 7500 }), 0.22);
      put(bus, 0.155, -3, foley('chips-stack-k1.ogg', 0.078, 0.18, { semis: -1.0, lo: 250, hi: 6500 }), 0.12);
      put(bus, 0.195, -5, foley('coins-hand-jingle.wav', 1.470, 0.34, { lo: 600, hi: 7500, hold: 0.55 }), 0.28);
      // Warm inviting brass & wood tavern flourish (G -> D fifth)
      put(bus, 0.150, -6, PIZZ('G2', 0.45), -0.20);
      put(bus, 0.155, -7, STACC('G1', 0.36), 0);
      put(bus, 0.315, -4, PIZZ('D3', 0.56), 0.24);
      put(bus, 0.315, -5, STACC('G2', 0.52), -0.20);
      put(bus, 0.320, -7, SUS('D2', 0.54, 0, { a: 0.04, hold: 0.55 }), 0.14);
      put(bus, 0.315, -9, timpani('timpani-g1-v1.wav', 0.50), 0);
      put(bus, 0.315, -8, PIZZ('D3', 0.52), 0.18);
    },
  },

  accept: {
    file: 'RpDrAccept', takes: 1, len: 0.78, level: -16.7, room: [0.48, 0.14, 0.62], top: 7800,
    build(bus) {
      // Matching stack of gold coins clinking beside the pot
      put(bus, 0.000, -1, foley('coins-drop-k2.ogg', 0.046, 0.28, { lo: 300, hi: 7500 }), -0.22);
      put(bus, 0.015, -3, foley('chips-stack-k3.ogg', 0.018, 0.22, { lo: 240, hi: 6500 }), -0.10);
      put(bus, 0.040, -6, foley('coins-hand-jingle.wav', 0.355, 0.22, { lo: 600, hi: 7500 }), 0.20);
      // Firm affirming double-tap on oak table
      put(bus, 0.155, -1, foley('wood-knock-door.wav', 0.568, 0.14, { semis: 1.0, lo: 80, hi: 4800, eq: [[340, 0.9, 2.5]] }), -0.12);
      put(bus, 0.285, 0, foley('wood-knock-door.wav', 0.868, 0.18, { semis: 2.0, lo: 80, hi: 5200, eq: [[360, 0.9, 2.5]] }), 0.12);
      // Upbeat fifth pickup (G -> D)
      put(bus, 0.155, -5, PIZZ('G2', 0.35), -0.22);
      put(bus, 0.155, -8, STACC('G1', 0.28), 0);
      put(bus, 0.285, -3, PIZZ('D3', 0.45), 0.22);
      put(bus, 0.290, -6.5, SUS('D2', 0.44, 0, { a: 0.03, hold: 0.50 }), 0.18);
      put(bus, 0.285, -10, timpani('timpani-d2-v2.wav', 0.36), 0);
      put(bus, 0.285, -7, STACC('G2', 0.42), -0.15);
    },
  },

  shake: {
    file: 'RpDrShake', takes: 3, spread: 0.45, len: 0.62, level: -17.3, room: [0.40, 0.12, 0.66], top: 6800,
    build(bus, take, j) {
      // 3 distinct tactile bone/wood dice rattling inside a thick leather cup + wrist-toss flick at end
      const mainTakes = [
        ['dice-shake-k1.ogg', 0.312, 0.50, -1.2],
        ['dice-shake-k2.ogg', 0.516, 0.52, -0.6],
        ['dice-shake-k3.ogg', 0.400, 0.51, -1.6],
      ];
      const [file, from, dur, semi] = mainTakes[take - 1];
      const rattle = panSweep(
        foley(file, from, dur, { semis: semi + j, lo: 120, hi: 6400, eq: [[450, 0.9, 2.8], [2600, 1.0, 1.5]], crest: 10 }),
        take === 2 ? 0.25 : -0.25,
        take === 2 ? -0.20 : 0.22,
      );
      put(bus, 0.000, 0, rattle, 0);

      // Thick leather cup + bone-wood weight underneath (immediate attack on press)
      const woodLayer = [
        ['box-shake-wood.wav', 0.352, 0.34, -2.0],
        ['box-shake-wood.wav', 1.535, 0.34, -1.0],
        ['dice-felt-5.wav', 0.142, 0.36, -2.5],
      ][take - 1];
      put(bus, 0.000, -4, foley(woodLayer[0], woodLayer[1], woodLayer[2], { semis: woodLayer[3] + j, lo: 100, hi: 3800 }), take === 2 ? -0.15 : 0.15);

      const leatherLayer = [
        ['leather-handle-k1.ogg', 0.064],
        ['leather-handle-k2.ogg', 0.084],
        ['leather-rustle.wav', 0.180],
      ][take - 1];
      put(bus, 0.000, -7, foley(leatherLayer[0], leatherLayer[1], 0.36, { lo: 150, hi: 4200 }), 0);

      // Subtle wrist-toss flick at the end of the shake
      const flickAt = [0.43, 0.45, 0.44][take - 1];
      put(bus, flickAt, -6, foley('leather-rustle.wav', 0.18 + 0.05 * take, 0.15, { semis: 2.0 + j, lo: 220, hi: 5200, hold: 0.45 }), 0.18);
      put(bus, flickAt + 0.02, -5, foley('dice-wood-2.wav', 0.055, 0.12, { semis: 1.0 + j, lo: 200, hi: 6000, hold: 0.35 }), -0.12);
    },
  },

  tick: {
    file: 'RpDrTick', takes: 3, spread: 0.35, len: 0.15, level: -22.5, room: [0.30, 0.08, 0.72], top: 6000,
    build(bus, take, j) {
      // Crisp carved-ivory / hardwood tile snap-lock clack; softened highs < 6 kHz so 3-4 rapid ticks feel silky!
      if (take === 1) {
        put(bus, 0.000, 0, foley('tile-backgammon.wav', 0.002, 0.12, { semis: -1.5 + j, lo: 160, hi: 5600, eq: [[1200, 1.0, 2.0]], crest: 8 }), -0.08);
        put(bus, 0.000, -7, foley('wood-light-k0.ogg', 0.000, 0.10, { semis: -1.0 + j, lo: 120, hi: 3200 }), 0.08);
      } else if (take === 2) {
        put(bus, 0.000, 0, foley('tile-place.wav', 0.000, 0.11, { semis: 0.5 + j, lo: 160, hi: 5600, eq: [[1100, 1.0, 2.0]], crest: 8 }), 0.08);
        put(bus, 0.002, -6, foley('tile-esm-piece.wav', 0.006, 0.11, { semis: -2.0 + j, lo: 150, hi: 4800, crest: 8 }), -0.08);
      } else {
        put(bus, 0.000, 0, foley('tile-scrabble.wav', 0.835, 0.12, { semis: -1.0 + j, lo: 160, hi: 5500, eq: [[1250, 1.0, 2.0]], crest: 8 }), 0.04);
        put(bus, 0.000, -7, foley('wood-med-k1.ogg', 0.000, 0.10, { semis: 1.5 + j, lo: 130, hi: 3200 }), -0.06);
      }
    },
  },

  land_safe: {
    file: 'RpDrLandSafe', takes: 3, spread: 0.35, len: 0.68, level: -16.5, room: [0.46, 0.14, 0.62], top: 7500,
    build(bus, take, j) {
      // Heavy bone dice clattering & settling solidly onto felt-lined oak table + subtle reassuring brass/wood accent
      if (take === 1) {
        put(bus, 0.000, 0, foley('dice-wood-2.wav', 0.052, 0.52, { semis: -1.5 + j, lo: 90, hi: 6800, eq: [[420, 0.9, 2.0]] }), -0.10);
        put(bus, 0.012, -4, foley('dice-felt-5.wav', 0.138, 0.42, { semis: -0.5 + j, lo: 100, hi: 5500 }), 0.15);
        put(bus, 0.000, -7, foley('wood-med-k0.ogg', 0.000, 0.22, { semis: -2.0 + j, lo: 60, hi: 3200 }), 0);
        put(bus, 0.050, -8, PIZZ('G2', 0.48, j), -0.20);
        put(bus, 0.055, -10, STACC('G1', 0.42, j), 0.22);
      } else if (take === 2) {
        put(bus, 0.000, 0, foley('dice-table-multi.wav', 0.135, 0.52, { semis: -1.2 + j, lo: 90, hi: 6800, eq: [[420, 0.9, 2.0]] }), 0.08);
        put(bus, 0.018, -5, foley('dice-throw-k1.ogg', 0.028, 0.38, { semis: -1.0 + j, lo: 110, hi: 5800 }), -0.16);
        put(bus, 0.000, -7, foley('wood-med-k1.ogg', 0.000, 0.22, { semis: -1.5 + j, lo: 60, hi: 3200 }), 0);
        put(bus, 0.050, -8, PIZZ('D3', 0.46, j), 0.20);
        put(bus, 0.055, -10, STACC('G1', 0.42, j), -0.20);
      } else {
        put(bus, 0.000, 0, foley('dice-table-multi.wav', 2.355, 0.50, { semis: -1.8 + j, lo: 90, hi: 6800, eq: [[420, 0.9, 2.0]] }), -0.06);
        put(bus, 0.010, -5, foley('dice-board-9.wav', 0.003, 0.48, { semis: -1.0 + j, lo: 110, hi: 5800 }), 0.14);
        put(bus, 0.000, -8, foley('wood-heavy-k1.ogg', 0.000, 0.22, { semis: -2.0 + j, lo: 60, hi: 3200 }), 0);
        put(bus, 0.050, -8, PIZZ('B2', 0.46, j), -0.18);
        put(bus, 0.055, -10, STACC('D2', 0.42, j), 0.20);
      }
    },
  },

  land_tense: {
    file: 'RpDrLandTense', takes: 2, spread: 0.20, len: 1.12, level: -13.5, room: [0.58, 0.19, 0.56], top: 7500,
    build(bus, take, j) {
      // Heavy dice drop on oak + deep timpani heartbeat (lub-DUB!) + taut bowed double-bass/cello tension swell in G minor
      const diceFile = take === 1 ? ['dice-wood-2.wav', 0.055] : ['dice-table-multi.wav', 0.138];
      put(bus, 0.000, 1.5, foley(diceFile[0], diceFile[1], 0.48, { semis: -2.2 + j, lo: 90, hi: 7000, eq: [[420, 0.9, 2.5], [2200, 1.0, 2.5]] }), -0.08);
      put(bus, 0.000, -3, foley('wood-heavy-k0.ogg', 0.000, 0.24, { semis: -3.0 + j, lo: 55, hi: 3600 }), 0.08);
      // Timpani heartbeat: lub-DUB!
      const beat2 = take === 1 ? 0.34 : 0.31;
      put(bus, 0.015, -1.5, timpani('timpani-g1-v2.wav', 0.65), 0);
      put(bus, 0.015, -6, drum('gran-cassa-2.wav', 0.55), 0);
      put(bus, beat2, -3.5, timpani('timpani-g1-v1.wav', 0.72), 0);
      put(bus, beat2, -8, drum('gran-cassa-2.wav', 0.50, -1.0), 0);
      // Taut bowed double-bass tremolo + cello sustain tension swell in G minor
      put(bus, 0.060, -4, TREM('G1', 1.02, j, { a: 0.26, hold: 0.65 }), -0.18);
      put(bus, 0.075, -5, TREM('D2', 1.00, j, { a: 0.30, hold: 0.65 }), 0.22);
      put(bus, 0.090, -3.5, SUS('G2', 0.98, j, { a: 0.32, hold: 0.62 }), -0.25);
      put(bus, 0.110, -5, SUS(take === 1 ? 'A#2' : 'C3', 0.96, j, { a: 0.34, hold: 0.62 }), 0.28);
      put(bus, 0.140, -9, TROMBONE('G1', 0.90, j, { a: 0.35, hold: 0.60 }), 0);
    },
  },

  land_coinflip: {
    file: 'RpDrCoinflip', takes: 1, len: 1.38, level: -12.9, room: [0.62, 0.21, 0.52], top: 8200,
    build(bus) {
      // 1-2 FINAL COINFLIP! Dramatic heavy dice land + sharp resonant metallic coin spin/ring + deep ominous timpani boom + suspended dark brass/cello chord
      put(bus, 0.000, -1, foley('dice-wood-2.wav', 0.052, 0.45, { semis: -3.0, lo: 80, hi: 6800 }), -0.15);
      put(bus, 0.000, -4, foley('wood-heavy-k0.ogg', 0.000, 0.25, { semis: -3.5, lo: 50, hi: 3200 }), 0);
      // Deep ominous timpani & orchestral bass drum boom
      put(bus, 0.008, 0, timpani('timpani-g1-v3.wav', 1.30), 0);
      put(bus, 0.008, -2, drum('gran-cassa-1.wav', 1.32), 0);
      // Sharp resonant metallic coin spin/ring on oak table (spinning out across the stereo field)
      const spin = panSweep(
        foley('coin-spin-wood.wav', 2.940, 1.08, { semis: 1.5, lo: 420, hi: 8000, eq: [[2800, 1.1, 3.5], [5200, 1.0, 2.0]], hold: 0.72 }),
        -0.18,
        0.32,
      );
      put(bus, 0.032, -1, spin, 0);
      put(bus, 0.036, -7, foley('coin-spin-wood.wav', 0.398, 0.55, { semis: 4.0, lo: 900, hi: 8000, hold: 0.65 }), -0.25);
      // Suspended dark brass & bowed cello/double-bass chord holding its breath (G - D - Bb - Eb suspense!)
      put(bus, 0.045, -4, TREM('G1', 1.28, 0, { a: 0.16, hold: 0.68 }), -0.20);
      put(bus, 0.055, -5, TROMBONE('G1', 1.26, 0, { a: 0.12, hold: 0.65 }), 0);
      put(bus, 0.065, -7, HORN('D3', 1.22, 0, { a: 0.18, hold: 0.65 }), 0.25);
      put(bus, 0.080, -7, SUS('A#2', 1.22, 0, { a: 0.22, hold: 0.65 }), -0.28);
      put(bus, 0.100, -9, SUS('D#3', 1.18, 0, { a: 0.28, hold: 0.62 }), 0.30);
    },
  },

  nudge: {
    file: 'RpDrNudge', takes: 1, len: 0.56, level: -17.0, room: [0.42, 0.12, 0.64], top: 7500,
    build(bus) {
      // Playful double knuckle-rap on hollow oak tavern table
      put(bus, 0.000, 0, foley('wood-knock-door.wav', 0.578, 0.14, { semis: 1.5, lo: 80, hi: 5600, eq: [[380, 0.9, 3.0], [2200, 1.0, 2.5]] }), -0.14);
      put(bus, 0.148, 0, foley('wood-knock-door.wav', 0.878, 0.18, { semis: 2.5, lo: 80, hi: 5800, eq: [[400, 0.9, 3.0], [2300, 1.0, 2.5]] }), 0.10);
      // Faint impatient single coin spin-tap
      put(bus, 0.240, -4.5, foley('coin-spin-wood.wav', 5.056, 0.28, { semis: 1.0, lo: 500, hi: 7500, hold: 0.55 }), 0.28);
      // Tiny playful low-wood pizzicato poke
      put(bus, 0.150, -10, PIZZ('D3', 0.28), 0.18);
    },
  },

  win: {
    file: 'RpDrWin', takes: 1, len: 2.15, level: -10.9, room: [0.62, 0.19, 0.52], top: 8500,
    build(bus) {
      // VICTORY! Festive mug clink + triumphant gold coins cascading/raking + heroic Warcraft brass & low strings G-major cadence + subtle tavern cheering
      put(bus, 0.000, -3, foley('mug-clink.wav', 0.008, 0.55, { lo: 350, hi: 7200, eq: [[1800, 1.0, 2.0]] }), -0.32);
      // Upbeat heroic pickup on D into the big G-major triumph at 0.21s
      put(bus, 0.000, -5, timpani('timpani-d2-v2.wav', 0.35, 0), 0);
      put(bus, 0.000, -5, PIZZ('D3', 0.24), -0.18);
      put(bus, 0.000, -6, STACC('G1', 0.24), 0.18);
      put(bus, 0.000, -8, STACC('D2', 0.22), 0);

      // Gold coins cascading & raking across the oak table!
      const rake1 = panSweep(
        foley('coins-slide-wood.wav', 1.385, 1.05, { lo: 380, hi: 8200, eq: [[3200, 1.0, 2.5]], hold: 0.72 }),
        -0.35,
        0.35,
      );
      put(bus, 0.075, -2, rake1, 0);
      put(bus, 0.215, -3, foley('coins-drop-k1.ogg', 0.048, 0.72, { lo: 320, hi: 8000 }), 0.26);
      put(bus, 0.420, -6, foley('coins-hand-jingle.wav', 2.215, 0.60, { lo: 550, hi: 8000 }), -0.28);
      put(bus, 0.880, -8, foley('coins-slide-wood.wav', 8.400, 0.90, { lo: 450, hi: 7800, hold: 0.65 }), 0.20);

      // 0.210s: BIG G-MAJOR WARCRAFT TAVERN FANFARE LANDING
      const at = 0.210;
      put(bus, at, -1, timpani('timpani-g1-v3.wav', 1.85), 0);
      put(bus, at, -2, drum('gran-cassa-1.wav', 1.85), 0);
      put(bus, at, -3, SUS('G1', 1.75, 0, { a: 0.04, hold: 0.60 }), 0);
      put(bus, at, -5, SUS('D2', 1.70, 0, { a: 0.05, hold: 0.60 }), -0.18);
      put(bus, at, -4, STACC('G2', 0.90), 0.22);
      put(bus, at, -5, PIZZ('D3', 0.72), -0.28);
      put(bus, at, -4, SUS('G2', 1.72, 0, { a: 0.05, hold: 0.60 }), -0.25);
      put(bus, at + 0.010, -5, SUS('B2', 1.70, 0, { a: 0.06, hold: 0.60 }), 0.28);
      put(bus, at + 0.018, -5.5, SUS('D3', 1.65, 0, { a: 0.06, hold: 0.58 }), -0.12);
      // Warm heroic brass peak note at 0.48s (G4!)
      put(bus, at + 0.270, -5, PIZZ('G3', 0.90), 0.14);
      put(bus, at + 0.270, -6.5, SUS('G3', 1.35, 0, { a: 0.08, hold: 0.55 }), 0.16);
      put(bus, at + 0.270, -5.5, CHOIR('G2', 1.45, 0, { a: 0.06, hold: 0.60 }), -0.18);
      // Low strings + subtle warm male tavern choir underpinning
      put(bus, at, -4, STACC('G1', 0.90), 0);
      put(bus, at, -7, SUS('G2', 1.70, 0, { a: 0.05 }), -0.22);
      put(bus, at, -8, SUS('B2', 1.70, 0, { a: 0.05 }), 0.24);
      put(bus, at, -5.5, CHOIR('G1', 1.75, 0, { a: 0.06, hold: 0.62 }), 0);
      put(bus, at, -6.5, CHOIR('G2', 1.75, 0, { a: 0.06, hold: 0.62 }), 0);
      put(bus, at, -7.0, CHOIR('D2', 1.75, 0, { a: 0.06, hold: 0.62 }), -0.32);
      put(bus, at, -7.0, CHOIR('B1', 1.75, 0, { a: 0.06, hold: 0.62 }), 0.32);

      // Subtle roaring tavern cheer sparkle tucked warmly behind the brass
      put(bus, 0.240, -15, foley('crowd-cheer.wav', 0.280, 1.55, { lo: 380, hi: 4500, a: 0.12, hold: 0.55 }), 0);
    },
  },

  lose: {
    file: 'RpDrLose', takes: 1, len: 1.92, level: -11.1, room: [0.58, 0.19, 0.58], top: 7500,
    build(bus) {
      // ROLLED A 1 - BUST! Hollow wooden die tumble ("clack... clack... dull thud")
      put(bus, 0.000, -2, foley('die-throw-k2.ogg', 0.084, 0.18, { semis: -2.0, lo: 120, hi: 5800, crest: 10 }), -0.22);
      put(bus, 0.145, -3, foley('tile-backgammon.wav', 0.002, 0.15, { semis: -4.5, lo: 110, hi: 4800, crest: 10 }), -0.05);
      put(bus, 0.150, -5, foley('die-throw-k1.ogg', 0.154, 0.18, { semis: -3.0, lo: 110, hi: 5200, crest: 10 }), 0.06);
      // Final dull hollow thud as the 1 settles (rounded peak crest for clean headroom)
      put(bus, 0.310, -2, foley('wood-heavy-k0.ogg', 0.000, 0.28, { semis: -4.0, lo: 50, hi: 2800, eq: [[190, 0.9, 3.0]], crest: 8 }), 0);
      put(bus, 0.315, -3, timpani('timpani-g1-v1.wav', 0.85), 0);
      put(bus, 0.323, -5, drum('gran-cassa-2.wav', 0.65, -1.0), 0);

      // Mournful descending low cello & muted brass/trombone cadence in G minor (Bb -> A -> G)
      put(bus, 0.330, -3, SUS('A#2', 0.44, 0, { a: 0.03, hold: 0.65 }), -0.22);
      put(bus, 0.330, -4, MTRUMPET('A#3', 0.42, 0, { a: 0.02, hold: 0.60 }), 0.22);
      put(bus, 0.330, -5, TROMBONE('A#1', 0.44, 0, { a: 0.02, hold: 0.60 }), 0);

      put(bus, 0.650, -3, SUS('A2', 0.44, 0, { a: 0.03, hold: 0.65 }), -0.18);
      put(bus, 0.650, -4, MTRUMPET('A3', 0.42, 0, { a: 0.02, hold: 0.60 }), 0.18);
      put(bus, 0.650, -5, TROMBONE('A1', 0.44, 0, { a: 0.02, hold: 0.60 }), 0);

      // Deflated final low G minor sigh (with subtle pitch sag on muted brass)
      put(bus, 0.970, -2, SUS('G1', 0.90, 0, { a: 0.04, hold: 0.55 }), 0);
      put(bus, 0.970, -3, SUS('G2', 0.88, 0, { a: 0.04, hold: 0.55 }), -0.22);
      put(bus, 0.970, -3, TROMBONE('G1', 0.88, 0, { a: 0.03, hold: 0.52, sag: 0.35 }), 0);
      put(bus, 0.970, -5, MTRUMPET('G3', 0.84, 0, { a: 0.03, hold: 0.48, sag: 0.45 }), 0.24);
      put(bus, 0.970, -7, timpani('timpani-g1-v2.wav', 0.88, -0.1), 0);

      // Coins sliding away across the oak table to the winner!
      const slideAway = panSweep(
        foley('coins-slide-wood.wav', 2.660, 0.88, { lo: 400, hi: 7000, hold: 0.68 }),
        -0.05,
        0.58,
      );
      put(bus, 0.680, -4, slideAway, 0);
    },
  },
};

// ---------------------------------------------------------------------------------------------------------------
Object.assign(CUES, {
  ui_click: {
    file: 'RpDrUiClick', takes: 2, spread: 0.30, len: 0.14, level: -17.0, room: [0.30, 0.08, 0.70], top: 6800,
    build(bus, take, j) {
      // Warm tactile wooden-brass tavern latch click for utility buttons & cap chips
      if (take === 1) {
        put(bus, 0.000, 0, foley('box-latch-chess.wav', 0.058, 0.11, { semis: 1.5 + j, lo: 220, hi: 6200, hold: 0.45, crest: 8 }), -0.06);
        put(bus, 0.000, -4, foley('tile-backgammon.wav', 0.002, 0.09, { semis: 0.5 + j, lo: 160, hi: 5400, eq: [[1100, 1.0, 2.0]], crest: 8 }), 0.06);
        put(bus, 0.002, -7, foley('wood-light-k0.ogg', 0.000, 0.08, { semis: -1.0 + j, lo: 110, hi: 3200 }), 0);
      } else {
        put(bus, 0.000, 0, foley('latch-metal-k.ogg', 0.036, 0.10, { semis: -0.5 + j, lo: 280, hi: 6200, hold: 0.45, crest: 8 }), 0.06);
        put(bus, 0.000, -3, foley('tile-place.wav', 0.000, 0.09, { semis: 1.0 + j, lo: 160, hi: 5400, eq: [[1200, 1.0, 2.0]], crest: 8 }), -0.06);
        put(bus, 0.002, -7, foley('wood-med-k1.ogg', 0.000, 0.08, { semis: 1.5 + j, lo: 120, hi: 3400 }), 0);
      }
    },
  },

  ui_coin: {
    file: 'RpDrUiCoin', takes: 2, spread: 0.30, len: 0.24, level: -16.0, room: [0.36, 0.10, 0.66], top: 8200,
    build(bus, take, j) {
      // Crisp tactile gold/silver coin clink when selecting a wager preset chip
      if (take === 1) {
        put(bus, 0.000, 0, foley('chips-stack-k1.ogg', 0.078, 0.15, { semis: 1.0 + j, lo: 340, hi: 7800, eq: [[3200, 1.0, 2.5]], crest: 8 }), -0.10);
        put(bus, 0.012, -2, foley('coins-drop-k2.ogg', 0.048, 0.19, { semis: 1.5 + j, lo: 480, hi: 8000, hold: 0.55 }), 0.14);
        put(bus, 0.025, -7, foley('coins-hand-jingle.wav', 0.360, 0.16, { semis: 0.5 + j, lo: 750, hi: 8000, hold: 0.50 }), 0.08);
      } else {
        put(bus, 0.000, 0, foley('chips-stack-k3.ogg', 0.018, 0.16, { semis: 0.5 + j, lo: 320, hi: 7800, eq: [[3000, 1.0, 2.5]], crest: 8 }), 0.10);
        put(bus, 0.010, -2, foley('coin-spin-wood.wav', 5.055, 0.18, { semis: 1.5 + j, lo: 520, hi: 8000, hold: 0.55 }), -0.12);
        put(bus, 0.022, -7, foley('coins-hand-jingle.wav', 0.935, 0.16, { semis: -0.5 + j, lo: 720, hi: 8000, hold: 0.50 }), -0.06);
      }
    },
  },

  ui_hover: {
    file: 'RpDrUiHover', takes: 1, len: 0.075, level: -23.5, room: [0.24, 0.06, 0.76], top: 4800,
    build(bus) {
      // Very soft, clean wooden tick on button hover - delicate and never fatiguing
      put(bus, 0.000, 0, foley('tile-esm-piece.wav', 0.006, 0.055, { semis: 3.0, lo: 260, hi: 4500, a: 0.004, hold: 0.35, crest: 6 }), 0);
      put(bus, 0.000, -5, foley('wood-light-k0.ogg', 0.000, 0.050, { semis: 2.5, lo: 180, hi: 3200, a: 0.004, hold: 0.35 }), 0);
    },
  },

  roll_press: {
    file: 'RpDrRollPress', takes: 1, len: 0.24, level: -14.0, room: [0.38, 0.11, 0.64], top: 6800,
    build(bus) {
      // Weighty brass-and-leather hero clasp thump for the big bottom Hero Roll button
      put(bus, 0.000, 0, foley('leather-drop-k.ogg', 0.010, 0.18, { semis: -1.5, lo: 90, hi: 5200, eq: [[220, 0.9, 2.8]], crest: 8 }), -0.08);
      put(bus, 0.000, -1.5, foley('wood-heavy-k0.ogg', 0.000, 0.20, { semis: -2.5, lo: 55, hi: 3400, eq: [[180, 0.9, 2.5]], crest: 8 }), 0.06);
      put(bus, 0.006, -2.5, foley('box-latch-chess.wav', 0.058, 0.14, { semis: -0.5, lo: 240, hi: 6400, hold: 0.50 }), 0.12);
      put(bus, 0.012, -5.5, foley('latch-metal-k.ogg', 0.036, 0.12, { semis: -1.5, lo: 320, hi: 6000, hold: 0.45 }), -0.10);
      put(bus, 0.000, -9, drum('djembe-3-v2.wav', 0.20, -2.5), 0);
    },
  },

  win_coins: {
    file: 'RpDrWinCoins', takes: 1, len: 1.52, level: -12.0, room: [0.54, 0.16, 0.56], top: 8600,
    build(bus) {
      // Sparkling metallic gold coin shower raining & bouncing across oak tabletop on WIN
      put(bus, 0.000, -1, foley('coins-drop-k1.ogg', 0.048, 0.62, { semis: 0.5, lo: 360, hi: 8400, eq: [[3600, 1.0, 2.5]] }), -0.34);
      put(bus, 0.095, -1, foley('coins-drop-k2.ogg', 0.046, 0.30, { semis: 1.5, lo: 420, hi: 8400 }), 0.28);
      put(bus, 0.165, -2, foley('coins-hand-jingle.wav', 1.475, 0.34, { semis: 1.0, lo: 600, hi: 8400 }), -0.18);
      const wave1 = panSweep(
        foley('coins-pouch-drop.wav', 0.470, 0.85, { semis: 1.0, lo: 360, hi: 8400, eq: [[3400, 1.0, 2.8]], hold: 0.72 }),
        -0.38,
        0.38,
      );
      put(bus, 0.220, -1.5, wave1, 0);
      put(bus, 0.410, -2.5, foley('coins-hand-jingle.wav', 2.215, 0.52, { semis: 0.0, lo: 550, hi: 8400, hold: 0.68 }), 0.32);
      put(bus, 0.560, -3.5, foley('coins-drop-k1.ogg', 0.052, 0.54, { semis: -0.5, lo: 380, hi: 8200 }), -0.26);
      const tailRake = panSweep(
        foley('coins-slide-wood.wav', 8.400, 0.78, { semis: 0.5, lo: 460, hi: 8200, hold: 0.64 }),
        0.26,
        -0.28,
      );
      put(bus, 0.640, -4, tailRake, 0);
      put(bus, 0.920, -6.5, foley('coin-spin-wood.wav', 0.400, 0.52, { semis: 2.0, lo: 650, hi: 8400, hold: 0.58 }), 0.16);
    },
  },

  lose_coins: {
    file: 'RpDrLoseCoins', takes: 1, len: 1.28, level: -12.5, room: [0.54, 0.18, 0.60], top: 7400,
    build(bus) {
      // Dramatic scattered coins clattering & rolling away across tavern wood + dark smoky bust thump on BUST
      put(bus, 0.000, -1, foley('wood-heavy-k1.ogg', 0.000, 0.28, { semis: -3.5, lo: 50, hi: 2800, eq: [[170, 0.9, 3.0]], crest: 8 }), 0);
      put(bus, 0.005, -3.5, drum('gran-cassa-2.wav', 0.62, -1.5), 0);
      put(bus, 0.025, -1.5, foley('coins-pouch-drop.wav', 4.280, 0.52, { semis: -2.0, lo: 280, hi: 6800, hold: 0.65 }), -0.16);
      const scatterAway = panSweep(
        foley('coins-slide-wood.wav', 2.660, 0.86, { semis: -1.5, lo: 340, hi: 6800, hold: 0.65 }),
        -0.08,
        0.62,
      );
      put(bus, 0.120, -1.5, scatterAway, 0);
      put(bus, 0.240, -3.5, foley('coins-drop-k2.ogg', 0.048, 0.28, { semis: -2.5, lo: 320, hi: 6500 }), 0.34);
      put(bus, 0.420, -4.5, foley('coins-drop-k2.ogg', 0.050, 0.26, { semis: -4.0, lo: 300, hi: 6000 }), -0.32);
      const straySpin = panSweep(
        foley('coin-spin-wood.wav', 1.560, 0.58, { semis: -2.0, lo: 420, hi: 6600, hold: 0.56 }),
        0.18,
        0.55,
      );
      put(bus, 0.580, -5.5, straySpin, 0);
    },
  },
});

// Mastering & encoding (true stereo 44.1 kHz OGG Vorbis -q:a 6, mono sub < 120 Hz, -1.5 dBTP soft limit)

const WIDEST = -4; // side at most 4 dB under mid above 150 Hz

function renderTake(name, cue, take) {
  const rnd = mulberry(9173 * name.length + 53 * take + 17);
  const bag = (cue.takes ?? 1) > 1;
  const j = bag && take > 1 ? (rnd() * 2 - 1) * (cue.spread ?? 0.3) : 0;
  const lift = bag && take > 1 ? (rnd() * 2 - 1) * 0.45 : 0;

  const n = Math.round(cue.len * R);
  const bus = [new Float32Array(n), new Float32Array(n)];
  cue.build(bus, take, j);

  // Warm wooden tavern room impulse/reverb (14 ms pre-delay keeps transients crisp!)
  const [room, wet, damp] = cue.room;
  const pre = Math.round(0.014 * R);
  const mono = bus[0].map((v, i) => (v + bus[1][i]) / 2);
  const hall = reverb2(mono, room, damp);
  let y = bus.map((x, c) => x.map((v, i) => v + (i >= pre ? wet * hall[c][i - pre] : 0)));

  // Mono-center sub-bass < 120 Hz and cap stereo width at WIDEST
  const wide = sideOverMid(y);
  y = width(y, wide > WIDEST ? dB(WIDEST - wide) : 1, 120);

  // Clean sub-rumble highpass + smooth 4-pole top rolloff
  y = both(y, (x) => lp(lp(hp(x, 28), cue.top, 0.54), cue.top, 1.31));

  // Clickless fade-in (2 ms) & clean tail fade-out (18% of length, min 35 ms)
  const fi = Math.min(88, Math.floor(n * 0.1));
  const fo = Math.min(Math.floor(n * 0.3), Math.max(Math.round(0.035 * R), Math.round(0.18 * n)));
  for (const x of y) {
    for (let i = 0; i < fi; i++) x[i] *= ease(i / fi);
    for (let i = 0; i < fo; i++) x[n - 1 - i] *= ease(i / fo);
  }

  // Target K-weighted loudest 200 ms LUFS (+9.5 dB boosted master) + clean -1.1 dBFS lookahead soft limiting
  const targetLu = cue.level + lift; const ceil = dB(-1.1);
  for (let pass = 0; pass < 4; pass++) { y = limit2(level2(y, targetLu), ceil); if (Math.abs(lu2(y) - targetLu) <= 0.15) break; }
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
  return {
    lu: lu2(p),
    tp: loudness(path).tp,
    len: (end + 1) / R,
    wide: sideOverMid(p),
    bytes: statSync(path).size,
    pcm: p,
  };
}

function cueFiles(cue) {
  const n = cue.takes ?? 1;
  if (n === 1) return [[1, `${cue.file}.ogg`]];
  return Array.from({ length: n }, (_, i) => [i + 1, `${cue.file}${i + 1}.ogg`]);
}

function main() {
  if (hasFlag('--gather')) {
    const list = JSON.parse(readFileSync(work('sources.json'), 'utf8'));
    const src = work('src');
    mkdirSync(src, { recursive: true });
    for (const [name, from] of Object.entries(list)) copyFileSync(from, join(src, name));
    console.log(`Gathered ${Object.keys(list).length} sources into ${src}`);
    if (!opt('--media')) return;
  }

  const media = opt('--media') ?? work('out');
  mkdirSync(media, { recursive: true });

  console.log(`Rendering Deathroll Tavern Audio Suite -> ${media}\n`);
  console.log('File'.padEnd(24) + 'Bytes'.padStart(9) + '  LUFS(200ms)'.padStart(12) + '  TruePeak'.padStart(11) + '   Len'.padStart(8) + '   Width'.padStart(10));
  console.log('-'.repeat(76));

  const rendered = [];
  const showcaseEntries = [];
  const onlyOpt = opt('--only', '');
  const fullOrder = ['open', 'close', 'offer', 'accept', 'shake', 'tick', 'land_safe', 'land_tense', 'land_coinflip', 'nudge', 'win', 'lose', 'ui_click', 'ui_coin', 'ui_hover', 'roll_press', 'win_coins', 'lose_coins'];
  const order = onlyOpt ? onlyOpt.split(',').map((s) => s.trim()).filter(Boolean) : fullOrder;

  for (const name of order) {
    const cue = CUES[name];
    const familyTakes = [];
    for (const [take, file] of cueFiles(cue)) {
      const outPath = join(media, file);
      const pcm = renderTake(name, cue, take);
      const m = encodeStereoOgg(pcm, outPath);
      rendered.push({ name, take, file, ...m });
      familyTakes.push({ file, pcm: m.pcm, dur: m.pcm[0].length / R });
      console.log(
        file.padEnd(24) +
        String(m.bytes).padStart(9) +
        `${m.lu.toFixed(1)} LUFS`.padStart(12) +
        `${m.tp.toFixed(1)} dBTP`.padStart(11) +
        `${m.len.toFixed(2)}s`.padStart(8) +
        `${m.wide.toFixed(1)} dB`.padStart(10),
      );
    }
    showcaseEntries.push({ name, takes: familyTakes });
  }

  // Render clean showcase preview reel outside the repo (<work>/deathroll-audio-showcase.ogg + showcase-map.txt)
  const gap = 0.60;
  const subGap = 0.14; // quick cascade spacing for ticks/shakes in preview
  let cursor = 0.25;
  const mapLines = ['FantasyForce Tavern Deathroll Audio Showcase Reel', '=================================================', ''];
  const placements = [];

  for (const fam of showcaseEntries) {
    const startAt = cursor;
    const files = [];
    for (let i = 0; i < fam.takes.length; i++) {
      const t = fam.takes[i];
      placements.push({ at: cursor, pcm: t.pcm });
      files.push(t.file);
      const spacing = fam.name === 'tick' ? 0.11 : (i < fam.takes.length - 1 ? subGap : 0);
      cursor += (fam.name === 'tick' && i < fam.takes.length - 1) ? spacing : t.dur + (i < fam.takes.length - 1 ? subGap : 0);
    }
    const endAt = cursor;
    const fmtT = (s) => `${Math.floor(s / 60)}:${(s % 60).toFixed(2).padStart(5, '0')}`;
    mapLines.push(`${fmtT(startAt)} - ${fmtT(endAt)}  ${fam.name.padEnd(14)}  (${files.join(', ')})`);
    cursor += gap;
  }

  const totalLen = cursor + 0.3;
  const reelN = Math.round(totalLen * R);
  const reel = [new Float32Array(reelN), new Float32Array(reelN)];
  for (const pl of placements) add2(reel, pl.pcm, pl.at);
  const reelPath = work('deathroll-audio-showcase.ogg');
  const reelM = encodeStereoOgg(limit2(reel, dB(-1.5)), reelPath);
  mapLines.push('', `Total duration: ${totalLen.toFixed(2)} s | Peak: ${reelM.tp.toFixed(1)} dBTP | Size: ${reelM.bytes} bytes`);
  const mapPath = work('showcase-map.txt');
  writeFileSync(mapPath, mapLines.join('\n') + '\n', 'utf8');

  console.log('\nShowcase reel written (outside repo):');
  console.log(`  ${reelPath} (${reelM.bytes} bytes, ${totalLen.toFixed(2)}s, peak ${reelM.tp.toFixed(1)} dBTP)`);
  console.log(`  ${mapPath}`);
}

tmp = mkdtempSync(join(tmpdir(), 'dr-sound-'));
try {
  main();
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
