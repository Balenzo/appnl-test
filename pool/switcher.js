(() => {
  'use strict';
  const scriptUrl = document.currentScript?.src || location.href;
  const pagePath = new URL(location.href).pathname.toLowerCase();
  // The switch control belongs only on the main Pool and Darts app screens.
  if (!/\/(?:pool|darts)\/(?:index\.html)?$/.test(pagePath)) return;
  const baseUrl = new URL('../', scriptUrl);
  const isDarts = /\/darts\//i.test(new URL(scriptUrl).pathname);
  const current = isDarts ? 'darts' : 'pool';
  const target = isDarts ? 'pool' : 'darts';
  const activeKey = 'balenzo-active-app-v1:' + baseUrl.pathname;
  try { localStorage.setItem(activeKey, current); } catch {}
  if (document.getElementById('balenzo-app-switcher')) return;
  const button = document.createElement('button');
  button.id = 'balenzo-app-switcher';
  button.type = 'button';
  button.className = 'balenzo-app-switcher';
  button.setAttribute('aria-label', 'Wissel naar ' + (target === 'pool' ? 'Pool' : 'Darts'));
  button.innerHTML = '<span class=\"switch-icon\" aria-hidden=\"true\">⇄</span><span>' + (target === 'pool' ? 'Pool' : 'Darts') + '</span>';
  button.addEventListener('click', () => {
    try { localStorage.setItem(activeKey, target); } catch {}
    location.href = new URL(target + '/', baseUrl).href;
  });
  document.body.appendChild(button);
})();
