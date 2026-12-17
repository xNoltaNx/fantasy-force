// The voice wizard's pictures (RpWizard.lua): a painting for each of the 16 cards and a portrait for each of the seven
// voices, 256x256, and the welcome's painting, 1024x512; 24-bit TGA (what the game reads; power of two), rows
// bottom-up as the addon's other TGAs:
//   addon/FantasyForce/Media/RpCard<Key>.tga    the cards (cut 3:4, squeezed square; the wizard shows them 3:4)
//   addon/FantasyForce/Media/RpVoice<Name>.tga  the portraits (cut square)
//   addon/FantasyForce/Media/RpWelcome.tga      the welcome's painting (cut 16:9, squeezed to 2:1; shown 16:9)
//   node tools/make-rp-wizard-art.mjs                 stand-ins: a dusk gradient and a soft glow in each card's own
//                                                     colour, until the paintings are made
//   node tools/make-rp-wizard-art.mjs --from <dir>    the paintings: <dir>/cards/<Key>.png, <dir>/voices/<Name>.png and
//                                                     <dir>/welcome/Welcome.png (any size and shape: ffmpeg cuts the
//                                                     middle to the shape the wizard shows, then scales it), each
//                                                     written over its stand-in; a missing one is kept as it is
//   add --preview <dir> to either for <dir>/rp-wizard-art.png: every picture on one sheet
// The paintings' prompts and their shared style line are in Media/SOURCES.md.
import { execFileSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { paint, png, writeFile } from './icon-kit.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');
const N = 256;

export const CARDS = ['Charge', 'Hold', 'Unseen', 'Spirits', 'Tale', 'Meal', 'Flames', 'Coin', 'Faith', 'Friends', 'Secrets',
  'Scars', 'Laugh', 'Stand', 'Bargain', 'Walk'];
export const VOICES = ['Honorable', 'Boisterous', 'Mystic', 'Spiritual', 'Cunning', 'Grim', 'Jovial'];
// each stand-in portrait's hue and grain: the first six as they were made (sixty apart), Spiritual a warm gold of its own
const VOICE_HUES = { Honorable: 18, Boisterous: 78, Mystic: 138, Cunning: 198, Grim: 258, Jovial: 318, Spiritual: 44 };
const VOICE_GRAIN = { Honorable: 0, Boisterous: 1, Mystic: 2, Cunning: 3, Grim: 4, Jovial: 5, Spiritual: 6 };

// 24-bit TGA from straight RGBA (or RGB) rows top-down.
function tga24(px, w, h, stride = 4) {
  const out = Buffer.alloc(w * h * 3);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const from = (y * w + x) * stride, to = ((h - 1 - y) * w + x) * 3;
      out[to] = px[from + 2]; out[to + 1] = px[from + 1]; out[to + 2] = px[from];
    }
  }
  const header = Buffer.alloc(18);
  header[2] = 2; // uncompressed true colour
  header.writeUInt16LE(w, 12);
  header.writeUInt16LE(h, 14);
  header[16] = 24;
  header[17] = 0; // no alpha, bottom-left origin
  return Buffer.concat([header, out]);
}

const clamp01 = (v) => Math.max(0, Math.min(1, v));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const hsl = (h, s, l) => {
  const k = (n) => (n + h / 30) % 12, a = s * Math.min(l, 1 - l);
  return [0, 8, 4].map((n) => l - a * Math.max(-1, Math.min(k(n) - 3, 9 - k(n), 1)));
};
// a little grain so a flat stand-in still reads as painted
const grain = (x, y, seed) => { const s = Math.sin(x * 12.9898 + y * 78.233 + seed * 37.7) * 43758.5453; return s - Math.floor(s); };

// A stand-in: dusk in the picture's own hue, a warm glow low in the middle, dark edges. hue: a card's comes from its
// place among the cards; a portrait's is VOICE_HUES'.
function standIn(i, total, portrait, hue = (i * 360) / total + 18) {
  const top = hsl(hue, 0.35, 0.12), mid = hsl(hue, 0.45, 0.32), glow = hsl((hue + 30) % 360, 0.75, 0.62);
  return (nx, ny, px, py) => {
    let c = mix(top, mid, clamp01(ny * 1.2));
    const gx = nx - 0.5, gy = ny - (portrait ? 0.45 : 0.62);
    c = mix(c, glow, clamp01(1 - Math.hypot(gx * 1.6, gy * 1.9) * 2.2) * 0.8);
    const edge = clamp01(Math.hypot(nx - 0.5, ny - 0.5) * 1.6 - 0.35);
    c = mix(c, [0.02, 0.015, 0.01], edge * 0.8);
    const g = (grain(Math.floor(px), Math.floor(py), i) - 0.5) * 0.05;
    return [clamp01(c[0] + g), clamp01(c[1] + g), clamp01(c[2] + g), 1];
  };
}

const at = (flag) => { const i = process.argv.indexOf(flag); return i > 0 ? process.argv[i + 1] : null; };
const from = at('--from');
// The welcome's painting is the one that isn't N x N: the whole 16:9 painting squeezed to 1024x512 (power of two; the
// wizard knows its shape and shows a 2.48:1 part of it).
const WELCOME = { w: 1024, h: 512, aw: 16, ah: 9 };
const all = [...CARDS.map((k) => ['cards', k, 'RpCard' + k]), ...VOICES.map((k) => ['voices', k, 'RpVoice' + k]),
  ['welcome', 'Welcome', 'RpWelcome']];
const sheet = [];
all.forEach(([group, key, file], i) => {
  let rgba;
  const welcome = group === 'welcome';
  const [w, h] = welcome ? [WELCOME.w, WELCOME.h] : [N, N];
  if (from) {
    const src = join(from, group, key + '.png');
    if (!existsSync(src)) { console.log('no painting yet, kept as it is:', src); return; }
    // the middle cut to the wizard's shape (a card 3:4, a portrait square, the welcome 16:9), then squeezed to w x h
    const [aw, ah] = group === 'cards' ? [3, 4] : welcome ? [WELCOME.aw, WELCOME.ah] : [1, 1];
    const cut = `crop='min(iw,ih*${aw}/${ah})':'min(ih,iw*${ah}/${aw})'`;
    const rgb = execFileSync('ffmpeg', ['-v', 'error', '-i', src, '-vf', `${cut},scale=${w}:${h}:flags=lanczos`, '-frames:v', '1',
      '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], { maxBuffer: 64 << 20 });
    if (rgb.length !== w * h * 3) throw new Error(`${src}: ffmpeg gave ${rgb.length} bytes`);
    rgba = Buffer.alloc(w * h * 4);
    for (let p = 0; p < w * h; p++) { rgb.copy(rgba, p * 4, p * 3, p * 3 + 3); rgba[p * 4 + 3] = 255; }
  } else {
    const isVoice = group === 'voices';
    rgba = paint(w, h, welcome ? standIn(0, 1, false, 28) : isVoice ? standIn(VOICE_GRAIN[key], 1, true, VOICE_HUES[key])
      : standIn(i, CARDS.length, false), 1);
  }
  writeFile(join(media, file + '.tga'), tga24(rgba, w, h));
  if (!welcome) sheet.push(rgba);
});

const preview = at('--preview');
if (preview && sheet.length) {
  const cols = 8, rows = Math.ceil(sheet.length / cols), W = cols * N, H = rows * N;
  const px = Buffer.alloc(W * H * 4);
  sheet.forEach((s, i) => {
    const ox = (i % cols) * N, oy = Math.floor(i / cols) * N;
    for (let y = 0; y < N; y++) s.copy(px, ((oy + y) * W + ox) * 4, y * N * 4, (y + 1) * N * 4);
  });
  writeFile(join(preview, 'rp-wizard-art.png'), png(W, H, px));
}
