// The toxic player's sound: a short wet hit of bubbling gas, pops and sizzle, with no tune, as OGG Vorbis (mono,
// 44.1 kHz, -16 LUFS, true peak under -1 dBTP). Nothing is played: ffmpeg and this script render it offline.
//   Everything in it is recorded: Yellowstone's mud pots and steam (National Park Service, public domain), a bubbling
//     spring (CC0), and bubbles and boiling oil (PDSounds, public domain). addon/FantasyForce/Media/SOURCES.md has each
//     file's page.
//   The yardstick is the game's own poison and acid impacts: heard for 0.3 to 0.9 s, loudest in the first 0.3 s, and
//     with a sizzle, its top (4 to 12 kHz) within about 7 dB of its loudest part.
//   <src> holds mudpot.mp3, fumlarge.mp3, toberbreedia.opus, chortling.ogg and oil.ogg.
//   node tools/make-toxic-sound.mjs <src> <a|b|c>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> --preview <dir>  writes toxic-a.ogg, -b, -c and their pictures, and prints each
//                                                          one's length, loudest moment and balance, low to high
import { mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, ffmpeg, finish, mulberry, peakRms, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// Where the good bits are, in seconds, found by level and pitch.
const PLOPS = [103.62, 30.38, 114.10, 18.44]; // mudpot.mp3: single plops, 25 to 30 dB clear of the mud, ringing near C3
const BUBBLES = [12.60, 10.50, 9.68, 20.06]; // toberbreedia.opus: single round bubbles, about 930 Hz
const SPRING = [16.25, 2.2]; // its busiest stretch
const STEAM = [24, 4]; // fumlarge.mp3
const CHORTLE = [18.05, 1.1]; // chortling.ogg: gas bubbling up through water, over 50 bubbles a second
const POPS = [17.10, 19.63, 2.95, 14.90, 3.62, 11.20, 20.47, 9.26]; // oil.ogg: single pops, 30 dB clear of the sizzle
const SIZZLE = [2.62, 1.2]; // oil.ogg: where it spits the most

// Each candidate draws into a kit (below), times in seconds. What sticks is the shape and the rhythm.
const CANDIDATES = {
  // A, two fat bubbles, then the gas fizzes up through them, popping, and sizzles out: blub, BLUB, tss-k-k-tsss.
  a: {
    name: 'blub, blub, sizzle', length: 1, seed: 4,
    build(k) {
      k.plop(0.004, 0, { gain: 0.5, rate: [1.1, 1.5] });
      k.bubble(0.004, 0, { gain: 0.7, rate: [0.36, 0.52] });
      k.plop(0.14, 1, { gain: 0.8, rate: [0.8, 1.15] });
      k.bubble(0.14, 1, { gain: 0.95, rate: [0.27, 0.42] });
      k.thump(0.14, 0.4);
      k.chortle(0.15, 0.55, { gain: 0.8, rate: [0.8, 1.05] });
      k.pops(0.2, 0.52, 13, 1);
      k.sizzle(0.17, 0.62, 1.15);
      k.gas(0.16, 0.5, { gain: 0.2, from: 7000, to: 2200 });
    },
  },
  // B, all gas: it comes bubbling up thick and fast from the first moment, popping as it breaks, and sizzles away.
  b: {
    name: 'gas bubbling up', length: 0.95, seed: 12,
    build(k) {
      k.plop(0.004, 2, { gain: 0.65, rate: [0.8, 1.1] });
      k.thump(0.004, 0.35);
      k.chortle(0.004, 0.66, { gain: 1.05, rate: [0.68, 1.2] });
      [0.03, 0.15, 0.25, 0.37].forEach((t, i) => k.bubble(t, i, { gain: 0.6 - 0.07 * i, rate: [0.3 + 0.04 * i, 0.45 + 0.07 * i] }));
      k.pops(0.05, 0.64, 18, 1);
      k.sizzle(0.03, 0.75, 1.05);
      k.gas(0.02, 0.6, { gain: 0.18, from: 6000, to: 2500 });
    },
  },
  // C, it boils over: bubbles rush up faster and faster, burst, and what spills spits and sizzles.
  c: {
    name: 'boils over and spits', length: 1.05, seed: 27,
    build(k) {
      k.chortle(0, 0.3, { gain: 0.8, rate: [0.7, 1.35], swell: true });
      [0.015, 0.1, 0.17, 0.225, 0.265].forEach((t, i) => k.bubble(t, i, { gain: 0.4 + 0.07 * i, rate: [0.3 + 0.045 * i, 0.44 + 0.06 * i] }));
      k.plop(0.3, 0, { gain: 0.9, rate: [0.75, 1.05] });
      k.bubble(0.3, 1, { gain: 0.95, rate: [0.25, 0.4] });
      k.thump(0.3, 0.5);
      k.pops(0.3, 0.52, 18, 1.1);
      k.sizzle(0.295, 0.62, 1.4);
      k.chortle(0.34, 0.4, { gain: 0.5, rate: [0.9, 1.1] });
      k.gas(0.3, 0.45, { gain: 0.24, from: 8000, to: 2500 });
    },
  },
};

// ---------------------------------------------------------------------------------------------------------------
// The recordings

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

function makeSource(src, tmp) {
  function cut(file, start, length) {
    const out = join(tmp, 'cut.f32');
    ffmpeg(['-ss', String(start), '-t', String(length), '-i', join(src, file), '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    return biquad(readF32(out), 'highpass', 45);
  }
  const topped = (x) => { const top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0); return x.map((v) => v / top); };
  // loud and quiet brought together, so the small bubbles come up
  const even = (x, drive) => { let e = 0; for (const v of x) e += v * v; const g = drive / Math.sqrt(e / x.length); return x.map((v) => Math.tanh(v * g)); };
  const level = (x, to) => { const g = to / peakRms(x, 0.2); return x.map((v) => v * g); };
  return {
    plops: PLOPS.map((t) => topped(cut('mudpot.mp3', t - 0.012, 0.3))),
    bubbles: BUBBLES.map((t) => topped(biquad(cut('toberbreedia.opus', t - 0.008, 0.11), 'highpass', 400))),
    spring: even(cut('toberbreedia.opus', ...SPRING), 0.8),
    steam: level(cut('fumlarge.mp3', ...STEAM), 0.3),
    chortle: even(cut('chortling.ogg', ...CHORTLE), 0.75),
    pops: POPS.map((t) => topped(biquad(cut('oil.ogg', t - 0.004, 0.09), 'highpass', 300))),
    sizzle: level(biquad(biquad(cut('oil.ogg', ...SIZZLE), 'highpass', 2200), 'highshelf', 5000, 0.707, 5), 0.3),
  };
}

// ---------------------------------------------------------------------------------------------------------------
// The kit

// a lowpass whose cutoff moves, q its ring (a state-variable filter, stable while it sweeps)
function sweep(x, cutoff, q) {
  const y = new Float32Array(x.length), k = 1 / q;
  let s1 = 0, s2 = 0;
  for (let i = 0; i < x.length; i++) {
    const g = Math.tan((Math.PI * Math.min(cutoff(i / R), 15000)) / R), a1 = 1 / (1 + g * (g + k)), a2 = g * a1;
    const v3 = x[i] - s2, v1 = a1 * s1 + a2 * v3, v2 = s2 + a2 * s1 + g * a2 * v3;
    s1 = 2 * v1 - s1;
    s2 = 2 * v2 - s2;
    y[i] = v2;
  }
  return y;
}

// x for `dur` seconds (or until it runs out), its speed and pitch bending from one rate to another
function bent(x, [from, to], dur) {
  const n = Math.round(dur * R), y = new Float32Array(n);
  let p = 0;
  for (let i = 0; i < n && p < x.length - 2; i++) {
    const j = Math.floor(p), f = p - j;
    y[i] = x[j] * (1 - f) + x[j + 1] * f;
    p += from * (to / from) ** (i / n);
  }
  return y;
}

function makeKit(source, length, seed) {
  const bus = new Float32Array(Math.round(length * R)), rnd = mulberry(seed);
  return {
    bus,
    // a plop of mud: the weight of it
    plop(at, which, { gain, rate }) {
      const y = bent(source.plops[which], rate, 0.26);
      for (let i = 0; i < y.length; i++) y[i] = gain * Math.tanh(1.9 * y[i]) * ease((0.26 - i / R) / 0.12);
      add(bus, y, at - 0.012 / rate[0]); // its hit on the beat
    },
    // a single bubble slowed until it's fat, its pitch rising as it closes
    bubble(at, which, { gain, rate }) {
      const y = bent(source.bubbles[which % source.bubbles.length], rate, 0.24);
      for (let i = 0; i < y.length; i++) y[i] = gain * Math.tanh(1.6 * y[i]) * ease((0.24 - i / R) / 0.08);
      add(bus, biquad(y, 'lowpass', 3500), at - 0.008 / rate[0]);
    },
    // gas bubbling up through something thick: many at once, with the spring's finer ones among them
    chortle(at, dur, { gain, rate, swell = false }) {
      const low = bent(source.chortle, rate, dur), fine = bent(source.spring, [rate[0] * 0.62, rate[1] * 0.62], dur), n = low.length;
      for (let i = 0; i < n; i++) {
        const t = i / R, u = t / dur;
        low[i] = gain * (low[i] + 0.55 * fine[i]) * (swell ? 0.15 + 0.85 * u ** 1.5 : Math.exp(-1.2 * u)) * ease(t / 0.008) * ease((dur - t) / (swell ? 0.015 : 0.14));
      }
      add(bus, low, at);
    },
    // gas pops: oil spitting, slowed so each has some body, with a puff of steam behind it. Thick at first, then thinning
    pops(at, dur, count, gain) {
      for (let i = 0; i < count; i++) {
        const t = dur * ((i + rnd()) / count) ** 1.35, r = 0.45 + 0.75 * rnd(), g = gain * (1 - (0.55 * t) / dur) * (0.45 + 0.55 * rnd());
        const y = bent(source.pops[Math.floor(rnd() * source.pops.length)], [r, r * 1.25], 0.075), o = Math.round(rnd() * 2 * R);
        for (let j = 0; j < y.length; j++) { const s = j / R; y[j] = g * (Math.tanh(1.8 * y[j]) + 0.5 * source.steam[o + j] * ease(s / 0.002) * Math.exp(-s / 0.012)) * ease((0.075 - s) / 0.03); }
        add(bus, y, at + t);
      }
    },
    // the sizzle: the oil's top alone, dying away
    sizzle(at, dur, gain) {
      const n = Math.round(dur * R), y = source.sizzle.slice(0, n);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] = gain * Math.tanh(1.6 * y[i]) * ease(t / 0.03) * Math.exp((-2 * t) / dur) * ease((dur - t) / 0.2); }
      add(bus, y, at);
    },
    // gas let out, soft and even (broken up, it coughs), its brightness closing from one cutoff to another
    gas(at, dur, { gain, from, to }) {
      const n = Math.round(dur * R), y = sweep(biquad(source.steam.subarray(R, R + n), 'highpass', 1200), (t) => from * (to / from) ** (t / dur), 0.8);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] = 3 * gain * y[i] * ease(t / 0.07) * Math.exp((-1.8 * t) / dur) * ease((dur - t) / 0.15); }
      add(bus, y, at);
    },
    // the punch under a big plop
    thump(at, gain) {
      const n = Math.round(0.22 * R), y = new Float32Array(n);
      let p = 0;
      for (let i = 0; i < n; i++) { const t = i / R; p += (2 * Math.PI * (54 + 70 * Math.exp(-t / 0.035))) / R; y[i] = gain * Math.sin(p) * ease(t / 0.003) * Math.exp(-t / 0.06) * ease((0.22 - t) / 0.05); }
      add(bus, y, at);
    },
  };
}

// ---------------------------------------------------------------------------------------------------------------
// Mixing

function render(source, key) {
  const c = CANDIDATES[key], k = makeKit(source, c.length, c.seed);
  c.build(k);
  // close and wet: only a breath of room
  const room = reverb(k.bus, 0.35, 0.75);
  let mix = new Float32Array(k.bus.length);
  for (let i = 0; i < mix.length; i++) mix[i] = k.bus[i] + 0.12 * room[i];
  mix = biquad(biquad(mix, 'lowpass', 13000), 'highpass', 42);
  const fi = Math.round(0.002 * R), fo = Math.round(0.12 * R);
  for (let i = 0; i < fi; i++) mix[i] *= ease(i / fi);
  for (let i = 0; i < fo; i++) mix[mix.length - 1 - i] *= ease(i / fo);
  return mix;
}

// how long it's heard (within 25 dB of its loudest 10 ms), when it's loudest, and its balance: 60-250 Hz, to 1 kHz, to
// 4 kHz and to 12 kHz, against the loudest of them in dB
function shape(x) {
  const H = R / 100, rms = [];
  for (let o = 0; o + H <= x.length; o += H) { let e = 0; for (let i = 0; i < H; i++) e += x[o + i] ** 2; rms.push(10 * Math.log10(e / H + 1e-10)); }
  const top = Math.max(...rms), live = rms.flatMap((v, i) => (v > top - 25 ? [i] : []));
  const bands = [[60, 250], [250, 1000], [1000, 4000], [4000, 12000]].map(([lo, hi]) => { let e = 0; for (const v of biquad(biquad(x, 'highpass', lo), 'lowpass', hi)) e += v * v; return 10 * Math.log10(e / x.length + 1e-10); });
  const most = Math.max(...bands);
  return `heard ${((live.at(-1) - live[0] + 1) / 100).toFixed(2)} s, loudest at ${(rms.indexOf(top) / 100).toFixed(2)} s, low/mid/high/air ${bands.map((v) => (v - most).toFixed(0)).join('/')} dB`;
}

function make(source, key, out, tmp, report) {
  const mix = render(source, key), level = finish(mix, out, tmp);
  console.log(`${key.toUpperCase()}: ${CANDIDATES[key].name} -> ${out}`);
  console.log(`  ${shape(mix)}; ${level.i} LUFS, true peak ${level.tp} dBTP (limiter ceiling ${level.ceiling.toFixed(1)} dB)`);
  if (report) pictures(out);
}

const [src, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && pick ? makeSource(src, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const key of Object.keys(CANDIDATES)) make(source, key, join(dir, `toxic-${key}.ogg`), tmp, true);
  } else if (source && CANDIDATES[pick]) {
    make(source, pick, join(media, 'Toxic.ogg'), tmp, false);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src> <a|b|c>  or  <src> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
