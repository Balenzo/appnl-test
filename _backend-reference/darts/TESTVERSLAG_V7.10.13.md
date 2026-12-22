# V7.10.13 validatie- en teststatus

## Uitgevoerde controles in de werkmap
- JavaScript-syntaxcontrole met `node --check` voor `admin.js`, `auth.js`, `app.js`, `notifications.js` en `sw.js`.
- Controle dat de openbare teller geen `/32` meer toont en de migratie geen 32-deelnemerslimiet meer afdwingt.
- Controle op SQL-transactiegrenzen en evenwichtige indelingslogica (2–8 deelnemers per reeks).
- Controle dat de ZIP-integriteit en de vereiste bestanden aanwezig zijn.

## Nog niet geverifieerd op de live omgeving
- De SQL is niet uitgevoerd op de Supabase-database van de gebruiker.
- Clubprofielen verwijderen, inschrijven, reeksen genereren, chat, wedstrijdreservaties en PIN-bevestigingen moeten na installatie met testaccounts worden doorlopen.
- Pushbezorging is niet live getest. Ze vereist de push-tabellen, VAPID-sleutels, Edge Function, Vault en Cron. De knop blijft uitgeschakeld zolang de publieke VAPID-sleutel ontbreekt.
- De werking van Ladder en Challenges na het verwijderen van een test-clubprofiel moet op de echte database worden gecontroleerd.

Dit verslag maakt onderscheid tussen broncode-/pakketcontroles en functionele tests op de live Supabase-omgeving. De live omgeving is niet vanuit deze ontwikkelomgeving aangeraakt.
