"""Eén statusmeting. Alleen Python 3.10+ standaardbibliotheek, geen beheerrechten."""
import argparse
import ipaddress
import json
import os
from pathlib import Path
import socket
import tempfile
import time
import urllib.parse
import urllib.request


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def page(url, title):
    if not url:
        return None
    addr = urllib.parse.urlsplit(url)
    if (addr.scheme != 'https' or not addr.hostname or addr.username is not None
            or addr.password is not None or addr.query or addr.fragment):
        raise ValueError('Gebruik HTTPS zonder accountgegevens of parameters')
    client = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect)
    try:
        with client.open(url, timeout=5) as r:
            return r.status == 200 and title in r.read(131072)
    except OSError:
        return False


def dns(name, expected):
    if not name or not expected:
        return None
    target = str(ipaddress.IPv4Address(expected))
    try:
        return target in socket.gethostbyname_ex(name)[2]
    except OSError:
        return False


def publish(directory, values):
    with tempfile.NamedTemporaryFile(dir=directory, delete=False, mode='w') as f:
        path = Path(f.name)
        json.dump(values, f)
        f.write('\n')
    try:
        path.chmod(0o644)
        os.replace(path, directory / 'status.json')
    finally:
        path.unlink(missing_ok=True)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--www', type=Path, required=True)
    for k in ('ha', 'platform', 'naam', 'ipv4'):
        p.add_argument('--' + k)
    a = p.parse_args()
    if not (a.www / 'huis.svg').is_file() or not (a.www / 'index.html').is_file():
        p.error('Kies de aparte www-map van EZ Thuis')
    if bool(a.naam) != bool(a.ipv4):
        p.error('Geef naam en ipv4 samen op')
    publish(a.www, dict(ha=page(a.ha, b'<title>Home Assistant</title>'),
                       platform=page(a.platform, b'<title>EZ Thuis</title>'),
                       dns=dns(a.naam, a.ipv4), at=int(time.time())))
