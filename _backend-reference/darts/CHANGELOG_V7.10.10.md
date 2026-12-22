# Bal Enzo Darts V7.10.10

- Beheerders kunnen in een League-draft individuele ingeschreven spelers verwijderen.
- Verwijderen haalt uitsluitend de League-inschrijving en de bijbehorende draft-betaling weg; het app-account en het clubspelersprofiel blijven behouden.
- Beheerders kunnen een volledige League-draft verwijderen. Dit kan alleen zolang er nog geen League-rondes of wedstrijden bestaan.
- De verwijderacties worden opgenomen in de auditlog.
- Service-worker cacheversie verhoogd naar V7.10.10.

## Database
Voer `V7.10.10_League_Beheer.sql` éénmalig uit in Supabase SQL Editor, na de eerdere V7.10.9-migratie.

## Pushmeldingen
De bestaande `push-config.js` bevat nog geen publieke VAPID-sleutel. Pushmeldingen kunnen daarom nog niet geactiveerd worden; daarvoor is eerst de club-VAPID-configuratie nodig.
