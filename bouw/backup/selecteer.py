"""Kies uitsluitend een afgeronde en stabiele HA-export in een eigen invoermap."""
from pathlib import Path
import sys
import time
import subprocess

root = Path(sys.argv[1]).resolve(strict=True)
if not root.is_dir() or root == Path('/'):
    raise SystemExit('Onveilige map')
entries = [p for p in root.glob('*.tar') if not p.is_symlink() and p.is_file()]
if not entries:
    raise SystemExit('Geen HA-archief')
p = max(entries, key=lambda x:x.stat().st_mtime)
s = p.stat()
if time.time()-s.st_mtime < 300 or not s.st_size or '\n' in str(p):
    raise SystemExit('Geen afgeronde HA-export')
subprocess.run(['tar','-tf',str(p)],stdout=subprocess.DEVNULL,check=True)
if (s.st_size,s.st_mtime_ns) != (p.stat().st_size,p.stat().st_mtime_ns):
    raise SystemExit('HA-archief in bewerking')
print(p)
