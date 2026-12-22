# Testverslag Bal Enzo Darts V7.10.8

## Uitgevoerd
- `node --check app.js` – geslaagd.
- `node --check sw.js` – geslaagd.
- Gecontroleerd dat de nieuwe League-tekst op de bestaande plaats onder **Bal Enzo League** staat.
- Gecontroleerd dat de onboarding-panel een begrensde hoogte en verticale scroll heeft, met mobiele touch-scrolling (`-webkit-overflow-scrolling: touch` en `touch-action: pan-y`).
- Gecontroleerd dat de service-worker-cache is verhoogd naar `balenzo-darts-v7.10.8`.
- Gecontroleerd dat de ZIP de bestaande appbestanden bevat en een nieuwe installatienotitie heeft.

## Niet uitgevoerd
- Geen live Supabase- of productieomgevingstest.
- Geen fysieke iPhone-/Android-swipe-test. De scrollondersteuning is in de CSS ingesteld en statisch gecontroleerd.
- Geen SQL uitgevoerd of gewijzigd.
