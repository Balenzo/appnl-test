# Installatie V7.10.12

## Vereist
V7.10.11 FIX1 en de bijbehorende SQL-migratie moeten al succesvol zijn uitgevoerd.

## 1. Database
1. Maak bij voorkeur eerst een Supabase-back-up.
2. Open `V7.10.12_Chat_League_Season_Migratie.sql` in Supabase SQL Editor.
3. Voer de volledige SQL uit.
4. Controleer of Supabase `Success` meldt.

Deze migratie past chat-RPC's aan naar app-accounts en herstelt de rechten op de berichten-tabellen. De bestaande RLS-participantbeveiliging blijft gebruikt.

## 2. App publiceren
1. Pak de ZIP uit.
2. Vervang de bestanden in de bestaande GitHub-repository door de bestanden uit de ZIP.
3. Commit en push naar GitHub Pages.
4. Sluit de PWA volledig af en open ze opnieuw.

## 3. League starten
1. Open Beheer → League.
2. Maak een nieuw concept aan via `Nieuw seizoen`.
3. De League-draft wordt nu automatisch gemarkeerd voor zelfinschrijving.
4. Spelers openen Competities → Bal Enzo League, lezen eerst de uitleg en klikken daarna op `Ik heb de uitleg gelezen – bekijk de inschrijvingen`.
5. Ze schrijven zichzelf in. Ze verschijnen dan in de lijst **Ingeschreven spelers beheren**.
6. Zodra de inschrijvingen gesloten mogen worden, stelt de beheerder de vier reeksen en de voorlopige startindeling samen. Daarna kan het wedstrijdschema worden gegenereerd.

Let op: zodra de reeksindeling/divisies bestaan, sluit de rechtstreekse zelfinschrijving voor dat draft-seizoen. Zelfinschrijven registreert iemand voor het seizoen, maar wijst die speler niet automatisch aan een reeks toe en genereert niet meteen wedstrijden.

## 4. Controles
- Test privéberichten met twee app-accounts waarvan minstens één geen clubspelersprofiel heeft.
- Test nieuw bericht starten, antwoorden, gesprek opnieuw openen en weergavenaam.
- Maak een test-League-draft en controleer met een gewoon app-account dat de uitleg en inschrijfknop verschijnen.
- Controleer dat de inschrijving zichtbaar wordt in het beheerpaneel.
- Test Ladder en Challenges apart met gekoppelde clubspelersprofielen.
