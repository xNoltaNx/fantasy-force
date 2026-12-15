// The toxic player's sound: a short wet hit of mud, bubbles and gas, with no tune, as OGG Vorbis (mono, 44.1 kHz,
// -16 LUFS, true peak under -1 dBTP). Nothing is played: ffmpeg and this script render it offline.
//   Everything in it is recorded: Yellowstone's mud pots, steam vents and Dragon's Mouth (National Park Service, public
//     domain) and a bubbling spring (CC0). addon/FantasyForce/Media/SOURCES.md has each file's page.
//   The yardstick is the game's own poison and gas impacts: heard for 0.3 to 0.9 s, loudest in the first 0.3 s, most of it
//     under 1 kHz.
//   <src> holds mudpot.mp3, fumlarge.mp3, dragon.mp3 and toberbreedia.opus.
//   node tools/make-toxic-sound.mjs <src> <a|b|c>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> --preview <dir>  writes toxic-a.ogg, -b, -c and their pictures, and prints each
//                                                          one's length, loudest moment and balance, low to high
import { mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, ffmpeg, finish, peakRms, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// Where the good bits are, in seconds, found by level and pitch.
const PLOPS = [103.62, 30.38, 114.10, 18.44]; // mudpot.mp3: single plops, 25 to 30 dB clear of the mud, ringing near C3
const BUBBLES = [12.60, 10.50, 9.68, 20.06]; // toberbreedia.opus: single round bubbles, about 930 Hz
const SPRING = [16.25, 2.2]; // its busiest stretch
const STEAM = [24, 4]; // fumlarge.mp3
const BELCH = [34.45, 0.9]; // dragon.mp3: steam coughed out of a cave

// Each candidate draws into a kit (below), times in seconds. What sticks is the shape and the rhythm.
const CANDIDATES = {
  // A, two fat bubbles and the gas they let out: blub, BLUB, psshh.
  a: {
    name: 'blub, blub, hiss', length: 0.95,
    build(k) {
      k.plop(0.004, 0, { gain: 0.6, rate: [1.1, 1.5] });
      k.bubble(0.004, 0, { gain: 0.6, rate: [0.36, 0.5] });
      k.plop(0.15, 1, { gain: 1, rate: [0.8, 1.15] });
      k.bubble(0.15, 1, { gain: 0.8, rate: [0.27, 0.4] });
      k.thump(0.15, 0.5);
      k.gas(0.22, 0.42, { gain: 0.62, from: 5200, to: 700 });
      k.growl(0.2, 0.42, 0.4);
      k.goo(0.2, 0.45, { gain: 0.35, rate: [0.5, 0.4] });
    },
  },
  // B, one slow poisonous belch: gas pushing up through something thick, its throat closing, and a wet pop to end it.
  b: {
    name: 'one foul belch', length: 0.85,
    build(k) {
      k.thump(0.004, 0.4);
      k.plop(0.004, 2, { gain: 0.6, rate: [0.7, 0.9] });
      k.growl(0.004, 0.5, 0.95);
      k.gas(0.02, 0.48, { gain: 0.5, from: 2600, to: 500, sputter: 1 });
      k.goo(0.02, 0.46, { gain: 0.6, rate: [0.34, 0.5] });
      k.plop(0.45, 1, { gain: 0.8, rate: [1, 1.5] });
      k.bubble(0.45, 0, { gain: 0.8, rate: [0.34, 0.52] });
    },
  },
  // C, it boils over: small bubbles rush up faster and faster into one big burst, and the gas escapes.
  c: {
    name: 'it boils over', length: 1,
    build(k) {
      k.goo(0, 0.36, { gain: 0.75, rate: [0.4, 1.05], swell: true });
      [0.02, 0.12, 0.2, 0.262, 0.31].forEach((t, i) => k.bubble(t, i, { gain: 0.3 + 0.06 * i, rate: [0.3 + 0.045 * i, 0.42 + 0.06 * i] }));
      k.plop(0.36, 0, { gain: 1.05, rate: [0.75, 1.05] });
      k.bubble(0.36, 1, { gain: 0.8, rate: [0.24, 0.36] });
      k.thump(0.36, 0.6);
      k.gas(0.375, 0.42, { gain: 0.6, from: 5600, to: 600 });
      k.growl(0.37, 0.4, 0.42);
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
    belch: level(cut('dragon.mp3', ...BELCH), 0.3),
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

function makeKit(source, length) {
  const bus = new Float32Array(Math.round(length * R));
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
    // many at once, thick as goo
    goo(at, dur, { gain, rate, swell = false }) {
      const y = biquad(bent(source.spring, rate, dur), 'lowpass', 3800);
      for (let i = 0; i < y.length; i++) { const t = i / R; y[i] *= gain * (swell ? 0.15 + 0.85 * (t / dur) ** 1.6 : Math.exp((-1.6 * t) / dur)) * ease(t / 0.01) * ease((dur - t) / (swell ? 0.02 : 0.12)); }
      add(bus, y, at);
    },
    // gas let out, its brightness closing from one cutoff to another. sputter: 0 to 1, how much it catches and spits
    gas(at, dur, { gain, from, to, sputter = 0.35 }) {
      const n = Math.round(dur * R), y = sweep(biquad(source.steam.subarray(R, R + n), 'highpass', 260), (t) => from * (to / from) ** (t / dur), 1.5);
      let p = 0;
      for (let i = 0; i < n; i++) {
        const t = i / R, u = t / dur;
        p += (2 * Math.PI * (34 - 16 * u)) / R; // slower as it runs out
        const spit = 1 - sputter * (0.5 + 0.5 * Math.sin(p + 1.1 * Math.sin(p * 0.41)));
        y[i] = gain * Math.tanh(3.4 * y[i]) * spit * ease(t / 0.018) * Math.exp(-2.2 * u) * ease((dur - t) / 0.12);
      }
      add(bus, y, at);
    },
    // the Dragon's Mouth, slowed and sinking: the threat in it
    growl(at, dur, gain) {
      const y = sweep(bent(source.belch, [0.95, 0.62], dur), (t) => 1300 - (800 * t) / dur, 1.2);
      let p = 0;
      for (let i = 0; i < y.length; i++) {
        const t = i / R, u = t / dur;
        p += (2 * Math.PI * (31 - 12 * u)) / R;
        y[i] = gain * Math.tanh(3 * y[i]) * (0.62 + 0.38 * Math.sin(p + 0.9 * Math.sin(p * 0.37))) * ease(t / 0.025) * ease((dur - t) / (dur * 0.5));
      }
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
  const c = CANDIDATES[key], k = makeKit(source, c.length);
  c.build(k);
  // close and wet: only a breath of room
  const room = reverb(k.bus, 0.35, 0.75);
  let mix = new Float32Array(k.bus.length);
  for (let i = 0; i < mix.length; i++) mix[i] = k.bus[i] + 0.12 * room[i];
  mix = biquad(biquad(mix, 'lowpass', 9000), 'highpass', 42);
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
