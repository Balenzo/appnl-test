# Installatie V7.10.17 – automatische PWA-updates

1. Pak de ZIP uit.
2. Vervang **alle bestanden** in de hoofdmap van GitHub-repository `balenzo-darts` door de inhoud van deze ZIP. Laat alle bestanden en mappen op hun bestaande plaats staan.
3. Commit en push naar GitHub Pages.
4. Open Bal Enzo Darts normaal via het bestaande beginschermicoon. Verwijderen en opnieuw installeren is niet nodig.
5. Bij de eerste online start controleert de app de nieuwe service worker. Als een update actief wordt terwijl de app open is, herlaadt de app automatisch één keer.
6. Ga daarna naar Profiel → Pushmeldingen. De publieke VAPID-configuratie hoort geladen te zijn; schakel pushmeldingen in en stuur een testmelding.

## Wat is nieuw?

De updatecontrole start nu al vanuit `index.html`, vóór de uitgestelde appbestanden. Service-workerprecaching en netwerkverzoeken omzeilen de browser-HTTP-cache om te vermijden dat een oude JavaScript- of configuratieversie blijft hangen. Bij een nieuwe service worker worden oude cacheversies verwijderd en wordt de app na overname automatisch één keer herladen.

## Geen backendwijzigingen

Geen nieuwe SQL, Vault-secrets of Edge Function-deploy nodig. De bestaande V7.10.15-pushinfrastructuur en Cron-job blijven behouden.
