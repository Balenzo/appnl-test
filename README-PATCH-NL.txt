BAL ENZO CLUB APP – PATCH V7.10.57

Deze patch bouwt voort op V7.10.55 en V7.10.56 en bevat:
- League-zoekfunctie op spelersnaam op het scorebord.
- Keuze van de startspeler bij Vrij spelen, Challenge en League.
- Contactknop 'Vragen en/of opmerkingen?' in de Pool- en Darts-profielomgeving.
- De contactknop opent het bestaande privégesprek met Nicolas Mintjens.
- Nieuw profieltabblad 'League-historiek' met alle definitief verwerkte League-wedstrijden, tegenstander, uitslag, datum en reeks/ronde.
- League-historiek werkt ook voor app-accounts zonder gekoppeld oud clubspelersprofiel.
- De nieuwe profielhistoriek toont alleen de eigen wedstrijden van de aangemelde gebruiker.

INSTALLATIE
1. Maak eerst een back-up van de huidige lokale map appnl-test.
2. Pak deze ZIP uit in de hoofdmap van appnl-test.
3. Behoud de mappenstructuur.
4. Overschrijf uitsluitend de bestanden die in deze ZIP staan.
5. De bestaande .git-map blijft onaangeroerd.
6. Push nog niet naar GitHub voordat de lokale tests zijn uitgevoerd.

GEWIJZIGDE BESTANDEN
- darts/auth.js
- darts/style.css
- darts/index.html
- darts/sw.js
- darts/app.js
- darts/tablet.js
- darts/tablet.css
- darts/tablet.html
- pool/index.html
- pool/sw.js
- supabase/app_get_my_league_match_history.sql

SUPABASE
De functie app_get_my_league_match_history() is in het gekoppelde Supabase-project aangemaakt en getest.
Het SQL-bestand is meegeleverd als documentatie/herstelkopie. Voer het niet opnieuw uit tenzij de functie ontbreekt.
Er zijn geen tabellen aangemaakt of bestaande wedstrijdgegevens gewijzigd.
De functie leest alleen definitief verwerkte League-resultaten van de ingelogde gebruiker.

TESTCHECKLIST
- Darts-profiel: tab 'League-historiek' toont de persoonlijke gespeelde League-wedstrijden.
- Controleer winst/verlies, tegenstander, legs, datum, reeks en ronde.
- Een gebruiker zonder club_players-koppeling moet de League-historiek eveneens kunnen zien.
- Een nog niet definitief bevestigde wedstrijd mag niet in de historiek verschijnen.
- De contactknop opent het privégesprek met Nicolas Mintjens; er wordt niet automatisch een bericht verzonden.
- Test de Pool-contactknop en de Darts-contactknop.
- Controleer de League-zoekfunctie en de startspelerkeuze bij de drie wedstrijdtypes.
- Controleer dat bestaande profiel-, statistiek- en pushinstellingen blijven werken.
