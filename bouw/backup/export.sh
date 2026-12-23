#!/usr/bin/env bash
# Compleet profiel, geen live datadirectory kopiëren. Alleen geautoriseerde beheerder.
set -euo pipefail
umask 077
cd /opt/ez
: "${EXPORT_DIR:?}" "${STATE_DIR:?}" "${HA_BRON:?}" "${MET_DB:?}" "${HA_EXPORT:?}"
[[ $MET_DB == ja || $MET_DB == nee ]]
[[ $MET_DB == nee || ${DB_DUMP:-} == db.dump ]]
[[ "$HA_EXPORT" == ha.tar && "$EXPORT_DIR" == /var/lib/ez-export ]]
if [[ -d "$HA_BRON" ]]; then
  HA_BRON=$(python3 -B /usr/local/lib/nas-backup/selecteer.py "$HA_BRON")
fi
[[ -d $EXPORT_DIR && ! -L $EXPORT_DIR && -s $HA_BRON && -f $HA_BRON && ! -L $HA_BRON ]]
exec 9>"$STATE_DIR/backup.lock"
flock -n 9
[[ -z $(find "$EXPORT_DIR" -mindepth 1 -maxdepth 1 ! -type f -print -quit) ]]
rm -f -- "$EXPORT_DIR/KLAAR"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
db() { docker compose --profile database exec -T db "$@"; }
if [[ $MET_DB == ja ]]; then
db pg_dump -U postgres -Fc ez_data > "$tmp/db.dump"
db pg_restore -l < "$tmp/db.dump" >/dev/null
db pg_dumpall -U postgres --globals-only --no-role-passwords > "$tmp/rollen.sql"
else
  [[ ! -e $EXPORT_DIR/db.dump && ! -e $EXPORT_DIR/rollen.sql ]] || {
    echo 'Oude database-export aanwezig. Controleer het profiel en gebruik een schone stagingmap.' >&2
    exit 1
  }
fi
tar -tf "$HA_BRON" >/dev/null
install -m 600 -p -- "$HA_BRON" "$tmp/ha.tar"
cmp "$HA_BRON" "$tmp/ha.tar"
# Deze kopie bevat privégegevens. Alleen lokale, versleutelde staging gebruiken.
tar -czf "$tmp/platform.tgz" compose.yaml Caddyfile locatie.json www homepage ha extern meet.py ververs.py
files=(ha.tar platform.tgz)
if [[ $MET_DB == ja ]]; then files+=(db.dump rollen.sql); fi
for file in "${files[@]}"; do
  install -m 600 -p "$tmp/$file" "$EXPORT_DIR/$file"
done
cd "$EXPORT_DIR"

for optional in koud.tgz dns.tgz; do
  if [[ -s $optional ]]; then files+=("$optional"); fi
done
sha256sum "${files[@]}" > SHA256SUMS
sha256sum --check --status SHA256SUMS
date +%s > KLAAR
