// The still renderer's scenes still run against the addon (no game or Python needed: text is measured with flat
// widths). One scene a tab and a panel of its own, to keep the suite quick; still.mjs names errors in any scene.
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { expect, test } from 'vitest';
import { snapScenes } from './snap.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..', '..');
const NAMES = ['bank', 'guild-bank', 'guild-bank-vault', 'guild-bank-filtered', 'crafts', 'guild', 'tithe', 'marked', 'site', 'options', 'chronicle', 'rp-hover', 'rp-pictures', 'trade-ledger-drawer', 'trade-ledger', 'trade-ledger-main'];

test('a scene of each tab opens without a Lua error and shows something', () => {
  const results = snapScenes(root, NAMES, { friz: {}, chat: {} });
  expect(results.filter((r) => r.errors.length).map((r) => `${r.name}: ${r.errors[0]}`)).toEqual([]);
  expect(results.filter((r) => !r.snap.nodes.length).map((r) => r.name)).toEqual([]);
}, 60000);
