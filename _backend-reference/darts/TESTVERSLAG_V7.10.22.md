# Testverslag V7.10.22

## Automatische lokale controles
- JavaScript-syntaxcontrole voor alle JS-bestanden.
- Controle dat app-, tablet-, beheer- en service-worker-cacheversies overal 7.10.22 gebruiken.
- Controle van scorecategorieën en berekening van 3-dartgemiddelde, gemiddelde per dart, hoogste checkout, geslaagde checkout-dubbels, darts gegooid, beste leg en gespeelde legs met synthetische beurtgegevens.
- Controle van PIN-migratie op aanwezigheid van accountidentiteits-PIN en optionele synchronisatie naar gekoppelde clubspeler.

## Nog praktisch te testen
- De SQL-migratie moet op Supabase worden uitgevoerd; live databasewerking is hier niet geverifieerd.
- Test met een account zonder clubprofiel: PIN instellen via Profiel.
- Test met een account mét clubprofiel: dezelfde PIN moet op Challenge-/clubwedstrijden werken.
- Test 501 op Testbord 3 en controleer alle vier blokken in de samenvatting.
- Test ongedaan maken, bustbeurten en een wedstrijd met meerdere legs.

## Beperking
De extra turn-by-turn statistieken worden bijgehouden in lokale browseropslag van het scorebord dat de wedstrijd uitvoert. Volledige synchronisatie over meerdere apparaten vereist een server-side scorehistoriektabel en is niet in deze migratie toegevoegd.
