# AI-bouwplan voor een lokaal huisplatform rond een oudere NAS

**Vooral geïnteresseerd in minder reclame op de wifi?** Begin met [AdGuard Home op één telefoon](ADGUARD.md). Daar vind je de proef, de rol van Proxmox en Docker en een opdracht voor je AI. Bekijk ook pagina 2 tot en met 5 van de [gids](EZ-Platform.pdf). Bij deze keuze blijft de eerste fase beperkt tot de inventarisatie voor DNS. De overige diensten zijn optioneel.

## Je opdracht

Je helpt de eigenaar van een oudere NAS van een nog onbekend model. Bepaal eerst wat dit apparaat veilig aankan en bouw daarna alleen de onderdelen die de eigenaar kiest. Werk per fase. Toon vóór iedere wijziging wat je gaat doen, welk risico dat heeft en hoe je het terugdraait. Wacht op akkoord. Begin met uitsluitend lezen.

Houd je aan deze regels.

- Vraag nooit om wachtwoorden, tokens of privésleutels in de chat. De eigenaar voert die zelf in.
- Geen poortdoorsturing, UPnP, publieke tunnel of andere toegang vanaf internet.
- Wijzig het bestaande NAS-webbeheer, de bestaande shares en de gebruikers niet.
- Gok niet over menu's, opdrachten of ondersteuning. Controleer de actuele documentatie van fabrikant en software.
- Verwijder, formatteer of herbouw niets zonder uitdrukkelijke opdracht en een geteste back-up.
- Meld per punt of het bewezen, gesimuleerd of niet getest is.

## Feitelijke referentie

Lees ook START-HIER.md, TECHNIEK.md en bouw/LEESMIJ.md voor de bestanden en meetwaarden.

Dit plan is afgeleid van een werkende opstelling op ander materiaal. Daar draaien Home Assistant en de webdiensten in afzonderlijke virtuele machines. DNS en externe statustoegang hebben elk een eigen lichte container. De webstack bestaat uit Caddy, Homepage, Uptime Kuma, Portainer en PostgreSQL met PostGIS. De gebruikte hoofdlijnen waren Compose v2, Caddy 2.11, Homepage 2.10 en Uptime Kuma 2.5.

Daar zijn lokale HTTPS op een computer en telefoon, DNS-filtering, automatische adresvernieuwing en een gesimuleerde storingsmelding geslaagd. Een herstelproef zette archieven terug zonder de herstelde systemen te starten. Herstart van de fysieke host, echte uitval, mobiele data en een fysieke wandtablet zijn niet bewezen. Niets hiervan bewijst iets over deze NAS.

## Nog open

Verzamel dit eerst en vul het in een korte inventaris in.

1. Exact model, hardwarerevisie, OS-versie en einddatum van beveiligingsupdates.
2. CPU-architectuur, kernel, totaal en vrij geheugen en uitbreidbaarheid.
3. Schijfgezondheid, bestandssysteem, RAID-toestand en vrije ruimte.
4. Ondersteunde containeromgeving en Compose-versie.
5. Bezette TCP- en UDP-poorten, waaronder 53, 80, 443, 5432 en 8123.
6. Huidige taken van de NAS en bestaande back-ups.
7. Router, DHCP-beheer, IPv6 en eventuele bestaande DNS-server.
8. Plaats van Home Assistant en wensen voor meldingen en externe toegang.

Gebruik de beheerinterface en, alleen als SSH al bestaat of de eigenaar die bewust inschakelt, leesopdrachten zoals `uname -m`, `uname -r`, `free` en `df -h`. Niet ieder NAS-OS kent deze allemaal.

## Beslisboom voor de oude NAS

Doorloop de vragen in volgorde en leg de uitkomst met bewijs vast.

1. **Zijn schijven of opslag ongezond?** Stop. Red eerst de gegevens en vervang defecte hardware.
2. **Krijgt het OS geen beveiligingsupdates meer?** Gebruik de NAS hoogstens als afgeschermd **back-updoel** zonder internettoegang. Plaats diensten op een aparte mini-pc.
3. **Zijn containers niet officieel ondersteund?** Kies **statische bestanden** als de ingebouwde webserver veilig een aparte site kan bedienen. Anders alleen back-updoel. Gebruik geen onofficiële rootpakketten om dit te omzeilen.
4. **Ontbreken images voor de CPU-architectuur?** Controleer elk imagemanifest. Zeker 32-bits ARM en oude x86-processors vallen vaak af. Ook een image voor ARM64 is niet vanzelfsprekend, met name voor PostGIS. Gebruik geen emulatie.
5. **Is er te weinig reserve?** Meet eerst een etmaal tijdens normaal gebruik en de zwaarste back-up. Test daarna per onderdeel. Bij swapgroei, trage shares of geheugendruk stop je de laatste toevoeging. De referentie is geen minimumvereiste.
6. **Slaagt alles?** Gebruik **containers** alleen voor gekozen diensten die de voorgaande controles doorstaan. Voeg ze één voor één toe.
7. **Twijfel je, of is betrouwbaarheid belangrijk?** Kies een **aparte mini-pc** met ondersteunde Linux voor de diensten en de NAS als back-updoel. Dit is meestal de beste route bij oude hardware.

## Doelarchitectuur

| Onderdeel | Plaats | Taak |
|---|---|---|
| Startpagina en reverse proxy | Ondersteunde containerhost | Caddy bedient statische bestanden en HTTPS |
| Home Assistant | Apart apparaat of eigen VM op een mini-pc | Woningbediening en meldingen |
| Uptime Kuma | Containerhost | Bereikbaarheid controleren |
| Back-ups | NAS en een tweede los doel | Herstelbare kopieën |

Optioneel zijn Homepage als beheerdashboard, Portainer, PostGIS, AdGuard Home met Unbound en Tailscale. Voeg niets toe zonder concreet gebruik. Zet Home Assistant niet op een zwakke NAS en laat een bestaande werkende installatie staan.

## Symbolische instellingen

Gebruik variabelen en laat de eigenaar de waarden lokaal invullen. Controleer zelf dat paden op de bedoelde volumes liggen.

```text
NAS_APPDATA    nieuwe map voor configuratie en containerdata
NAS_WEBROOT    nieuwe aparte map voor de startpagina
NAS_SECRETS    map buiten de webroot, alleen leesbaar voor beheer
NAS_BACKUP     doel voor dumps en archieven
LAN_SUBNET     eigen lokale netwerk
PROXY_IP       vast adres van de reverse proxy
HA_IP          vast adres van Home Assistant
DNS_IP         vast adres van de DNS-server
DASHBOARD_NAAM lokale naam, bij voorkeur onder home.arpa
HTTPS_POORT    vrije poort voor de startpagina
HA_POORT       andere vrije poort voor Home Assistant
```

## Stappenplan

Bij de route met alleen opslag vervallen alle diensten op de NAS. Bij een statische site vervallen containerstappen. Beoordeel de overige fasen dan voor de aparte host. Elke fase eindigt met controle en een herstelpunt. Ga niet verder bij een fout.

### Fase 0, inventaris en herstelpunt

Maak de inventaris en de keuze uit de beslisboom. Exporteer de NAS-configuratie en controleer dat belangrijke gegevens ook buiten de NAS staan. RAID en snapshots op hetzelfde apparaat zijn geen back-up.

**Verificatie** Open een proefbestand uit de back-up. **Herstel** Er is nog niets gewijzigd.

### Fase 1, OS en opslag

Beoordeel of een update nodig is. Installeer uitsluitend met akkoord een ondersteunde OS-update, na lezen van de release-opmerkingen. Reken op downtime en mogelijk verlies van oude functies. Controleer daarna schijven, shares en webbeheer. Geef het apparaat een DHCP-reservering.

**Verificatie** Beheer, bestanden en bestaande taken werken. **Herstel** Volg de herstelprocedure van de fabrikant. Ga niet uit van een mogelijke downgrade.

### Fase 2, lege basis

Maak de nieuwe mappen en een apart Compose-project. Leg images vast op versie en geteste digest. Stel logrotatie, `no-new-privileges`, geheugenlimieten waar ondersteund en een herstartbeleid in. Koppel de Docker-socket niet aan diensten die dit niet strikt nodig hebben.

**Verificatie** Een lege proefcontainer start en stopt, NAS-diensten blijven normaal. **Herstel** Stop alleen het nieuwe project en bewaar de volumes.

### Fase 3, startpagina

Het pakket bevat `voorbeeld/www` met een geschoonde startpagina en `voorbeeld/meet.py`. Controleer dat beide aanwezig zijn en lees ze vóór gebruik. Kopieer de webbestanden naar `NAS_WEBROOT` en pas namen en links aan. De pagina vraagt nooit om aanmeldgegevens.

`meet.py` is een losse, optionele statusproducent voor een ondersteunde aparte Linux-host. Draai het niet op het NAS-OS. Controleer doelen, uitvoerpad en rechten en plan het als onbevoorrechte gebruiker, bijvoorbeeld elke 30 seconden. Regel veilig transport van alleen het resultaat naar de webroot, met vervanging in één stap.

Het contract van `status.json` is als volgt.

```json
{"at": 0, "ha": true, "dns": false, "platform": null}
```

`at` bevat Unix-seconden. De overige velden zijn `true`, `false` of `null`. Ontbrekende, ongeldige of meer dan 150 seconden oude gegevens tonen als onbekend. Behandel duidelijk toekomstige tijden ook als onbekend. Zonder producent blijft de status onbekend, nooit kunstmatig groen.

**Verificatie** Test groen, storing, `null` en veroudering met proefdata. Controleer de weergave op telefoon en tablet. **Herstel** Zet de vorige webmap terug.

### Fase 4, proxy, TLS en Home Assistant

Laat het NAS-webbeheer op zijn poorten. Kies vrije poorten of een apart ondersteund adres voor Caddy. Zet de Caddy-beheer-API uit, sta voor statische pagina's alleen GET en HEAD toe en weiger onbekende hostnamen. Filter gevoelige URL's en headers uit logs.

Gebruik Caddy met een lokale CA of een eigen domein met certificaatvalidatie via DNS. Bewaar de CA-data en bescherm de private sleutel. Installeer alleen het publieke rootcertificaat, na vergelijking van de vingerafdruk, op gekozen apparaten. Apps kunnen een eigen certificaatbeleid hebben.

Proxy Home Assistant via `HA_POORT` naar `HA_IP`. Gebruik in Home Assistant onder `http` de opties `use_x_forwarded_for: true` en `trusted_proxies` met uitsluitend het werkelijke bronadres van de proxy als vertrouwd. Controleer dat adres, omdat containernetwerken het kunnen vertalen. Vraag akkoord voor de benodigde herstart. Het stuk van proxy naar Home Assistant is bij HTTP onversleuteld.

Een filter op `LAN_SUBNET` is alleen betrouwbaar als de proxy het echte clientadres ziet. Controleer dit, en controleer ook IPv6 en de NAS-firewall.

**Verificatie** Geldig certificaat zonder overslaan van controles, aanmeldscherm bereikbaar, liveverbinding werkt, toegang van buiten geweigerd. Schakel geen apparaten als test. **Herstel** Zet vorige proxyconfiguratie en afzonderlijk de Home Assistant-instelling terug.

### Fase 5, bewaking, melding en beheer

Laat Kuma Home Assistant en de startpagina controleren op statuscode én trefwoord. Publiceer het beheer niet op het LAN als dat niet hoeft. Gebruik loopback met een SSH-tunnel of een aparte beperkte beheerroute. Maak direct het beheeraccount. Scheid gewone bediening, NAS-beheer en containerbeheer met eigen accounts en MFA waar mogelijk.

Voor meldingen kan een klein script Kuma alleen lezen en een minimale pagina maken met tijd en één vaste status uit `up`, `ha_down`, `platform_down`, `both_down` of `unknown`. Laat alleen Home Assistant die ophalen. De Scrape-integratie valideert vorm en leeftijd, hooguit 90 seconden. Ververs de sensor elke 30 seconden. Meld na twee minuten storing en meld herstel na 30 seconden stabiel `up`. Het databaseschema van Kuma kan per versie wijzigen, dus test het opnieuw na updates. `meet.py` vervangt deze koppeling niet.

Kuma kan uitval van zijn eigen host niet melden, en Home Assistant niet zijn eigen uitval. Kies daarom eventueel een onafhankelijke bewaker.

**Verificatie** Simuleer een storing en herstel en controleer ontvangst op het toestel. **Herstel** Schakel alleen de nieuwe automatisering en meting uit.

### Fase 6, optioneel AdGuard en Unbound

Gebruik bij voorkeur een aparte, altijd actieve host met vast adres. Laat clients naar AdGuard vragen, AdGuard naar Unbound en Unbound recursief naar internet met DNSSEC-controle. Wijs Unbound nooit terug naar AdGuard of de router die naar AdGuard doorstuurt. Geef de DNS-host zelf een onafhankelijke resolver, zodat opstarten en updates niet van zijn eigen containers afhangen.

Controleer of poort 53 al in gebruik is en schakel geen NAS-resolver op goed geluk uit. Sta alleen LAN-vragen toe en bescherm het beheer. Voeg de lokale naam toe en test via UDP en TCP, inclusief filtering en DNSSEC. Test eerst met één client. Wijzig pas daarna met akkoord de DHCP-DNS en controleer IPv4 en IPv6.

Een tweede gewone resolver verhoogt de beschikbaarheid maar kan filtering omzeilen en is geen gegarandeerde volgorde. Laat de eigenaar kiezen. **Herstel** Zet eerst de oude DHCP-instelling terug, vernieuw de clients en stop daarna pas de DNS-diensten.

### Fase 7, optioneel Tailscale

Gebruik alleen een ondersteunde client. Begin met een privépagina die uitsluitend status toont, via Tailscale Serve. Geen Funnel, subnetroute, beheer of Home Assistant-link zonder nieuw besluit. Laat de eigenaar zelf aanmelden. Voorkom dat de DNS-host Tailscale-DNS overneemt en zo een lus maakt. HTTPS-certificaatnamen kunnen in openbare transparantielogs verschijnen, dus kies neutrale namen.

**Verificatie** Test vanaf mobiele data en controleer toegangsregels. **Herstel** Zet Serve uit en meld alleen dit nieuwe apparaat af.

### Fase 8, optioneel PostGIS

Alleen bij een echte toepassing met ruimtelijke gegevens. Plaats de database op lokale opslag in een intern netwerk, zonder gepubliceerde poort. Gebruik geheimen buiten Git en de webroot en een toepassingsaccount met minimale rechten. Controleer het datapad voor de gekozen PostgreSQL-hoofdversie.

**Verificatie** Controleer gezondheid, extensieversie en behoud na herstart van de container. Maak een dump met `pg_dump` en herstel die in een nieuwe lege testdatabase. Vergelijk extensies, tabellen en aantallen. **Herstel** Stop toepassingsschrijfacties en herstel in een nieuw volume. Overschrijf het origineel niet.

### Fase 9, back-up en herstart

Plan dumps, configuratie, CA-data, Kuma-data en Home Assistant-back-ups. Bewaar versies versleuteld op een tweede doel en bewaar de herstelsleutel apart. Controleer checksums en vrije ruimte. Voer een geïsoleerde herstelproef uit. Test met akkoord een herstart van elke host.

## Alle datastromen

| Bron en doel | Gegevens | Grens |
|---|---|---|
| Browser naar Caddy | Pagina en status via HTTPS | Alleen LAN |
| Browser via Caddy naar Home Assistant | Aanmelding en bediening | Geen inhoud loggen |
| Statusproducent naar webroot | Tijd en drie statussen | Beperkte schrijfrechten |
| Kuma naar diensten | Bereikbaarheidsproeven | Interne route |
| Statusscript naar Kuma-data | Laatste resultaten | Alleen lezen |
| Home Assistant naar Scrape-pagina | Tijd en vaste status | Alleen Home Assistant |
| Home Assistant naar meldingsdienst en telefoon | Vaste meldtekst | Kan internetdienst gebruiken |
| Client naar AdGuard, Unbound en internet | DNS-vragen | Logbewaring beperken |
| Tailscale-apparaat naar statuspagina | Privéstatus en netwerkmetadata | Tailnetregels |
| Toepassing naar PostGIS | Query's en gegevens | Intern netwerk |
| Diensten naar NAS en tweede doel | Back-ups | Versleuteld en beperkt |
| Hosts naar leveranciers | Updates, tijd en images | Uitgaand, geen ingang |
| Beheerder naar hosts | Beheeropdrachten | Versleuteld, beperkt |

## Belangrijkste risico's

- Verouderd OS of defecte schijf. Gebruik de beslisboom en vervang hardware.
- Geheugentekort verstoort bestandsdiensten. Meet na iedere toevoeging.
- Poortconflict sluit beheer uit. Controleer vooraf en houd fysieke toegang beschikbaar.
- DNS-uitval raakt alle apparaten. Bewaar de oude instellingen offline.
- WAN-blootstelling via router, IPv6 of UPnP. Test van buiten.
- Containerbeheer geeft vaak rootrechten. Laat Portainer weg als het weinig toevoegt.
- Eén apparaat blijft één storingspunt. Een groene status bewijst niet dat lampen of wifi werken.

## Acceptatie

Lever pas op als de gekozen onderdelen aan het volgende voldoen.

- [ ] Inventaris en keuze uit de beslisboom zijn onderbouwd.
- [ ] NAS-webbeheer en bestaande bestandsdiensten werken nog.
- [ ] Er is geen WAN-toegang tot beheer, DNS, database of webdiensten.
- [ ] HTTPS werkt op de gekozen echte apparaten zonder waarschuwing.
- [ ] Oude status wordt onbekend en storingen worden juist getoond.
- [ ] Melding en herstel zijn op het toestel ontvangen.
- [ ] DNS heeft geen lus en het terugvalgedrag is uitgelegd.
- [ ] Back-up en herstel zijn daadwerkelijk getest.
- [ ] Gedrag na herstart is gecontroleerd.
- [ ] Geheugen, opslag en temperatuur blijven onder normale belasting aanvaardbaar.
- [ ] Beheerder heeft versies, digests, instellingen zonder geheimen en herstelstappen ontvangen.

Sluit af met drie lijsten, namelijk bewezen, open en bewust niet gebouwd. Noem een niet-uitgevoerde test nooit geslaagd.
