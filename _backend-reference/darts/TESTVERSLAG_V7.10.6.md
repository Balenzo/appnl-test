# Testverslag Bal Enzo Darts V7.10.6 – standaard 60 minuten

## Uitgevoerde controles

- Mobiele browsertest met gecontroleerde Supabase-mock: geslaagd.
  - Nieuw Challenge-formulier bevat exact 30, 60, 90 en 120 minuten.
  - Bestaande Challenge-reservatie bevat exact 30, 60, 90 en 120 minuten.
  - League-reservatie bevat exact 30, 60, 90 en 120 minuten.
  - In alle drie de formulieren staat 60 minuten standaard geselecteerd.
  - Een gebruiker kan de standaard wijzigen naar 30 minuten; de RPC ontvangt `p_duration_minutes: 30`.
  - Challenge-, League- en bestaande Challenge-formulieren blijven bereikbaar.
  - ADO-waarschuwingsbanner blijft afwezig.
  - Geen browser page errors tijdens deze test.
- `node --check` op alle JavaScript-bestanden: geslaagd.
- JSON-parsing van `manifest.json` en `tablet-manifest.json`: geslaagd.
- De vier tabletbestanden (`tablet.html`, `tablet.css`, `tablet.js`, `tablet-manifest.json`) zijn byte voor byte identiek aan V7.10.5.
- Bestaande V7.10.5-SQL-migratie is ongewijzigd opgenomen. Er is geen nieuwe SQL nodig voor het wijzigen van de vooraf geselecteerde frontendwaarde.
- ZIP-integriteit (`unzip -t`): geslaagd.

## Beperkingen

- De browsertest gebruikt gecontroleerde Supabase-mockgegevens. Dit bewijst de presentatie en frontend-RPC-argumenten, maar is geen live test op het Supabase-project.
- Er zijn geen databasewijzigingen aangebracht en er is geen nieuwe SQL-migratie nodig.
