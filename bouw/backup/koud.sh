#!/usr/bin/env bash
# Handmatige onderhoudskopie na toestemming. Geen databasebestanden.
set -euo pipefail
umask 077
cd /opt/ez
[[ ${1:-} == AKKOORD && ${EXPORT_DIR:?} == /var/lib/ez-export && -d $EXPORT_DIR ]]
exec 9>"${STATE_DIR:?}/backup.lock"
flock -n 9
dc() { docker compose --profile '*' "$@"; }
active=$(dc ps --services --status running)
mapfile -t services < <(printf '%s\n' "$active" | grep -Ex 'caddy|kuma|portainer|homepage')
(( ${#services[@]} > 0 ))
rm -f -- "$EXPORT_DIR/KLAAR"
tmp=$(mktemp "$EXPORT_DIR/.koud.XXXXXXXX")
herstel() {
  rm -f -- "$tmp"
  dc start "${services[@]}"
}
trap herstel EXIT
dc stop "${services[@]}"
tar -czf "$tmp" data/caddy data/config data/kuma data/portainer homepage
tar -tzf "$tmp" >/dev/null
mv -f -- "$tmp" "$EXPORT_DIR/koud.tgz"
