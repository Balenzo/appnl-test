# V7.10.20 – Challenge-verbeteringen en testscorebord

- Op de mobiele Challenge Match-pagina kunnen nu zowel Speler 1 als Speler 2 expliciet gekozen worden. De beheerder kan namens twee spelers een uitnodiging versturen; een gewone speler kiest zichzelf als Speler 1.
- De spelerskeuzelijst bevat actieve clubspelers met een gekoppeld app-account. Beide deelnemers hebben een persoonlijke PIN nodig om de wedstrijd op het scorebord te starten.
- De kalenderflow voor een nieuwe Challenge gebruikt dezelfde expliciete keuze van twee spelers. Kalenderreservaties blijven beperkt tot Bord 1 en Bord 2.
- De fout bij opeenvolgende PIN-bevestigingen wordt aangepakt door na de eerste bevestiging de actuele wedstrijdstatus en revisie opnieuw op te halen voordat Speler 2 bevestigt.
- De grote knop onderaan “Verder met actieve wedstrijd” is verwijderd. Hervatten staat compact in de bovenbalk.
- Een kleine knop “Reset” verschijnt uitsluitend bij een actieve Challenge Match. De reset annuleert de Challenge zonder resultaat/statistieken te verwerken en geeft het dartbord vrij. League- en vrijspeelwedstrijden kunnen niet via deze knop gereset worden.
- Het derde dartbord “Testbord (laptop)” wordt toegevoegd. De testpagina gebruikt een aparte lokale registratiesleutel, zodat de registraties van Dartbord 1 en 2 niet overschreven worden.
- Het testscorebord is bereikbaar via `tablet.html?test=3` en wordt niet aangeboden in de bordkalender.
- Nieuwe eenmalige Supabase-migratie: `V7.10.20_Challenge_Reset_Testbord.sql`.
