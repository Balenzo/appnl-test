(() => {
  'use strict';

  const scriptUrl = document.currentScript?.src || location.href;
  const scriptPath = new URL(scriptUrl, location.href).pathname.toLowerCase();
  const isDarts = scriptPath.includes('/darts/');
  const moduleName = isDarts ? 'darts' : 'pool';
  const pagePath = location.pathname.toLowerCase();

  // Alleen de hoofdindex van Pool of Darts mag de wisselknop tonen.
  if (!new RegExp('/' + moduleName + '/(?:index\\.html)?$').test(pagePath)) return;

  const baseUrl = new URL('../', scriptUrl);
  const target = isDarts ? 'pool' : 'darts';
  const activeKey = 'balenzo-active-app-v1:' + baseUrl.pathname;

  try { localStorage.setItem(activeKey, moduleName); } catch {}

  const button = document.createElement('button');
  button.id = 'balenzo-app-switcher';
  button.type = 'button';
  button.className = 'balenzo-app-switcher';
  button.hidden = true;
  button.setAttribute('aria-label', 'Wissel naar ' + (target === 'pool' ? 'Pool' : 'Darts'));
  button.innerHTML = '<span class="switch-icon" aria-hidden="true">⇄</span><span>' + (target === 'pool' ? 'Pool' : 'Darts') + '</span>';
  button.addEventListener('click', () => {
    try { localStorage.setItem(activeKey, target); } catch {}
    location.href = new URL(target + '/', baseUrl).href;
  });
  document.body.appendChild(button);

  function isHomeScreen() {
    if (isDarts) {
      const route = decodeURIComponent(location.hash.slice(1)).toLowerCase();
      // Darts gebruikt de hashrouter; zonder hash opent de app eveneens op Home.
      return route === '' || route === 'home';
    }
    const home = document.getElementById('homeScreen');
    return Boolean(home && home.classList.contains('active'));
  }

  function updateVisibility() {
    button.hidden = !isHomeScreen();
  }

  // Pool wisselt schermen via de .screen.active-klasse; Darts via de hashrouter.
  window.addEventListener('hashchange', updateVisibility);
  window.addEventListener('pageshow', updateVisibility);
  window.addEventListener('DOMContentLoaded', updateVisibility, { once: true });

  if (isDarts) {
    const main = document.querySelector('main');
    if (main) {
      new MutationObserver(updateVisibility).observe(main, {
        childList: true,
        subtree: false
      });
    }
  } else {
    const home = document.getElementById('homeScreen');
    if (home) {
      new MutationObserver(updateVisibility).observe(home, {
        attributes: true,
        attributeFilter: ['class']
      });
    }
  }

  updateVisibility();
})();
