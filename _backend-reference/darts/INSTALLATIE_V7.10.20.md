# Installatie V7.10.20

## 1. Database bijwerken

1. Maak bij voorkeur eerst een back-up van de huidige database en repository.
2. Open **Supabase → SQL Editor**.
3. Open `V7.10.20_Challenge_Reset_Testbord.sql` uit deze ZIP, plak de volledige inhoud en voer de migratie één keer uit.
4. Controleer in Supabase bij `public.dartboards` of Bord 3 zichtbaar is als **Testbord (laptop)**.

De migratie voegt de twee Challenge-RPC's, de spelerslijst voor Challenges en de Challenge-reset-RPC toe. Ook wordt Testbord 3 aangemaakt. De reservatiekalender blijft uitsluitend Bord 1 en Bord 2 gebruiken.

## 2. Frontend publiceren

1. Vervang de bestaande repositorybestanden door de inhoud van deze ZIP.
2. Commit en push de bestanden naar GitHub Pages zoals bij de vorige versies.
3. Open de app opnieuw. De service-worker/cacheversie is bijgewerkt naar **7.10.20**.

## 3. Laptop als derde scorebord registreren

1. Open het beheerderspaneel en ga naar **Tablets**.
2. Zoek **Testbord (laptop)** en klik op **Eerste registratiecode maken**.
3. Open op de laptop: `https://balenzo.github.io/Darts/tablet.html?test=3`.
4. Vul de eenmalige code in en activeer het toestel. De naam staat standaard op **Bal Enzo Testbord 3 (laptop)**.
5. Open daarna op die laptop telkens dezelfde URL met `?test=3`.

De laptop bewaart de registratie apart van de gewone scorebordregistraties. De bestaande tokens van Dartbord 1 en 2 worden niet aangepast. De registratiecode is eenmalig en verloopt na 10 minuten.

## 4. Opmerking bij Challenge Matches

De beheerder kan twee spelers selecteren. Een gewone speler moet zichzelf als Speler 1 kiezen. Beide spelers moeten een persoonlijke PIN instellen voordat ze op het scorebord kunnen bevestigen en starten.

De knop **Reset** verschijnt alleen bij een actieve Challenge Match. Een reset verwerkt geen uitslag en is niet beschikbaar voor League- of vrijspeelwedstrijden.
