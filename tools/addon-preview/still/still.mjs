// Draws the addon's window without a browser: its real Lua in the preview's pretend game (snap.mjs), drawn with
// Pillow using the installed game's own textures and fonts (draw.py), plus a contact sheet. See ../README.md.
//   node tools/addon-preview/still/still.mjs <repo or worktree> <out folder> [scene,scene... | all]
//     [--python <python with Pillow>] [--game <the game's folder>] [--cache <art folder>] [--frame <window screenshot> | --plain]
//     [--icons <folder of the game's icons as .jpg>]
//   A clip scene (scenes.mjs: a fourth entry, { frames, each }) draws name-000.png, name-001.png ... for a video; "all"
//   leaves the clips out (name them to draw them).
import { readFileSync, writeFileSync, mkdirSync, existsSync, copyFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { parseArgs } from 'node:util';
import { SCENES } from './scenes.mjs';
import { snapScenes } from './snap.mjs';
import { readGame } from './casc.mjs';

const { values: opt, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    python: { type: 'string', default: 'E:/Proofer/Proofer/backend/.venv/Scripts/python.exe' },
    game: { type: 'string', default: 'E:/Games/World of Warcraft' },
    cache: { type: 'string' },
    icons: { type: 'string' },
    frame: { type: 'string' },
    plain: { type: 'boolean', default: false },
  },
});
const [rootArg, outArg, only = 'all'] = positionals;
if (!rootArg || !outArg) {
  console.error('usage: node still.mjs <repo or worktree> <out folder> [scene,scene... | all] [--python p] [--game dir] [--cache dir] [--frame png | --plain]');
  process.exit(2);
}
const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(rootArg), out = resolve(outArg);
const names = only === 'all' ? Object.keys(SCENES).filter((n) => !SCENES[n][3]) : only.split(',');
const unknown = names.filter((n) => !SCENES[n]);
if (unknown.length) {
  console.error(`no such scene: ${unknown.join(', ')}\nscenes: ${Object.keys(SCENES).join(', ')}`);
  process.exit(2);
}
mkdirSync(out, { recursive: true });

// The game's art is kept in node_modules (gitignored), shared by the repo's worktrees.
const modules = resolve(dirname(createRequire(import.meta.url).resolve('fengari')), '..', '..');
const cache = resolve(opt.cache ?? join(modules, '.cache', 'addon-preview-still'));
const gameCache = join(cache, 'game');
mkdirSync(gameCache, { recursive: true });
const cached = (path) => join(gameCache, ...path.toLowerCase().split('\\'));

// Reads from the game what isn't cached yet. Returns what still isn't there.
function fetchArt(paths) {
  const want = paths.filter((p) => !existsSync(cached(p)));
  if (!want.length) return [];
  try {
    for (const [path, bytes] of readGame(opt.game, want)) {
      mkdirSync(dirname(cached(path)), { recursive: true });
      writeFileSync(cached(path), bytes);
    }
  } catch (e) {
    console.log(`couldn't read the game at ${opt.game}: ${e.message}`);
  }
  return want.filter((p) => !existsSync(cached(p)));
}

function python(script, ...args) {
  const r = spawnSync(opt.python, ['-B', '-W', 'ignore', join(here, script), ...args], { stdio: 'inherit' });
  if (r.error) throw new Error(`couldn't run ${opt.python} (${r.error.message}): name a Python that has Pillow with --python`);
  if (r.status !== 0) process.exit(r.status ?? 1);
}

// ---- the fonts first: the pretend game measures its text with their widths
const FONTS = ['Fonts\\FRIZQT__.TTF', 'Fonts\\ARIALN.TTF', 'Fonts\\MORPHEUS.TTF'];
const noFonts = fetchArt(FONTS);
const widthsFile = join(cache, noFonts.length ? 'widths-standin.json' : 'widths.json');
const measured = noFonts.length || !existsSync(widthsFile) ? {} : JSON.parse(readFileSync(widthsFile, 'utf8'));
if (!measured.morpheus || !measured.media) python('widths.py', gameCache, widthsFile, join(root, 'addon', 'FantasyForce', 'Media'));
const results = snapScenes(root, names, JSON.parse(readFileSync(widthsFile, 'utf8')), out);
let bad = 0;
const told = new Set(); // a clip's errors once, not once a frame
for (const { name, errors, clip } of results) {
  const scene = clip ? name.replace(/-\d+$/, '') : name;
  if (errors.length && !told.has(scene)) { told.add(scene); bad++; console.log(scene, 'ERRORS:\n' + errors.slice(0, 4).join('\n---\n')); }
}

// ---- the textures the snapshots name, and those draw.py's stand-ins for the game's templates use
const TEMPLATES = ['Buttons\\UI-RadioButton', 'Buttons\\UI-Panel-MinimizeButton-Up', 'Buttons\\UI-Quickslot2', 'Tooltips\\UI-Tooltip-Border',
  'FrameGeneral\\UI-Background-Marble', 'Buttons\\UI-Panel-Button-Up', 'Buttons\\UI-Panel-Button-Disabled', 'Buttons\\UI-CheckBox-Up',
  'Buttons\\UI-CheckBox-Check', 'Common\\UI-Searchbox-Icon', 'Buttons\\UI-SliderBar-Border'].map((p) => 'Interface\\' + p);
const art = new Map(); // lower-case path -> path
const add = (p) => {
  const path = p.replace(/\//g, '\\').replace(/\.(blp|tga)$/i, '');
  const low = path.toLowerCase();
  // not the addon's own media, plain white, or the preview's portrait ring
  if (!low.startsWith('interface\\') || low.startsWith('interface\\addons\\') || /white8x8|previewportraitring/.test(low)) return;
  art.set(low, path + '.blp');
};
TEMPLATES.forEach(add);
for (const { snap } of results) {
  for (const n of snap.nodes) {
    if (typeof n.tex === 'string') add(n.tex);
    for (const m of String(n.text ?? '').matchAll(/\|T([^:|]+)/g)) add(m[1]);
  }
}
const missing = [...noFonts, ...fetchArt([...art.values()])];
if (missing.length) {
  console.log(`\n${missing.length} game files are missing, so plain stand-ins are drawn. To fix, put them here:`);
  for (const p of missing) console.log(`  ${cached(p)}   (the game's ${p})`);
  console.log('');
}

// ---- the window round each tab: a real screenshot of it, if there is one (never in git: it's the game's art)
const SEED = 'E:/Proofer/Scratch/fantasy-force/2026-12-14-readability/director-tithe-tab.png';
const kept = join(cache, 'window.png');
if (!existsSync(kept) && existsSync(SEED)) copyFileSync(SEED, kept);
const frame = opt.plain ? null : opt.frame ? resolve(opt.frame) : existsSync(kept) ? kept : null;
if (!opt.plain && !frame) console.log(`no window screenshot at ${kept}: the window's own frame is drawn plain`);

const icons = resolve(opt.icons ?? join(modules, '.cache', 'addon-preview-icons'));
const flags = ['--art', gameCache, '--media', join(root, 'addon', 'FantasyForce', 'Media'), '--icons', icons];
const drawn = results.map((r) => r.name);
python('draw.py', out, drawn.join(','), ...flags, ...(frame ? ['--frame', frame] : []));
const stills = results.filter((r) => !r.clip).map((r) => r.name); // a clip's frames stay out of the contact sheet
if (stills.length) python('sheet.py', join(out, 'sheet.png'), '4', '600', ...stills.map((n) => join(out, `${n}.png`)));
console.log(`${names.length} scenes (${drawn.length} pictures), ${bad} with errors`);
process.exitCode = bad ? 1 : 0;
