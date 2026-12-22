# Testverslag V7.10.15

Gecontroleerd in ontwikkelomgeving:
- `push-config.js` bevat uitsluitend een publieke P-256 VAPID-sleutel in base64url-vorm.
- Private VAPID-sleutel en servergeheim zitten niet in de app-ZIP.
- `notifications.js` bevat toestelinschrijving, uitschakeling, iOS Home Screen-uitleg en server-testmelding.
- `sw.js` cacheversie verhoogd naar V7.10.15 en push-/klikhandlers behouden.
- De SQL-migratie maakt abonnementen, outbox, claim/finish-RPC's en triggers voor chat, challenges en wedstrijden aan.
- `supabase/functions/darts-push/index.ts` blijft server-side en verwacht de vier Edge Function secrets.

Niet vanuit deze omgeving getest:
- SQL uitvoeren op live Supabase.
- Deploy van de Edge Function.
- Configuratie van Supabase Vault en Cron/pg_net.
- Daadwerkelijke pushbezorging op fysieke iPhone/Android-toestellen.
