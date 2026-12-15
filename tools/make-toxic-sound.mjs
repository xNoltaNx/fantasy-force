// The toxic player's sound: someone chokes on gas, then a real "womp womp wooomp" (you've met someone who stinks, and everyone
// feels worse for it), gas sizzling and popping up to its long last beat, and more coughs after it. This makes it, as OGG
// Vorbis (mono, 44.1 kHz). In A the coughs are the game's own, which the addon plays with ours (PlaySoundFile by id, toxic's
// `sound` in FantasyForce.lua): those files are Blizzard's, so never ship them or a mix with them. Nothing is played here:
// ffmpeg and this script render it offline.
//   Ours is all recordings, nothing synthesized: a muted cornet (CC0), slowed a little, its last womp sagging away; spitting
//     oil for the pops; oil, a Yellowstone steam vent and bubbling water for the sizzle (PDSounds and the National Park Service,
//     public domain); and, in B and C, someone really choking (CC0). addon/FantasyForce/Media/SOURCES.md has each file's page.
//   The addon can't turn the game's sounds down or darken them: PlaySoundFile has no volume, and PlaySound's only reaches sound
//     kits, and Forever has none for these. So a softer moment is a softer file, or one fading from its first instant
//     (StopSound), and whatever needs its top end shaped has to be ours.
//   <src> holds cornet.ogg, oil.ogg, fumlarge.mp3, chortling.ogg, choke.ogg, choke2.ogg and cough.ogg.
//   <game> holds the game's files, their names starting with their ids ("1936971-..."), read out of the install.
//   node tools/make-toxic-sound.mjs <src> <game> <a|b|c>              writes addon/FantasyForce/Media/Toxic.ogg
//   node tools/make-toxic-sound.mjs <src> <game> --preview <dir>      writes toxic-a.ogg to -c.ogg, each mixed with the game's
//                                                                     sounds as it would be (to hear, not to ship), and pictures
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
// How loud the womps and pops are (K-weighted, their loudest 200 ms), and the sizzle (1 to 4 kHz, its loudest 200 ms)
const OURS = -9, SIZZLE = -20;

// The game's sounds: [file id, when it starts, and how long it takes to fade from there, if it does (ms)].
// chokinggasses_impact_oneshot: the first is loudest at 0.13 s, where the fade has it 4 dB down; the rest are
// shorter and about as soft as that on their own, loudest at 0.05 to 0.07 s.
const CHOKE = 4650556, COUGH = 4650566, COUGH2 = 4650564;

// When the first womp comes in, the beat from one to the next, and the coughs that follow: two, as the last womp dies away.
const START = 0.2, BEAT = 0.32, LAST = START + 2 * BEAT;
const GAME = [[CHOKE, 0, 350], [COUGH, 1.58], [COUGH2, 1.9]];

// Our own coughs in their place: where each is in its recording (seconds), when it plays, and how loud (1 to 4 kHz, dB). All
// one voice, slowed a little.
const COUGHS = [['choke2.ogg', 0.035, 0.335, 0, -19.5], ['cough.ogg', 0.03, 0.43, 1.6, -19.5], ['choke.ogg', 1.07, 1.34, 1.94, -21.5]], SLOWED = 0.85;

// top: where the sizzle and the pops stop having any sparkle (Hz), and our coughs if it has them
const CANDIDATES = {
  a: { name: "a smooth sizzle, the game's coughs", top: 6000 },
  b: { name: 'all ours, rounded off', top: 4500, ours: true },
  c: { name: 'all ours, dark', top: 2500, ours: true },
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
    // oil boiling, steam, and gas bubbling up through water, each evened out so nothing in it spikes
    sizzle: [['oil.ogg', 17, 1], ['fumlarge.mp3', 25, 0.7], ['chortling.ogg', 17.6, 0.8]].map(([file, from, level]) => {
      const x = biquad(cut(file, from, 1.7), 'highpass', 500), g = 1 / peakRms(x, 0.4);
      return x.map((v) => level * Math.tanh(1.2 * v * g));
    }),
    coughs: COUGHS.map(([file, from, to]) => biquad(cut(file, from, to - from), 'highpass', 90)),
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

// the top taken off: nothing much left an octave above f
const dark = (x, f) => biquad(biquad(x, 'lowpass', f, 0.54), 'lowpass', f, 1.31);

// the sizzle: in at once half a second before the last womp, building up to it, swelling a little under it, then dying away
function sizzle(source, top) {
  const n = Math.round(1.7 * R), x = new Float32Array(n), before = 0.45;
  for (const y of source.sizzle) add(x, y, 0);
  const y = dark(x, top).map((v, i) => { const t = i / R, u = t - before; return v * ease(t / 0.05) * (u < 0.15 ? 0.45 + 0.55 * ease(t / (before + 0.15)) : Math.exp(-(u - 0.15) / 0.24)) * ease((1.7 - t) / 0.3); });
  const g = 10 ** (SIZZLE / 20) / peakRms(biquad(biquad(y, 'highpass', 1000), 'lowpass', 4000), 0.2);
  return [y.map((v) => v * g), LAST - before];
}

// one of our coughs: slowed, its spikes rounded off and its top taken off
function cough(x, top, level) {
  const g = 1 / peakRms(x, 0.15), n = Math.floor((x.length - 2) / SLOWED);
  const y = dark(Float32Array.from({ length: n }, (_, i) => { const p = i * SLOWED, j = Math.floor(p), f = p - j; return Math.tanh(0.8 * g * (x[j] * (1 - f) + x[j + 1] * f)); }), top);
  const to = 10 ** (level / 20) / peakRms(biquad(biquad(y, 'highpass', 1000), 'lowpass', 4000), 0.2);
  return y.map((v, i) => to * v * ease(i / (0.008 * R)) * ease((n - i) / (0.06 * R)));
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
  const { top, ours: own } = CANDIDATES[key], womps = source.womps.map((x, i) => womp(x, WOMPS[i]));
  const end = LAST + womps[2].length / R, bus = new Float32Array(Math.round((end + 0.6) * R)), spit = new Float32Array(bus.length);
  womps.forEach((y, i) => add(bus, y, START + i * BEAT, i < 2 ? 0.85 : 1));
  pops(spit, source, LAST - 0.5, LAST);
  add(bus, dark(spit, top), 0);
  const room = reverb(bus, 0.55, 0.6), fade = Math.round(0.2 * R);
  let ours = biquad(bus.map((v, i) => v + 0.15 * room[i]), 'highpass', 45);
  for (let i = 0; i < fade; i++) ours[ours.length - 1 - i] *= ease(i / fade);
  const gain = 10 ** ((OURS - loudest(ours)) / 20), mix = new Float32Array(Math.round(2.6 * R));
  ours = ours.map((v) => v * gain);
  add(ours, ...sizzle(source, top));
  if (own) COUGHS.forEach(([, , , at, level], i) => add(ours, cough(source.coughs[i], top, level), at));
  const game = own ? [] : GAME;
  for (const [id, at, ms] of game) add(mix, ms ? source.game(id).map((v, i) => v * Math.max(0, 1 - (1000 * i) / R / ms)) : source.game(id), at);
  add(mix, ours, 0);
  const lua = game.map(([id, at, ms]) => `{ ${[id, ...(at || ms ? [Math.round(at * 100) / 100] : []), ...(ms ? [ms] : [])].join(', ')} }`).join(', ') || 'nothing';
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
