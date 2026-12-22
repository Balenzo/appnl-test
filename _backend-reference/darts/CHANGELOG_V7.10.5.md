# Bal Enzo Darts V7.10.5 – speelduur 30/60/90/120 minuten

## Aanpassing

- Alle speelduurkeuzes in de kalender bieden nu 30, 60, 90 en 120 minuten aan.
- 90 minuten blijft de vooraf geselecteerde standaardwaarde.
- Dit geldt voor bestaande League-wedstrijden, bestaande Challenges en nieuwe Challenge-uitnodigingen.
- Service-worker-cache verhoogd naar `balenzo-darts-v7.10.5`, zodat de bijgewerkte keuzelijst na publicatie wordt opgehaald.

## Database

- Nieuwe additieve migratie: `supabase/sql/v7.10.5-speelduur-30-60-90-120.sql`.
- De migratie past de checks op bordboekingen, reservatievoorstellen en Challenge-voorstellen aan.
- De bestaande RPC's `create_board_reservation` en `create_scheduled_challenge` accepteren 30 minuten.
- Legacywaarden 150 en 180 blijven op databaseniveau toegestaan om reeds opgeslagen boekingen te behouden. Ze worden niet meer aangeboden in de nieuwe frontend.
- De bestaande beveiliging, goedkeuringsflow, locks en functierechten worden behouden.
