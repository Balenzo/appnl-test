# Testverslag V7.10.27

## Uitgevoerd
- JavaScript-syntaxiscontrole op `tablet.js` en `sw.js`.
- Statische controle dat beide scorebordrenderers de nieuwe gescheiden naam-/legkaart en scorewaarde gebruiken.
- Statische controle dat de lokale renderer geen aparte dubbele legs-balk meer rendert.
- Controle dat de tabletpagina geen `SKIP_WAITING`-bericht meer verstuurt en de service worker geen automatische `skipWaiting()` meer uitvoert.
- Controle dat HTML-, CSS-, JavaScript- en service-workerbestanden allemaal cacheversie 7.10.27 gebruiken.

## Nog op Testbord 3 te controleren
- Visuele uitlijning op de fysieke tablet/laptop.
- Lange spelersnamen, 2-spelersweergave en 3–8 spelers.
- League en Challenge met legstanden.
- Update-activatie nadat alle app-tabs gesloten zijn.

Er is geen live Supabase-test uitgevoerd en er is geen SQL-migratie vereist.
