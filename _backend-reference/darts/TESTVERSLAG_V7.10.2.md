# Testverslag Bal Enzo Darts V7.10.2

## Uitgevoerd

- `node --check` op alle JavaScript-bestanden in het pakket: geslaagd.
- JSON-parsing van `manifest.json` en `tablet-manifest.json`: geslaagd.
- ZIP-integriteitscontrole (`ZipFile.testzip()`): geslaagd.
- Controle op dubbele ZIP-paden en onveilige absolute/parent-paden: geslaagd.
- Vergelijking van `tablet.html`, `tablet.js`, `tablet.css` en `tablet-manifest.json` met de oorspronkelijke V7.9.2-fallback: alle vier byte voor byte identiek.
- De afzonderlijke V7.10 SQL-migratie is ongewijzigd ten opzichte van de V7.10-release en identiek aan de SQL in het ZIP-pakket.
- Service-worker-cache is verhoogd naar `balenzo-darts-v7.10.2`.

## Opgeloste UI-fout

Een vertraagde ADO-refresh kon de kalender opnieuw tekenen nadat de gebruiker een uur had aangeklikt. Daardoor verdween het open reservatieformulier. De kalender controleert nu vlak vóór het vervangen van de DOM opnieuw of de reservatieflow openstaat. Bij een open formulier wordt alleen de ADO-statusregel bijgewerkt. Na sluiten wordt de agenda opnieuw uit de database geladen.

De bestaande uurknop en vrije bordvakken blijven directe ingangen naar hetzelfde reservatieformulier. Het formulier toont expliciet laadstatussen en foutmeldingen.

## Niet uitgevoerd

- Een echte Supabase/PostgreSQL-uitvoering van de migratie.
- Een end-to-end browser- of smartphone-test tegen het echte Supabase-account en de ADO-Worker.
- De lokale headless Chromium-test kon niet starten door een omgevingsblokkade (`ERR_BLOCKED_BY_ADMINISTRATOR`).

De fix is dus statisch gecontroleerd; bevestiging in de echte app blijft nodig na publicatie.
