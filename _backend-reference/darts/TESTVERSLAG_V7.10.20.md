# Testverslag V7.10.20

## Uitgevoerde controles

- `node --check app.js` – geslaagd.
- `node --check auth.js` – geslaagd.
- `node --check tablet.js` – geslaagd.
- `node --check admin.js` – geslaagd.
- Cacheversies in `index.html`, `tablet.html`, `admin.html` en `sw.js` bijgewerkt naar 7.10.20.
- Frontend gecontroleerd op de nieuwe challengekeuze met twee deelnemers, aparte laptop-token en Challenge-only resetknop.
- SQL-migratie nagekeken op samenhang met de bestaande V7.10-schemafuncties en -tabellen.

## Niet uitgevoerd

- Geen verbinding met de live Supabase-database vanuit deze build; de SQL-migratie is dus niet live uitgevoerd.
- Geen test met twee echte spelers/PIN's, een fysiek scorebord of de laptopregistratie.
- GitHub Pages is niet gepubliceerd vanuit deze build.

Voer daarom eerst de SQL-migratie uit en test daarna met twee testaccounts voordat de wijzigingen op een clubavond gebruikt worden.
