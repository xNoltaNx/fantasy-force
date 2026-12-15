// The toxic player's sound: a real "womp womp" (you've met someone who stinks, and everyone feels worse for it), its second
// womp landing with the game's own acid, whose long tail follows it. The addon plays those at the same moment (PlaySoundFile
// by id, toxic's `sound` in FantasyForce.lua). This makes our half alone, as OGG Vorbis (mono, 44.1 kHz), at the level it
// needs beside them. The game's files are Blizzard's: never ship them or a mix with them. Nothing is played: ffmpeg and this
// script render it offline.
//   Our half is all recordings, nothing synthesized: someone playing or saying the womps (CC0), slowed a little and sagging
//     at the end, and a plop of Yellowstone mud under the second (National Park Service, public domain).
//     addon/FantasyForce/Media/SOURCES.md has each file's page.
//   <src> holds mudpot.mp3, cornet.ogg, trombone.ogg, horn.ogg, cello.ogg and voice.wav.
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

// Two womps from each recording: where each starts and ends in it (seconds, found by level and pitch), how fast it's played
// (under 1 is lower and slower), and how far the end sags (0.8: down to 0.8 of its pitch). gap: the breath between them.
// lead: how far the womps' loudest moment stands over the acid's, in dB.
const CANDIDATES = {
  a: { name: 'the cornet', file: 'cornet.ogg', womps: [[0.80, 1.09, 0.78, 0.97], [1.36, 1.72, 0.76, 0.8]], gap: 0, lead: 2 },
  b: { name: 'the trombone', file: 'trombone.ogg', womps: [[1.38, 1.76, 1, 0.97], [2.20, 2.66, 0.92, 0.78]], gap: 0.02, lead: 3 },
  c: { name: 'the French horn', file: 'horn.ogg', womps: [[0.24, 0.64, 0.88, 0.97], [1.00, 1.46, 0.84, 0.8]], gap: 0, lead: 3 },
  d: { name: 'the cello', file: 'cello.ogg', womps: [[0.66, 0.96, 1.15, 0.94], [0.70, 1.50, 0.95, 0.85]], gap: 0.03, lead: 3 },
  e: { name: 'the voice', file: 'voice.wav', womps: [[0.215, 0.49, 0.7, 0.97], [0.49, 0.95, 0.68, 0.85]], gap: 0, lead: 3 },
};
const START = 0.04;

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

function makeSource(src, game, tmp) {
  function read(path, from = []) {
    const out = join(tmp, 'cut.f32');
    ffmpeg([...from, '-i', path, '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    return readF32(out);
  }
  const acid = readdirSync(game).find((f) => f.startsWith(`${ACID}-`));
  if (!acid) throw new Error(`no ${ACID}-... in ${game}`);
  return { acid: read(join(game, acid)), plop: read(join(src, 'mudpot.mp3'), ['-ss', String(PLOP - 0.012), '-t', '0.3']), take: (file) => biquad(read(join(src, file)), 'highpass', 60) };
}

// one womp cut from a recording at a speed, its last half sagging; its peak at 1, its ends faded so nothing clicks
function womp(x, [from, to, speed, sag]) {
  const y = [], end = to * R;
  for (let p = from * R; p < end && p < x.length - 2;) {
    const j = Math.floor(p), f = p - j, u = (p - from * R) / (end - from * R);
    y.push(x[j] * (1 - f) + x[j + 1] * f);
    p += speed * sag ** ease((u - 0.4) / 0.6);
  }
  const top = y.reduce((m, v) => Math.max(m, Math.abs(v)), 0), n = y.length;
  return Float32Array.from(y, (v, i) => (v / top) * ease(i / (0.02 * R)) * ease((n - i) / (0.09 * R)));
}

// our half alone, levelled against the acid, and how late the acid starts so its punch lands as the second womp does
function render(source, key) {
  const c = CANDIDATES[key], x = source.take(c.file), [one, two] = c.womps.map((w) => womp(x, w));
  const second = START + one.length / R - 0.03 + c.gap, bus = new Float32Array(Math.round((second + two.length / R + 0.3) * R));
  add(bus, one, START, 0.85);
  add(bus, two, second);
  const top = source.plop.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  add(bus, source.plop.map((v, i) => (v / top) * ease((0.3 - i / R) / 0.14)), second, 0.4);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((loudest(source.acid) + c.lead - loudest(ours)) / 20), late = Math.max(0, Math.round((second + 0.05 - PUNCH) * 100) / 100);
  ours = ours.map((v) => v * gain);
  const mix = new Float32Array(Math.round(1.9 * R));
  add(mix, source.acid, late);
  add(mix, ours, 0);
  return { ours, mix, late, second };
}

const [src, game, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && game && pick ? makeSource(src, game, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const [key, c] of Object.entries(CANDIDATES)) {
      const { ours, mix, late, second } = render(source, key), out = join(dir, `toxic-${key}.ogg`), level = finish(mix, out, tmp);
      console.log(`${key.toUpperCase()}: ${c.name}; second womp at ${second.toFixed(2)} s, ours ends ${(ours.length / R - 0.3).toFixed(2)} s, acid ${late} s late`);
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
