// The toxic player's sound: a toxic hiss, then a real "womp womp wooomp" (you've met someone who stinks, and everyone feels
// worse for it), its long last beat landing with the game's own acid, whose tail follows it. The addon plays the game's sounds
// with ours (PlaySoundFile by id, toxic's `sound` in FantasyForce.lua). This makes our half alone, as OGG Vorbis (mono,
// 44.1 kHz), at the level it needs beside them. The game's files are Blizzard's: never ship them or a mix with them. Nothing is
// played: ffmpeg and this script render it offline.
//   Our half is all recordings, nothing synthesized: a muted cornet (CC0), slowed a little, its last womp sagging away, and a
//     plop of Yellowstone mud under that one (National Park Service, public domain). E's hiss is ours too: a Yellowstone steam
//     vent and spitting oil (PDSounds, public domain). addon/FantasyForce/Media/SOURCES.md has each file's page.
//   <src> holds cornet.ogg, mudpot.mp3, fumlarge.mp3 and oil.ogg.
//   <game> holds the game's files, their names starting with their ids ("1936971-..."), read out of the install.
//   node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> <game> --preview <dir>      writes toxic-a.ogg to -e.ogg, each mixed with the acid
//                                                                     as the game would (to hear, not to ship), and pictures
import { mkdirSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, encodeAsIs, ffmpeg, finish, loudest, peakRms, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// The game's sound under the last womp: fx_acidhissbubbles_impact_med_01, its punch at 0.11 s, then the long sizzling tail.
const ACID = 1936971, PUNCH = 0.11;
// mudpot.mp3: one plop, 25 dB clear of the mud
const PLOP = 103.62;

// cornet.ogg's three beats, the last drawn out: where each womp starts and ends (seconds, found by level and pitch), how fast
// it's played (under 1 is lower and slower), and how far its end sags (0.8: down to 0.8 of its pitch)
const WOMPS = [[0.81, 1.07, 0.8, 0.97], [1.39, 1.66, 0.8, 0.97], [1.97, 2.71, 0.78, 0.82]], BEAT = 0.32;
// How far the womps' loudest moment stands over the acid's, in dB.
const LEAD = 2;

// The hiss that opens it. id: the game's own, played from the start. leak: ours, its level against the womps'.
// start: when the first womp comes in, just after the hiss has bitten.
const CANDIDATES = {
  a: { name: 'the same acid', id: ACID, start: 0.2 },
  b: { name: 'small acid hiss', id: 1936978, start: 0.15 }, // fx_acidhissbubbles_impact_small_01, loudest at once
  c: { name: 'choking gas', id: 4650556, start: 0.2 }, // chokinggasses_impact_oneshot, loudest at 0.13 s
  d: { name: 'poison spit', id: 983497, start: 0.2 }, // spell_ro_poison_impact05, loudest at 0.13 s
  e: { name: 'the steam leak', leak: 0.8, start: 0.18 },
};

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

function makeSource(src, game, tmp) {
  function read(path, from = []) {
    const out = join(tmp, 'cut.f32');
    ffmpeg([...from, '-i', path, '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    return readF32(out);
  }
  const files = readdirSync(game);
  const cut = (file, from, length) => read(join(src, file), ['-ss', String(from), '-t', String(length)]);
  return {
    game(id) { const f = files.find((name) => name.startsWith(`${id}-`)); if (!f) throw new Error(`no ${id}-... in ${game}`); return read(join(game, f)); },
    plop: cut('mudpot.mp3', PLOP - 0.012, 0.3),
    womps: WOMPS.map(([from, to]) => biquad(cut('cornet.ogg', from, to - from), 'highpass', 60)),
    steam: cut('fumlarge.mp3', 25, 0.8),
    oil: cut('oil.ogg', 17, 0.8),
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

// gas let out through a crack: steam and spitting oil, biting at once, then thinning out under the first two womps
function leak(source) {
  const level = (x) => { const y = biquad(biquad(x, 'highpass', 3000), 'highpass', 3000), g = 0.25 / peakRms(y, 0.2); return y.map((v) => v * g); };
  const steam = level(source.steam), oil = level(source.oil);
  return steam.map((v, i) => { const t = i / R; return Math.tanh(1.5 * (v + 0.6 * oil[i])) * ease(t / 0.012) * (0.25 + 0.75 * Math.exp(-t / 0.2)) * ease((0.8 - t) / 0.45); });
}

// our half alone, levelled against the acid, and the game's sounds with it: [id, how late it starts]. The acid's punch lands
// as the last womp does
function render(source, key) {
  const c = CANDIDATES[key], acid = source.game(ACID), last = c.start + 2 * BEAT, womps = source.womps.map((x, i) => womp(x, WOMPS[i]));
  const end = last + womps[2].length / R, bus = new Float32Array(Math.round((end + 0.3) * R));
  womps.forEach((y, i) => add(bus, y, c.start + i * BEAT, i < 2 ? 0.85 : 1));
  if (c.leak) add(bus, leak(source), 0, c.leak);
  const top = source.plop.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  add(bus, source.plop.map((v, i) => (v / top) * ease((0.3 - i / R) / 0.14)), last, 0.4);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((loudest(acid) + LEAD - loudest(ours)) / 20);
  ours = ours.map((v) => v * gain);
  const parts = [...(c.id ? [[c.id, 0]] : []), [ACID, Math.round((last + 0.05 - PUNCH) * 100) / 100]], mix = new Float32Array(Math.round(2.3 * R));
  for (const [id, late] of parts) add(mix, source.game(id), late);
  add(mix, ours, 0);
  return { ours, mix, parts, last, end };
}

const [src, game, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && game && pick ? makeSource(src, game, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const [key, c] of Object.entries(CANDIDATES)) {
      const { ours, mix, parts, last, end } = render(source, key), out = join(dir, `toxic-${key}.ogg`), level = finish(mix, out, tmp);
      console.log(`${key.toUpperCase()}: ${c.name}; womps from ${c.start} s, the last ${last.toFixed(2)} to ${end.toFixed(2)} s; with ${parts.map(([id, late]) => `${id} at ${late} s`).join(', ')}`);
      console.log(`  ours ${loudest(ours).toFixed(1)}, as played ${loudest(mix).toFixed(1)} (loudest 200 ms, K-weighted); preview ${level.i} LUFS, true peak ${level.tp} dBTP`);
      pictures(out);
    }
  } else if (source && CANDIDATES[pick]) {
    const { ours, parts } = render(source, pick), out = join(media, 'Toxic.ogg'), level = encodeAsIs(ours, out, tmp);
    console.log(`${pick.toUpperCase()}: ${CANDIDATES[pick].name}, our half -> ${out}; ${level.i} LUFS, true peak ${level.tp} dBTP\n  play it with ${parts.map(([id, late]) => `${id} at ${late} s`).join(', ')}`);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>  or  <src> <game> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
