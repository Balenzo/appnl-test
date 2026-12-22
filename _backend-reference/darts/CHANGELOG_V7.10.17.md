# Bal Enzo Darts V7.10.17

- Service-worker updatecontrole verplaatst naar de HTML-start van de PWA, zodat dit gebeurt vóór de appcode start.
- Bij elke appstart wordt expliciet een service-worker-updatecontrole uitgevoerd.
- Precache gebruikt `cache: reload` om oude browser-HTTP-cachebestanden te vermijden.
- Navigaties en appbestanden worden netwerk-eerst geladen met een cache-bypass; offline blijft de laatst opgeslagen versie beschikbaar.
- Een nieuwe worker activeert automatisch en de reeds geopende app herlaadt één keer wanneer de nieuwe worker de controle overneemt.
- Dubbele service-worker-registraties vanuit app.js/tablet.js zijn verwijderd; pushinstellingen gebruiken dezelfde registratie.
- De pushconfiguratie, VAPID-sleutel, database, Vault, Edge Function en Cron blijven ongewijzigd.
