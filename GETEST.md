# Wat is daadwerkelijk getest?

Bouwset 2, 23 december 2026. De ZIP is een overdracht voor een andere omgeving. De handleiding beschrijft het bestaande huisplatform. De nieuwe scripts volgen een eigen, overdraagbare inrichting.

## Resultaten

- Drie onafhankelijke leesrondes door Claude Code Sonnet met alleen de uitgepakte bestanden als projectcontext. De eerste wees de demo af als basis voor volledige reconstructie. De tweede beoordeelde de uitvoerbare keten en miste details rond overdracht en herstel. De derde beoordeelde de set als zelfstandig bruikbaar op een geschikte host. Daarna zijn de optionele back-up zonder database en het DNS-onderhoud aangescherpt.
- De ZIP is uitgepakt, de voorbeeldconfiguratie gegenereerd, opnieuw schrijven naar dezelfde map geweigerd, YAML ingelezen en alle Compose-profielen samen gevalideerd via docker compose config. De configuratiecontrole startte geen diensten.
- De vastgelegde Caddy is in een tijdelijke Podman-container zonder extern netwerk gedraaid met vervangende loopback-adressen. HTTPS met gecontroleerde CA, publieke bestanden, geweigerde beheerbestanden, geblokkeerde POST, de aparte meetroute en bronadrescontrole van de sensor slaagden. Zie proef-caddy.sh.
- De vastgelegde Kuma startte na expliciete keuze voor SQLite. De tabellen en benodigde velden waren aanwezig en zonder monitoren verscheen unknown. De Node-test simuleerde de mogelijke monitoruitkomsten. Geen nieuwe telefoonmeldingen verstuurd.
- In een afzonderlijke tijdelijke PostGIS-container zonder netwerk werkte de extensie. De beperkte rol opende de eigen database en kreeg een weigering voor de controledatabase. Een logische export is hersteld naar een afzonderlijke database. Geen productiegegevens gebruikt.
- De registry-manifesten van alle vijf de images zijn bevraagd. Alleen de gekozen PostGIS-digest bood binnen deze vijf geen ARM-variant. Dit bewijst geen werking van de overige images op het apparaat van de ontvanger.
- De DNS-clienttest slaagde op de bestaande DNS-dienst. Geen nieuwe resolver geplaatst. Bash-syntaxis, unitbestanden, foutafhandeling bij onvolledige aanvoer, selectie van een ouder proefarchief en tijdcontroles zijn nagekeken. Het profiel zonder database is uitgevoerd met tijdelijke vervangende paden en een synthetisch archief. Beide controlesommen klopten en een achtergebleven db.dump hield de export tegen.

## Nog te bewijzen door de ontvanger

Geen test op de onbekende NAS, geen volledige gezamenlijke productie-installatie. Controleer in het bijzonder de echte gegevensmappen en rechten, netwerkroutes en certificaten, eerste accounts, werkelijke HA-koppeling, telefonische ontvangst, Tailscale-toegang, NAS-mount, volledige Restic-keten en herstel op een losse machine. Start met de inventarisatie. Activeer timers en netwerkbrede DNS pas na de bijbehorende proeven.

## Installatieproef op 23 december 2026

Claude Code Sonnet kreeg uitsluitend het archief als projectinformatie en maakte een tijdelijk proefscript. De omgeving gebruikte rootless Podman op amd64, zonder externe netwerkroute, gepubliceerde hostpoorten of toegang tot een beheersocket. Voor de aanvullende proef zijn een testnetwerk, startopdrachten en tijdelijke gegevens buiten de bouwset voorbereid. De scripts voor dit laboratorium zijn geen installatieonderdeel.

| Onderdeel | Wat werkte | Wat dit nog niet bewijst |
|---|---|---|
| Caddy en EZ Thuis | De titel klopte via HTTPS met de eigen proef-CA. Vier afgeschermde paden gaven 404. | Vertrouwen op echte telefoons en bereikbaarheid vanaf het LAN. |
| Home Assistant | In een lege Home Assistant Container werkte de eerste registratie. Na correctie van het bronadres in het proefnetwerk gaf de proxy 200 en de WebSocket 101 met een authenticatieverzoek. | HAOS, een ingelogde mobiele sessie, fysieke apparaten en pushmeldingen. |
| Uptime Kuma | Twee echte monitors. Het stoppen van de proefwebserver gaf platform_down en daarna up. Een aparte proef met een vervangende HA-pagina gaf ha_down en herstel. De sensorpagina en de lokale privéserver zijn op bereikbaarheid en afscherming getest. | Aflevering via Tailscale en de volledige automatisering op een telefoon. |
| Homepage | De configuratie en metingen werden geladen. Een onbekende Host-header werd geweigerd. | De SSH-tunnel van de gebruiker. |
| Portainer CE | Zonder installatiecode volgde 403. Met de actuele code werkten registratie en aanmelding. De lijst met gekoppelde omgevingen was leeg. | Beheer van een Docker-host. |
| AdGuard Home en Unbound | Een lokale naam gaf het proefadres, een eigen blokkeerregel gaf 0.0.0.0 en een lokale testzone gaf via Unbound het verwachte adres. | Internetrecursie, DNSSEC, actuele lijsten, DHCP en uitval op de router. |
| PostgreSQL en PostGIS | Rollen, toegangsweigering, testgeometrie, export en herstel zijn gecontroleerd. | Architectuur en prestaties op de NAS. |
| Restic | Een lokaal proefarchief met database-export, rollen, platform en een tar met alleen HA-proefconfiguratie is volledig gelezen en hersteld. Vier controlesommen klopten. PostGIS werkte in de herstelde database. | Geen volledige HA-back-up. De proef gebruikte vooraf gemaakte dumps via een testadapter en Restic rechtstreeks. De daadwerkelijke NAS-mount, timers en retentie blijven open. |

De Proxmox-inrichting van het voorbeeldhuis is geen onderdeel van de NAS-bouwset. De proef gebruikte afzonderlijke containers met gedeelde loopback voor de koppelingen. De productieomgeving gebruikt Docker Compose en meerdere hosts. Controleer daarom de netwerkgrenzen opnieuw op de doelhardware.
