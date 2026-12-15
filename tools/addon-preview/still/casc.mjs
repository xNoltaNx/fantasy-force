// Reads files (textures, fonts) out of the installed game's local data, read only. What it returns is Blizzard's art:
// it goes in the gitignored cache, never in the repo.
//   readGame('E:/Games/World of Warcraft', ['Fonts\\FRIZQT__.TTF', ...]) -> Map(path -> Buffer), only what was found
import { openSync, readSync, closeSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { inflateSync } from 'node:zlib';

const PRODUCT = 'wowf'; // WoW Forever's product name in .build.info

export function readGame(game, paths) {
  const data = join(game, 'Data', 'data');
  const info = readFileSync(join(game, '.build.info'), 'utf8').split(/\r?\n/).filter(Boolean).map((l) => l.split('|'));
  const at = (name) => info[0].findIndex((h) => h.startsWith(name + '!'));
  const build = info.slice(1).find((r) => r[at('Product')] === PRODUCT);
  if (!build) throw new Error(`no ${PRODUCT} build in ${join(game, '.build.info')}`);
  const key = build[at('Build Key')];
  const config = readFileSync(join(game, 'Data', 'config', key.slice(0, 2), key.slice(2, 4), key), 'utf8');
  const conf = (k) => config.split(/\r?\n/).find((l) => l.startsWith(k + ' = ')).slice(k.length + 3).trim().split(' ');

  // ---- the local index: the first 9 bytes of an encoded key -> archive, offset, size
  const index = new Map();
  const newest = {};
  for (const f of readdirSync(data)) {
    const m = /^([0-9a-f]{2})([0-9a-f]{8})\.idx$/i.exec(f);
    if (m && (!newest[m[1]] || newest[m[1]] < f)) newest[m[1]] = f;
  }
  for (const f of Object.values(newest)) {
    const b = readFileSync(join(data, f));
    let p = (8 + b.readUInt32LE(0) + 0x0f) & ~0x0f;
    const size = b.readUInt32LE(p);
    p += 8;
    for (const end = p + size; p + 18 <= end; p += 18) {
      const hi = b[p + 9], lo = b.readUInt32BE(p + 10);
      index.set(b.toString('hex', p, p + 9), { arc: hi * 4 + (lo >>> 30), off: lo & 0x3fffffff, size: b.readUInt32LE(p + 14) });
    }
  }

  const fds = {};
  function encoded(ekey) {
    const e = index.get(ekey.slice(0, 18));
    if (!e) return null;
    fds[e.arc] ??= openSync(join(data, 'data.' + String(e.arc).padStart(3, '0')), 'r');
    const b = Buffer.alloc(e.size);
    readSync(fds[e.arc], b, 0, e.size, e.off);
    return b.subarray(30); // past the archive's own header
  }

  try {
    // ---- encoding: content key -> encoded key
    const enc = blte(encoded(conf('encoding')[1]));
    const ckSize = enc[3], ekSize = enc[4];
    const pageK = enc.readUInt16BE(5) * 1024, pages = enc.readUInt32BE(9), spec = enc.readUInt32BE(18);
    const first = 22 + spec + pages * 32;
    const ekeys = new Map();
    for (let i = 0; i < pages; i++) {
      let p = first + i * pageK;
      const end = p + pageK;
      while (p < end && enc[p]) {
        const n = enc[p];
        ekeys.set(enc.toString('latin1', p + 6, p + 6 + ckSize), p + 6 + ckSize);
        p += 6 + ckSize + n * ekSize;
      }
    }
    const byContent = (ck) => {
      const p = ekeys.get(ck);
      return p === undefined ? null : blte(encoded(enc.toString('hex', p, p + ekSize)));
    };

    const root = byContent(Buffer.from(conf('root')[0], 'hex').toString('latin1'));
    const found = new Map();
    for (const [name, ck] of lookUp(root, paths)) {
      const bytes = byContent(ck);
      if (bytes) found.set(name, bytes);
    }
    return found;
  } finally {
    for (const fd of Object.values(fds)) closeSync(fd);
  }
}

// an archive entry's blocks, unpacked (null: missing or encrypted)
function blte(b) {
  if (!b || b.toString('latin1', 0, 4) !== 'BLTE') return null;
  const h = b.readUInt32BE(4);
  const chunks = [];
  let p = h || 8;
  if (h) {
    const n = b.readUIntBE(9, 3);
    for (let i = 0; i < n; i++) chunks.push(b.readUInt32BE(12 + i * 24));
  } else chunks.push(b.length - 8);
  const out = [];
  for (const size of chunks) {
    const c = b.subarray(p, p + size);
    p += size;
    const mode = String.fromCharCode(c[0]);
    if (mode === 'N') out.push(c.subarray(1));
    else if (mode === 'Z') out.push(inflateSync(c.subarray(1)));
    else return null;
  }
  return Buffer.concat(out);
}

// root: a file name's hash -> content key, for the names asked for
function lookUp(b, paths) {
  const wanted = new Map(paths.map((p) => [jenkins(p), p]));
  const found = new Map();
  let p = 0, version = 0;
  if (b.toString('latin1', 0, 4) === 'TSFM') {
    const hs = b.readUInt32LE(4);
    if (hs < 100) { version = b.readUInt32LE(8); p = hs; } else p = 12;
  }
  while (p + 12 <= b.length) {
    const n = b.readUInt32LE(p);
    let flags, locale;
    if (version === 2) {
      locale = b.readUInt32LE(p + 4);
      flags = (b.readUInt32LE(p + 8) | b.readUInt32LE(p + 12) | (b[p + 16] << 17)) >>> 0;
      p += 17;
    } else { flags = b.readUInt32LE(p + 4); locale = b.readUInt32LE(p + 8); p += 12; }
    const cks = p + n * 4, names = cks + n * 16, has = !(flags & 0x10000000);
    const en = locale === 0xffffffff || (locale & 0x2); // enUS
    if (has && en) {
      for (let i = 0; i < n; i++) {
        const h = b.readUInt32LE(names + i * 8 + 4).toString(16).padStart(8, '0') + b.readUInt32LE(names + i * 8).toString(16).padStart(8, '0');
        const name = wanted.get(h);
        if (name && !found.has(name)) found.set(name, b.toString('latin1', cks + i * 16, cks + i * 16 + 16));
      }
    }
    p = names + (has ? n * 8 : 0);
  }
  return found;
}

// the game's file name hash (Bob Jenkins's lookup3)
function jenkins(str) {
  const s = Buffer.from(str.toUpperCase().replace(/\//g, '\\'), 'latin1');
  const rot = (x, k) => ((x << k) | (x >>> (32 - k))) >>> 0;
  let len = s.length, a = (0xdeadbeef + len) >>> 0, b = a, c = a, p = 0;
  const g = (i) => s[p + i] || 0;
  const w = (i) => (g(i) | (g(i + 1) << 8) | (g(i + 2) << 16) | (g(i + 3) << 24)) >>> 0;
  const u = (x) => x >>> 0;
  while (len > 12) {
    a = u(a + w(0)); b = u(b + w(4)); c = u(c + w(8));
    a = u(a - c); a = u(a ^ rot(c, 4)); c = u(c + b);
    b = u(b - a); b = u(b ^ rot(a, 6)); a = u(a + c);
    c = u(c - b); c = u(c ^ rot(b, 8)); b = u(b + a);
    a = u(a - c); a = u(a ^ rot(c, 16)); c = u(c + b);
    b = u(b - a); b = u(b ^ rot(a, 19)); a = u(a + c);
    c = u(c - b); c = u(c ^ rot(b, 4)); b = u(b + a);
    p += 12; len -= 12;
  }
  if (len > 0) {
    a = u(a + w(0)); b = u(b + w(4)); c = u(c + w(8));
    c = u(c ^ b); c = u(c - rot(b, 14));
    a = u(a ^ c); a = u(a - rot(c, 11));
    b = u(b ^ a); b = u(b - rot(a, 25));
    c = u(c ^ b); c = u(c - rot(b, 16));
    a = u(a ^ c); a = u(a - rot(c, 4));
    b = u(b ^ a); b = u(b - rot(a, 14));
    c = u(c ^ b); c = u(c - rot(b, 24));
  }
  return c.toString(16).padStart(8, '0') + b.toString(16).padStart(8, '0');
}
