# Testverslag Bal Enzo Darts V7.10.3

## Uitgevoerde controles

- `node --check` op alle 9 JavaScript-bestanden: geslaagd.
- JSON-parsing van `manifest.json` en `tablet-manifest.json`: geslaagd.
- Basiscontrole van CSS-accolades en commentaar/string-afsluitingen: geslaagd.
- Statische controle van de V7.10.3 SQL-migratie: 7 functieblokken, 1 constraints-DO-blok, gebalanceerde dollar-quoted bodies en haakjes, één BEGIN/COMMIT-transactie: geslaagd.
- Controle dat de migratie geen `DROP TABLE`, `TRUNCATE` of `DELETE FROM` bevat: geslaagd. Er worden uitsluitend eigen V7.10.3-triggers met `DROP TRIGGER IF EXISTS` opnieuw aangemaakt.
- Controle van de frontend-RPC-naam en de bijbehorende SQL-signature: geslaagd.
- Tabletbestanden (`tablet.html`, `tablet.js`, `tablet.css`, `tablet-manifest.json`) zijn byte voor byte behouden uit V7.10.2.
- De V7.10.2-bron-ZIP is niet overschreven.

## Niet uitgevoerd

- De SQL is niet uitgevoerd op de live Supabase-database en is niet door een echte PostgreSQL-server gecompileerd.
- De volledige browserflow met twee echte accounts, pushmeldingen en gelijktijdige boekingspogingen is niet end-to-end getest. De headless browsertest kon in deze uitvoeringsomgeving niet starten door een browser-/netwerkblokkade.
- De Challenge-aanvaarding gebruikt bewust de bestaande `respond_to_challenge`-RPC. De aanvullende database-triggers koppelen de reeds door die bestaande flow aangemaakte Challenge-match aan het voorgestelde bordmoment. Dit moet na installatie met twee testaccounts worden bevestigd.

## Belangrijkste nieuwe flow

1. Tik in Bordbeschikbaarheid op een vrij uur of vrij bord.
2. Vul bij **Nieuwe Challenge voorstellen** tegenstander, startscore, Best of, bord, speelduur en optioneel bericht in.
3. De nieuwe beveiligde RPC `create_scheduled_challenge` maakt de Challenge-uitnodiging met bord- en tijdvoorstel aan.
4. Het voorstel verschijnt voor beide spelers in de kalender; alleen de uitgenodigde tegenstander kan aanvaarden of weigeren. De uitdager kan intrekken.
5. Bij aanvaarding controleert PostgreSQL het slot opnieuw en maakt de definitieve boeking zodra de Challenge-match bestaat.

## Migratievolgorde

Voer `V7.10.3_Challenge_Kalender_Migratie.sql` uit nadat de bestaande V7.9- en V7.10-kalender-/reservatiemigraties succesvol zijn uitgevoerd. Voer de migratie niet uit op productie vóór een databaseback-up en een test met twee accounts.
