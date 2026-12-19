// Builds the 11 Arcane/Fire Mage Combat Juice OGG cues in addon/FantasyForce/Media/
// using recorded Sonniss #GameAudioGDC, Native Instruments (layered inside designed sounds only),
// and Kenney CC0 samples shaped, filtered, reverbed, and mastered via tools/sound-kit.mjs.
//
// Mastering targets (per House Sound Playbook & brief):
//   - Loudness: -20 to -24 LUFS (K-weighted loudest 200ms / integrated)
//   - True peak: <= -3.0 dBTP (zero clipping, zero harsh digital bleeps)
//   - Length: short & punchy 0.24s - 0.72s
//   - Total pack size: ~150 - 350 KB across all 11 OGG files (mono 44.1 kHz, Vorbis q=4..5)
import { mkdirSync, mkdtempSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  R, RAW, add, biquad, dB, ffmpeg, hp, level, limit, loudness, lp, lu, readF32, reverb, shape, soften, st, vari, writeF32,
} from './sound-kit.mjs';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const MEDIA = join(here, 'addon', 'FantasyForce', 'Media');
mkdirSync(MEDIA, { recursive: true });

// Real recordings from E:\SoundLibrary (never checked into git; documented in Media/SOURCES.md)
const SRC = {
  // Sonniss #GameAudioGDC
  torchWhoosh: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 5of8/Soundrangers - Whooshes And Transitions/torch_whoosh_20.wav',
  fireWhoosh: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part2of14/Bluezone - Mountain Dweller - Orc Sound Effects/Bluezone_BC0261_mountain_dweller_texture_fire_whoosh_003.wav',
  fireBallCrackle: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part9of14/SmartSoundFX \u2013 Medieval/WHOOSH Ball Crackle Small 02.wav',
  fireDeepGrowl: 'E:/SoundLibrary/sonniss/2026/x/Sonniss.com-GDC2026-GameAudioBundle2of5/Epic Stock Media - Elemental Mutation Whooshes and Impacts/FIREWhsh_Whoosh Fire Deep Growl Monster Saturated Crisp 03_ESM_EMWI.wav',
  magicExplode: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Magic Sound FX Pack 1/Magic_Explosion_Short19.wav',
  acidSizzle: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part1of14/Articulated Sounds - Magic Elements vol.2/CHEMICAL ACID Sizzle, Burn, Short 02.wav',
  distantBlast: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 4of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 4of8/Lukas Tvrdon - Distant Blast/Distant Blast 17.wav',
  arcaneDoppler: 'E:/SoundLibrary/sonniss/2019/x/Part5/Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8/Sound Spark LLC \u2013 Magic Spells, Buffs and Attacks/Arcane_Spell_Doppler_Shift_03.wav',
  iceBuffPos: 'E:/SoundLibrary/sonniss/2019/x/Part5/Sonniss.com - GDC 2019 - Game Audio Bundle Part 5of8/Sound Spark LLC \u2013 Magic Spells, Buffs and Attacks/Ice_Spell_Ice_Spell_Buff_Positive_02.wav',
  chargeGrow: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 3of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 3of8/Gamemaster Audio - Magic and Spell Sounds/casting_charge_matter_grow_04.wav',
  magicTransform: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Magic Sound FX Pack 1/Magic_Transformation03.wav',
  airCast: 'E:/SoundLibrary/sonniss/2020/x/Sonniss.com - GDC 2020 - Game Audio Bundle Part3of14/David Dumais Audio - Air Magic 1/Magic_Spells_CastShort_Air_Whistling04.wav',
  bellUi: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 2of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 2of8/CB_Sounddesign \u2013 ACTIVATION UI & HUD Sound Effects Library/Bell_10_b.wav',
  crystalAccent: 'E:/SoundLibrary/sonniss/2018/x/Sonniss.com - GDC 2018 - Game Audio Bundle Part 1of8/Sonniss.com - GDC 2018 - Game Audio Bundle Part 1of8/Airborne Sound - Interface Accents/Accent,Interface,UI,Data,Chatter,Clean,Crystal,Low.wav',
  nockedSnap: 'E:/SoundLibrary/sonniss/2019/x/Part2/Sonniss.com - GDC 2019 - Game Audio Bundle Part 2of8/Eiravaein Works - Nocked/Nocked,archery,firing,loose,crossbow1,carbonbolt,atbow,snap,buzz,airy,bright,alt.wav',
  shatterIce: 'E:/SoundLibrary/sonniss/2019/x/Part1/Sonniss.com - GDC 2019 - Game Audio Bundle Part 1of8/3maze - IMPACTUS/shatter_ice_001.wav',
  iceSmash: 'E:/SoundLibrary/sonniss/2016/x/Sonniss.com - GDC 2016- Game Audio Bundle Part 6of6/Stuart Duffield - Ice SFX/Ice_smash_light_02.wav',
  glassCrack: 'E:/SoundLibrary/sonniss/2017/x/Sonniss.com - GDC 2017 - Game Audio Bundle Part 2of9/Sonniss.com - GDC 2017 - Game Audio Bundle Part 2of9/Chris Skyes - Shards Broken Glass/Window,Small,Crack,Medium Impact,Bright.wav',
  glassTouch: 'E:/SoundLibrary/sonniss/2019/x/Part1/Sonniss.com - GDC 2019 - Game Audio Bundle Part 1of8/3maze - Kitchenware/drinks_glasses_touching_003.wav',
  timpaniSonniss: 'E:/SoundLibrary/sonniss/2015/x/sonniss/Soundopolis - Percussion 01/Timpani_Hit_Fienup_001.wav',
  // Native Instruments (layered strictly inside our designed multi-layer sounds, never shipped raw)
  niCelestaD3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta D3.wav',
  niCelestaAb3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta Ab3.wav',
  niCelestaF3: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Instruments/Keys/Celesta Samples/Celesta F3.wav',
  niFingerCym: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Drums/Percussion/FingerCym Kingdom.wav',
  niLowTaiko1: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Drums/Percussion/LowTaiko 1.wav',
  niLowTaiko2: 'E:/Native Instruments/Maschine 2 Factory Library Library/Samples/Drums/Percussion/LowTaiko 2.wav',
  // Kenney CC0
  kenneyBell: 'E:/SoundLibrary/kenney/x/impact-sounds/Audio/impactBell_heavy_002.ogg',
};

const tmp = mkdtempSync(join(tmpdir(), 'ff-juice-sfx-'));
const cache = new Map();

function read(key, from = 0, len = 1.5) {
  const ck = `${key}|${from}|${len}`;
  if (!cache.has(ck)) {
    const out = join(tmp, 'in.f32');
    ffmpeg(['-ss', String(from), '-t', String(len), '-i', SRC[key], '-ac', '1', '-ar', String(R), ...RAW.slice(0, 2), out]);
    let x = readF32(out);
    // Trim leading silence below -48 dB so hits land crisp on sample 0
    let start = 0;
    while (start < x.length - 100 && Math.abs(x[start]) < 0.004) start++;
    start = Math.max(0, start - 60);
    x = x.slice(start);
    cache.set(ck, x);
  }
  return cache.get(ck);
}

function makeBus(sec) {
  return new Float32Array(Math.round(sec * R));
}

function addRoom(bus, wetDb = -16, room = 0.55, damp = 0.55) {
  const wet = hp(lp(reverb(bus, room, damp), 6500), 180);
  add(bus, wet, 0, dB(wetDb));
  return bus;
}

function masterAndEncode(bus, filename, targetLufs = -22.0, q = 6) {
  // Smooth micro-fades at start and end so zero clicks
  const out = shape(bus, 0.003, Math.max(0.02, bus.length / R - 0.04), bus.length / R);
  // Gentle high-pass to keep sub clean, low-pass to avoid harsh digital fizz
  let y = lp(hp(out, 36), 11500);
  const cur = lu(y);
  const gain = dB(targetLufs - cur);
  y = y.map((v) => v * gain);
  // Lookahead ceiling at -3.6 dB so Vorbis true peak stays strictly <= -3.0 dBTP
  const wav = join(tmp, 'out.f32');
  const dest = join(MEDIA, filename);
  let ceiling = -3.8;
  let m;
  for (let pass = 0; pass < 4; pass++) {
    const lim = limit(y, dB(ceiling));
    writeF32(wav, lim);
    ffmpeg([...RAW, '-i', wav, '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', String(q), dest]);
    m = loudness(dest);
    if (m.tp <= -3.1) break;
    ceiling -= (m.tp + 3.4);
  }
  const size = statSync(dest).size;
  return { filename, sec: +(y.length / R).toFixed(2), lu200: +lu(y).toFixed(1), lufs: m.i, tp: m.tp, bytes: size };
}

const CUES = [
  // 1-2. Fire Release (Pyroblast / Fireball / Scorch finish): snappy flame whoosh + ember crackle pop
  ['JuiceFireRelease1.ogg', -22.0, () => {
    const bus = makeBus(0.34);
    const whoosh = lp(hp(shape(vari(read('torchWhoosh', 0.02, 0.7), st(3.5)), 0.004, 0.14, 0.30), 140), 7200);
    const crack = hp(shape(vari(read('fireBallCrackle', 0.05, 0.6), st(4.0)), 0.002, 0.10, 0.24), 400);
    const punch = lp(shape(vari(read('magicExplode', 0.0, 0.35), st(3.0)), 0.002, 0.08, 0.20), 1600);
    add(bus, level(whoosh, 0), 0.0);
    add(bus, level(crack, -5), 0.01);
    add(bus, level(punch, -4), 0.0);
    return addRoom(bus, -18, 0.45, 0.6);
  }],
  ['JuiceFireRelease2.ogg', -22.2, () => {
    const bus = makeBus(0.36);
    const whoosh = lp(hp(shape(vari(read('fireWhoosh', 0.05, 0.7), st(5.0)), 0.004, 0.14, 0.32), 160), 7500);
    const growl = lp(hp(shape(vari(read('fireDeepGrowl', 0.0, 0.6), st(6.0)), 0.003, 0.10, 0.25), 180), 4800);
    const sizzle = hp(shape(vari(read('acidSizzle', 0.0, 0.4), st(2.0)), 0.005, 0.12, 0.26), 1400);
    add(bus, level(whoosh, 0), 0.0);
    add(bus, level(growl, -5), 0.005);
    add(bus, level(sizzle, -9), 0.02);
    return addRoom(bus, -18, 0.45, 0.6);
  }],

  // 3-4. Fire Crit / Ignite: weighty low impact + bright molten ember crackle
  ['JuiceCrit1.ogg', -20.8, () => {
    const bus = makeBus(0.42);
    const thump = lp(hp(shape(vari(read('niLowTaiko1', 0.0, 0.5), st(1.5)), 0.002, 0.14, 0.34), 45), 650);
    const blast = lp(hp(shape(vari(read('magicExplode', 0.0, 0.5), st(1.0)), 0.002, 0.15, 0.36), 110), 6500);
    const spark = hp(shape(vari(read('fireBallCrackle', 0.08, 0.5), st(6.0)), 0.002, 0.12, 0.30), 900);
    const ring = lp(hp(shape(vari(read('niFingerCym', 0.0, 0.5), st(2.0)), 0.004, 0.10, 0.32), 1200), 7000);
    add(bus, level(thump, 0), 0.0);
    add(bus, level(blast, -2), 0.0);
    add(bus, level(spark, -4), 0.015);
    add(bus, level(ring, -11), 0.01);
    return addRoom(bus, -15, 0.55, 0.55);
  }],
  ['JuiceCrit2.ogg', -21.0, () => {
    const bus = makeBus(0.44);
    const thump = lp(hp(shape(vari(read('niLowTaiko2', 0.0, 0.55), st(2.5)), 0.002, 0.15, 0.36), 45), 700);
    const fire = lp(hp(shape(vari(read('fireDeepGrowl', 0.02, 0.6), st(4.0)), 0.002, 0.14, 0.34), 120), 6200);
    const crack = hp(shape(vari(read('torchWhoosh', 0.04, 0.5), st(5.5)), 0.002, 0.10, 0.28), 600);
    const shimmer = lp(hp(shape(vari(read('bellUi', 0.0, 0.45), st(5.0)), 0.005, 0.12, 0.35), 1100), 6500);
    add(bus, level(thump, 0), 0.0);
    add(bus, level(fire, -2), 0.0);
    add(bus, level(crack, -5), 0.012);
    add(bus, level(shimmer, -12), 0.015);
    return addRoom(bus, -15, 0.55, 0.55);
  }],

  // 5. Clearcasting (Arcane Concentration): crystalline rising arcane chime (D -> A shimmer)
  ['JuiceClearcast.ogg', -21.5, () => {
    const bus = makeBus(0.56);
    const note1 = lp(hp(shape(vari(read('niCelestaD3', 0.0, 0.6), st(12.0)), 0.003, 0.20, 0.44), 350), 8200);
    const note2 = lp(hp(shape(vari(read('niCelestaAb3', 0.0, 0.6), st(13.0)), 0.003, 0.22, 0.46), 450), 8800);
    const crystal = lp(hp(shape(vari(read('crystalAccent', 0.0, 0.55), st(2.0)), 0.005, 0.18, 0.42), 700), 8000);
    const aura = lp(hp(shape(vari(read('iceBuffPos', 0.05, 0.6), st(4.0)), 0.02, 0.22, 0.48), 500), 7000);
    add(bus, level(note1, -1), 0.0);
    add(bus, level(note2, 0), 0.065);
    add(bus, level(crystal, -6), 0.02);
    add(bus, level(aura, -9), 0.0);
    return addRoom(bus, -13, 0.68, 0.45);
  }],

  // 6. Presence of Mind: crisp time-snap transient + golden-violet arcane bell
  ['JuicePom.ogg', -21.2, () => {
    const bus = makeBus(0.46);
    const snap = soften(hp(shape(vari(read('nockedSnap', 0.0, 0.25), st(4.0)), 0.001, 0.05, 0.14), 320), 9);
    const bell = lp(hp(shape(vari(read('bellUi', 0.0, 0.55), st(2.0)), 0.003, 0.18, 0.40), 400), 7500);
    const chime = lp(hp(shape(vari(read('niCelestaF3', 0.0, 0.5), st(12.0)), 0.003, 0.16, 0.38), 500), 8000);
    const air = lp(hp(shape(vari(read('airCast', 0.0, 0.4), st(5.0)), 0.004, 0.10, 0.26), 600), 6500);
    add(bus, level(snap, -1), 0.0);
    add(bus, level(bell, -2), 0.015);
    add(bus, level(chime, -4), 0.03);
    add(bus, level(air, -9), 0.0);
    return addRoom(bus, -14, 0.60, 0.50);
  }],

  // 7. Arcane Power (15s burst): deep resonant arcane surge + rising harmonic swell
  ['JuiceArcanePower.ogg', -20.5, () => {
    const bus = makeBus(0.72);
    const surge = lp(hp(shape(vari(read('arcaneDoppler', 0.05, 0.9), st(1.5)), 0.02, 0.34, 0.66), 70), 6800);
    const grow = lp(hp(shape(vari(read('chargeGrow', 0.0, 0.75), st(-1.0)), 0.015, 0.30, 0.62), 60), 5400);
    const bloom = lp(hp(shape(vari(read('magicTransform', 0.05, 0.8), st(2.0)), 0.02, 0.28, 0.64), 240), 7500);
    const lowHit = lp(hp(shape(vari(read('timpaniSonniss', 0.0, 0.7), st(-2.0)), 0.004, 0.22, 0.56), 42), 420);
    add(bus, level(lowHit, -1), 0.04);
    add(bus, level(surge, 0), 0.0);
    add(bus, level(grow, -3), 0.0);
    add(bus, level(bloom, -4), 0.08);
    return addRoom(bus, -12, 0.74, 0.45);
  }],

  // 8-9. Killing Blow: weighted resonant low thump + heroic ember-brass ring
  ['JuiceKill1.ogg', -20.5, () => {
    const bus = makeBus(0.56);
    const drum = lp(hp(shape(vari(read('timpaniSonniss', 0.0, 0.65), st(-1.0)), 0.002, 0.22, 0.50), 40), 500);
    const blast = lp(hp(shape(vari(read('distantBlast', 0.0, 0.6), st(2.0)), 0.003, 0.20, 0.46), 55), 3200);
    const ember = lp(hp(shape(vari(read('magicExplode', 0.0, 0.45), st(-1.5)), 0.003, 0.16, 0.38), 220), 6000);
    const ring = lp(hp(shape(vari(read('niFingerCym', 0.0, 0.6), st(-3.0)), 0.005, 0.20, 0.48), 700), 6500);
    add(bus, level(drum, 0), 0.0);
    add(bus, level(blast, -3), 0.0);
    add(bus, level(ember, -5), 0.015);
    add(bus, level(ring, -9), 0.02);
    return addRoom(bus, -13, 0.66, 0.50);
  }],
  ['JuiceKill2.ogg', -20.7, () => {
    const bus = makeBus(0.58);
    const taiko = lp(hp(shape(vari(read('niLowTaiko1', 0.0, 0.6), st(-2.0)), 0.002, 0.22, 0.50), 42), 550);
    const blast = lp(hp(shape(vari(read('distantBlast', 0.04, 0.6), st(0.5)), 0.003, 0.20, 0.48), 60), 3400);
    const bell = lp(hp(shape(vari(read('bellUi', 0.0, 0.6), st(-4.0)), 0.005, 0.20, 0.48), 350), 5800);
    const crack = hp(shape(vari(read('fireBallCrackle', 0.02, 0.4), st(2.0)), 0.003, 0.14, 0.32), 650);
    add(bus, level(taiko, 0), 0.0);
    add(bus, level(blast, -3), 0.0);
    add(bus, level(bell, -7), 0.02);
    add(bus, level(crack, -8), 0.01);
    return addRoom(bus, -13, 0.66, 0.50);
  }],

  // 10. Interrupt / Fizzled Cast: crisp crystalline spell shatter
  ['JuiceInterrupt.ogg', -21.5, () => {
    const bus = makeBus(0.38);
    const shat1 = lp(hp(shape(vari(read('shatterIce', 0.0, 0.45), st(2.5)), 0.001, 0.12, 0.32), 260), 8200);
    const shat2 = lp(hp(shape(vari(read('iceSmash', 0.0, 0.40), st(3.0)), 0.002, 0.10, 0.28), 320), 7500);
    const glass = lp(hp(shape(vari(read('glassCrack', 0.0, 0.35), st(1.0)), 0.001, 0.08, 0.24), 500), 8800);
    add(bus, level(shat1, 0), 0.0);
    add(bus, level(shat2, -4), 0.012);
    add(bus, level(glass, -5), 0.005);
    return addRoom(bus, -16, 0.50, 0.55);
  }],

  // 11. Low Mana (<20% in combat): soft hollow sapphire bell chime, gentle & non-nagging
  ['JuiceLowMana.ogg', -23.2, () => {
    const bus = makeBus(0.50);
    const glass = lp(hp(shape(vari(read('glassTouch', 0.0, 0.55), st(-5.0)), 0.006, 0.20, 0.44), 280), 4200);
    const bell = lp(hp(shape(vari(read('kenneyBell', 0.0, 0.55), st(-3.0)), 0.008, 0.18, 0.44), 220), 3200);
    const cel = lp(hp(shape(vari(read('niCelestaD3', 0.0, 0.55), st(-2.0)), 0.006, 0.18, 0.44), 240), 3600);
    add(bus, level(glass, -2), 0.0);
    add(bus, level(bell, -3), 0.01);
    add(bus, level(cel, -5), 0.05);
    return addRoom(bus, -12, 0.68, 0.60);
  }],
];

let totalBytes = 0;
try {
  for (const [name, target, fn] of CUES) {
    const info = masterAndEncode(fn(), name, target);
    totalBytes += info.bytes;
    console.log(
      `${info.filename.padEnd(22)} ${String(info.sec).padStart(4)}s  lu200=${String(info.lu200).padStart(5)}  I=${String(info.lufs).padStart(5)} LUFS  TP=${String(info.tp).padStart(5)} dBTP  ${(info.bytes / 1024).toFixed(1)} KB`
    );
  }
  console.log(`Total: ${(totalBytes / 1024).toFixed(1)} KB across ${CUES.length} files`);
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
