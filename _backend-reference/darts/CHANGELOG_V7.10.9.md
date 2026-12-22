# Bal Enzo Darts V7.10.9

- Privéberichten: ontbrekende SELECT-toegang op `player_conversations` toegevoegd; bestaande RLS-beveiliging blijft gelden.
- Bal Enzo League: de League-pagina is voortaan ook zonder login te openen.
- Bij het openen van de League verschijnt eerst uitsluitend de League-uitleg uit het welkomstscherm.
- Na bevestiging ziet iedereen de actuele inschrijvingen/deelnemers.
- Inschrijven is alleen zichtbaar voor ingelogde gebruikers met een gekoppeld actief clubspelersprofiel en wanneer de inschrijving openstaat. De bestaande beveiligde inschrijvings-RPC wordt gebruikt.
- Service-worker cacheversie verhoogd naar V7.10.9.

## Database
Voer `V7.10.9_League_Berichten_Migratie.sql` éénmalig uit in Supabase SQL Editor.
