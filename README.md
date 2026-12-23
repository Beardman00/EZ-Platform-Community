# EZ Platform voor thuis

**Vooral geïnteresseerd in minder reclame op de wifi?** Begin met [AdGuard Home op één telefoon](ADGUARD.md). Daar vind je de proef, de rol van Proxmox en Docker en een opdracht voor je AI. Bekijk ook pagina 2 tot en met 5 van de [gids](EZ-Platform.pdf). Bij deze keuze blijft de eerste fase beperkt tot de inventarisatie voor DNS. De overige diensten zijn optioneel.

Een startpagina voor het gezin, met afzonderlijk beheer, lokale naamopzoeking, bewaking en herstel. Deze bouwset helpt je een eigen installatie voorbereiden op of naast een oudere NAS.

1. Bekijk de [gids met afbeeldingen](EZ-Platform.pdf) en open [het beginpunt](START-HIER.md).
2. Probeer de demo lokaal uit door `voorbeeld/www/index.html` te openen. Het voorbeeld gebruikt fictieve gegevens.
3. Geef de volledige map aan je AI met de opdracht uit START-HIER. Begin bij de [inventarisatie](AI-BOUWPLAN.md). Een oude NAS kan ook uitsluitend de opslag verzorgen.
4. Lees vóór installatie de [uitvoergids](bouw/LEESMIJ.md) en [testgrenzen](GETEST.md).

## Controle zonder installatie

Voer vanaf de hoofdmap met Python 3.10 of hoger `python3 -B bouw/controle.py` uit. Met Node.js kun je ook `node bouw/ha/test.js` draaien. Deze tests starten geen productieomgeving.

## Houd je gegevens apart

Genereer alle instellingen, certificaten, exports en werkmappen buiten deze bronmap. Publiceer nooit de inhoud van een ingerichte host. Kies je eigen lokale adressen, maak accounts zelf aan en deel geen logboeken met codes. De voorbeeldadressen dienen uitsluitend voor een afgesloten proef.

De volledige opzet vraagt een onderhouden Linux-host, Docker met Compose, een afzonderlijke Home Assistant en een geschikte bestemming voor back-ups. De meegeleverde databasevariant vereist amd64. Elke optionele module heeft een eigen controle. Er is geen installatie met één klik.
