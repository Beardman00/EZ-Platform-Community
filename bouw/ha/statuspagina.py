#!/usr/bin/env python3
"""Schrijft de Kuma-status als minimale statische HTML naar stdout."""

import subprocess
import time
from pathlib import Path

STATUSSEN = ('up', 'ha_down', 'platform_down', 'both_down', 'unknown')
SCRIPT = Path(__file__).resolve().with_name('kuma-status.js')
OPDRACHT = ['docker', 'compose', '--profile', 'bewaking', 'exec', '-T', 'kuma', 'node']


def lees_status():
    """Geeft altijd een waarde uit STATUSSEN; elke afwijking wordt 'unknown'."""
    try:
        resultaat = subprocess.run(
            OPDRACHT, input=SCRIPT.read_bytes(), capture_output=True, timeout=8)
    except (OSError, subprocess.SubprocessError):
        return 'unknown'
    if resultaat.returncode != 0:
        return 'unknown'
    for status in STATUSSEN:
        if resultaat.stdout in (status.encode(), status.encode() + b'\n'):
            return status
    return 'unknown'


def pagina():
    # Tijd van vóór de meting, zodat de status nooit verser lijkt dan hij is.
    tijd = int(time.time())
    return ('<!doctype html><meta charset="utf-8"><title>EZ status</title>'
            f'<span id="ez-kuma">{tijd}|{lees_status()}</span>\n')


if __name__ == '__main__':
    print(pagina(), end='')
