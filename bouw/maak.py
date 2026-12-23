"""Maak een nieuwe werkmap. Geen installatie, geen netwerkverkeer."""
import argparse
import ipaddress as ip
import json
from pathlib import Path
import re
import shutil

src = Path(__file__).resolve().parent
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('config', type=Path)
p.add_argument('doel', type=Path)
p.add_argument('--proef', action='store_true')
a = p.parse_args()
out = a.doel.resolve()
d = json.loads(a.config.read_text())
example = json.loads((src/'voorbeeld.json').read_text())


def eis(ok, why):
    if not ok:
        raise SystemExit(why)


eis(set(d) == set(example), 'Neem precies de velden uit voorbeeld.json over')
net = ip.IPv4Network(d['LAN'])
ips = [ip.IPv4Address(d[k]) for k in ('HOST','HA')]
private = ['10.0.0.0/8','172.16.0.0/12','192.168.0.0/16']
eis((a.proef and d == example) or (not a.proef and any(net.subnet_of(ip.ip_network(x)) for x in private)), 'Gebruik eigen privé-LAN of --proef met voorbeeld.json')
eis(ips[0] != ips[1] and all(x in net and x not in (net.network_address,net.broadcast_address) for x in ips), 'Kies twee aparte hosts binnen dit LAN')
eis(re.fullmatch(r'[a-z][a-z0-9-]{0,40}[.]home[.]arpa', d['NAAM']), 'Gebruik een eenvoudige naam onder home.arpa')
eis(re.fullmatch('notify[.]mobile_app_[a-z0-9_]+',d['MELDER']) and (a.proef or d['MELDER'] != example['MELDER']), 'Vul de eigen meldactie in')
ports = [d[k] for k in ('WEB','HAWEB','SCRAPE')]
eis(len(set(ports)) == 3 and all(type(v) is int and (1024 <= v <= 65535 or (v == 443 and v == d["WEB"])) and v not in (8080,8123,9443,3080,3001,8787) for v in ports), 'Kies drie vrije hoge poorten of WEB 443')
eis(all(type(d[k]) is int and 0 < d[k] < 2**31 for k in ('UID','GID')), 'Gebruik een niet-root UID en GID')
eis(not out.exists() and not out.is_symlink() and src not in out.parents, 'Gebruik een nieuwe map buiten bouw')
out.mkdir(mode=0o700)
for directory in ['data','geheim','metingen','homepage','extern','ha']:
    (out/directory).mkdir()
for directory in ['caddy','config','kuma','portainer','db']:
    (out/'data'/directory).mkdir(mode=0o700)
for file in [src/'Caddyfile.in',src/'compose.yaml.in',*src.glob('homepage/*'),*src.glob('extern/*'),*src.glob('ha/*')]:
    if not file.is_file():
        continue
    text = file.read_text()
    for k,v in d.items():
        text = text.replace('__'+k+'__',str(v))
    (out/str(file.relative_to(src)).removesuffix('.in')).write_text(text)
shutil.copytree(src.parent/'voorbeeld/www',out/'www')
for name in ['app.js','style.css','huis.svg']:
    shutil.copyfile(out/'www'/name,out/'extern'/name)
index = out/'www/index.html'
target = f"https://{d['NAAM']}:{d['HAWEB']}/"
index.write_text(index.read_text().replace('href="uitleg.html"',f'href="{target}"').replace(' · voorbeeld','').replace('In dit voorbeeld opent een uitlegpagina.', 'Home Assistant opent in dit venster.'))
shutil.copyfile(src.parent/'voorbeeld/meet.py',out/'meet.py')
shutil.copyfile(src/'ververs.py',out/'ververs.py')
(out/'locatie.json').write_text(json.dumps(d))
(out/'geheim').chmod(0o700)
if a.proef:
    (out/'ALLEEN-PROEF').touch()
print('Alleen bestanden gegenereerd. Controleer vóór gebruik de uitvoermap en alle poorten.')
