# Installatie Bal Enzo Darts V7.10.7

1. Maak een kopie van de huidige werkende appversie.
2. Publiceer de volledige inhoud van de ZIP naar de bestaande GitHub Pages-repository, met behoud van de mappenstructuur.
3. Er is geen nieuwe SQL-migratie nodig voor deze uitbreiding. De bestaande Challenge-, Vrij-spelen- en wedstrijdvalidatie laat Best of 17 al toe.
4. Sluit de PWA volledig en open ze opnieuw zodat de service-worker-cache `balenzo-darts-v7.10.7` wordt geladen.

`tablet.js` bevat de extra Best-of-keuzes. `tablet.html`, `tablet.css` en `tablet-manifest.json` zijn ongewijzigd.

League- en Dartsladderwedstrijden gebruiken het formaat uit de competitie-/seizoensinstellingen. Voor nieuwe wedstrijden kan `best_of: 17` ingesteld worden vóór het genereren van het schema. Een bestaand schema wordt niet automatisch aangepast.
