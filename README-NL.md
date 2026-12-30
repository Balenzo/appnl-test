# Bal Enzo Club Apps – eerste geïntegreerde testbasis

Deze ZIP brengt de bestaande Pool- en Darts-app onder één algemene startpagina:

- `/` – algemene Bal Enzo-inlogpagina en sportkeuze
- `/pool/` – bestaande Pool-app
- `/darts/` – bestaande Darts-app
- `/darts/tablet.html` – bestaande Darts-scorebordomgeving
- `/darts/admin.html` – bestaande Darts-beheeromgeving

Pool- en Darts-accounts gebruiken voortaan de centrale Darts-Supabase-authenticatie. De 20 Pool-accounts die nog niet in Darts bestonden zijn overgezet met behoud van hun wachtwoordhash. Het ene gedeelde e-mailadres is gekoppeld aan het bestaande Darts-account. Pool en Darts blijven afzonderlijke appmodules, maar delen dezelfde login.

Ook bij rechtstreeks openen van de Pool- of Darts-submap wordt uitsluitend de centrale Darts-sessie gecontroleerd. Zonder centrale login keert de bezoeker terug naar het algemene inlogscherm.

De voorkeursport wordt opgeslagen in het centrale profiel en bepaalt welke module na inloggen opent. De sportwissel blijft beschikbaar op de homescreens. Beide modules delen dezelfde Darts-sessie.

## Afspraak voor de persoonlijke testomgeving appnltest

`appnltest` is bedoeld als persoonlijke testversie. Deze versie gebruikt voorlopig de bestaande productie-backends:

- Centraal Supabase-project (Darts): `yqrmubeihisuasgnvahn`
- Pool Sparring Matches zijn opgenomen in dit centrale project.
- Pool CueScore Worker: `https://balenzo-cuescore.nicolasmintjens.workers.dev/`

Er worden dus geen extra Supabase-projecten of Cloudflare Workers aangemaakt voor deze eerste persoonlijke testfase. Dit maakt het mogelijk om met de bestaande Pool- of Darts-account in te loggen en de geïntegreerde navigatie te testen.

**Let op:** `appnltest` is op dit moment gekoppeld aan de bestaande Darts-productiedatabase. Test daarom eerst de schermen, login, Sparring Matches en navigatie. Maak alleen testwedstrijden of andere records aan als je bewust echte gegevens wilt toevoegen.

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

**Deze release bevat de centrale Darts-auth en de Pool-Sparring Match-koppeling.** Ze is bedoeld om in `appnltest` te publiceren en door de beheerder te testen voordat de productiepublicatie wordt vervangen.

## Bestandsindeling

- `index.html`, `styles.css`, `gateway.js`, `gateway-config.js`: algemene inlog- en keuzelaag.
- `club-app-logo.png`: definitief algemeen Bal Enzo Club App-logo (inclusief Billiards & Darts en Club App), ook gebruikt als basis voor de PWA-iconen.
- `pool/`: Pool-app, met een eerste eigen Bal Enzo Pool-logo in `logo-pool.svg`.
- `darts/`: Darts-app, inclusief tablet- en beheerschermen.
- Database-SQL, oude migraties, installatieverslagen en historische changelogs worden niet in deze app-ZIP opgenomen. Die horen bij de afzonderlijke backenddocumentatie en worden niet door GitHub Pages gepubliceerd of uitgevoerd.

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

## Update Brabant / Antwerpen competities seizoen 2027 (v0.8)

- Eerste Klasse verwijst nu naar CueScore-toernooi `94859095` (seizoen 2027).
- Tweede Klasse verwijst nu naar CueScore-toernooi `94859122` (seizoen 2027).
- Derde Klasse verwijst nu naar CueScore-toernooi `94859125` (seizoen 2027).
- Beker verwijst nu naar CueScore-toernooi `94859131` (seizoen 2027).
- De links zijn bijgewerkt in de competitiekaarten, het desktopmenu, de favorietenacties, de directe CueScore-link en de toernooititelherkenning.
- De MVP-tab blijft beschikbaar voor de drie provinciale competities; de bestaande bekerweergave zonder klassement blijft behouden.
- Pool-service-workercache verhoogd naar v65 zodat de bijgewerkte links geladen worden.


## Pool-toegang vereist een bestaand profiel (v0.9)

- De Pool-module controleert voortaan eerst of de gebruiker een geldige sessie heeft in het eigen Pool-Supabase-project. Een Darts-sessie alleen geeft geen toegang tot Pool.
- Na de Pool-login wordt gecontroleerd of in `public.profiles` een profielrij bestaat met `id = auth.uid()`. Alleen dan wordt de Pool-app geopend.
- Ontbreekt het Pool-account of profiel, dan blijft de app geblokkeerd en krijgt de gebruiker een duidelijke melding.
- De bestaande automatische profielaanmaak via `handle_new_user()` blijft behouden. Er zijn geen Supabase-tabellen, policies, triggers, functies of gegevens gewijzigd.
- Alleen de Pool-bestanden `module-guard.js`, `index.html` en `sw.js` zijn aangepast. De Pool-service-workercache is verhoogd naar v66 en de module-guard assetversie naar v2.
- De Darts-bestanden en Darts-toegangscontrole zijn ongewijzigd gebleven.


## Verbeterde Pool-sessiecontrole (v0.9.1)

- De Pool-module leest nu eerst de bestaande Pool-sessie uit met `auth.getSession()` en behandelt een ontbrekende Pool-sessie als een normale terugkeer naar het centrale startscherm.
- Een Darts-sessie wordt daarbij niet uitgelogd of verwijderd.
- Daarna wordt gecontroleerd of `public.profiles` een rij bevat met `id = auth.uid()`.
- Een technische fout bij de profielcontrole toont nu ook de concrete foutmelding, zodat een eventuele RLS-, netwerk- of configuratiefout gericht kan worden opgespoord.
- De onnodige tweede Darts-client in de Pool-toegangscontrole is verwijderd.
- Pool-module-guard assetversie verhoogd naar v3 en de Pool-service-workercache naar v67.
- Geen Supabase-databaseobjecten, Pool-functionaliteiten of Darts-bestanden gewijzigd.


## Visuele voorbereiding gezamenlijke Club App (v0.10)

Deze release bereidt de gebruikersinterface voor op de afgesproken gezamenlijke Pool- en Darts-ervaring. De backendmigratie is bewust nog niet uitgevoerd.

- Algemene startpagina uitgebreid met een aparte registratieweergave.
- Registratieformulier bevat voornaam, achternaam, e-mailadres, wachtwoord en verplichte voorkeursport Pool of Darts.
- De voorkeursportkaarten gebruiken de bestaande Pool- en Darts-artwork. De keuze bepaalt in de uiteindelijke versie alleen de standaardomgeving.
- De registratie-interface geeft duidelijk aan dat het centrale account nog niet wordt aangemaakt; er wordt in deze release geen registratie naar Supabase verstuurd.
- Pool-home en desktopmenu tonen nu een toegangspunt naar de algemene privéberichtenomgeving.
- De bestaande Darts-berichtenmodule heeft een vernieuwde gezamenlijke interface met sporttabs, zoekveld, groepenbeheer en een beheerderpaneel voor afzonderlijke berichten aan meerdere ontvangers.
- De Darts-berichten, bestaande databasefuncties en normale één-op-één verzending blijven de bestaande Darts-backend gebruiken.
- Pool-tab, centrale groepsopslag en het verzenden van beheerder-bulkberichten zijn visueel voorbereid maar nog niet gekoppeld aan een backend.
- Custom berichtengroepen worden in deze tussenfase alleen lokaal in de browser bewaard.
- Geen Supabase-tabellen, RLS-policies, databasefuncties, Auth-accounts, Edge Functions of triggers gewijzigd.
- Geen bestaande Pool- of Darts-wedstrijden, accounts of berichten verplaatst of verwijderd.

Cacheversies:
- Algemene shell: v4 → v5.
- Algemene CSS: v4 → v5; gateway-script: v1 → v2.
- Pool-service-worker: v67 → v68; Pool-CSS: v64 → v65.
- Darts-service-worker: 7.10.39-shell → 7.10.40-clubappui; Darts-CSS en app-script: 7.10.29 → 7.10.40.

**Bekende beperking van deze visuele release:** de bestaande loginarchitectuur blijft voorlopig ongewijzigd. Pool- en Darts-accounts zijn nog niet samengevoegd. Pool-berichtenfilters en beheerder-bulkverzending zijn nog niet operationeel voor meerdere accounts. Gebruik deze release als UI-test en voer de verdere backendmigratie pas na een afzonderlijk plan uit.


## Loginherstel bestaande accounts v0.10.1

- De algemene login toont nu expliciet of de gebruiker met het bestaande Pool-account of het bestaande Darts-account wil aanmelden.
- Alleen het gekozen Supabase-project wordt bij het aanmelden aangesproken. Dit voorkomt verwarring wanneer Pool- en Darts-accounts verschillende e-mailadressen en wachtwoorden hebben.
- De laatst gekozen accountomgeving wordt lokaal onthouden.
- Bij een mislukte login wordt nu de relevante foutmelding voor het gekozen project getoond in plaats van één algemene foutmelding.
- Na aanmelden opent voorlopig de module waarvoor daadwerkelijk een sessie bestaat. De gezamenlijke toegang tot beide sporten is nog niet aangesloten en vereist de latere backend-/accountmigratie.
- Registratie blijft visueel voorbereid en maakt in deze tussenrelease nog geen centraal account aan.
- Er zijn geen Supabase-tabellen, policies, functies, triggers, accounts, wedstrijden of berichten gewijzigd.

Cacheversies:
- Algemene shell: v5 → v6.
- Algemene CSS: v5 → v6.
- Gateway-script: v2 → v3.


## Herstel sportwissel met één aangemeld Darts-account v0.10.2

- De Pool-wisselknop opent nu de Pool-interface wanneer de gebruiker al is aangemeld met het bestaande Darts-account. De Pool-module stuurt deze gebruiker niet langer terug naar het algemene startscherm omdat er nog geen afzonderlijke Pool-sessie bestaat.
- Een bestaande Pool-sessie blijft geldig en wordt nog steeds gecontroleerd op een eigen profielrij.
- Wanneer Pool via een Darts-sessie wordt geopend, toont de Pool-home een duidelijke overgangsmelding. In de Sparring Matches-zone verschijnt geen tweede Pool-loginformulier; de bestaande Pool-data-acties blijven bewust niet beschikbaar totdat de Pool-database naar Darts is gemigreerd.
- De knop Privéberichten blijft vanuit Pool rechtstreeks naar de bestaande Darts-berichtenmodule verwijzen. De Darts-home behoudt de bestaande Privéberichten-tegel.
- Geen Supabase-tabellen, policies, functies, triggers, accounts, wedstrijden of berichten gewijzigd.

Cacheversies:
- Pool-service-worker: v68 → v69.
- Pool-module-guard: v3 → v4.
- Pool-auth-script: nieuwe assetversie v2.

**Bekende beperking:** deze release herstelt de ingelogde sportnavigatie en maakt de Pool-interface zichtbaar vanuit een Darts-login. Sparring Matches, Pool-profielen en Pool-wedstrijdacties gebruiken nog de bestaande Pool-backend en worden pas volledig operationeel na de geplande migratie naar Darts-Supabase. Pool-only accounts zijn nog niet automatisch omgezet naar Darts-accounts.


## Pool-home vereenvoudigd en Club-inhoud samengevoegd (v0.10.3)

- De grote Pool-homebanner is verwijderd; de Pool-home start nu direct met favorieten en snelle acties. De zwevende Pool/Darts-wisselknop blijft behouden.
- De tegel Privéberichten gebruikt nu een aparte foto (`pool/berichten.jpg`) in dezelfde fotokaartstijl als Live Scores, Tafel reserveren en Sparring Match. De knop blijft verwijzen naar de bestaande Darts-berichtenmodule.
- De tegel Onze Club is van de Pool-home verwijderd.
- De voormalige afzonderlijke Onze Club-pagina is samengevoegd met de bestaande Club-tab in de onderste navigatie. Adres, clubintro, tafelreservering en CueScore-link staan nu boven de bestaande sociale en clublinks.
- Het desktopmenu-item Onze Club is vervangen door Cluboverzicht en opent dezelfde Club-tab.
- De ongebruikte afzonderlijke Onze Club-schermnavigatie is verwijderd.
- Geen Supabase-tabellen, policies, functies, triggers, accounts, wedstrijden of berichten gewijzigd.

Cacheversies:
- Pool-service-worker: v69 → v70.
- Pool-CSS assetversie: v65 → v66.
- Nieuwe afbeelding `pool/berichten.jpg` toegevoegd aan de Pool-precache.


## Correctie Pool-homebanner en melding verwijderd (v0.10.4)

- De oorspronkelijke Pool-homebanner is teruggeplaatst met de clubfoto en het Pool-logo (`pool-hero-lockup-v2.png`).
- Alleen de tijdelijke melding “Je bent ingelogd bij Bal Enzo…” is verwijderd. De melding over de nog lopende migratie wordt niet meer bovenaan de Pool-home getoond.
- De tegel Privéberichten, de fotostijl en de Club-tab uit v0.10.3 zijn behouden.
- De Pool/Darts-wisselknop blijft behouden.
- Geen Supabase-tabellen, policies, functies, triggers, accounts, wedstrijden of berichten gewijzigd.

Cacheversies:
- Pool-service-worker: v70 → v71.
- Pool-CSS assetversie: v66 → v67.
- Pool-module-guard: v4 → v5.
- De Pool-homebanner-afbeelding is opgenomen in de service-worker-precache.


## Sportwissel op alle schermen (v0.10.5)

- De zwevende Pool/Darts-wisselknop is niet langer beperkt tot het beginscherm. Na afronding van de bestaande accountcontrole blijft de knop zichtbaar op alle gewone schermen van de Pool- en Darts-hoofdapp.
- Vanuit ieder intern scherm kan de gebruiker rechtstreeks naar de andere sport wisselen. De andere sport opent op Home; de bestaande login/sessie wordt niet door de wisselknop gewijzigd.
- De knop blijft verborgen zolang de bestaande accountcontrole-overlay zichtbaar is. Tablet-, scorebord- en beheerschermen krijgen geen extra wisselknop.
- De bestaande Privéberichten-tegels blijven zichtbaar op de Pool- en Darts-home en blijven naar de Darts-berichtenmodule verwijzen. De backend en accountkoppeling zijn in deze release niet gewijzigd.

Cacheversies:
- Pool-service-worker: v71 → v72; Pool-switcher-script: v3 → v4.
- Darts-service-worker: 7.10.40-clubappui → 7.10.41-clubappui; Darts-switcher-script: v3 → v4.

Geen Supabase-tabellen, policies, functies, triggers, accounts, wedstrijden of berichten gewijzigd.


## Sportwissel enkel op het homescherm (v0.10.6)

- De Pool/Darts-wisselknop is uitsluitend zichtbaar op het Home-scherm van de betreffende sport.
- In Pool wordt de zichtbaarheid bepaald door `#homeScreen.active`.
- In Darts wordt de zichtbaarheid bepaald door de Home-route (`#home` of de standaardroute).
- Bij het openen van een competitie, profiel, privéberichten of een ander intern scherm verdwijnt de wisselknop.
- Bij terugkeer naar Home verschijnt de knop opnieuw.
- Pool-service-workercache verhoogd naar v73; Darts-shellversie verhoogd naar 7.10.42. De switcherbestanden gebruiken versie 5.


## Centrale login en Pool Sparring Matches v0.10.8

- Darts-Supabase is de centrale authenticatie voor de volledige Club App.
- De 20 Pool-accounts zonder Darts-tegenhanger zijn overgezet naar de centrale Auth met behoud van de bestaande wachtwoordhashes en bevestigde e-mailstatus.
- Het ene gedeelde e-mailadres is gekoppeld aan het bestaande Darts-account; er is geen dubbel Auth-account aangemaakt.
- De Pool-spelersprofielen zijn toegevoegd aan Darts en als voorkeursport Pool ingesteld. Bestaande Darts-profielen, rollen en privéberichten zijn behouden.
- De 53 Pool Sparring Matches, 46 deelnemers, 24 reacties, 13 resultaten, 95 meldingen en 5 matchchatberichten zijn overgezet. De bestaande wedstrijd-, reactie-, uitslag-, melding- en chat-ID's zijn behouden.
- De Sparring Match-tabellen, RLS-regels, databasefuncties en triggers zijn toegevoegd aan Darts. De bestaande Darts-privéberichtenmodule is niet vervangen of overschreven.
- Pool gebruikt voor Sparring Matches voortaan de centrale Darts-client en de bestaande centrale push-infrastructuur. Oude Pool-pushabonnementen worden niet gekopieerd: toestellen moeten de pushinschrijving opnieuw activeren vanuit de Pool-module.
- Eén centrale login opent de voorkeursport uit het Darts-profiel. De sportwissel blijft alleen op de homescreens.
- De bestaande aparte beheerderslogin en de adminrolverdeling zijn niet gewijzigd.
- Cacheversies: algemene shell v6 → v7; Pool SW v73 → v74; Darts SW 7.10.42-clubappui → 7.10.43-shared-login.

**Bekend:** deze ZIP is nog niet door de gebruiker getest. De code is voorbereid voor de `appnltest`-publicatie; publicatie naar GitHub Pages wordt niet automatisch uitgevoerd door deze ZIP.

## Automatische Pool- en Dartsspelersgroepen v0.10.10

- In **Groepen beheren** worden Poolspelers en Dartsspelers apart weergegeven op basis van de voorkeursport van hun profiel.
- De groepskaarten tonen het aantal spelers en een uitklapbare namenlijst.
- Nieuwe accounts worden automatisch ingedeeld zodra bij registratie `pool` of `darts` als `preferred_sport` wordt opgeslagen.
- De beheerderselectie voor berichten aan meerdere spelers kan nu filteren op Pool of Darts. De verzendactie voor bulkberichten is nog niet aangesloten.
- Eigen, lokaal opgeslagen groepen blijven behouden.
- Darts-cacheversie verhoogd naar 7.10.49.

## Privéberichten voor Pool en Darts v0.10.11

- De Pool-tab is volledig aanklikbaar en toont gesprekken met spelers met voorkeursport Pool.
- De Dartstab toont gesprekken met spelers met voorkeursport Darts.
- Alle berichten toont gesprekken uit beide sporten.
- De gesprekslijst en het geopende gesprek tonen de sport van de gesprekspartner.
- In Nieuw bericht kan je Alle spelers, Poolspelers of Dartsspelers selecteren. De spelerlijst wordt direct op de gekozen groep gefilterd.
- Vanuit de Pool- of Dartstab wordt dezelfde sportgroep alvast geselecteerd in het nieuwe-berichtvenster.
- De RPC `app_get_player_conversations()` geeft de voorkeursport van de gesprekspartner terug.
- Darts-cacheversie verhoogd naar 7.10.50.


## v0.10.12 – Terugnavigatie

Vanuit Pool naar Privéberichten terugkeren brengt je terug naar je vorige Pool-scherm.


## v0.10.13 – Ondertitel privéberichten

- De Pool-home-tegel Privéberichten toont nu “Berichten aan spelers”.
- Pool-service-workercache verhoogd naar v79.
