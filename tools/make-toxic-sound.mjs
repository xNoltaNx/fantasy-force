// The toxic player's sound: a poisoned vent that hums a dark little tune, as OGG Vorbis (mono, 44.1 kHz, -16 LUFS, true
// peak under -1 dBTP). Nothing is played: ffmpeg and this script render it offline.
//   The gas, the boil and the plops: Yellowstone's own, recorded by the National Park Service (public domain; see
//     addon/FantasyForce/Media/SOURCES.md for each file's page), and a bubbling spring at half speed (CC0), thick as
//     goo. The tune is those recordings blown through a pipe: the steam and the boil ring a filter tuned to each note,
//     and the goo's bubbling makes the note gurgle.
//   <src> holds mudpot.mp3, fumsmall.mp3, fumlarge.mp3, dragon.mp3 and toberbreedia.opus.
//   node tools/make-toxic-sound.mjs <src> <a|b|c>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> --preview <dir>  writes toxic-a.ogg, -b, -c and their pictures, and prints each
//                                                          one's balance, how clear its tune is, and its loudness
import { mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, ffmpeg, finish, hz, loudest, noteOf, peakRms, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// Where the good bits are, in seconds: [file, start, length]. Found by level and pitch (the plops stand 25 to 30 dB
// clear of the mud behind them, and ring at about C3).
const CUTS = {
  boil: ['fumsmall.mp3', 20.6, 6],
  steam: ['fumlarge.mp3', 24, 6],
  belch: ['dragon.mp3', 34.45, 0.75],
  // the busiest stretches of bubbles
  spring: ['toberbreedia.opus', 16.25, 1.9],
  mud: ['mudpot.mp3', 75.5, 3.6],
};
const PLOPS = [103.62, 30.38, 114.10, 90.77, 38.03, 18.44, 80.33, 69.34];

// Each candidate draws into a kit (below), times in seconds. All in D minor, low and slow enough to be a threat, short
// enough to hum.
const CANDIDATES = {
  // A, the vent chants. Four notes down the old plainsong for the day of wrath (Dies irae, 13th century): F E F D. The
  // tune everyone has heard behind something bad. A plop on each, and a long breath of gas out of the last.
  a: {
    name: 'the vent chants', length: 2.7,
    build(k) {
      const b = 0.29;
      k.goo(0, 2.65, 0.34);
      k.gas(0.03, [['F4', b], ['E4', b], ['F4', b], ['D4', 1.15]], { gain: 0.6 });
      k.gas(0.03, [['F3', b], ['E3', b], ['F3', b], ['D3', 1.15]], { gain: 0.34 });
      ['F3', 'E3', 'F3', 'D3'].forEach((n, i) => k.plop(0.03 + i * b, n, i, 0.5 + (i === 3 ? 0.25 : 0)));
      k.belch(0.03 + 3 * b, 0.17);
      k.hiss(0.03 + 3 * b + 0.1, 1.3, 0.3);
    },
  },
  // B, the mud's march. The plops themselves play it: D D A, D, then the gas leans on B flat and sinks to A, the most
  // uneasy step in the key. Dum-dum DAH dum, haaah-aah.
  b: {
    name: 'the mud marches', length: 2.6,
    build(k) {
      const e = 0.17, t = 0.02;
      k.goo(0, 2.55, 0.32);
      [['D3', 0, 0.75], ['D3', 1, 0.6], ['A3', 2, 0.85], ['D3', 4, 0.75]].forEach(([n, i, g], j) => k.plop(t + i * e, n, j, g));
      k.gas(t, [['D4', 0.8 * e], ['D4', 0.8 * e], ['A4', 1.8 * e], ['D4', 1.4 * e]], { gain: 0.58, starts: [0, e, 2 * e, 4 * e] });
      k.gas(t + 6 * e, [['A#4', 0.34], ['A4', 0.95]], { gain: 0.64 });
      k.gas(t + 6 * e, [['D3', 0.34], ['D3', 0.95]], { gain: 0.3 });
      k.plop(t + 6 * e, 'A#3', 4, 0.7);
      k.plop(t + 6 * e + 0.34, 'A3', 5, 0.6);
      k.belch(t + 6 * e, 0.16);
      k.hiss(t + 6 * e + 0.2, 1.2, 0.28);
    },
  },
  // C, the poison charmer. A winding snake of a tune, D E flat F sharp, E flat, D: the gas alone, higher and thinner,
  // curling up and back on itself over the boil.
  c: {
    name: 'the poison charmer', length: 2.5,
    build(k) {
      const e = 0.16;
      k.goo(0, 2.45, 0.32);
      const tune = (o) => [[`D${o}`, e], [`D#${o}`, e], [`F#${o}`, 2 * e], [`D#${o}`, e], [`D${o}`, 1.05]];
      k.gas(0.03, tune(4), { gain: 0.66, glide: 0.04 });
      k.gas(0.03, [['D3', 5 * e], ['D3', 1.05]], { gain: 0.3 });
      k.plop(0.03, 'D3', 0, 0.6);
      k.plop(0.03 + 2 * e, 'F#3', 1, 0.55);
      k.plop(0.03 + 5 * e, 'D3', 2, 0.75);
      k.plop(0.03 + 5 * e + 0.36, 'A3', 6, 0.35);
      k.plop(0.03 + 5 * e + 0.6, 'D4', 7, 0.3);
      k.belch(0.03 + 5 * e, 0.14);
      k.hiss(0.03 + 5 * e + 0.1, 1.1, 0.26);
    },
  },
};

// ---------------------------------------------------------------------------------------------------------------
// The recordings

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

// the strongest pitch in the first 80 ms, between 90 and 900 Hz
function ringOf(x) {
  const n = Math.min(x.length, 3528);
  let best = 0, at = 0;
  for (let f = 90; f < 900; f *= 1.005) {
    const c = 2 * Math.cos((2 * Math.PI * f) / R);
    let a = 0, b = 0;
    for (let i = 0; i < n; i++) { const v = x[i] * (0.5 - 0.5 * Math.cos((2 * Math.PI * i) / n)) + c * a - b; b = a; a = v; }
    const p = a * a + b * b - c * a * b;
    if (p > best) { best = p; at = f; }
  }
  return at;
}

// x sped up or slowed down by `rate`, its pitch with it
const played = (x, rate) => Float32Array.from({ length: Math.floor((x.length - 2) / rate) }, (_, i) => {
  const p = i * rate, j = Math.floor(p), f = p - j;
  return x[j] * (1 - f) + x[j + 1] * f;
});

function makeSource(src, tmp) {
  function cut(file, start, length) {
    const out = join(tmp, 'cut.f32');
    ffmpeg(['-ss', String(start), '-t', String(length), '-i', join(src, file), '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    return biquad(readF32(out), 'highpass', 55);
  }
  const level = (x, to) => { const g = to / peakRms(x, 0.2); return x.map((v) => v * g); };
  const boil = level(cut(...CUTS.boil), 0.25), steam = level(cut(...CUTS.steam), 0.25), belch = level(cut(...CUTS.belch), 0.25);
  const plops = PLOPS.map((t) => {
    const x = cut('mudpot.mp3', t - 0.02, 0.42), top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
    return { x: x.map((v) => v / top), ring: ringOf(x.subarray(Math.round(0.012 * R))) };
  });
  // the goo: the spring at half speed with the mud under it, its loud plops held back so the small bubbles come up
  const even = (x, drive) => { let e = 0; for (const v of x) e += v * v; const g = drive / Math.sqrt(e / x.length); return x.map((v) => Math.tanh(v * g)); };
  const spring = even(biquad(played(cut(...CUTS.spring), 0.5), 'lowpass', 3500), 0.7), mud = even(cut(...CUTS.mud), 0.7);
  const goo = new Float32Array(Math.min(spring.length, mud.length));
  for (let i = 0; i < goo.length; i++) goo[i] = 0.7 * spring[i] + 0.45 * mud[i];
  // how hard it's bubbling at each moment: up in 2 ms, down in 30, as a share of its usual most
  const follow = new Float32Array(goo.length), up = Math.exp(-1 / (0.002 * R)), down = Math.exp(-1 / (0.03 * R));
  const upper = biquad(goo, 'highpass', 220);
  let e = 0;
  for (let i = 0; i < follow.length; i++) { const v = Math.abs(upper[i]), k = v > e ? up : down; e = v + (e - v) * k; follow[i] = e; }
  const usual = Float32Array.from(follow).sort()[Math.floor(follow.length * 0.92)];
  for (let i = 0; i < follow.length; i++) follow[i] = Math.min(1.3, follow[i] / usual);
  // what's blown through the pipe: steam and boil, tilted up so the higher partials ring too
  const breath = new Float32Array(Math.min(steam.length, boil.length));
  for (let i = 1; i < breath.length; i++) breath[i] = steam[i] - 0.92 * steam[i - 1] + 0.7 * (boil[i] - 0.92 * boil[i - 1]);
  return { goo, steam, belch, plops, follow, breath: level(breath, 0.25) };
}

// ---------------------------------------------------------------------------------------------------------------
// The kit

// a ringing filter whose pitch moves: the part of x around pitch(t), q its ring
function ring(x, pitch, q) {
  const y = new Float32Array(x.length), k = 1 / q;
  let s1 = 0, s2 = 0;
  for (let i = 0; i < x.length; i++) {
    const g = Math.tan((Math.PI * Math.min(pitch(i / R), 12000)) / R), a1 = 1 / (1 + g * (g + k)), a2 = g * a1;
    const v3 = x[i] - s2, v1 = a1 * s1 + a2 * v3, v2 = s2 + a2 * s1 + g * a2 * v3;
    s1 = 2 * v1 - s1;
    s2 = 2 * v2 - s2;
    y[i] = v1 * k;
  }
  return y;
}

function makeKit(source, length) {
  const total = Math.round(length * R), tune = new Float32Array(total), mess = new Float32Array(total), notes = [];
  let voices = 0;
  return {
    tune, mess, notes,
    // the gas, singing: phrase is [[note, seconds], ...] end to end, or each at its own `starts`
    gas(at, phrase, { gain = 0.5, glide = 0.03, starts } = {}) {
      let end = 0;
      const ns = phrase.map(([note, dur], i) => { const from = starts ? starts[i] : end; end = from + dur; return { f: hz(note), note, from, to: end }; });
      const n = Math.round((end + 0.35) * R), last = ns.at(-1), from = Math.round((0.31 * voices++ % 1.5) * R);
      const breath = source.breath.subarray(from, from + n);
      const pitch = (t) => {
        let i = ns.length - 1;
        while (i > 0 && t < ns[i].from) i--;
        const f = i === 0 ? ns[0].f : ns[i - 1].f * (ns[i].f / ns[i - 1].f) ** ease((t - ns[i].from) / glide);
        return f * (1 + 0.004 * Math.sin(2 * Math.PI * 4.6 * t)); // a slow unsteadiness
      };
      // each note breathes in over 35 ms and sags; the last dies away over its length
      const shape = (t) => {
        let i = ns.length - 1;
        while (i > 0 && t < ns[i].from) i--;
        const note = ns[i], u = (t - note.from) / (note.to - note.from);
        if (note === last) return ease((t - note.from) / 0.035 + (i ? 0.25 : 0)) * Math.exp(-1.1 * u * u) * ease((end + 0.35 - t) / 0.3);
        return ease((t - note.from) / 0.035 + (i ? 0.25 : 0)) * (1 - 0.25 * u) * (0.3 + 0.7 * ease((note.to - t) / 0.035));
      };
      const air = new Float32Array(n);
      for (const [ratio, level, q] of [[1, 1, 22], [2, 0.6, 26], [3, 0.42, 30], [4, 0.2, 32], [5, 0.12, 34]]) add(air, ring(breath, (t) => pitch(t) * ratio, q), 0, level);
      // a hollow tone under the air, two a little apart so they beat: it holds the note while the air wavers
      const out = new Float32Array(n);
      let p = 0, p2 = 0;
      const airGain = 0.2 / peakRms(air, 0.2);
      for (let i = 0; i < n; i++) {
        const t = i / R, w = (2 * Math.PI * pitch(t)) / R;
        p += w;
        p2 += w * 1.0045;
        const core = 0.15 * (Math.sin(p) + 0.7 * Math.sin(p2) + 0.3 * Math.sin(2 * p) + 0.14 * Math.sin(3 * p2));
        const bub = 0.22 + 0.95 * source.follow[(Math.round(at * R) + i) % source.follow.length]; // with the goo behind it
        out[i] = gain * shape(t) * Math.tanh(2.6 * bub * (airGain * air[i] + core));
      }
      add(tune, out, at);
      if (gain >= 0.36) for (const m of ns) notes.push({ note: m.note, f: m.f, at: at + m.from, to: at + m.to });
    },
    // a real plop of mud, sped up or slowed down until it rings at the note; which: the one to use
    plop(at, note, which, gain) {
      const { x, ring: was } = source.plops[which % source.plops.length], f = hz(note);
      const y = played(x, f / was), n = y.length;
      for (let i = 0; i < n; i++) y[i] = gain * Math.tanh(1.5 * y[i]) * ease((n - i) / (0.12 * R));
      add(mess, y, at - (0.02 * was) / f); // its hit on the beat
    },
    // the goo bubbling behind it all, swelling in and dying away
    goo(at, dur, gain) {
      const n = Math.min(Math.round(dur * R), source.goo.length), x = source.goo, y = new Float32Array(n);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] = gain * x[i] * (0.6 + 0.4 * ease(t / (dur * 0.4))) * ease(t / 0.02) * ease((dur - t) / (dur * 0.45)); }
      add(mess, y, at);
    },
    // the Dragon's Mouth, a low cough of steam from a cave, slowed a little
    belch(at, gain) {
      const y = played(biquad(source.belch, 'lowpass', 900), 0.85), n = y.length;
      for (let i = 0; i < n; i++) y[i] = gain * Math.tanh(2 * y[i]) * ease(i / (0.03 * R)) * ease((n - i) / (0.35 * R));
      add(mess, y, at);
    },
    // gas let out: the steam alone, its top closing as it goes
    hiss(at, dur, gain) {
      const n = Math.round(dur * R), y = biquad(biquad(source.steam.subarray(R, R + n), 'highpass', 1100), 'lowpass', 6500);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] *= 3 * gain * ease(t / 0.09) * Math.exp((-3.2 * t) / dur) * ease((dur - t) / 0.2) * (0.6 + 0.4 * source.follow[i]); }
      add(mess, y, at);
    },
  };
}

// ---------------------------------------------------------------------------------------------------------------
// Mixing

function render(source, key) {
  const c = CANDIDATES[key], k = makeKit(source, c.length);
  c.build(k);
  const wetTune = reverb(k.tune, 0.78, 0.6), wetMess = reverb(k.mess, 0.7, 0.6);
  let mix = new Float32Array(k.tune.length);
  for (let i = 0; i < mix.length; i++) mix[i] = k.tune[i] + k.mess[i] + 0.32 * wetTune[i] + 0.2 * wetMess[i];
  mix = biquad(biquad(mix, 'lowpass', 9000), 'highpass', 45);
  // 3 ms in and 250 ms out, so neither end clicks
  const fi = Math.round(0.003 * R), fo = Math.round(0.25 * R);
  for (let i = 0; i < fi; i++) mix[i] *= ease(i / fi);
  for (let i = 0; i < fo; i++) mix[mix.length - 1 - i] *= ease(i / fo);
  return { mix, tune: k.tune, mess: k.mess, notes: k.notes };
}

// how far a note stands over the notes round it in the finished mix: its fundamental against the loudest of the other
// eleven in its octave, in dB
function clearness(x, { f, at, to }) {
  const a = Math.round((at + 0.03) * R), n = Math.min(Math.round((to - at - 0.03) * R), Math.round(0.4 * R));
  const power = (fr) => {
    const c = 2 * Math.cos((2 * Math.PI * fr) / R);
    let p = 0, q = 0;
    for (let i = 0; i < n; i++) { const v = (x[a + i] ?? 0) * (0.5 - 0.5 * Math.cos((2 * Math.PI * i) / n)) + c * p - q; q = p; p = v; }
    return p * p + q * q - c * p * q;
  };
  // a short note can't be told from its neighbours a semitone away, so look from a major second on
  let other = 0;
  for (let s = -6; s <= 6; s++) if (Math.abs(s) > 1) other = Math.max(other, power(f * 2 ** (s / 12)));
  return 10 * Math.log10(power(f) / other);
}

function make(source, key, out, tmp, report) {
  const { mix, tune, mess, notes } = render(source, key);
  const level = finish(mix, out, tmp);
  console.log(`${key.toUpperCase()}: ${CANDIDATES[key].name}, ${(mix.length / R).toFixed(2)} s -> ${out}`);
  console.log(`  finished: ${level.i} LUFS, true peak ${level.tp} dBTP (limiter ceiling ${level.ceiling.toFixed(1)} dB)`);
  if (!report) return;
  console.log(`  loudest 200 ms, K-weighted, before the finish: tune ${loudest(tune).toFixed(1)}, mess ${loudest(mess).toFixed(1)}`);
  console.log(`  each note over its neighbours in the mix: ${notes.map((n) => `${n.note} ${clearness(mix, n).toFixed(0)} dB`).join(', ')}`);
  // the balance through time: each 100 ms, tune over mess, K-weighted (a dot when near silent)
  const kw = (x) => biquad(biquad(x, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5);
  const a = kw(tune), b = kw(mess), cells = [], n = R / 10;
  const lu = (x, o) => { let e = 0; for (let j = o; j < o + n; j++) e += x[j] ** 2; const v = -0.691 + 10 * Math.log10(e / n + 1e-12); return v < -45 ? '.' : v.toFixed(0); };
  for (let o = 0; o + n <= a.length; o += n) cells.push(`${lu(a, o)}/${lu(b, o)}`);
  console.log(`  tune/mess each 100 ms: ${cells.join(' ')}`);
  pictures(out);
}

const [src, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && pick ? makeSource(src, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    console.log(`plops ring at ${source.plops.map((p) => noteOf(p.ring)).join(', ')}`);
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
