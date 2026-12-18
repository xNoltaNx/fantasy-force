// RP lines' sounds: the RP button's (four directions to choose from, each an open, the situations fanning out of the
// icon, and its close, folding back in) and the voice wizard's (its welcome, a card picked, the voice so far, the result,
// Keep, Try again and Find my voice, below the button's), as OGG Vorbis at 44.1 kHz (the button's mono, the wizard's
// stereo) the way make-goat-sound.mjs and make-toxic-sound.mjs write theirs. Nothing is played: ffmpeg and this script
// render offline.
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
// The voice wizard (17 Dec, the Director: "nice polished audio for the starting profile wizard"): the same foley in
// every direction (a book opened on the welcome's painting, pages, a card laid down, a quill, the book shut on its clasp)
// under one of three musical layers (MUSIC, below): A, Horde drums and wood; B, brass and metal; C, low strings and
// voices. Each in a stone hall, in stereo, every result carried by a low choir. The welcome lands on its animation's
// beats, read from RpWizard.lua's WEL (welcomeBeats, below). The recordings: Sonniss (a book, pages, a quill, an anvil),
// Native Instruments (drums, a struck log, a wooden flute, a gourd and shakers; trombones, trumpets, horns, a timpani
// and a cymbal; the low strings; a choir) and Kenney (CC0: cards, a book shut, a latch).
//
// Every run names its work folder, outside this repo: --work <dir>, holding sources.json, src/ (the recordings), game/
// (the game's menu sounds, Blizzard's, never shipped) and out/ (the takes and previews). The 17 Dec work folders are
// E:/Proofer/Scratch/wow-mage-macros/2026-12-17-rp-button-sfx (the button) and 2026-12-17-wizard-audio (the wizard; its
// sources.json holds the button's recordings too).
//   node make-rp-sound.mjs --gather --work <dir>   copies each source in sources.json into src/
//   node make-rp-sound.mjs --measure --work <dir>  the game's menu sounds' levels as heard (from game/)
//   node make-rp-sound.mjs --work <dir>            every direction's takes into out/<letter>-<name>/, previews into
//                                                  out/preview/ (three presses each, and the game's sounds as today)
//   node make-rp-sound.mjs --pick <a|b|c|d> --media <Media dir> --work <dir>
//                                                  the pick's takes as the addon's files: RpOpen1-5.ogg (5 the rare one)
//                                                  and RpClose1-4.ogg, byte for byte the same as its out/ takes
//   node make-rp-sound.mjs --wizard --work <dir>   every wizard cue's takes in every direction, into out/wizard-<letter>/
//   node make-rp-sound.mjs --wizard [--direction <a|b|c>] [--media <Media dir>] --work <dir>
//                                                  one direction's (with --media, WIRED's unless said): the wizard's
//                                                  files, RpWiz<Cue>.ogg, a bag's takes numbered (the pick's 5 the rare
//                                                  one), into the Media dir (or out/wizard-<letter>/)
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW, RAW2, add, add2, bal, biquad, both, dB, deinterleave, ease, encodeAsIs, encodeAsIs2, ffmpeg, hp, hz, level,
  level2, limit2, loudness, lp, lu, lu2, mulberry, readF32, reverb, reverb2, reversed, shape, sideOverMid, soften, st,
  vari, width, writeF32,
} from './sound-kit.mjs';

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
// Small tools (the shaping and levelling are sound-kit.mjs's)

// the glasses' shifts to F#5 (740 Hz) and F#4 (370 Hz), from their measured 842 and 381 Hz
const TALL_TO_FS5 = 12 * Math.log2(739.99 / 842), WINE_TO_FS4 = 12 * Math.log2(369.99 / 381);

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
// The voice wizard, in stereo. Notes are named as they sound (MIDI 60 is C4); everything is in G, the button's bell's key.
//
// Every direction keeps the foley, which already reads as grounded: the book opened on the welcome's painting with the
// button's parchment page, a page turned for Find my voice, a card laid down for a pick, a quill writing the voice so
// far, the pages riffled back for Try again, the book shut on its clasp for Keep. Under it, one of three musical layers
// (MUSIC, below), for the Director's Note on the harp, celesta and bells (17 Dec: "let's try another instrument this is
// too magical / bardish for wow"): a low choir carries every result (their pick of the last round's results, C, the
// choir), and the big moments (the welcome, the result, Keep) land on a weighty hit, a sub from 40 Hz with harmonics
// from 100 Hz, in a stone hall, for their Note on that round ("all of the sound effects are really hollow and lacking
// the full sound stage and impact i want"). Measured against the game's own (wago.tools' files at their sound kits'
// volumes): its level-up and quest complete are heard at -13.8 and -15.3, 29 to 71% of their energy at 30-100 Hz, the
// quest complete's side 1 dB under its mid; the last round's cues were mono, 0.4 to 8% at 30-100 Hz, the result at -22.

const NOTE = (name) => Math.round(69 + 12 * Math.log2(hz(name) / 440));

// a source in stereo (a mono one the same in both): `len` seconds from `from`
const cache2 = new Map();
function read2(name, from = 0, len = 1) {
  const key = `${name}|${from}|${len}`;
  if (!cache2.has(key)) {
    const out = join(tmp, 'read2.f32');
    ffmpeg(['-ss', String(from), '-t', String(len), '-i', work(join('src', name)), ...RAW2.slice(2), ...RAW2.slice(0, 2), out]);
    cache2.set(key, deinterleave(readF32(out)));
  }
  return cache2.get(key);
}

// a pair's side 10 dB down under 500 Hz: an ensemble recorded wide has its body (180-300 Hz) as loud in the side as in
// the middle, hollow when the speakers are summed (the critic's note, 17 Dec: the strings lost 2 to 4 dB folded to mono)
function lowSide([l, r], f = 500, g = -10) {
  const s = l.map((v, i) => (v - r[i]) / 2), lo = lp(lp(s, f, 0.54), f, 1.31), k = dB(g) - 1;
  return [l.map((v, i) => v + k * lo[i]), r.map((v, i) => v - k * lo[i])];
}
// peaking filters in a row, each [Hz, Q, dB]
const eqs = (x, list) => list.reduce((y, [f, q, d]) => biquad(y, 'peaking', f, q, d), x);

// a pitched instrument from its samples, each [file, the note it sounds as MIDI with its cents (measured), and where its
// note speaks if not at the instrument's `from`: about 20 ms before its loudest, so it lands on its frame]: a note
// plays from its nearest sample, rising over `a`, held to `hold` of its `len`, faded by its end, its body in the middle
function instrument(samples, dflt = {}) {
  return (note, len, j = 0, o = {}) => {
    const m = NOTE(note), s = samples.reduce((b, x) => (Math.abs(x[1] - m) < Math.abs(b[1] - m) ? x : b));
    const from = o.from ?? s[2] ?? dflt.from ?? 0, a = o.a ?? dflt.a ?? 0.002, hold = o.hold ?? dflt.hold ?? 0.45;
    const rate = st(m - s[1] + j);
    return lowSide(both(read2(s[0], from, len * rate * 1.1 + 0.1), (x) => shape(vari(x, rate), a, len * hold, len)));
  };
}
// a drum struck: `semis` up or down, `len` long (ringing a third of it, then faded), nothing under 30 Hz, half as wide as
// it was recorded (the timpani's side was louder than its middle: a drum's hit stays in the middle)
const drum = (file, len, semis = 0, from = 0) =>
  width(both(read2(file, from, len * st(semis) * 1.1 + 0.1), (x) => hp(shape(vari(x, st(semis)), 0.001, len * 0.35, len), 30)), 0.5);
// the timpani on G (its G1 sample rings at 96.2 Hz, 32 cents under G2)
const timpani = (file, len) => drum(file, len, 0.32);
// a shaker or rattle, its top under 6 kHz
const shake = (file, len, from = 0) => both(read2(file, from, len), (x) => lp(shape(x, 0.001, len * 0.6, len), 6000));
// a layer into the bus: at `at` s, `rel` dB (lu2, before the cue is levelled as a whole), `p` across the stereo field
const put = (bus, at, rel, sig, p = 0) => add2(bus, bal(level2(sig, rel), p), at);
// the result blooms as the portrait lands: it has eased 97% of the way by 0.33 s
const BLOOM = 0.33;

// The instruments (Native Instruments' samples, only ever inside these designed sounds). Every direction's result:
// a low choir, men's and mixed voices on "ah" (Maschine 2 Factory Library; named an octave under what they sound),
// held steady from half a second in. B's and C's big moments: an orchestral bass drum (Maschine's "Kick OrchPerc",
// 75 to 86% of it at 30-100 Hz), gran-cassa-1 ringing 3.6 s, gran-cassa-2 short: its 41 Hz kept whole (a high-pass at
// 35 Hz took a quarter of B's sub), the 60-90 Hz over it filled by B's low trombones on G1 and D2 (a tuba's place) and
// C's bowed basses on D2.
const CHOIR = instrument([['choir-male-g1.wav', 43], ['choir-male-b1.wav', 47], ['choir-male-d2.wav', 50.25],
  ['choir-male-g2.wav', 55], ['choir-mixed-b2.wav', 58.9]], { from: 0.5, a: 0.05, hold: 0.55 });
// A: a struck log (Maschine's JungleWood, a wooden marimba, each bar 25 cents sharp), its ring kept under 2.5 kHz and
// let go quickly (its bars' high partials, 4.6 to 9.3 kHz, rang on like the bell that was turned down); a wooden flute
// (Maschine's "Wodden Flute", named two octaves under what it sounds); the war drums (Maschine's low taiko and taiko),
// their 76 Hz mode 10 dB down (it rang between D and D#, out of G) and their knock lifted 4 dB at 160 Hz (their weight
// was all sub, gone on a small speaker)
const LOG_ = instrument([['junglewood-f#2.wav', 42.25], ['junglewood-c3.wav', 48.25], ['junglewood-f#3.wav', 54.25],
  ['junglewood-c4.wav', 60.25], ['junglewood-f#4.wav', 66.25]], { hold: 0.2 });
const LOG = (note, len, j = 0, o = {}) => both(LOG_(note, len, j, o), (x) => lp(lp(x, 2500, 0.54), 2500, 1.31));
const war = (file, len, semis = 0) => both(drum(file, len, semis), (x) => eqs(x, [[76.5, 4, -10], [160, 0.8, 4]]));
// the dununba's knock, tuned from 76 Hz down to D2 (73.4 Hz)
const dununba = (len) => both(drum('dununba-2.wav', len, -0.6), (x) => eqs(x, [[160, 0.8, 4]]));
const FLUTE = instrument([['flute-wood-g2.wav', 67], ['flute-wood-d3.wav', 74.05], ['flute-wood-g3.wav', 79]],
  { from: 0.1, a: 0.06, hold: 0.5 });
// B: trombones and trumpets (Maschine's, named an octave under what they sound, each read from where it speaks), the low
// horns (Caribbean Current's Captains Horns, the button's D), an anvil (Eiravaein Works' Ilmarinen, a forge) struck
// `semis` down with its ring kept under 4.5 kHz, and a crash cymbal swelling into a beat (Maschine's RevCrash Gold, a
// crash played backward, loudest 1.166 s in): its last `len` s
const TROMBONE = instrument([['trombone-g1.wav', 42.95, 0.022], ['trombone-db2.wav', 48.9, 0.008],
  ['trombone-e2.wav', 51.9, 0.024], ['trombone-g2.wav', 54.9, 0.02]], { a: 0.006, hold: 0.5 });
// a note's name an octave down ('G3' to 'G2')
const down = (n) => n.replace(/\d+$/, (o) => String(Number(o) - 1));
const TRUMPET = instrument([['trumpet-g2.wav', 55, 0.04], ['trumpet-bb2.wav', 57.9, 0.03], ['trumpet-db3.wav', 61, 0.08],
  ['trumpet-g3.wav', 67]], { from: 0.02, a: 0.004, hold: 0.5 });
const HORN = instrument([['horn-f#2.wav', 42.05], ['horn-c3.wav', 48.05]], { from: 0.02, a: 0.01, hold: 0.55 });
const anvil = (semis, len, top = 4500) => both(read2('anvil-ring.wav', 0, len + 0.1), (x) =>
  lp(lp(hp(shape(vari(x, st(semis)), 0.001, len * 0.25, len), 250), top, 0.54), top, 1.31));
const swell = (len) => both(read2('revcrash-gold.wav', 1.166 - len, len), (x) => lp(shape(x, len * 0.6, len - 0.005, len), 6000));
// C: the low strings (Marble Rims' ensembles, dry: the cellos named an octave under what they sound, the basses as they
// sound), plucked, struck short, and bowed; the basses bowed alone (BASS, their G1 read up to D2: the 60-90 Hz between
// the bass drum's 41 Hz and the cellos was empty)
const PIZZ = instrument([['bass-pizz-g1.wav', 31.05], ['bass-pizz-d2.wav', 38.05], ['cello-pizz-g1.wav', 42.95],
  ['cello-pizz-d2.wav', 50.05, 0.015], ['cello-pizz-e2.wav', 52.05], ['cello-pizz-g2.wav', 54.85, 0.008],
  ['cello-pizz-a2.wav', 57.1, 0.04], ['cello-pizz-b2.wav', 59, 0.02], ['cello-pizz-d3.wav', 61.95, 0.01],
  ['cello-pizz-e3.wav', 64, 0.014], ['cello-pizz-g3.wav', 66.95, 0.06]], { a: 0.003, hold: 0.4 });
const STACC = instrument([['bass-stacc-g1.wav', 31.1, 0.035], ['cello-stacc-g1.wav', 43], ['cello-stacc-d2.wav', 50.1, 0.02],
  ['cello-stacc-g2.wav', 55.1]], { hold: 0.4 });
const SUS = instrument([['bass-sus-g1.wav', 31.05], ['cello-sus-g1.wav', 43], ['cello-sus-b1.wav', 47],
  ['cello-sus-d2.wav', 49.95], ['cello-sus-g2.wav', 55.05]], { from: 0.3, a: 0.05, hold: 0.55 });
const BASS = instrument([['bass-sus-g1.wav', 31.05]], { from: 0.3, a: 0.04, hold: 0.55 });

// The welcome's beats, in seconds from its open: where its animation lands (RpWizard.lua's WEL and its seven voices,
// read here so the two can't drift): the crest's arrival (crestAt + crestT), each voice landing in its slot (facesAt,
// one each faceSpread, each flipping in over flipT), and the red button coming in (goAt). rp-welcome.test.lua checks the
// welcome draws each on these times.
function welcomeBeats() {
  const addon = join(here, 'addon', 'FantasyForce');
  const wel = /\nlocal WEL = \{([\s\S]*?)\n\}/.exec(readFileSync(join(addon, 'RpWizard.lua'), 'utf8'));
  if (!wel) throw new Error('RpWizard.lua has no WEL table');
  const num = (k) => {
    const m = new RegExp(`\\b${k} = ([\\d.]+)`).exec(wel[1]);
    if (!m) throw new Error(`RpWizard.lua's WEL has no ${k}`);
    return Number(m[1]);
  };
  const voices = /\nV\.VOICES = \{([\s\S]*?)\n\}/.exec(readFileSync(join(addon, 'RpVoices.lua'), 'utf8'))[1].match(/\{ key = /g).length;
  const faces = Array.from({ length: voices }, (_, i) => num('facesAt') + i * num('faceSpread') + num('flipT'));
  return { crest: num('crestAt') + num('crestT'), faces, go: num('goAt') };
}
// where the i-th of n voices sits in the welcome's row, left to right: -0.6 to 0.6 across the stereo field
const rowPan = (i, n) => -0.6 + (1.2 * i) / Math.max(1, n - 1);

// The foley, every direction's. (Each layer's first hit is on the cue's first frame: the recordings that rise slowly are
// read from just before their attack.)
const FOLEY = {
  // the book opened on the painting (its paper lifted 3 dB at 2.5 kHz: its thump alone sat in the music's bass), the
  // button's parchment page
  welcome(bus) {
    put(bus, 0, -1, both(read2('book-open.wav', 0.262, 0.8), (x) => biquad(lp(hp(shape(x, 0.004, 0.45, 0.75), 60), 5000), 'peaking', 2500, 0.8, 3)));
    put(bus, 0.05, -3, both(read2('parchment-flip.wav', 0.08, 0.5), (x) => soften(lp(hp(shape(x, 0.004, 0.22, 0.45), 250), 5500), 9)));
  },
  // Find my voice: the welcome's page turned (the button's paper, unhurried; its snap 50 ms after the press's frame)
  begin(bus) {
    put(bus, 0, 0, both(read2('page-turn.wav', 0.13, 0.6), (x) => soften(lp(hp(shape(x, 0.004, 0.3, 0.55), 220), 5500), 9)));
  },
  // a card picked: laid down (Kenney's cards, CC0), a little higher or lower each take, read from 5 ms before its slap
  pick(bus, take) {
    const [card, from, cardSt] = [['card-place-1.ogg', 0.145, 0], ['card-place-2.ogg', 0.185, 1.5], ['card-place-4.ogg', 0.305, -1],
      ['card-place-3.ogg', 0.44, 1], ['card-place-1.ogg', 0.145, -1.5]][take - 1];
    put(bus, 0, 0, both(read2(card, from, 0.3), (x) => lp(hp(shape(vari(x, st(cardSt)), 0.003, 0.1, 0.26), 180), 6000)));
  },
  // the voice so far, along a question's foot: a quill's two short strokes, as if it were written (its scratch open to
  // 7 kHz and lifted 3 dB at 4 kHz, nothing under 900 Hz: a thud before, not a pen; 6 dB lifted, it out-shone the picks)
  soFar(bus, take, j) {
    [[0.065, 0.42], [0.25, 0.68], [0.56, 0.78]][take - 1].forEach((from, i) => {
      put(bus, 0.13 * i, -3 * i, both(read2('quill.wav', from, 0.2), (x) =>
        soften(biquad(lp(hp(hp(shape(vari(x, st(j)), 0.008, 0.1, 0.16), 900), 900), 7000), 'peaking', 4000, 0.8, 3), 6)));
    });
  },
  // Try again: the pages riffled back (the riffle's first burst 45 ms on)
  again(bus) {
    put(bus, 0, 0, both(read2('book-riffle.wav', 0.29, 0.5), (x) => lp(hp(shape(x, 0.01, 0.3, 0.45), 200), 5000)));
  },
  // Keep: the book shut on its clasp (Kenney's book and latch, CC0)
  keep(bus) {
    put(bus, 0, 0, both(read2('book-close-kenney.ogg', 0.05, 0.2), (x) => lp(hp(shape(x, 0.002, 0.08, 0.18), 60), 4000)));
    put(bus, 0.035, -2, both(read2('metal-latch.ogg', 0, 0.2), (x) => lp(shape(x, 0.001, 0.08, 0.18), 5000)));
  },
};

// The music, per direction. Each cue's function adds its layers to the bus (the welcome's gets its beats, the rest the
// take and its pitch offset); the voice so far has none (the quill alone). Levels are relative, as the foley's.
const MUSIC = {
  // A, Horde drums and wood: a troll's war drums (Maschine's low taiko and taiko, a djembe; Battery's dununba), a struck
  // log for each note, up G's minor pentatonic, a gourd and a shekere shaken, the wooden flute breathed once; the result
  // the war drums' "da-da-DOOM" with the choir's deep "hah" on the big drum.
  a: {
    name: 'horde-drums',
    welcome(bus, B) {
      // into the crest: a djembe's four strokes quickening, a gourd's rush (shaken, played backward) under the last
      [-0.62, -0.4, -0.24, -0.11].forEach((dt, i) =>
        put(bus, B.crest + dt, -15 + 3 * i, drum('djembe-3-v2.wav', 0.3, -1 + 0.5 * i), [-0.3, 0.3, -0.2, 0.2][i]));
      put(bus, B.crest - 0.26, -14, both(read2('gourd-v3.wav', 0, 0.26), (x) => lp(shape(reversed(x), 0.15, 0.25, 0.26), 6000)));
      // the crest: the low war drum (its sub at 49 Hz), the dununba's knock, a djembe's bass, a gourd, the log's low G
      put(bus, B.crest, 0, war('taiko-low-1.wav', 1.8));
      put(bus, B.crest, -6, dununba(0.6));
      put(bus, B.crest, -9, war('djembe-1-v2.wav', 0.7));
      put(bus, B.crest, -12, shake('gourd-v2.wav', 0.23), 0.3);
      put(bus, B.crest, -6, LOG('G2', 1.4));
      // a struck log as each voice lands in its slot, up the scale and across the row; a djembe's slap on every other
      const up = ['G3', 'A#3', 'C4', 'D4', 'F4', 'G4', 'A#4'];
      B.faces.forEach((at, i) => {
        put(bus, at, -5 + 0.3 * i, LOG(up[i % up.length], 0.9), rowPan(i, B.faces.length));
        if (i % 2 === 0) put(bus, at, -15, drum('djembe-5-v2.wav', 0.25), rowPan(i, B.faces.length));
      });
      // the button: the war drum again, the log's G, D and G, a shaker, the wooden flute's G breathed once over them
      put(bus, B.go, -1, war('taiko-low-2.wav', 2.0));
      put(bus, B.go, -8, war('djembe-1-v2.wav', 0.8));
      ['G2', 'D3', 'G3'].forEach((n, i) => put(bus, B.go + 0.015 * i, -5 - 2 * i, LOG(n, 1.6), [0, -0.4, 0.4][i]));
      put(bus, B.go, -13, shake('shaker-warrior.wav', 0.27), -0.3);
      put(bus, B.go + 0.08, -12, FLUTE('G4', 1.3), 0.25);
    },
    // Find my voice: two struck logs, G then D, a djembe's tone under the first
    begin(bus) {
      put(bus, 0, -4, LOG('G3', 0.9), -0.2);
      put(bus, 0.1, -3, LOG('D4', 0.9), 0.2);
      put(bus, 0, -10, drum('djembe-3-v2.wav', 0.3));
    },
    // a pick: a hand drum's tone and two logs, a different pair each take; the rare one shakes the gourd too
    pick(bus, take, j) {
      const [lo, hi] = [['G3', 'D4'], ['A#3', 'F4'], ['C4', 'G4'], ['D4', 'A#4'], ['G3', 'D4']][take - 1];
      put(bus, 0, -9, drum('djembe-3-v2.wav', 0.3, [-1, 0, 1, 0.5, -0.5][take - 1]));
      put(bus, 0, -3, LOG(lo, 0.75, j), -0.25);
      put(bus, 0.025, -6, LOG(hi, 0.75, j), 0.25);
      if (take === 5) put(bus, 0.03, -8, shake('gourd-v3.wav', 0.27), 0.4);
    },
    // Try again: the logs falling home, D to G
    again(bus) {
      put(bus, 0, -4, LOG('D4', 0.8), 0.2);
      put(bus, 0.1, -3, LOG('G3', 0.8), -0.2);
      put(bus, 0.1, -11, drum('djembe-3-v2.wav', 0.3, -1));
    },
    // Keep: the war drum under the clasp with the dununba's wooden knock, the log's low G and D, the gourd
    keep(bus) {
      put(bus, 0, -1, war('taiko-low-1.wav', 1.6));
      put(bus, 0, -5, dununba(0.5), 0.15);
      put(bus, 0, -8, war('djembe-1-v2.wav', 0.6));
      put(bus, 0.01, -5, LOG('G2', 1.6), -0.2);
      put(bus, 0.025, -8, LOG('D3', 1.4), 0.2);
      put(bus, 0.03, -13, shake('gourd-v2.wav', 0.23), 0.3);
    },
    // the result: two djembe strokes as the portrait starts to show, the big drum as it lands with the choir's deep "hah"
    // on G and D, the log's G minor rolled under them, the drum answering
    result(bus) {
      const at = BLOOM;
      put(bus, 0, -10, drum('djembe-3-v2.wav', 0.3), -0.25);
      put(bus, 0.16, -8, drum('djembe-3-v2.wav', 0.3, 1), 0.25);
      put(bus, at, 0, war('taiko-low-1.wav', 2.6));
      put(bus, at, -5, war('taiko-3.wav', 1.6));
      put(bus, at, -9, war('djembe-1-v2.wav', 0.8));
      put(bus, at, -13, shake('shekere-roll.wav', 0.21), 0.4);
      ['G2', 'D3', 'G3'].forEach((n, i) => put(bus, at, -2 - 2 * i, CHOIR(n, 3.0, 0, { a: 0.015 }), [0, -0.5, 0.5][i]));
      ['G2', 'D3', 'G3', 'A#3', 'D4'].forEach((n, i) => put(bus, at + 0.03 + 0.025 * i, -9 - i, LOG(n, 2.0), -0.6 + 0.3 * i));
      put(bus, at + 0.48, -7, war('taiko-low-2.wav', 2.0));
    },
  },
  // B, brass and metal, the quest fanfare's family: trombones, trumpets and the low horns in G major, a timpani, a crash
  // cymbal swelling in, an anvil ringing on the big moments; the result a trumpet's "ta-ta-TAAA" into the brass's chord
  // with the choir under it.
  b: {
    name: 'brass-fanfare',
    welcome(bus, B) {
      // into the crest: the cymbal swelling and the trombones rising on G under it
      put(bus, B.crest - 0.8, -12, swell(0.8));
      put(bus, B.crest - 0.75, -9, TROMBONE('G2', 0.76, 0, { a: 0.7, hold: 1 }), -0.2);
      // the crest: the brass's G major struck with the timpani and the bass drum, the anvil ringing in it
      put(bus, B.crest, -2, timpani('timpani-g1-hard.wav', 1.4));
      put(bus, B.crest, -4, drum('gran-cassa-1.wav', 1.6));
      [['G1', TROMBONE, -4, 0], ['D2', TROMBONE, -8, 0], ['G2', TROMBONE, 0, -0.3], ['D3', TROMBONE, -3, 0.3],
        ['G3', TRUMPET, -4, -0.4], ['B3', TRUMPET, -7, 0.4]].forEach(([n, I, rel, p]) => put(bus, B.crest, rel, I(n, 0.9), p));
      put(bus, B.crest + 0.01, -13, anvil(-5, 0.6), 0.2);
      // a trumpet's note as each voice lands in its slot, up G's major pentatonic and across the row, a trombone's
      // under it an octave down
      const up = ['G3', 'A3', 'B3', 'D4', 'E4', 'G4', 'A4'];
      B.faces.forEach((at, i) => {
        put(bus, at, -6 + 0.3 * i, TRUMPET(up[i % up.length], 0.3), rowPan(i, B.faces.length));
        put(bus, at, -9 + 0.3 * i, TROMBONE(down(up[i % up.length]), 0.3), rowPan(i, B.faces.length));
      });
      // the button: the brass's chord held over the timpani and the bass drum, the anvil once more
      put(bus, B.go, -4, timpani('timpani-g1.wav', 2.0));
      put(bus, B.go, -6, drum('gran-cassa-1.wav', 2.0));
      put(bus, B.go, -4, TROMBONE('G1', 1.8));
      put(bus, B.go, -8, TROMBONE('D2', 1.6));
      [['G2', TROMBONE, -1, 0], ['G2', HORN, -5, -0.5], ['D3', TROMBONE, -4, 0.5], ['G3', TRUMPET, -6, -0.3],
        ['B3', TRUMPET, -9, 0.3], ['D4', TRUMPET, -11, 0]].forEach(([n, I, rel, p], i) => put(bus, B.go + 0.012 * i, rel, I(n, 1.8), p));
      put(bus, B.go + 0.01, -15, anvil(-7, 0.8), -0.2);
    },
    // Find my voice: a trumpet's call, G then D, the trombones under it an octave down
    begin(bus) {
      put(bus, 0, -4, TRUMPET('G3', 0.3), -0.2);
      put(bus, 0.1, -3, TRUMPET('D4', 0.6), 0.2);
      put(bus, 0, -4, TROMBONE('G2', 0.5), -0.1);
      put(bus, 0.1, -5, TROMBONE('D3', 0.6), 0.1);
    },
    // a pick: a trumpet's "da-DAH", a different pair each take, the trombones doubling it an octave down; the rare one
    // strikes the anvil, damped (it rang on like a bell)
    pick(bus, take, j) {
      const [lo, hi] = [['G3', 'D4'], ['B3', 'G4'], ['D4', 'A4'], ['E4', 'B4'], ['G3', 'D4']][take - 1];
      put(bus, 0, -4, TRUMPET(lo, 0.2, j), -0.25);
      put(bus, 0.09, -5, TRUMPET(hi, 0.5, j), 0.25);
      put(bus, 0, -5, TROMBONE(down(lo), 0.3, j), -0.15);
      put(bus, 0.09, -7, TROMBONE(down(hi), 0.5, j), 0.15);
      if (take === 5) put(bus, 0.09, -9, anvil(-3, 0.15, 3000), 0.3);
    },
    // Try again: the brass falling home, D to G
    again(bus) {
      put(bus, 0, -4, TRUMPET('D4', 0.25), 0.2);
      put(bus, 0.11, -3, TRUMPET('G3', 0.6), -0.2);
      put(bus, 0, -5, TROMBONE('D3', 0.25), 0.1);
      put(bus, 0.11, -4, TROMBONE('G2', 0.6), -0.1);
    },
    // Keep: the timpani and the bass drum under the clasp, the trombones' and the horn's low G and D, the anvil's ring
    keep(bus) {
      put(bus, 0, -1, timpani('timpani-g1-hard.wav', 1.6));
      put(bus, 0, -3, drum('gran-cassa-2.wav', 1.2));
      put(bus, 0, -4, TROMBONE('G1', 1.4));
      put(bus, 0.01, -8, TROMBONE('D2', 1.2));
      put(bus, 0.01, -3, TROMBONE('G2', 1.4), -0.2);
      put(bus, 0.02, -6, HORN('D3', 1.3), 0.3);
      put(bus, 0.03, -11, anvil(-7, 0.9), 0.2);
    },
    // the result: two trumpet pickups on D as the portrait starts to show, the cymbal swelling into it; as it lands the
    // timpani and the bass drum, the choir's G major and the brass's chord over it, the anvil ringing
    result(bus) {
      const at = BLOOM;
      put(bus, 0, -7, TRUMPET('D4', 0.15), -0.2);
      put(bus, 0.16, -6, TRUMPET('D4', 0.15), 0.2);
      put(bus, 0, -13, swell(at));
      put(bus, at, -1, timpani('timpani-g1-hard.wav', 2.6));
      put(bus, at, -2, drum('gran-cassa-1.wav', 2.8));
      put(bus, at, -3, TROMBONE('G1', 2.6));
      put(bus, at, -7, TROMBONE('D2', 2.4));
      ['G2', 'D3', 'G3', 'B3'].forEach((n, i) => put(bus, at, -3 - 2 * i, CHOIR(n, 3.0), [0, -0.5, 0.5, 0][i]));
      [['G2', TROMBONE, -2, -0.3], ['D3', TROMBONE, -4, 0.3], ['G2', HORN, -6, 0], ['G4', TRUMPET, -3, 0.15],
        ['B3', TRUMPET, -7, -0.4], ['D4', TRUMPET, -7, 0.4]].forEach(([n, I, rel, p], i) => put(bus, at + 0.008 * i, rel, I(n, 2.4), p));
      put(bus, at + 0.01, -14, anvil(-5, 1.0), 0.3);
    },
  },
  // C, low strings and voices: the cellos and basses plucked, struck short and bowed, a low choir, a timpani's weight on
  // the big moments; plucked notes up G's minor pentatonic; the result the choir's G major blooming over the strings.
  c: {
    name: 'strings-choir',
    welcome(bus, B) {
      // into the crest: the low voices and the cellos swelling on G
      put(bus, B.crest - 0.95, -5, CHOIR('G2', 0.96, 0, { a: 0.85, hold: 1 }));
      put(bus, B.crest - 0.95, -8, SUS('G2', 0.96, 0, { a: 0.85, hold: 1 }));
      // the crest: the basses and cellos struck on G with the bass drum and a timpani, the voices opening on G and D
      put(bus, B.crest, -2, STACC('G1', 1.0));
      put(bus, B.crest, -4, STACC('G2', 1.0));
      put(bus, B.crest, -4, drum('gran-cassa-1.wav', 1.6));
      put(bus, B.crest, -6, timpani('timpani-g1.wav', 1.2));
      put(bus, B.crest, -8, BASS('D2', 1.0, 0, { a: 0.02 }));
      put(bus, B.crest, -7, CHOIR('G2', 1.6, 0, { a: 0.03 }), -0.3);
      put(bus, B.crest, -9, CHOIR('D3', 1.6, 0, { a: 0.03 }), 0.3);
      // a plucked string as each voice lands in its slot, up G's minor pentatonic and across the row
      const up = ['G3', 'A#3', 'C4', 'D4', 'F4', 'G4', 'A#4'];
      B.faces.forEach((at, i) => put(bus, at, -4 + 0.3 * i, PIZZ(up[i % up.length], 0.9), rowPan(i, B.faces.length)));
      // the button: the basses' low G plucked on the bass drum, the voices' G, D and G, the cellos' G held
      put(bus, B.go, -2, PIZZ('G1', 1.6));
      put(bus, B.go, -6, drum('gran-cassa-1.wav', 2.0));
      put(bus, B.go, -8, BASS('D2', 2.0, 0, { a: 0.04 }));
      ['G2', 'D3', 'G3'].forEach((n, i) => put(bus, B.go + 0.02 * i, -4 - 2 * i, CHOIR(n, 2.0, 0, { a: 0.05 }), [0, -0.5, 0.5][i]));
      put(bus, B.go, -9, SUS('G2', 2.0, 0, { a: 0.08 }));
    },
    // Find my voice: two plucked strings, G then D, the cellos' low G under them
    begin(bus) {
      put(bus, 0, -4, PIZZ('G3', 0.9), -0.2);
      put(bus, 0.1, -3, PIZZ('D4', 0.9), 0.2);
      put(bus, 0, -10, PIZZ('G2', 0.9));
    },
    // a pick: two plucked strings, a different pair each take; the rare one a low "hm" from the choir too
    pick(bus, take, j) {
      const [lo, hi] = [['G3', 'D4'], ['A#3', 'F4'], ['C4', 'G4'], ['D4', 'A#4'], ['G3', 'D4']][take - 1];
      put(bus, 0, -3, PIZZ(lo, 0.75, j), -0.25);
      put(bus, 0.025, -6, PIZZ(hi, 0.75, j), 0.25);
      put(bus, 0, -11, PIZZ('G2', 0.75, j));
      if (take === 5) put(bus, 0.03, -8, CHOIR('G3', 0.6, j, { a: 0.03 }));
    },
    // Try again: the plucked strings falling home, D to G
    again(bus) {
      put(bus, 0, -4, PIZZ('D4', 0.8), 0.2);
      put(bus, 0.1, -3, PIZZ('G3', 0.8), -0.2);
      put(bus, 0.1, -9, PIZZ('G2', 0.8));
    },
    // Keep: the basses' low G plucked under the clasp with the bass drum and a timpani, the choir's low G hummed, the
    // cellos' G
    keep(bus) {
      put(bus, 0, -2, PIZZ('G1', 1.6));
      put(bus, 0, -3, drum('gran-cassa-2.wav', 1.2));
      put(bus, 0, -5, timpani('timpani-g1.wav', 1.4));
      put(bus, 0.01, -8, BASS('D2', 1.6, 0, { a: 0.03 }));
      put(bus, 0.02, -5, CHOIR('G2', 1.8, 0, { a: 0.04 }));
      put(bus, 0.02, -9, SUS('G2', 1.6, 0, { a: 0.06 }));
    },
    // the result: the basses' low G plucked on a soft timpani as the portrait starts to show, the voices breathing in;
    // as it lands the basses and cellos struck with the bass drum and the timpani, the choir's G major blooming over
    // them, the cellos' G and D held
    result(bus) {
      const at = BLOOM;
      // (the basses read from their pluck, with the cellos' G and a soft timpani stroke: a pluck alone speaks slowly,
      // heard 26 to 44 ms late)
      put(bus, 0, -3, PIZZ('G1', 1.0, 0, { from: 0.01 }));
      put(bus, 0, -6, PIZZ('G2', 0.8));
      put(bus, 0, -8, timpani('timpani-g1.wav', 0.8));
      put(bus, 0, -10, CHOIR('G2', at + 0.05, 0, { a: at, hold: 1 }));
      put(bus, at, -2, drum('gran-cassa-1.wav', 2.8));
      put(bus, at, -6, BASS('D2', 3.0, 0, { a: 0.04 }));
      put(bus, at, -2, STACC('G1', 1.4));
      put(bus, at, -4, STACC('G2', 1.4));
      put(bus, at, -4, timpani('timpani-g1-hard.wav', 2.2));
      ['G2', 'D3', 'G3', 'B3', 'D4'].forEach((n, i) =>
        put(bus, at + 0.01 * i, -1 - 2 * i, CHOIR(n, 3.2, 0, { a: 0.04, hold: 0.5 }), [0, -0.5, 0.5, -0.3, 0.3][i]));
      put(bus, at, -7, SUS('G2', 3.0, 0, { a: 0.06 }), -0.2);
      put(bus, at, -9, SUS('D3', 3.0, 0, { a: 0.06 }), 0.2);
    },
  },
};
// the addon's own: the direction --wizard --media writes unless told
const WIRED = 'c';

// The wizard's cues. Each: file (RpWiz<Cue>, a bag's takes numbered), takes (a bag's; rare: one more, the rare one),
// spread (a bag take's pitch, either side, in semitones), level (its loudest 200 ms as heard, K-weighted, per speaker:
// the button's open is -29.5), len (its tail let ring and faded out over its last quarter), hall (the stone hall: its
// size and how much of it) and top (the low-pass it ends under); music (its music against its foley: gain dB and eq,
// peaking filters [Hz, Q, dB]), eq (the whole cue's) and tame (its peaks held that many dB down before it's levelled).
// Levels: the result 4 dB up on the last round, -18, still 2.7 dB under the game's quest complete as heard (-15.3) and
// 4.2 under its level-up (-13.8); the welcome and Keep 2 up, -24 and -26; the rest as they were: Find my voice as the
// button's open, -29.5; a pick -31.5; Try again -32; the voice so far barely there, -34.
// From the critic's pass (17 Dec): a pick's music 5 dB up on its card (the card hid which direction it was) and its
// card's slap held 4 dB down (its crest was 19-24 dB, the game's own paper 14-18); Keep's music lifted 4 dB at
// 300-1500 Hz (its middle sat level with the game's music); the result's body lifted 3 dB at 220 Hz and its choir's
// 550 Hz 2 dB down (its 177-354 Hz octave sat 6-7 dB under the next: hollow).
const WIZARD = {
  welcome: { file: 'RpWizWelcome', level: -24, len: 4.6, hall: [0.8, 0.3], top: 8000 },
  begin: { file: 'RpWizBegin', level: -29.5, len: 1.3, hall: [0.6, 0.22], top: 7000 },
  pick: { file: 'RpWizPick', takes: 4, rare: true, spread: 0.1, level: -31.5, len: 1.0, hall: [0.5, 0.2], top: 7000,
    music: { gain: 5 }, tame: 4 },
  soFar: { file: 'RpWizSoFar', takes: 3, spread: 0.35, level: -34, len: 0.6, hall: [0.45, 0.12], top: 7000 },
  result: { file: 'RpWizResult', level: -18, len: 4.2, hall: [0.82, 0.32], top: 8000, eq: [[220, 0.9, 3], [550, 1, -2]] },
  keep: { file: 'RpWizKeep', level: -26, len: 2.2, hall: [0.75, 0.26], top: 7000, music: { eq: [[670, 0.5, 4]] } },
  again: { file: 'RpWizAgain', level: -32, len: 1.2, hall: [0.6, 0.2], top: 7000 },
};

// A wizard cue's take in direction `key`: its foley and its music, in the hall (18 ms behind the dry sound, so each hit
// stays clear), no wider than WIDEST, its low end in the middle (no side under 120 Hz), its tail faded, levelled. A
// bag's first take sits on the note at its level; the others a little either side (spread) and up to 0.8 dB either way.
// WIDEST: the side 4 dB under the mid above 150 Hz (sideOverMid), wide but whole when the speakers are summed (the
// strings and choir were recorded with their side as loud as their middle; the game's quest complete is -1.2).
const WIDEST = -4;
function renderCue(name, cue, take, key) {
  const rnd = mulberry(7919 * name.length + 37 * take + 11);
  const bag = (cue.takes ?? 1) > 1;
  const j = bag && take > 1 ? (rnd() * 2 - 1) * cue.spread : 0;
  const lift = bag && take > 1 ? (rnd() * 2 - 1) * 0.8 : 0;
  const n = Math.round(cue.len * R), bus = [new Float32Array(n), new Float32Array(n)], music = MUSIC[key][name];
  FOLEY[name]?.(bus, take, j);
  if (music) {
    const mus = [new Float32Array(n), new Float32Array(n)];
    name === 'welcome' ? music(mus, welcomeBeats()) : music(mus, take, j);
    add2(bus, cue.music?.eq ? both(mus, (x) => eqs(x, cue.music.eq)) : mus, 0, dB(cue.music?.gain ?? 0));
  }
  const [room, wet] = cue.hall, pre = Math.round(0.018 * R);
  const hall = reverb2(bus[0].map((v, i) => (v + bus[1][i]) / 2), room, 0.45);
  let y = bus.map((x, c) => x.map((v, i) => v + (i >= pre ? wet * hall[c][i - pre] : 0)));
  const wide = sideOverMid(y);
  y = width(y, wide > WIDEST ? dB(WIDEST - wide) : 1, 120);
  y = both(y, (x) => lp(lp(hp(cue.eq ? eqs(x, cue.eq) : x, 28), cue.top, 0.54), cue.top, 1.31));
  if (cue.tame) {
    const peak = y.reduce((m, x) => x.reduce((a, v) => Math.max(a, Math.abs(v)), m), 0);
    y = limit2(y, peak * dB(-cue.tame));
  }
  const fo = Math.round(0.25 * n);
  for (const x of y) {
    for (let i = 0; i < 88; i++) x[i] *= ease(i / 88);
    for (let i = 0; i < fo; i++) x[n - 1 - i] *= ease(i / fo);
  }
  return level2(y, cue.level + lift);
}
// every file a cue makes: [take, file name]
function cueFiles(cue) {
  const n = (cue.takes ?? 1) + (cue.rare ? 1 : 0);
  if (n === 1) return [[1, `${cue.file}.ogg`]];
  return Array.from({ length: n }, (_, i) => [i + 1, `${cue.file}${i + 1}.ogg`]);
}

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
// a stereo file's: the loudest 200 ms per speaker (lu2), true peak, its length to 50 dB under its peak
function measure2(path) {
  const out = join(tmp, 'dec2.f32');
  ffmpeg(['-i', path, ...RAW2.slice(2), ...RAW2.slice(0, 2), out]);
  const p = deinterleave(readF32(out)), mag = p[0].map((v, i) => Math.max(Math.abs(v), Math.abs(p[1][i])));
  const top = mag.reduce((m, v) => Math.max(m, v), 0);
  let end = mag.length - 1;
  while (end > 0 && mag[end] < top * dB(-50)) end--;
  return { lu: lu2(p), tp: loudness(path).tp, len: (end + 1) / R };
}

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
  if (flag === '--wizard') {
    const media = opt('--media'), only = opt('--direction');
    if (only !== undefined && !MUSIC[only]) throw new Error('--direction <a|b|c>');
    const keys = only ? [only] : media ? [WIRED] : Object.keys(MUSIC);
    for (const key of keys) {
      const folder = media ?? work(join('out', `wizard-${key}`));
      mkdirSync(folder, { recursive: true });
      console.log(`${key.toUpperCase()}, ${MUSIC[key].name}: into ${folder}`);
      for (const [name, cue] of Object.entries(WIZARD)) {
        for (const [take, file] of cueFiles(cue)) {
          const out = join(folder, file);
          encodeAsIs2(renderCue(name, cue, take, key), out, tmp);
          console.log(`  ${file}${cue.rare && take === cue.takes + 1 ? ' (rare)' : ''}: ${fmt(measure2(out))}`);
        }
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
