# Installatie – Bal Enzo Darts V7.10.24

## Vooraf
- Maak een back-up van de huidige repositorybestanden en de Supabase-databaseconfiguratie.
- Deze update bouwt voort op V7.10.23. Zorg dat de eerdere noodzakelijke migraties reeds zijn uitgevoerd.
- De wijzigingen zijn lokaal gecontroleerd; de nieuwe RPC's moeten nog op de live Supabase-database worden uitgevoerd en getest.

## 1. Supabase-migratie
1. Open Supabase → SQL Editor.
2. Open `supabase/sql/V7.10.24_Challenge_Onderbreken.sql` (of de losse meegeleverde kopie `V7.10.24_Challenge_Onderbreken.sql`).
3. Voer de volledige SQL-migratie één keer uit.
4. Controleer dat de transactie zonder foutmelding eindigt.
5. De migratie maakt `public.dartboard_suspended_challenges` aan en publiceert:
   - `suspend_board_challenge(text, uuid, integer)`
   - `list_suspended_board_challenges(text)`
   - `resume_suspended_board_challenge(text, uuid)`

Voer deze migratie uit vóór je een Challenge onderbreekt of hervat. Zonder migratie blijven de bestaande Challenge- en League-functies verder werken, maar de nieuwe onderbreek-/hervatfunctie niet.

## 2. Frontend publiceren
1. Pak `Bal_Enzo_Darts_V7.10.24.zip` uit.
2. Vervang de bestaande repositorybestanden door de inhoud van de ZIP. Behoud repository-instellingen en eventuele secrets die niet in deze ZIP thuishoren.
3. Commit en push naar de bestaande GitHub Pages-repository.
4. Sluit op scoreborden en tablets de PWA volledig en open ze opnieuw. Bij een oude cache: forceer een herlaad of verwijder de oude PWA-cache.
5. Controleer bovenaan het scorebord of de cacheversie daadwerkelijk V7.10.24 is door de nieuwe functies te testen.

## 3. Testscenario's

### Snelle score-invoer
- Open een vrije 501-wedstrijd.
- Tik snel achter elkaar op `5` en `5`; het invoerveld moet `55` tonen.
- Test ook snelle reeksen zoals `100`, `140` en `180`.
- Controleer dat de score pas na OK wordt verwerkt.

### Checkout
- Speel naar exact 0.
- Controleer dat de pop-up verschijnt en kies 1, 2 of 3 darts.
- Controleer dat de afzonderlijke knop “3 darts” niet meer op het scorebord staat.

### Vrije speltypes
- Test 301, 501 en 701.
- Test Cricket met 2 of meer spelers.
- Test Tactics met zes geselecteerde nummers en bull.
- Test Around the Clock, inclusief omgekeerde volgorde en single/double/triple-variant.
- Test Killer met minimaal 3 spelers; controleer dat 2 spelers niet worden toegelaten.
- Test Shanghai met 7, 9, 10 en 20 rondes.
- Test Halve It met de drie startscorevarianten.
- Controleer bij ieder spel de knop Uitleg, laatste beurt, undo, nieuw spel, stoppen en hervatten.

### Challenge onderbreken en hervatten
- Start een Challenge met twee geldige PINs.
- Speel minstens één beurt en bij voorkeur één leg.
- Open Wedstrijdopties → Onderbreken en bord vrijgeven.
- Controleer dat het bord terug naar het startscherm gaat en een andere wedstrijd kan starten.
- Open Challenge Match → Onderbroken challenge hervatten.
- Kies de wedstrijd en voer beide PINs opnieuw in.
- Controleer dat scores en legs behouden zijn.
- Herhaal en annuleer de PIN-dialoog; de match moet terug in de lijst met onderbroken challenges staan.

### Laatste beurt en Stop match
- Controleer in Vrij spelen, Challenge en League dat de laatste beurt zichtbaar blijft op hetzelfde scorebord.
- Controleer dat de rode Stop match-knop beschikbaar is tijdens een match en op het startscherm wanneer een match actief of lokaal hervatbaar is.
- Controleer dat een definitieve stop om bevestiging vraagt.

## 4. Belangrijke grenzen van deze versie
- Vrij spelen en de nieuwe losse dartspellen rekenen lokaal. Voor offline gebruik moeten de PWA-bestanden eerder online zijn geladen en het scorebord moet al geactiveerd zijn.
- Challenge, League en trainingen vereisen nog steeds internet/Supabase voor PIN-verificatie en serveropslag. V7.10.24 voegt voor deze online wedstrijdtypes geen volledige offline wachtrij of automatische synchronisatie toe.
- De laatst ingevoerde beurt voor Challenge/League wordt op het scorebord lokaal bijgehouden. Deze beurtlog wordt niet naar andere scoreborden gesynchroniseerd.
- De live Supabase-migratie en end-to-endtests met twee spelers, geregistreerde scoreborden en internetuitval zijn niet door deze lokale pakketcontrole uitgevoerd.
