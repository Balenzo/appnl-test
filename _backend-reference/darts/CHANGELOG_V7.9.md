# Bal Enzo Darts V7.9.2 – kalenderfix

- Herstelt een JavaScript-fout in de dagagenda: een niet-bestaande variabele verhinderde dat de agendaweergave werd opgebouwd.
- Het uur 01:00 blijft niet boekbaar als eindgrens van de agenda.
- Service-worker-cache verhoogd naar V7.9.2.

# Bal Enzo Darts V7.9 – wijzigingen

## Bordkalender
- Dagweergave met twee kolommen: Bord 1 en Bord 2.
- Datumkiezer en vorige/volgende dag.
- Vrije vakken blijven visueel leeg.
- League- en Challengewedstrijden kunnen vanuit een leeg tijdvak worden ingepland.
- Een reservering wordt gekoppeld aan een bestaande League- of Challengewedstrijd; gewone oefenwedstrijden worden niet aangeboden.
- De boeking schrijft ook de datum en het dartbord terug naar de bestaande wedstrijd, zodat de tabletflow de wedstrijd kan herkennen.
- Databasecontrole voorkomt overlappende boekingen op hetzelfde bord en overlappende boekingen voor één van de spelers; transactielocks beschermen gelijktijdige pogingen.
- Thuismatchen van Bull-Enzo en Barbruurs blokkeren beide borden van 20:00 tot 01:00. ADO-datums worden door een beheerder gesynchroniseerd wanneer de kalender wordt geopend. Ontbrekende datums kunnen handmatig worden ingevoerd.

## Privéberichten
- Eén-op-één gesprekken tussen gekoppelde spelers.
- Gesprekkenlijst, tijdstippen, ongelezen teller en berichten versturen.
- RLS-beleid beperkt lezen tot de twee deelnemers.

## Onboarding
- Eerste-start uitleg over competities, promotie/degradatie, inschrijvingsgeld, statistieken en het koppelen van een bestaand clubspelersprofiel.
- Uitleg later opnieuw openen via Profiel.

## Bewust behouden
- PIN- en tabletbestanden niet aangepast.
- De tabletgemiddelden WG en LG die al in V7.8 aanwezig waren, zijn behouden.
- De grote dartbordfoto op de home-tegel is vervangen door een kleine lijntekening.
- Bestaande ADO-, club-, competitie- en scorebordbestanden zijn verder behouden.

## Installatie
Voer eerst `supabase/sql/v7.9-kalender-berichten-onboarding.sql` uit. Gebruik daarna `supabase/sql/controle-v7.9.sql` om de tabellen en RPC's te controleren. Upload pas daarna de frontend.

**Teststatus:** JavaScript-syntaxis is gecontroleerd. De SQL is niet uitgevoerd op de live Supabase-database en de boekingen, RLS en gelijktijdige boekingspogingen moeten nog met testaccounts in Supabase worden getest voordat V7.9 productie-klaar is.
