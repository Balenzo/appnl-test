# Testverslag V7.10.21

## Lokaal uitgevoerd
- `node --check tablet.js` – geslaagd.
- `node --check app.js` – geslaagd.
- `node --check admin.js` – geslaagd.
- `node --check auth.js` – geslaagd.
- `node --check notifications.js` – geslaagd.
- `node --check` voor alle negen JavaScript-bestanden – geslaagd.
- Controle van checkoutroutes uitgevoerd op voorbeeldscores 170, 167, 121, 100, 50, 40, 32, 20 en 169.
- Alle HTML-, CSS-, JavaScript-, SQL- en documentbestanden zijn opgenomen in de ZIP.
- Cacheversies in `index.html`, `tablet.html`, `admin.html` en `sw.js` bijgewerkt naar 7.10.21.
- Home-herstel gecontroleerd: laatste actieve wedstrijd wordt opnieuw gevalideerd wanneer de home-payload tijdelijk geen current-match-pointer bevat.

## Niet live uitgevoerd
- Geen verbinding met de live Supabase-database; de nieuwe PIN-paar-RPC's zijn dus niet live getest.
- Geen test met twee echte spelers/PIN's.
- Geen fysieke scorebord- of laptoptest.
- GitHub Pages is niet gepubliceerd vanuit deze build.

De nieuwe SQL-migratie moet eerst in Supabase worden uitgevoerd voordat de nieuwe start- en resultaatbevestiging via de transactionele RPC's werkt.
