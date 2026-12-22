# Testverslag Bal Enzo Darts V7.10.5 – speelduur

## Uitgevoerde controles

- `node --check` op alle 9 JavaScript-bestanden: geslaagd.
- JSON-parsing van `manifest.json` en `tablet-manifest.json`: geslaagd.
- Statische controle van de V7.10.5-SQL-migratie: transactiegrenzen, dollar-quoted blokken, vereiste tabellen/RPC-signatures en alle speelduurvalidaties gecontroleerd.
- Mobiele browsertest met gecontroleerde Supabase-mock: geslaagd.
  - Nieuw Challenge-formulier bevat 30, 60, 90 en 120 minuten.
  - Bestaande Challenge-reservatie bevat dezelfde vier keuzes.
  - League-reservatie bevat dezelfde vier keuzes.
  - 90 minuten staat standaard geselecteerd.
  - Een nieuw Challenge-voorstel met 30 minuten stuurde `p_duration_minutes: 30` naar de gemockte `create_scheduled_challenge`-RPC.
  - Een League-reservatie met 30 minuten stuurde `p_duration_minutes: 30` naar de gemockte `create_board_reservation`-RPC.
  - De League-keuzeflow, Challenge-keuzeflow en afwezigheid van de ADO-waarschuwingsbanner bleven werken.
  - Geen browser page errors tijdens deze test.
- De vier tabletbestanden (`tablet.html`, `tablet.css`, `tablet.js`, `tablet-manifest.json`) zijn byte voor byte identiek aan V7.10.4.
- ZIP-integriteit (`unzip -t`): geslaagd.
- De losse SQL-migratie is byte voor byte identiek aan de SQL in de ZIP.

## Databasecompatibiliteit

- De nieuwe additieve migratie voegt 30 minuten toe aan de bestaande databasechecks en RPC-validaties.
- Legacyduurwaarden 150 en 180 blijven in de database toegestaan om reeds opgeslagen boekingen of Challenge-voorstellen niet ongeldig te maken. De frontend biedt ze niet meer aan.
- De service-worker-cache is verhoogd naar `balenzo-darts-v7.10.5`.

## Niet uitgevoerd

- De SQL-migratie is niet uitgevoerd op het live Supabase-project en niet tegen een echte PostgreSQL-server gecompileerd.
- Er is geen echte end-to-endtest uitgevoerd met twee echte speleraccounts, echte pushmeldingen of echte gelijktijdige boekingspogingen.
- De browsertest gebruikte gecontroleerde mockgegevens; die bewijst de frontendkeuzes en RPC-argumenten, niet de werking van de live database.
