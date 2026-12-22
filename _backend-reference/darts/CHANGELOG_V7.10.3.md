# Bal Enzo Darts V7.10.3 – Challenge vanuit bordkalender

## Nieuw

- Vanuit een vrij uur of vrij bord in **Bordbeschikbaarheid** kan een speler nu rechtstreeks een nieuwe Challenge voorstellen.
- De speler kiest de tegenstander, startscore, Best of, dartbord, speelduur en optioneel een bericht.
- Datum en startuur worden overgenomen uit de geselecteerde kalendercel.
- De uitnodiging bevat het bordmoment en verschijnt voor beide spelers in de kalender.
- De tegenstander kan de Challenge en het bordmoment samen aanvaarden of weigeren. De uitdager kan een openstaand voorstel intrekken.
- Na aanvaarding wordt het bordmoment server-side opnieuw gecontroleerd en definitief geboekt zodra de bestaande Challenge-flow de wedstrijd heeft aangemaakt.
- Pending Challenge-voorstellen blokkeren overlappende boekingen voor het bord en de betrokken spelers.
- De Challengehistoriek toont het voorgestelde bord en de speelduur.

## Behouden

- Bestaande League-reservaties blijven via de bestaande dubbele goedkeuringsflow werken.
- Reeds aanvaarde Challenges kunnen nog steeds vanuit de kalender worden ingepland.
- Gewone Challenge-uitnodigingen buiten de kalender blijven werken.
- ADO blijft een afzonderlijke kalenderbron.
- De vier tabletbestanden zijn ongewijzigd overgenomen uit V7.10.2.
- V7.10.2 blijft als fallback beschikbaar.

## Database

Aanvullende migratie: `V7.10.3_Challenge_Kalender_Migratie.sql`.

Voer deze uit na de bestaande V7.9- en V7.10-kalender-/reservatiemigraties. Deze migratie vervangt de bestaande migraties niet.
