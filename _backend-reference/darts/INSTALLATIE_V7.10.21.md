# Installatie V7.10.21

## 1. Supabase-migraties controleren en uitvoeren

1. Maak bij voorkeur een back-up van de database en repository.
2. Controleer of de migratie `V7.10.20_Challenge_Reset_Testbord.sql` al succesvol is uitgevoerd. Die migratie maakt de Challenge-resetfunctie en het derde testbord aan. Als dat nog niet gebeurd is, voer eerst die SQL uit.
3. Open **Supabase → SQL Editor**.
4. Open `V7.10.21_Challenge_PIN_Pair_Samenvatting.sql` uit deze ZIP.
5. Plak de volledige inhoud en voer de migratie één keer uit.
6. Controleer of de query zonder foutmelding eindigt. De nieuwe migratie maakt twee RPC's aan voor de dubbele PIN-bevestiging; de resetfunctie en het derde testbord uit V7.10.20 blijven behouden.

Voer de migratie niet opnieuw uit als ze al succesvol uitgevoerd is. De functies zijn wel `CREATE OR REPLACE`, maar de gebruikelijke werkwijze is één keer uitvoeren.

## 2. Frontend publiceren

1. Vervang de bestanden in je GitHub-repository door de bestanden uit deze ZIP.
2. Commit en push de wijzigingen.
3. De cache/service-worker versie is verhoogd naar **7.10.21**.
4. Herlaad het testscorebord. Sluit eventueel de geïnstalleerde PWA volledig af en open ze opnieuw als de browser oude bestanden blijft tonen.

## 3. Testscorebord op laptop

Gebruik dezelfde testbord-URL als in V7.10.20:

`https://balenzo.github.io/Darts/tablet.html?test=3`

De bestaande afzonderlijke Testbord 3-registratie blijft behouden; er is geen nieuwe registratiecode nodig zolang het testbord al gekoppeld is.

## 4. Aanbevolen testvolgorde

1. Start een Challenge met twee testspelers en bevestig met beide PIN's. Controleer dat de wedstrijd opent zonder melding **Wedstrijdgegevens zijn gewijzigd**.
2. Ga terug naar het startscherm tijdens een actieve Challenge. Controleer dat **Reset** verschijnt; reset en controleer dat Vrij spelen opnieuw kan starten.
3. Start opnieuw een Challenge. Controleer dat de resetknop niet verschijnt bij een League- of vrijspeelwedstrijd.
4. Start een 501-wedstrijd en controleer de checkoutvoorstellen bij 170, 121, 100, 50, 40 en een niet-uitgooi zoals 169.
5. Beëindig een wedstrijd en controleer de samenvatting, de legstand en de gemiddelden die de server teruggeeft.
6. Vernieuw het startscherm na afloop. Controleer dat er geen oude wedstrijdknop zichtbaar is en dat het scorebord opnieuw vrij is.

## Opmerking

De JavaScript- en pakketcontroles zijn lokaal uitgevoerd. De Supabase-migratie, twee echte PIN's, fysieke borden en de live GitHub Pages-publicatie zijn niet vanuit deze omgeving uitgevoerd. Voer de praktijktests hierboven uit vóór gebruik tijdens een clubavond.
