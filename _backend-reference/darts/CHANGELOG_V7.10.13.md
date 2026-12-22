# Bal Enzo Darts V7.10.13 – League, clubprofielen en pushmeldingen

## Opgelost
- Beheer → Clubspelers heeft nu een zichtbare actie om een clubspelersprofiel te verwijderen/ontkoppelen. Het app-account, de aparte League-identiteit, League-inschrijvingen, League-historiek en de bestaande League-PIN blijven behouden.
- Niet-League-activiteiten van een verwijderd clubspelersprofiel worden veilig stopgezet; openstaande Challenge-reservaties worden vrijgegeven.
- De publieke League-inschrijvingslijst toont bestaande Sportconnexions-startspelers die een gekoppeld app-account hebben ook als ingeschreven.
- De foutieve vaste teller `/32` is verwijderd. Nieuwe League-inschrijvingen hebben geen maximumaantal.
- De voorlopige indeling groeit automatisch mee. De deelnemers worden evenwichtig verdeeld in reeksen van 2 tot 8 spelers.
- De volgorde in League-beheer blijft aanpasbaar. De beheerder bevestigt de indeling vóór het wedstrijdschema wordt aangemaakt.
- Pushmeldingen hebben een duidelijke plek onder Mijn profiel. De pushwachtrij herkent nu clubspelers-ID's, League-deelnemers-ID's en rechtstreekse app-account-ID's.

## Belangrijk
- Pushmeldingen kunnen pas echt worden ingeschakeld nadat de pushserver, VAPID-sleutels, Supabase Edge Function en push-tabellen zijn geconfigureerd.
- De public-key placeholder in `push-config.js` is bewust leeg. Vul daar de publieke VAPID-sleutel in nadat het sleutelpaar is aangemaakt. Zet de private sleutel nooit in de app of GitHub.
- De vier (of meer) reeksen worden pas definitief aangemaakt wanneer de beheerder de voorlopige indeling opslaat. Daarna sluit de rechtstreekse inschrijving voor dat draftseizoen.
