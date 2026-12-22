# Installatie V7.10.16

1. Vervang de bestanden in de GitHub-repository door alle bestanden uit deze ZIP.
2. Commit en push naar GitHub Pages.
3. Sluit Bal Enzo Darts op de iPhone volledig af (veeg de app weg uit de appkiezer).
4. Open de PWA opnieuw via het beginschermicoon. De nieuwe service-worker/cacheversie is `7.10.16`.
5. Ga naar Profiel → Pushmeldingen op dit toestel. De status hoort nu `Pushconfiguratie geladen` te tonen als de publieke VAPID-sleutel geladen is.
6. Tik op `Pushmeldingen inschakelen`, geef toestemming en verstuur daarna een testmelding.

Geen nieuwe SQL of Edge Function-deploy nodig: V7.10.15 Push Activeren, de `darts-push` Edge Function, de vier Edge Function secrets, de twee Vault-secrets en de Cron-job zijn al ingericht.

De private VAPID-sleutel en `DARTS_PUSH_SECRET` staan niet in deze ZIP.
