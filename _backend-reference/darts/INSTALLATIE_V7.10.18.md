# Installatie V7.10.18 – Openingsuren

1. Maak bij voorkeur een back-up van de Supabase-database.
2. Voer `V7.10.18_Openingsuren_Kalender.sql` volledig uit in Supabase SQL Editor.
3. Vervang de GitHub-bestanden door alle bestanden uit deze ZIP en push.
4. Open de PWA opnieuw. De service worker is opgehoogd naar V7.10.18 en haalt de nieuwe bestanden op; verwijderen/herinstalleren is niet nodig.
5. Open het beheerderspaneel → **Openingsuren**. Stel per weekdag in of Bal Enzo open is en welke uren gelden.
6. Opslaan. De bordkalender toont vanaf dan alleen de tijdsloten binnen de openingsuren.

Een sluitingstijd vroeger dan de openingstijd betekent dat Bal Enzo na middernacht sluit. Voorbeeld: opening 13:00, sluiting 01:00. Voor een gewone zaterdag 13:00–19:00 stel je opening 13:00 en sluiting 19:00 in. De kalender toont dan starturen 13:00 tot en met 18:00; 19:00 is het sluitingsuur en krijgt geen nieuw starttijdslot.

De migratie gebruikt als startwaarden 08:00–01:00 voor alle dagen (het oude kalenderbereik), zodat er geen dag onbedoeld verdwijnt voordat de beheerder de werkelijke openingsuren invult.
