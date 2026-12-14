// Cuts the goat bleats from a public-domain recording and writes them as OGG Vorbis: mono, about a second, the
// farm's background tone notched out, faded at both ends and peak-normalized to -1 dB. Nothing is played: ffmpeg
// renders them offline. The source and its licence are in addon/FantasyForce/Media/SOURCES.md.
//   node tools/make-goat-bleat.mjs <herd.ogg> <pick>          writes addon/FantasyForce/Media/Goat.ogg (pick: a, b, c)
//   node tools/make-goat-bleat.mjs <herd.ogg> --all <dir>     writes <dir>/bleat-a.ogg, -b and -c to choose from
import { spawnSync } from 'node:child_process';
import { mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const media = join(root, 'addon', 'FantasyForce', 'Media');

// where each bleat is in the recording, in seconds: [start, length]
const CUTS = { a: [13.47, 1.02], b: [39.18, 1.08], c: [24.46, 1.0] };

// the low rumble off, the steady ~575 Hz tone behind the goats notched out, the hiss turned down
const CLEAN = 'highpass=f=180,bandreject=f=575:width_type=h:w=60,bandreject=f=575:width_type=h:w=60,afftdn=nr=14:nf=-42';

function ffmpeg(args) {
  const run = spawnSync('ffmpeg', ['-hide_banner', '-nostdin', '-y', ...args], { encoding: 'utf8', windowsHide: true });
  if (run.status !== 0) throw new Error(run.stderr || String(run.error));
  return run.stderr;
}

function bleat(source, pick, out) {
  const [start, length] = CUTS[pick];
  const input = ['-ss', String(start), '-t', String(length), '-i', source];
  const shape = `${CLEAN},afade=t=in:d=0.03,afade=t=out:st=${(length - 0.12).toFixed(2)}:d=0.12`;
  // measured first, then turned up so its loudest point is 1 dB under full
  const found = ffmpeg([...input, '-ac', '1', '-af', `${shape},volumedetect`, '-f', 'null', '-']).match(/max_volume: (-?[\d.]+) dB/);
  if (!found) throw new Error('no level measured');
  const gain = (-1 - Number(found[1])).toFixed(1);
  // bitexact and no tags: the same input gives the same bytes
  ffmpeg([...input, '-ac', '1', '-ar', '44100', '-af', `${shape},volume=${gain}dB`, '-map_metadata', '-1',
    '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '5', out]);
  console.log('wrote', out, `(gain ${gain} dB)`);
}

const [source, pick, dir] = process.argv.slice(2);
if (source && pick === '--all' && dir) {
  mkdirSync(dir, { recursive: true });
  for (const k of Object.keys(CUTS)) bleat(source, k, join(dir, `bleat-${k}.ogg`));
} else if (source && CUTS[pick]) {
  bleat(source, pick, join(media, 'Goat.ogg'));
} else {
  console.error('usage: node tools/make-goat-bleat.mjs <herd.ogg> <a|b|c>  or  <herd.ogg> --all <dir>');
  process.exit(1);
}
