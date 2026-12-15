// The toxic player's signature hit: one big swell that lands a third of the way into the game's own poison sounds, which
// the addon plays at the same moment (PlaySoundFile by id, toxic's `sound` in FantasyForce.lua). This makes our half alone,
// as OGG Vorbis (mono, 44.1 kHz), at the level it needs beside them. The game's files are Blizzard's: never ship them or a
// mix with them. Nothing is played: ffmpeg and this script render it offline.
//   Our half is recorded: Yellowstone's mud pots and steam (National Park Service, public domain), a bubbling spring (CC0),
//     and bubbles and boiling oil (PDSounds, public domain); addon/FantasyForce/Media/SOURCES.md has each file's page. The
//     low drone in "dread" and the thump under each hit are synthesized here.
//   <src> holds mudpot.mp3, fumlarge.mp3, toberbreedia.opus, chortling.ogg and oil.ogg.
//   <game> holds the game's files, their names starting with their ids ("1936971-..."), read out of the install.
//   node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> <game> --preview <dir>      writes toxic-a.ogg to -e.ogg, each mixed with its bed
//                                                                     as the game would (to hear, not to ship), and pictures
import { mkdirSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW, add, biquad, encodeAsIs, ffmpeg, finish, loudest, mulberry, peakRms, pictures, readF32, reverb,
} from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// The game's sounds under it, by file id, and how late they start (seconds), so their own big moment lands with ours.
const BEDS = {
  fizz: { ids: [638156, 1892485], late: 0 }, // fx_brewbubblefizz_impact_05; go_ungoroblackbubble02_oneshot_04, a tar bubble at 0.3 s
  acid: { ids: [1936971], late: 0.19 }, // fx_acidhissbubbles_impact_med_01, its punch at 0.11 s
};

// Where the good bits are, in seconds, found by level and pitch.
const PLOPS = [103.62, 30.38, 114.10, 18.44]; // mudpot.mp3: single plops, 25 to 30 dB clear of the mud, ringing near C3
const BUBBLES = [12.60, 10.50, 9.68, 20.06]; // toberbreedia.opus: single round bubbles, about 930 Hz
const STEAM = [24, 4]; // fumlarge.mp3
const CHORTLE = [18.05, 1.1]; // chortling.ogg: gas bubbling up through water, over 50 bubbles a second
const POPS = [17.10, 19.63, 2.95, 14.90, 3.62, 11.20, 20.47, 9.26]; // oil.ogg: single pops, 30 dB clear of the sizzle

// Three signatures, each landing at HIT seconds: the first third.
const HIT = 0.3;
const SIGNATURES = {
  // the pressure builds, everything sucked backward and up, then one huge bubble bursts
  burst(k) {
    k.suck(HIT, 0.29, 1.5);
    k.plop(HIT, 0, { gain: 1.1, rate: [0.6, 0.8] });
    k.plop(HIT, 1, { gain: 0.8, rate: [0.9, 1.2] });
    k.bubble(HIT, 1, { gain: 1, rate: [0.15, 0.27], dur: 0.34 });
    k.thump(HIT, 0.95, 0.12);
    k.pops(HIT + 0.01, 0.24, 8, 0.8);
  },
  // something low and wrong leans in, peaks, and sinks away
  dread(k) {
    k.dread(0.004, HIT, 0.95, 0.95);
    k.suck(HIT, 0.26, 0.5);
    k.plop(HIT, 0, { gain: 0.65, rate: [0.65, 0.85] });
    k.thump(HIT, 0.6, 0.12);
  },
  // one giant bubble, swooping up from the deep until it pops
  gloop(k) {
    k.gloop(0.02, HIT - 0.02, 1.1);
    k.plop(HIT, 1, { gain: 1, rate: [1, 1.5] });
    k.bubble(HIT, 0, { gain: 0.8, rate: [0.45, 0.8] });
    k.thump(HIT, 0.7, 0.08);
    k.pops(HIT + 0.005, 0.16, 5, 0.8);
  },
};

// lead: how far the signature's loudest moment stands over the bed's, in dB
const CANDIDATES = {
  a: { name: 'fizz and tar, the burst', bed: 'fizz', sign: 'burst', lead: 7, seed: 5 },
  b: { name: 'fizz and tar, the dread', bed: 'fizz', sign: 'dread', lead: 6, seed: 6 },
  c: { name: 'acid, the burst', bed: 'acid', sign: 'burst', lead: 0, seed: 7 },
  d: { name: 'acid, the dread', bed: 'acid', sign: 'dread', lead: 0, seed: 8 },
  e: { name: 'fizz and tar, the gloop', bed: 'fizz', sign: 'gloop', lead: 7, seed: 9 },
};

// ---------------------------------------------------------------------------------------------------------------
// The recordings

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

function makeSource(src, game, tmp) {
  function read(path, from = []) {
    const out = join(tmp, 'cut.f32');
    ffmpeg([...from, '-i', path, '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    return readF32(out);
  }
  const cut = (file, start, length) => biquad(read(join(src, file), ['-ss', String(start), '-t', String(length)]), 'highpass', 45);
  const topped = (x) => { const top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0); return x.map((v) => v / top); };
  // loud and quiet brought together, so the small bubbles come up
  const even = (x, drive) => { let e = 0; for (const v of x) e += v * v; const g = drive / Math.sqrt(e / x.length); return x.map((v) => Math.tanh(v * g)); };
  const level = (x, to) => { const g = to / peakRms(x, 0.2); return x.map((v) => v * g); };
  const files = readdirSync(game), beds = {};
  for (const [name, { ids, late }] of Object.entries(BEDS)) {
    beds[name] = new Float32Array(Math.round(1.7 * R));
    for (const id of ids) {
      const file = files.find((f) => f.startsWith(`${id}-`));
      if (!file) throw new Error(`no ${id}-... in ${game}`);
      add(beds[name], read(join(game, file)), late);
    }
  }
  return {
    beds,
    plops: PLOPS.map((t) => topped(cut('mudpot.mp3', t - 0.012, 0.3))),
    bubbles: BUBBLES.map((t) => topped(biquad(cut('toberbreedia.opus', t - 0.008, 0.11), 'highpass', 400))),
    steam: level(cut('fumlarge.mp3', ...STEAM), 0.3),
    chortle: even(cut('chortling.ogg', ...CHORTLE), 0.75),
    pops: POPS.map((t) => topped(biquad(cut('oil.ogg', t - 0.004, 0.09), 'highpass', 300))),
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
      const y = bent(source.plops[which], rate, 0.3);
      for (let i = 0; i < y.length; i++) y[i] = gain * Math.tanh(1.9 * y[i]) * ease((0.3 - i / R) / 0.14);
      add(bus, y, at - 0.012 / rate[0]); // its hit on the beat
    },
    // a single bubble slowed until it's fat, its pitch rising as it closes
    bubble(at, which, { gain, rate, dur = 0.24 }) {
      const y = bent(source.bubbles[which], rate, dur);
      for (let i = 0; i < y.length; i++) y[i] = gain * Math.tanh(1.8 * y[i]) * ease((dur - i / R) / 0.1);
      add(bus, biquad(y, 'lowpass', 3500), at - 0.008 / rate[0]);
    },
    // a swell: bubbles and steam run backward, rising and opening up, cut dead just before `to`
    suck(to, dur, gain) {
      const n = Math.round(dur * R), back = bent(source.chortle.slice(0, Math.round(0.6 * R)).reverse(), [0.55, 1.5], dur);
      const air = source.steam.slice(R, R + n);
      for (let i = 0; i < n; i++) back[i] = 0.8 * back[i] + 0.9 * air[i];
      const y = sweep(back, (t) => 260 * (7500 / 260) ** ((t / dur) ** 1.3), 2.2);
      for (let i = 0; i < n; i++) { const u = i / n; y[i] = gain * Math.tanh(1.5 * y[i]) * u ** 2.2 * ease((1 - u) * dur / 0.012); }
      add(bus, y, to - 0.014 - dur);
    },
    // two saws a half step apart, low enough to feel, with steam in them: swelling to \`peak\`, then sinking in pitch and
    // closing up. One held growl, no tune.
    dread(at, peak, dur, gain) {
      const n = Math.round(dur * R), x = new Float32Array(n);
      let p = 0, q = 0.3;
      for (let i = 0; i < n; i++) {
        const t = i / R, f = 73.4 * (t < peak ? 0.94 + 0.1 * ease(t / peak) : 1.04 * 0.74 ** ((t - peak) / (dur - peak)));
        p = (p + f / R) % 1;
        q = (q + (f * 1.0595) / R) % 1;
        x[i] = 0.5 * (2 * p - 1) + 0.42 * (2 * q - 1) + 0.5 * source.steam[2 * R + i];
      }
      const open = (t) => (t < peak ? 130 * (1500 / 130) ** (ease(t / peak) ** 1.4) : 1500 * (150 / 1500) ** Math.min(1, (t - peak) / 0.45));
      const y = sweep(x, open, 2.6);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] = gain * Math.tanh(1.5 * y[i]) * (t < peak ? ease(t / peak) ** 1.7 : Math.exp(-(t - peak) / 0.24)) * ease((dur - t) / 0.2); }
      add(bus, y, at);
    },
    // one bubble slowed to a tenth, swooping up and swelling until it pops
    gloop(at, dur, gain) {
      const y = sweep(bent(source.bubbles[0].subarray(Math.round(0.006 * R)), [0.1, 0.52], dur), (t) => 300 + 2200 * (t / dur) ** 2, 3);
      // the recording dies away as it goes; held up here so it grows instead
      const hold = Math.round(0.02 * R);
      let e = 0;
      for (let i = 0; i < y.length; i++) {
        const u = i / y.length, a = Math.abs(y[i]);
        e = Math.max(a, e * (1 - 1 / hold));
        y[i] = gain * (y[i] / Math.max(e, 0.02)) * 0.8 * (0.12 + 0.88 * u ** 1.6) * ease((i / R) / 0.02) * ease(((1 - u) * dur) / 0.008);
      }
      add(bus, biquad(y, 'lowpass', 2600), at);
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
    // the punch under the hit, `tail` how long it rings
    thump(at, gain, tail) {
      const n = Math.round(0.5 * R), y = new Float32Array(n);
      let p = 0;
      for (let i = 0; i < n; i++) { const t = i / R; p += (2 * Math.PI * (46 + 80 * Math.exp(-t / 0.04))) / R; y[i] = gain * Math.tanh(1.6 * Math.sin(p)) * ease(t / 0.003) * Math.exp(-t / tail) * ease((0.5 - t) / 0.1); }
      add(bus, y, at);
    },
  };
}

// ---------------------------------------------------------------------------------------------------------------
// Mixing

// our half alone, levelled against its bed
function render(source, key) {
  const c = CANDIDATES[key], k = makeKit(source, 1.1, c.seed);
  SIGNATURES[c.sign](k);
  const room = reverb(k.bus, 0.6, 0.6);
  let ours = new Float32Array(k.bus.length);
  for (let i = 0; i < ours.length; i++) ours[i] = k.bus[i] + 0.22 * room[i];
  ours = biquad(biquad(ours, 'lowpass', 12000), 'highpass', 38);
  const fi = Math.round(0.002 * R), fo = Math.round(0.2 * R);
  for (let i = 0; i < fi; i++) ours[i] *= ease(i / fi);
  for (let i = 0; i < fo; i++) ours[ours.length - 1 - i] *= ease(i / fo);
  const bed = source.beds[c.bed], gain = 10 ** ((loudest(bed) + c.lead - loudest(ours)) / 20);
  return { bed, ours: ours.map((v) => v * gain) };
}

// when it's loudest, how long it's heard (within 25 dB of that), and its balance: 60-250 Hz, to 1 kHz, to 4 kHz and to
// 12 kHz, against the loudest of them in dB
function shape(x) {
  const H = R / 100, rms = [];
  for (let o = 0; o + H <= x.length; o += H) { let e = 0; for (let i = 0; i < H; i++) e += x[o + i] ** 2; rms.push(10 * Math.log10(e / H + 1e-10)); }
  const top = Math.max(...rms), live = rms.flatMap((v, i) => (v > top - 25 ? [i] : []));
  const bands = [[60, 250], [250, 1000], [1000, 4000], [4000, 12000]].map(([lo, hi]) => { let e = 0; for (const v of biquad(biquad(x, 'highpass', lo), 'lowpass', hi)) e += v * v; return 10 * Math.log10(e / x.length + 1e-10); });
  const most = Math.max(...bands);
  return `loudest at ${(rms.indexOf(top) / 100).toFixed(2)} s, heard ${((live.at(-1) - live[0] + 1) / 100).toFixed(2)} s, low/mid/high/air ${bands.map((v) => (v - most).toFixed(0)).join('/')} dB`;
}

const [src, game, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && game && pick ? makeSource(src, game, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const [key, c] of Object.entries(CANDIDATES)) {
      const { bed, ours } = render(source, key), mix = Float32Array.from(bed);
      add(mix, ours, 0);
      const out = join(dir, `toxic-${key}.ogg`), level = finish(mix.subarray(0, Math.round(1.5 * R)), out, tmp);
      console.log(`${key.toUpperCase()}: ${c.name}; bed ${loudest(bed).toFixed(1)}, ours ${loudest(ours).toFixed(1)}, as played ${loudest(mix).toFixed(1)} (loudest 200 ms, K-weighted)`);
      console.log(`  ${shape(mix)}; preview ${level.i} LUFS, true peak ${level.tp} dBTP`);
      pictures(out);
    }
  } else if (source && CANDIDATES[pick]) {
    const out = join(media, 'Toxic.ogg'), level = encodeAsIs(render(source, pick).ours, out, tmp);
    console.log(`${pick.toUpperCase()}: ${CANDIDATES[pick].name}, our half -> ${out}; ${level.i} LUFS, true peak ${level.tp} dBTP\n  play it with ${BEDS[CANDIDATES[pick].bed].ids.join(' and ')}, ${BEDS[CANDIDATES[pick].bed].late} s late`);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>  or  <src> <game> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
