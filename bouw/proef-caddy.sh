#!/usr/bin/env bash
# Alleen na inspectie. Voer uit als gewone gebruiker met rootless Podman.
set -euo pipefail
[[ $EUID -ne 0 ]]
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B maak.py --proef voorbeeld.json "$tmp/site"
cd "$tmp/site"
image=$(awk '/image: docker.io\/library\/caddy/{print $2}' compose.yaml)
[[ $image =~ ^docker.io/library/caddy:[^[:space:]]+@sha256:[0-9a-f]{64}$ ]]
# Alleen in de tijdelijke proef het lokale netwerk vervangen door loopback.
sed 's|192.0.2.0/24|127.0.0.0/8|g;s|192.0.2.20|127.0.0.2|g' Caddyfile > Testfile
echo 'voorbeeld' > metingen/ez-kuma.html
echo '{}' > metingen/metrics.json
podman run --pull=never --rm --network none --entrypoint sh \
  -v "$PWD/Testfile:/etc/caddy/Caddyfile:ro,Z" -v "$PWD/www:/srv:ro,Z" \
  -v "$PWD/metingen:/metingen:ro,Z" "$image" -ec '
caddy run --config /etc/caddy/Caddyfile >/dev/null 2>&1 &
ca=/data/caddy/pki/authorities/local/root.crt
for i in $(seq 1 12); do [ -s "$ca" ] && break; sleep 1; done
web() { curl --cacert "$ca" --resolve thuis.home.arpa:10443:127.0.0.1 --max-time 5 -sS -o /dev/null -w "%{http_code}" "$@" ; }
url=https://thuis.home.arpa:10443
for path in / /status.json /style.css /app.js /huis.svg; do test "$(web "$url$path")" = 200; done
for path in /metrics.json /ez-kuma.html /locatie.json /ha/; do test "$(web "$url$path")" = 404; done
test "$(web -X POST "$url/")" = 405
test "$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:18081/ez-kuma.html)" = 404
test "$(curl --interface 127.0.0.2 -fsS http://127.0.0.1:18081/ez-kuma.html)" = voorbeeld
test "$(curl -fsS http://127.0.0.1:8080/metrics.json)" = "{}"
echo "HTTPS, statische routes, blokkades, interne metingen en bronadrescontrole geslaagd"
'
