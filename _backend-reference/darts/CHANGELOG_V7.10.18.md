# V7.10.18 – Instelbare openingsuren

- Nieuw beheerdersonderdeel **Openingsuren** met een weekplanning van zondag tot zaterdag.
- Per dag instelbaar: gesloten/open, openingstijd en sluitingstijd. Een sluitingstijd vroeger dan de opening wordt als sluiting na middernacht geïnterpreteerd.
- De bordkalender toont uitsluitend uurblokken binnen de openingsuren; gesloten dagen tonen geen boekbare uren.
- Databasecontrole voorkomt dat een reservatievoorstel of definitieve reservatie buiten de ingestelde openingsuren valt.
- Bestaande kalenderreservaties, boekingen en thuismatchblokkeringen blijven behouden.
- Begininstelling behoudt het oude venster (08:00 tot 01:00) zodat de kalender na migratie niet onverwacht leeg wordt.
