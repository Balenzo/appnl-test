# V7.10.21 – checkoutvoorstellen, wedstrijdsamenvatting en Challenge-fixes

## Scorebord
- Het actieve spelersscherm toont bij een resterende score van 2 t/m 170 mogelijke uitworpen. Het voorstel toont tot drie geldige routes en respecteert Double Out of Straight Out.
- De checkout wordt automatisch bijgewerkt na iedere verwerkte beurt. Dezelfde berekening is beschikbaar bij lokaal vrij spel met twee spelers. Boven 170 punten verschijnt een korte melding vanaf wanneer de voorstellen beschikbaar worden.
- Na het beëindigen van een wedstrijd verschijnt een wedstrijdsamenvatting met winnaar, legstand, wedstrijdformaat en de wedstrijd-/leggemiddelden wanneer de gegevens beschikbaar zijn.

## Challenge Match en wedstrijdbevestiging
- De PIN's van beide spelers bij de start worden nu via één transactionele databasefunctie verwerkt. De revisie wordt tussen de twee bevestigingen binnen dezelfde transactie opgehaald.
- Ook de twee resultaat-PIN's en de definitieve verwerking gebruiken één transactionele functie. De samenvattingsgegevens worden vóór het vrijgeven van het bord opgehaald.
- De resetactie blijft uitsluitend beschikbaar voor een actieve Challenge Match.
- De homepagina toont geen pictogram dat zonder uitleg een oude wedstrijd opent. Alleen een gevalideerde actieve wedstrijd toont nu de knop **Hervat**. Een afgeronde of geannuleerde match wordt genegeerd.
- Bij het laden van het startscherm wordt de wedstrijdstatus opnieuw gecontroleerd. De hervatknop kan daardoor geen afgeronde wedstrijd opnieuw openen.

## Migratie
- Nieuwe eenmalige Supabase-migratie: `V7.10.21_Challenge_PIN_Pair_Samenvatting.sql`.
- Cache/service-worker versie verhoogd naar 7.10.21.
