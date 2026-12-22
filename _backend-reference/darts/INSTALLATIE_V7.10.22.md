# Installatie V7.10.22

## 1. Supabase
1. Maak bij voorkeur een databaseback-up.
2. Controleer dat de migraties t/m `V7.10.21_Challenge_PIN_Pair_Samenvatting.sql` zijn uitgevoerd.
3. Open Supabase → SQL Editor.
4. Voer `V7.10.22_Persoonlijke_PIN_en_Wedstrijdstatistieken.sql` één keer uit.
5. Controleer of de migratie zonder foutmelding eindigt. Deze migratie vervangt alleen `app_set_my_league_pin`; bestaande PIN-hashes worden niet verwijderd.

## 2. GitHub Pages
1. Vervang de bestaande repositorybestanden door de bestanden uit deze ZIP.
2. Commit en push alle wijzigingen.
3. Open de mobiele app en het testscorebord opnieuw. De cacheversie is 7.10.22.

## 3. Persoonlijke PIN instellen
1. Meld je aan in de app.
2. Open Profiel → Persoonlijke scorebord-PIN.
3. Stel een PIN van exact vier cijfers in. Een clubprofiel koppelen is hiervoor niet nodig.
4. Als je wel een clubprofiel hebt, wordt dezelfde PIN gekoppeld aan je account- en clubspeler-ID.

## 4. Uitgebreide wedstrijdsamenvatting testen
1. Gebruik Testbord 3 op de laptop.
2. Start een nieuwe 501-wedstrijd en registreer alle beurten via het scorebord.
3. Speel minstens één leg uit en beëindig de wedstrijd.
4. Controleer voor beide spelers Game Averages, Amount, Finish en Legs.
5. Gebruik Ongedaan maken tijdens een wedstrijd en controleer dat de bijhorende beurt niet meer in de samenvatting meetelt.

## Belangrijke beperking van statistiekregistratie
De uitgebreide beurtenstatistieken worden vanaf deze versie lokaal per wedstrijd bijgehouden op het scorebord waarop de wedstrijd wordt gespeeld. Bij een herstart op hetzelfde toestel blijven ze in de browseropslag bewaard. Als een wedstrijd op een ander scorebord wordt hervat of de lokale browseropslag wordt gewist, kunnen eerder geregistreerde beurten ontbreken. Een latere server-side scorehistoriek is nodig om deze statistieken volledig apparaat-onafhankelijk en historisch op te bouwen. **Doubles Hit** telt op dit moment de geslaagde checkout-dubbels; losse dubbelhits tijdens gewone beurten kunnen niet geteld worden omdat de app geen individuele dartposities registreert.
