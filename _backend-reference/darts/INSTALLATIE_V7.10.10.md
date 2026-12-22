# Installatie V7.10.10

1. Voer `V7.10.10_League_Beheer.sql` uit in Supabase SQL Editor.
2. Upload daarna alle bestanden uit deze ZIP naar de GitHub Pages-root en overschrijf de bestaande bestanden.
3. Controleer in het beheerderspaneel > League > open League-draft de lijst **Ingeschreven spelers beheren**.
4. Test eerst met een testspeler: **Verwijderen uit League** verwijdert alleen de League-inschrijving. Het spelersaccount en clubprofiel blijven bestaan.
5. Test **League-draft verwijderen** uitsluitend op een testdraft. Een draft met rondes of wedstrijden wordt door de database geweigerd.

De migratie is niet live op de Supabase-database uitgevoerd. De werking moet na installatie met een beheerderaccount worden gecontroleerd.
