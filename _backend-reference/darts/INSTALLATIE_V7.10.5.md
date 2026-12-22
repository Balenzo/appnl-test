# Installatie Bal Enzo Darts V7.10.5

1. Bewaar V7.10.4 als fallback.
2. Controleer dat V7.9, V7.10 en V7.10.3 al in Supabase zijn uitgevoerd.
3. Voer uitsluitend de nieuwe migratie `supabase/sql/v7.10.5-speelduur-30-60-90-120.sql` uit in Supabase SQL Editor.
4. Publiceer daarna de volledige inhoud van `Bal_Enzo_Darts_V7.10.5_Speelduur_30_60_90_120.zip` naar de bestaande GitHub Pages-repository.
5. Sluit de PWA volledig en open ze opnieuw. De service-worker-cache is verhoogd naar `balenzo-darts-v7.10.5`.
6. Test bij een vrij tijdslot achtereenvolgens de formulieren voor nieuwe Challenge, bestaande Challenge en League. In elk formulier moeten de opties 30, 60, 90 en 120 minuten zichtbaar zijn; 90 minuten staat standaard geselecteerd.

## Belangrijk

De V7.10.5-migratie is aanvullend. Voer de eerdere V7.9-, V7.10- of V7.10.3-migraties niet opnieuw uit wanneer die al succesvol zijn uitgevoerd. De migratie is in deze werkomgeving statisch gecontroleerd, maar niet op het live Supabase-project uitgevoerd.
