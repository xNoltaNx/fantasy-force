// RP lines' sounds: the RP button's (four directions to choose from, each an open, the situations fanning out of the
// icon, and its close, folding back in) and the voice wizard's (its welcome, a card picked, the voice so far, the result,
// Keep, Try again and Find my voice, below the button's), as OGG Vorbis (mono, 44.1 kHz) the way make-goat-sound.mjs and
// make-toxic-sound.mjs write theirs. Nothing is played: ffmpeg and this script render offline.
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
// The voice wizard (17 Dec, the Director: "nice polished audio for the starting profile wizard"): the button's pick B
// grown for bigger moments, all in G like its bell. The welcome's book opens on its painting and a harp (Native
// Instruments' orchestral harp, a string a note) answers each choice; the gold bell rings on what matters; a card picked
// is laid down with a harp's two notes; a quill writes the voice so far; Keep shuts the book on its clasp. The welcome
// lands on its animation's beats, read from RpWizard.lua's WEL (welcomeBeats, below). More recordings: Sonniss (a book,
// pages, a quill, a clasp), Native Instruments (the harp, a timpani, a tam-tam, a choir, chimes) and Kenney (CC0: cards,
// a book shut, a latch).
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
//   node make-rp-sound.mjs --wizard --work <dir>   every wizard cue's takes into out/wizard/, and each result direction
//                                                  as out/wizard/result-<letter>.ogg
//   node make-rp-sound.mjs --wizard --media <Media dir> --work <dir> [--result <a|b|c>]
//                                                  the wizard's files: RpWiz<Cue>.ogg, a bag's takes numbered (the pick's
//                                                  5 the rare one), the result the direction named (a unless said)
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW, add, biquad, dB, ease, encodeAsIs, ffmpeg, hp, hz, level, loudness, lp, lu, mulberry, readF32, reverb, reversed,
  shape, soften, st, vari, writeF32,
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
// The voice wizard. Notes are named as they sound (MIDI 60 is C4). Everything is in G, the button's bell's key.

const NOTE = (name) => Math.round(69 + 12 * Math.log2(hz(name) / 440));
// the orchestral harp's strings (Native Instruments' Marble Rims, its middle velocity): [file, the note it sounds]. The
// files are named an octave under what they sound (Harp V2 G4 rings at 784 Hz, G5), and are in tune (measured +1 to +5
// cents).
const HARP = [['harp-g2.wav', 55], ['harp-d3.wav', 62], ['harp-g3.wav', 67], ['harp-b3.wav', 71], ['harp-d4.wav', 74],
  ['harp-e4.wav', 76], ['harp-g4.wav', 79], ['harp-a4.wav', 81], ['harp-b4.wav', 83], ['harp-d5.wav', 86],
  ['harp-e5.wav', 88], ['harp-g5.wav', 91], ['harp-a5.wav', 93], ['harp-b5.wav', 95]];
// a harp string plucked: `note` from its nearest string, `len` seconds (let ring, then faded), `j` semitones off
function harp(note, len = 1.2, j = 0) {
  const m = NOTE(note);
  const [file, at] = HARP.reduce((b, h) => (Math.abs(h[1] - m) < Math.abs(b[1] - m) ? h : b));
  return shape(vari(read(file, 0, len * 1.3 + 0.1), st(m - at + j)), 0.002, len * 0.45, len);
}
// the celesta: Celesta C5 sounds C6 and Celesta C6 sounds C7, both 11 to 13 cents sharp (measured 1053 and 2109 Hz)
const CELESTA = [['celesta-c5.wav', 84.11], ['celesta-c6.wav', 96.13]];
function celesta(note, len = 0.4, j = 0) {
  const m = NOTE(note), [file, at] = m < 90 ? CELESTA[0] : CELESTA[1];
  return shape(vari(read(file, 0, len + 0.3), st(m - at + j)), 0, len * 0.3, len);
}
// the button's gold bell (pick B): a celesta note with the brass finger cymbal's colour under it, the top under 4.5 kHz.
// The cymbal rings at F#7 (measured 2956 Hz); here it's raised a semitone onto G so the wizard's chords stay in G.
function bell(bus, at, note, rel, j = 0, len = 0.4) {
  const m = NOTE(note);
  add(bus, level(celesta(note, len, j), rel), at);
  const zill = shape(vari(read('finger-cymbal.wav', 0, len + 0.3), st(m - 90 + j)), 0, len * 0.2, len - 0.02);
  add(bus, level(lp(lp(zill, 4500, 0.54), 4500, 1.31), rel - 4), at);
}
// the timpani on G (its G1 sample rings at 96.2 Hz, 32 cents under G2): its weight kept from 40 Hz
const timpani = (file, len) => hp(shape(vari(read(file, 0, len + 0.1), st(0.32)), 0.002, len * 0.35, len), 40);
// the harp's own glissando (CB Sound Design): its first 0.35 s rise through F# major, a semitone up to G (0.33 s)
const glissUp = () => lp(hp(shape(vari(read('harp-glissando.wav', 0.03, 0.5), st(1)), 0.004, 0.3, 0.4), 150), 6000);
const GLISS_TOP = 0.33;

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

// The wizard's cues. Each: file (RpWiz<Cue>, a bag's takes numbered), takes (a bag's; rare: one more, the rare one),
// spread (a bag take's pitch, either side, in semitones), level (its loudest 200 ms as heard, K-weighted: the button's
// open is -29.5), len, room, top (the low-pass it ends under), and make(take, j) the bus.
// Levels: the welcome and the result carry the weight (the welcome 3.5 dB over the button's open, the result 7.5 and
// 4 over the welcome; still 8 dB under the game's own level-up, heard at -13.8); Find my voice as the open; a pick 2 dB
// under it; Keep between; the voice so far barely there.
const RESULT_LEN = 3.2;
const WIZARD = {
  // The welcome: the book opens on its painting; a choir's breath and the harp sweep up into the crest's arrival (the
  // gold bell, an octave fuller, over the harp's low G); a harp string glints for each voice landing in its slot, up G's
  // pentatonic; the chord settles as the red button comes, and rings out.
  welcome: {
    file: 'RpWizWelcome', level: -26, len: 4.0, room: 0.24, top: 7000,
    make() {
      const bus = new Float32Array(Math.round(this.len * R)), B = welcomeBeats();
      // (the book's paper lifted 3 dB at 2.5 kHz: its thump alone sat in the music's bass)
      add(bus, level(biquad(lp(hp(shape(read('book-open.wav', 0.262, 0.8), 0.004, 0.45, 0.75), 60), 5000), 'peaking', 2500, 0.8, 3), -1), 0);
      add(bus, level(soften(lp(hp(shape(read('parchment-flip.wav', 0.08, 0.5), 0.004, 0.22, 0.45), 250), 5500), 9), -3), 0.05);
      // the choir: a reversed note's swell, from where it sings G (its 2 to 3.5 s; 8 cents flat), cut on the crest
      const swell = B.crest - 0.15;
      const choir = shape(vari(read('revchoir-hexen.wav', 3.45 - swell, swell + 0.05), st(0.08)), swell * 0.6, swell - 0.04, swell);
      add(bus, level(lp(hp(choir, 120), 3500), -9), 0.15);
      add(bus, level(glissUp(), -6), B.crest - GLISS_TOP);
      // (the crest's ring kept short and the glints over it from D5 up, so each voice's string is heard: a B4 first
      // was lost in the crest's ring, no attack over 1.5 kHz)
      bell(bus, B.crest, 'G6', 0, 0, 0.55);
      bell(bus, B.crest, 'G5', -4, 0, 0.55);
      add(bus, level(harp('G3', 1.6), -5), B.crest);
      add(bus, level(harp('D4', 1.6), -8), B.crest + 0.015);
      const up = ['D5', 'E5', 'G5', 'A5', 'B5', 'D6', 'E6', 'G6', 'A6'];
      B.faces.forEach((at, i) => add(bus, level(harp(up[i % up.length], 1.0), (i ? -4 : -2) + 0.3 * i), at));
      // (the bell on the button's first frame: the harp's low G rises slowly, so a chord alone was first heard 90 ms late)
      ['G3', 'D4', 'B4', 'G5'].forEach((n, i) => add(bus, level(harp(n, 1.8), -5 - i), B.go + 0.02 * i));
      bell(bus, B.go, 'G6', -8, 0, 1.4);
      add(bus, level(lp(shape(read('chimes-awakearise.wav', 0, 1.6), 0.005, 0.8, 1.5), 7000), -16), B.go + 0.05);
      return bus;
    },
  },
  // Find my voice: the welcome's page turned (the button's paper, unhurried) and the harp picking up into the first
  // question, G then D.
  begin: {
    file: 'RpWizBegin', level: -29.5, len: 1.0, room: 0.2, top: 6500,
    make() {
      const bus = new Float32Array(Math.round(this.len * R));
      // (the first string on the press's frame, the page's snap 50 ms on as it turns: the snap alone came 70 ms late)
      add(bus, level(soften(lp(hp(shape(read('page-turn.wav', 0.13, 0.6), 0.004, 0.3, 0.55), 220), 5500), 9), 0), 0);
      add(bus, level(harp('G4', 0.9), -4), 0);
      add(bus, level(harp('D5', 0.9), -3), 0.1);
      return bus;
    },
  },
  // A card picked: laid down (Kenney's cards, CC0) with two harp strings, a different pair each take; the rare one rings
  // the gold bell too, the pick's flare.
  pick: {
    file: 'RpWizPick', takes: 4, rare: true, spread: 0.1, level: -31.5, len: 0.8, room: 0.16, top: 6500,
    make(take, j) {
      const bus = new Float32Array(Math.round(this.len * R));
      // (each take's card a little higher or lower, so the takes differ in more than their strings; each read from 5 ms
      // before its loudest slap, and the first string on the click's frame: the slaps had come 30 to 100 ms late)
      const [card, from, cardSt] = [['card-place-1.ogg', 0.145, 0], ['card-place-2.ogg', 0.185, 1.5], ['card-place-4.ogg', 0.305, -1],
        ['card-place-3.ogg', 0.44, 1], ['card-place-1.ogg', 0.145, -1.5]][take - 1];
      add(bus, level(lp(hp(shape(vari(read(card, from, 0.3), st(cardSt)), 0.003, 0.1, 0.26), 180), 6000), 0), 0);
      const [lo, hi] = [['G4', 'D5'], ['B4', 'G5'], ['D5', 'A5'], ['E5', 'B5'], ['G4', 'D5']][take - 1];
      add(bus, level(harp(lo, 0.75, j), -3), 0);
      add(bus, level(harp(hi, 0.75, j), -6), 0.025);
      if (take === 5) bell(bus, 0.035, 'G6', -7, j, 0.5);
      return bus;
    },
  },
  // The voice so far, along a question's foot: a quill's two short strokes, as if it were written.
  soFar: {
    // (-37 was lost under the Barrens' day music at its loudest, 2-6 kHz -0.5 dB over it: 2 dB up; then its scratch
    // opened up to 7 kHz and lifted at 3.8 kHz, 2-6 kHz having been 13 dB under the rest: a thud, not a pen)
    file: 'RpWizSoFar', takes: 3, spread: 0.35, level: -34, len: 0.5, room: 0.12, top: 7000,
    make(take, j) {
      const bus = new Float32Array(Math.round(this.len * R));
      [[0.065, 0.42], [0.25, 0.68], [0.56, 0.78]][take - 1].forEach((from, i) => {
        const pen = lp(hp(hp(shape(vari(read('quill.wav', from, 0.2), st(j)), 0.008, 0.1, 0.16), 900), 900), 7000);
        const stroke = soften(biquad(pen, 'peaking', 4000, 0.8, 6), 6);
        add(bus, level(stroke, -3 * i), 0.13 * i);
      });
      return bus;
    },
  },
  // Try again: the pages riffled back, and the harp falling home, D to G.
  again: {
    file: 'RpWizAgain', level: -32, len: 0.9, room: 0.18, top: 6000,
    make() {
      const bus = new Float32Array(Math.round(this.len * R));
      // (the first string on the press's frame, the riffle's first burst 45 ms on: it had come 140 ms late)
      add(bus, level(lp(hp(shape(read('book-riffle.wav', 0.29, 0.5), 0.01, 0.3, 0.45), 200), 5000), 0), 0);
      add(bus, level(harp('D5', 0.8), -4), 0);
      add(bus, level(harp('G4', 0.8), -3), 0.1);
      return bus;
    },
  },
  // Keep: the book shut on its clasp (Kenney's book and latch, CC0), a soft timpani, the harp's low G and the bell an
  // octave under the button's: when Keep opens the wheel, the button's own open (its bell on G6) rings over it.
  keep: {
    file: 'RpWizKeep', level: -28, len: 1.5, room: 0.2, top: 5500,
    make() {
      const bus = new Float32Array(Math.round(this.len * R));
      add(bus, level(lp(hp(shape(read('book-close-kenney.ogg', 0.05, 0.2), 0.002, 0.08, 0.18), 60), 4000), 0), 0);
      add(bus, level(lp(shape(read('metal-latch.ogg', 0, 0.2), 0.001, 0.08, 0.18), 5000), -2), 0.035);
      add(bus, level(timpani('timpani-g1.wav', 1.4), -7), 0);
      add(bus, level(harp('G3', 1.4), -4), 0.01);
      add(bus, level(harp('D4', 1.4), -8), 0.025);
      // (2 dB back: with the wheel's open over it, the two bells blurred into one glint)
      bell(bus, 0.03, 'G5', -7, 0, 0.8);
      return bus;
    },
  },
};
// The result, the reward: three directions, each hitting as the portrait starts to show and blooming as it lands
// (GLISS_TOP, 0.33 s: it's eased 97% of the way by then).
const RESULTS = {
  // A, gold: a soft timpani G and the harp swept up with the portrait; the gold bell rings the voice out over the harp's
  // chord, a few chimes in its light. The welcome's colours, fuller.
  a: {
    name: 'gold',
    make() {
      const bus = new Float32Array(Math.round(RESULT_LEN * R)), at = GLISS_TOP;
      add(bus, level(timpani('timpani-g1.wav', 2.5), -5), 0);
      add(bus, level(glissUp(), -4), 0);
      // (the bells 3 dB under the harp and gone by 1.5 s: rung 1.6 s, their 3.1 and 4.3 kHz partials whistled)
      bell(bus, at, 'G6', -3, 0, 1.2);
      bell(bus, at, 'G5', -6, 0, 1.2);
      bell(bus, at + 0.11, 'B6', -12, 0, 1.0);
      ['G3', 'D4', 'G4', 'B4', 'D5'].forEach((n, i) => add(bus, level(harp(n, 2.6), -3 - i), at + 0.022 * i));
      add(bus, level(lp(shape(read('chimes-awakearise.wav', 0, 2.0), 0.005, 1.0, 1.9), 7500), -13), at);
      return bus;
    },
  },
  // B, Horde gong: a tam-tam and a hard timpani on G with the harp's lowest strings as the portrait comes; the bell,
  // an octave lower, rings over the harp's chord.
  b: {
    name: 'gong',
    make() {
      const bus = new Float32Array(Math.round(RESULT_LEN * R)), at = GLISS_TOP;
      add(bus, level(lp(hp(shape(read('tamtam-3.wav', 0, 3.2), 0.002, 1.2, 3.1), 40), 4000), 0), 0);
      add(bus, level(timpani('timpani-g1-hard.wav', 2.5), -2), 0);
      add(bus, level(harp('G2', 2.6), -5), 0.005);
      add(bus, level(harp('G3', 2.6), -6), 0.012);
      bell(bus, at, 'G5', -3, 0, 1.6);
      bell(bus, at + 0.11, 'D6', -8, 0, 1.2);
      ['D4', 'G4', 'B4'].forEach((n, i) => add(bus, level(harp(n, 2.4), -6 - i), at + 0.03 * i));
      // (nothing under 35 Hz and 4 dB less round 75 Hz: the gong's boom outweighed its middle and sat on the music's bass)
      return biquad(biquad(bus, 'highpass', 35), 'peaking', 75, 0.9, -4);
    },
  },
  // C, the spirits: a choir's breath on G blooms as the portrait comes (the reversed note played forward, as it was
  // sung), chimes rising in it, the bell and the harp's chord.
  c: {
    name: 'choir',
    make() {
      const bus = new Float32Array(Math.round(RESULT_LEN * R)), at = GLISS_TOP;
      const choir = shape(vari(reversed(read('revchoir-hexen.wav', 2.0, 1.5)), st(0.08)), 0.04, 1.0, 1.45);
      add(bus, level(lp(hp(choir, 120), 4000), 0), 0);
      add(bus, level(timpani('timpani-g1.wav', 2.0), -9), 0);
      add(bus, level(lp(shape(read('chimes-upslowly.wav', 3.45, 1.8), 0.01, 0.9, 1.7), 8000), -10), 0.05);
      bell(bus, 0, 'G6', -2, 0, 1.4);
      bell(bus, at, 'D6', -7, 0, 1.2);
      ['G3', 'D4', 'B4', 'G5'].forEach((n, i) => add(bus, level(harp(n, 2.4), -6 - i), at + 0.025 * i));
      return bus;
    },
  },
};
const resultCue = (key) => ({ file: 'RpWizResult', level: -22, len: RESULT_LEN, room: 0.26, top: 7000, make: RESULTS[key].make });

// A wizard cue's take, the way render() makes a button's: mixed in its room, its ends faded, levelled. A bag's first
// take sits on the note at its level; the others a little either side (spread) and up to 0.8 dB either way.
function renderCue(name, cue, take) {
  const rnd = mulberry(7919 * name.length + 37 * take + 11);
  const bag = (cue.takes ?? 1) > 1;
  const j = bag && take > 1 ? (rnd() * 2 - 1) * cue.spread : 0;
  const lift = bag && take > 1 ? (rnd() * 2 - 1) * 0.8 : 0;
  const bus = cue.make(take, j), wet = reverb(bus, 0.5, 0.6);
  let y = bus.map((v, i) => v + cue.room * wet[i]);
  y = lp(lp(hp(y, 40), cue.top, 0.54), cue.top, 1.31);
  const fo = Math.round(0.04 * R);
  for (let i = 0; i < 88; i++) y[i] *= ease(i / 88);
  for (let i = 0; i < fo; i++) y[y.length - 1 - i] *= ease(i / fo);
  return level(y, cue.level + lift);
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
    const media = opt('--media'), result = opt('--result', 'a');
    if (!RESULTS[result]) throw new Error('--result <a|b|c>');
    const folder = media ?? work(join('out', 'wizard'));
    mkdirSync(folder, { recursive: true });
    const cues = Object.entries({ ...WIZARD, result: resultCue(result) });
    for (const [name, cue] of cues) {
      for (const [take, file] of cueFiles(cue)) {
        const out = join(folder, file);
        encodeAsIs(renderCue(name, cue, take), out, tmp);
        console.log(`${file}${cue.rare && take === cue.takes + 1 ? ' (rare)' : ''}: ${fmt(measure(out))}`);
      }
    }
    if (!media) {
      for (const key of Object.keys(RESULTS)) {
        const out = join(folder, `result-${key}.ogg`);
        encodeAsIs(renderCue('result', resultCue(key), 1), out, tmp);
        console.log(`result-${key} (${RESULTS[key].name}): ${fmt(measure(out))}`);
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
