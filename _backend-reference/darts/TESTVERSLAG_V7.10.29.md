# Testverslag V7.10.29

## Automatisch gecontroleerd
- `tablet.js` JavaScript-syntaxis.
- De checkout-pop-up bevat drie dartskeuzes gevolgd door een volledige breedte knop **Terug**.
- De handler voor **Terug** sluit alleen de pop-up en laat `entry` intact.
- De oude popup-knop **Ongedaan** is verwijderd; de algemene scorebordfunctie Ongedaan blijft bestaan.
- HTML en service-worker assetreferenties gebruiken versie 7.10.29.
- ZIP-integriteit.

## Nog handmatig te testen
- Visuele weergave en tikbaarheid op de echte tablet/laptop.
- Na Terug moet de ingevoerde score zichtbaar blijven en aanpasbaar zijn.
- Daarna checkout voltooien met 1, 2 of 3 darts.

Geen fysieke tablet- of live Supabase-test uitgevoerd.
