# V7.10.11 validatie

Dit pakket is samengesteld op basis van V7.10.10 en de aangeleverde database-audit. De release is statisch gecontroleerd. De SQL is niet uitgevoerd op de live Supabase-database en de app is niet getest op een verbonden productieomgeving.

Gecontroleerde onderdelen: accountgebaseerde League-inschrijving, League-deelnemerstabel met behoud van bestaande ID's, League-beheer en betalingen, League-kalender/aanvragen, tablet-PIN-opslag en behoud van bestaande PIN-hashes bij behoud van UUID's, bescherming van de League-identiteit bij verwijderen van het clubprofiel, en behoud van clubspelersidentiteit voor Ladder/Challenge.

Voer na de database-migratie de stappen uit `INSTALLATIE_V7.10.11.md` uit en test de volledige route met testaccounts voordat je bestaande clubspelersprofielen verwijdert.
