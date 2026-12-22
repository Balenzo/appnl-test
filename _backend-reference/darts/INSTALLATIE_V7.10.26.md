# Installatie – Bal Enzo Darts V7.10.26

Deze versie maakt de undo-knop naast de score-invoer duidelijker zichtbaar. De knop draait de laatst geregistreerde beurt terug. De C-knop blijft bedoeld om de nog niet bevestigde invoer te wissen.

1. Pak `Bal_Enzo_Darts_V7.10.26.zip` uit.
2. Vervang de bestaande repositorybestanden door de inhoud van de ZIP.
3. Commit en push naar GitHub.
4. Test eerst op het derde testscorebord.
5. Test in Vrij spelen een score, tik daarna op **Ongedaan** en controleer of score, beurt en checkoutinformatie worden hersteld. Test vervolgens hetzelfde bij een Challenge-/League-wedstrijd.

Er is geen SQL-migratie nodig. Installeer de update niet op een scorebord waarop een wedstrijd actief is: de huidige service-workerprocedure kan de pagina herladen bij activatie van een nieuwe versie.
