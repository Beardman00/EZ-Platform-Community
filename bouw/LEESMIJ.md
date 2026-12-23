# Van een lege host naar een eigen EZ Platform

## Kies eerst de juiste route

Dit is de concrete uitwerking van het AI-bouwplan. De voorbeelden veronderstellen een **nieuwe, ondersteunde Linux-host** met eigen LAN-adres en een bestaande of apart op te bouwen Home Assistant. Gebruik een aparte host als een ouder NAS-model niet voldoet. Geef de AI de hele uitgepakte map. Laat haar per fase de doelmachine, exacte wijzigingen, terugweg en uitkomst tonen. Installeer niets tijdens de inventarisatie.

- Alleen bestanden delen of geen beveiligingsupdates meer? Gebruik de NAS hoogstens als afgeschermd, gecontroleerd opslagdoel. Sla de installatie op dat apparaat over.
- Alleen een statische site gewenst? Volg TECHNIEK.md met een kopie van voorbeeld/www. Laat de knop op uitleg staan tot een eigen HA bestaat. Bij losse publicatie van status.json kun je een exclusieve bestaande mount van de webroot op een ondersteunde computer als --www gebruiken. Laat alleen een vertrouwde beheerder daarin schrijven. Controleer atomair hernoemen en de mount vooraf. Zonder metingen blijft de status onbekend.
- Volledig platform? Kies bij twijfel een aparte ondersteunde Debian-host met systemd, Python 3.10+, Docker Engine 28 of nieuwer met beveiligingsupdates en Compose v2. Controleer de [Docker-waarschuwing over oudere localhost-publicatie](https://docs.docker.com/engine/network/port-publishing/). Een NAS zonder deze eisen krijgt deze Linux-opdrachten niet. Gebruik geen pakketbeheer van Debian op een NAS-besturingssysteem. Maak voor een ondersteunde leveranciersvariant een expliciete vertaaltabel van volumes, rechten, scheduler en firewall en test die eerst op een apart systeem.

## 1 • Voorbereiding zonder installatie

Voer vanuit de map bouw uit op een testcomputer. De rookproef maakt en verwijdert uitsluitend zijn eigen tijdelijke map. Het tweede commando genereert een blijvende voorbeeldmap met documentatieadressen. Start daar geen diensten.

    python3 -B controle.py
    python3 -B maak.py --proef voorbeeld.json ../proef
    node ha/test.js

Node is alleen nodig voor de laatste lokale test. Voor Docker-controle in de proefmap gebruik je na inspectie `docker compose --profile '*' config -q`. Controleer in compose.yaml.in iedere digest op ondersteuning van de gekozen architectuur met `docker buildx imagetools inspect IMAGE`. Referentiebeelden zijn momentopnamen, geen automatisch updateadvies. Verifieer huidige beveiligingsupdates en pin een geschikte digest vóór plaatsing. Stop bij ontbrekende ondersteuning. Er worden geen images meegeleverd.

## 2 • Home Assistant en invoer

Houd bestaande Home Assistant en alle automatiseringen intact. Zonder HA kies je op apart geschikt materiaal de [officiële installatie](https://www.home-assistant.io/installation/). Kies HAOS voor het betreffende platform, controleer het doelmedium vóór schrijven, gebruik alleen een leeg doel. Geef de VM bij virtualisatie een eigen LAN-adres en test toegang via poort 8123. Configureer na eerste aanmelding een beheeraccount en een aparte gebruiker voor dagelijks gebruik. Koppel de Companion-app, sta meldingen toe en controleer met één afgesproken proefbericht welke actie bij het toestel hoort. Maak een volledige back-up en bewaar de herstelsleutel apart. Koppel geen radio's of echte apparaten aan een proefinstallatie. Zonder HA of meldactie blijft de statische route beschikbaar.

Kopieer voorbeeld.json naar een privélocatie buiten de gedeelde map. Wijzig alle toepasselijke velden.

| Veld | Betekenis |
|---|---|
| HOST, HA, LAN | Gereserveerde IPv4-adressen van platform en aparte HA in hetzelfde private subnet, plus het precieze IPv4-netwerk in CIDR-notatie |
| NAAM | Eigen lokale DNS-naam onder home.arpa, met A-record naar HOST op zowel de primaire als eventuele tweede resolver |
| WEB, HAWEB, SCRAPE | Drie vrije hoge TCP-poorten (WEB mag ook 443 zijn op een aparte host) voor dashboard, HA-proxy en HA-sensor. De laatste is uitsluitend voor de HA-host |
| UID, GID | Niet-root eigenaar van alleen de Homepage-configuratie, lokaal gecontroleerd |
| MELDER | Eigen HA-actie met prefix notify.mobile_app_, nooit een token |

Controleer met `ss -lntup`, `docker ps` en de NAS-interface bestaande poorten, ook 3001, 3080 en 9443 op loopback. Reserveer de adressen zonder DHCP of WAN te vervangen. Maak de lokale naam eerst op de huidige resolver of tijdelijk op het testtoestel én de platformhost. Geen wildcard. Controleer vanaf de platformhost dat de eigen naam via het LAN-adres bereikbaar is. Sta vooraf alleen het gekozen LAN toe op WEB en HAWEB, alleen HA op SCRAPE. Houd IPv6 en gepubliceerde Docker-poorten apart in het firewallbeleid in de gaten.

## 3 • Genereren en valideren

Voor het volledige profiel is /opt/ez een **nieuwe** map. Controleer vooraf alle bronbestanden en plaats bron en configuratie onder beheer van root. Werk vanaf hier in een vertrouwde beheershell op de nieuwe host. Kies geen map die andere gebruikers kunnen bewerken. Installeer de bijgeleverde systeembestanden nooit uit een door anderen beschrijfbare map.

    python3 -B maak.py /VEILIGE/MAP/locatie.json /opt/ez
    cd /opt/ez
    docker compose --profile '*' config -q
    docker compose pull caddy
    docker compose run --rm --no-deps caddy caddy validate --config /etc/caddy/Caddyfile

Gebruik steeds dezelfde projectnaam en map. Laat alleen de map homepage en de bestanden daarin door de opgegeven UID/GID beheren. Bescherm de rest. Zorg dat Caddy binnen zijn container www en metingen kan lezen. Controleer op SELinux-hosts de juiste context zonder beveiliging uit te schakelen. De configuratie veronderstelt gewone Docker zonder UID-remapping. Bewerk bij rootless Docker de machtigingen eerst in een proef.

## 4 • HTTPS

    docker compose up -d caddy
    docker compose ps
    openssl x509 -in data/caddy/caddy/pki/authorities/local/root.crt -noout -fingerprint -sha256

Controleer bij een lege CA-map eerst de opstart en de eerste HTTPS-aanvraag. Vergelijk de vingerafdruk buiten het netwerkpad. Vertrouw alleen het geverifieerde publieke root.crt op de meetcomputer en gekozen clients. Op Debian kan dit na toestemming door het als ez-local.crt naar /usr/local/share/ca-certificates te kopiëren en update-ca-certificates te draaien. Houd een lijst van apparaten bij voor intrekken. Deze CA kan ook andere namen ondertekenen. Deel nooit de private CA-data.

Controleer op HA de werkelijke bron van de proxy. Voeg de waarden uit ha/http.yaml samen met de bestaande [HTTP-instellingen](https://www.home-assistant.io/integrations/http/), pas het adres aan bij NAT. Vertrouw uitsluitend de echte proxy. Controleer de configuratie en herstart alleen Core indien nodig na akkoord. Test zonder TLS-waarschuwing het dashboard op https://NAAM:WEB/ en de knop naar https://NAAM:HAWEB/, inclusief een ingelogde liveweergave en terugnavigatie. Alleen het laatste stuk naar HA loopt via lokaal HTTP. Herstel bij fouten het oude HA-blok en gebruik de oorspronkelijke directe ingang.

## 5 • Status, beheer en melding

Draai `python3 -B ververs.py` vanuit /opt/ez. Controleer www/status.json en metingen/metrics.json. De Linux-metingen zijn CPU, geheugen, vrije ruimte op de datapartitie en de datum van de gecontroleerde back-up uit /opt/ez/backup.at. Geen waarde betekent onbekend. De tijd op alle hosts moet kloppen.

    docker compose --profile bewaking --profile beheer up -d
    docker compose --profile '*' ps

Open onmiddellijk vanaf de beheercomputer een tunnel in een apart venster. Vervang ADMIN en HOST.

    ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:3001:127.0.0.1:3001 -L 127.0.0.1:3080:127.0.0.1:3080 ADMIN@HOST

Maak het eerste Kuma-account zelf op http://127.0.0.1:3001/. Controleer Homepage op http://127.0.0.1:3080/. Geef Homepage geen Docker-socket. Maak in een nieuwe Kuma met SQLite exact deze actieve HTTP-trefwoordmonitoren, interval 60 seconden, HTTP 200, zonder ingevoerde geheimen.

| ID | Exacte naam | URL vanuit Kuma | Trefwoord |
|---|---|---|---|
| 1 | Home Assistant | http://HA:8123/ met het HA-adres | Home Assistant |
| 2 | EZ Thuis | http://caddy:8080/ | EZ Thuis |

De tweede test meet de interne pagina. De losse HTTPS-meting controleert de buitenkant. Controleer de ID’s in de Kuma-URL. Bij afwijking pas je zowel MONITORS als de SQL-selectie in ha/kuma-status.js en de testfixtures aan. Verwijder geen bestaande monitoren. Test na twee intervallen.

    python3 -B ververs.py --kuma
    cat metingen/ez-kuma.html

Je verwacht een Unix-tijd en up. De bron leest alleen de laatste SQLite-heartbeats, maximaal 150 seconden oud. Ontbrekende module, andere database of verouderde informatie geeft unknown. De koppeling is versiegevoelig. Schakel nooit databasebeheer op het netwerk in.

Installeer vanuit de bronmap bouw de twee ez-meting@-bestanden als root in /etc/systemd/system/. Ze gebruiken de beschermde map /opt/ez en Docker-beheerrechten voor Kuma. Gebruik een afzonderlijke beheerhost als deze rechten ongewenst zijn.

    systemctl daemon-reload
    systemctl enable --now ez-meting@web.timer ez-meting@kuma.timer
    systemctl list-timers 'ez-meting*'

Controleer na een minuut dat beide tijden vooruitgaan. Maak in HA via Integraties → Scrape een sensor EZ Kuma, entiteit sensor.ez_kuma, URL http://HOST:SCRAPE/ez-kuma.html met de gekozen waarden, selector #ez-kuma en het volledige waardesjabloon ha/scrape.jinja. Andere LAN-clients moeten 404 of een verbindingweigering krijgen. Deze route is lokaal onversleuteld en bevat geen token. Gebruik op een onbeheerd netwerk een beveiligde gescheiden route. De nieuwe automatisering uit ha/melding.yaml hoort in de YAML-editor van één nieuwe automatisering. Controleer de gekozen meldactie vooraf. De pagina ververst elke 30 seconden onafhankelijk van de Kuma-monitoren. De sensor accepteert pagina's tot 90 seconden oud. Bij unknown of unavailable ontstaat geen nieuwe storing en wordt geen herstel gemeld. Een onderbreking kan een nog lopende twee-minutenvoorwaarde resetten. Controleer daarom de bewaking ook apart. Test aan een kopie op een proefhost met platform_down en een steeds actuele tijd gedurende ruim twee minuten, daarna up gedurende minstens een minuut. Controleer beide berichten en zet de testbron terug. Verwijder alleen de proefautomatisering bij fouten.

## 6 • Kies aanvullende profielen

- **Portainer CE** geeft beheerrechten op de hele Docker-host. Met expliciet akkoord en alleen bij een lokale Docker-socket start je `docker compose --profile portainer up -d portainer`. Open direct een tunnel naar 127.0.0.1:9443 op dezelfde manier als hierboven en voltooi het eerste beheeraccount via HTTPS na verificatie van het certificaat. Bij de geteste versie is een tijdelijke installatiecode vereist. Open als beheerder op de nieuwe host lokaal `docker compose --profile portainer logs --tail 50 portainer`. Zoek de meest recente `setup_token` en voer die uitsluitend in het geverifieerde installatiescherm in. Deel geen logregels of screenshots. Zonder de juiste code volgt HTTP 403. Is het venster verlopen, herstart dan uitsluitend de nieuwe, nog lege Portainer via `docker compose --profile portainer restart portainer` en lees de nieuwste code. Wis geen gegevens en schakel de beveiliging niet uit. Koppel alleen de lokale omgeving. Geen publieke agent. Sla dit profiel anders over.
- **PostGIS** gebruikt het aparte interne netwerk database. Maak een eigen nieuw geheim op de host in geheim/db_admin met modus 0600. Gebruik bijvoorbeeld in /opt/ez `(umask 077; set -C; openssl rand -hex 32 > geheim/db_admin)`. Controleer leesbaarheid in de container. Start `docker compose --profile database up -d db`. Wacht op healthy. Voer alleen op een nieuw cluster `docker compose --profile database exec -T db psql -U postgres < /PAD/NAAR/bouw/db/init.sql` uit. Verwacht t en f. Stel interactief in psql met `\password ez_app` en `\password ez_migratie` aparte geheimen in. Test met elke rol ook de geweigerde toegang tot ez_controle. Echte migraties zijn app-specifiek. Er wordt geen databasepoort op de host geopend.
- **DNS** volgt dns/README.md vanaf een afzonderlijke ondersteunde host. Stel LOKAAL_NAAM gelijk aan NAAM en LOKAAL_IP4 aan HOST. Maak in AdGuard een lokale rewrite, geen algemene doorsturing van home.arpa naar de router. Bevestig bereikbaarheid ook via de eventuele tweede resolver.
- **Privéstatus** gebruikt een aparte ondersteunde Linux-host met Tailscale en dezelfde lokale naamresolutie. Kopieer alleen de gegenereerde map extern naar /opt/ez-extern en voeg daar het gecontroleerde openbare root.crt toe. Mappen 0755, bestanden 0644, eigenaar root. Installeer ez-extern.service in /etc/systemd/system en voer daemon-reload en enable --now ez-extern.service uit. Laat de eigenaar aanmelden. Geen routes, exit node, Funnel of SSH via Tailscale. Beperk in het tailnet eerst de toegang tot de gekozen apparaten. Controleer `tailscale serve status` en gebruik uitsluitend een nieuwe vrije bestemming. Na goedkeuring `tailscale serve --bg --https=443 http://127.0.0.1:8787`. Test toegestane en geweigerde clients, afwezigheid van de HA-knop en weigering van andere paden. Terug via `tailscale serve --https=443 off` op deze eigen ingang. Zie de [Serve-documentatie](https://tailscale.com/docs/features/tailscale-serve).
- **Back-up** volgt backup/README.md op de Linux-host. Controleer de ruimte op tijdelijke en definitieve opslag. Beveilig ook de configuratie van de aparte DNS- en Tailscale-host. Bewaar beheergeheimen afzonderlijk en schrijf bij herstel de Tailscale-host opnieuw in.

## 7 • Controle en herstel

Voer de acceptatielijst uit AI-BOUWPLAN.md uit. Controleer dat /metrics.json, /ez-kuma.html, /locatie.json en /ha/ op de bewonerspoort niet bereikbaar zijn. Controleer vanuit een apart netwerk dat er geen ongewenste toegang is. Test dat de bestaande shares, NAS-interface en HA blijven werken. Meet RAM, swap, schijfruimte en reactietijd tijdens back-up. Test een gecontroleerde herstart pas na een geslaagde herstelproef.

Bij terugdraaien eerst de oude DNS herstellen, dan privéstatus en nieuwe HA-koppelingen losmaken. Stop beide timers en hun services en de eventuele nieuwe back-uptimer. Stop alleen dit nieuwe project met `docker compose --profile '*' stop` vanuit /opt/ez. Behoud alle data. Trek desgewenst alleen het eigen CA-vertrouwen in. Vermijd volume-verwijdering en herstel nooit over de enige werkende installatie.

## Referentie, hardware en grenzen

De oorspronkelijke opstelling gebruikt Proxmox. Voor dezelfde indeling op een aparte geschikte hypervisor maak je eerst een lege privébridge of een gecontroleerde koppeling aan het eigen LAN, daarna een HAOS-VM met de officiële virtuele schijf, een Linux-VM voor Docker en twee afzonderlijke Debian-omgevingen voor DNS en Tailscale. Gebruik de capaciteitstabel van TECHNIEK.md uitsluitend als referentie. Controleer UEFI voor HAOS, vrije gastnummers, opslag, MAC-reserveringen, toegang tot de console en USB-toewijzingen afzonderlijk. Neem geen bestaande VM's of USB-apparaten over. Kies bij onvoldoende TUN-ondersteuning een kleine VM voor Tailscale. Installeer Docker niet op de hypervisor. Stel automatische start pas in na een herstelproef. Plan native gastback-ups naast de applicatie-export. Deze NAS-bouwset levert geen Proxmox-installer.

Het gecontroleerde PostGIS-image (PostgreSQL 17, PostGIS 3.7, pad /var/lib/postgresql/data) biedt alleen amd64. Op ARM vervalt het profiel of verhuist de database naar een ondersteunde amd64-host. Portainer CE gebruikt een vastgelegde digest uit de LTS-reeks. Controleer op de installatiedag alle digests op updates. Op een proefcomputer met rootless Podman kun je na lokaal ophalen van het gepinde Caddy-image met `bash proef-caddy.sh` een netwerkloze test doen. De test past uitsluitend in een tijdelijke map de adressen voor loopback aan.
