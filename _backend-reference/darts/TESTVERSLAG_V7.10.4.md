# Testverslag Bal Enzo Darts V7.10.4

## Uitgevoerde controles

- `node --check` op alle 8 JavaScript-bestanden: geslaagd.
- JSON-parsing van `manifest.json` en `tablet-manifest.json`: geslaagd.
- CSS-parsecontrole: geslaagd.
- ZIP-integriteit (`unzip -t`): geslaagd.
- Mocked browser-flow op mobiel viewport: geslaagd.
  - Tik op een uur opent de keuze tussen Challenge match en Bal Enzo League.
  - De knop Volgende blijft uitgeschakeld tot een keuze gemaakt is.
  - Challenge match toont, indien aanwezig, bestaande aanvaarde Challenges om in te plannen én het bestaande formulier om een nieuwe Challenge voor te stellen.
  - Het nieuwe Challenge-formulier roept `create_scheduled_challenge` aan met tegenstander, bord, tijdstip, speelduur, startscore en Best of.
  - Bal Enzo League toont uitsluitend de League-match uit de gemockte respons; de gemockte Challenge-match komt niet in de lijst.
  - De selectie roept `create_board_reservation` aan met de gekozen match, bord, datum/uur en speelduur.
  - Bij een gesimuleerde ADO-storing blijft de kalender bruikbaar en wordt geen `.board-calendar-note`-banner getoond.
  - Browser page errors tijdens de flow: geen.
- De vier tabletbestanden zijn byte voor byte identiek aan de V7.10.3-bron: geslaagd.
- V7.10.3-bron-ZIP is niet overschreven.

## Niet uitgevoerd

- Geen live Supabase/PostgreSQL-test met echte accounts.
- Geen echte pushmelding of echte dubbele boekingsrace uitgevoerd.
- De browserflow gebruikte een gecontroleerde Supabase-mock. De backend blijft afhankelijk van de eerder uitgevoerde V7.9-, V7.10- en V7.10.3-migraties.

## SQL

V7.10.4 bevat geen databasewijzigingen en heeft daarom geen nieuwe SQL-migratie. De bestaande `app_get_bookable_matches()` en `create_board_reservation()` RPC's worden hergebruikt.
