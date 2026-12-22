# Testverslag – Bal Enzo Darts V7.10.26

## Uitgevoerd
- `node --check tablet.js` – JavaScript-syntaxiscontrole.
- `node --check sw.js` – service-worker syntaxiscontrole.
- Statische controle: lokale Vrij-spelen-undo-knop heeft label en blijft gekoppeld aan `undoLocalFree`.
- Statische controle: online scorebord-undo-knop heeft label en blijft gekoppeld aan `undo`; dubbel tikken tijdens de RPC wordt geblokkeerd.
- Statische controle: cacheverwijzingen in `tablet.html` en `sw.js` gebruiken versie 7.10.26.
- Bevestigd dat geen SQL-bestand is gewijzigd of nodig is.

## Niet uitgevoerd
- Geen fysieke tablet-/touchscreen-test.
- Geen live GitHub-, Supabase- of RPC-test uitgevoerd.
- Undo op een live League- of Challenge-wedstrijd moet na publicatie op het testbord worden gecontroleerd.
