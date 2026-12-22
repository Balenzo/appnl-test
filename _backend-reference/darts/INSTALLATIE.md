# Bal Enzo Darts V7.10.2
> **Nieuwste versie:** volg voor de huidige League-account-, clubprofiel- en pushmeldingenaanpassingen eerst `INSTALLATIE_V7.10.14.md`. Deze handleiding bevat oudere algemene installatiestappen.


Gebaseerd op V7.9.2. Bewaar de oorspronkelijke V7.9.2-ZIP als aparte fallback.

## V7.9 – kalender, privéberichten en onboarding

1. Maak eerst een back-up van de huidige bestanden en database.
2. Voer `supabase/sql/v7.9-kalender-berichten-onboarding.sql` uit in de Supabase SQL Editor.
3. Upload daarna de volledige frontend uit deze release.
4. De V7.9.2-release gebruikte een eigen service-worker-cache. Bij de update naar V7.10.2 wordt die vervangen door de V7.10.2-cache; vernieuw de PWA na publicatie.
5. Controleer de bordkalender met twee testaccounts en twee dartborden. Test ook twee gelijktijdige boekingspogingen.
6. Test privéberichten met twee spelers en controleer dat een derde speler de gesprekken niet kan lezen.
7. Test de onboarding met een nieuw account en open de uitleg opnieuw via Profiel.
8. Controleer de ADO-speeldatums. Bij betrouwbare datums worden ze bij het openen door een beheerder in de blokkeertabel gesynchroniseerd. Datums die ontbreken, kunnen handmatig via de kalender worden toegevoegd.

**Belangrijk:** de SQL-migratie moet eerst op Supabase worden uitgevoerd. De codebestanden alleen activeren de databasefuncties niet. Test alle onderdelen eerst in een veilige omgeving voordat je deze release als productieversie gebruikt.

---

# Bal Enzo Darts V7.6

## Updaten vanaf V7.5

1. Voer `supabase/sql/v7.6-speler-met-historiek-verwijderen.sql` uit in Supabase. Het uitvoeren van de migratie verwijdert nog geen spelers.
2. Vervang `admin.js` en `sw.js` op de hosting. Vernieuw het beheerderspaneel.
3. Kies **Beheer → Clubspelers → Speler definitief verwijderen**. Ook spelers met wedstrijdhistoriek kunnen nu worden verwijderd. De app verwijdert hun PIN en accountkoppeling en annuleert onvoltooide wedstrijden. Definitieve uitslagen en open betwistingen blijven bewaard met ‘Verwijderde speler’ op de plaats van de naam. Het oorspronkelijke loginaccount blijft bestaan.

## Updaten vanaf V7.4

1. Voer `supabase/sql/v7.5-competitieregels.sql` uit in Supabase. Vervang `club-darts.js` en `sw.js` op de hosting.
2. Controleer in **Supabase → Integrations → Cron** of `bal-enzo-zelfinschrijving` en de bestaande ladder- en Leagueplanners actief zijn. Staat Cron nog uit, schakel het in en voer de SQL opnieuw uit. Voor ontbrekende gewone planners gebruik je `supabase/sql/planning.sql`.
3. Maak een nieuw seizoen met een startdatum. Voor de ladder kunnen spelers met een gekoppeld clubprofiel zichzelf in- en uitschrijven. Voor de League maak je als beheerder reeksen aan en voeg je zelf spelers toe via **Spelers toevoegen**. Vul elke reeks met minstens twee spelers en voorzie genoeg speelweken.
4. Wanneer de startdatum bereikt is en er geen ander actief seizoen van dezelfde competitie is, start de planner nieuwe seizoenen automatisch zodra ze genoeg spelers hebben. De League krijgt dan een speelschema. De ladderplanner stelt de ladderwedstrijden samen en maakt daarna nieuwe rondes aan. Eerder handmatig aangemaakte seizoenen zonder automatische start kunnen via het bestaande beheer worden geactiveerd.
5. Spelers kiezen op een geregistreerde tablet bij **Geplande wedstrijden** hun wedstrijd. Beide spelers bevestigen de start met hun eigen PIN.
6. Als iemand zich onder V7.4 al zelf had aangemeld voor een League die nog in concept staat, blijft die aanvraag bewaard. Een aanvraag telt alleen mee als jij die speler zelf aan een reeks toevoegt. Bestaande League-indelingen en wedstrijden blijven behouden.

Vanaf V7.3 of ouder voer je ook de ontbrekende migraties in volgorde uit. Gebruik dan de webbestanden uit het volledige pakket. Bewaar een eventueel ingestelde publieke VAPID-sleutel.

## Updaten vanaf V7.2

1. Voer `supabase/sql/v7.3-ladder-verwijderen.sql` uit in de Supabase SQL Editor.
2. Vervang `admin.js` en `sw.js` en vernieuw het beheerderspaneel.
3. Open **Beheer → Dartsladder**, kies het seizoen en open **Inschrijving of seizoen verwijderen**. Verwijder één inschrijving of wis het volledige seizoen. Een seizoen kan worden gewist zolang het geen rondes of wedstrijden heeft. Een inschrijving kan worden verwijderd zolang de speler in dat seizoen geen ronde- of wedstrijdkoppeling heeft. Beide opties behouden de clubspelers.
4. Wil je vervolgens een clubspeler wissen, ga dan naar **Beheer → Clubspelers → Speler definitief verwijderen**.

## Updaten vanaf V7.1

1. Voer `supabase/sql/v7.2-speler-verwijderen.sql` en `supabase/sql/v7.3-ladder-verwijderen.sql` uit in de Supabase SQL Editor.
2. Vervang `admin.js` en `sw.js` en vernieuw het beheerderspaneel.
3. Open **Beheer → Clubspelers → Speler definitief verwijderen**. Kies de speler en bevestig. Dit verwijdert de clubspeler en diens spelers-PIN. Het loginaccount blijft bestaan. Voor een speler met wedstrijden, inschrijvingen of historiek gebruik je **Speler wijzigen → Actief → Nee**.

Een verwijderde ADO-speler kan bij een volgende ADO-import opnieuw worden toegevoegd.

## Updaten vanaf V7.0

1. Voer in de Supabase SQL Editor `supabase/sql/v7.1-inschrijvingen.sql` en daarna `supabase/sql/v7.2-speler-verwijderen.sql` en `supabase/sql/v7.3-ladder-verwijderen.sql` uit.
2. Vervang op je hosting `admin.js`, `admin.css`, `tablet.js`, `style.css` en `sw.js` door de versies uit dit pakket. Als je in V7.0 een publieke VAPID-sleutel hebt ingesteld, bewaar je je bestaande `push-config.js`.
3. Sluit de webapp op de iPads en open ze opnieuw om de nieuwe versie te laden.
4. Ga naar **Beheer → Dartsladder of League → Seizoen → Spelers toevoegen**. Zoek en vink spelers aan. Bij League kies je ook een reeks en zie je meteen hoeveel plaatsen vrij zijn. Nieuwe ladderspelers komen in de volgorde waarin je ze aanvinkt onderaan. Via **Inschrijving wijzigen** of **Speler indelen** kun je een bestaande inschrijving aanpassen.
5. Test op de club-iPads of de cijferknoppen, checkout en **Ongedaan** vlot werken. **Auto** registreert bij gewone beurten nul finishpogingen. Bij een checkout kies je het werkelijke aantal darts en finishpogingen.

De nieuwe interface is doorlopen in Chromium. De groepsinschrijving en de capaciteitscontrole zijn getest op een lokale PostgreSQL-kopie.

## Volledige installatie

Installeer dit pakket op de bestaande Bal Enzo Darts-hosting en Supabase-database. De app gebruikt dezelfde publieke projectconfiguratie en ADO-worker als V6.2. Bewaar een kopie van je huidige webbestanden en maak een databaseback-up. Voer de installatie bij voorkeur eerst uit op een testkopie.

## 1. Supabase voorbereiden

1. Open in Supabase de **SQL Editor** en voer `supabase/sql/controle-installatie.sql` uit. Controleer of bord 1 en 2 actief zijn. De query toont welke bestaande databasefuncties de app nodig heeft. Als alleen de `app_get_…`-functies ontbreken, voer dan `bestaande-app-rpcs.sql` uit. Als de ladderfuncties nog de oude deelnemerslimiet gebruiken, zijn `bestaande-ladder-generator.sql` en daarna `bestaande-ladder-onbeperkt.sql` de eerder gebruikte updates. Als er andere functies ontbreken, herstel dan eerst de bestaande databasebasis uit je back-up of eerdere installatie. Herhaal de controle.
2. Voer `supabase/sql/v7.sql` uit. Dit voegt de V7-functies voor tabletregistratie, toestelbeheer en het stoppen van training toe. Profielbewerking blijft beperkt tot voornaam, achternaam, weergavenaam en foto. ADO koppelen verloopt via de bestaande databasefunctie.
   Voer daarna `supabase/sql/v7.1-inschrijvingen.sql` en vervolgens `supabase/sql/v7.2-speler-verwijderen.sql` en `supabase/sql/v7.3-ladder-verwijderen.sql` uit.
   Voer daarna ook `supabase/sql/v7.4-zelf-inschrijven.sql`, `supabase/sql/v7.5-competitieregels.sql` en `supabase/sql/v7.6-speler-met-historiek-verwijderen.sql` uit.
3. Controleer in **Integrations → Cron** of de ladder- en leagueplanners en het vrijgeven van verlopen reserveringen al ingepland zijn. Schakel Cron in als dat nodig is. Voor ontbrekende taken kun je `supabase/sql/planning.sql` gebruiken. De competitieprocedures rekenen de speeldatum in Belgische tijd.
4. Via **Beheer → Clubspelers** voeg je spelers toe of importeer je ADO-clubspelers. Via **Accounts** koppel je hun login aan hun clubprofiel. Stel PIN-codes in via **PIN-beheer**. Gekoppelde spelers kunnen hun eigen viercijferige PIN ook instellen via **Mijn profiel**.

## 2. Pushmeldingen configureren

Push vereist HTTPS. Voor iPhone en iPad moet de speler de webapp installeren via **Zet op beginscherm**, die versie openen en meldingen inschakelen via **Mijn profiel**.

1. Voer `supabase/sql/push.sql` uit. Het installeert een verzendwachtrij met automatische herpogingen.
2. Genereer één VAPID-sleutelpaar via `npx web-push generate-vapid-keys`. Zet alleen de publieke sleutel in `push-config.js`.
3. Maak in **Edge Functions → Secrets** de volgende geheimen aan. Bewaar de privésleutel en het verzendgeheim uitsluitend op de server.

   | Naam | Waarde |
   | --- | --- |
   | `DARTS_PUSH_PUBLIC_KEY` | De publieke VAPID-sleutel uit stap 2 |
   | `DARTS_PUSH_PRIVATE_KEY` | De private VAPID-sleutel uit stap 2 |
   | `DARTS_PUSH_SUBJECT` | Je contactadres met `mailto:` ervoor |
   | `DARTS_PUSH_SECRET` | Een nieuw willekeurig geheim. Gebruik bijvoorbeeld `openssl rand -hex 32`. |

4. Voer in de uitgepakte pakketmap `supabase login` uit en daarna `supabase functions deploy darts-push --project-ref yqrmubeihisuasgnvahn`. De meegeleverde configuratie gebruikt de eigen servercontrole op het verzendgeheim voor deze functie.
5. Voeg in Supabase **Vault** de geheimen `darts_push_url` en `darts_push_secret` toe. Gebruik als URL `https://yqrmubeihisuasgnvahn.supabase.co/functions/v1/darts-push` en als waarde voor `darts_push_secret` hetzelfde willekeurige geheim uit stap 3. Schakel **Cron** en **pg_net** in en voer `supabase/sql/push-planning.sql` uit. De verzender verwerkt de wachtrij elke minuut.
6. Laat twee testspelers meldingen inschakelen. Verstuur en aanvaard een challenge. Controleer ontvangst op het vergrendelde scherm en controleer of aantikken de challengepagina opent.

Supabase-documentatie over de [planning van Edge Functions](https://supabase.com/docs/guides/functions/schedule-functions) en [beveiliging van Edge Functions](https://supabase.com/docs/guides/functions/auth).

## 3. Webapp publiceren en iPads koppelen

1. Publiceer alle HTML-, CSS-, JavaScript-, manifest- en afbeeldingsbestanden uit de hoofdmap. Gebruik dezelfde URL als voor V6.2. De map `supabase` en deze handleiding zijn installatiebestanden en hoeven niet op je openbare hosting.
2. Open **Beheer → Tablets** op je eigen toestel en maak een eenmalige code voor bord 1. Open de webapp op de eerste iPad, bij voorkeur vanuit het beginscherm met Safari. Meld je daar aan als beheerder, ga naar **Beheerderspaneel → Tablets → Scorebordtablet openen** en voer de code in.
3. Herhaal op iPad 2 met de code voor bord 2. Beide iPads onthouden hun bord en hervatten een actieve wedstrijd na opnieuw openen. Gebruik een vervangcode als je een lopende wedstrijd moet overzetten naar een andere iPad.
4. **Beheer · Uitgang** vereist een persoonlijke zescijferige beheerders-PIN. Na een correcte PIN blijft de beheerder vijf minuten buiten de scorebordweergave. Beheeracties blijven een geldige accountlogin vereisen. Voor een vergrendeling van de iPad zelf zet je daarnaast **Begeleide toegang** aan in iPadOS en start je die in de webapp. De app-PIN regelt alleen de uitgang binnen de app.
5. Configureer de ladder met een handmatige startranking en de bestaande ronde-instellingen. De planner maakt de koppelingen. Gebruik voor de Bal Enzo League de voorlopige startindeling via **Beheer → League**. V7.10.14 verdeelt alle ingeschreven spelers automatisch evenwichtig over reeksen met 2 tot 8 deelnemers; het aantal reeksen groeit mee.

## Gecontroleerd en nog te testen

- De mobiele routes, ADO-weergave, beheerdersregistratie, PIN-fouten, dubbel bevestigen, hervatten na herladen, vrij spelen en de beveiligde uitgang zijn doorlopen in Chromium met gesimuleerde Supabase- en ADO-antwoorden.
- De migraties en databaseflows zijn uitgevoerd in een lokale PostgreSQL-reconstructie van de bestaande export. De SQL-controles voor beide competitievormen en het scorebord staan in de map `supabase/sql`. Draai ze per bestand op een testkopie. De controle voor de tablet verwacht een vrij bord zonder actieve tabletregistratie.
- De ladderstresstest koppelde lokaal 100 spelers in twee rondes van 50 wedstrijden, met geldige rankingafstanden en zonder herhalingen. De lokale looptijden waren 13,8 en 13,4 seconden. Dat ligt boven de streeftijd van 10 seconden in het controlescript. Meet die timing opnieuw op Supabase.
- Controleer na installatie op de echte database een officiële ladder- en leaguewedstrijd en een challenge van aanvaarding tot uitslag. Bevestig op beide iPads met de juiste spelers-PIN, controleer live scores op een smartphone en kijk of ladderpositie, leaguepunten en historiek na de uitslag correct wijzigen.
- Probeer op beide iPads de verkeerde PIN, de PIN-blokkering, pauze, herstel na wifi-uitval en een volledige herstart. Test gastmodus, training met statistieken en de beheerdersuitgang met Begeleide toegang.
- Test pushbezorging op een echte iPhone en Android. Open ook opnieuw de ADO-standen, persoonlijke uitslagen en wedstrijdinfo van Bull-Enzo en Barbruurs met de live worker. De productieomgeving, de fysieke iPads en de pushbezorging zijn vanuit de ontwikkelomgeving niet geverifieerd.


---

# Update naar V7.10.2

1. Maak voor de zekerheid een kopie van je huidige appmap. V7.9.2 blijft daarnaast als aparte ZIP-fallback bestaan.
2. Open **Supabase → SQL Editor** en voer het volledige bestand `supabase/sql/v7.10-kalender-reservaties-league-betalingen.sql` uit. Deze stap is vereist vóór de nieuwe kalender en de betaalmodule worden gebruikt.
3. Controleer in Supabase of de migratie zonder foutmelding is afgerond. De migratie maakt de betaalregels voor bestaande League-inschrijvingen aan als 'nog te betalen'; bestaande betalingen worden niet overschreven.
4. Publiceer daarna de volledige inhoud van de V7.10.2-ZIP naar je bestaande GitHub Pages-repository. Gebruik geen losse bestanden uit verschillende versies door elkaar.
5. Open de app opnieuw en herlaad de PWA. De service-worker-cache is verhoogd naar V7.10.2, zodat de nieuwe frontendbestanden worden opgehaald.
6. Test een League-voorstel met twee accounts: de eerste speler stelt bord/datum/uur voor; de tegenstander keurt goed; pas daarna moet de reservatie definitief in de kalender verschijnen. Test ook weigeren, intrekken, een Challenge en een dubbele boeking.
7. Open het beheerderspaneel en controleer **League-betalingen**. Selecteer seizoen, reeks en betaalstatus; registreer een betaaldatum per speler.

**Belangrijk:** de V7.10.2-zip is een frontend-update plus een aparte SQL-migratie. De SQL moet eerst handmatig in Supabase worden uitgevoerd; het ZIP-bestand voert geen databasewijzigingen automatisch uit.


## Nieuwste pushconfiguratie

Volg voor V7.10.15 de volledige stappen uit `INSTALLATIE_V7.10.15_PUSH.md`. Het aparte `DARTS_PUSH_SERVER_SECRETS_V7.10.15.env`-bestand mag nooit naar GitHub worden gepusht.
