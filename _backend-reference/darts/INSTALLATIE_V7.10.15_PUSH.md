# Installatie V7.10.15 – Pushmeldingen activeren

Deze versie bevat een volledige Web Push-keten: toestelabonnementen, VAPID-sleutels, Supabase Edge Function, wachtrij, Cron-verzending, testmelding en meldingen bij challenges, wedstrijden, reservatievoorstellen en privéberichten.

## A. SQL installeren

1. Maak eerst een back-up van de Supabase-database.
2. Open Supabase → SQL Editor.
3. Voer `V7.10.15_Push_Activeren.sql` volledig uit.
4. Controleer dat Supabase `Success` toont.

Deze migratie maakt pushabonnementen en een verzendwachtrij aan. Ze verwijdert geen accounts, wedstrijden, gesprekken of historische gegevens.

## B. Pushservergeheimen instellen

1. Download apart het bestand `DARTS_PUSH_SERVER_SECRETS_V7.10.15.env` dat samen met de ZIP geleverd wordt.
2. **Dit bestand bevat de private VAPID-sleutel en een servergeheim. Zet het nooit in GitHub of in de appbestanden.**
3. Open Supabase Dashboard → Edge Functions → Secrets.
4. Voeg de vier regels uit het aparte bestand als secrets toe:
   - `DARTS_PUSH_PUBLIC_KEY`
   - `DARTS_PUSH_PRIVATE_KEY`
   - `DARTS_PUSH_SUBJECT`
   - `DARTS_PUSH_SECRET`
5. De Supabase-runtime levert `SUPABASE_URL` en `SUPABASE_SERVICE_ROLE_KEY` als standaard serveromgevingsvariabelen aan Edge Functions. Gebruik de service-role sleutel nooit in de browser.

Je kunt de vier waarden ook via de Supabase CLI instellen met `supabase secrets set --env-file <pad-naar-het-aparte-env-bestand>`. De CLI-aanpak en Dashboard-stappen staan in de officiële Supabase-documentatie.

## C. Edge Function publiceren

Op een Windows-pc:

1. Installeer de Supabase CLI volgens de officiële Supabase-installatiehandleiding.
2. Pak de app-ZIP uit.
3. Open PowerShell in de uitgepakte hoofdmap (de map die `supabase` bevat).
4. Voer uit:

```powershell
supabase login
supabase link --project-ref yqrmubeihisuasgnvahn
supabase functions deploy darts-push --project-ref yqrmubeihisuasgnvahn
```

De functie staat in `supabase/functions/darts-push/index.ts`. De configuratie schakelt de standaard JWT-controle uit en controleert zelf het private `x-darts-push-secret`-header.

## D. Vault en automatische verzending activeren

De Edge Function is pas automatisch actief wanneer Supabase Cron haar periodiek aanroept.

1. Open Supabase → Database → Extensions en schakel `pg_cron` en `pg_net` in. Controleer dat de Vault-functionaliteit beschikbaar is.
2. Open Supabase → Vault en maak twee secrets:
   - naam `darts_push_url`, waarde `https://yqrmubeihisuasgnvahn.supabase.co/functions/v1/darts-push`
   - naam `darts_push_secret`, waarde exact de waarde van `DARTS_PUSH_SECRET` uit het aparte secrets-bestand.
3. Open SQL Editor en voer `supabase/sql/push-planning.sql` uit. Dit plant de verzender elke minuut in.

De Edge Function ontvangt iedere minuut een beveiligde oproep, haalt maximaal 30 berichten uit de wachtrij en verstuurt ze. Niet-bezorgde endpoints worden opnieuw geprobeerd; verlopen endpoints worden verwijderd.

## E. App publiceren en testen

1. Kopieer alle bestanden uit de ZIP naar de hoofdmap van GitHub-repository `balenzo-darts` en laat bestanden vervangen.
2. Commit en push naar GitHub Pages.
3. Sluit de PWA volledig af en open ze opnieuw zodat service worker `balenzo-darts-v7.10.15` actief wordt.
4. Open Mijn profiel → Pushmeldingen op dit toestel → Pushmeldingen inschakelen.
5. Tik daarna op `Testmelding sturen`. De testmelding wordt in de serverwachtrij gezet en komt normaal binnen ongeveer één minuut toe.

Op iPhone/iPad werkt Web Push voor een webapp die aan het beginscherm is toegevoegd, met iOS/iPadOS 16.4 of hoger. Open Bal Enzo Darts dus via het beginschermicoon, niet als gewone Safari-tab. De toestemming moet worden gevraagd door op de inschakelknop te tikken.

## Wat verstuurt een pushmelding?

- Nieuwe League- of Ladderwedstrijd, uitgestelde wedstrijd en verwerkte uitslag.
- Nieuwe Challenge, aanvaarding, weigering of intrekking.
- Nieuw voorstel voor een wedstrijddatum/bord en de goedkeuring/weigering ervan (via de bestaande reservatie-RPC's).
- Nieuw privébericht. De pushmelding toont alleen de afzender en niet de inhoud van het privébericht.

## Veiligheid

- `push-config.js` bevat alleen de publieke VAPID-sleutel.
- De private VAPID-sleutel en `DARTS_PUSH_SECRET` blijven in Supabase Edge Function Secrets.
- Dezelfde `DARTS_PUSH_SECRET` wordt in Supabase Vault gezet als `darts_push_secret`, zodat Cron de Edge Function kan aanroepen.
- Commit of deel het aparte `.env`-bestand nooit.

## Teststatus

JavaScript-syntax, SQL-structuur, pakketinhoud en sleutelvorm zijn lokaal gecontroleerd. De Supabase Edge Function, Vault, Cron en daadwerkelijke aflevering op iPhone/Android moeten nog in jouw Supabase-project geactiveerd en met echte toestellen getest worden.
