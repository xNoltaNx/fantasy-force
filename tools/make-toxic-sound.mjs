// The toxic player's sound: someone chokes on gas, then a real "womp womp wooomp" (you've met someone who stinks, and everyone
// feels worse for it), gas sizzling and popping up to its long last beat, and more coughs after it. The Director's pick,
// 15 December 2026. This makes our half, as OGG Vorbis (mono, 44.1 kHz): all of it but the coughs, which are the game's own and
// which the addon plays with ours (PlaySoundFile by id, toxic's `sound` in FantasyForce.lua). Those files are Blizzard's: never
// ship them or a mix with them. Nothing is played here: ffmpeg and this script render it offline.
//   Ours is all recordings, nothing synthesized: a muted cornet (CC0), slowed a little, its last womp sagging away; spitting oil
//     for the pops; and oil, a Yellowstone steam vent and bubbling water for the sizzle (PDSounds and the National Park Service,
//     public domain). addon/FantasyForce/Media/SOURCES.md has each file's page.
//   The addon can't turn the game's sounds down or darken them: PlaySoundFile has no volume, and PlaySound's only reaches sound
//     kits, and Forever has none for these. So a softer moment is a softer file, or one fading from its first instant
//     (StopSound), and whatever needs its top end shaped has to be ours.
//   <src> holds cornet.ogg, oil.ogg, fumlarge.mp3 and chortling.ogg.
//   node tools/make-toxic-sound.mjs <src>                             writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> --preview <game> <dir>      writes toxic.ogg, mixed with the game's coughs as it's
//                                                                     heard (to hear, not to ship), and its pictures. <game>
//                                                                     holds the coughs, their names starting with their ids
import { mkdirSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, encodeAsIs, ffmpeg, finish, loudest, mulberry, peakRms, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// oil.ogg: single pops, 30 dB clear of the sizzle
const POPS = [17.10, 19.63, 2.95, 14.90, 3.62, 11.20, 20.47, 9.26];
// cornet.ogg's three beats, the last drawn out: where each womp starts and ends (seconds, found by level and pitch), how fast
// it's played (under 1 is lower and slower), and how far its end sags (0.8: down to 0.8 of its pitch)
const WOMPS = [[0.81, 1.07, 0.8, 0.97], [1.39, 1.66, 0.8, 0.97], [1.97, 2.71, 0.78, 0.82]];
// When the first womp comes in, and the beat from one to the next (seconds)
const START = 0.2, BEAT = 0.32, LAST = START + 2 * BEAT;
// How loud the womps and pops are (K-weighted, their loudest 200 ms), and the sizzle (1 to 4 kHz, its loudest 200 ms)
const OURS = -9, SIZZLE = -20;
// Where the sizzle and the pops stop having any sparkle (Hz)
const TOP = 6000;

// The game's coughs, as in toxic's `sound`: [file id, when it starts, and how long it takes to fade from there, if it does (ms)].
// All chokinggasses_impact_oneshot: the first is loudest at 0.13 s, where the fade has it 4 dB down; the two that follow, as the
// last womp dies away, are shorter and about as soft as that on their own.
const COUGHS = [[4650556, 0, 350], [4650566, 1.58], [4650564, 1.9]];

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));
const topped = (x) => { const top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0); return x.map((v) => v / top); };
// the top taken off: nothing much left an octave above TOP
const dark = (x) => biquad(biquad(x, 'lowpass', TOP, 0.54), 'lowpass', TOP, 1.31);

function read(path, tmp, from = []) {
  const out = join(tmp, 'cut.f32');
  ffmpeg([...from, '-i', path, '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
  return readF32(out);
}

function makeSource(src, tmp) {
  const cut = (file, from, length) => read(join(src, file), tmp, ['-ss', String(from), '-t', String(length)]);
  return {
    pops: POPS.map((t) => topped(biquad(cut('oil.ogg', t - 0.004, 0.09), 'highpass', 300))),
    // oil boiling, steam, and gas bubbling up through water, each evened out so nothing in it spikes
    sizzle: [['oil.ogg', 17, 1], ['fumlarge.mp3', 25, 0.7], ['chortling.ogg', 17.6, 0.8]].map(([file, from, level]) => {
      const x = biquad(cut(file, from, 1.7), 'highpass', 500), g = 1 / peakRms(x, 0.4);
      return x.map((v) => level * Math.tanh(1.2 * v * g));
    }),
    womps: WOMPS.map(([from, to]) => biquad(cut('cornet.ogg', from, to - from), 'highpass', 60)),
  };
}

// one womp at a speed, its last half sagging; its peak at 1, its ends faded so nothing clicks
function womp(x, [, , speed, sag]) {
  const y = [];
  for (let p = 0; p < x.length - 2;) {
    const j = Math.floor(p), f = p - j;
    y.push(x[j] * (1 - f) + x[j + 1] * f);
    p += speed * sag ** ease((p / x.length - 0.4) / 0.6);
  }
  const top = y.reduce((m, v) => Math.max(m, Math.abs(v)), 0), n = y.length;
  return Float32Array.from(y, (v, i) => (v / top) * ease(i / (0.02 * R)) * ease((n - i) / ((n > 0.6 * R ? 0.22 : 0.07) * R)));
}

// the sizzle: in at once half a second before the last womp, building up to it, swelling a little under it, then dying away
function sizzle(source) {
  const n = Math.round(1.7 * R), x = new Float32Array(n), before = 0.45;
  for (const y of source.sizzle) add(x, y, 0);
  const y = dark(x).map((v, i) => { const t = i / R, u = t - before; return v * ease(t / 0.05) * (u < 0.15 ? 0.45 + 0.55 * ease(t / (before + 0.15)) : Math.exp(-(u - 0.15) / 0.24)) * ease((1.7 - t) / 0.3); });
  const g = 10 ** (SIZZLE / 20) / peakRms(biquad(biquad(y, 'highpass', 1000), 'lowpass', 4000), 0.2);
  return [y.map((v) => v * g), LAST - before];
}

// gas pops from one moment to another: oil spitting, slowed so each has some body, coming faster and louder as they go
function pops(bus, source, from, to) {
  const rnd = mulberry(18), count = 11;
  for (let i = 0; i < count; i++) {
    const u = ((i + 0.6 * rnd()) / count) ** 0.75, r = 0.5 + 0.6 * rnd(), x = source.pops[Math.floor(rnd() * source.pops.length)], y = new Float32Array(Math.round(0.08 * R));
    for (let j = 0; j < y.length && j * r < x.length - 1; j++) y[j] = Math.tanh(1.8 * x[Math.floor(j * r)]) * ease((0.08 - j / R) / 0.03);
    add(bus, y, from + (to - from) * u, (0.22 + 0.3 * u) * (0.7 + 0.3 * rnd()));
  }
}

// our half
function render(source) {
  const womps = source.womps.map((x, i) => womp(x, WOMPS[i]));
  const bus = new Float32Array(Math.round((LAST + womps[2].length / R + 0.6) * R)), spit = new Float32Array(bus.length);
  womps.forEach((y, i) => add(bus, y, START + i * BEAT, i < 2 ? 0.85 : 1));
  pops(spit, source, LAST - 0.5, LAST);
  add(bus, dark(spit), 0);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((OURS - loudest(ours)) / 20);
  ours = ours.map((v) => v * gain);
  add(ours, ...sizzle(source));
  return ours;
}

const [src, flag, game, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  if (src && flag === '--preview' && game && dir) {
    const mix = new Float32Array(Math.round(2.6 * R)), files = readdirSync(game), out = join(dir, 'toxic.ogg');
    for (const [id, at, ms] of COUGHS) {
      const file = files.find((f) => f.startsWith(`${id}-`));
      if (!file) throw new Error(`no ${id}-... in ${game}`);
      const x = read(join(game, file), tmp);
      add(mix, ms ? x.map((v, i) => v * Math.max(0, 1 - (1000 * i) / R / ms)) : x, at);
    }
    add(mix, render(makeSource(src, tmp)), 0);
    mkdirSync(dir, { recursive: true });
    const level = finish(mix, out, tmp);
    console.log(`${out}: as played ${loudest(mix).toFixed(1)} (loudest 200 ms, K-weighted); preview ${level.i} LUFS, true peak ${level.tp} dBTP`);
    pictures(out);
  } else if (src && !flag) {
    const out = join(media, 'Toxic.ogg'), level = encodeAsIs(render(makeSource(src, tmp)), out, tmp);
    console.log(`${out}: ${level.i} LUFS, true peak ${level.tp} dBTP`);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src>  or  <src> --preview <game> <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
