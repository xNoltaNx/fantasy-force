// The voice wizard's cue map (tools/rp-wizard-cues.mjs, rendered by make-rp-sound.mjs) against the wizard it plays in
// (RpWizard.lua) and the files the addon ships (Media/RpWiz*.ogg): the Director's Notes of 17 Dec on direction C, the
// note writing 2.5 times longer and the result's choir a bit quieter.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { QUILL, QUILL_LEN, WIZARD, wizardBeats } from './rp-wizard-cues.mjs';

const media = join(dirname(fileURLToPath(import.meta.url)), '..', 'addon', 'FantasyForce', 'Media');

// An OGG Vorbis file's length in seconds: its last page's granule position over the rate in its first header.
function oggSeconds(file) {
  const b = readFileSync(file);
  const rate = b.readUInt32LE(b.indexOf('vorbis', 0, 'latin1') + 6 + 4 + 1);
  const last = b.lastIndexOf('OggS', b.length, 'latin1');
  return Number(b.readBigUInt64LE(last + 6)) / rate;
}

describe('the voice so far: a quill writing the whole line', () => {
  const beats = wizardBeats();
  it('writes for the line write-in time, 2.5 times the 0.49 s it was heard, with its tail after', () => {
    expect(beats.write).toBeGreaterThanOrEqual(1.05);
    expect(beats.write).toBeLessThanOrEqual(1.25);
    expect(WIZARD.soFar.len).toBeGreaterThanOrEqual(beats.write + 0.3); // its hall's tail fades after the pen lifts
  });
  it('keeps its three takes and its level', () => {
    expect(WIZARD.soFar.takes).toBe(3);
    expect(WIZARD.soFar.level).toBe(-34);
    expect(QUILL).toHaveLength(3);
  });
  it('each take is the recording itself, read in pieces, from the first frame to the pen lifting with the line', () => {
    for (const take of QUILL) {
      expect(take[0][2]).toBe(0); // its first stroke on the line's first frame
      let end = 0;
      for (const [from, to, at] of take) {
        expect(from).toBeGreaterThanOrEqual(0);
        expect(to).toBeLessThanOrEqual(QUILL_LEN);
        expect(to).toBeGreaterThan(from);
        expect(at).toBeGreaterThanOrEqual(end); // played as recorded, one piece after another
        end = at + (to - from);
      }
      expect(Math.abs(end - beats.write)).toBeLessThanOrEqual(0.02);
    }
  });
  it('ships at that length', () => {
    for (const n of [1, 2, 3]) {
      expect(oggSeconds(join(media, `RpWizSoFar${n}.ogg`))).toBeCloseTo(WIZARD.soFar.len, 1);
    }
  });
});

describe('the result: the choir a bit quieter, as weighty and wide', () => {
  it('sits 2.5 dB under the -18 it was, its length, hall and eq as they were', () => {
    expect(WIZARD.result.level).toBe(-20.5);
    expect(WIZARD.result.len).toBe(4.2);
    expect(WIZARD.result.hall).toEqual([0.82, 0.32]);
    expect(WIZARD.result.eq).toEqual([[220, 0.9, 3], [550, 1, -2]]);
    expect(oggSeconds(join(media, 'RpWizResult.ogg'))).toBeCloseTo(4.2, 1);
  });
  it('blooms as the voice name lands on its banner', () => {
    expect(wizardBeats().bloom).toBe(0.33);
  });
  it('leaves every other cue as it was', () => {
    const levels = Object.fromEntries(Object.entries(WIZARD).map(([k, c]) => [k, c.level]));
    expect(levels).toEqual({ welcome: -24, begin: -29.5, pick: -31.5, soFar: -34, result: -20.5, keep: -26, again: -32 });
  });
});
