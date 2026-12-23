# Eerst AdGuard Home op één telefoon

Je kunt beginnen met het filter, ook als je geen domotica gebruikt. Bekijk in de [gids](EZ-Platform.pdf) op pagina 2 en 3 wat de telefoon vraagt en op pagina 4 en 5 hoe Proxmox en Docker samenwerken.

## Wat gebeurt er als je een artikel opent?

De browser vraagt via DNS het adres van een website op. Voor advertenties en volgsystemen vraagt hij vaak aanvullende adressen op. AdGuard Home vergelijkt die namen met de filterlijsten. Unbound zoekt toegestane externe namen op. Daarna haalt de browser zelf de toegestane inhoud op. De webpagina loopt dus niet door AdGuard.

In het voorbeeldhuis gebruiken we AdGuard DNS filter en OISD Small. OISD Small blokkeerde in onze proef vier extra reclameadressen. Dat is geen percentage van alle advertenties. Reclame vanaf dezelfde naam als de video of het artikel is moeilijk apart te blokkeren. Cookies en toestemmingsvensters kunnen blijven staan. Op mobiele data geldt de wifi-instelling niet.

## Waar draait wat?

| Wat wil je doen? | Open in het voorbeeldhuis | Daar vind je |
|---|---|---|
| Geheugen verdelen of een hele omgeving herstellen | Proxmox VE | De fysieke host met twee VM’s en twee LXC-containers |
| Een geblokkeerde website onderzoeken | AdGuard Home in LXC 102 | Filterlijsten, eigen regels en lokale namen. Unbound draait hier ook |
| De containers van het platform bekijken | Portainer CE op VM 120 | De Docker-omgeving van de Debian-VM |
| De lamp bedienen | Home Assistant in VM 100 | Apparaten en automatiseringen |
| Op afstand de status zien | Privéverbinding via LXC 101 | Tailscale voor toegelaten apparaten |

Proxmox beheert de vier omgevingen. Binnen VM 120 beheert Docker de apps. Compose beschrijft de gewenste inrichting. Portainer geeft daar een beheerscherm voor. Caddy ontvangt HTTPS-verzoeken, Homepage toont beheerinformatie en Uptime Kuma controleert bereikbaarheid. Als alleen Kuma opnieuw start, blijven Caddy en het DNS-filter beschikbaar. Valt de fysieke host uit, dan vallen de vier omgevingen samen weg.

De nummers horen bij dit voorbeeld. Neem ze op een bestaande host nooit blind over. De [Compose-sjabloon](bouw/compose.yaml.in) bouwt uitsluitend de applicatielaag. De DNS-dienst staat apart in de [DNS-handleiding](bouw/dns/README.md). Wie alleen AdGuard wil, heeft geen Proxmox, Docker, Home Assistant of Portainer nodig.

## Geef dit aan je AI

> Lees deze map. Mijn eerste doel is AdGuard Home op één wifi-apparaat. Inventariseer alleen-lezen de NAS en de router. Controleer ondersteuning, processor, geheugen, beschikbaarheid tijdens slaapstand, bestaande DNS-diensten en poort 53 voor TCP en UDP. Vergelijk een ondersteunde NAS met een aparte kleine Linux-computer. Als er al Proxmox is, overweeg dan een aparte LXC. Laat zien wat je kunt hergebruiken, waar de instellingen bewaard blijven, hoe je teruggaat en welke gegevens nog ontbreken. Stop na het voorstel. Vraag geen wachtwoorden in de chat.

De uitgewerkte DNS-route gebruikt een aparte Debian-omgeving. Voor een fabrikantenspecifieke NAS of Docker-variant moet de AI de installatie en opslagpaden eerst voor het eigen model uitwerken. Installeer Proxmox nooit zomaar over een NAS met gegevens.

## Proef na akkoord

1. **Voorbereiden.** Noteer de oude DNS-instelling van het testapparaat en hoe je de router rechtstreeks bereikt. Bewaar een kopie van de instellingen. Laat de router DHCP verzorgen en wijzig de netwerkbrede DNS nog niet.
2. **Filter opbouwen.** Volg de DNS-handleiding. Gebruik een vast intern adres, beperk DNS tot het eigen netwerk en houd beheer afgeschermd. Begin met één lijst. Test een toegestane naam via AdGuard en via Unbound.
3. **Filter aantonen.** Kies één testapparaat. Controleer eerst dat de gereserveerde voorbeeldnaam `example.org` een adres oplevert. Voeg tijdelijk alleen voor de geïsoleerde proef de regel `||example.org^` toe. Controleer na het verlopen van de cache of de telefoon de blokkade krijgt terwijl een andere gewone site opent. Verwijder de regel meteen en controleer herstel. Een vraag rechtstreeks aan de DNS-server bewijst nog niet dat de browser hem standaard gebruikt.
4. **Dagelijks gebruik testen.** Controleer aanmelden, nieuws, video en veelgebruikte apps. Voeg desgewenst OISD Small toe en herhaal. Werkt iets niet meer, draai eerst de laatste wijziging terug. Maak daarna hoogstens een gerichte uitzondering.
5. **Omwegen controleren.** Bekijk ook IPv6, privé-DNS, browser-DNS, VPN en de tweede DNS-server. De router als tweede server kan filtering omzeilen, ook zonder storing. Een tweede onafhankelijke gefilterde resolver is een optie als consequent filteren belangrijk is.
6. **Beslissen.** Ga alleen na akkoord verder met DHCP voor de hele woning. Controleer na leasevernieuwing de werkelijk gebruikte resolver. Bij problemen herstel je de genoteerde waarden en controleer je opnieuw de lokale namen en websites. Laat een proef zonder geslaagde herstelcontrole niet actief staan.
