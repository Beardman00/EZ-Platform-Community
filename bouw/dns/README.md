# DNS-module naast een oudere NAS

Gebruik een **aparte, onderhouden Debian-stable host** met vast IP. Op de NAS wordt niets geïnstalleerd. AdGuard Home (AGH) filtert op poort 53; Unbound resolveert recursief op `127.0.0.1:5335`. De router blijft DHCP doen.

Voer de opdrachten als afzonderlijk nagekeken Bash-script uit, niet rechtstreeks in de interactieve SSH-shell. Houd de download- en installatieblokken in hetzelfde script en dezelfde werkmap. Stop vóór iedere configuratiewijziging bij een fout.

Vul in: `DNS_HOST`, `ADMIN_USER`, `DNS_IP4`, `DNS_IP6`, `LAN_CIDR4`, `LAN_CIDR6`, `AGH_VERSIE` (releasetag), `LOKAAL_NAAM` (eindigt op `.home.arpa`), `LOKAAL_IP4`, `BLOKDOMEIN`, `BACKUPDIR`.

## 1. Voorbereiden

Houd consoletoegang beschikbaar. Noteer de DHCP-, DNS- en IPv6-instellingen van de router. Reserveer `DNS_IP4` en controleer de klok. Geef de host zelf een resolver die niet naar AGH wijst.

```bash
sudo apt update
sudo apt install unbound dns-root-data bind9-dnsutils curl ca-certificates nftables
sudo ss -lntup | grep -E ':(53|3000|5335)\b'
```

## 2. Unbound

Vervang in `unbound-lan.conf.template` `@IPV6@` door `yes` (werkend IPv6-internet) of `no`. Installeer het resultaat als `/etc/unbound/unbound.conf.d/lan.conf`. Laat het DNSSEC-trustanchor van Debian staan; voeg er geen tweede toe en geen forwarder.

```bash
sudo systemctl disable --now unbound-resolvconf.service 2>/dev/null || true
sudo unbound-checkconf && sudo systemctl restart unbound
dig @127.0.0.1 -p 5335 debian.org +dnssec          # NOERROR met vlag ad
dig @127.0.0.1 -p 5335 dnssec-failed.org           # SERVFAIL
```

Faalt dit, controleer dan de klok en of uitgaand UDP/TCP 53 niet wordt onderschept.

## 3. AdGuard Home

Kies een stabiele release op `github.com/AdguardTeam/AdGuardHome/releases`. Controleer `dpkg --print-architecture`: `amd64`→`amd64`, `arm64`→`arm64`, `i386`→`386`, `armhf`→`armv7` (ARMv6-hardware: `armv6`).

```bash
set -euo pipefail
AGH_VERSIE='<tag>'; ARCH='<architectuur>'
f="AdGuardHome_linux_${ARCH}.tar.gz"
url="https://github.com/AdguardTeam/AdGuardHome/releases/download/${AGH_VERSIE}"
cd "$(mktemp -d)"
curl -fLO --proto '=https' "$url/$f"
curl -fLO --proto '=https' "$url/checksums.txt"
awk -v f="$f" '$2==f || $2=="./"f' checksums.txt > selected.sha256
test "$(wc -l < selected.sha256)" -eq 1
sha256sum -c selected.sha256
```

Stop bij elke fout. Deze controle toont een intacte overdracht, geen onafhankelijke herkomst; controleer ook de handtekening als de release daarvoor instructies geeft.

Scherm de installatiewizard af **voordat** AGH start (tijdelijke regel, verdwijnt bij herstart):

```bash
sudo nft create table inet agh_setup
sudo nft add chain inet agh_setup input '{ type filter hook input priority -10; }'
sudo nft add rule inet agh_setup input 'iifname != "lo" tcp dport 3000 drop'
test ! -e /opt/AdGuardHome
sudo tar -C /opt --no-same-owner -xzf "$f"
sudo /opt/AdGuardHome/AdGuardHome -s install
```

Open vanaf de beheercomputer `ssh -L 3000:127.0.0.1:3000 ADMIN_USER@DNS_HOST` en ga naar `http://127.0.0.1:3000`. Kies:

- webinterface: alleen loopback, poort 3000;
- DNS: `DNS_IP4`, eventueel `DNS_IP6`, en `127.0.0.1`; poort **53**;
- een uniek, sterk wachtwoord uit een wachtwoordbeheerder.

Controleer met `sudo ss -lntup` dat 3000 alleen op loopback luistert. Verwijder daarna `sudo nft delete table inet agh_setup`.

## 4. Instellingen

- **DNS-upstreams:** uitsluitend `127.0.0.1:5335`; fallback leeg.
- **DNSSEC:** inschakelen (validatie gebeurt in Unbound).
- **Private reverse DNS:** uit, zodat vragen niet via de router terugkeren.
- **Toegang:** alleen `127.0.0.1`, `LAN_CIDR4` en `LAN_CIDR6`.
- **Privacy** Zet querylog en statistieken uit.
- **Filters** *AdGuard DNS filter* en *OISD Small* (`https://adguardteam.github.io/HostlistsRegistry/assets/filter_5.txt`); andere lijsten uit, daarna bijwerken.
- **DNS-herschrijving:** `LOKAAL_NAAM` → `LOKAAL_IP4` (A-record).

Sta in een bestaande firewall UDP/TCP 53 alleen vanaf het LAN toe. Stel **geen** portforward in.

## 5. IPv6

Heeft het LAN IPv6, geef de host dan een stabiel adres (`DNS_IP6`, bij voorkeur ULA) en laat de router dit als DNS aankondigen (RA/DHCPv6). Kan de router dat niet, dan kunnen clients het filter omzeilen. Noteer die beperking of pas de IPv6-DNS-aankondiging bewust aan; schakel niet blind IPv6 uit.

## 6. Testen en uitrollen

Stel eerst één client handmatig in en draai `test-client.sh` (vereist `dig`):

```bash
DNS_IP4="$DNS_IP4" LOKAAL_NAAM="$LOKAAL_NAAM" LOKAAL_IP4="$LOKAAL_IP4" BLOKDOMEIN=doubleclick.net bash test-client.sh
```

Kies `BLOKDOMEIN` uit een actieve lijst. Herhaal met `DNS_IP6=<ip>`. Slaagt alles, zet dan in de router-DHCP alleen de nieuwe DNS-server; DHCP blijft op de router. Een publieke tweede DNS omzeilt het filter. Zonder tweede filterende resolver is deze host een enkel storingspunt. Vernieuw de lease, controleer de DNS-adressen op de client en herstart de DNS-host alleen na toestemming. Privé-DNS, DoH en VPN op clients kunnen AGH passeren.

## Rollback

1. Herstel de genoteerde DNS-instellingen in router (IPv4 en IPv6) en testclient.
2. Vernieuw leases en controleer dat internetnamen resolven.
3. Pas daarna: `sudo systemctl disable --now AdGuardHome unbound`. Bewaar configuratie en back-up.

## Back-up en onderhoud

`BACKUPDIR` ligt op een ander apparaat, bijvoorbeeld een gekoppelde NAS-share. Het archief bevat een wachtwoordhash en mogelijk privégegevens: versleutel het en beperk toegang.

```bash
(
set -euo pipefail
test -d "$BACKUPDIR" && test ! -e "$BACKUPDIR/dns.tgz" || exit 1
sudo systemctl is-active --quiet AdGuardHome
trap 'sudo systemctl start AdGuardHome' EXIT
sudo systemctl stop AdGuardHome
sudo sh -c 'umask 077; tar -C / -czf "$1/dns.tgz" opt/AdGuardHome etc/unbound/unbound.conf.d/lan.conf' sh "$BACKUPDIR"
sudo systemctl start AdGuardHome
trap - EXIT
)
```

De stop onderbreekt DNS kort. Test herstel op een reservehost met dezelfde architectuur: installeer de pakketten, pak uit naar een lege map, plaats beide onderdelen terug, pas adressen aan, voer `AdGuardHome -s install` uit en test opnieuw. Werk Debian en AGH regelmatig bij, na een verse back-up.

## Lokale namen

De referentie uit de PDF gebruikt de router voor een eigen lokale zone. Voor deze nieuwe omgeving maakt de rewrite de dashboardnaam onafhankelijk van het merk router. Inventariseer ook de andere lokale namen en maak expliciete records, of kies uitsluitend voor een door de router lokaal beantwoorde zone een domeinspecifieke AdGuard-upstream volgens het patroon `[/home.arpa/]ROUTER_IP`. Gebruik dit alleen als de router de hele zone zelf kent en ontbrekende namen niet terugstuurt naar AdGuard. Test één bestaand en één ontbrekend lokaal record. Een ontbrekend record moet snel negatief antwoorden. Gebruik nooit een wereldwijde terugkoppeling naar de router. Kies voor de DNS-back-up telkens een nieuwe, afgeschermde map op versleutelde opslag. Kopieer dns.tgz volgens de back-upinstructies naar de stagingmap.
