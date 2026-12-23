#!/usr/bin/env bash
set -euo pipefail
die() { printf 'FOUT: %s\n' "$1" >&2; exit 1; }
need() { local v; for v; do [[ -n ${!v:-} ]] || die "$v ontbreekt"; done; }
inside() { [[ $1 == "$2" || $1 == "$2"/* ]]; }

target() {
  need BACKUP_MOUNT RESTIC_REPOSITORY RESTIC_PASSWORD_FILE
  mount=$(realpath -e -- "$BACKUP_MOUNT")
  mountpoint -q -- "$mount" || die "doel is niet gemount"
  case $(findmnt -n -o FSTYPE --mountpoint "$mount" | tail -n1) in
    nfs|nfs4|cifs|smb3) ;;
    *) die "doel is geen NFS- of SMB-mount" ;;
  esac
  [[ -f $mount/.nas-backup-doel ]] || die "doelmarker ontbreekt"
  repo=$(realpath -e -- "$RESTIC_REPOSITORY")
  inside "$repo" "$mount" && [[ $(stat -c %d "$repo") == $(stat -c %d "$mount") ]] ||
    die "repository ligt niet op het doel"
  [[ -f $repo/config ]] || die "repository is niet geïnitialiseerd"
  pw=$(realpath -e -- "$RESTIC_PASSWORD_FILE")
  [[ -f $pw && -s $pw && $(stat -c %a "$pw") == *00 ]] || die "wachtwoordbestand leeg of te open"
  ! inside "$pw" "$mount" || die "wachtwoord staat op het doel"
  unset RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND RESTIC_REPOSITORY_FILE
  export RESTIC_REPOSITORY=$repo RESTIC_PASSWORD_FILE=$pw
}

lock() {
  need STATE_DIR
  [[ -d $STATE_DIR ]] || die "statusmap ontbreekt"
  exec 9>"$STATE_DIR/backup.lock"
  flock -n 9 || die "export of back-up is al bezig"
}

backup() {
  need EXPORT_DIR MET_DB HA_EXPORT MAX_AGE_HOURS
  [[ $MAX_AGE_HOURS =~ ^[1-9][0-9]*$ ]] || die "MAX_AGE_HOURS is ongeldig"
  local src odd name file age start tmp
  src=$(realpath -e -- "$EXPORT_DIR")
  ! inside "$src" "$mount" && ! inside "$mount" "$src" && ! inside "$pw" "$src" ||
    die "exportmap overlapt doel of wachtwoord"
  odd=$(find "$src" ! -type f ! -type d -print -quit)
  [[ -z $odd ]] || die "exportmap bevat links of speciale bestanden"
  local -a required=("$HA_EXPORT" platform.tgz SHA256SUMS KLAAR)
  case "$MET_DB" in
    ja) need DB_DUMP; required+=("$DB_DUMP" rollen.sql) ;;
    nee) [[ ! -e $src/db.dump && ! -e $src/rollen.sql ]] || die "controleer oude database-export" ;;
    *) die "kies MET_DB=ja of MET_DB=nee" ;;
  esac
  for name in "${required[@]}"; do
    file=$(realpath -e -- "$src/$name")
    inside "$file" "$src" && [[ -f $file && -s $file ]] || die "export ontbreekt of is leeg"
    [[ $(stat -c %d "$file") == $(stat -c %d "$src") ]] || die "export op ander bestandssysteem"
    age=$(( $(date +%s) - $(stat -c %Y "$file") ))
    (( age >= -60 && age <= MAX_AGE_HOURS * 3600 )) || die "export is niet vers"
    [[ ! $file -nt $src/KLAAR ]] || die "export is nieuwer dan KLAAR"
  done
  (cd "$src" && sha256sum --check --status SHA256SUMS) || die "controlesommen ongeldig"
  rm -f -- "$STATE_DIR/backup.pending"
  start=$(date +%s)
  restic backup --one-file-system --tag nas-export "$src"
  [[ -f $src/KLAAR ]] || die "export wijzigde tijdens back-up"
  tmp=$(mktemp "$STATE_DIR/.backup.XXXXXX")
  printf '%s\n' "$start" >"$tmp"
  chmod 644 "$tmp"
  mv -f -- "$tmp" "$STATE_DIR/backup.pending"
}

case ${1:-} in
  backup) target; lock; backup ;;
  check)
    target; lock
    restic check --read-data-subset=5%
    if [[ -f $STATE_DIR/backup.pending ]]; then
      mv -f -- "$STATE_DIR/backup.pending" "$STATE_DIR/backup.at"
    fi ;;
  rotation-plan)
    target
    restic forget --dry-run --tag nas-export --group-by host,tags \
      --keep-daily 7 --keep-weekly 4 --keep-monthly 6 ;;
  restore)
    [[ $# == 3 ]] || die "gebruik: restore SNAPSHOT LEGE_MAP"
    target
    dest=$(realpath -e -- "$3")
    [[ -d $dest ]] || die "herstelmap ontbreekt"
    content=$(find "$dest" -mindepth 1 -print -quit)
    [[ -z $content ]] || die "herstelmap is niet leeg"
    ! inside "$dest" "$mount" || die "herstel niet op het doel"
    [[ $2 =~ ^[0-9a-f]{8,64}$ ]] || die "gebruik een expliciet snapshot-ID"
    restic restore "$2" --target "$dest" --verify ;;
  *) die "gebruik: backup|check|rotation-plan|restore" ;;
esac
