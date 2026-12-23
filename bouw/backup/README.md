# NAS-back-up met Restic

Voor het gegenereerde Linux-platform met Home Assistant. Maak vóór gebruik een exclusieve stagingmap. Kies bewust MET_DB=ja bij het lokale databaseprofiel of MET_DB=nee wanneer dat profiel werkelijk ontbreekt. Zonder database slaat de export de databasebestanden over en weigert hij oude db.dump of rollen.sql. Een database op een andere host vereist daar een eigen geteste back-up. Bij een bestaande database mag je de controle niet uitschakelen om een storing te omzeilen. De statische demo alleen heeft deze module niet nodig.

Voor een nieuwe Linux-installatie. Nodig: Restic, Bash, util-linux en een apart NAS-doel via NFS of SMB. Voer alles uit als root.

## Inrichten

1. Mount de NAS blijvend. Maak na controle op het doel een leeg bestand `.nas-backup-doel` in de hoofdmap van de mount.
2. Zet `backup.sh` in `/usr/local/lib/nas-backup/`, de units in `/etc/systemd/system/` en kopieer `backup.env.voorbeeld` naar `/etc/nas-backup/backup.env`.
3. Vul alle waarden in. Gebruik absolute paden; `DB_DUMP` en `HA_EXPORT` zijn bestandsnamen binnen `EXPORT_DIR`. De repository ligt onder de mount. `STATE_DIR` is een bestaande lokale map, leesbaar voor de beheermeting.
4. Maak een wachtwoordbestand buiten export en NAS, met modus `0600`. Bewaar een tweede exemplaar veilig buiten beide hosts. Zonder wachtwoord is herstel onmogelijk.
5. Laad de instellingen en initialiseer eenmalig:

```bash
set -a; . /etc/nas-backup/backup.env; set +a
restic init
```

## Export klaarzetten

Het meegeleverde export.sh levert bij MET_DB=ja een databasedump met rollen en in beide profielen een platformarchief en een volledige Home Assistant-back-up. Kopieer nooit live databasevolumes. Bewaar de HA-herstelsleutel apart.

export.sh houdt tijdens het exporteren `flock` op `STATE_DIR/backup.lock`, en:

1. verwijdert eerst `KLAAR`;
2. schrijft de gekozen exports en stopt bij elke fout;
3. maakt `SHA256SUMS` met relatieve namen;
4. schrijft als laatste iets in `KLAAR`, bijvoorbeeld de datum.

Links, lege of verouderde exports worden geweigerd. Versheid bewijst niet dat de inhoud klopt.

## Gebruik en planning

```bash
bash /usr/local/lib/nas-backup/backup.sh backup
bash /usr/local/lib/nas-backup/backup.sh check
bash /usr/local/lib/nas-backup/backup.sh rotation-plan
```

Pas na geslaagde `backup` én `check` krijgt `STATE_DIR/backup.at` de starttijd van die back-up in Unix-seconden. `check` leest een steekproef van 5% van de data.

Test eerst handmatig. Plan de export ruim vóór 03:30 en activeer daarna:

```bash
systemctl daemon-reload
systemctl enable --now nas-backup.timer
journalctl -u nas-backup.service
```

Bewaak de ouderdom van `backup.at`; er is geen ingebouwde melding.

## Optionele rotatie

Niets wordt automatisch verwijderd. Bekijk eerst `rotation-plan`. Na akkoord, en met geladen instellingen, kun je bewust zelf uitvoeren:

```bash
restic forget --tag nas-export --group-by host,tags \
  --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
restic check
```

Dit verwijdert gegevens definitief. Controleer vooraf de mount.

## Herstel op een afzonderlijke host

Installeer daar Restic en het script, mount de NAS (bij voorkeur alleen voor deze host schrijfbaar, want Restic plaatst een slot) en breng het wachtwoord veilig over. Vul de eerste drie instellingen in en laad ze. Kies een snapshot-ID:

```bash
restic snapshots --tag nas-export
mkdir /root/hersteltest
bash /usr/local/lib/nas-backup/backup.sh restore SNAPSHOT_ID /root/hersteltest
```

De doelmap moet leeg zijn. De bestanden staan daaronder met hun oorspronkelijke pad. Voer in de herstelde exportmap `sha256sum -c SHA256SUMS` uit. Herstel de dump met `pg_restore --exit-on-error` in een nieuwe lege testdatabase en vergelijk tabellen en aantallen. Herstel HA in een geïsoleerde testinstantie en controleer aanmelden en configuratie. Noteer datum, snapshot en uitkomst. Herhaal dit periodiek; alleen `check` bewijst geen bruikbaar herstel.

## Koppeling aan de volledige voorbeeldinstallatie

Voer scripts uitsluitend uit vanuit een door root beheerde map. Kies een lokale versleutelde stagingmap met ruimte voor de archieven. Geef de NAS en de webserver geen toegang tot deze map. De gedeelde map op de NAS bevat alleen de versleutelde Restic-repository. Gebruik een eigen repository voor dit project. Laat eerst een testback-up en herstel naar een andere host slagen.

- Gebruik voor de meegeleverde export precies EXPORT_DIR=/var/lib/ez-export (nieuw, root, 0700), STATE_DIR=/opt/ez, DB_DUMP=db.dump en HA_EXPORT=ha.tar. HA_BRON is het absolute pad naar een al voltooide, verse, volledige HA-back-up op deze Linux-host. Schrijf alleen vertrouwde absolute paden zonder spaties of shelltekens in het root-beheerde omgevingsbestand. Laat nooit een NAS-gebruiker dit bestand schrijven.
- Configureer in Home Assistant een eigen back-upschema en lever het voltooide tar-archief veilig aan op HA_BRON. Gebruik een eigen afgeschermde share met alleen het benodigde exportrecht of kopieer handmatig. Bewaar het HA-herstelpakket apart. Ontbreekt een verse bron of de gekozen database, dan stopt dit volledige profiel. Ontwerp bij een beperkte installatie eerst een eigen verplichte bestandslijst.
- Installeer export.sh en koud.sh naast backup.sh. Laad de variabelen zoals boven. Bij een goedgekeurd onderhoudsvenster maakt `bash /usr/local/lib/nas-backup/koud.sh AKKOORD` een consistente kopie met CA-sleutels en beheerdata. Dit onderbreekt de webdiensten tijdelijk. Controleer onmiddellijk daarna de oorspronkelijke diensten en hun status. Bij een onderbreking kun je die diensten met Compose start opnieuw starten. Maak deze extra kopie bij ingebruikname en na beheerwijzigingen. Breng de DNS-kopie zo nodig versleuteld over als dns.tgz. Controleer de ouderdom van beide afzonderlijk. De dagelijkse tijdstempel geldt alleen voor de verplichte exports.
- Voer daarna `bash /usr/local/lib/nas-backup/export.sh` uit. Dit schrijft de vaste bestanden opnieuw, inclusief SHA256SUMS en KLAAR. Automatiseer na acceptatie door in de service vóór de eerste ExecStart een regel `ExecStart=/usr/bin/bash /usr/local/lib/nas-backup/export.sh` te plaatsen. Voer daemon-reload uit. Een mislukte export stopt de keten. Voorkom parallel onderhoud. Controleer na afloop backup.at en de logboeken.
- Herstel eerst naar een aparte machine zonder toegang tot de woning. Inspecteer de archiefpaden, pak platform.tgz en de gewenste koude kopie uit buiten productie. Neem geen oude beheerwachtwoorden aan. Herbouw het cluster met dezelfde versies. Controleer rollen.sql handmatig, maak alleen benodigde ontbrekende rollen aan en stel nieuwe wachtwoorden in. Maak een lege database uit template0, herstel db.dump, beperk CONNECT opnieuw en test rechten, extensies en data. Herstel de HA-export zonder actieve radio's of woningnetwerk. De nieuwe server krijgt eigen sleutels of een gecontroleerde overdracht van de oude CA. Bewaar de vorige omgeving intact tot acceptatie.

## Automatisch profiel na de eerste handmatige proef

Gebruik een eigen, afgeschermde HA-netwerkopslag voor automatische volledige back-ups (bijvoorbeeld dagelijks 01.00 uur). Geef HA alleen toegang tot die share en koppel haar op de exporthost alleen-lezen met een eigen leeg mountpoint. Gebruik geen submap van de Restic-repository. Zet HA_BRON op de absolute map van de tar-bestanden. Installeer selecteer.py naast export.sh. De nieuwste gewone tar moet vijf minuten stabiel en leesbaar zijn. Het script weigert lege, onvolledige of te oude aanvoer. Een vaste bestandsnaam werkt ook. Test de levering eerst met een echte geplande HA-back-up en de juiste herstelsleutel.

Plan de optionele koude kopie uitsluitend na expliciete toestemming voor een periodieke onderbreking. Installeer daarvoor koud.sh naast export.sh en plaats vóór de exportregel in de service de volgende opdracht. Zonder deze regel blijft koud onderhoud handmatig.

    ExecStart=/usr/bin/bash -ec 'if [ "$(date +%%u)" = 7 ]; then exec /usr/bin/bash /usr/local/lib/nas-backup/koud.sh AKKOORD; fi'

Gebruik de regel vanuit de unit met systemd-procentescaping. Controleer in dat geval dat een zondagse kopie beschikbaar is. Laat DNS-kopieën bij voorkeur tijdens apart onderhoud draaien. Plaats een geverifieerd archief met behoud van de tijd en modus 0600 als /var/lib/ez-export/dns.tgz vóór export onder hetzelfde slot. Zet CONTROLE_KOUD en CONTROLE_DNS alleen op ja voor geactiveerde onderdelen. Installeer leeftijd.sh naast backup.sh en activeer na daemon-reload ook ez-leeftijd.timer. Inspecteer ieder uur de servicestatus of laat een onafhankelijke bewaker systeemfouten melden. Een mislukking na 36 uur zonder gecontroleerde back-up of 192 uur zonder gekozen extra kopie is zichtbaar als gefaalde unit. Deze controle verzendt zelf geen pushbericht. Het is geen bewijs dat een herstel lukt.

Na herstel van ez_data als databasebeheerder ook db/na-herstel.sql uitvoeren vanuit de database ez_data, met beide rollen aanwezig. Controleer opnieuw de app-rechten op een andere database en stel nieuwe rolwachtwoorden in.
