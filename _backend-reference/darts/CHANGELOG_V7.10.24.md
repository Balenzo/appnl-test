# Bal Enzo Darts V7.10.24

## Vrij spelen: extra dartspellen
- Nieuwe lokale speltypes: 301, 701, Cricket, Tactics, Around the Clock, Killer, Shanghai en Halve It. 501 blijft beschikbaar.
- Bij elk spel staat een knop **Uitleg** met de spelregels.
- Vrije spellen kunnen met 2 tot 8 spelers worden opgezet. Killer vereist minstens 3 spelers.
- Instelbare varianten: Around the Clock (gewoon, doubles, triples, omgekeerd en single/double/triple), Shanghai (7, 9, 10 of 20 rondes), Killer (1/3/5 levens), Halve It (40/50/100 startpunten) en Tactics (zes nummers van 10 t/m 20 plus bull).
- Lokale vrije spellen bewaren de actuele stand en beurt in de browseropslag van het scorebord, zodat je na een herlaad of terugkeer naar het startscherm kunt hervatten.

## Laatste beurt en checkout
- Laatste ingevoerde beurt wordt getoond in Vrij spelen, Cricket, de nieuwe lokale dartspellen en in Challenge/League op hetzelfde scorebord.
- De aparte knop om tijdens de beurt het aantal darts te kiezen is verwijderd.
- Zodra een speler exact 0 bereikt, verschijnt een pop-up om 1, 2 of 3 darts voor de laatste beurt aan te duiden.
- De checkoutkeuze wordt één keer getoond, ook bij snelle herhaalde tikken op OK.
- Scoreknoppen reageren via `pointerdown`; cijferinvoer wordt lokaal opgebouwd en pas na OK als score verzonden. Daardoor is de invoer van bijvoorbeeld 5 gevolgd door 5 niet afhankelijk van twee netwerkverzoeken.

## Challenge Match onderbreken en hervatten
- Een actieve Challenge kan tijdelijk worden onderbroken zonder de stand of legs te wissen.
- Het dartbord wordt vrijgegeven voor een andere wedstrijd.
- Via Challenge Match → Onderbroken challenge hervatten verschijnt de lijst met onderbroken wedstrijden.
- Hervatten koppelt de wedstrijd terug aan het bord en vraagt beide spelers opnieuw om hun persoonlijke PIN.
- Wordt de PIN-dialoog bij het hervatten geannuleerd, dan wordt de wedstrijd terug in de lijst met onderbroken challenges geplaatst.

## Stopbediening
- Op het scorebord en op het startscherm is een opvallende rode knop **Stop match** toegevoegd wanneer er een actieve of lokaal hervatbare wedstrijd is.
- Een definitieve stop vraagt bevestiging; Startscherm laat een lokale wedstrijd bewaard zodat ze later kan worden hervat.

## Synchronisatie en offlinegedrag
- Vrije speltypes, scores, beurtberekeningen en lokale spelstanden draaien lokaal op de tablet. Vrij spelen vraagt geen Supabase-verzoek per cijfer of per dart.
- Challenge, League en trainingen blijven online functies: hun score-/resultaatopslag en PIN-verificatie vereisen momenteel een verbinding met Supabase. Deze release introduceert hiervoor nog geen volledige offline wachtrij of achtergrond-synchronisatie.
- Offline gebruik van het lokale scorebord vereist dat de PWA en assets eerder online zijn geladen/gecached en het scorebord al geactiveerd is.

## Database
- Nieuwe migratie: `V7.10.24_Challenge_Onderbreken.sql`.
- De migratie maakt de tijdelijke lijst met onderbroken Challenge-wedstrijden en de drie bijbehorende RPC-functies aan.
- Voer de migratie uit vóór je de nieuwe hervatfunctie gebruikt.

## Bron spelregels
- De spelvarianten zijn gebaseerd op de spelbeschrijvingen op Pro-Darts: https://pro-darts.be/verschillende-dartspelletjes-op-een-rij/.
