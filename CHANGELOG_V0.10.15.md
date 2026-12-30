# Bal Enzo Club App v0.10.15 — CueScore externe browser-opening

- Hersteld: de CueScore-knop in tornooidetails gebruikt de normale externe linkafhandeling van de browser.
- In een geïnstalleerde iOS/iPadOS-PWA wordt de Safari URL-handler gebruikt zodat CueScore in Safari opent.
- De foutieve fallback die de huidige Club App naar CueScore navigeerde wanneer `window.open()` geen venster kon openen, is verwijderd.
- De Pool-appscriptversie en service-worker-cache zijn verhoogd zodat de wijziging wordt opgehaald.

## Test

1. Open in de Club App een tornooi en tik op **Bekijk op CueScore**.
2. Controleer op iPhone/iPad vanuit het beginscherm dat Safari opent.
3. Controleer in een gewone browser dat CueScore in een nieuw tabblad opent.
4. Controleer dat de Club App niet zelf naar CueScore navigeert.
