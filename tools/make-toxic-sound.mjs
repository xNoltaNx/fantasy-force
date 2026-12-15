// The toxic player's sound: a choke of gas, then a real "womp womp wooomp" (you've met someone who stinks, and everyone feels
// worse for it), the game's own acid sizzling out under its long last beat. The addon plays the game's sounds with ours
// (PlaySoundFile by id, toxic's `sound` in FantasyForce.lua). This makes our half alone, as OGG Vorbis (mono, 44.1 kHz), at
// the level it needs beside them. The game's files are Blizzard's: never ship them or a mix with them. Nothing is played:
// ffmpeg and this script render it offline.
//   Our half is all recordings, nothing synthesized: a muted cornet (CC0), slowed a little, its last womp sagging away, and a
//     plop of Yellowstone mud under that one (National Park Service, public domain). addon/FantasyForce/Media/SOURCES.md has
//     each file's page.
//   The addon can't turn the game's sounds down: PlaySoundFile has no volume, and PlaySound's only reaches sound kits, and
//     Forever has none for these. So a softer moment is a softer file, or one fading from its first instant (StopSound).
//   <src> holds cornet.ogg and mudpot.mp3.
//   <game> holds the game's files, their names starting with their ids ("1936971-..."), read out of the install.
//   node tools/make-toxic-sound.mjs <src> <game> <a|b|c>              writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> <game> --preview <dir>      writes toxic-a.ogg to -c.ogg, each mixed with the game's
//                                                                     sounds as it would be (to hear, not to ship), and pictures
import { mkdirSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, encodeAsIs, ffmpeg, finish, loudest, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// mudpot.mp3: one plop, 25 dB clear of the mud
const PLOP = 103.62;
// cornet.ogg's three beats, the last drawn out: where each womp starts and ends (seconds, found by level and pitch), how fast
// it's played (under 1 is lower and slower), and how far its end sags (0.8: down to 0.8 of its pitch)
const WOMPS = [[0.81, 1.07, 0.8, 0.97], [1.39, 1.66, 0.8, 0.97], [1.97, 2.71, 0.78, 0.82]], BEAT = 0.32;
// When the first womp comes in, just after the choke has bitten, and when the last does.
const START = 0.2, LAST = START + 2 * BEAT;
// How loud our half is (K-weighted, its loudest 200 ms)
const OURS = -9;

// The game's sounds: [file id, when it starts, and how long it takes to fade from there, if it does (ms)]
const CHOKE = [4650556, 0, 350]; // chokinggasses_impact_oneshot: loudest at 0.13 s, where the fade has it 4 dB down
// fx_acidhissbubbles_impact_small_01 and spell_cityofgold_trash_venomblast_impact_01: together they sizzle out as long as
// fx_acidhissbubbles_impact_med_01 (1936971) does, without the boom it lands with
const SIZZLE = [[1936978, LAST + 0.03], [1936984, LAST + 0.09]];
const BREATH = [[983495, LAST - 0.08]]; // spell_ro_poison_impact04: no hit at all, a hiss that swells by 0.2 s and dies away

// plop: how much mud is under the last womp
const CANDIDATES = {
  a: { name: 'the same choke, fading; no boom', game: [CHOKE, ...SIZZLE], plop: 0 },
  b: { name: 'the same choke, fading; a soft thud', game: [CHOKE, ...SIZZLE], plop: 1 },
  c: { name: 'the same choke, fading; no hit at all', game: [CHOKE, ...BREATH], plop: 0 },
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
    plop: biquad(cut('mudpot.mp3', PLOP - 0.012, 0.3), 'lowpass', 350).map((v, i) => v * ease(i / (0.015 * R))), // round, no click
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

// our half alone, and mixed with the game's sounds as it's heard
function render(source, key) {
  const c = CANDIDATES[key], womps = source.womps.map((x, i) => womp(x, WOMPS[i]));
  const end = LAST + womps[2].length / R, bus = new Float32Array(Math.round((end + 0.3) * R));
  womps.forEach((y, i) => add(bus, y, START + i * BEAT, i < 2 ? 0.85 : 1));
  const top = source.plop.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  add(bus, source.plop.map((v, i) => (v / top) * ease((0.3 - i / R) / 0.14)), LAST, c.plop);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((OURS - loudest(ours)) / 20), mix = new Float32Array(Math.round(2.3 * R));
  ours = ours.map((v) => v * gain);
  for (const [id, at, ms] of c.game) add(mix, ms ? source.game(id).map((v, i) => v * Math.max(0, 1 - (1000 * i) / R / ms)) : source.game(id), at);
  add(mix, ours, 0);
  const lua = c.game.map(([id, at, ms]) => `{ ${[id, ...(at || ms ? [Math.round(at * 100) / 100] : []), ...(ms ? [ms] : [])].join(', ')} }`).join(', ');
  return { ours, mix, end, lua };
}

const [src, game, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && game && pick ? makeSource(src, game, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const [key, c] of Object.entries(CANDIDATES)) {
      const { ours, mix, end, lua } = render(source, key), out = join(dir, `toxic-${key}.ogg`), level = finish(mix, out, tmp);
      console.log(`${key.toUpperCase()}: ${c.name}; the last womp ${LAST.toFixed(2)} to ${end.toFixed(2)} s; with ${lua}`);
      console.log(`  ours ${loudest(ours).toFixed(1)}, as played ${loudest(mix).toFixed(1)} (loudest 200 ms, K-weighted); preview ${level.i} LUFS, true peak ${level.tp} dBTP`);
      pictures(out);
    }
  } else if (source && CANDIDATES[pick]) {
    const { ours, lua } = render(source, pick), out = join(media, 'Toxic.ogg'), level = encodeAsIs(ours, out, tmp);
    console.log(`${pick.toUpperCase()}: ${CANDIDATES[pick].name}, our half -> ${out}; ${level.i} LUFS, true peak ${level.tp} dBTP\n  play it with ${lua}`);
  } else {
    console.error('usage: node tools/make-toxic-sound.mjs <src> <game> <a|b|c>  or <src> <game> --preview <dir>');
    process.exitCode = 1;
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
