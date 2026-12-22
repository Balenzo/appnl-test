# Bal Enzo Darts V7.10.4 – kalenderkeuze League / Challenge

## Nieuw in Bordbeschikbaarheid

- Tik op een vrij uur of vrij bord opent eerst een compacte keuze: **Challenge match** of **Bal Enzo League**.
- Na **Volgende** bij Challenge verschijnt het bestaande formulier voor een nieuwe Challenge, met tegenstander, startscore, Best of, bord, speelduur en optioneel bericht.
- Na **Volgende** bij League worden alleen de nog boekbare League-wedstrijden van het ingelogde clubspelersprofiel getoond. De onderliggende beveiligde RPC `app_get_bookable_matches()` bepaalt welke wedstrijden voor die speler beschikbaar zijn.
- De speler selecteert de League-wedstrijd en kiest het bord en de speelduur. Het voorstel gebruikt de datum en het uur dat in de kalender werd aangeklikt.
- De bestaande serverfunctie `create_board_reservation` blijft verantwoordelijk voor het versturen en controleren van het reservatievoorstel.
- Wanneer er geen openstaande League-wedstrijden zijn, verschijnt een duidelijke melding in de League-stap.

## ADO-melding

- De permanente statusbanner over de ADO-kalender is verwijderd uit Bordbeschikbaarheid.
- ADO blijft op de achtergrond opgehaald om ADO-thuismatchen als bordblokkering te verwerken.
- Bij een ADO-storing blijft de eigen Bal Enzo-kalender zichtbaar en bruikbaar. De fout wordt alleen naar de browserconsole geschreven, niet als vaste banner getoond.

## Behouden

- De V7.10-, V7.10.2- en V7.10.3-reservatie- en Challenge-RPC's zijn ongewijzigd.
- Geen databasewijzigingen en dus geen nieuwe SQL-migratie voor V7.10.4.
- De volledige tabletinterface is ongewijzigd overgenomen uit V7.10.3.
- V7.10.3 blijft als fallback beschikbaar.
