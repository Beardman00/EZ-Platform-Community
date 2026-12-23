"""Publiceer alleen eenvoudige statussen. Uitvoeren vanuit de gegenereerde map."""
import argparse
import json
import os
from pathlib import Path
import shutil
import tempfile
import time
from ha.statuspagina import pagina
import meet

root = Path(__file__).resolve().parent


def schrijf(name, data):
    with tempfile.NamedTemporaryFile(dir='metingen', delete=False, mode='w') as f:
        f.write(data)
        temp = Path(f.name)
    temp.chmod(0o644)
    temp.replace(root/'metingen'/name)


def ticks():
    cpu = list(map(int, Path('/proc/stat').read_text().splitlines()[0].split()[1:9]))
    return sum(cpu), sum(cpu[3:5])


def metrics():
    total, idle = ticks()
    time.sleep(1)
    now, rest = ticks()
    ram = {s.split(':')[0]: int(s.split()[1]) for s in Path('/proc/meminfo').read_text().splitlines()}
    try:
        stamp = int(Path('backup.at').read_text().strip())
        backup = time.strftime('%Y-%m-%d %H:%M', time.localtime(stamp)) if 0 < stamp <= time.time() else 'Onbekend'
    except (OSError, ValueError, OverflowError):
        backup = 'Onbekend'
    return dict(cpu=f'{100*(1-(rest-idle)/max(1,now-total)):.0f}%',
                ram=f"{100*(1-ram['MemAvailable']/ram['MemTotal']):.0f}%",
                disk=f"{shutil.disk_usage('data').free/2**30:.1f} GiB vrij",
                tijd=time.strftime('%Y-%m-%d %H:%M'), backup=backup)


if __name__ == '__main__':
    os.chdir(root)
    parser = argparse.ArgumentParser()
    parser.add_argument('--kuma', action='store_true')
    args = parser.parse_args()
    if Path('ALLEEN-PROEF').exists():
        raise SystemExit('Dit is een offline proefmap')
    d = json.loads(Path('locatie.json').read_text())
    if args.kuma:
        schrijf('ez-kuma.html', pagina())
    else:
        name = d['NAAM']
        status = dict(at=int(time.time()), dns=meet.dns(name,d['HOST']),
                      platform=meet.page(f"https://{name}:{d['WEB']}/", b'<title>EZ Thuis</title>'),
                      ha=meet.page(f"https://{name}:{d['HAWEB']}/", b'<title>Home Assistant</title>'))
        meet.publish(root/'www', status)
        schrijf('metrics.json', json.dumps(metrics()))
