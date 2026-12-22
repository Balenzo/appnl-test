(() => {
  'use strict';
  const scriptUrl = document.currentScript?.src || location.href;
  const baseUrl = new URL('../', scriptUrl);
  const path = new URL(scriptUrl).pathname.toLowerCase();
  const isDarts = path.includes('/darts/');
  const sport = isDarts ? 'Darts' : 'Pool';
  const ownClient = isDarts
    ? (typeof sb !== 'undefined' ? sb : null)
    : (typeof supabaseClient !== 'undefined' ? supabaseClient : null);
  const config = window.BALENZO_AUTH_CONFIG;

  const overlay = document.createElement('div');
  overlay.id = 'balenzo-auth-check-overlay';
  overlay.setAttribute('role', 'status');
  overlay.textContent = 'Bal Enzo-account controleren…';
  overlay.style.cssText = 'position:fixed;inset:0;z-index:200000;display:grid;place-items:center;padding:24px;background:#061222;color:#f4f7fb;font:600 15px -apple-system,BlinkMacSystemFont,Segoe UI,Arial,sans-serif;text-align:center;';
  document.documentElement.appendChild(overlay);

  async function check() {
    try {
      if (!window.supabase?.createClient || !config || !ownClient) throw new Error('Authenticatie niet beschikbaar');
      const otherName = isDarts ? 'pool' : 'darts';
      const otherConfig = config[otherName];
      const otherClient = window.supabase.createClient(otherConfig.url, otherConfig.key);
      const results = await Promise.all([
        ownClient.auth.getSession(),
        otherClient.auth.getSession()
      ]);
      const hasAnySession = results.some(result => !result.error && Boolean(result.data?.session));
      if (hasAnySession) {
        overlay.remove();
        try { localStorage.setItem('balenzo-active-app-v1:' + baseUrl.pathname, isDarts ? 'darts' : 'pool'); } catch {}
        return;
      }
      location.replace(baseUrl.href);
    } catch (error) {
      console.warn('Bal Enzo-accountcontrole mislukt:', error);
      location.replace(baseUrl.href);
    }
  }
  check();
})();
