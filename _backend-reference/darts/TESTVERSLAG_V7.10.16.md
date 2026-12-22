# Testverslag V7.10.16

Uitgevoerd in de werkcontainer:
- JavaScript-syntaxcontrole voor `app.js`, `auth.js`, `notifications.js`, `tablet.js` en `sw.js`.
- Controle dat de publieke VAPID-sleutel in `push-config.js` aanwezig blijft.
- Controle dat `index.html` versiesuffixen gebruikt voor de bijgewerkte scripts en stylesheet.
- Controle dat de service worker cacheprefix naar V7.10.16 is verhoogd.
- Controle dat de Home-pushsnelkoppeling compact is en verwijst naar Profiel.
- Controle dat `touch-action: manipulation` is ingesteld zonder pinch-zoom expliciet uit te schakelen.

Niet vanuit deze werkcontainer te testen: iOS Home Screen PWA-toestemming, daadwerkelijke pushbezorging op een iPhone en GitHub Pages-cachegedrag. Die moeten na publicatie op het echte toestel worden bevestigd.
