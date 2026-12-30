# Bal Enzo Club App v0.10.17

## MailBlue-segmentatie Pool en Darts
- Centrale registratie geeft de gekozen voorkeursport door aan de MailBlue Edge Function.
- Nieuwe Pool-registraties gaan naar de MailBlue-lijst `Poolspelers`.
- Nieuwe Darts-registraties blijven naar de bestaande lijst `Dartsspelers` (ID 39) gaan.
- De Pool- en Darts-lijsten worden wederzijds gesegmenteerd op basis van de gekozen voorkeursport.
- Een beheeractie onder Darts → Beheerdersprofiel → Accounts kan de bestaande Pool-spelersprofielen synchroniseren.
- De Pool-lijst wordt automatisch aangemaakt bij de eerste Pool-synchronisatie wanneer die nog niet bestaat en de MailBlue API dit toestaat.
- Cacheversies en scriptversies zijn verhoogd.

## Backfill
- Bestaande profielen met `preferred_sport = 'pool'` en `role = 'player'` worden eenmalig gesynchroniseerd.
- De eenmalige synchronisatie vereist een ingelogde beheerder en bevestiging in het beheerpaneel.
