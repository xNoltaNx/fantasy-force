// The RP button's sound: four directions to choose from, each an open (the situations fanning out of the icon) and its
// close (folding back in), as OGG Vorbis (mono, 44.1 kHz) the way make-goat-sound.mjs and make-toxic-sound.mjs write
// theirs. Nothing is played: ffmpeg and this script render offline.
//
// All recordings, nothing synthesized (sources.json says where each file came from; src/ holds the copies):
//   A, war banner: a war drum (Native Instruments' Maschine and Cavern Floor libraries), a canvas or leather flip for the
//      banner and a breath of low wind (Sonniss #GameAudioGDC bundles; one Kenney CC0 cloth for a close).
//   B, parchment and gold: a parchment page flipped open (Sonniss) and a small gold bell: a celesta note with a brass
//      finger cymbal's color under it (Native Instruments).
//   C, arcane: two rubbed crystal glasses (Sonniss, Raconteur Sound) rising into tune together, a harp glissando, a spell
//      whoosh and a little enchanted bell under them (Sonniss).
//   D, Horde horn: a low brass horn (Native Instruments, Caribbean Current) with a pickup note a fourth below, a Peruvian
//      conch shell tuned to its third harmonic for the wild (Sonniss, Articulated Sounds).
//   Native Instruments' samples only ever go inside these designed sounds, never as a file of their own (their EULA).
//
// Timing: the wheel's open is OPEN_T 0.18 s per button plus OPEN_SPREAD 0.1 s of stagger (RpWheel.lua), so each open
// hits on the click and spreads over the first 0.28 s, its tail gone by 0.6 s. The close folds in 0.15 s (CLOSE_T 0.1 +
// CLOSE_SPREAD 0.05): shorter, and 3 dB softer.
// Level: matched to the game's own main-menu open as it's heard (kit 850 plays its file 10 dB down; PlaySoundFile plays
// ours at full volume, so the level is in the file).
// Repeats: it's pressed often, so each direction has a bag: four opens with a small pitch and level spread, a rare fifth
// (the addon plays it about one press in four), and four closes.
//
// Every run names its work folder, outside this repo: --work <dir>, holding sources.json, src/ (the recordings), game/
// (the game's menu sounds, Blizzard's, never shipped) and out/ (the takes and previews). The 17 Dec work folder is
// E:/Proofer/Scratch/wow-mage-macros/2026-12-17-rp-button-sfx.
//   node make-rp-sound.mjs --gather --work <dir>   copies each source in sources.json into src/
//   node make-rp-sound.mjs --measure --work <dir>  the game's menu sounds' levels as heard (from game/)
//   node make-rp-sound.mjs --work <dir>            every direction's takes into out/<letter>-<name>/, previews into
//                                                  out/preview/ (three presses each, and the game's sounds as today)
//   node make-rp-sound.mjs --pick <a|b|c|d> --media <Media dir> --work <dir>
//                                                  the pick's takes as the addon's files: RpOpen1-5.ogg (5 the rare one)
//                                                  and RpClose1-4.ogg, byte for byte the same as its out/ takes
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, RAW, add, biquad, encodeAsIs, ffmpeg, loudness, mulberry, peakRms, readF32, reverb, writeF32 } from './sound-kit.mjs';

// The work folder is never in this repo: the Sonniss and Native Instruments licences forbid passing the recordings on, and
// the repo's own src/ is the guild site.
const argv = process.argv.slice(2);
const opt = (name, dflt) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : dflt; };
const here = join(dirname(fileURLToPath(import.meta.url)), '..');
function work(sub) {
  const dir = opt('--work');
  if (!dir) throw new Error('--work <dir> is needed: a folder outside this repo (see the top of this file)');
  if (resolve(dir).toLowerCase().startsWith(resolve(here).toLowerCase())) throw new Error('--work must be outside this repo');
  return join(dir, sub);
}

// The game's sounds today: [file id, its sound kit's volume], from wago.tools' SoundKit and SoundKitEntry tables.
const GAME_OPEN = [567490, 0.31622776389]; // IG_MAINMENU_OPEN, kit 850
const GAME_CLOSE = [567464, 0.5]; // IG_MAINMENU_CLOSE, kit 851
// Our levels as heard (K-weighted, the loudest 200 ms): the open as loud as the game's open (--measure: its file -19.5, played
// 10 dB down, so -29.5), the close 3 dB under ours (the game's own close is heard at -26.6, louder than its open)
const OPEN_LEVEL = -29.5, CLOSE_LEVEL = OPEN_LEVEL - 3;
const OPEN_LEN = 0.6, CLOSE_LEN = 0.3;

// ---------------------------------------------------------------------------------------------------------------
// Small tools

const ease = (u) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, u)));
const st = (semitones) => 2 ** (semitones / 12);
const dB = (d) => 10 ** (d / 20);
// K-weighted loudness of the loudest 200 ms (short sounds padded so there's a 200 ms to measure)
function lu(x) {
  const y = new Float32Array(Math.max(x.length, Math.round(0.25 * R)));
  y.set(x);
  const k = biquad(biquad(y, 'highshelf', 1682, 0.707, 4), 'highpass', 38, 0.5);
  return -0.691 + 20 * Math.log10(peakRms(k, 0.2));
}
// a layer at `rel` dB (its loudest 200 ms, K-weighted) before the take is levelled as a whole
const level = (x, rel) => { const g = dB(rel - lu(x)); return x.map((v) => v * g); };
// played at a rate (2 is an octave up and twice as fast), or a rate that changes with the output's time in seconds
function vari(x, rate) {
  const f = typeof rate === 'number' ? () => rate : rate, y = [];
  for (let p = 0; p < x.length - 1;) {
    const j = Math.floor(p), fr = p - j;
    y.push(x[j] * (1 - fr) + x[j + 1] * fr);
    p += f(y.length / R);
  }
  return Float32Array.from(y);
}
// in over `a` seconds, held till `h`, out by `e` (raised cosines), and cut there
function shape(x, a, h, e) {
  const n = Math.min(x.length, Math.round(e * R)), y = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const t = i / R;
    y[i] = x[i] * (a > 0 ? ease(t / a) : 1) * (t < h ? 1 : ease((e - t) / (e - h)));
  }
  return y;
}
const reversed = (x) => Float32Array.from(x).reverse();
// the glasses' shifts to F#5 (740 Hz) and F#4 (370 Hz), from their measured 842 and 381 Hz
const TALL_TO_FS5 = 12 * Math.log2(739.99 / 842), WINE_TO_FS4 = 12 * Math.log2(369.99 / 381);
// peaks rounded off: nothing much more than `crest` dB over its loudest 50 ms (a paper's crack, without the sparkle)
function soften(x, crest) {
  const c = peakRms(x, 0.05) * dB(crest);
  return x.map((v) => c * Math.tanh(v / c));
}
const hp = (x, f, q = 0.707) => biquad(x, 'highpass', f, q);
const lp = (x, f, q = 0.707) => biquad(x, 'lowpass', f, q);

// a source, mono at 44.1 kHz: `len` seconds from `from`
let tmp;
const cache = new Map();
function read(name, from = 0, len = 1) {
  const key = `${name}|${from}|${len}`;
  if (!cache.has(key)) {
    const out = join(tmp, 'read.f32');
    ffmpeg(['-ss', String(from), '-t', String(len), '-i', work(join('src', name)), '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    cache.set(key, readF32(out));
  }
  return cache.get(key);
}

// ---------------------------------------------------------------------------------------------------------------
// The directions. open(take, j) and close(take, j) return a bus; `take` is 1 to 5 (5, the rare open), `j` a small pitch
// offset in semitones for this take. Levels are relative (the take is levelled as a whole after).

const DIRECTIONS = {
  // A: a war drum on the click, the banner's canvas or leather snapping out with the situations, a breath of wind
  // under it. Closing: the cloth folds and a small muffled tap. The rare open is a "ba-dum", a second softer hit.
  a: {
    name: 'war-banner', top: 7000, room: 0.1,
    open(take, j) {
      const bus = new Float32Array(Math.round(OPEN_LEN * R));
      const drums = ['tom-warrior-1.wav', 'taiko-5.wav', 'tom-warrior-3.wav', 'tom-warrior-1.wav', 'taiko-5.wav'];
      const tune = [-0.5, -1, 0, 0.5, -1][take - 1];
      // the drum's weight kept but not booming: nothing under 50 Hz, a little off at 80 Hz, its skin's knock kept
      let drum = shape(vari(read(drums[take - 1], 0, 0.8), st(tune + j)), 0, 0.2, 0.5);
      drum = biquad(hp(drum, 50), 'peaking', 80, 1, -3);
      add(bus, level(drum, 0), 0);
      if (take === 5) add(bus, level(shape(hp(vari(read('tom-warrior-3.wav', 0, 0.6), st(2 + j)), 60), 0, 0.12, 0.4), -6), 0.12);
      const flips = [['cloth-flip-canvas.wav', 0.04], ['cloth-leather-whoosh.wav', 0.13], ['cloth-shake.wav', 0.05], ['cloth-flip-canvas.wav', 0.05], ['cloth-flip-canvas.wav', 0.04]];
      const [cloth, from] = flips[take - 1];
      const flip = lp(hp(shape(read(cloth, from, 0.5), 0.008, 0.3, 0.48), 180), 7000);
      add(bus, level(flip, -5), 0.012);
      const wind = lp(hp(shape(read('wind-low-whoosh.wav', 0.02, 0.6), 0.12, 0.22, 0.55), 250), 2500);
      add(bus, level(wind, -14), 0);
      return bus;
    },
    close(take, j) {
      const bus = new Float32Array(Math.round(CLOSE_LEN * R));
      const folds = [['cloth-movement.wav', 0.06], ['cloth-kenney-3.ogg', 0.03], ['cloth-shake.wav', 0.07], ['cloth-movement.wav', 0.065]];
      const [cloth, from] = folds[take - 1];
      add(bus, level(lp(hp(shape(read(cloth, from, 0.3), 0.004, 0.14, 0.28), 200), 6000), -2), 0);
      const tap = shape(hp(vari(read('timpani-saraswati.wav', 0, 0.4), st(5 + j)), 70), 0, 0.05, 0.2);
      add(bus, level(tap, 0), 0);
      return bus;
    },
  },
  // B: a parchment page flipped open as the situations fan out, its crack rounded off, and a small gold bell as they land:
  // a celesta's G5 with a brass finger cymbal's color under it, the top kept soft. Closing: the page rolls back (the flip
  // reversed) and a softer tick of the bell a fifth lower. The rare open's bell rings twice.
  b: {
    name: 'parchment-gold', top: 6500, room: 0.18,
    open(take, j) {
      const bus = new Float32Array(Math.round(OPEN_LEN * R));
      const pages = [['page-turn.wav', 0.125], ['parchment-flip.wav', 0.08], ['catalogue-page.wav', 0.08], ['page-turn.wav', 0.29], ['parchment-flip.wav', 0.08]];
      const [page, from] = pages[take - 1];
      const paper = soften(lp(hp(shape(vari(read(page, from, 0.5), st(1)), 0.004, 0.22, 0.4), 250), 5500), 9);
      add(bus, level(paper, 0), 0);
      // the bell warm, not sparkly: the celesta's G5 for its body, the finger cymbal's brass only under 4.5 kHz
      const bell = (at, semis, rel) => {
        const cel = shape(vari(read('celesta-c6.wav', 0, 0.7), st(semis - 5 + j)), 0, 0.12, 0.4);
        const zill = lp(lp(shape(vari(read('finger-cymbal.wav', 0, 0.6), st(semis + j)), 0, 0.08, 0.38), 4500, 0.54), 4500, 1.31);
        add(bus, level(cel, rel), at);
        add(bus, level(zill, rel - 4), at);
      };
      bell(0.15, 0, -1);
      if (take === 5) bell(0.21, 0, -5); // shaken: the same bell twice, "ting-ting"
      return bus;
    },
    close(take, j) {
      const bus = new Float32Array(Math.round(CLOSE_LEN * R));
      const pages = [['parchment-flip.wav', 0.08], ['page-turn.wav', 0.125], ['catalogue-page.wav', 0.08], ['parchment-flip.wav', 0.15]];
      const [page, from] = pages[take - 1];
      const back = shape(reversed(shape(read(page, from, 0.16), 0, 0.1, 0.16)), 0.02, 0.15, 0.16);
      add(bus, level(soften(lp(hp(back, 300), 5500), 9), 0), 0);
      const tick = shape(vari(read('celesta-c6.wav', 0, 0.4), st(-10 + j)), 0, 0.05, 0.17);
      add(bus, level(tick, -7), 0.11);
      return bus;
    },
  },
  // C: two rubbed crystal glasses, tuned to F#4 and F#5, rising a fifth into tune as the situations fan out (an arcane
  // "shwing"), a harp swept up and a spell's whoosh under them and a little enchanted bell, in a wide room. Closing: the
  // glass sinks a fifth and fades, the whoosh drawn back in. The rare open adds F#6 over the top.
  c: {
    name: 'arcane', top: 7000, room: 0.3,
    open(take, j) {
      const bus = new Float32Array(Math.round(OPEN_LEN * R));
      const rise = (t) => st(-7 * (1 - ease(t / 0.17)) + j);
      const tall = [1.5, 2.3, 3.1, 1.9, 2.7][take - 1], wine = [1.0, 1.6, 2.2, 1.3, 1.9][take - 1];
      // Tall Narrow rings at 842 Hz, Red Wine at 381 Hz (measured): to F#5 and F#4, the harp's key
      const glass = (name, from, to, rate) => shape(vari(read(name, from, 1.2), (t) => st(to) * rate(t)), 0.03, 0.26, 0.52);
      add(bus, level(glass('glass-tall.wav', tall, TALL_TO_FS5, rise), 0), 0);
      add(bus, level(glass('glass-red-wine.wav', wine, WINE_TO_FS4, rise), -4), 0);
      if (take === 5) add(bus, level(glass('glass-tall.wav', tall + 0.4, TALL_TO_FS5 + 12, rise), -11), 0.03);
      add(bus, level(lp(hp(shape(read('spell-whoosh.wav', 0.3, 0.6), 0.03, 0.2, 0.5), 120), 3500), -3), 0);
      // a real harp swept up under the glass (its first 0.35 s rise through F# major, 180 to 940 Hz, measured), one string
      // for each situation fanning out
      add(bus, level(lp(hp(shape(vari(read('harp-glissando.wav', 0.03, 0.45), st(j)), 0.004, 0.32, 0.45), 150), 6000), -5), 0);
      add(bus, level(lp(shape(read('enchanting-bells.wav', 0.78, 0.5), 0.005, 0.2, 0.42), 7000), -10), 0.12);
      return bus;
    },
    close(take, j) {
      const bus = new Float32Array(Math.round(CLOSE_LEN * R));
      const sink = (t) => st(-7 * ease(t / 0.2) + j);
      const from = [1.7, 2.5, 3.3, 2.1][take - 1];
      add(bus, level(shape(vari(read('glass-tall.wav', from, 0.8), (t) => st(TALL_TO_FS5) * sink(t)), 0.01, 0.1, 0.27), 0), 0);
      const back = reversed(shape(read('spell-whoosh.wav', 0.36, 0.2), 0, 0.1, 0.2));
      add(bus, level(lp(hp(shape(back, 0.03, 0.17, 0.2), 120), 3500), -8), 0);
      return bus;
    },
  },
  // D: a low brass horn, a short pickup a fourth below (C#2) into F#2 with a lip scoop up and a sag at the end, a conch
  // shell under it on its third harmonic. Closing: one short horn note falling away. The rare open has two pickups,
  // "da-da-DAAH".
  d: {
    name: 'horde-horn', top: 5000, room: 0.16,
    open(take, j) {
      const bus = new Float32Array(Math.round(OPEN_LEN * R));
      const horn = (from, len, rate) => vari(read('horn-f#2.wav', from, len), rate);
      const pickup = (at) => add(bus, level(shape(horn(0, 0.2, st(-5 + j)), 0.006, 0.045, 0.075), -3), at);
      const at = take === 5 ? 0.13 : 0.075;
      pickup(0);
      if (take === 5) pickup(0.065);
      const main = horn(0, 0.8, (t) => st(-1.2 * (1 - ease(t / 0.06)) - 0.5 * ease((t - 0.3) / 0.2) + j));
      add(bus, level(lp(hp(shape(main, 0.01, OPEN_LEN - at - 0.25, OPEN_LEN - at - 0.03), 60), 5000), 0), at);
      // the conch rings at 270 Hz (measured): to three times F#2's 92.5 Hz
      const conch = shape(vari(read('conch-pututo.wav', 1.2, 0.8), st(12 * Math.log2((3 * 92.5) / 270) + j)), 0.05, 0.24, OPEN_LEN - at - 0.05);
      add(bus, level(conch, -9), at);
      return bus;
    },
    close(take, j) {
      const bus = new Float32Array(Math.round(CLOSE_LEN * R));
      const fall = (t) => st(-4 * ease((t - 0.04) / 0.2) + j);
      const src = take % 2 ? ['horns-fall-a2.wav', -3] : ['horn-f#2.wav', 0];
      const x = vari(read(src[0], take > 2 ? 0.05 : 0, 0.6), (t) => st(src[1]) * fall(t));
      add(bus, level(lp(hp(shape(x, 0.008, 0.1, 0.27), 60), 4000), 0), 0);
      return bus;
    },
  },
};

// ---------------------------------------------------------------------------------------------------------------
// Rendering: a take mixed in its room, its ends faded, levelled, written as OGG; what it measures as written

function render(dir, kind, take) {
  const rnd = mulberry(1000 * dir.name.length + 37 * take + (kind === 'open' ? 0 : 500));
  const j = take === 1 ? 0 : (rnd() * 2 - 1) * 0.35; // take 1 sits on the note; the others a little either side
  const lift = take === 1 ? 0 : (rnd() * 2 - 1) * 0.8; // and a dB either way
  const bus = dir[kind](take, j), wet = reverb(bus, 0.5, 0.6);
  let y = bus.map((v, i) => v + dir.room * wet[i]);
  y = lp(lp(hp(y, 40), dir.top, 0.54), dir.top, 1.31);
  const fo = Math.round(0.04 * R);
  for (let i = 0; i < 88; i++) y[i] *= ease(i / 88);
  for (let i = 0; i < fo; i++) y[y.length - 1 - i] *= ease(i / fo);
  const want = (kind === 'open' ? OPEN_LEVEL : CLOSE_LEVEL) + lift;
  return level(y, want);
}

function decode(path) {
  const out = join(tmp, 'dec.f32');
  ffmpeg(['-i', path, '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
  return readF32(out);
}
// what a file measures: K-weighted loudest 200 ms, true peak, and where it falls 50 dB under its peak (its length)
function measure(path, x = decode(path)) {
  const top = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  let end = x.length - 1;
  while (end > 0 && Math.abs(x[end]) < top * dB(-50)) end--;
  return { lu: lu(x), tp: loudness(path).tp, len: (end + 1) / R };
}
const fmt = (m) => `loudest 200 ms ${m.lu.toFixed(1)} LUFS, true peak ${m.tp} dBTP, ${m.len.toFixed(2)} s`;

function writeWav(x, out) {
  const f = join(tmp, 'wav.f32');
  writeF32(f, x);
  ffmpeg([...RAW, '-i', f, '-c:a', 'pcm_s16le', out]);
}

// three presses, as the Director would: open, close a second later, and again, the third press the rare open
const PRESSES = [[0, 1, 1.0, 1], [2.1, 2, 3.05, 2], [4.2, 5, 5.2, 3]];
const PREVIEW_LEN = 5.8;

function gameFile(id) {
  const game = work('game');
  const f = readdirSync(game).find((n) => n.startsWith(`${id}`));
  if (!f) throw new Error(`no ${id}... in ${game}`);
  return join(game, f);
}

function main() {
  const flag = argv[0];
  if (flag === '--pick') {
    const key = argv[1], dir = DIRECTIONS[key], media = opt('--media');
    if (!dir || !media) throw new Error('usage: --pick <a|b|c|d> --media <Media dir>');
    for (const [kind, name, takes] of [['open', 'RpOpen', 5], ['close', 'RpClose', 4]]) {
      for (let take = 1; take <= takes; take++) {
        const out = join(media, `${name}${take}.ogg`);
        encodeAsIs(render(dir, kind, take), out, tmp);
        console.log(`${out}: ${fmt(measure(out))}`);
      }
    }
    return;
  }
  if (flag === '--gather') {
    const list = JSON.parse(readFileSync(work('sources.json'), 'utf8')), src = work('src');
    mkdirSync(src, { recursive: true });
    for (const [name, from] of Object.entries(list)) copyFileSync(from, join(src, name));
    console.log(`${Object.keys(list).length} sources copied into ${src}`);
    return;
  }
  if (flag === '--measure') {
    for (const [label, [id, vol]] of [['open', GAME_OPEN], ['close', GAME_CLOSE]]) {
      const x = decode(gameFile(id)), m = measure(gameFile(id), x);
      console.log(`game ${label} ${id}: file ${fmt(m)}; as heard (kit volume ${(20 * Math.log10(vol)).toFixed(1)} dB) ${(m.lu + 20 * Math.log10(vol)).toFixed(1)} LUFS`);
    }
    return;
  }
  const previews = work(join('out', 'preview'));
  mkdirSync(previews, { recursive: true });
  const letters = Object.keys(DIRECTIONS);
  for (const key of letters) {
    const dir = DIRECTIONS[key], folder = work(join('out', `${key}-${dir.name}`));
    mkdirSync(folder, { recursive: true });
    console.log(`\n${key.toUpperCase()}: ${dir.name}`);
    const files = { open: {}, close: {} };
    for (const [kind, takes] of [['open', 5], ['close', 4]]) {
      for (let take = 1; take <= takes; take++) {
        const out = join(folder, `${kind}-${take}.ogg`);
        encodeAsIs(render(dir, kind, take), out, tmp);
        files[kind][take] = out;
        console.log(`  ${kind}-${take}${kind === 'open' && take === 5 ? ' (rare)' : ''}: ${fmt(measure(out))}`);
      }
    }
    const mix = new Float32Array(Math.round(PREVIEW_LEN * R));
    for (const [o, ot, c, ct] of PRESSES) {
      add(mix, decode(files.open[ot]), o);
      add(mix, decode(files.close[ct]), c);
    }
    writeWav(mix, join(previews, `${key.toUpperCase()}-${dir.name}.wav`));
  }
  // the game's sounds as they're heard today, at the same presses
  const mix = new Float32Array(Math.round(PREVIEW_LEN * R));
  const open = decode(gameFile(GAME_OPEN[0])).map((v) => v * GAME_OPEN[1]);
  const close = decode(gameFile(GAME_CLOSE[0])).map((v) => v * GAME_CLOSE[1]);
  for (const [o, , c] of PRESSES) { add(mix, open, o); add(mix, close, c); }
  writeWav(mix, join(previews, `${String.fromCharCode(65 + letters.length)}-game-today.wav`));
  for (const f of readdirSync(previews).filter((n) => n.endsWith('.wav'))) {
    const p = join(previews, f);
    console.log(`preview ${f}: ${fmt(measure(p))}`);
  }
}

tmp = mkdtempSync(join(tmpdir(), 'rp-sound-'));
try {
  main();
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
