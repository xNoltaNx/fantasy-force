// The voice wizard's cues: what make-rp-sound.mjs renders for each (WIZARD), the quill's takes (QUILL), and the
// wizard's beats they're laid on, read from RpWizard.lua so the two can't drift (wizardBeats). No sound is made here:
// rp-wizard-cues.test.mjs checks the map against the wizard and the files the addon ships.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const addon = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce');

// The wizard's beats, in seconds:
// - the welcome's, from its open (its WEL table and its seven voices): the crest's arrival (crestAt + crestT), each voice
//   landing in its slot (facesAt, one each faceSpread, each flipping in over flipT), the red button coming in (goAt);
//   rp-welcome.test.lua checks the welcome draws each on these times;
// - write: the voice so far's line written in (Wz.WRITE_T), from the frame it first draws, as its quill is heard;
// - bloom: the result's banner unfurled (Wz.BANNER_T), from the frame its portrait first draws: its choir and drum land
//   with the voice's name.
export function wizardBeats() {
  const src = readFileSync(join(addon, 'RpWizard.lua'), 'utf8');
  const wel = /\nlocal WEL = \{([\s\S]*?)\n\}/.exec(src);
  if (!wel) throw new Error('RpWizard.lua has no WEL table');
  const num = (k) => {
    const m = new RegExp(`\\b${k} = ([\\d.]+)`).exec(wel[1]);
    if (!m) throw new Error(`RpWizard.lua's WEL has no ${k}`);
    return Number(m[1]);
  };
  const wz = (k) => {
    const m = new RegExp(`\\nWz\\.${k} = ([\\d.]+)`).exec(src);
    if (!m) throw new Error(`RpWizard.lua has no Wz.${k}`);
    return Number(m[1]);
  };
  const voices = /\nV\.VOICES = \{([\s\S]*?)\n\}/.exec(readFileSync(join(addon, 'RpVoices.lua'), 'utf8'))[1].match(/\{ key = /g).length;
  const faces = Array.from({ length: voices }, (_, i) => num('facesAt') + i * num('faceSpread') + num('flipT'));
  return { crest: num('crestAt') + num('crestT'), faces, go: num('goAt'), write: wz('WRITE_T'), bloom: wz('BANNER_T') };
}

// The voice so far's quill (the Director, 17 Dec: "let's make the note writing sound like 2.5x longer"): a fountain pen
// writing (quill.wav, Sonniss' SoundBits handwriting, QUILL_LEN s long), never stretched: each take plays pieces of the
// recording as it was written, [from, to, at] (seconds in the recording, and where the piece starts in the take), its
// first stroke on the line's first frame and its last lifting as the line is written in (wizardBeats().write).
// The recording's words: 0.06-0.20, 0.25-0.40, 0.41-0.55, 0.56-0.67, 0.67-0.77, 0.77-0.85, 0.86-1.15 and, after a
// pause, 1.21-1.36. Take 1 is the line as written; take 2 from its second word, its last word after; take 3 from its
// third word, its first and last words after. Each read from just before its stroke speaks (take 2's word touches
// down softly: read from 0.245 it was heard 34 ms after the line drew, from 0.262 on its frame).
export const QUILL_LEN = 1.39;
export const QUILL = [
  [[0.062, 1.162, 0]],
  [[0.262, 1.155, 0], [1.2, 1.37, 0.93]],
  [[0.41, 1.155, 0], [0.062, 0.205, 0.765], [1.2, 1.37, 0.93]],
];

// Each cue: file (RpWiz<Cue>, a bag's takes numbered), takes (a bag's; rare: one more, the rare one), spread (a bag
// take's pitch, either side, in semitones), level (its loudest 200 ms as heard, K-weighted, per speaker: the button's
// open is -29.5), len (its tail let ring and faded out over its last quarter), hall (the stone hall: its size and how
// much of it) and top (the low-pass it ends under); music (its music against its foley: gain dB and eq, peaking filters
// [Hz, Q, dB]), eq (the whole cue's) and tame (its peaks held that many dB down before it's levelled).
// Levels: the result -20.5, 2.5 dB under the -18 the Director heard (17 Dec: "make the final ahhhhh reveal SFX a bit
// quieter"; turned down whole, its weight and width as they were), 5.2 under the game's quest complete as heard (-15.3)
// and 6.7 under its level-up (-13.8); the welcome -24 and Keep -26; Find my voice as the button's open, -29.5; a pick
// -31.5; Try again -32; the voice so far barely there, -34.
// From the critic's pass (17 Dec): a pick's music 5 dB up on its card (the card hid which direction it was) and its
// card's slap held 4 dB down (its crest was 19-24 dB, the game's own paper 14-18); Keep's music lifted 4 dB at
// 300-1500 Hz (its middle sat level with the game's music); the result's body lifted 3 dB at 220 Hz and its choir's
// 550 Hz 2 dB down (its 177-354 Hz octave sat 6-7 dB under the next: hollow).
// The voice so far: 1.5 s, its pen lifting at the line's write-in time (1.1 s) and its hall faded after.
export const WIZARD = {
  welcome: { file: 'RpWizWelcome', level: -24, len: 4.6, hall: [0.8, 0.3], top: 8000 },
  begin: { file: 'RpWizBegin', level: -29.5, len: 1.3, hall: [0.6, 0.22], top: 7000 },
  pick: { file: 'RpWizPick', takes: 4, rare: true, spread: 0.1, level: -31.5, len: 1.0, hall: [0.5, 0.2], top: 7000,
    music: { gain: 5 }, tame: 4 },
  soFar: { file: 'RpWizSoFar', takes: 3, spread: 0.35, level: -34, len: 1.5, hall: [0.45, 0.12], top: 7000 },
  result: { file: 'RpWizResult', level: -20.5, len: 4.2, hall: [0.82, 0.32], top: 8000, eq: [[220, 0.9, 3], [550, 1, -2]] },
  keep: { file: 'RpWizKeep', level: -26, len: 2.2, hall: [0.75, 0.26], top: 7000, music: { eq: [[670, 0.5, 4]] } },
  again: { file: 'RpWizAgain', level: -32, len: 1.2, hall: [0.6, 0.2], top: 7000 },
};
