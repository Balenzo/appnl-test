# Bal Enzo Club App – v0.10.8

## Centrale login en Pool Sparring Matches

- Darts-Supabase is de centrale authenticatie- en databaseomgeving voor Pool en Darts.
- De centrale login gebruikt één e-mailadres en wachtwoord. Na aanmelden opent automatisch de ingestelde voorkeursport.
- Registratie vraagt verplicht een voorkeursport: Pool of Darts.
- 20 Pool-accounts zijn aan Darts toegevoegd met behoud van hun bestaande wachtwoordhash en account-ID.
- Het ene dubbele e-mailadres is gekoppeld aan het al bestaande Darts-account; er is geen dubbel account aangemaakt.
- De Pool-spelersprofielen zijn toegevoegd aan de centrale Darts-profielen.
- 53 Sparring Matches zijn overgezet, inclusief 46 deelnemers, 24 reacties, 13 resultaten, 95 historische meldingen en 5 matchchatberichten.
- De bestaande Darts-privéberichtenmodule en bestaande Darts-berichtenhistoriek zijn behouden. De overgezette Pool-spelers zijn beschikbaar in de bestaande spelerslijst.
- Sparring Match-meldingen gebruiken de bestaande Darts-pushinfrastructuur. Pool-toestellen moeten pushmeldingen na de overgang opnieuw inschakelen. Een Sparring Match-pushmelding opent ook vanuit de Darts-app rechtstreeks de Pool-Sparringmodule.
- Wachtwoordherstel en uitloggen verlopen via de centrale login/Darts-accountomgeving.
- De bestaande beheerderslogin en beheerdersrol zijn niet gewijzigd.
- Interne smoke test van aanmaken, reageren, selecteren, uitslag indienen/bevestigen en matchchat is geslaagd; de testtransactie is teruggedraaid en liet geen testrecords achter.
- De oude Pool-Supabase-database is niet verwijderd of leeggemaakt.

## Belangrijk voor testen

`appnltest` gebruikt op dit moment de productie-Darts-database. Aanmaken, reageren, wijzigen of annuleren van testwedstrijden schrijft dus echte records naar die centrale database. De bestaande Pool-brondatabase blijft intact.
