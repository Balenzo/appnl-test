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

## Afspraak voor de persoonlijke testomgeving appnltest

`appnltest` is bedoeld als persoonlijke testversie. Deze versie gebruikt voorlopig de bestaande productie-backends:

- Pool Supabase: `pjjvnibspbdhdzbzblsv`
- Darts Supabase: `yqrmubeihisuasgnvahn`
- Pool CueScore Worker: `https://balenzo-cuescore.nicolasmintjens.workers.dev/`

Er worden dus geen extra Supabase-projecten of Cloudflare Workers aangemaakt voor deze eerste persoonlijke testfase. Dit maakt het mogelijk om met de bestaande Pool- of Darts-account in te loggen en de geïntegreerde navigatie te testen.

**Let op:** acties die gegevens opslaan, wijzigen of verwijderen, komen hierdoor in de bestaande productiegegevens terecht. Gebruik `appnltest` voorlopig vooral om inloggen, schermen, navigatie en het wisselen tussen Pool en Darts te controleren. Maak geen testwedstrijden, reservaties, berichten of scorebordregistraties aan tenzij je bewust echte gegevens wilt toevoegen.

De bestaande productiepublicaties blijven staan. Deze ZIP is een kopie voor de nieuwe route `/appnltest/`; hij overschrijft de huidige Pool- of Darts-publicatie niet.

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
- `club-app-logo.png`: definitief algemeen Bal Enzo Club App-logo (inclusief Billiards & Darts en Club App), ook gebruikt als basis voor de PWA-iconen.
- `pool/`: Pool-app, met een eerste eigen Bal Enzo Pool-logo in `logo-pool.svg`.
- `darts/`: Darts-app, inclusief tablet- en beheerschermen.
- `_backend-reference/`: SQL-, installatie- en changelogreferenties. Deze map begint met een underscore zodat GitHub Pages/Jekyll die normaal niet als website-inhoud publiceert.

## Pool-logo

`pool/logo-pool.png` is het Pool-keuzelogo in dezelfde zwart/oranje omlijnde stijl als het bestaande Darts-appicoon. Het is uitsluitend bedoeld voor de sportkeuze; de bestaande Pool-appbranding blijft afzonderlijk behouden.


## Branding-update v0.2

- Het goedgekeurde vierkante Bal Enzo Club App-logo wordt gebruikt voor het algemene inlogscherm en de PWA-iconen (192, 512 en Apple Touch Icon).
- De sportkeuze toont het bestaande Darts-appicoon en een bijpassend Pool-keuzelogo.


## Visuele correctie sportkeuze v0.3

- De sportkeuzekaarten gebruiken nu de eerder gemaakte, zwart-oranje Darts- en Pool-tegelafbeeldingen.
- Het gegenereerde woordmerk in die afbeeldingen is afgedekt met het originele transparante Bal Enzo-logo uit de Darts-app, inclusief de tekst “Billiards & Darts”.
- De extra tekststrook onder de kaarten is verwijderd; de DARTS- en POOL-aanduidingen staan al in de gekozen artwork.
- De algemene inlogkop gebruikt het originele Bal Enzo-logo met daaronder “CLUB APP”.
- De algemene PWA-iconen blijven de afzonderlijk goedgekeurde vierkante CLUB APP-afbeelding.
- De algemene kleuren zijn aangescherpt naar het donkere navy/blauw met heldere oranje accenten uit de bestaande Bal Enzo-apps.
- De shell-cache is verhoogd naar v2 en de nieuwe tegelafbeeldingen zijn toegevoegd aan de precache.


## Correctie sportkeuze-afbeeldingen v0.4

- De Darts- en Pool-keuzetegels gebruiken de eerder ontworpen zwart/oranje sportpanelen.
- Het centrale logo in beide tegels is vervangen door het originele transparante Bal Enzo-logo uit `darts/logo.png`, inclusief de originele tekst “BILLIARDS & DARTS”.
- Het foutief gegenereerde woordmerk is onder het originele logo donker gemaskeerd met een zachte overgang; de sportillustratie, omlijsting en DARTS/POOL-tekst blijven zichtbaar.
- De shell-cache is verhoogd naar v3 zodat de bijgewerkte sportafbeeldingen na publicatie opnieuw worden opgehaald.


## Visuele correctie sportkeuze v0.5

- De Darts- en Pool-keuzeafbeeldingen zijn opnieuw samengesteld met het originele transparante Bal Enzo-logo uit `darts/logo.png` (inclusief `BILLIARDS & DARTS`).
- De Darts- en Pool-illustraties gebruiken geen vierkante zwarte achtergrond of gegenereerd woordmerk; de artwork staat transparant op de donkerblauwe kaart.
- De sportnaam wordt afzonderlijk en in oranje weergegeven: DARTS of POOL.
- De keuzekaarten sluiten aan op de navy/blauwe en oranje huisstijl van Bal Enzo.
- De zwevende wisselknop wordt uitsluitend op de hoofdschermen van Pool en Darts geladen, niet op het algemene login- of keuzescherm.
- De wisselknop staat op mobiele schermen iets lager om afstand te houden van de statusbalk.
- De algemene shell-cache is verhoogd naar v4; de Pool-cache naar v61; de Darts-shell naar 7.10.38.

## Correctie Pool-homebanner en wisselknop v0.6

- De Pool-homebanner gebruikt exact hetzelfde transparante originele Bal Enzo-logo als Darts (`darts/logo.png`), inclusief de originele tekst “BILLIARDS & DARTS”.
- Onder het logo staat afzonderlijk “POOL” in dezelfde oranje typografie als “DARTS” op het Darts-beginscherm. De bestaande Pool-heroachtergrondfoto blijft behouden.
- Voor de Pool-banner is een nieuw, uniek afbeeldingsbestand (`balenzo-pool-hero-v1.png`) gebruikt zodat een eerder gecachete, foutieve horizontale afbeelding niet opnieuw wordt getoond.
- De zwevende wisselknop verschijnt uitsluitend wanneer het Home-scherm actief is: `#homeScreen.active` in Pool en de `home`-route in Darts. Op andere interne schermen en detailpagina’s wordt de knop verborgen.
- De knop staat op mobiele schermen 18 px lager dan voorheen.
- Pool-service-workercache verhoogd naar v63; Darts-shellcache verhoogd naar 7.10.39-shell. De bijgewerkte switcherbestanden gebruiken versie 3.


## Correctie Pool-homebanner v0.7

- De Pool-homebanner gebruikt nu één samengestelde transparante afbeelding: het originele witte Bal Enzo-logo inclusief “BILLIARDS & DARTS”, met daaronder “POOL” in oranje.
- Het originele logo is rechtstreeks hergebruikt uit de bestaande transparante Pool/Darts-logoafbeelding; het is niet opnieuw gegenereerd of nagetekend.
- De Pool-achtergrondfoto en de rest van de homepagina blijven ongewijzigd.
- Een nieuw uniek bestand (`pool-hero-lockup-v2.png`) voorkomt dat een eerder gecachete, foutieve bannerafbeelding opnieuw wordt gebruikt.
- De losse HTML-tekst “POOL” is verwijderd omdat deze nu in de transparante logo-afbeelding is opgenomen.
- Pool-service-workercache verhoogd naar v64 en de bijgewerkte CSS en nieuwe logoafbeelding toegevoegd aan de precache.
