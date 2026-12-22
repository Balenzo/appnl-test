# Bal Enzo Darts V7.10.11 – League met app-accounts

- Inschrijven voor de Bal Enzo League kan rechtstreeks met een bestaand app-account.
- Een apart `club_players`-profiel is niet langer vereist voor League-inschrijving, League-wedstrijden of de League-kalender.
- League-deelnemers krijgen een afzonderlijke interne identiteit in `league_players`; bestaande UUID's worden bij migratie behouden zodat League-historiek en betalingen blijven verwijzen naar dezelfde deelnemer.
- De League-beheerpagina gebruikt app-accounts bij het handmatig indelen en beheren.
- De bestaande 4-cijferige tablet-PIN blijft behouden voor bestaande deelnemers; nieuwe deelnemers kunnen hun PIN instellen vanuit de League-inschrijvingspagina.
- Het loskoppelen/verwijderen van een clubspelersprofiel wist de League-identiteit, League-wedstrijden of gedeelde PIN niet.
- Ladder en Challenge blijven werken met hun bestaande `club_players`-identiteit.
- De optionele ADO-koppeling wordt op het app-account opgeslagen en gesynchroniseerd met het League-profiel; er is geen clubspelersprofiel vereist.
