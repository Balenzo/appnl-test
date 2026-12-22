# Installatie Bal Enzo Darts V7.10.3

1. Bewaar V7.10.2 als fallback en maak een recente Supabase-back-up.
2. Controleer dat de V7.9-kalender- en V7.10-reservatiemigraties reeds succesvol zijn uitgevoerd.
3. Voer `V7.10.3_Challenge_Kalender_Migratie.sql` volledig uit in Supabase → SQL Editor.
4. Controleer of Supabase geen SQL-fout meldt.
5. Publiceer daarna de volledige inhoud van de ZIP naar de bestaande GitHub Pages-repository.
6. Sluit de PWA volledig en open ze opnieuw, zodat de service-workercache van V7.10.3 wordt geladen.

## Een nieuwe Challenge inplannen

1. Open **Bordbeschikbaarheid**.
2. Kies een datum en tik op een uur waarop minstens één bord vrij is, of tik rechtstreeks op **Vrij +** bij een bord.
3. Vul bij **Nieuwe Challenge voorstellen** de tegenstander, startscore, Best of, het bord en de speelduur in.
4. Verstuur het voorstel. De tegenstander ziet de Challenge met datum, uur en bord in zijn/haar kalender en Challenge-overzicht.
5. De tegenstander kan **Challenge + reservatie aanvaarden** of **Weigeren**. De uitdager kan het voorstel intrekken.
6. Na aanvaarding wordt het moment definitief geboekt. Als het slot intussen door iets anders is ingenomen, wordt de aanvaarding geweigerd en blijft de Challenge openstaan.

## Belangrijk

De V7.10.3-migratie is aanvullend. Voer ze één keer uit op de database waarop V7.9 en V7.10 al zijn geïnstalleerd. Voer ze niet opnieuw of op productie uit bij een foutmelding zonder eerst de volledige fout te controleren. De nieuwe flow is statisch gecontroleerd maar nog niet live uitgevoerd tegen PostgreSQL/Supabase; test ze eerst met twee accounts.
