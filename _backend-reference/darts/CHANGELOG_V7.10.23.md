# Bal Enzo Darts V7.10.23

## Trainingsoefeningen geactiveerd
- Scoring: oefen 20, 19 en 18; registreer per beurt hoeveel van de drie darts het gekozen doel raken.
- Dubbels: oefen D1 t/m D20 en registreer het aantal treffers per beurt.
- Checkouts: kies een mogelijke checkout (41–170; onmogelijke checkout-totalen zijn uitgesloten) en registreer mislukking of uitgooi in 1, 2 of 3 darts.
- Bullseye: oefen 25 en 50 en registreer treffers per beurt.
- Trainingssessies en pogingen worden op de server opgeslagen. Alleen afgeronde sessies tellen mee in de persoonlijke statistieken; geannuleerde sessies niet.
- Trainingen kunnen op hetzelfde bord en met dezelfde speler/oefening worden hervat na herladen, na opnieuw PIN-verificatie.

## PIN en spelersselectie
- Challenge-keuzelijsten tonen actieve spelers met een gekoppeld app-account, ook wanneer ze nog geen PIN hebben.
- Spelers zonder PIN krijgen de aanduiding “PIN ontbreekt”; wedstrijdstart blijft geblokkeerd totdat de PIN is ingesteld.
- De profielpagina toont bij een ontbrekende PIN een uitlegpopup met het doel van de PIN en de stappen om die in te stellen.
- PIN blijft instelbaar zonder apart clubprofiel; bij een bestaand gekoppeld clubprofiel wordt de PIN gesynchroniseerd.

## League-uitleg
- De League-uitleg verschijnt automatisch bij de eerste vijf bezoeken per ingelogd app-account.
- Vanaf het zesde bezoek verschijnt alleen “Uitleg opnieuw bekijken”.
- Op het gedeelde scorebord wordt dezelfde vijf-keer-regel lokaal per browser/apparaat toegepast, omdat het scorebord geen individuele app-login heeft.

## Technisch
- Cacheversies bijgewerkt naar 7.10.23.
- Nieuwe idempotente Supabase-migratie: `V7.10.23_Training_PIN_LeagueIntro.sql`.
