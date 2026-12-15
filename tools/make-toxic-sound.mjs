// The toxic player's sound: a real "womp womp wooomp" (you've met someone who stinks, and everyone feels worse for it), its
// long last beat landing with the game's own acid, whose tail follows it. The addon plays those at the same moment (PlaySoundFile
// by id, toxic's `sound` in FantasyForce.lua). This makes our half alone, as OGG Vorbis (mono, 44.1 kHz), at the level it
// needs beside them. The game's files are Blizzard's: never ship them or a mix with them. Nothing is played: ffmpeg and this
// script render it offline.
//   Our half is all recordings, nothing synthesized: someone playing or saying the womps (CC0), slowed a little, the last
//     sagging away, and a plop of Yellowstone mud under that one (National Park Service, public domain).
//     addon/FantasyForce/Media/SOURCES.md has each file's page.
//   <src> holds mudpot.mp3, cornet.ogg, trombone.ogg, horn.ogg and voice.wav.
//   <game> holds the game's files, their names starting with their ids ("1936971-..."), read out of the install.
//   node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>          writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> <game> --preview <dir>      writes toxic-a.ogg to -e.ogg, each mixed with the acid
//                                                                     as the game would (to hear, not to ship), and pictures
import { mkdirSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, encodeAsIs, ffmpeg, finish, loudest, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// The game's sound with it: fx_acidhissbubbles_impact_med_01, its punch at 0.11 s, then the long sizzling tail.
const ACID = 1936971, PUNCH = 0.11;
// mudpot.mp3: one plop, 25 dB clear of the mud
const PLOP = 103.62;

// Three beats from each recording, the last drawn out: where each womp starts and ends in it (seconds, found by level and
// pitch), how fast it's played (under 1 is lower and slower), how far its end sags (0.8: down to 0.8 of its pitch), and how
// much it's stretched without changing its pitch. beat: seconds from one womp to the next. lead: how far the womps' loudest
// moment stands over the acid's, in dB.
const cornet = { file: 'cornet.ogg', womps: [[0.81, 1.07, 0.8, 0.97], [1.39, 1.66, 0.8, 0.97], [1.97, 2.71, 0.78, 0.82]] };
const CANDIDATES = {
  a: { name: 'the cornet', layers: [cornet], beat: 0.32, lead: 2 },
  b: { name: 'the trombone', layers: [{ file: 'trombone.ogg', womps: [[1.42, 1.74, 1, 0.97], [2.23, 2.55, 0.98, 0.97], [3.22, 4.08, 0.95, 0.82]] }], beat: 0.32, lead: 3 },
  c: { name: 'the French horn', layers: [{ file: 'horn.ogg', womps: [[0.28, 0.59, 0.92, 0.97], [1.04, 1.35, 0.9, 0.97], [1.76, 2.60, 0.86, 0.82]] }], beat: 0.34, lead: 3 },
  // the cornet, and the voice an octave under it
  d: { name: 'the cornet and the ogre', layers: [cornet, { file: 'voice.wav', gain: 0.9, womps: [[0.215, 0.46, 0.664, 0.97], [0.215, 0.46, 0.627, 0.97], [0.49, 0.95, 0.768, 0.82, 1.6]] }], beat: 0.33, lead: 3 },
  e: { name: 'the ogre', layers: [{ file: 'voice.wav', womps: [[0.215, 0.475, 0.76, 0.97], [0.215, 0.475, 0.71, 0.97], [0.49, 0.95, 0.64, 0.84, 1.35]] }], beat: 0.34, lead: 3 },
};
const START = 0.04;

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

function makeSource(src, game, tmp) {
  function read(path, from = []) {
    const out = join(tmp, 'cut.f32');
    const af = from.indexOf('-af'), [before, after] = af < 0 ? [from, []] : [from.slice(0, af), from.slice(af)];
    ffmpeg([...before, '-i', path, ...after, '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    return readF32(out);
  }
  const acid = readdirSync(game).find((f) => f.startsWith(`${ACID}-`));
  if (!acid) throw new Error(`no ${ACID}-... in ${game}`);
  return { acid: read(join(game, acid)), plop: read(join(src, 'mudpot.mp3'), ['-ss', String(PLOP - 0.012), '-t', '0.3']), take: (file, [from, to, , , stretch = 1]) => biquad(read(join(src, file), ['-ss', String(from), '-t', String(to - from), ...(stretch === 1 ? [] : ['-af', `rubberband=tempo=${1 / stretch}`])]), 'highpass', 60) };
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

// our half alone, levelled against the acid, and how late the acid starts so its punch lands as the last womp does
function render(source, key) {
  const c = CANDIDATES[key], last = START + 2 * c.beat;
  const parts = c.layers.flatMap(({ file, womps, gain = 1 }) => womps.map((w, i) => [womp(source.take(file, w), w), START + i * c.beat, gain * (i < 2 ? 0.85 : 1)]));
  const end = Math.max(...parts.map(([y, at]) => at + y.length / R)), bus = new Float32Array(Math.round((end + 0.3) * R));
  for (const [y, at, gain] of parts) add(bus, y, at, gain);
  const top = source.plop.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  add(bus, source.plop.map((v, i) => (v / top) * ease((0.3 - i / R) / 0.14)), last, 0.4);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((loudest(source.acid) + c.lead - loudest(ours)) / 20), late = Math.max(0, Math.round((last + 0.05 - PUNCH) * 100) / 100);
  ours = ours.map((v) => v * gain);
  const mix = new Float32Array(Math.round(2.2 * R));
  add(mix, source.acid, late);
  add(mix, ours, 0);
  return { ours, mix, late, last, end };
}

const [src, game, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && game && pick ? makeSource(src, game, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const [key, c] of Object.entries(CANDIDATES)) {
      const { ours, mix, late, last, end } = render(source, key), out = join(dir, `toxic-${key}.ogg`), level = finish(mix, out, tmp);
      console.log(`${key.toUpperCase()}: ${c.name}; last womp ${last.toFixed(2)} to ${end.toFixed(2)} s, acid ${late} s late`);
      console.log(`  acid ${loudest(source.acid).toFixed(1)}, ours ${loudest(ours).toFixed(1)}, as played ${loudest(mix).toFixed(1)} (loudest 200 ms, K-weighted); preview ${level.i} LUFS, true peak ${level.tp} dBTP`);
      pictures(out);
    }
  } else if (source && CANDIDATES[pick]) {
    const { ours, late } = render(source, pick), out = join(media, 'Toxic.ogg'), level = encodeAsIs(ours, out, tmp);
    console.log(`${pick.toUpperCase()}: ${CANDIDATES[pick].name}, our half -> ${out}; ${level.i} LUFS, true peak ${level.tp} dBTP\n  play it with ${ACID}, ${late} s late`);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src> <game> <a|b|c|d|e>  or  <src> <game> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
