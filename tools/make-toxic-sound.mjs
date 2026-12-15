// The toxic player's signature hit: a swell and one foul hit (you've met someone who stinks, and everyone feels worse for
// it), landing a third of the way into the game's own poison sounds, whose long tail follows it. The addon plays those
// at the same moment (PlaySoundFile by id, toxic's `sound` in FantasyForce.lua). This makes our half alone,
// as OGG Vorbis (mono, 44.1 kHz), at the level it needs beside them. The game's files are Blizzard's: never ship them or a
// mix with them. Nothing is played: ffmpeg and this script render it offline.
//   Our half is recorded: Yellowstone's mud pots and steam (National Park Service, public domain), a bubbling spring (CC0),
//     and bubbles and boiling oil (PDSounds, public domain); addon/FantasyForce/Media/SOURCES.md has each file's page. The
//     buzz inside the groan and the rip and the thump under each hit are synthesized here.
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

// The game's sounds with it: file ids, and how late each starts (seconds), so its own big moment lands with ours.
const ACID = [1936971, 0.19]; // fx_acidhissbubbles_impact_med_01: its punch at 0.11 s, then the long sizzling tail
const BEDS = {
  acid: [ACID],
  festergut: [ACID, [548955, 0]], // ic_festergut_gasspore01, the plague giant's gas, loudest at 0.31 s
  slime: [ACID, [3550345, 0.25]], // mon_slime_giant_wound_04, a short sick grunt, loudest at 0.05 s
};

// Where the good bits are, in seconds, found by level and pitch.
const PLOPS = [103.62, 30.38, 114.10, 18.44]; // mudpot.mp3: single plops, 25 to 30 dB clear of the mud, ringing near C3
const BUBBLES = [12.60, 10.50, 9.68, 20.06]; // toberbreedia.opus: single round bubbles, about 930 Hz
const STEAM = [24, 4]; // fumlarge.mp3
const CHORTLE = [18.05, 1.1]; // chortling.ogg: gas bubbling up through water, over 50 bubbles a second
const POPS = [17.10, 19.63, 2.95, 14.90, 3.62, 11.20, 20.47, 9.26]; // oil.ogg: single pops, 30 dB clear of the sizzle

// The hits, each landing at HIT seconds: the first third.
const HIT = 0.3;
const SIGNATURES = {
  // a sour groan that sags: the whole party going "ugh"
  groan(k) {
    k.suck(HIT, 0.25, 0.8);
    k.groan(HIT - 0.01, 0.62, 1);
    k.plop(HIT, 0, { gain: 0.7, rate: [0.6, 0.75] });
    k.thump(HIT, 0.7, 0.1);
    k.pops(HIT + 0.03, 0.25, 5, 0.45);
  },
  // a foul wet rip of gas, running down to its last few flaps
  rip(k) {
    k.suck(HIT, 0.22, 0.6);
    k.rip(HIT - 0.005, 0.42, 1.2);
    k.plop(HIT, 1, { gain: 0.6, rate: [0.7, 0.85] });
    k.thump(HIT, 0.6, 0.08);
    k.bubble(HIT + 0.4, 2, { gain: 0.25, rate: [0.22, 0.34] });
  },
  // both: the rip, and the groan it gets
  both(k) {
    k.suck(HIT, 0.25, 0.8);
    k.rip(HIT - 0.005, 0.34, 1);
    k.groan(HIT + 0.07, 0.6, 0.85);
    k.plop(HIT, 0, { gain: 0.7, rate: [0.6, 0.75] });
    k.thump(HIT, 0.8, 0.1);
  },
  // under one of the game's own: the swell in, the weight, and a little of the sour
  under(k) {
    k.suck(HIT, 0.27, 1.2);
    k.groan(HIT, 0.5, 0.4);
    k.plop(HIT, 0, { gain: 0.9, rate: [0.6, 0.75] });
    k.thump(HIT, 0.9, 0.11);
    k.pops(HIT + 0.02, 0.22, 5, 0.5);
  },
};

// lead: how far the signature's loudest moment stands over the acid's, in dB
const CANDIDATES = {
  a: { name: 'the sour groan', bed: 'acid', sign: 'groan', lead: 2, seed: 11 },
  b: { name: 'the foul rip', bed: 'acid', sign: 'rip', lead: 2, seed: 12 },
  c: { name: 'the rip and the groan', bed: 'acid', sign: 'both', lead: 2, seed: 13 },
  d: { name: 'Festergut', bed: 'festergut', sign: 'under', lead: -1, seed: 14 },
  e: { name: 'the sick slime giant', bed: 'slime', sign: 'under', lead: -1, seed: 15 },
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
  for (const [name, parts] of Object.entries(BEDS)) {
    beds[name] = new Float32Array(Math.round(1.7 * R));
    for (const [id, late] of parts) {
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

// a lowpass whose cutoff moves, q its ring (a state-variable filter, stable while it sweeps); band: only what rings
function sweep(x, cutoff, q, band = false) {
  const y = new Float32Array(x.length), k = 1 / q;
  let s1 = 0, s2 = 0;
  for (let i = 0; i < x.length; i++) {
    const g = Math.tan((Math.PI * Math.min(cutoff(i / R), 15000)) / R), a1 = 1 / (1 + g * (g + k)), a2 = g * a1;
    const v3 = x[i] - s2, v1 = a1 * s1 + a2 * v3, v2 = s2 + a2 * s1 + g * a2 * v3;
    s1 = 2 * v1 - s1;
    s2 = 2 * v2 - s2;
    y[i] = band ? v1 * k : v2;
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
    // a groan: sour saws (a half step and a tritone apart) and steam through a mouth closing from "ah" to "oo", sagging
    // most of an octave and wobbling as it goes. One long sinking sound, no tune.
    groan(at, dur, gain) {
      const n = Math.round(dur * R), x = new Float32Array(n), parts = [[1, 1, 0], [1.0595, 0.6, 0.3], [1.414, 0.5, 0.6]];
      for (let i = 0; i < n; i++) {
        const u = i / n, f = 168 * 0.54 ** (ease(u) ** 0.8) * (1 + (0.012 + 0.03 * u) * Math.sin(2 * Math.PI * (6.5 - 2 * u) * (i / R)));
        x[i] = 0.35 * source.steam[2 * R + i];
        for (const part of parts) { part[2] = (part[2] + (f * part[0]) / R) % 1; x[i] += part[1] * (part[2] - 0.5); }
      }
      const mouth = (a, b) => (t) => a * (b / a) ** ease(t / (dur * 0.75)), y = sweep(x, mouth(700, 260), 1.1).map((v) => 0.55 * v);
      for (const [a, b, q, level] of [[760, 330, 5, 2], [1280, 640, 7, 1.5], [2500, 2100, 8, 0.6]]) add(y, sweep(x, mouth(a, b), q, true), 0, level);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] = gain * Math.tanh(2 * y[i]) * ease(t / 0.014) * Math.exp((-2.1 * t) / dur) * ease((dur - t) / (dur * 0.5)); }
      add(bus, y, at);
    },
    // a wet rip of gas: steam and slop let through in flaps, quick at first and never quite even, slowing to the last
    rip(at, dur, gain) {
      const n = Math.round(dur * R), x = new Float32Array(n), slop = bent(source.chortle, [0.6, 0.45], dur);
      let p = 1, rate = 0, size = 1, body = 0;
      for (let i = 0; i < n; i++) {
        const u = i / n;
        if (p >= 1) { p -= 1; rate = (84 - 50 * u ** 0.8) * (0.86 + 0.28 * rnd()); size = 0.7 + 0.3 * rnd(); }
        // a flap: open in a snap, shut again by two thirds through
        const open = p < 0.66 ? Math.sin((Math.PI * p) / 0.66) ** 0.6 : 0;
        body += (2 * Math.PI * rate) / R;
        x[i] = size * open * (1.1 * source.steam[R + i] + 0.6 * slop[i] + 0.5) - 0.28 + 0.25 * Math.sin(body);
        p += rate / R;
      }
      const down = (a, b) => (t) => a * (b / a) ** (t / dur), y = sweep(x, down(1700, 520), 2.4);
      add(y, sweep(x, down(430, 250), 4, true), 0, 0.9);
      for (let i = 0; i < n; i++) { const t = i / R; y[i] = gain * Math.tanh(2.2 * y[i]) * ease(t / 0.006) * Math.exp((-2 * t) / dur) * ease((dur - t) / 0.09); }
      add(bus, biquad(y, 'highpass', 55), at);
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
  const bed = source.beds[c.bed], gain = 10 ** ((loudest(source.beds.acid) + c.lead - loudest(ours)) / 20);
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
    console.log(`${pick.toUpperCase()}: ${CANDIDATES[pick].name}, our half -> ${out}; ${level.i} LUFS, true peak ${level.tp} dBTP\n  play it with ${BEDS[CANDIDATES[pick].bed].map(([id, late]) => `${id}, ${late} s late`).join('; ')}`);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>  or  <src> <game> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
