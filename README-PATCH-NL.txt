BAL ENZO CLUB APP – PATCH V7.10.59

Deze patch past de keuze van de startspeler aan bij Vrij spelen.

NIEUW
- Bij het invoeren van de spelersnamen staat de keuze voor de starter niet langer in het formulier.
- Na het indrukken van 'Start wedstrijd' verschijnt een aparte pop-up: 'Wie start wedstrijd?'.
- Iedere speler krijgt een eigen keuzeknop. Door op een naam te tikken, start de wedstrijd met die speler.
- Met 'Terug' sluit je de pop-up en kun je de namen of wedstrijdinstellingen nog aanpassen.
- Ook wanneer je vanaf het scorebord een nieuw lokaal spel start, kun je opnieuw kiezen wie begint.
- De startspeler van een volgende leg blijft onafhankelijk van de winnaar van de vorige leg: de starter schuift telkens door naar de volgende speler.

DE ROTATIE
Bij 301/501/701 wordt de eerste starter gekozen in de pop-up. Na iedere afgewerkte leg start de volgende speler, ongeacht wie de vorige leg won. Bij twee spelers wisselt de starter dus telkens tussen beide spelers.

INSTALLATIE
1. Maak een back-up van de huidige appnl-test-map.
2. Pak deze ZIP uit in de hoofdmap van appnl-test.
3. Behoud de mapstructuur en overschrijf alleen de vier bestanden in deze ZIP.
4. Laat de bestaande .git-map ongemoeid.
5. Push uitsluitend naar Balenzo/appnl-test nadat je lokaal hebt gecontroleerd.

Er zijn geen Supabase-wijzigingen nodig. Test de pop-up en de startvolgorde eerst op het scorebord in appnl-test.

GEWIJZIGDE BESTANDEN
- darts/tablet.js
- darts/tablet.css
- darts/tablet.html
- darts/sw.js
