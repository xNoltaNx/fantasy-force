// The GOATED sound: a goat bleat tuned to sing, with chimes and sparkle around it, as OGG Vorbis (mono, 44.1 kHz,
// -13 LUFS, as loud as the toxic sound is in the game, true peak under -1 dBTP). Nothing is played: ffmpeg and this script
// render it offline.
//   The goat: bleat C of the public-domain "Herd of goats bleating" (addon/FantasyForce/Media/SOURCES.md), cleaned as
//     tools/make-goat-bleat.mjs does, then retuned with rubberband (formants kept) from its own measured pitch.
//   The music and sparkle: synthesized here (struck partials, pings, filtered noise), so there's nothing to license.
//   node tools/make-goat-sound.mjs <herd.ogg> <a|b|c>          writes addon/FantasyForce/Media/Goat.ogg
//   node tools/make-goat-sound.mjs <herd.ogg> --preview <dir>  writes goat-a.ogg, -b, -c and their pictures, and prints
//                                                              each one's pitch check and loudness
import { mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW, add, biquad, cents, ffmpeg, finish, hz, loudest, mulberry, noteOf, peakRms, pictures as draw, readF32, reverb,
  strike,
} from './sound-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');

// ---------------------------------------------------------------------------------------------------------------
// The bleat: where it is in the recording, and its parts in seconds from CLIP's start, found from its level every 5 ms
// and its pitch every 10 ms. The flutter is four "eh" pulses about 100 ms apart at about F#4; the sustain a held "eeeh"
// at about C4 that droops toward B3 as it fades.
const CLIP = [24.30, 1.40];
const CLEAN = 'highpass=f=180,bandreject=f=575:width_type=h:w=60,bandreject=f=575:width_type=h:w=60,afftdn=nr=14:nf=-42';
const PULSE = [[0.190, 0.285], [0.290, 0.385], [0.390, 0.485], [0.490, 0.590]];
const FLUTTER = [0.190, 0.662];   // the four pulses and the slide into the sustain
const SUSTAIN = [0.662, 1.235];

// ---------------------------------------------------------------------------------------------------------------
// Instruments: struck partials, [ratio to the note, level, seconds to fall 60 dB]
const CELESTA = [[1, 1, 1.2], [2, 0.2, 0.45], [3, 0.05, 0.2], [5.43, 0.015, 0.06]];
const GLOCK = [[1, 1, 1.0], [2.756, 0.1, 0.22], [5.404, 0.015, 0.06]];
const HANDBELL = [[1, 0.8, 1.6], [1.0016, 0.25, 1.4], [2, 0.06, 0.5], [3, 0.16, 0.6], [4.16, 0.025, 0.2], [5.43, 0.01, 0.08]];
const PLUCK = [[1, 1, 0.6], [2, 0.35, 0.3], [3, 0.12, 0.15]];
// fairy dust: the key's major pentatonic, about 1.7 to 4 kHz
const DUST = {
  C: ['G6', 'A6', 'C7', 'D7', 'E7', 'G7', 'A7'],
  D: ['A6', 'B6', 'D7', 'E7', 'F#7', 'A7', 'B7'],
};

// Each candidate draws into a kit (below): goat(at, parts) places the tuned bleat, strike(at, note, instrument, level)
// a note, ping, dust and twinkle the sparkle, air a breath of shimmer. Times in seconds.
const CANDIDATES = {
  // A, twinkle then the bleat (D major). The celesta plays the goat's own rhythm first, four quick notes and a long
  // one: D5 F#5 A5 C#6 rising to the tonic D6 (the leading tone resolving), a wand of pings sweeping up under it. A
  // beat later the goat answers in the same rhythm with the whole bleat: the flutter on F#4 (mi), the sustain landing
  // on D4 (do), crowned with a soft chord, a low pluck and fairy dust, then a last twinkle. A setup and a punchline
  // that rhyme; mi to do is the sweetest way home.
  a: {
    name: 'twinkle, then the bleat', length: 2.15, seed: 11,
    build(k) {
      const s = 0.1, ting = 4 * s, answer = ting + 0.4, land = answer + (SUSTAIN[0] - FLUTTER[0]);
      ['D5', 'F#5', 'A5', 'C#6'].forEach((n, i) => k.strike(i * s, n, CELESTA, 0.22));
      k.strike(ting, 'D6', CELESTA, 0.28);
      const wand = ['A5', 'B5', 'D6', 'E6', 'F#6', 'A6', 'B6', 'D7'];
      wand.forEach((n, i) => k.ping(0.015 + i * (ting / wand.length), n, 0.07, 0.14));
      k.dust(ting, 0.5, DUST.D, 10, 0.06);
      k.goat(answer, [[...FLUTTER, 'F#4'], [...SUSTAIN, 'D4', 4]], { db: 2 });
      for (const n of ['D5', 'F#5', 'A5']) k.strike(land, n, CELESTA, 0.07);
      k.strike(land, 'D3', PLUCK, 0.2);
      k.dust(land, 0.55, DUST.D, 18, 0.11);
      k.air(land - 0.05, 0.6, 0.014);
      k.twinkle(answer + SUSTAIN[1] - FLUTTER[0] - 0.1, ['A6', 'D7', 'F#7'], 0.08);
    },
  },
  // B, the singing goat (C major, 150 BPM, eighths of 0.2 s). The goat sings sol la sol mi on its four flutter
  // pulses, a little longer, in even eighths, then DO on its sustain on beat 3: G4 A4 G4 E4 | C4. A soft glockenspiel
  // doubles each note two octaves up; DO gets a soft chord and sparkle. A sing-song turn and a stepwise fall home,
  // in the bleat's own rhythm (four quick, one long) slowed into a tune, and a last twinkle.
  b: {
    name: 'the singing goat', length: 1.8, seed: 5,
    build(k) {
      const e = 0.2, t0 = 0.02;
      [['G4', 'G6'], ['A4', 'A6'], ['G4', 'G6'], ['E4', 'E6']].forEach(([sing, bell], i) => {
        k.goat(t0 + i * e - 0.02, [[...PULSE[i], sing]], { stretch: 1.3, fadeOut: 0.025 });
        k.strike(t0 + i * e, bell, GLOCK, 0.19);
      });
      const doo = t0 + 4 * e;
      k.goat(doo - 0.01, [[...SUSTAIN, 'C4', 4]], { fadeIn: 0.02 });
      k.strike(doo, 'C6', GLOCK, 0.2);
      for (const n of ['C5', 'E5', 'G5']) k.strike(doo, n, CELESTA, 0.07);
      k.strike(doo, 'C3', PLUCK, 0.2);
      k.dust(doo, 0.55, DUST.C, 18, 0.11);
      k.air(doo - 0.05, 0.6, 0.014);
      k.twinkle(doo + SUSTAIN[1] - SUSTAIN[0] - 0.1, ['G6', 'C7', 'E7'], 0.08);
    },
  },
  // C, call and response (C major, 144 BPM, a beat of 0.417 s). Handbells call "ding-dong", E6 C6; the goat answers
  // on beat 2 with its flutter on G4 (sol, a question). The bells again a step lower, F6 D6, over the dominant; the
  // goat answers on beat 4 with its sustain on C4 (do, the answer), under a soft bell chord and fairy dust, and a last
  // twinkle.
  c: {
    name: 'call and response', length: 2.15, seed: 3,
    build(k) {
      const beat = 0.417, e = beat / 2;
      k.strike(0, 'E6', HANDBELL, 0.27);
      k.strike(e, 'C6', HANDBELL, 0.27);
      k.dust(0.02, 0.3, DUST.C, 4, 0.04);
      k.goat(beat - 0.02, [[FLUTTER[0], 0.600, 'G4']], { fadeOut: 0.04, db: 3 });
      k.strike(2 * beat, 'F6', HANDBELL, 0.27);
      k.strike(2 * beat + e, 'D6', HANDBELL, 0.27);
      k.dust(2 * beat + 0.02, 0.3, DUST.C, 4, 0.04);
      const four = 3 * beat;
      k.goat(four - 0.01, [[...SUSTAIN, 'C4', 4]], { fadeIn: 0.02 });
      for (const n of ['C6', 'E6', 'G6']) k.strike(four, n, HANDBELL, 0.07);
      k.strike(four, 'C3', PLUCK, 0.2);
      k.dust(four, 0.55, DUST.C, 18, 0.11);
      k.air(four - 0.05, 0.6, 0.014);
      k.twinkle(four + SUSTAIN[1] - SUSTAIN[0] - 0.1, ['G6', 'C7', 'E7'], 0.08);
    },
  },
};

// ---------------------------------------------------------------------------------------------------------------
// Pitch

// YIN pitch of a 30 ms window starting at sample `at`, between 150 and 600 Hz (the goat's range here); null if unvoiced
function pitchAt(x, at) {
  const N = 1323, minLag = Math.floor(R / 600), maxLag = Math.ceil(R / 150);
  if (at < 0 || at + N + maxLag + 2 > x.length) return null;
  const cm = new Float64Array(maxLag + 2);
  let run = 0;
  cm[0] = 1;
  for (let lag = 1; lag <= maxLag + 1; lag++) {
    let d = 0;
    for (let j = 0; j < N; j++) { const v = x[at + j] - x[at + j + lag]; d += v * v; }
    run += d;
    cm[lag] = run ? (d * lag) / run : 1;
  }
  // the first dip under 0.2, else the deepest if it's under 0.4 (a rough voice), else unvoiced
  let best = -1;
  for (let l = minLag; l <= maxLag; l++) {
    if (cm[l] < 0.2 && cm[l] <= cm[l - 1] && cm[l] <= cm[l + 1]) { best = l; break; }
  }
  if (best < 0) {
    for (let l = minLag; l <= maxLag; l++) if (best < 0 || cm[l] < cm[best]) best = l;
    if (cm[best] >= 0.4) return null;
  }
  const a = cm[best - 1], b = cm[best], c = cm[best + 1], den = a - 2 * b + c;
  return R / (best + (den ? (a - c) / (2 * den) : 0));
}
// the median pitch over [from, to] seconds, every 5 ms, and how many frames were voiced
function medianPitch(x, from, to) {
  const found = [];
  for (let t = from; t + 0.03 <= to + 1e-9; t += 0.005) { const p = pitchAt(x, Math.round(t * R)); if (p) found.push(p); }
  if (!found.length) return null;
  found.sort((a, b) => a - b);
  return { hz: found[found.length >> 1], frames: found.length, low: found[Math.floor(found.length * 0.1)], high: found[Math.floor(found.length * 0.9)] };
}

// ---------------------------------------------------------------------------------------------------------------
// The kit a candidate draws with

// the goat's level before the finish: each call's loudest 50 ms, as RMS in dB
const GOAT_RMS = -12;

function makeKit(source, seed, length) {
  const music = new Float32Array(Math.round(length * R)), voice = new Float32Array(music.length);
  const rnd = mulberry(seed), checks = [];
  const kit = {
    music, voice, checks,
    strike: (at, note, inst, gain) => strike(music, at, hz(note), inst, gain),
    ping: (at, note, gain, t60) => strike(music, at, hz(note), [[1, 1, t60], [2, 0.05, t60 / 2]], gain, 0.002),
    // scattered pings over `dur`, thicker at the start and fading
    dust(at, dur, notes, count, gain) {
      for (let i = 0; i < count; i++) {
        const t = at + dur * rnd() ** 1.5, note = notes[Math.floor(rnd() * notes.length)], t60 = 0.06 + 0.08 * rnd();
        kit.ping(t, note, gain * (1 - (0.7 * (t - at)) / dur) * (0.5 + 0.5 * rnd()), t60);
      }
    },
    // a last wink: quick pings rising 45 ms apart, each a little softer
    twinkle(at, notes, gain) {
      notes.forEach((n, i) => kit.ping(at + i * 0.045, n, gain * (1 - 0.2 * i), 0.22));
    },
    // noise around 5 kHz with a 14 Hz flutter, swelling in and dying away
    air(at, dur, gain) {
      const n = Math.round(dur * R), noise = new Float32Array(n);
      for (let i = 0; i < n; i++) noise[i] = rnd() * 2 - 1;
      const band = biquad(biquad(noise, 'bandpass', 5000, 0.8), 'lowpass', 8000);
      for (let i = 0; i < n; i++) {
        const t = i / R, env = Math.min(1, t / 0.06) * Math.exp((-3 * t) / dur);
        band[i] *= gain * env * (0.65 + 0.35 * Math.sin(2 * Math.PI * 14 * t));
      }
      add(music, band, at);
    },
    // the bleat's parts [from, to, note, pieces], retuned and placed so `from` of the first plays at `at`; every call
    // is levelled to the same loudest 50 ms, then `db` up or down
    goat(at, parts, { db = 0, ...opts } = {}) {
      const sung = source.tune(parts, opts);
      add(voice, sung.sig, at, (10 ** ((GOAT_RMS + db) / 20)) / peakRms(sung.sig, 0.05));
      checks.push(...sung.checks.map((c) => ({ ...c, at })));
    },
  };
  return kit;
}

// ---------------------------------------------------------------------------------------------------------------
// The bleat, cleaned and ready to tune

function makeSource(herd, tmp) {
  const cleanPath = join(tmp, 'clean.f32');
  ffmpeg(['-ss', String(CLIP[0]), '-t', String(CLIP[1]), '-i', herd, '-ac', '1', '-ar', String(R), '-af', CLEAN, ...RAW.slice(0, 2), cleanPath]);
  const clean = readF32(cleanPath);
  const renders = new Map();
  // the whole clip through rubberband: pitch by `ratio`, `stretch` times as long, formants kept
  function shifted(ratio, stretch) {
    const key = `${ratio.toFixed(4)}x${stretch}`;
    if (!renders.has(key)) {
      const out = join(tmp, `rb-${renders.size}.f32`);
      ffmpeg([...RAW, '-i', cleanPath, '-af', `rubberband=pitch=${ratio.toFixed(5)}:tempo=${(1 / stretch).toFixed(5)}:formant=preserved:pitchq=quality`, '-f', 'f32le', out]);
      renders.set(key, readF32(out));
    }
    return renders.get(key);
  }
  // parts: [[from, to, note, pieces = 1], ...], end to end. Each piece is shifted from its own median pitch to the
  // note (many pieces straighten a drift), and the pieces are crossfaded over 24 ms.
  function tune(parts, { stretch = 1, fadeIn = 0.008, fadeOut = 0.06 } = {}) {
    const XF = 0.024, from = parts[0][0], to = parts.at(-1)[1];
    const pieces = [];
    for (const [a, b, note, count = 1] of parts) {
      for (let k = 0; k < count; k++) pieces.push({ a: a + ((b - a) * k) / count, b: a + ((b - a) * (k + 1)) / count, note });
    }
    const n = Math.round((to - from) * stretch * R), sig = new Float32Array(n), base = Math.round(from * stretch * R);
    pieces.forEach((p, k) => {
      const m = medianPitch(clean, p.a - 0.01, p.b + 0.01);
      if (!m) throw new Error(`no pitch found in the bleat at ${p.a.toFixed(3)}-${p.b.toFixed(3)} s`);
      p.from = m.hz;
      const y = shifted(hz(p.note) / m.hz, stretch);
      for (let i = 0; i < n; i++) {
        const t = from + i / stretch / R;
        const up = k === 0 ? 1 : Math.min(1, Math.max(0, (t - (p.a - XF / 2)) / XF));
        const down = k === pieces.length - 1 ? 1 : Math.min(1, Math.max(0, (p.b + XF / 2 - t) / XF));
        const w = Math.min(up, down);
        if (w > 0) sig[i] += w * (y[base + i] ?? 0);
      }
    });
    const fi = Math.round(fadeIn * R), fo = Math.round(fadeOut * R);
    for (let i = 0; i < fi && i < n; i++) sig[i] *= 0.5 - 0.5 * Math.cos((Math.PI * i) / fi);
    for (let i = 0; i < fo && i < n; i++) sig[n - 1 - i] *= 0.5 - 0.5 * Math.cos((Math.PI * i) / fo);
    // the check: each part's pitch as tuned, against its note (its edges left out)
    const checks = [];
    for (const [a, b, note] of parts) {
      const m = medianPitch(sig, (a - from) * stretch + 0.01, (b - from) * stretch - 0.02);
      const was = medianPitch(clean, a, b);
      checks.push({ note, target: hz(note), was: was?.hz, got: m?.hz, low: m?.low, high: m?.high, part: [a, b] });
    }
    return { sig, checks };
  }
  return { clean, tune };
}

// ---------------------------------------------------------------------------------------------------------------
// Mixing and the finish

function render(source, key) {
  const c = CANDIDATES[key];
  const k = makeKit(source, c.seed, c.length);
  c.build(k);
  // the goat: its nasal edge around 3 kHz eased, a gentle shelf down above 4 kHz, its breath above 8 kHz rolled off
  const goat = biquad(biquad(biquad(k.voice, 'peaking', 3200, 1.2, -3), 'highshelf', 4000, 0.707, -4), 'lowpass', 8000);
  const music = k.music;
  const wetMusic = reverb(music), wetGoat = reverb(goat);
  let mix = new Float32Array(music.length);
  for (let i = 0; i < mix.length; i++) mix[i] = goat[i] + music[i] + 0.3 * wetMusic[i] + 0.1 * wetGoat[i];
  mix = biquad(biquad(mix, 'lowpass', 10000), 'highpass', 30);
  // 3 ms in and 150 ms out, so neither end clicks
  const fi = Math.round(0.003 * R), fo = Math.round(0.15 * R);
  for (let i = 0; i < fi; i++) mix[i] *= 0.5 - 0.5 * Math.cos((Math.PI * i) / fi);
  for (let i = 0; i < fo; i++) mix[mix.length - 1 - i] *= 0.5 - 0.5 * Math.cos((Math.PI * i) / fo);
  return { mix, goat, music, checks: k.checks };
}

function make(source, key, out, tmp, pictures) {
  const { mix, goat, music, checks } = render(source, key);
  const level = finish(mix, out, tmp, -13);
  console.log(`\n${key.toUpperCase()}: ${CANDIDATES[key].name}, ${(mix.length / R).toFixed(2)} s -> ${out}`);
  for (const c of checks) {
    const off = c.got ? cents(c.got, c.target) : NaN;
    console.log(`  goat at ${c.at.toFixed(3)} s, bleat ${c.part[0].toFixed(3)}-${c.part[1].toFixed(3)}: ${c.note} wanted, was ${c.was ? noteOf(c.was) : '?'}, now ${c.got ? noteOf(c.got) : '?'} (${off >= 0 ? '+' : ''}${off.toFixed(0)} cents; 10-90% ${c.low ? noteOf(c.low) : '?'} to ${c.high ? noteOf(c.high) : '?'})`);
  }
  console.log(`  loudest 200 ms, K-weighted, before the finish: goat ${loudest(goat).toFixed(1)}, music ${loudest(music).toFixed(1)}`);
  if (pictures) {
    // the balance through time: each 100 ms, goat over music, K-weighted (blank when one is near silent)
    const kw = (x) => biquad(biquad(x, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5);
    const g = kw(goat), m = kw(music), cells = [];
    const lu = (x, a, n) => { let e = 0; for (let j = a; j < a + n; j++) e += x[j] ** 2; const v = -0.691 + 10 * Math.log10(e / n + 1e-12); return v < -45 ? '  .' : v.toFixed(0).padStart(3); };
    for (let a = 0; a + 4410 <= g.length; a += 4410) cells.push(`${lu(g, a, 4410)}/${lu(m, a, 4410)}`);
    console.log(`  goat/music each 100 ms: ${cells.join(' ')}`);
  }
  console.log(`  finished: ${level.i} LUFS, true peak ${level.tp} dBTP (limiter ceiling ${level.ceiling.toFixed(1)} dB); loudnorm reads ${level.loudnorm.input_i} LUFS, ${level.loudnorm.input_tp} dBTP`);
  if (pictures) draw(out);
}

const [herd, pick, dir] = process.argv.slice(2);
const tmp = herd ? mkdtempSync(join(tmpdir(), 'goat-sound-')) : null;
try {
  if (herd && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    const source = makeSource(herd, tmp);
    for (const key of Object.keys(CANDIDATES)) make(source, key, join(dir, `goat-${key}.ogg`), tmp, true);
  } else if (herd && CANDIDATES[pick]) {
    make(makeSource(herd, tmp), pick, join(media, 'Goat.ogg'), tmp, false);
  } else {
    console.error('usage: node tools/make-goat-sound.mjs <herd.ogg> <a|b|c>  or  <herd.ogg> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  if (tmp) rmSync(tmp, { recursive: true, force: true });
}
