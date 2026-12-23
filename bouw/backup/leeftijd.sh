#!/usr/bin/env bash
set -euo pipefail
function controleer() {
  local t
  [[ -f $1 && ! -L $1 ]] || { echo "Ontbreekt: $1"; return 1; }
  if [[ $1 == */backup.at ]]; then t=$(cat "$1"); else t=$(stat -c %Y "$1"); fi
  [[ $t =~ ^[1-9][0-9]{8,10}$ ]] && (( now >= t && now-t <= $2*3600 )) || { echo "Controleer ouderdom: $1"; return 1; }
}
now=$(date +%s)
controleer "${STATE_DIR:?}/backup.at" 36
if [[ ${CONTROLE_KOUD:-nee} == ja ]]; then controleer "${EXPORT_DIR:?}/koud.tgz" 192; fi
if [[ ${CONTROLE_DNS:-nee} == ja ]]; then controleer "${EXPORT_DIR:?}/dns.tgz" 192; fi
echo 'Back-uptijden binnen grens'
