# Bal Enzo Club App – v0.10.11

## Pool- en Dartsberichten volledig gescheiden

- De Pool-tab is nu actief en aanklikbaar; de melding `BINNENKORT` is verwijderd.
- De gesprekkenlijst filtert op de voorkeursport van de gesprekspartner.
- `Alle berichten` toont de gesprekken uit beide sporten.
- De Pool-tab toont uitsluitend gesprekken met Poolspelers; de Darts-tab uitsluitend gesprekken met Dartsspelers.
- De tab toont het aantal gesprekken per sport.
- In een geopend gesprek staat nu ook of de gesprekspartner bij Pool of Darts hoort.
- Bij `Nieuw bericht` kan de gebruiker kiezen tussen Alle spelers, Poolspelers en Dartsspelers. Vanuit de Pool- of Darts-tab wordt de juiste sportgroep vooraf geselecteerd.
- De gekozen spelerlijst wordt direct gefilterd op basis van `profiles.preferred_sport`. Na verzending opent het nieuwe gesprek in de bijbehorende sporttab.
- De bestaande privéberichten, gesprek-ID's, berichten en Hotmail-beheerderskoppeling blijven behouden.

## Database

- De RPC `app_get_player_conversations()` geeft nu ook `peer_preferred_sport` mee, zodat bestaande gesprekken op de sport van de andere deelnemer kunnen worden gefilterd.
- Geen bestaande gesprekken of berichten verwijderd of opnieuw aangemaakt.

## Cache

- Darts-appbestanden en service-worker-cache bijgewerkt naar `7.10.50-private-message-sports`.
