// The toxic player's sound: people choking on gas, then a real "womp womp wooomp" (you've met someone who stinks, and everyone
// feels worse for it), acid sizzling and popping up to its long last beat. The addon plays the game's sounds with ours
// (PlaySoundFile by id, toxic's `sound` in FantasyForce.lua). This makes our half alone, as OGG Vorbis (mono, 44.1 kHz), at
// the level it needs beside them. The game's files are Blizzard's: never ship them or a mix with them. Nothing is played:
// ffmpeg and this script render it offline.
//   Our half is all recordings, nothing synthesized: a muted cornet (CC0), slowed a little, its last womp sagging away, and
//     spitting oil for the pops (PDSounds, public domain). addon/FantasyForce/Media/SOURCES.md has each file's page.
//   The addon can't turn the game's sounds down: PlaySoundFile has no volume, and PlaySound's only reaches sound kits, and
//     Forever has none for these. So a softer moment is a softer file, or one fading from its first instant (StopSound).
//   <src> holds cornet.ogg and oil.ogg.
//   <game> holds the game's files, their names starting with their ids ("1936971-..."), read out of the install.
//   node tools/make-toxic-sound.mjs <src> <game> <a|b|c>              writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> <game> --preview <dir>      writes toxic-a.ogg to -c.ogg, each mixed with the game's
//                                                                     sounds as it would be (to hear, not to ship), and pictures
import { mkdirSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, encodeAsIs, ffmpeg, finish, loudest, mulberry, pictures, readF32, reverb } from './sound-kit.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// oil.ogg: single pops, 30 dB clear of the sizzle
const POPS = [17.10, 19.63, 2.95, 14.90, 3.62, 11.20, 20.47, 9.26];
// cornet.ogg's three beats, the last drawn out: where each womp starts and ends (seconds, found by level and pitch), how fast
// it's played (under 1 is lower and slower), and how far its end sags (0.8: down to 0.8 of its pitch)
const WOMPS = [[0.81, 1.07, 0.8, 0.97], [1.39, 1.66, 0.8, 0.97], [1.97, 2.71, 0.78, 0.82]];
// How loud our half is (K-weighted, its loudest 200 ms)
const OURS = -9;

// The game's sounds: [file id, when it starts, and how long it takes to fade from there, if it does (ms)].
// chokinggasses_impact_oneshot: the first is loudest at 0.13 s, where the fade has it 4 dB down; the rest are
// shorter and about as soft as that on their own, loudest at 0.05 to 0.07 s.
const CHOKE = 4650556, COUGH = 4650566, COUGH2 = 4650564;
// Acid and venom sizzling up to the last womp (fx_acidhissbubbles_impact_small_01, spell_cityofgold_trash_venomblast_impact_01),
// then a hiss that swells under it instead of a hit (spell_ro_poison_impact04, loudest at 0.2 s)
const sizzle = (last) => [[1936978, last - 0.38], [1936984, last - 0.22], [983495, last - 0.08]];

// start: when the first womp comes in, and beat: from one to the next (seconds). coughs: the ones that follow the first, each
// in a gap the cornet leaves.
const CANDIDATES = {
  a: { name: 'coughs between the womps', start: 0.2, beat: 0.37, coughs: [[COUGH, 0.46], [COUGH2, 0.82]] },
  b: { name: 'a fit of coughs, then the womps', start: 0.55, beat: 0.32, coughs: [[COUGH, 0.25], [COUGH2, 0.44]] },
  c: { name: 'coughs trailing off after', start: 0.2, beat: 0.32, coughs: [[COUGH, 1.58], [COUGH2, 1.9]] },
};

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));

const topped = (x) => { const top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0); return x.map((v) => v / top); };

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
    pops: POPS.map((t) => topped(biquad(cut('oil.ogg', t - 0.004, 0.09), 'highpass', 300))),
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

// gas pops from one moment to another: oil spitting, slowed so each has some body, coming faster and louder as they go
function pops(bus, source, from, to) {
  const rnd = mulberry(18), count = 11;
  for (let i = 0; i < count; i++) {
    const u = ((i + 0.6 * rnd()) / count) ** 0.75, r = 0.5 + 0.6 * rnd(), x = source.pops[Math.floor(rnd() * source.pops.length)], y = new Float32Array(Math.round(0.08 * R));
    for (let j = 0; j < y.length && j * r < x.length - 1; j++) y[j] = Math.tanh(1.8 * x[Math.floor(j * r)]) * ease((0.08 - j / R) / 0.03);
    add(bus, y, from + (to - from) * u, (0.22 + 0.3 * u) * (0.7 + 0.3 * rnd()));
  }
}

// our half alone, and mixed with the game's sounds as it's heard
function render(source, key) {
  const c = CANDIDATES[key], last = c.start + 2 * c.beat, womps = source.womps.map((x, i) => womp(x, WOMPS[i]));
  const end = last + womps[2].length / R, bus = new Float32Array(Math.round((end + 0.3) * R));
  womps.forEach((y, i) => add(bus, y, c.start + i * c.beat, i < 2 ? 0.85 : 1));
  pops(bus, source, last - 0.5, last);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((OURS - loudest(ours)) / 20), mix = new Float32Array(Math.round(2.6 * R));
  const game = [[CHOKE, 0, 350], ...c.coughs, ...sizzle(last)].sort((x, y) => x[1] - y[1]);
  ours = ours.map((v) => v * gain);
  for (const [id, at, ms] of game) add(mix, ms ? source.game(id).map((v, i) => v * Math.max(0, 1 - (1000 * i) / R / ms)) : source.game(id), at);
  add(mix, ours, 0);
  const lua = game.map(([id, at, ms]) => `{ ${[id, ...(at || ms ? [Math.round(at * 100) / 100] : []), ...(ms ? [ms] : [])].join(', ')} }`).join(', ');
  return { ours, mix, last, end, lua };
}

const [src, game, pick, dir] = process.argv.slice(2);
const tmp = mkdtempSync(join(tmpdir(), 'toxic-sound-'));
try {
  const source = src && game && pick ? makeSource(src, game, tmp) : null;
  if (source && pick === '--preview' && dir) {
    mkdirSync(dir, { recursive: true });
    for (const [key, c] of Object.entries(CANDIDATES)) {
      const { ours, mix, last, end, lua } = render(source, key), out = join(dir, `toxic-${key}.ogg`), level = finish(mix, out, tmp);
      console.log(`${key.toUpperCase()}: ${c.name}; the last womp ${last.toFixed(2)} to ${end.toFixed(2)} s; with ${lua}`);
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
