# Installatie V7.10.13

V7.10.11 FIX1 en de V7.10.12-migratie moeten al succesvol zijn uitgevoerd. Voer deze versie als vervolgmigratie uit.

## 1. Database

1. Maak bij voorkeur eerst een back-up van je Supabase-database.
2. Open Supabase → SQL Editor.
3. Open `V7.10.13_League_Bugs_Push_Migratie.sql` uit dit ZIP-bestand.
4. Voer de volledige SQL in één keer uit.
5. Wacht op `Success` en controleer daarna in de app of de League-inschrijvingslijst de bestaande accountgekoppelde Sportconnexions-spelers toont.

De migratie is herhaalbaar voor de backfill en vervangt bestaande RPC-functies. Voer ze niet gedeeltelijk uit.

## 2. App publiceren

1. Pak `Bal_Enzo_Darts_V7.10.13_League_Bugs_Push.zip` uit.
2. Kopieer alle bestanden en mappen uit de hoofdmap van de ZIP naar de hoofdmap van je bestaande GitHub-repository `balenzo-darts`.
3. Laat bestanden vervangen, commit en push.
4. Open de PWA opnieuw. Sluit ze op gsm/tablet volledig af en open ze opnieuw zodat de nieuwe service-worker-cache wordt geladen.

## 3. Clubspelersprofielen verwijderen

1. Open het Beheerderspaneel.
2. Ga naar **Clubspelers**.
3. Boven de spelerslijst staat **Clubspelersprofiel verwijderen**.
4. Selecteer het clubprofiel en bevestig.

Dit verwijdert of anonimiseert alleen het clubspelersprofiel. Het app-account en een gekoppelde League-deelnemer met inschrijvingen, resultaten en PIN blijven behouden. De betreffende Ladder- en Challenge-activiteiten van dat clubprofiel worden stopgezet. Verwijder nooit het app-account zelf.

## 4. League-inschrijvingen en reeksen

- Bestaande accountgekoppelde spelers uit de bekende Sportconnexions-startvolgorde worden door de migratie als ingeschreven toegevoegd aan het huidige open draftseizoen.
- De publieke inschrijvingspagina toont het werkelijke aantal deelnemers; er staat geen maximum `/32` meer.
- Nieuwe spelers registreren eerst een app-account, lezen de League-uitleg en schrijven zich vervolgens zelf in via **Competities → Bal Enzo League**.
- Een clubspelersprofiel en een ADO-koppeling zijn niet nodig.
- Wacht met **Opslaan als voorlopige League-indeling** tot de gewenste inschrijvingen binnen zijn. Daarna verdeelt de app alle deelnemers evenwichtig over reeksen met 2 tot 8 spelers; het aantal reeksen groeit mee met het aantal deelnemers.
- Zodra de voorlopige indeling is opgeslagen, sluit de rechtstreekse inschrijving voor dat draftseizoen. Genereer daarna het wedstrijdschema via League-beheer.

## 5. Pushmeldingen zichtbaar maken en activeren

De app toont nu **Mijn profiel → Pushmeldingen op dit toestel**. De knop kan pas werken wanneer de pushinfrastructuur is geconfigureerd. De VAPID-public-key in `push-config.js` is standaard leeg en de knop blijft dan bewust uitgeschakeld.

Als push nog niet eerder is ingesteld:

1. Voer `supabase/sql/push.sql` uit in Supabase SQL Editor. Deze versie van het script ondersteunt club-, League- en app-account-ID's.
2. Genereer één VAPID-sleutelpaar met `npx web-push generate-vapid-keys`.
3. Zet alleen de publieke sleutel in `push-config.js` als `window.DARTS_VAPID_PUBLIC_KEY`.
4. Voeg in Supabase Edge Function Secrets toe: `DARTS_PUSH_PUBLIC_KEY`, `DARTS_PUSH_PRIVATE_KEY`, `DARTS_PUSH_SUBJECT` en `DARTS_PUSH_SECRET`.
5. Deploy de meegeleverde Edge Function `darts-push` met de Supabase CLI.
6. Configureer Vault en Cron volgens `supabase/sql/push-planning.sql` en de bestaande push-installatiehandleiding `INSTALLATIE.md`.
7. Open de app opnieuw en ga naar **Mijn profiel → Pushmeldingen op dit toestel → Pushmeldingen inschakelen**. Geef browser-/toesteltoestemming.

Gebruik de private VAPID-sleutel uitsluitend als server secret. Plaats die nooit in `push-config.js`, HTML, JavaScript of GitHub.

## 6. Aanbevolen controle na installatie

Test met twee normale app-accounts zonder clubspelersprofiel:
- beide spelers schrijven zich in voor de League;
- beide namen verschijnen in de inschrijvingslijst en in League-beheer;
- beheerder slaat de voorlopige indeling op;
- beide spelers kunnen hun League-PIN instellen;
- een speler stelt een datum/tijd/bord voor en de tegenstander keurt goed;
- beide spelers kunnen hun wedstrijd starten en afronden met hun persoonlijke PIN;
- de privéchat werkt tussen beide app-accounts;
- pushmeldingen werken pas nadat stap 5 volledig is ingesteld.

Test daarnaast dat Ladder en Challenges met bestaande clubspelersprofielen nog werken. Voer eerst een test uit vóór je op grote schaal oude clubprofielen verwijdert.
