# Bal Enzo Darts V7.10 — technisch testverslag

## Basis en behoud

- Gebouwd op `Bal_Enzo_Darts_V7.9.2_Kalenderfix.zip`.
- Alle 51 oorspronkelijke ZIP-bestanden zijn in de nieuwe pakketbasis behouden.
- `tablet.html`, `tablet.js`, `tablet.css` en `tablet-manifest.json` zijn byte voor byte identiek aan de basisversie.
- De originele V7.9.2-fallback is niet aangepast.

## Uitgevoerde controles

- JavaScript-syntaxcontrole met `node --check`: 8 bestanden geslaagd (`app.js`, `auth.js`, `admin.js`, `club-darts.js`, `tablet.js`, `notifications.js`, `kiosk-guard.js`, `sw.js`).
- JSON-controle: beide manifestbestanden zijn geldig.
- Frontend/databasecontract: de gebruikte kalender-, reserverings- en betaal-RPC-namen zijn aanwezig in de migratie.
- Tijdzonecontrole: de kalender zet het lokale Belgische startuur om naar een ISO-tijdstip zonder dubbele timezone-correctie.
- Service-workercontrole: pushberichten worden getoond en het aanklikken navigeert naar de meegestuurde appsectie.
- SQL-statische controle: 936 regels; 10 nieuwe/vervangen functies; aanhalingstekens, dollar-quoted function bodies, haakjes en BEGIN/COMMIT-grenzen zijn in balans.
- ZIP-integriteit: de uiteindelijke ZIP wordt met `ZipFile.testzip()` gecontroleerd.

## Niet uitgevoerd / nog door de club te testen

- De SQL-migratie is niet uitgevoerd op het echte Supabase-project en niet door een draaiende PostgreSQL-server gecompileerd. De statische controle is geen vervanging voor die test.
- Er is geen volledige end-to-endtest uitgevoerd met twee echte appaccounts, twee tablets, pushbezorging of gelijktijdige boekingsverzoeken.
- ADO-uitval is in code behandeld, maar niet live tegen de Worker gesimuleerd.

Voer daarom eerst de SQL-migratie uit in een testomgeving of met een recente databaseback-up. Test daarna met twee accounts: voorstel, goedkeuring, weigering, intrekken, Challenge, overlappende boekingen en League-betalingen. Publiceer pas daarna naar productie.
