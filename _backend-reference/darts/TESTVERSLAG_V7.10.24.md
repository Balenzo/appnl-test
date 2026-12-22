# Testverslag – Bal Enzo Darts V7.10.24

## Lokaal uitgevoerd
- JavaScript-syntaxcontrole met `node --check` op de aangepaste `tablet.js` en `sw.js`.
- Controle dat de nieuwe game-types in de selectie, spelregels en lokale game-engine aanwezig zijn.
- Controle van de Challenge-onderbreek-/hervat-RPC-aanroepen en de SQL-migratie.
- Controle dat de scorepad via `pointerdown` werkt en de score als lokale invoerstring wordt opgebouwd voordat OK wordt verzonden.
- Controle dat de aparte 3-darts-bediening uit de online scorebordweergave is verwijderd en de checkout-dialoog 1/2/3 darts vraagt.
- Controle dat cacheversies in `index.html`, `admin.html`, `tablet.html` en `sw.js` op 7.10.24 staan.

## Niet live getest
- De SQL-migratie is niet uitgevoerd op de live Supabase-database.
- De RPC's voor onderbreken en hervatten zijn niet met een echte Challenge en twee PINs op een fysiek dartbord doorlopen.
- De speltypes zijn niet end-to-end met echte darts en meerdere fysieke scoreborden getest.
- Snelle tikken zijn via de eventimplementatie gecontroleerd, niet met een fysiek touchscreen gemeten.
- Er is geen volledige offline wachtrij of achtergrond-synchronisatie voor Challenge/League/Training in deze versie.

## Interpretatie
De lokale controles bevestigen dat de gewijzigde JavaScript-bestanden syntactisch geldig zijn en de nieuwe flows in de code zijn opgenomen. Dat bewijst nog niet dat de live Supabase-RPC's, PIN-flow of ieder speltype in de praktijk foutloos werken. Doorloop de scenario's uit `INSTALLATIE_V7.10.24.md` voordat je deze versie op alle clubscoreborden inzet.
