# Testverslag Bal Enzo Darts V7.10.7 – Best of 17

## Uitgevoerde controles

- `node --check` op alle 9 JavaScript-bestanden: geslaagd.
- JSON-controle van `manifest.json` en `tablet-manifest.json`: geslaagd.
- Controle van alle Best-of-keuzelijsten: exact 1, 3, 5, 7, 9, 11, 13, 15 en 17 legs.
- Mobiele browsertest met gecontroleerde Supabase-mocks: geslaagd.
  - Kalender-Challenge toont Best of 1 t/m 17.
  - Tablet direct Challenge toont Best of 1 t/m 17 en stuurde `p_best_of: 17` naar de gemockte RPC.
  - Vrij spelen met 2 spelers toont Best of 1 t/m 17 en stuurde `p_best_of: 17` naar `create_practice_match`.
  - Vrij spelen met 4 spelers toont dezelfde opties; het lokale scorebord ontvangt de gekozen Best-of-waarde.
  - De kalenderflow voor Challenge en League bleef werken; de speelduurkeuzes 30/60/90/120 en standaard 60 bleven behouden.
  - Geen browser page errors tijdens de uitgevoerde browsertests.
- Databasebroncontrole op basis van de aangeleverde schema-/functie-export: `create_challenge` en `create_practice_match` valideren oneven Best-of-waarden tot 31; de tabelconstraint op `darts_matches.best_of` laat eveneens 1 t/m 31 toe. De tabletfunctie `create_board_challenge_match` controleert eveneens tot 31.
- ZIP-integriteitscontrole: geslaagd.
- `tablet.html`, `tablet.css` en `tablet-manifest.json` zijn byte voor byte ongewijzigd. `tablet.js` is alleen aangepast voor de ruimere Best-of-keuze.

## SQL en live-status

Geen nieuwe SQL-migratie nodig; de bestaande databasevalidatie ondersteunt Best of 17. De SQL-functies zijn gecontroleerd aan de hand van de aangeleverde export, maar er is geen live RPC-transactie uitgevoerd op het Supabase-project.

## Opmerking over League en Dartsladder

Deze wedstrijden halen `best_of` uit competitie-/seizoensinstellingen. De database ondersteunt 17; bestaande gegenereerde wedstrijden houden hun huidige instelling. Om een nieuw schema met Best of 17 te genereren, moet `best_of: 17` vooraf in de competitie-instellingen worden ingesteld.
