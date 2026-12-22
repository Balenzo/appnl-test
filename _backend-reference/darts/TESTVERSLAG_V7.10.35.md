# Testverslag V7.10.35

- ZIP-inhoud gebaseerd op V7.10.34 en gecontroleerd.
- Alleen het laatste score-cijfer-CSS-blok is aangepast; de scorevakafmetingen en gridregels zijn niet gewijzigd.
- De cijfers krijgen een grotere, container-bewuste lettergrootte en behouden hun natuurlijke verhoudingen.
- Fallback toegevoegd voor browsers zonder container query units.
- `tablet.html`, `preview-scoreboard.html` en `test_harness.html` verwijzen naar `tablet.css?v=7.10.35`.
- Service-worker cacheversie verhoogd naar 7.10.35 en precache verwijst naar dezelfde tablet-CSS-versie.
- Geen JavaScript, SQL, scorelogica of Supabase-configuratie gewijzigd.

De CSS- en HTML-verwijzingen zijn lokaal gecontroleerd. Een fysieke tablet-/laptopweergave moet na publiceren nog door de gebruiker worden bevestigd.
