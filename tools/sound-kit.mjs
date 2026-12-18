// What the sound scripts share (make-goat-sound.mjs, make-toxic-sound.mjs, make-rp-sound.mjs): reading and writing
// audio through ffmpeg, notes, filters, a reverb, a limiter, a struck note, shaping and levelling recordings, and the
// finish every sound gets. Mono, 44.1 kHz; nothing is played.
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

export const R = 44100;

// ---------------------------------------------------------------------------------------------------------------
// ffmpeg and files

export function ffmpeg(args) {
  const run = spawnSync('ffmpeg', ['-hide_banner', '-nostdin', '-y', ...args], { encoding: 'utf8', windowsHide: true, maxBuffer: 1 << 26 });
  if (run.status !== 0) throw new Error(run.stderr || String(run.error));
  return run.stderr;
}
export const RAW = ['-f', 'f32le', '-ar', String(R), '-ac', '1'];
export function readF32(path) {
  const b = readFileSync(path);
  return new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + b.length));
}
export const writeF32 = (path, x) => writeFileSync(path, Buffer.from(x.buffer, x.byteOffset, x.byteLength));

// ---------------------------------------------------------------------------------------------------------------
// Notes and pitch

const STEP = { C: 0, 'C#': 1, D: 2, 'D#': 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, A: 9, 'A#': 10, B: 11 };
export function hz(note) {
  const m = /^([A-G]#?)(\d)$/.exec(note);
  if (!m) throw new Error(`not a note: ${note}`);
  return 440 * 2 ** ((STEP[m[1]] + 12 * (Number(m[2]) + 1) - 69) / 12);
}
export const cents = (f, ref) => 1200 * Math.log2(f / ref);

// ---------------------------------------------------------------------------------------------------------------
// Filters

// RBJ biquads: lowpass, highpass, bandpass, peaking and highshelf (gain in dB)
export function biquad(x, type, f0, q = 0.707, db = 0) {
  const w = (2 * Math.PI * f0) / R, cw = Math.cos(w), sw = Math.sin(w), al = sw / (2 * q), A = 10 ** (db / 40);
  let b0, b1, b2, a0, a1, a2;
  if (type === 'lowpass') [b0, b1, b2, a0, a1, a2] = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2, 1 + al, -2 * cw, 1 - al];
  else if (type === 'highpass') [b0, b1, b2, a0, a1, a2] = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2, 1 + al, -2 * cw, 1 - al];
  else if (type === 'bandpass') [b0, b1, b2, a0, a1, a2] = [al, 0, -al, 1 + al, -2 * cw, 1 - al];
  else if (type === 'peaking') [b0, b1, b2, a0, a1, a2] = [1 + al * A, -2 * cw, 1 - al * A, 1 + al / A, -2 * cw, 1 - al / A];
  else if (type === 'highshelf') {
    const s = 2 * Math.sqrt(A) * al;
    [b0, b1, b2] = [A * (A + 1 + (A - 1) * cw + s), -2 * A * (A - 1 + (A + 1) * cw), A * (A + 1 + (A - 1) * cw - s)];
    [a0, a1, a2] = [A + 1 - (A - 1) * cw + s, 2 * (A - 1 - (A + 1) * cw), A + 1 - (A - 1) * cw - s];
  } else throw new Error(type);
  const y = new Float32Array(x.length);
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) {
    const v = (b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0;
    x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v;
  }
  return y;
}

// Freeverb (mono): eight damped combs into four allpasses; returns the wet signal alone
export const reverb = (x, room = 0.72, damp = 0.5) => freeverb(x, room, damp, 0);
// (`spread` lengthens every comb and allpass: Freeverb's right channel is its left 23 samples longer)
function freeverb(x, room, damp, spread) {
  const fb = room * 0.28 + 0.7, d = damp * 0.4;
  const combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map((n) => ({ buf: new Float32Array(n + spread), i: 0, store: 0 }));
  const passes = [556, 441, 341, 225].map((n) => ({ buf: new Float32Array(n + spread), i: 0 }));
  const y = new Float32Array(x.length);
  for (let n = 0; n < x.length; n++) {
    const input = x[n] * 0.015;
    let out = 0;
    for (const c of combs) {
      const v = c.buf[c.i];
      c.store = v * (1 - d) + c.store * d;
      c.buf[c.i] = input + c.store * fb;
      c.i = (c.i + 1) % c.buf.length;
      out += v;
    }
    for (const p of passes) {
      const v = p.buf[p.i];
      p.buf[p.i] = out + v * 0.5;
      p.i = (p.i + 1) % p.buf.length;
      out = v - out;
    }
    y[n] = out * 3;
  }
  return y;
}

// a lookahead peak limiter: the gain each sample needs, held over +-2 ms, averaged over +-2 ms (so it is down before
// the peak arrives), and released over 60 ms
export function limit(x, ceiling) {
  const g = limitGain(x, ceiling), y = new Float32Array(x.length);
  for (let i = 0; i < x.length; i++) y[i] = x[i] * g[i];
  return y;
}
// the gain the limiter gives each sample, for a signal whose size is x's
function limitGain(x, ceiling) {
  const n = x.length, L = Math.round(0.002 * R), rel = Math.exp(-1 / (0.06 * R));
  const need = new Float32Array(n), hold = new Float32Array(n), gain = new Float64Array(n);
  for (let i = 0; i < n; i++) need[i] = Math.min(1, ceiling / Math.max(Math.abs(x[i]), 1e-9));
  for (let i = 0; i < n; i++) { let m = 1; for (let j = Math.max(0, i - L); j <= Math.min(n - 1, i + L); j++) m = Math.min(m, need[j]); hold[i] = m; }
  let g = 1;
  for (let i = 0; i < n; i++) {
    let s = 0, c = 0;
    for (let j = Math.max(0, i - L); j <= Math.min(n - 1, i + L); j++) { s += hold[j]; c++; }
    const want = s / c;
    g = want < g ? want : want + (g - want) * rel;
    gain[i] = g;
  }
  return gain;
}

// ---------------------------------------------------------------------------------------------------------------
// Random numbers, levels and notes

export function mulberry(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

// the RMS of the loudest `win` seconds, as a ratio
export function peakRms(x, win) {
  const n = Math.round(win * R);
  let m = 0;
  for (let i = 0; i + n <= x.length; i += 441) { let e = 0; for (let j = 0; j < n; j++) e += x[i + j] ** 2; m = Math.max(m, e / n); }
  return Math.sqrt(m) || 1e-9;
}
// roughly what a listener hears: K-weighted (BS.1770's filters) loudness of the loudest 200 ms, in LUFS
export function loudest(x) {
  const k = biquad(biquad(x, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5);
  return -0.691 + 20 * Math.log10(peakRms(k, 0.2));
}

export function add(bus, sig, at, gain = 1) {
  const o = Math.round(at * R);
  for (let i = 0; i < sig.length; i++) { const j = o + i; if (j >= 0 && j < bus.length) bus[j] += sig[i] * gain; }
}

// ---------------------------------------------------------------------------------------------------------------
// Shaping and levelling recordings (make-rp-sound.mjs's designed sounds)

export const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));
export const st = (semitones) => 2 ** (semitones / 12);
export const dB = (d) => 10 ** (d / 20);
// K-weighted loudness of the loudest 200 ms (short sounds padded so there's a 200 ms to measure)
export function lu(x) {
  const y = new Float32Array(Math.max(x.length, Math.round(0.25 * R)));
  y.set(x);
  const k = biquad(biquad(y, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5);
  return -0.691 + 20 * Math.log10(peakRms(k, 0.2));
}
// a layer at `rel` dB (its loudest 200 ms, K-weighted) before the take is levelled as a whole
export const level = (x, rel) => { const g = dB(rel - lu(x)); return x.map((v) => v * g); };
// played at a rate (2 is an octave up and twice as fast), or a rate that changes with the output's time in seconds
export function vari(x, rate) {
  const f = typeof rate === 'number' ? () => rate : rate, y = [];
  for (let p = 0; p < x.length - 1;) {
    const j = Math.floor(p), fr = p - j;
    y.push(x[j] * (1 - fr) + x[j + 1] * fr);
    p += f(y.length / R);
  }
  return Float32Array.from(y);
}
// in over `a` seconds, held till `h`, out by `e` (raised cosines), and cut there
export function shape(x, a, h, e) {
  const n = Math.min(x.length, Math.round(e * R)), y = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const t = i / R;
    y[i] = x[i] * (a > 0 ? ease(t / a) : 1) * (t < h ? 1 : ease((e - t) / (e - h)));
  }
  return y;
}
export const reversed = (x) => Float32Array.from(x).reverse();
// peaks rounded off: nothing much more than `crest` dB over its loudest 50 ms (a paper's crack, without the sparkle)
export function soften(x, crest) {
  const c = peakRms(x, 0.05) * dB(crest);
  return x.map((v) => c * Math.tanh(v / c));
}
export const hp = (x, f, q = 0.707) => biquad(x, 'highpass', f, q);
export const lp = (x, f, q = 0.707) => biquad(x, 'lowpass', f, q);

// a struck note: each partial rises over `attack` (a raised cosine, so no click) and falls away exponentially
export function strike(bus, at, f, partials, gain, attack = 0.005) {
  const o = Math.round(at * R);
  for (const [ratio, level, t60] of partials) {
    const fr = f * ratio;
    if (fr > 11000) continue;
    const k = Math.log(1000) / t60, n = Math.min(bus.length - o, Math.round(t60 * 1.2 * R)), w = (2 * Math.PI * fr) / R;
    for (let i = Math.max(0, -o); i < n; i++) {
      const t = i / R, rise = t < attack ? 0.5 - 0.5 * Math.cos((Math.PI * t) / attack) : 1;
      bus[o + i] += gain * level * rise * Math.exp(-k * t) * Math.sin(w * i);
    }
  }
}

// ---------------------------------------------------------------------------------------------------------------
// The finish

export function loudness(path, input = []) {
  const log = ffmpeg([...input, '-i', path, '-af', 'ebur128=peak=true', '-f', 'null', '-']);
  const i = /I:\s+(-?[\d.]+) LUFS/.exec(log.slice(log.lastIndexOf('Summary:')));
  const tp = /Peak:\s+(-?[\d.]+|-inf) dBFS/.exec(log.slice(log.lastIndexOf('Summary:')));
  return { i: Number(i?.[1]), tp: Number(tp?.[1]) };
}

// raw samples to OGG Vorbis. bitexact and no tags: the same input gives the same bytes
function encode(wav, out, raw = RAW) {
  ffmpeg([...raw, '-i', wav, '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '6', out]);
}

// encoded at the level it has, for a sound played along with others; its peaks held under -2 dB
export function encodeAsIs(x, out, tmp) {
  const wav = join(tmp, 'asis.f32');
  writeF32(wav, limit(x, 10 ** (-2 / 20)));
  encode(wav, out);
  return loudness(out);
}

// ---------------------------------------------------------------------------------------------------------------
// Stereo (the voice wizard's sounds): a sound is a pair, [left, right], each a Float32Array

export const RAW2 = ['-f', 'f32le', '-ar', String(R), '-ac', '2'];
export function deinterleave(x) {
  const n = x.length >> 1, l = new Float32Array(n), r = new Float32Array(n);
  for (let i = 0; i < n; i++) { l[i] = x[2 * i]; r[i] = x[2 * i + 1]; }
  return [l, r];
}
function interleave([l, r]) {
  const y = new Float32Array(l.length * 2);
  for (let i = 0; i < l.length; i++) { y[2 * i] = l[i]; y[2 * i + 1] = r[i]; }
  return y;
}
// both speakers through the same steps
export const both = (p, f) => [f(p[0]), f(p[1])];
// set in the stereo field, -1 left to 1 right, at constant power: the middle as it is, a side up to 3 dB louder
export function bal([l, r], p = 0) {
  const a = ((p + 1) * Math.PI) / 4, gl = Math.cos(a) * Math.SQRT2, gr = Math.sin(a) * Math.SQRT2;
  return [l.map((v) => v * gl), r.map((v) => v * gr)];
}
export function add2(bus, sig, at, gain = 1) { add(bus[0], sig[0], at, gain); add(bus[1], sig[1], at, gain); }
// K-weighted loudest 200 ms per speaker (the two speakers' mean power: a mono sound in both reads as lu() reads it alone)
export function lu2([l, r]) {
  const n = Math.max(l.length, Math.round(0.25 * R));
  const k = (x) => { const y = new Float32Array(n); y.set(x); return biquad(biquad(y, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5); };
  const kl = k(l), kr = k(r), w = Math.round(0.2 * R);
  let m = 0;
  for (let i = 0; i + w <= n; i += 441) { let e = 0; for (let j = 0; j < w; j++) e += kl[i + j] ** 2 + kr[i + j] ** 2; m = Math.max(m, e / (2 * w)); }
  return -0.691 + 10 * Math.log10(m || 1e-18);
}
// a layer at `rel` dB (lu2) before the sound is levelled as a whole
export const level2 = (p, rel) => { const g = dB(rel - lu2(p)); return both(p, (x) => x.map((v) => v * g)); };
// the side (left less right) scaled by `w` (0 mono, 1 as it is), none of it under `low` Hz: the low end in the middle
export function width([l, r], w = 1, low = 0) {
  const m = l.map((v, i) => (v + r[i]) / 2);
  let s = l.map((v, i) => ((v - r[i]) / 2) * w);
  if (low) s = biquad(biquad(s, 'highpass', low), 'highpass', low);
  return [m.map((v, i) => v + s[i]), m.map((v, i) => v - s[i])];
}
// how wide: the side's energy over the mid's above `above` Hz, in dB (-Infinity for mono, 0 for unrelated speakers)
export function sideOverMid([l, r], above = 150) {
  const e = (x) => biquad(biquad(x, 'highpass', above), 'highpass', above).reduce((a, v) => a + v * v, 0);
  const m = e(l.map((v, i) => (v + r[i]) / 2)), s = e(l.map((v, i) => (v - r[i]) / 2));
  return 10 * Math.log10((s || 1e-30) / (m || 1e-30));
}
// Freeverb in stereo from one input: the left as reverb() gives it, the right with Freeverb's 23-sample spread
export const reverb2 = (x, room = 0.72, damp = 0.5) => [freeverb(x, room, damp, 0), freeverb(x, room, damp, 23)];
// the limiter on both speakers at once: the gain the louder of the two needs, on both
export function limit2([l, r], ceiling) {
  const g = limitGain(l.map((v, i) => Math.max(Math.abs(v), Math.abs(r[i]))), ceiling);
  return [l.map((v, i) => v * g[i]), r.map((v, i) => v * g[i])];
}
// a pair encoded as stereo OGG at the level it has, its peaks held under -2 dB
export function encodeAsIs2(p, out, tmp) {
  const wav = join(tmp, 'asis2.f32');
  writeF32(wav, interleave(limit2(p, 10 ** (-2 / 20))));
  encode(wav, out, RAW2);
  return loudness(out);
}

// gain to a loudness (LUFS) with the peaks held under a ceiling, then encoded; the ceiling comes down if Vorbis overshoots
export function finish(mix, out, tmp, target = -16) {
  const wav = join(tmp, 'mix.f32');
  let ceiling = -2, last;
  for (let round = 0; round < 4; round++) {
    let gain = 1, y = mix;
    for (let pass = 0; pass < 6; pass++) {
      y = limit(mix.map((v) => v * gain), 10 ** (ceiling / 20));
      writeF32(wav, y);
      const m = loudness(wav, RAW);
      if (Math.abs(m.i - target) < 0.1) break;
      gain *= 10 ** ((target - m.i) / 20);
    }
    encode(wav, out);
    last = loudness(out);
    if (last.tp <= -1.1) break;
    ceiling -= last.tp + 1.2;
  }
  const json = ffmpeg(['-i', out, '-af', 'loudnorm=I=-16:TP=-1:LRA=11:print_format=json', '-f', 'null', '-']);
  const ln = JSON.parse(json.slice(json.lastIndexOf('{'), json.lastIndexOf('}') + 1));
  return { ...last, ceiling, loudnorm: { input_i: ln.input_i, input_tp: ln.input_tp } };
}

const NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
export function noteOf(f) {
  const m = 69 + 12 * Math.log2(f / 440), r = Math.round(m), c = Math.round((m - r) * 100);
  return `${NAMES[r % 12]}${Math.floor(r / 12) - 1}${c >= 0 ? '+' : ''}${c}c`;
}

// <stem>-spectrum.png and <stem>-wave.png beside the sound
export function pictures(out) {
  const stem = out.replace(/\.ogg$/, '');
  ffmpeg(['-i', out, '-lavfi', 'showspectrumpic=s=1200x480:legend=1:stop=10000:color=magma:win_func=hann', `${stem}-spectrum.png`]);
  ffmpeg(['-i', out, '-lavfi', 'showwavespic=s=1200x200:colors=0xf0c040', `${stem}-wave.png`]);
}
