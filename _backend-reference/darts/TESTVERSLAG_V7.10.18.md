# Testverslag V7.10.18

Lokaal uitgevoerd:
- JavaScript-syntaxcontrole voor `app.js` en `admin.js`.
- Controle dat de SQL-migratie de openingsurentabel, RPC's, triggercontrole en patch van de oude vaste tijdsgrens bevat.
- ZIP-integriteitscontrole.

Nog te bevestigen op de live omgeving:
- SQL-migratie succesvol uitvoeren.
- Openingsuren opslaan in het beheerderspaneel.
- Kalender toont alleen open uren (bijvoorbeeld zaterdag 13:00–19:00).
- Server weigert reservaties buiten openingsuren en aanvaardt tijdstippen binnen openingsuren.
