(() => {
  'use strict';

  const scriptUrl = document.currentScript?.src || location.href;
  const scriptPath = new URL(scriptUrl, location.href).pathname.toLowerCase();
  const isDarts = scriptPath.includes('/darts/');
  const moduleName = isDarts ? 'darts' : 'pool';
  const pagePath = location.pathname.toLowerCase();

  // De sportwissel wordt alleen op de hoofdindex van de betreffende sport geladen.
  if (!new RegExp('/' + moduleName + '/(?:index\\.html)?$').test(pagePath)) return;

  const baseUrl = new URL('../', scriptUrl);
  const target = isDarts ? 'pool' : 'darts';
  const targetLabel = target === 'pool' ? 'Pool' : 'Darts';
  const activeKey = 'balenzo-active-app-v1:' + baseUrl.pathname;

  try { localStorage.setItem(activeKey, moduleName); } catch {}

  const button = document.createElement('button');
  button.id = 'balenzo-app-switcher';
  button.type = 'button';
  button.className = 'balenzo-app-switcher';
  button.hidden = true;
  button.setAttribute('aria-label', 'Wissel naar ' + targetLabel);
  button.title = 'Wissel van sport vanaf het homescherm';
  button.innerHTML = '<span class="switch-icon" aria-hidden="true">⇄</span><span>' + targetLabel + '</span>';
  button.addEventListener('click', () => {
    try { localStorage.setItem(activeKey, target); } catch {}
    // De andere sport opent op Home; de bestaande accountcontrole blijft ongewijzigd.
    location.assign(new URL(target + '/', baseUrl).href);
  });
  document.body.appendChild(button);

  function isHomeScreenActive() {
    if (isDarts) {
      // Darts is een hash-gestuurde SPA; Home is de standaardroute en #home.
      const route = (location.hash || '#home').slice(1);
      return route === 'home';
    }

    // Pool gebruikt afzonderlijke schermen binnen dezelfde indexpagina.
    const homeScreen = document.getElementById('homeScreen');
    return Boolean(homeScreen && homeScreen.classList.contains('active'));
  }

  function updateVisibility() {
    const authCheck = document.getElementById('balenzo-auth-check-overlay');
    button.hidden = Boolean(authCheck) || !isHomeScreenActive();
  }

  // Pool wisselt intern van scherm via de class 'active'; Darts via de URL-hash.
  const observer = new MutationObserver(updateVisibility);
  observer.observe(document.documentElement, {
    childList: true,
    subtree: true,
    attributes: true,
    attributeFilter: ['class']
  });

  window.addEventListener('pageshow', updateVisibility);
  window.addEventListener('hashchange', updateVisibility);
  document.addEventListener('visibilitychange', updateVisibility);
  updateVisibility();
})();
