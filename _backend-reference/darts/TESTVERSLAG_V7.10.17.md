# Testverslag V7.10.17

Lokale controles:
- Service-worker- en bootstrapcode zijn syntactisch gecontroleerd.
- Geen dubbele service-workerregistratie meer in app.js of tablet.js.
- De app- en tabletbestanden verwijzen naar de nieuwe assetversie.
- Precache bevat alle genoemde lokale bestanden.
- Pushconfiguratie en publieke VAPID-sleutel zijn behouden; private sleutels zijn niet aan de ZIP toegevoegd.
- ZIP-integriteit wordt na aanmaak gecontroleerd.

Niet lokaal te verifiëren: daadwerkelijke update-activatie op iOS PWA en pushbezorging op fysieke toestellen. Die moeten na GitHub Pages-publicatie in de bestaande installatie getest worden.
