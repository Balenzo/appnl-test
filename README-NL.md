# Bal Enzo Club Apps – eerste geïntegreerde testbasis

Deze ZIP brengt de bestaande Pool- en Darts-app onder één algemene startpagina:

- `/` – algemene Bal Enzo-inlogpagina en sportkeuze
- `/pool/` – bestaande Pool-app
- `/darts/` – bestaande Darts-app
- `/darts/tablet.html` – bestaande Darts-scorebordomgeving
- `/darts/admin.html` – bestaande Darts-beheeromgeving

Na aanmelden wordt gecontroleerd of het e-mailadres/wachtwoord geldig is in het bestaande Pool-Supabase-project of in het bestaande Darts-Supabase-project. Er worden geen Pool- en Darts-accounts samengevoegd. De twee Supabase-projecten blijven onafhankelijk.

Ook als iemand rechtstreeks de Pool- of Darts-submap opent, controleert de module eerst of er in minstens één van beide projecten een geldige sessie bestaat. Zonder Pool- of Darts-account keert de bezoeker terug naar het algemene inlogscherm.

Na de eerste keuze wordt Pool of Darts onthouden in de browser. In beide hoofdapplicaties staat rechtsboven een kleine knop om rechtstreeks naar de andere sport te wisselen. De knop verandert geen account of spelersprofiel; functies die een account van de gekozen sport nodig hebben, blijven de eigen authenticatie van die sport gebruiken.

## Belangrijk vóór publicatie op appnltest

**Deze ZIP is de eerste front-end-integratiebasis, geen veilig afgesloten backend-testomgeving. Publiceer of gebruik hem nog niet voor echte wedstrijden, reservaties, privéberichten, scorebordregistraties of andere schrijfacties.**

De meegeleverde originele Pool- en Darts-code bevat nog de bestaande productieconfiguraties:

- Pool Supabase: `pjjvnibspbdhdzbzblsv`
- Darts Supabase: `yqrmubeihisuasgnvahn`
- Pool CueScore Worker: `https://balenzo-cuescore.nicolasmintjens.workers.dev/`

De algemene inlogpagina gebruikt de bestaande publieke/publishable Supabase-sleutels om bestaande accounts in één van beide projecten te herkennen. De apps zelf gebruiken eveneens nog hun bestaande productieconfiguraties. Dit is bewust niet automatisch naar een verzonnen testproject omgezet.

Voor veilig testen moeten we eerst:

1. Een afzonderlijk test-Supabase-project voor Pool voorzien.
2. Een afzonderlijk test-Supabase-project voor Darts voorzien.
3. De benodigde schema's, tabellen, policies, functies en testdata gecontroleerd klaarzetten in die testprojecten.
4. De toegestane Supabase Auth-redirectadressen voor `appnltest` toevoegen, zodat registratie en wachtwoordherstel correct terugkeren.
5. Alle Pool- en Darts-clientconfiguraties in deze testkopieën naar de juiste testprojecten laten verwijzen.
6. De Pool Cloudflare Worker als aparte test-Worker beschikbaar maken en de test-Pool-app daarnaar laten verwijzen.
7. De testscoreborden pas koppelen nadat de Darts-testdatabase actief is.

De Pool- en Darts-productieprojecten en de bestaande scorebordregistraties worden door deze ZIP niet aangepast.

## PWA en service workers

- De algemene startpagina bevat het centrale PWA-manifest en de centrale service worker.
- Pool en Darts behouden een eigen service worker onder hun eigen submap.
- De Pool-service-worker is aangepast zodat hij niet langer alle caches van hetzelfde domein verwijdert. Hij ruimt alleen caches op met zijn eigen Pool-prefix.
- De Darts-service-worker gebruikt eveneens een eigen prefix.
- De cacheprefixen bevatten ook het bovenliggende publicatiepad (`appnltest` of `app`), zodat de testversie geen caches van de latere productieversie of van de oude Darts-publicatie opruimt.
- De Darts-scorebord-QR-code gebruikt nu het pad waarop de scorebordpagina zelf geopend is. Daardoor kan dezelfde broncode in de test- en productie-submap gebruikt worden.
- De testscorebordbrowseropslag gebruikt een aparte lokale sleutel wanneer de URL onder `/appnltest/` staat.

## Publiceren naar GitHub Pages

De mapinhoud van deze ZIP is bedoeld voor de root van de GitHub Pages-testpublicatie `appnltest`. De startpagina is `index.html`.

**Wacht met de publicatie tot de afzonderlijke test-backends zijn ingesteld.** Zodra die configuratie klaar is, kunnen we deze ZIP als basis gebruiken en de app stap voor stap in de testomgeving valideren.

## Bestandsindeling

- `index.html`, `styles.css`, `gateway.js`, `gateway-config.js`: algemene inlog- en keuzelaag.
- `balenzo-clubapps.svg`: algemeen Bal Enzo Club Apps-logo.
- `pool/`: Pool-app, met een eerste eigen Bal Enzo Pool-logo in `logo-pool.svg`.
- `darts/`: Darts-app, inclusief tablet- en beheerschermen.
- `_backend-reference/`: SQL-, installatie- en changelogreferenties. Deze map begint met een underscore zodat GitHub Pages/Jekyll die normaal niet als website-inhoud publiceert.

## Pool-logo

`pool/logo-pool.svg` is een eerste vectorconcept in de bestaande Bal Enzo wit/oranje-huisstijl. Het is bewust een afzonderlijk bestand, zodat we het later kunnen verfijnen zonder de Darts-branding te wijzigen.
