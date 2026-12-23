# Technische bijlage bij het AI-bouwplan

## De oorspronkelijke inrichting op 23 december 2026

De tabel beschrijft de bestaande toewijzingen op één Proxmox-computer. Maak deze gasten niet klakkeloos na op een NAS. Een LXC deelt de kernel van zijn host. Een Docker-container in de platform-VM is een ander niveau.

| Omgeving | vCPU | Geheugen | Schijfbudget | Rol |
|---|---:|---:|---:|---|
| Home Assistant OS | 2 | 6096 MiB | 32 GiB | Woning, automatiseringen en gekoppelde hardware |
| Linux-VM | 2 | 4096 MiB | 48 GiB | Docker, startpagina, beheer, bewaking, databank |
| DNS-LXC | 1 | 512 MiB | 8 GiB | AdGuard Home en Unbound |
| Tailscale-LXC | 1 | 512 MiB | 4 GiB | Alleen de privéstatus |
| Fedora-pc | apart | eigen | eigen | Beheer via SSH-tunnels en externe kopieën |

De router reserveert de bestaande adressen van host, gasten en beheercomputer. De vier gasten starten automatisch volgens hun instellingen. Een volledige herstart van de host is nog niet beproefd. Start bij een nieuwe installatie met een herstelbaar beheerpad op IP en zonder afhankelijkheid van eigen DNS.

## Functionele grenzen

- **Bewoners** openen via HTTPS de statische pagina op 443. De aparte HA-ingang op 8443 geeft verkeer inclusief WebSocket door aan Home Assistant op 8123. In de referentie loopt het laatste stuk via HTTP op het eigen LAN. Overweeg versleuteling tot de dienst bij een gedeeld netwerk. Behoud directe lokale noodtoegang.
- **Beheer** loopt via SSH-tunnels naar afgeschermde diensten. Homepage is het aparte beheeroverzicht, Portainer CE beheert Docker. Zet dit niet in het bewonersdashboard. Docker-sockettoegang kan volledige hostcontrole geven. Geef de website geen toegang tot die socket.
- **De status voor bewoners** bevat alleen de vier hieronder genoemde velden. CPU, geheugen, opslag en back-uptijden horen op een aparte beheerroute. De oorspronkelijke statusproducent leest hoststatistieken en een apart bestand met kopietijden. Ontbrekende of oude gegevens zijn onbekend. Het meegeleverde lichte voorbeeld laat de beheercijfers weg.
- **Meldingen** lopen onafhankelijk van de bewonerspagina. Kuma controleert twee pagina's elke minuut. Een aparte taak vertaalt de meest recente resultaten naar een minimale pagina. Alleen Home Assistant mag die ophalen. Gebruik een eigen notificatieactie op een gekoppelde telefoon. Test met een nagebootste storing op een proefbron en herstel die automatisch. De oorspronkelijke proef leverde zowel een storingsbericht als herstelbericht op.
- **DNS** gaat vanaf de client via TCP of UDP 53 naar AdGuard, dan op dezelfde DNS-host via loopback 5335 naar Unbound. Lokale namen gaan in de referentie naar de router. Recursieve publieke vragen gaan niet terug naar die lokale zone. De router deelt via DHCP AdGuard en zichzelf uit. De tweede server kan ook bij een gezonde eerste worden gekozen. In de proef bleef de beheercomputer na herstel de tweede server gebruiken. Kies bij verplichte filtering twee onafhankelijke gefilterde resolvers.
- **Filterbeleid** begon met AdGuard DNS filter, daarna OISD Small. Querylog en statistieken bleven uit. Vergelijk voor en na op een telefoon en computer lokale namen, gewone websites, aanmelden, pushberichten, streaming en winkelen. Een DNS-antwoord bewijst geen geslaagde betaling. Bij een probleem schakel eerst de laatste toevoeging uit.
- **Opslag** gebruikt PostgreSQL 17 met PostGIS als basis voor latere apps. Een database per app, minimale runtime-rol en apart migratieaccount. Test dat de ene rol geen verbinding krijgt met de andere database. Geen database nodig voor dit voorbeeld.
- **Herstel** gebruikt in de referentie gastarchieven en een losse database-export. Tijdelijk elke drie dagen een set, maximaal twee lokale en vijf externe versies per gast als ruimte het toelaat. Gecontroleerde kopie en somvergelijking vóór rotatie. Het terugzetten zonder starten is bewezen. De eerste geplande nachtcontrole van alle vier samen staat nog open. Kies op de NAS eigen aantallen na een volledige meting inclusief tijdelijke kopie, schrijfgroei en herstelruimte. Plan een proefherstel buiten het productienetwerk.

## De demo aanbieden op een testcomputer

Een recente Python 3 op de computer volstaat. Open een terminal in de uitgepakte hoofdmap. De volgende opdracht bindt alleen lokaal. Kies een andere vrije hoge poort als deze bezet is.

    python3 -m http.server 8765 --bind 127.0.0.1 --directory voorbeeld/www

Open http://127.0.0.1:8765/ op diezelfde computer. Stop met Ctrl+C. Gebruik dit uitsluitend als voorbeeld op de computer. Publiceer nooit het hele pakket en gebruik deze proefserver niet als permanente webserver.

## Van voorbeeld naar eigen site

1. Werk met een kopie. Verander in index.html uitsluitend de bestemming uitleg.html in de gevalideerde eigen HTTPS-link voor Home Assistant. Verwijder daarna het woord voorbeeld en pas de gebruikstip aan. Zonder HA laat je de uitleg staan. Kies de lokale tijdzone in app.js.
2. Bied alleen www aan vanuit een aparte webroot. Schakel directory-indexen en schrijven via de website uit. Sta alleen GET en HEAD toe op de statische site. Pas die beperking niet toe op de aparte HA-proxy. Zet caching voor status.json uit.
3. Test op een vertrouwd apparaat de naam, het certificaat, de knop, de terugknop en de status. Controleer dat meet.py, configuraties en beheerpagina’s onbereikbaar zijn via de bewonerssite.
4. Gebruik desgewenst meet.py op een onderhouden Linux-host met Python 3.10 of hoger. De onderstaande shellvariabelen stel je eerst lokaal in. HA_URL en DASH_URL zijn volledige HTTPS-adressen zonder geheimen. DASHBOARD_NAAM is de hostnaam zonder poort, PROXY_IP het verwachte IPv4-adres. WERKMAP is een lokale kopie van www op de meetcomputer. Voeg de geverifieerde publieke CA zo nodig toe aan de vertrouwde certificaten van die computer. Schakel TLS-controle niet uit.

    ```sh
    python3 voorbeeld/meet.py --www "${WERKMAP:?}" \
      --ha "${HA_URL:?}" --platform "${DASH_URL:?}" \
      --naam "${DASHBOARD_NAAM:?}" --ipv4 "${PROXY_IP:?}"
    ```

Zonder Home Assistant laat je het hele argument `--ha` inclusief de waarde weg. Het volledige Compose-profiel vereist wel een eigen Home Assistant.

5. Het programma voert één meting uit. Het controleert HTTP 200 en de exacte paginatitels Home Assistant en EZ Thuis binnen de eerste 128 KiB. Het volgt geen omleidingen. Pas bij afwijkende titels eerst de test aan. De DNS-proef gebruikt de systeemresolver en bewijst niet welke DNS-server antwoordde. Ontbrekende doelen geven null. Een mislukte verbinding geeft false. Een geslaagde programma-uitvoering kan dus een storing rapporteren.
6. Laat een lokale timer iedere 30 seconden één meting uitvoeren, met een harde looptijdgrens en zonder overlappende taken. Vervang alleen status.json atomair op hetzelfde volume. Maak bij een aparte NAS een afgeschermde uploadmap en laat een lokale taak alleen geldige status naar de webroot overzetten. Geef de meetcomputer geen algemene schrijfrechten op de webroot.
7. Test de lokale kopie met verse synthetische waarden. Bij drie keer true verschijnt groen, bij een false een storing en bij null zonder fout onbekend. Een tijdstempel van 0 moet altijd onbekend tonen. Controleer na stoppen van de timer dat een groene status na 150 seconden plus maximaal één verversing verdwijnt. Herstel het originele bestand.

## Officiële naslag vóór installatie

Controleer per gekozen versie de systeemvereisten, wijzigingslog en ondersteuning van de fabrikant. Begin bij de [Home Assistant-installatie](https://www.home-assistant.io/installation/), [HTTP-integratie](https://www.home-assistant.io/integrations/http/), [Caddy](https://caddyserver.com/docs/), [Compose](https://docs.docker.com/compose/), [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome/wiki), [Unbound](https://unbound.docs.nlnetlabs.nl/), [Tailscale DNS](https://tailscale.com/docs/reference/dns-in-tailscale) en [PostgreSQL-back-ups](https://www.postgresql.org/docs/17/backup.html).
