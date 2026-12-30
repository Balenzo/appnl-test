# Bal Enzo Club App – v0.10.10

## Automatische Pool- en Dartsspelersgroepen

- In **Groepen beheren** staan nu twee afzonderlijke standaardgroepen: **Poolspelers** en **Dartsspelers**.
- De leden worden automatisch ingedeeld op basis van `profiles.preferred_sport`.
- De groepskaarten tonen het aantal leden en kunnen opengeklapt worden om de spelers in die groep te bekijken.
- Spelers zonder geldige voorkeursport worden afzonderlijk getoond als ze voorkomen.
- Nieuwe accounts komen automatisch in de juiste groep terecht zodra ze bij registratie Pool of Darts als voorkeursport kiezen. De bestaande Supabase-registratietrigger leest die keuze al uit de registratiegegevens.
- De beheerderselectie voor berichten aan meerdere spelers heeft nu ook werkende Pool-/Darts-filters; de bestaande verzendknop voor bulkberichten blijft uitgeschakeld omdat die verzendfunctie nog niet is aangesloten.
- Zelf samengestelde groepen blijven bestaan en kunnen nog steeds lokaal op het toestel worden bewaard.

## Database

- De bestaande RPC `app_get_messageable_players()` geeft nu naast speler-ID en naam ook `preferred_sport` terug.
- De bestaande speler-, account-, privébericht- en Sparring Match-gegevens zijn niet verwijderd of gemigreerd.
- Geen wijziging aan bestaande wachtwoorden, rollen, gesprekken of berichten.

## Cache

- Darts-appbestanden en service-worker-cache bijgewerkt naar `7.10.49-sport-player-groups`.
