// The toxic player's sound: slime, as OGG Vorbis (mono, 44.1 kHz, -16 LUFS, true peak under -1 dBTP), the GOATED
// jingle's evil twin. All of it is synthesized here (tuned bubbles, a squelching bass, splats, a gurgling voice), so
// there's nothing to license, and nothing is played: ffmpeg and this script render it offline.
//   node tools/make-toxic-sound.mjs <a|b|c>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs --preview <dir>  writes toxic-a.ogg, -b, -c and their pictures, and prints each
//                                                    one's balance and loudness
import { mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, add, biquad, finish, hz, loudest, mulberry, pictures, reverb, strike } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// A rubbery log drum under each tuned bubble, so the tune is clear: [ratio to the note, level, seconds to fall 60 dB]
const RUBBER = [[1, 1, 0.32], [2.01, 0.22, 0.14], [3.9, 0.1, 0.06]];
// the fizz: D blues, about 1.2 to 3.5 kHz
const FIZZ = ['D6', 'F6', 'G6', 'G#6', 'A6', 'C7', 'D7', 'F7', 'G#7'];

// Each candidate draws into a kit (below), times in seconds. `tune` is what should stick; `mess` is the slime round it.
const CANDIDATES = {
  // A, the goat's tune gone off (D blues, 1.7 s). The GOATED jingle runs up D F# A C# to a bright D in the goat's
  // rhythm, four quick notes and a long one; this slides down the D blues in the same rhythm, D C G# F, and lands on a
  // fat BLORP on low D with a splat. The flat five (G#) is the sour note. Two last drips, plip-plop.
  a: {
    name: 'the goat tune gone off', length: 1.75, seed: 21,
    build(k) {
      const s = 0.105, land = 4 * s + 0.02;
      ['D5', 'C5', 'G#4', 'F4'].forEach((n, i) => k.bloop(0.004 + i * s, n, { gain: 0.56 + i * 0.04 }));
      k.squelch(land, 'D3', 0.62, { gain: 0.36, peak: 2600, base: 190, bend: ['F3', 0.05] });
      k.bloop(land, 'D4', { gain: 0.4, dur: 0.3 });
      k.splat(land, 0.85);
      k.fizz(land + 0.06, 0.85, 20, 0.26);
      k.gas(land, 0.8, 0.09);
      k.bloop(land + 0.62, 'G#5', { gain: 0.42, dur: 0.12 });
      k.bloop(land + 0.75, 'D5', { gain: 0.48, dur: 0.2 });
    },
  },
  // B, the acid hook (D blues, 150 BPM, eighths of 0.2 s). A squelching synth bass plays the tune, its filter opening
  // like a mouth on each note: D, D up high, F, then the sour G# sliding to G, and home to D. Bubbles answer between.
  b: {
    name: 'the acid hook', length: 1.85, seed: 8,
    build(k) {
      const e = 0.18, t = 0.004;
      k.squelch(t, 'D3', e * 0.8, { gain: 0.38, peak: 1500 });
      k.squelch(t + e, 'D4', e * 0.7, { gain: 0.34, peak: 2600 });
      k.squelch(t + 2 * e, 'F3', e * 0.8, { gain: 0.38, peak: 1900 });
      k.squelch(t + 3 * e, 'G3', e * 1.7, { gain: 0.4, peak: 3200, bend: ['G#3', 0.14] });
      k.squelch(t + 5 * e, 'D3', 0.5, { gain: 0.42, peak: 2400, base: 170 });
      k.bloop(t + 1.5 * e, 'A5', { gain: 0.36, dur: 0.1 });
      k.bloop(t + 4.5 * e, 'C6', { gain: 0.36, dur: 0.1 });
      k.splat(t + 5 * e, 0.75);
      k.fizz(t + 5 * e + 0.05, 0.75, 18, 0.25);
      k.bloop(t + 7 * e, 'F5', { gain: 0.42, dur: 0.12 });
      k.bloop(t + 7.7 * e, 'D5', { gain: 0.48, dur: 0.2 });
    },
  },
  // C, the slime says it (1.8 s). A thing in the sludge talks, as the goat does: "bluh, bluh, BLEEUGH", two short and a
  // long one that droops and gurgles, then a splat and three drips falling down the sour chord.
  c: {
    name: 'the slime says it', length: 1.9, seed: 33,
    build(k) {
      const t = 0.004;
      k.gurgle(t, 0.15, ['D3', 'C3'], 'uh', { gain: 0.5 });
      k.gurgle(t + 0.2, 0.15, ['F3', 'D3'], 'uh', { gain: 0.52 });
      k.gurgle(t + 0.42, 0.66, ['G#3', 'D3'], 'eugh', { gain: 0.62 });
      k.bloop(t, 'D5', { gain: 0.3, dur: 0.1 });
      k.bloop(t + 0.2, 'F5', { gain: 0.3, dur: 0.1 });
      k.bloop(t + 0.42, 'G#5', { gain: 0.32, dur: 0.12 });
      k.splat(t + 1.02, 0.95);
      k.fizz(t + 0.5, 1.0, 22, 0.25);
      ['G#5', 'F5', 'D5'].forEach((n, i) => k.bloop(t + 1.16 + i * 0.12, n, { gain: 0.46, dur: i === 2 ? 0.24 : 0.13 }));
    },
  },
};

// ---------------------------------------------------------------------------------------------------------------
// The slime's parts

// a filter whose cutoff moves: cutoff(t) in Hz, q its ring (a state-variable filter, stable while it sweeps)
function sweep(x, cutoff, q, mode = 'lowpass') {
  const y = new Float32Array(x.length), k = 1 / q;
  let s1 = 0, s2 = 0;
  for (let i = 0; i < x.length; i++) {
    const g = Math.tan((Math.PI * Math.min(Math.max(cutoff(i / R), 20), 15000)) / R);
    const a1 = 1 / (1 + g * (g + k)), a2 = g * a1, a3 = g * a2;
    const v3 = x[i] - s2, v1 = a1 * s1 + a2 * v3, v2 = s2 + a2 * s1 + a3 * v3;
    s1 = 2 * v1 - s1;
    s2 = 2 * v2 - s2;
    y[i] = mode === 'lowpass' ? v2 : v1 * k;
  }
  return y;
}

// a sawtooth at pitch(t) in Hz, its corner rounded (polyBLEP) so it doesn't alias
function saw(n, pitch) {
  const y = new Float32Array(n);
  let p = 0;
  for (let i = 0; i < n; i++) {
    const d = pitch(i / R) / R;
    let v = 2 * p - 1;
    if (p < d) { const u = p / d; v -= u + u - u * u - 1; }
    else if (p > 1 - d) { const u = (p - 1) / d; v -= u * u + u + u + 1; }
    y[i] = v;
    p = (p + d) % 1;
  }
  return y;
}

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));
// in over `a` seconds, out over the last `r` of `dur`
const gate = (t, dur, a, r) => ease(t / a) * ease((dur - t) / r);

// the mouth shapes of the gurgle: each vowel's three resonances in Hz, at points through the syllable (0 to 1)
const VOWELS = {
  uh: [[0, 260, 700, 2300], [0.25, 420, 950, 2350], [0.6, 620, 1150, 2400], [1, 430, 900, 2300]],
  eugh: [[0, 250, 700, 2300], [0.08, 380, 1050, 2500], [0.28, 600, 1750, 2500], [0.6, 560, 1250, 2350], [1, 330, 750, 2200]],
};
function shapeAt(vowel, u, which) {
  const pts = VOWELS[vowel];
  for (let i = 1; i < pts.length; i++) {
    if (u <= pts[i][0]) {
      const w = ease((u - pts[i - 1][0]) / (pts[i][0] - pts[i - 1][0]));
      return pts[i - 1][which] + w * (pts[i][which] - pts[i - 1][which]);
    }
  }
  return pts.at(-1)[which];
}

function makeKit(seed, length) {
  const tune = new Float32Array(Math.round(length * R)), mess = new Float32Array(tune.length);
  const rnd = mulberry(seed);
  const noise = (n) => Float32Array.from({ length: n }, () => rnd() * 2 - 1);
  // a bubble: a sine that leaps up to its pitch as the bubble closes, with a wet lip of noise at its start
  function bubble(bus, at, f, dur, gain, from = 0.5) {
    const n = Math.round(dur * R), y = new Float32Array(n), lip = noise(n);
    const pitch = (t) => f * (1 - (1 - from) * Math.exp(-t / 0.011));
    const wet = sweep(lip, (t) => pitch(t) * 1.8, 5, 'bandpass');
    let p = 0;
    for (let i = 0; i < n; i++) {
      const t = i / R;
      p += (2 * Math.PI * pitch(t)) / R;
      const env = ease(t / 0.004) * Math.exp((-4.2 * t) / dur) * ease((dur - t) / 0.02);
      y[i] = gain * env * (Math.sin(p) + 0.16 * Math.sin(2 * p) + 0.05 * Math.sin(3 * p) + 0.9 * wet[i] * Math.exp(-t / 0.02));
    }
    add(bus, y, at);
  }
  const kit = {
    tune, mess,
    // a tuned bubble: the bubble and a rubbery knock on the same note
    bloop(at, note, { gain = 0.3, dur = 0.17 } = {}) {
      const f = hz(note);
      bubble(tune, at, f, dur, gain);
      strike(tune, at + 0.008, f, RUBBER, gain * 0.55, 0.004);
    },
    // a squelch: a saw and its octave below through a ringing filter that opens and shuts like a mouth ("wow"), then
    // driven. bend: [a note to start on, seconds to slide to the note]
    squelch(at, note, dur, { gain = 0.4, peak = 2200, base = 230, q = 6, bend } = {}) {
      const f = hz(note), f0 = bend ? hz(bend[0]) : f, slide = bend ? bend[1] : 0.001, n = Math.round(dur * R);
      const pitch = (t) => f0 * (f / f0) ** ease(t / slide) * (1 + 0.006 * Math.sin(2 * Math.PI * 6 * t));
      const a = saw(n, pitch), b = saw(n, (t) => pitch(t) * 1.006);
      for (let i = 0; i < n; i++) a[i] = 0.5 * (a[i] + b[i]);
      const open = Math.min(0.045, dur * 0.3);
      const y = sweep(a, (t) => base + (peak - base) * (t < open ? ease(t / open) : Math.exp((-4 * (t - open)) / dur)), q);
      let p = 0;
      for (let i = 0; i < n; i++) {
        const t = i / R;
        p += (2 * Math.PI * pitch(t)) / R;
        y[i] = gain * gate(t, dur, 0.006, Math.min(0.12, dur * 0.4)) * Math.tanh(1.5 * y[i] + 0.5 * Math.sin(p));
      }
      add(tune, y, at);
    },
    // a splat: a low thump, and noise whose brightness falls, broken into sticky little tears
    splat(at, gain) {
      const n = Math.round(0.34 * R), y = sweep(noise(n), (t) => 320 + 4200 * Math.exp(-t / 0.045), 1.6);
      let p = 0, tear = 1, next = 0;
      for (let i = 0; i < n; i++) {
        const t = i / R;
        if (i >= next) { tear = 0.25 + 0.75 * rnd(); next = i + R * (0.004 + 0.014 * rnd()); }
        p += (2 * Math.PI * (52 + 110 * Math.exp(-t / 0.03))) / R;
        const wet = y[i] * (t < 0.02 ? 1 : tear) * Math.exp(-t / 0.07);
        y[i] = gain * ease(t / 0.002) * ease((0.34 - t) / 0.06) * (0.8 * wet + 0.75 * Math.sin(p) * Math.exp(-t / 0.09));
      }
      add(mess, biquad(y, 'lowpass', 6500), at);
    },
    // small bubbles rising through it, thick at first and fading
    fizz(at, dur, count, gain) {
      for (let i = 0; i < count; i++) {
        const t = dur * rnd() ** 1.4, f = hz(FIZZ[Math.floor(rnd() * FIZZ.length)]);
        bubble(mess, at + t, f, 0.035 + 0.04 * rnd(), gain * (1 - (0.65 * t) / dur) * (0.5 + 0.5 * rnd()), 0.6);
      }
    },
    // a breath of gas
    gas(at, dur, gain) {
      const n = Math.round(dur * R), y = sweep(noise(n), (t) => 2400 + 1800 * Math.sin((Math.PI * t) / dur), 1.2, 'bandpass');
      for (let i = 0; i < n; i++) { const t = i / R; y[i] *= gain * ease(t / 0.15) * Math.exp((-2.5 * t) / dur) * ease((dur - t) / 0.1); }
      add(mess, y, at);
    },
    // a wet voice: a rough buzz falling from one note to another, through a mouth that moves (VOWELS), bubbling
    gurgle(at, dur, [from, to], vowel, { gain = 0.5 } = {}) {
      const n = Math.round(dur * R), a = hz(from), b = hz(to), breath = noise(n);
      let wob = 0;
      const jitter = Float32Array.from({ length: n }, () => (wob = wob * 0.9985 + (rnd() * 2 - 1) * 0.0015));
      const src = saw(n, (t) => a * (b / a) ** ((t / dur) ** 1.4) * (1 + 0.8 * jitter[Math.min(n - 1, Math.round(t * R))]));
      for (let i = 0; i < n; i++) src[i] += 0.12 * breath[i];
      const y = new Float32Array(n);
      for (const [which, q, level] of [[1, 5, 1], [2, 8, 0.75], [3, 9, 0.28]]) add(y, sweep(src, (t) => shapeAt(vowel, t / dur, which), q, 'bandpass'), 0, level);
      let p = 0;
      for (let i = 0; i < n; i++) {
        const t = i / R, u = t / dur;
        // the bubbling: a flutter that slows and deepens as the breath runs out
        p += (2 * Math.PI * (27 - 9 * u)) / R;
        const bub = 1 - (0.25 + 0.4 * u) * (0.5 + 0.5 * Math.sin(p + 1.2 * Math.sin(p * 0.37)));
        y[i] = gain * gate(t, dur, 0.012, Math.min(0.18, dur * 0.35)) * Math.tanh(3.2 * y[i] * bub);
      }
      add(tune, y, at);
    },
  };
  return kit;
}

// ---------------------------------------------------------------------------------------------------------------
// Mixing

function render(key) {
  const c = CANDIDATES[key], k = makeKit(c.seed, c.length);
  c.build(k);
  const wetTune = reverb(k.tune, 0.55, 0.7), wetMess = reverb(k.mess, 0.62, 0.6);
  let mix = new Float32Array(k.tune.length);
  for (let i = 0; i < mix.length; i++) mix[i] = k.tune[i] + k.mess[i] + 0.16 * wetTune[i] + 0.3 * wetMess[i];
  mix = biquad(biquad(mix, 'lowpass', 9500), 'highpass', 38);
  // 2 ms in and 150 ms out, so neither end clicks
  const fi = Math.round(0.002 * R), fo = Math.round(0.15 * R);
  for (let i = 0; i < fi; i++) mix[i] *= ease(i / fi);
  for (let i = 0; i < fo; i++) mix[mix.length - 1 - i] *= ease(i / fo);
  return { mix, tune: k.tune, mess: k.mess };
}

function make(key, out, tmp, report) {
  const { mix, tune, mess } = render(key);
  const level = finish(mix, out, tmp);
  console.log(`${key.toUpperCase()}: ${CANDIDATES[key].name}, ${(mix.length / R).toFixed(2)} s -> ${out}`);
  console.log(`  finished: ${level.i} LUFS, true peak ${level.tp} dBTP (limiter ceiling ${level.ceiling.toFixed(1)} dB)`);
  if (!report) return;
  console.log(`  loudest 200 ms, K-weighted, before the finish: tune ${loudest(tune).toFixed(1)}, mess ${loudest(mess).toFixed(1)}`);
  // the balance through time: each 100 ms, tune over mess, K-weighted (a dot when near silent)
  const kw = (x) => biquad(biquad(x, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5);
  const a = kw(tune), b = kw(mess), cells = [], n = R / 10;
  const lu = (x, o) => { let e = 0; for (let j = o; j < o + n; j++) e += x[j] ** 2; const v = -0.691 + 10 * Math.log10(e / n + 1e-12); return v < -45 ? '.' : v.toFixed(0); };
  for (let o = 0; o + n <= a.length; o += n) cells.push(`${lu(a, o)}/${lu(b, o)}`);
  console.log(`  tune/mess each 100 ms: ${cells.join(' ')}`);
  pictures(out);
}

const [pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  if (pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const key of Object.keys(CANDIDATES)) make(key, join(dir, `toxic-${key}.ogg`), tmp, true);
  } else if (CANDIDATES[pick]) {
    make(pick, join(media, 'Toxic.ogg'), tmp, false);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <a|b|c>  or  --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
