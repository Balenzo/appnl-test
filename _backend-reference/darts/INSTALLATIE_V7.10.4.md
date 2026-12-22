# Installatie Bal Enzo Darts V7.10.4

1. Bewaar de volledige V7.10.3-ZIP als fallback.
2. Deze release bevat uitsluitend frontendaanpassingen. Er is **geen nieuwe SQL-migratie** voor V7.10.4 nodig.
3. Voor de kalenderwerking moet de database wel reeds de eerdere V7.9-kalendermigratie, V7.10-reservatiemigratie en V7.10.3-Challenge-kalendermigratie bevatten.
4. Publiceer de volledige inhoud van `Bal_Enzo_Darts_V7.10.4_Kalender_League_Challenge.zip` naar je bestaande GitHub Pages-repository. Gebruik geen losse bestanden uit verschillende versies door elkaar.
5. Sluit de PWA volledig en open ze opnieuw. De service-worker-cache is verhoogd naar `balenzo-darts-v7.10.4`.
6. Open **Bordbeschikbaarheid**, tik op een vrij uur en controleer beide keuzepaden:
   - Challenge match → Volgende → bestaand Challenge-formulier.
   - Bal Enzo League → Volgende → eigen nog te spelen League-wedstrijden.

## Wat de League-lijst gebruikt

De frontend roept de bestaande beveiligde Supabase-RPC `app_get_bookable_matches()` aan. Die functie geeft de boekbare League-wedstrijden terug waarbij de ingelogde speler betrokken is; afgeronde, reeds gereserveerde of niet-beschikbare wedstrijden horen niet in de lijst te staan.

## Databasevoorwaarden

V7.10.4 maakt geen tabellen, kolommen, functies of policies aan. Voer de V7.10.4-bestanden daarom niet als SQL uit. Als de eerdere V7.9-, V7.10- of V7.10.3-migratie nog ontbreekt, moet die eerst in Supabase worden uitgevoerd volgens de eerdere installatie-instructies.
