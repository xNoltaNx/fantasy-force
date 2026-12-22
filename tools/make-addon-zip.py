# Packs the committed addon as FantasyForce-<version>.zip, as the CurseForge packager does: the version filled in,
# what addon/.pkgmeta ignores left out (README.md, Media/SOURCES.md). usage: make-addon-zip.py <repo> <version>
import re, subprocess, sys, zipfile
from pathlib import Path

repo, version = Path(sys.argv[1]), sys.argv[2]
git = lambda *a: subprocess.run(['git', '-C', str(repo), *a], check=True, capture_output=True).stdout
root = 'addon/FantasyForce/'
pkgmeta = git('show', 'HEAD:addon/.pkgmeta').decode().split('ignore:', 1)[1]
ignored = {root + p.strip() for p in re.findall(r'^\s+-\s+(.+)$', pkgmeta, re.M)}
files = [f for f in git('ls-tree', '-r', '--name-only', 'HEAD', root).decode().splitlines() if f not in ignored]
out = repo / f'FantasyForce-{version}.zip'
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for f in files:
        data = git('show', 'HEAD:' + f)
        if f.endswith(('.toc', '.lua', '.xml')):
            data = data.replace(b'@project-version@', version.encode())
        z.writestr('FantasyForce/' + f[len(root):], data)

with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
    names = set(z.namelist())
    toc = z.read('FantasyForce/FantasyForce.toc').decode()
    listed = [l.strip() for l in toc.splitlines() if l.strip() and not l.startswith('#')]
    missing = [l for l in listed if 'FantasyForce/' + l.replace('\\', '/') not in names]
    media = set()
    for n in names:
        if n.endswith('.lua'):
            media |= set(re.findall(r'FantasyForce\\\\Media\\\\([A-Za-z0-9_]+(?:\.[a-z]+)?)', z.read(n).decode()))
    have = {n.split('/')[-1] for n in names if '/Media/' in n}
    lost = [m for m in media if m not in have and m + '.tga' not in have]
    left = [n for n in names if b'@project-version@' in z.read(n)]
print(out.name, out.stat().st_size, 'bytes,', len(names), 'files')
print('version line:', re.search(r'## Version:.*', toc).group(0))
print('missing from the .toc:', missing or 'none', '| media named but not packed:', lost or 'none', '| version left unfilled:', left or 'none')
print('\n'.join(sorted(names)))
