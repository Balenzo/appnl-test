# Installatie V7.10.11

## 1. Eerst een back-up
Maak vóór de migratie een back-up/export van je Supabase-database. Voer de migratie slechts één keer uit op de database waarop V7.10.10 actief is en waarop de V7.10.10 League Beheer SQL al werd toegepast.

## 2. Database migreren
1. Open je Supabase-project en ga naar **SQL Editor**.
2. Open `V7.10.11_League_Account_Migratie.sql` uit dit ZIP-bestand.
3. Kopieer de volledige inhoud naar een nieuwe SQL-query.
4. Klik op **Run** en controleer of de query zonder foutmelding eindigt.
5. De migratie verstuurt op het einde een schema-herlaadmelding naar PostgREST.

De migratie maakt een afzonderlijke tabel `league_players`, kopieert bestaande League-identiteiten met behoud van UUID's en verplaatst de League-verwijzingen naar die tabel. Bestaande PIN-hashes blijven behouden doordat de bestaande UUID's behouden blijven; deelnemers hoeven hun PIN niet opnieuw in te stellen. Nieuwe deelnemers stellen hun PIN in op de League-inschrijvingspagina. De migratie verwijdert geen app-accounts of clubspelersprofielen.

## 3. App publiceren
1. Pak `Bal_Enzo_Darts_V7.10.11_League_Accounts.zip` uit.
2. Vervang de bestanden in je bestaande GitHub-repository door de bestanden uit de map `app` (deze ZIP bevat de app-bestanden direct in de hoofdmap).
3. Commit en push naar GitHub Pages zoals bij de vorige versies.
4. Open de app opnieuw. Sluit eventueel de oude PWA volledig af en open ze opnieuw zodat de nieuwe service-workercache geladen wordt.

## 4. Controle na installatie
- Log in met een gewoon app-account dat geen clubspelersprofiel heeft.
- Open **Competities → Bal Enzo League** en controleer of inschrijven mogelijk is.
- Schrijf het testaccount in en stel een persoonlijke tablet-PIN van vier cijfers in.
- Controleer als beheerder of het account verschijnt in League-beheer en aan een reeks kan worden toegewezen.
- Genereer alleen een testplanning als je dit in een testseizoen uitvoert.
- Controleer een League-wedstrijd op de tablet met de PIN's van beide deelnemers.
- Controleer apart dat Ladder en Challenge nog werken met de bestaande clubspelersprofielen.

## Belangrijke opmerking over clubspelersprofielen
Deze versie maakt de League onafhankelijk van `club_players`, maar Ladder en Challenge gebruiken die tabel nog steeds. Verwijder dus niet zomaar alle clubspelersprofielen. De migratie bewaart de League-identiteit en PIN afzonderlijk, maar Ladder en Challenge gebruiken `club_players` nog steeds. Verwijder een profiel pas als het niet meer nodig is voor die onderdelen en de bestaande historiek. Een optionele ADO-koppeling is geen voorwaarde om aan de League deel te nemen.

## Validatiestatus
De JavaScript-bestanden worden syntactisch gecontroleerd en de SQL-migratie wordt statisch gecontroleerd op structuur en referenties. De migratie is niet uitgevoerd op jouw live Supabase-project; na uitvoering moet de bovenstaande functionele controle worden gedaan.
