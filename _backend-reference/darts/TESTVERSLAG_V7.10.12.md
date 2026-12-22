# V7.10.12 validatie

Deze release bevat een gerichte broncode- en databasepatch.

Statisch gecontroleerd:
- League `Nieuw seizoen` roept voor een League het RPC `admin_create_signup_season` aan.
- De zelfinschrijvingsfunctie bestaat in de huidige database-audit en de migratie herdefinieert die met expliciete admincontrole en grants.
- De chat-RPC's lezen/valideren `profiles` in plaats van `club_players`.
- De chat UI stuurt al het gesprekspartner-ID door als UUID; dit is nu de profiel-ID.
- De service-worker-cache is verhoogd naar V7.10.12.

Niet live getest:
- SQL-uitvoering op het Supabase-project.
- Twee echte accounts die berichten versturen/ontvangen.
- Nieuwe League-draft tot en met wedstrijdplanning en tabletbevestiging.

Voer de controle uit volgens `INSTALLATIE_V7.10.12.md` voordat je de app als volledig gevalideerd beschouwt.
