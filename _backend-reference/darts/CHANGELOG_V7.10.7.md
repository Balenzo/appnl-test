# Bal Enzo Darts V7.10.7 – Best of 17

## Wijzigingen
- Alle zichtbare Best-of-keuzelijsten uitgebreid van maximaal 9 naar maximaal 17 legs.
- Beschikbare keuzes: 1, 3, 5, 7, 9, 11, 13, 15 en 17 legs.
- Dit geldt voor nieuwe kalender-Challenges, het gewone Challenge-scherm, directe tablet-Challenges, training met statistieken en Vrij spelen (2, 3 of 4 spelers).
- De secundaire Club Darts Challenge-weergave gebruikt dezelfde reeks.
- Bestaande standaardkeuze (5 legs) is behouden.
- Cricket blijft een afzonderlijk speltype en gebruikt geen Best-of-legs-instelling.
- Service-worker-cache verhoogd naar `balenzo-darts-v7.10.7`.

## League en Dartsladder
League- en Dartsladderwedstrijden krijgen hun wedstrijdformaat uit de competitie-/seizoensinstellingen. De bestaande database accepteert Best of 17 (en tot 31). Al gegenereerde wedstrijden/seizoenen worden niet automatisch gewijzigd. Voor een nieuw schema moet `best_of: 17` in de betreffende competitie-instellingen staan voordat de wedstrijden worden gegenereerd.

## Database
Geen nieuwe SQL-migratie nodig. De bestaande Challenge-, tablet-Challenge- en Vrij-spelen-RPC's accepteren oneven waarden van 1 tot en met 31. De `darts_matches.best_of`-constraint laat eveneens 1 t/m 31 toe.
