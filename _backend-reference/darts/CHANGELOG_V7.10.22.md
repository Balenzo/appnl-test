# V7.10.22 – uitgebreid wedstrijdrapport en persoonlijke PIN

## Wedstrijdsamenvatting
- De samenvatting toont voortaan per speler dezelfde hoofdgroepen als een dartsstatistiek-app: Game Averages, Amount, Finish en Legs.
- Game Averages: 3-dartgemiddelde en gemiddelde per dart.
- Amount: tellingen voor 180, 160–179, 140–159, 120–139, 100–119, 80–99, 60–79 en 0–59.
- Finish: hoogste checkout en geslaagde dubbels.
- Legs: totaal gegooide darts, beste leg (aantal eigen darts) en gespeelde legs.
- Beurten worden per wedstrijd lokaal op het scorebord bijgehouden; ongedaan maken verwijdert ook de bijhorende statistische beurt.
- Doubles Hit telt de geslaagde checkout-dubbels; individuele dubbelhits tijdens gewone beurten worden niet geregistreerd omdat de app geen afzonderlijke dartposities vastlegt.
- Vrij spelen gebruikt dezelfde samenvattingsopmaak.

## Persoonlijke PIN
- In Mijn profiel staat nu een aparte sectie Persoonlijke scorebord-PIN.
- Een gebruiker kan een 4-cijferige PIN instellen zonder eerst een Bal Enzo-clubprofiel te koppelen.
- Als een account wel een actief clubprofiel heeft, wordt dezelfde PIN veilig gehasht opgeslagen voor zowel de account-/League-identiteit als de gekoppelde clubspeler-ID, zodat PIN-controles in Challenge en andere clubwedstrijden dezelfde code aanvaarden.
- De PIN-instelling is verwijderd uit de clubprofielkaart om dubbele instellingen te vermijden.

## Migratie en cache
- Nieuwe Supabase-migratie: `V7.10.22_Persoonlijke_PIN_en_Wedstrijdstatistieken.sql`.
- Service-worker- en assetversies verhoogd naar 7.10.22.
