# Installatie – Bal Enzo Darts V7.10.23

## Vooraf
- Maak indien mogelijk een back-up van de huidige repository en databaseconfiguratie.
- Deze update bouwt voort op V7.10.22. Voer eerst de eerdere noodzakelijke migraties uit als die nog niet op de Supabase-database staan.

## 1. Supabase-migratie
1. Open Supabase → SQL Editor.
2. Open `supabase/sql/V7.10.23_Training_PIN_LeagueIntro.sql` (of de meegeleverde kopie `V7.10.23_Training_PIN_LeagueIntro.sql`).
3. Voer de volledige migratie één keer uit.
4. Controleer of de query zonder foutmelding eindigt.

De migratie maakt de trainingssessie- en pogingstabellen aan indien ze ontbreken, publiceert de benodigde RPC-functies, breidt de challenge-roster uit met PIN-status en voegt de teller voor League-uitleg toe.

## 2. Frontend publiceren
1. Pak `Bal_Enzo_Darts_V7.10.23.zip` uit.
2. Vervang de bestaande repositorybestanden door de inhoud van de ZIP. Behoud repository-instellingen en eventuele secrets die niet in deze ZIP thuishoren.
3. Commit en push naar de bestaande GitHub Pages-repository.
4. Wacht niet op een afzonderlijke serverdeploy: de statische bestanden worden via GitHub Pages gepubliceerd.
5. Op tablets/laptop: sluit de PWA volledig en open opnieuw. Voer zo nodig een harde refresh uit of verwijder de oude PWA-cache.

## 3. Testen

### PIN en Challenge
- Open de app met een testaccount zonder PIN: de uitlegpopup moet verschijnen.
- Stel via Profiel → Persoonlijke scorebord-PIN een PIN van vier cijfers in.
- Open op het scorebord Challenge Match: actieve spelers met app-account moeten zichtbaar zijn.
- Spelers zonder PIN staan vermeld met “PIN ontbreekt”; de wedstrijdstart moet voor hen geblokkeerd blijven totdat de PIN is ingesteld.

### Trainingen
- Open op Testbord (laptop) één voor één Scoring, Dubbels, Checkouts en Bullseye.
- Kies een speler met PIN, voer de PIN in en start.
- Registreer meerdere beurten en controleer de live tellers.
- Rond af en controleer Profiel → Mijn dartsstatistieken → Trainingsoefeningen.
- Controleer ook dat een geannuleerde training niet als afgeronde training meetelt.

### League-uitleg
- Open de League-uitleg met een testaccount.
- Bij de eerste vijf bezoeken verschijnt de uitleg automatisch.
- Vanaf het zesde bezoek verschijnt alleen de knop “Uitleg opnieuw bekijken”.
- De knop moet de uitleg handmatig openen.

## Opmerking over weergavetelling
- In de mobiele app wordt de League-uitleg per ingelogd account geteld.
- Op het gedeelde scorebord wordt de teller per browser/apparaat bijgehouden. Het bord heeft geen individuele login waarmee de teller aan één speler gekoppeld kan worden.

## Belangrijke beperking van de test
De SQL-migratie moet op de live Supabase-database worden uitgevoerd en de RPC's moeten daar worden gecontroleerd. De code- en pakketcontroles in dit pakket zijn lokaal; ze vervangen geen echte test met twee spelers, een geregistreerde tablet en een live database.
