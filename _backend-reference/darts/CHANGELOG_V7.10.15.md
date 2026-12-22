# Bal Enzo Darts V7.10.15 – Pushmeldingen

- De bestaande pushinfrastructuur is nu voorzien van een actieve publieke VAPID-sleutel.
- De private VAPID-sleutel en het verzendgeheim blijven buiten GitHub en de browser, in een apart secrets-bestand om in Supabase Edge Function Secrets te plaatsen.
- Mijn profiel bevat een duidelijke inschakel-/uitschakelknop en een echte server-testmelding.
- Een nieuw privébericht stuurt een pushmelding naar de ontvanger, zonder de berichtinhoud in de melding te tonen.
- Challenge-, wedstrijd- en reservatiemeldingen worden via de bestaande triggers/RPC's afgehandeld.
- Service-worker-cache verhoogd naar V7.10.15.
- Nieuwe idempotente SQL-migratie `V7.10.15_Push_Activeren.sql`.
