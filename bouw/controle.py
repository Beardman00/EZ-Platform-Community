"""Offline rookproef op een computer met Python 3.10+."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

base = Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as t:
    dst = Path(t)/'controle'
    cmd = [sys.executable,'-B',str(base/'maak.py'),'--proef',str(base/'voorbeeld.json'),str(dst)]
    subprocess.run(cmd, check=True)
    if not subprocess.run(cmd, capture_output=True).returncode:
        raise SystemExit('Overschrijven toegestaan')
    for f in dst.rglob('*'):
        if f.is_file() and f.suffix not in ['.py','.js'] and '__NAAM__' in f.read_text():
            raise SystemExit('Onvervangen naam')
    for name in ['compose.yaml','Caddyfile','ha/melding.yaml','extern/server.py','ververs.py','www/status.json']:
        if not (dst/name).is_file():
            raise SystemExit(name)
    if 'https://thuis.home.arpa:18443/' not in (dst/'www/index.html').read_text():
        raise SystemExit('Verkeerde HA-link')
    if '18443' in (dst/'extern/index.html').read_text():
        raise SystemExit('Onverwachte HA-link')
    subprocess.run([sys.executable,'-B',str(dst/'meet.py'),'--www',str(dst/'www')],check=True)
    if json.loads((dst/'www/status.json').read_text())['ha'] is not None:
        raise SystemExit('Onbekend verwacht')
    for f in dst.rglob('*.py'):
        compile(f.read_text(),str(f),'exec')
    print('Offline rookproef geslaagd')
