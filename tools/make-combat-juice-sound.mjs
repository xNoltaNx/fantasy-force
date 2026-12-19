// Builds the 11 Arcane/Fire Mage Combat Juice OGG cues in addon/FantasyForce/Media/
// using recorded Sonniss #GameAudioGDC, Native Instruments (layered strictly inside designed sounds only),
// and Kenney CC0 samples shaped, stereo-staged, cathedral-reverbed, and mastered via tools/sound-kit.mjs.
//
// Mastering targets (per House Sound Playbook & Director Note on qr_01MA6VNZ77H3QYVRKGB6SA):
//   - Format: True stereo 44.1 kHz OGG Vorbis (-q:a 6, ~160-200 kbps VBR) for zero pre-echo / zero crackle
//   - Loudness: -20.0 to -23.5 LUFS (cleanly balanced on both K-weighted 200ms and EBU R128 integrated)
//   - True peak: <= -3.5 dBTP (zero clipping, zero hard slice edges or sample discontinuities)
//   - Sound stage: Wide stereo field (bass < 120 Hz centered mono), silky hall/cathedral tails decaying <= -60 dBFS
//   - Total pack size: ~150 - 350 KB across all 11 stereo OGG files
import { mkdirSync, mkdtempSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW2, add2, bal, biquad, both, dB, deinterleave, ease, ffmpeg, hp, level2, limit2,
  loudness, lp, lu2, peakRms, readF32, reverb2, reversed, shape, sideOverMid, st, width, writeF32,
} from './sound-kit.mjs';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const MEDIA = join(here, 'addon', 'FantasyForce', 'Media');
mkdirSync(MEDIA, { recursive: true });

// Real recordings from E:\SoundLibrary and E:\Native Instruments (never checked into git; documented in Media/SOURCES.md)
const SRC = {
  // Sonniss #GameAudioGDC — Arcane / Mystic / Crystal / Bowls / Harp / Ethereal
  bowlStrikeD: 'E:/SoundLibrary/sonniss/2019/x/Part5/Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8/Prismo Sound - Singing Bowls/SINGING_BOWL_Strike_Sustain_D_02.wav',
  bowlOctDown: 'E:/SoundLibrary/sonniss/2019/x/Part5/Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8/Prismo Sound - Singing Bowls/SINGING_BOWL_Sustain_AandD_01_OctaveDown.wav',
  glassHuge: 'E:/SoundLibrary/sonniss/2017/x/Sonniss.com - GDC 2017 - Game Audio Bundle Part 6of9/Sonniss.com - GDC 2017 - Game Audio Bundle Part 6of9/Raconteur Sound - Crystal Glasses- Tones and Drones_/Crystal, Glass, Huge, Tone, Rubbing, Musical_04.wav',
  glassTall: 'E:/SoundLibrary/sonniss/2017/x/Sonniss.com - GDC 2017 - Game Audio Bundle Part 6of9/Sonniss.com - GDC 2017 - Game Audio Bundle Part 6of9/Raconteur Sound - Crystal Glasses- Tones and Drones_/Crystal, Glass, Tall Narrow, Tone, Rubbing, Musical_01.wav',
  glassWine: 'E:/SoundLibrary/sonniss/2017/x/Sonniss.com - GDC 2017 - Game Audio Bundle Part 6of9/Sonniss.com - GDC 2017 - Game Audio Bundle Part 6of9/Raconteur Sound - Crystal Glasses- Tones and Drones_/Crystal, Glass, Red Wine, Tone, Rubbing, Musical_07.wav',
  harpGliss: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 6of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 6of8/Sounds Visual - 50 Flat Design Sound Effects/33 FX3184 Ascending Harp Glissando.wav',
  heavenAtmos: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14/Bluezone - Heaven - Ethereal Ambient Samples/Bluezone_BC0270_heaven_synth_pad_atmosphere_009.wav',
  eternityChimes: 'E:/SoundLibrary/sonniss/2023/x/Sonniss.com-GDC2023-GameAudioBundle2of14/BluezoneCorp - Eternity - Ethereal Ambient/Bluezone_BC0273_eternity_synth_chimes_texture_001.wav',
  helinaTuned: 'E:/SoundLibrary/sonniss/2019/x/Part2/Sonniss.com - GDC 2019 - Game Audio Bundle Part 2of8/Eiravaein Works - Helina/Helin\u00e4,windchimes,mixed,paper,aluminum,tuned,glassclappermini,windcatcher,cottonrope,release,gentle,lingering,MidSide.wav',
  whooshAirSoft: 'E:/SoundLibrary/sonniss/2019/x/Part1/Sonniss.com - GDC 2019 - Game Audio Bundle Part 1of8/Airborne Sound - Airy Whooshes/Whoosh,Sound Design,Airy,Full,Forceful,Soft.wav',
  airCharm: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Air Magic 1/Magic_Spells_CastLong_Air_Charm02.wav',
  arcaneDoppler: 'E:/SoundLibrary/sonniss/2019/x/Part5/Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8/Sound Spark LLC \u2013 Magic Spells, Buffs and Attacks/Arcane_Spell_Doppler_Shift_03.wav',
  chargeGrow: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 3of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 3of8/Gamemaster Audio - Magic and Spell Sounds/casting_charge_matter_grow_04.wav',
  magicTransform: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Magic Sound FX Pack 1/Magic_Transformation03.wav',
  airCast: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Air Magic 1/Magic_Spells_CastShort_Air_Whistling04.wav',
  bellUi: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 2of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 2of8/CB_Sounddesign \u2013 ACTIVATION UI & HUD Sound Effects Library/Bell_10_b.wav',
  nockedSnap: 'E:/SoundLibrary/sonniss/2019/x/Part2/Sonniss.com - GDC 2019 - Game Audio Bundle Part 2of8/Eiravaein Works - Nocked/Nocked,archery,firing,loose,crossbow1,carbonbolt,atbow,snap,buzz,airy,bright,alt.wav',
  glassTouch: 'E:/SoundLibrary/sonniss/2019/x/Part1/Sonniss.com - GDC 2019 - Game Audio Bundle Part 1of8/3maze - Kitchenware/drinks_glasses_touching_003.wav',

  // Sonniss #GameAudioGDC — Fire / Impacts / Shatter
  torchWhoosh: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8/Soundrangers - Whooshes And Transitions/torch_whoosh_20.wav',
  fireWhoosh: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14/Bluezone - Mountain Dweller - Orc Sound Effects/Bluezone_BC0261_mountain_dweller_texture_fire_whoosh_003.wav',
  fireBallCrackle: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part9of14/SmartSoundFX \u2013 Medieval/WHOOSH Ball Crackle Small 02.wav',
  fireDeepGrowl: 'E:/SoundLibrary/sonniss/2026/x/Sonniss.com-GDC2026-GameAudioBundle2of5/Epic Stock Media - Elemental Mutation Whooshes and Impacts/FIREWhsh_Whoosh Fire Deep Growl Monster Saturated Crisp 03_ESM_EMWI.wav',
  magicExplode: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Magic Sound FX Pack 1/Magic_Explosion_Short19.wav',
  distantBlast: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 4of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 4of8/Lukas Tvrdon - Distant Blast/Distant Blast 17.wav',
  shatterIce: 'E:/SoundLibrary/sonniss/2019/x/Part1/Sonniss.com - GDC 2019 - Game Audio Bundle Part 1of8/3maze - IMPACTUS/shatter_ice_001.wav',
  iceSmash: 'E:/SoundLibrary/sonniss/2016/x/Sonniss.com - GDC 2016- Game Audio Bundle Part 6of6/Stuart Duffield - Ice SFX/Ice_smash_light_02.wav',
  glassCrack: 'E:/SoundLibrary/sonniss/2017/x/Sonniss.com - GDC 2017 - Game Audio Bundle Part 2of9/Sonniss.com - GDC 2017 - Game Audio Bundle Part 2of9/Chris Skyes - Shards Broken Glass/Window,Small,Crack,Medium Impact,Bright.wav',
  timpaniSonniss: 'E:/SoundLibrary/sonniss/2015/x/sonniss/Soundopolis - Percussion 01/Timpani_Hit_Fienup_001.wav',

  // Native Instruments (Maschine 2 & Marble Rims — single-note samples layered strictly inside our designed sounds)
  niCelestaD3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta D3.wav',
  niCelestaF3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta F3.wav',
  niCelestaGb3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta Gb3.wav',
  niCelestaAb3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta Ab3.wav',
  niHarpA4: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Guitar/Harp Samples/Harp A4.wav',
  niHarpC5: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Guitar/Harp Samples/Harp C5.wav',
  niHarpGb5: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Guitar/Harp Samples/Harp Gb5.wav',
  niCelloD2: 'E:/Native Instruments/Marble Rims Library/Samples/Instruments/Strings/Cello Ens Sus Dry Samples/Cello Ens Sus D2.wav',
  niCelloA2: 'E:/Native Instruments/Marble Rims Library/Samples/Instruments/Strings/Cello Ens Sus Dry Samples/Cello Ens Sus A2.wav',
  niDbassD2: 'E:/Native Instruments/Marble Rims Library/Samples/Instruments/Strings/Double Bass Ens Sus Dry Samples/Double Bass Sus D2.wav',
  niTibetanA2: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Mallet/Sunsyn Tibetian Samples/Sunsyn Tibetian A2.wav',
  niTibetanE3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Mallet/Sunsyn Tibetian Samples/Sunsyn Tibetian E3.wav',
  niTibetanA3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Mallet/Sunsyn Tibetian Samples/Sunsyn Tibetian A3.wav',
  niAmbibellaD3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Pad/Ambibella Samples/Ambibella d#3.wav',
  niAmbibellaD4: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Pad/Ambibella Samples/Ambibella d#4.wav',
  niChrystalC3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Pad/Chrystal Samples/Chrystal c3.wav',
  niChrystalC4: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Pad/Chrystal Samples/Chrystal c4.wav',
  niHeavenC3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Pad/Heaven Samples/Heaven c3.wav',
  niHeavenC4: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Pad/Heaven Samples/Heaven c4.wav',
  niFingerCym: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Drums/Percussion/FingerCym Kingdom.wav',
  niLowTaiko1: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Drums/Percussion/LowTaiko 1.wav',
  niLowTaiko2: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Drums/Percussion/LowTaiko 2.wav',

  // Kenney CC0
  kenneyBell: 'E:/SoundLibrary/kenney/x/impact-sounds/Audio/impactBell_heavy_002.ogg',
};

const tmp = mkdtempSync(join(tmpdir(), 'ff-juice-sfx-'));
const cache2 = new Map();

// Native stereo read at 44.1 kHz. `trim` removes leading silence below -48 dB while leaving a 4 ms pre-roll.
function read2(key, from = 0, len = 2.0, trim = true) {
  const ck = `${key}|${from}|${len}|${trim ? 1 : 0}`;
  if (!cache2.has(ck)) {
    const out = join(tmp, 'in2.f32');
    ffmpeg(['-ss', String(from), '-t', String(len), '-i', SRC[key], '-ac', '2', '-ar', String(R), '-f', 'f32le', out]);
    let [l, r] = deinterleave(readF32(out));
    if (trim) {
      let start = 0;
      while (start < l.length - 200 && Math.max(Math.abs(l[start]), Math.abs(r[start])) < 0.004) start++;
      start = Math.max(0, start - 180);
      l = l.slice(start);
      r = r.slice(start);
    }
    cache2.set(ck, [l, r]);
  }
  return cache2.get(ck);
}

// Silky cubic Catmull-Rom pitch resampler (eliminates linear-interpolation grain/aliasing on crystal harmonics)
function variCubic(x, rate) {
  const f = typeof rate === 'number' ? () => rate : rate;
  const out = [];
  const last = x.length - 1;
  for (let p = 0; p < last - 1;) {
    const i = Math.floor(p);
    const t = p - i;
    const x0 = x[Math.max(0, i - 1)];
    const x1 = x[i];
    const x2 = x[Math.min(last, i + 1)];
    const x3 = x[Math.min(last, i + 2)];
    const a = -0.5 * x0 + 1.5 * x1 - 1.5 * x2 + 0.5 * x3;
    const b = x0 - 2.5 * x1 + 2.0 * x2 - 0.5 * x3;
    const c = -0.5 * x0 + 0.5 * x2;
    out.push(((a * t + b) * t + c) * t + x1);
    p += f(out.length / R);
  }
  return Float32Array.from(out);
}

// Always reads enough raw source material for the requested pitch rate so variCubic NEVER chops mid-waveform
function pitch2(key, from, outLen, semis, trim = true) {
  const maxRate = typeof semis === 'number' ? st(semis) : 2.2;
  const needSec = Math.max(0.5, outLen * Math.max(1, maxRate) * 1.25 + 0.35);
  const raw = read2(key, from, needSec, trim);
  const rate = typeof semis === 'number' ? st(semis) : (t) => st(semis(t));
  return both(raw, (x) => variCubic(x, rate));
}

// Raised-cosine envelope clamped to the actual signal length so the tail ALWAYS reaches zero smoothly (zero clicks)
function shape2(pair, a, h, e) {
  const actualSec = pair[0].length / R;
  const end = Math.min(e, actualSec);
  const hold = Math.min(h, Math.max(a, end - Math.max(0.03, (e - h) * 0.5)));
  return both(pair, (x) => shape(x, a, hold, end));
}

// Smooth stereo crest softener (tames sharp crackle spikes without flattening musical tone)
function soften2([l, r], crest = 8) {
  const c = Math.max(peakRms(l, 0.05), peakRms(r, 0.05)) * dB(crest);
  if (!c) return [l, r];
  return [l.map((v) => c * Math.tanh(v / c)), r.map((v) => c * Math.tanh(v / c))];
}

// Subtle stereo detune & micro-Haas spread for mono sources (glass bowls, crystal tones) so they bloom wide in stereo
function stereoBloom(pair, detuneCents = 5, delayMs = 8) {
  const dl = Math.round((delayMs / 1000) * R);
  const l = variCubic(pair[0], st(-detuneCents / 100));
  const rRaw = variCubic(pair[1], st(detuneCents / 100));
  const n = Math.min(l.length, rRaw.length);
  const lOut = l.slice(0, n);
  const rOut = new Float32Array(n);
  for (let i = dl; i < n; i++) rOut[i] = rRaw[i - dl];
  // Smooth micro-fade on delayed start
  for (let i = dl; i < Math.min(n, dl + 88); i++) rOut[i] *= ease((i - dl) / 88);
  return [lOut, rOut];
}

function makeBus2(sec) {
  const n = Math.round(sec * R);
  return [new Float32Array(n), new Float32Array(n)];
}

function eq2(pair, list) {
  return both(pair, (x) => list.reduce((y, [f, q, g]) => biquad(y, 'peaking', f, q, g), x));
}

function band2(pair, lowHz, highHz) {
  return both(pair, (x) => {
    let y = x;
    if (lowHz) y = hp(y, lowHz);
    if (highHz) y = lp(lp(y, highHz, 0.54), highHz, 1.31);
    return y;
  });
}

function put(bus, at, relDb, sig, pan = 0) {
  add2(bus, bal(level2(sig, relDb), pan), at);
}

// Wide, velvety stereo cathedral / astral hall reverb:
// - Pre-delayed so dry transients remain crisp and clear
// - Dual-tap decorrelated stereo Freeverb (mid hall + cross-diffused stereo reflections)
// - Cleanly band-limited (warm low-cut, silky damped top, zero metallic fizz)
function addHall2(bus, {
  wetDb = -9.5, room = 0.78, damp = 0.45, preMs = 18, lowCut = 170, highCut = 6200, widthBoost = 1.15,
} = {}) {
  const n = bus[0].length;
  const mid = new Float32Array(n);
  const side = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    mid[i] = 0.5 * (bus[0][i] + bus[1][i]);
    side[i] = 0.5 * (bus[0][i] - bus[1][i]);
  }
  const hallM = reverb2(mid, room, damp);
  const hallS = reverb2(side, Math.min(0.92, room + 0.05), damp);
  const pre = Math.round((preMs / 1000) * R);
  const pre2 = Math.round(((preMs + 11) / 1000) * R);
  const wetL = new Float32Array(n);
  const wetR = new Float32Array(n);
  for (let i = pre; i < n; i++) {
    wetL[i] += hallM[0][i - pre];
    wetR[i] += hallM[1][i - pre];
  }
  for (let i = pre2; i < n; i++) {
    // Cross-fed diffuse reflections for big 3D sound stage
    wetL[i] += 0.45 * hallS[1][i - pre2];
    wetR[i] -= 0.45 * hallS[0][i - pre2];
  }
  let wet = band2([wetL, wetR], lowCut, highCut);
  wet = width(wet, widthBoost, 220);
  const g = dB(wetDb);
  return [
    bus[0].map((v, i) => v + wet[0][i] * g),
    bus[1].map((v, i) => v + wet[1][i] * g),
  ];
}

function interleave([l, r]) {
  const y = new Float32Array(l.length * 2);
  for (let i = 0; i < l.length; i++) {
    y[2 * i] = l[i];
    y[2 * i + 1] = r[i];
  }
  return y;
}

// Master stereo bus to target loudness (-20.0 to -23.5 LUFS), mono sub < 120 Hz, smooth fade to <= -62 dBFS,
// iterative stereo true-peak ceiling <= -3.5 dBTP, and bitexact stereo OGG Vorbis encoding at -q:a 6.
function masterAndEncode2(bus, filename, {
  targetLu2 = -20.8, maxWidthDb = -2.2, topHz = 11500, fadeInMs = 3, fadeOutFrac = 0.16, q = 6,
} = {}) {
  const n = bus[0].length;
  // Clean sub-rumble highpass & gentle silky top filter
  let y = both(bus, (x) => lp(hp(x, 32), topHz));
  // Center bass strictly below 120 Hz and cap excessive side energy so mono fold-down stays full
  const curWidth = sideOverMid(y, 150);
  const wScale = curWidth > maxWidthDb ? dB(maxWidthDb - curWidth) : 1;
  y = width(y, wScale, 120);

  // Smooth fade-in and generous raised-cosine tail fade-out to silence
  const fi = Math.max(44, Math.round((fadeInMs / 1000) * R));
  const fo = Math.max(Math.round(0.08 * R), Math.round(n * fadeOutFrac));
  for (const ch of y) {
    for (let i = 0; i < fi && i < n; i++) ch[i] *= ease(i / fi);
    for (let i = 0; i < fo && i < n; i++) ch[n - 1 - i] *= ease(i / fo);
  }

  // Normalize to target K-weighted 200ms stereo loudness
  const gain = dB(targetLu2 - lu2(y));
  y = both(y, (x) => x.map((v) => v * gain));

  const wav = join(tmp, 'out2.f32');
  const dest = join(MEDIA, filename);
  let ceiling = -4.0;
  let m;
  for (let pass = 0; pass < 5; pass++) {
    const lim = limit2(y, dB(ceiling));
    writeF32(wav, interleave(lim));
    ffmpeg([
      ...RAW2, '-i', wav,
      '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact',
      '-c:a', 'libvorbis', '-q:a', String(q), dest,
    ]);
    m = loudness(dest);
    if (m.tp <= -3.6) break;
    ceiling -= (m.tp + 3.8);
  }
  const size = statSync(dest).size;
  return {
    filename,
    sec: +(n / R).toFixed(2),
    lu200: +lu2(y).toFixed(1),
    lufs: m.i,
    tp: m.tp,
    som: +sideOverMid(y, 150).toFixed(1),
    bytes: size,
  };
}

// Tuning helpers for Raconteur rubbed crystal glasses (measured: glassTall = 842 Hz, glassWine = 381 Hz, glassHuge = 258 Hz)
const TALL_TO_D5 = 12 * Math.log2(587.33 / 842);
const TALL_TO_FS5 = 12 * Math.log2(739.99 / 842);
const TALL_TO_A5 = 12 * Math.log2(880.0 / 842);
const WINE_TO_D4 = 12 * Math.log2(293.66 / 381);
const WINE_TO_A4 = 12 * Math.log2(440.0 / 381);
const HUGE_TO_D4 = 12 * Math.log2(293.66 / 258);

const CUES = [
  // 1. Clearcasting (Arcane Concentration):
  // Lush velvety "woooom" arcane bloom (centered D2/D3 double-bass + stereo bowed cello + octave-down singing bowl
  // + huge rubbed crystal glass + soft airy reverse-bloom whoosh) opening into a D-add9 / D-Lydian crystalline core
  // and multi-layered stereo floating sparkles & ethereal crystal air hanging well past 0:00.9 (~1.62s). Zero crackle.
  ['JuiceClearcast.ogg', { targetLu2: -22.0, maxWidthDb: -2.3, topHz: 9800, fadeInMs: 10, fadeOutFrac: 0.24 }, () => {
    const bus = makeBus2(1.62);

    // --- 1. Rich "woooom" body at onset (0.00-0.65s, full warm 100-350 Hz + centered sub < 120 Hz) ---
    // Centered bowed double-bass D2/D3 fundamental swell for rock-solid sub & low-mid weight
    const subBass = band2(shape2(pitch2('niDbassD2', 0.55, 0.72, 0.0, false), 0.075, 0.24, 0.66), 50, 340);
    // Warm wide bowed cello ensemble (D3 + A3 open fifth) blooming into rich stereo warmth across 120-680 Hz
    const celloD = stereoBloom(band2(shape2(pitch2('niCelloD2', 0.50, 0.78, 0.0, false), 0.080, 0.26, 0.72), 110, 680), 5, 9);
    const celloA = stereoBloom(band2(shape2(pitch2('niCelloA2', 0.55, 0.76, 0.0, false), 0.095, 0.28, 0.70), 155, 840), 6, 11);
    // Octave-down singing bowl (D3/A3/D4/F#4) + huge rubbed crystal glass (D4) for mystical resonant "woooom"
    const lowBowl = stereoBloom(band2(shape2(pitch2('bowlOctDown', 40.0, 0.96, 0.18, false), 0.065, 0.30, 0.90), 105, 1050), 6, 10);
    const hugeGlass = stereoBloom(band2(shape2(pitch2('glassHuge', 4.0, 1.04, HUGE_TO_D4, false), 0.080, 0.34, 0.98), 160, 1600), 7, 11);
    // Soft airy reverse-bloom whoosh (pure warm velvety "woooom" breath-in swell, zero high hiss)
    const revWhoosh = soften2(
      band2(shape2(both(pitch2('whooshAirSoft', 0.05, 0.42, -3.0, false), reversed), 0.085, 0.19, 0.38), 90, 1500),
      5.0
    );
    // Velvety cathedral arcane pads carrying the warm body seamlessly into the hanging tail
    const pad1 = band2(shape2(pitch2('heavenAtmos', 2.8, 1.36, 3.0, false), 0.080, 0.46, 1.32), 125, 4800);
    const pad2 = band2(shape2(pitch2('niHeavenC3', 0.25, 1.36, 2.0, false), 0.095, 0.52, 1.32), 190, 5800);

    put(bus, 0.000, +1.5, subBass, 0.0);
    put(bus, 0.000, -0.5, celloD, -0.24);
    put(bus, 0.018, -2.5, celloA, 0.26);
    put(bus, 0.000, +0.5, lowBowl, 0.0);
    put(bus, 0.015, -2.8, hugeGlass, 0.18);
    put(bus, 0.000, -3.2, revWhoosh, 0.0);
    put(bus, 0.012, -5.0, pad1, 0.0);
    put(bus, 0.035, -6.2, pad2, -0.14);

    // --- 2. Layer A: Crystalline Core (D-add9 struck singing bowl + warm rubbed crystal glasses) ---
    const bowl = stereoBloom(band2(shape2(pitch2('bowlStrikeD', 7.5, 1.18, 0.18, false), 0.035, 0.40, 1.14), 200, 4600), 6, 9);
    const glassLow = stereoBloom(band2(shape2(pitch2('glassWine', 1.2, 1.22, WINE_TO_D4, false), 0.060, 0.46, 1.18), 230, 4600), 7, 10);
    const glassMid = stereoBloom(band2(shape2(pitch2('glassTall', 1.5, 1.26, TALL_TO_A5, false), 0.080, 0.50, 1.22), 460, 7400), 8, 12);
    const bellCore = band2(shape2(pitch2('niAmbibellaD3', 0.12, 1.16, -1.0, false), 0.040, 0.42, 1.12), 210, 6400);

    put(bus, 0.045, -4.2, bowl, 0.0);
    put(bus, 0.055, -6.5, glassLow, -0.28);
    put(bus, 0.085, -5.0, glassMid, 0.32);
    put(bus, 0.060, -5.4, bellCore, -0.18);

    // --- 3. Layer B: Multi-Layered Cascading Stereo Sparkles (0.12-1.15s, ringing past 0:00.9!) ---
    // Ascending harp sweep bridging the opening woooom into the sparkle constellation
    const harp = soften2(band2(shape2(pitch2('harpGliss', 0.03, 0.58, 2.0, false), 0.028, 0.22, 0.54), 340, 6600), 5.5);
    put(bus, 0.085, -7.2, harp, -0.26);

    // 9 staggered, softly panned L/R acoustic celesta & harp harmonic glints in pure D-add9 / D-Lydian
    const sparkles = [
      // [time, relDb, pan, srcKey, semis, att, hold, end, loHz, hiHz]
      [0.135, -1.8, -0.48, 'niCelestaD3',  -0.30, 0.012, 0.26, 0.78, 320, 8400], // D6
      [0.225, -2.0,  0.50, 'niHarpA4',      0.00, 0.012, 0.24, 0.76, 440, 8600], // A5/A6
      [0.315, -1.8, -0.62, 'niCelestaGb3', -0.29, 0.012, 0.26, 0.78, 480, 8800], // F#6
      [0.420, -2.2,  0.60, 'niHarpC5',      4.00, 0.014, 0.24, 0.76, 540, 8800], // E6/E7
      [0.535, -1.6, -0.54, 'niCelestaAb3',  0.73, 0.014, 0.26, 0.76, 580, 9000], // A6
      [0.665, -2.0,  0.68, 'niHarpGb5',     0.00, 0.016, 0.24, 0.72, 680, 9000], // F#6/F#7
      [0.800, -1.8, -0.66, 'niCelestaAb3',  5.73, 0.016, 0.22, 0.64, 800, 9200], // D7 (shimmering at 0:00.8-1.15s)
      [0.935, -2.4,  0.58, 'niHarpGb5',     3.00, 0.018, 0.20, 0.54, 850, 9200], // A6/A7 (hanging past 0:00.9!)
      [1.050, -4.4, -0.40, 'niCelestaAb3',  7.73, 0.020, 0.16, 0.42, 950, 9200], // E7 delicate final glint
    ];
    for (const [at, relDb, pan, key, semis, a, h, e, lo, hi] of sparkles) {
      const note = soften2(stereoBloom(band2(shape2(pitch2(key, 0.0, e + 0.04, semis, true), a, h, e), lo, hi), 5, 6), 5.5);
      put(bus, at, relDb, note, pan);
    }

    // Floating stereo chime-dust & tuned lingering glass/aluminum windchimes hanging in the air
    const chimeCloud = soften2(
      band2(shape2(pitch2('eternityChimes', 1.6, 1.18, 3.0, false), 0.18, 0.60, 1.14), 1300, 8800),
      4.8
    );
    const windChime = soften2(
      band2(shape2(pitch2('helinaTuned', 0.8, 1.14, -2.0, false), 0.20, 0.56, 1.10), 1800, 9000),
      5.2
    );
    put(bus, 0.200, -4.2, chimeCloud, 0.26);
    put(bus, 0.260, -5.8, windChime, -0.30);

    // --- 4. Layer C: Mystical Air Shimmer Pad (hanging alive through 0.80-1.35s, gliding to silence!) ---
    const glassHang = stereoBloom(band2(shape2(pitch2('glassTall', 2.2, 1.24, TALL_TO_FS5, false), 0.22, 0.66, 1.20), 500, 8000), 9, 14);
    const shimmerCrys = stereoBloom(band2(shape2(pitch2('niChrystalC4', 0.15, 1.26, 2.0, false), 0.18, 0.68, 1.22), 580, 8800), 8, 12);
    const shimmerHeav = stereoBloom(band2(shape2(pitch2('niHeavenC4', 0.30, 1.22, 2.0, false), 0.24, 0.68, 1.18), 460, 8400), 7, 13);
    const breeze = band2(shape2(pitch2('airCharm', 4.8, 1.14, 0.0, false), 0.16, 0.54, 1.10), 460, 7000);

    put(bus, 0.160, -5.2, glassHang, -0.34);
    put(bus, 0.150, -3.2, shimmerCrys, 0.36);
    put(bus, 0.200, -4.8, shimmerHeav, -0.20);
    put(bus, 0.180, -8.8, breeze, 0.24);

    // Wide dual-tap astral cathedral hall reverb so sparkles & mist hang seamlessly in 3D space
    const hall = addHall2(bus, { wetDb: -6.4, room: 0.88, damp: 0.35, preMs: 22, lowCut: 155, highCut: 8000, widthBoost: 1.28 });
    return eq2(hall, [[165, 0.75, 2.8], [300, 0.8, 1.4], [2900, 0.85, 1.6], [5200, 0.85, 1.8]]);
  }],

  // 2. Presence of Mind:
  // Crisp silky time-snap transient + wide shimmering D/A arcane chime & warm cathedral hall tail (zero crackle).
  ['JuicePom.ogg', { targetLu2: -21.4, maxWidthDb: -2.4, topHz: 11000, fadeInMs: 2, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(0.90);

    // Rounded, crisp time-snap (softened crest + smooth LP so zero harsh spike)
    const snap = soften2(band2(shape2(pitch2('nockedSnap', 0.0, 0.18, 3.0, true), 0.002, 0.045, 0.15), 260, 5600), 6.0);
    const air = band2(shape2(pitch2('airCast', 0.0, 0.34, 3.5, true), 0.008, 0.12, 0.30), 420, 6000);
    put(bus, 0.000, -3.0, snap, 0.0);
    put(bus, 0.000, -10.0, air, -0.20);

    // Warm cathedral base (fills 140-400 Hz so PoM has a rich, wide mystical sound stage)
    const warmBed = band2(shape2(pitch2('heavenAtmos', 2.9, 0.78, 3.0, false), 0.028, 0.30, 0.76), 140, 4200);
    const tibWarm = stereoBloom(band2(shape2(pitch2('niTibetanA3', 0.0, 0.74, 0.75, true), 0.010, 0.28, 0.72), 140, 3200), 5, 8);
    put(bus, 0.005, -5.5, warmBed, 0.0);
    put(bus, 0.010, -5.0, tibWarm, -0.18);

    // Wide shimmering arcane chime tail (warm bell + D/A celesta stereo pair + Ambibella & Heaven halo)
    const bell = stereoBloom(band2(shape2(pitch2('bellUi', 0.0, 0.74, 2.0, true), 0.004, 0.26, 0.70), 300, 7200), 5, 7);
    const celD = band2(shape2(pitch2('niCelestaD3', 0.0, 0.72, 0.0, true), 0.004, 0.24, 0.68), 280, 8200);
    const celA = band2(shape2(pitch2('niCelestaAb3', 0.0, 0.70, 1.0, true), 0.005, 0.24, 0.66), 340, 8600);
    const pad = band2(shape2(pitch2('niAmbibellaD3', 0.14, 0.76, -1.0, false), 0.025, 0.30, 0.74), 180, 6200);
    const glow = band2(shape2(pitch2('niHeavenC4', 0.25, 0.74, 2.0, false), 0.040, 0.28, 0.72), 380, 7400);
    put(bus, 0.012, -2.8, bell, 0.0);
    put(bus, 0.020, -2.5, celD, -0.42);
    put(bus, 0.060, -2.0, celA, 0.42);
    put(bus, 0.015, -4.8, pad, 0.0);
    put(bus, 0.045, -6.5, glow, 0.18);

    const hall = addHall2(bus, { wetDb: -7.8, room: 0.82, damp: 0.38, preMs: 18, lowCut: 165, highCut: 7200, widthBoost: 1.24 });
    return eq2(hall, [[260, 0.7, 2.0], [3200, 0.9, 1.2]]);
  }],

  // 3. Arcane Power (15s burst):
  // Deep resonant astral surge with huge wide cathedral sound stage and rising crystalline arcane overtones.
  ['JuiceArcanePower.ogg', { targetLu2: -21.0, maxWidthDb: -2.2, topHz: 11200, fadeInMs: 4, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(1.18);

    // Deep resonant foundation (strictly centered sub + Tibetan bronze-crystal low resonance)
    const lowHit = band2(shape2(pitch2('timpaniSonniss', 0.0, 0.90, -2.0, true), 0.004, 0.34, 0.86), 38, 420);
    const tibLow = stereoBloom(band2(shape2(pitch2('niTibetanA2', 0.0, 1.00, 0.75, true), 0.012, 0.42, 0.96), 75, 2400), 5, 7);
    put(bus, 0.020, -1.5, lowHit, 0.0);
    put(bus, 0.010, -2.5, tibLow, 0.0);

    // Astral energy surge & transformation sweep (native wide stereo)
    const surge = band2(shape2(pitch2('arcaneDoppler', 0.04, 1.02, 1.0, true), 0.025, 0.46, 0.98), 80, 6600);
    const grow = band2(shape2(pitch2('chargeGrow', 0.0, 0.92, -1.0, true), 0.020, 0.42, 0.88), 65, 5000);
    const bloom = band2(shape2(pitch2('magicTransform', 0.05, 0.96, 1.5, true), 0.025, 0.42, 0.92), 240, 7400);
    put(bus, 0.000, -1.5, surge, -0.15);
    put(bus, 0.000, -4.5, grow, 0.15);
    put(bus, 0.060, -3.5, bloom, 0.0);

    // Huge cathedral pad + rising crystalline glass harmonics (D5 -> A5) + astral crystal shimmer
    const cathPad = band2(shape2(pitch2('heavenAtmos', 6.2, 1.04, 3.0, false), 0.050, 0.48, 1.00), 140, 5800);
    const glassRise = stereoBloom(
      band2(
        shape2(pitch2('glassTall', 1.4, 0.94, (t) => TALL_TO_D5 + 7.0 * ease(t / 0.38), false), 0.035, 0.42, 0.90),
        380, 7800
      ),
      7, 11
    );
    const crysTop = stereoBloom(band2(shape2(pitch2('niChrystalC4', 0.15, 0.90, 2.0, false), 0.045, 0.38, 0.86), 500, 8800), 6, 10);
    put(bus, 0.020, -4.2, cathPad, 0.0);
    put(bus, 0.050, -4.5, glassRise, -0.25);
    put(bus, 0.090, -4.5, crysTop, 0.30);

    const hall = addHall2(bus, { wetDb: -6.8, room: 0.88, damp: 0.36, preMs: 22, lowCut: 155, highCut: 7400, widthBoost: 1.28 });
    return eq2(hall, [[150, 0.8, 1.2], [3200, 0.9, 1.5]]);
  }],

  // 4. Low Mana (<20% in combat):
  // Deep hollow sapphire crystal resonance in a wide cavernous space (gentle, warm, non-nagging).
  ['JuiceLowMana.ogg', { targetLu2: -22.6, maxWidthDb: -2.4, topHz: 8800, fadeInMs: 6, fadeOutFrac: 0.24 }, () => {
    const bus = makeBus2(0.90);

    // Deep hollow sapphire Tibetan bowl + resonant singing bowl (D4)
    const tibDeep = stereoBloom(band2(shape2(pitch2('niTibetanA2', 0.0, 0.82, 0.75, true), 0.012, 0.34, 0.80), 80, 2600), 6, 9);
    const bowlD = stereoBloom(band2(shape2(pitch2('bowlStrikeD', 8.0, 0.80, 0.25, false), 0.020, 0.32, 0.78), 160, 3800), 7, 11);
    const hollowBell = band2(shape2(pitch2('niAmbibellaD3', 0.18, 0.78, -6.0, false), 0.025, 0.32, 0.76), 150, 3600);
    put(bus, 0.000, -2.5, tibDeep, 0.0);
    put(bus, 0.010, -3.5, bowlD, -0.28);
    put(bus, 0.025, -4.8, hollowBell, 0.28);

    // Soft sapphire glass ping + warm crystal wine harmonic
    const ping = soften2(band2(shape2(pitch2('glassTouch', 0.0, 0.62, -5.0, true), 0.008, 0.22, 0.58), 260, 4200), 7.0);
    const wine = stereoBloom(band2(shape2(pitch2('glassWine', 1.4, 0.72, WINE_TO_D4, false), 0.030, 0.28, 0.70), 220, 3800), 6, 10);
    const kBell = band2(shape2(pitch2('kenneyBell', 0.0, 0.64, -3.0, true), 0.010, 0.22, 0.60), 190, 3000);
    put(bus, 0.000, -5.0, ping, -0.32);
    put(bus, 0.035, -7.0, wine, 0.35);
    put(bus, 0.015, -6.5, kBell, 0.10);

    return addHall2(bus, { wetDb: -7.5, room: 0.86, damp: 0.54, preMs: 24, lowCut: 140, highCut: 4800, widthBoost: 1.25 });
  }],

  // 5-6. Fire Release (Pyroblast / Fireball / Scorch finish):
  // Snappy stereo flame whoosh + warm molten punch in a clean stereo hall (zero digital crackle spikes!).
  ['JuiceFireRelease1.ogg', { targetLu2: -21.8, maxWidthDb: -3.2, topHz: 9500, fadeInMs: 3, fadeOutFrac: 0.24 }, () => {
    const bus = makeBus2(0.60);
    const whoosh = band2(shape2(pitch2('torchWhoosh', 0.02, 0.44, 3.0, true), 0.005, 0.16, 0.40), 120, 6800);
    const crack = soften2(band2(shape2(pitch2('fireBallCrackle', 0.05, 0.38, 3.5, true), 0.004, 0.13, 0.34), 320, 6000), 6.0);
    const punch = band2(shape2(pitch2('magicExplode', 0.0, 0.34, 2.5, true), 0.003, 0.10, 0.30), 65, 1800);
    put(bus, 0.000, -0.5, whoosh, -0.20);
    put(bus, 0.012, -5.5, crack, 0.28);
    put(bus, 0.000, -3.5, punch, 0.0);
    return addHall2(bus, { wetDb: -11.5, room: 0.64, damp: 0.55, preMs: 14, lowCut: 160, highCut: 5600, widthBoost: 1.15 });
  }],
  ['JuiceFireRelease2.ogg', { targetLu2: -21.8, maxWidthDb: -3.2, topHz: 9200, fadeInMs: 3, fadeOutFrac: 0.24 }, () => {
    const bus = makeBus2(0.60);
    const whoosh = soften2(band2(shape2(pitch2('fireWhoosh', 0.05, 0.44, 4.0, true), 0.006, 0.16, 0.40), 140, 5600), 4.8);
    const growl = soften2(band2(shape2(pitch2('fireDeepGrowl', 0.0, 0.40, 5.0, true), 0.004, 0.14, 0.36), 130, 4600), 5.5);
    const flame = band2(shape2(pitch2('torchWhoosh', 0.04, 0.38, 5.5, true), 0.006, 0.13, 0.34), 280, 6200);
    put(bus, 0.000, -0.5, whoosh, 0.18);
    put(bus, 0.005, -4.5, growl, -0.16);
    put(bus, 0.016, -6.5, flame, 0.30);
    return addHall2(bus, { wetDb: -11.5, room: 0.64, damp: 0.55, preMs: 14, lowCut: 160, highCut: 5600, widthBoost: 1.15 });
  }],

  // 7-8. Fire Crit / Ignite:
  // Weighty centered sub-thump + wide molten blast + warm solar ring in a lush hall (zero spiky crackle).
  ['JuiceCrit1.ogg', { targetLu2: -20.8, maxWidthDb: -3.0, topHz: 9800, fadeInMs: 2, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(0.64);
    const thump = band2(shape2(pitch2('niLowTaiko1', 0.0, 0.50, 1.5, true), 0.002, 0.18, 0.46), 42, 680);
    const blast = soften2(band2(shape2(pitch2('magicExplode', 0.0, 0.50, 1.0, true), 0.003, 0.18, 0.46), 100, 6200), 7.0);
    const spark = soften2(band2(shape2(pitch2('fireBallCrackle', 0.08, 0.44, 5.0, true), 0.004, 0.14, 0.40), 750, 6200), 6.0);
    const ring = stereoBloom(band2(shape2(pitch2('niFingerCym', 0.0, 0.48, 2.0, true), 0.006, 0.14, 0.44), 1000, 6200), 5, 7);
    put(bus, 0.000, 0.0, thump, 0.0);
    put(bus, 0.000, -2.0, blast, -0.15);
    put(bus, 0.015, -5.0, spark, 0.32);
    put(bus, 0.012, -10.0, ring, -0.28);
    return addHall2(bus, { wetDb: -10.5, room: 0.70, damp: 0.50, preMs: 16, lowCut: 160, highCut: 5800, widthBoost: 1.18 });
  }],
  ['JuiceCrit2.ogg', { targetLu2: -21.0, maxWidthDb: -3.0, topHz: 9800, fadeInMs: 2, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(0.66);
    const thump = band2(shape2(pitch2('niLowTaiko2', 0.0, 0.52, 2.5, true), 0.002, 0.19, 0.48), 42, 700);
    const fire = soften2(band2(shape2(pitch2('fireDeepGrowl', 0.02, 0.50, 3.5, true), 0.003, 0.17, 0.46), 110, 6000), 7.0);
    const flare = band2(shape2(pitch2('torchWhoosh', 0.04, 0.44, 5.0, true), 0.004, 0.14, 0.40), 480, 6200);
    const shimmer = stereoBloom(band2(shape2(pitch2('bellUi', 0.0, 0.50, 4.0, true), 0.006, 0.16, 0.46), 950, 6200), 6, 8);
    put(bus, 0.000, 0.0, thump, 0.0);
    put(bus, 0.000, -2.0, fire, 0.16);
    put(bus, 0.012, -5.5, flare, -0.30);
    put(bus, 0.016, -10.5, shimmer, 0.26);
    return addHall2(bus, { wetDb: -10.5, room: 0.70, damp: 0.50, preMs: 16, lowCut: 160, highCut: 5800, widthBoost: 1.18 });
  }],

  // 9-10. Killing Blow:
  // Weighted resonant low kill thump + wide heroic ember-brass/bell cathedral ring.
  ['JuiceKill1.ogg', { targetLu2: -21.0, maxWidthDb: -2.8, topHz: 9800, fadeInMs: 2, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(0.78);
    const drum = band2(shape2(pitch2('timpaniSonniss', 0.0, 0.66, -1.0, true), 0.002, 0.26, 0.62), 38, 520);
    const blast = band2(shape2(pitch2('distantBlast', 0.0, 0.64, 2.0, true), 0.004, 0.24, 0.60), 55, 3400);
    const ember = soften2(band2(shape2(pitch2('magicExplode', 0.0, 0.50, -1.5, true), 0.004, 0.18, 0.46), 200, 5800), 7.0);
    const ring = stereoBloom(band2(shape2(pitch2('niFingerCym', 0.0, 0.66, -3.0, true), 0.006, 0.24, 0.62), 650, 6200), 6, 8);
    const tib = stereoBloom(band2(shape2(pitch2('niTibetanA3', 0.0, 0.68, 0.75, true), 0.010, 0.26, 0.64), 220, 4200), 5, 9);
    put(bus, 0.000, 0.0, drum, 0.0);
    put(bus, 0.000, -3.0, blast, -0.15);
    put(bus, 0.015, -5.0, ember, 0.24);
    put(bus, 0.020, -8.5, ring, -0.32);
    put(bus, 0.025, -8.0, tib, 0.30);
    return addHall2(bus, { wetDb: -9.5, room: 0.78, damp: 0.46, preMs: 18, lowCut: 150, highCut: 5800, widthBoost: 1.22 });
  }],
  ['JuiceKill2.ogg', { targetLu2: -21.2, maxWidthDb: -2.8, topHz: 9800, fadeInMs: 2, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(0.80);
    const taiko = band2(shape2(pitch2('niLowTaiko1', 0.0, 0.66, -2.0, true), 0.002, 0.26, 0.62), 40, 560);
    const blast = band2(shape2(pitch2('distantBlast', 0.04, 0.66, 0.5, true), 0.004, 0.24, 0.62), 55, 3600);
    const bell = stereoBloom(band2(shape2(pitch2('bellUi', 0.0, 0.68, -4.0, true), 0.006, 0.24, 0.64), 320, 5600), 6, 8);
    const flare = soften2(band2(shape2(pitch2('fireBallCrackle', 0.02, 0.48, 1.5, true), 0.004, 0.16, 0.44), 520, 5800), 6.0);
    const tib = stereoBloom(band2(shape2(pitch2('niTibetanE3', 0.0, 0.70, 0.75, true), 0.012, 0.26, 0.66), 180, 3800), 5, 9);
    put(bus, 0.000, 0.0, taiko, 0.0);
    put(bus, 0.000, -3.0, blast, 0.15);
    put(bus, 0.020, -6.5, bell, 0.30);
    put(bus, 0.012, -8.0, flare, -0.26);
    put(bus, 0.024, -8.5, tib, -0.28);
    return addHall2(bus, { wetDb: -9.5, room: 0.78, damp: 0.46, preMs: 18, lowCut: 150, highCut: 5800, widthBoost: 1.22 });
  }],

  // 11. Interrupt / Fizzled Cast:
  // Crisp stereo crystalline spell shatter + subtle descending glass fizzle (clean crest, zero harsh click).
  ['JuiceInterrupt.ogg', { targetLu2: -21.0, maxWidthDb: -3.0, topHz: 9000, fadeInMs: 4, fadeOutFrac: 0.22 }, () => {
    const bus = makeBus2(0.56);
    const shat1 = soften2(band2(shape2(pitch2('shatterIce', 0.0, 0.44, 2.0, true), 0.005, 0.15, 0.40), 240, 6200), 4.8);
    const shat2 = soften2(band2(shape2(pitch2('iceSmash', 0.0, 0.40, 2.5, true), 0.005, 0.13, 0.36), 300, 6000), 4.8);
    const glass = soften2(band2(shape2(pitch2('glassCrack', 0.0, 0.34, 0.5, true), 0.005, 0.10, 0.30), 480, 6200), 4.5);
    const sink = stereoBloom(
      band2(shape2(pitch2('glassTall', 1.6, 0.42, (t) => TALL_TO_FS5 - 6.0 * ease(t / 0.24), false), 0.012, 0.16, 0.38), 320, 5600),
      6, 8
    );
    put(bus, 0.000, -0.5, shat1, -0.30);
    put(bus, 0.014, -4.0, shat2, 0.34);
    put(bus, 0.006, -5.5, glass, 0.0);
    put(bus, 0.010, -7.0, sink, 0.15);
    return addHall2(bus, { wetDb: -10.5, room: 0.66, damp: 0.48, preMs: 15, lowCut: 190, highCut: 5800, widthBoost: 1.18 });
  }],
];

let totalBytes = 0;
try {
  for (const [name, opts, fn] of CUES) {
    const info = masterAndEncode2(fn(), name, opts);
    totalBytes += info.bytes;
    console.log(
      `${info.filename.padEnd(22)} ${String(info.sec).padStart(4)}s  lu2=${String(info.lu200).padStart(5)}  I=${String(info.lufs).padStart(5)} LUFS  TP=${String(info.tp).padStart(5)} dBTP  S/M=${String(info.som).padStart(5)} dB  ${(info.bytes / 1024).toFixed(1)} KB`
    );
  }
  console.log(`Total: ${(totalBytes / 1024).toFixed(1)} KB across ${CUES.length} stereo OGG files`);
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
