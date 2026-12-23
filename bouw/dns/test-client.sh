#!/usr/bin/env bash
# Alleen DNS-vragen; wijzigt niets.
set -u
: "${DNS_IP4:?}" "${LOKAAL_NAAM:?}" "${LOKAAL_IP4:?}" "${BLOKDOMEIN:?}"
server="${DNS_IP6:-$DNS_IP4}"
fout=0

q() { dig @"$server" +time=3 +tries=1 "$@"; }
check() {
    if grep -Eq -- "$2" <<<"$3"; then echo "OK    $1"
    else echo "FOUT  $1"; fout=1; fi
}

check "UDP"           'status: NOERROR'  "$(q debian.org)"
check "TCP"           'status: NOERROR'  "$(q +tcp debian.org)"
check "DNSSEC geldig" 'flags:[^;]* ad[ ;]' "$(q +dnssec debian.org)"
check "DNSSEC fout"   'status: SERVFAIL' "$(q dnssec-failed.org)"
check "lokaal A"      "^${LOKAAL_IP4//./\\.}\$" "$(q +short A "$LOKAAL_NAAM")"
check "filter"        '^0\.0\.0\.0$'     "$(q +short A "$BLOKDOMEIN")"

# Unbound mag niet vanaf het LAN bereikbaar zijn.
if q -p 5335 debian.org >/dev/null 2>&1; then echo "FOUT  5335 open"; fout=1
else echo "OK    5335 dicht"; fi

exit "$fout"
