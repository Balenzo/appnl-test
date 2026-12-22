# Bal Enzo Darts V7.10

Gebaseerd op `Bal_Enzo_Darts_V7.9.2_Kalenderfix.zip`.

## Nieuw

- League- en aanvaarde Challenge-wedstrijden kunnen vanuit de eigen bordkalender worden ingepland.
- Een speler doet een voorstel voor bord, datum, uur en speelduur. Het voorstel is nog geen definitieve boeking.
- De tegenstander ontvangt een pushmelding (wanneer pushmeldingen voor die speler zijn geactiveerd) en kan het voorstel in de kalender goedkeuren of weigeren. Aantikken opent de juiste appsectie. De voorsteller kan een openstaand voorstel intrekken.
- Pas na goedkeuring door de tegenstander wordt een definitieve kalenderboeking aangemaakt. De eerste speler heeft zijn akkoord gegeven door het voorstel zelf te versturen.
- Server-side transactie-locks controleren het bord, beide spelers en de wedstrijd. Zowel definitieve boekingen als openstaande voorstellen worden op overlappende tijden gecontroleerd. Uitgestelde/geannuleerde wedstrijden en ingetrokken Challenges geven hun oude kalenderboeking automatisch vrij.
- De agenda toont openstaande voorstellen afzonderlijk van definitieve reservaties.
- De eigen Bal Enzo-kalender blijft beschikbaar wanneer de ADO-Worker geen antwoord geeft. Reeds opgeslagen ADO-thuismatchblokkeringen blijven zichtbaar.
- Nieuw beheerdersonderdeel **League-betalingen**: vaste bijdrage van €10 per ingeschreven speler, betaaldatum en filter op seizoen, reeks en betaalstatus.
- Nieuwe inschrijvingen voor een League-seizoen krijgen automatisch een betaalregel met status 'openstaand'.

## Behouden

- Bestaande ADO-integratie en overige smartphonefuncties.
- De volledige tabletbestanden (`tablet.html`, `tablet.js`, `tablet.css`, `tablet-manifest.json`) zijn ongewijzigd overgenomen uit V7.9.2.
- V7.9.2 blijft als afzonderlijke fallback-zip beschikbaar; dit pakket overschrijft die zip niet.

## Database

Voer `supabase/sql/v7.10-kalender-reservaties-league-betalingen.sql` één keer uit in de Supabase SQL Editor vóór je de V7.10-frontend publiceert. De migratie bouwt voort op de V7.9-kalendertabellen en hergebruikt de bestaande `darts_matches`, `club_players`, `competition_seasons`, `league_entries`, `league_divisions`, `dartboards` en `board_blackouts`.

## Aandachtspunten

- Beide deelnemers moeten aan een actief clubspelersprofiel gekoppeld zijn; de tegenstander moet ook een appaccount hebben om het voorstel te kunnen beantwoorden.
- Pushmeldingen zijn afhankelijk van de reeds bestaande V7-pushinfrastructuur en de browsertoestemming van de ontvanger. De goedkeuringsaanvraag blijft daarnaast in de kalender zichtbaar.
- Een SQL-migratie kan in dit pakket statisch gecontroleerd worden, maar zonder verbinding met jouw Supabase-project kan niet worden bevestigd dat de migratie daar effectief is uitgevoerd of dat alle runtime-data overeenkomt.


## V7.10.1 – herstel klik op uur en vrij vak

- Een klik op het uur opent nu onmiddellijk het reservatieformulier met de beschikbare borden als keuze.
- Een klik op een vrij vak opent hetzelfde formulier met het aangeklikte bord al geselecteerd.
- Vrije vakken tonen expliciet **Vrij +** en zijn daardoor herkenbaar als actie.
- Het formulier verschijnt direct boven de agenda en brengt zichzelf duidelijk in beeld.
- Foutmeldingen (geen vrij bord, geen planbare wedstrijd of een serverfout) blijven zichtbaar in de kalender.
- Service-worker-cache verhoogd naar V7.10.1 zodat de aangepaste bestanden opnieuw geladen worden.


## V7.10.2 – herstel verdwijnend reservatieformulier

- Een vertraagde ADO-refresh kan een reservatieformulier niet langer overschrijven nadat de gebruiker een uur of vrij bord heeft geselecteerd.
- De kalendertekening controleert vlak vóór het vervangen van de agenda opnieuw of een reservatieflow geopend is. Dit vangt ook een ADO-refresh af die al bezig was op het moment van de klik.
- Een open formulier blijft zichtbaar terwijl de ADO-status op de achtergrond wordt bijgewerkt.
- Laden, geen beschikbare borden, geen planbare wedstrijd en serverfouten geven telkens een zichtbare melding met een sluitknop.
- De service-worker-cache is verhoogd naar V7.10.2 om oude kalenderbestanden te vervangen.


## V7.10.32
- Hersteld: de statische laptop-preview gebruikt nu dezelfde twee-spelersklasse als het live scorebord, zodat de grotere scoreweergave ook in de preview zichtbaar is.
- Cache- en assetversie bijgewerkt naar 7.10.32.
