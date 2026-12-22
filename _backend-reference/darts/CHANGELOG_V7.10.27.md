# Bal Enzo Darts V7.10.27

## Scorebordweergave opgeschoond
- Spelersnaam, actieve beurt en legstand staan nu samen in één vaste spelerskaart.
- De aparte, herhaalde legs-balk is verwijderd.
- De resterende score staat zonder kleine zwevende labels volledig gecentreerd in het scorevak.
- Beide scorevakken hebben dezelfde afmetingen en behouden de oranje markering van de speler aan beurt.
- De verbeterde indeling geldt voor Vrij spelen én voor online League-/Challenge-/ladderwedstrijden.
- Bij lokale wedstrijden met meer dan twee spelers worden de kaarten in een beter leesbare rasterindeling geplaatst.

## Veiliger versiebeheer op scoreborden
- Een gepushte update activeert niet langer automatisch terwijl scorebordtabs nog openstaan.
- De nieuwe service worker wacht tot de bestaande app-tabs gesloten zijn. Daarmee wordt een herlaadactie tijdens een lopende wedstrijd vermeden.
- De scorebordpagina blijft de update bij het starten controleren; er is geen SQL-migratie nodig.

## Technisch
- Cacheversie verhoogd naar 7.10.27.
- Geen wijzigingen aan Supabase-schema of RPC-contracten.
