# Installatie V7.10.14

## 1. Database
Vereist dat V7.10.11 FIX1 en V7.10.12 succesvol zijn uitgevoerd. Voer daarna `supabase/sql/V7.10.14_League_Bugs_Push_Migratie.sql` volledig uit in Supabase SQL Editor. Deze migratie bevat de League-, clubprofiel- en pushdatabasecorrecties uit V7.10.13.

Maak vooraf een back-up. Voer de SQL in één keer uit en controleer op `Success`.

## 2. App publiceren
Pak de ZIP uit en kopieer alle bestanden en mappen uit de hoofdmap naar de hoofdmap van GitHub-repository `balenzo-darts`. Laat bestanden vervangen, commit en push. De service-worker-cache is verhoogd naar V7.10.14. Sluit de PWA volledig af en open ze opnieuw.

## 3. Privéberichten
Open Privéberichten op desktop en telefoon. Controleer dat conversaties binnen de schermbreedte blijven, tekstballonnen niet de volledige breedte innemen, lange berichten automatisch afbreken en het berichtveld niet buiten het scherm loopt.

## 4. League en clubspelers
- Beheer → Clubspelers bevat de actie om een clubspelersprofiel te verwijderen/ontkoppelen.
- Het app-account, de League-identiteit, League-inschrijvingen, League-resultaten en League-PIN blijven behouden.
- Nieuwe spelers lezen eerst de League-uitleg en schrijven zich daarna zelf in met hun app-account.
- De publieke teller toont het actuele aantal inschrijvingen zonder vaste `/32`-limiet.
- De beheerder controleert de voorlopige indeling voordat het wedstrijdschema wordt gegenereerd.

## 5. Pushmeldingen
De optie staat onder Mijn profiel. Pushmeldingen kunnen pas echt worden ingeschakeld nadat de VAPID-sleutels, Supabase Edge Function `darts-push`, Vault en Cron zijn ingesteld. De publieke VAPID-sleutel hoort in `push-config.js`; de private sleutel uitsluitend in Supabase Edge Function Secrets.

## 6. Test eerst
Test met twee testaccounts zonder clubspelersprofiel: chat, League-inschrijving, voorlopige indeling, PIN-instelling en tabletwedstrijd. Test ook Ladder en Challenge met een apart clubspelersprofiel voordat je bestaande clubprofielen in bulk verwijdert.
