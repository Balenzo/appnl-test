(() => {
  'use strict';
  const scriptUrl = document.currentScript?.src || location.href;
  const baseUrl = new URL('../', scriptUrl);
  const ownClient = typeof sb !== 'undefined' ? sb : null;
  const ACTIVE_KEY = 'balenzo-active-app-v1:' + baseUrl.pathname;
  const overlay = document.createElement('div');
  overlay.id = 'balenzo-auth-check-overlay';
  overlay.setAttribute('role', 'status');
  overlay.style.cssText = 'position:fixed;inset:0;z-index:200000;display:grid;place-items:center;padding:24px;background:#061222;color:#f4f7fb;font:600 15px -apple-system,BlinkMacSystemFont,Segoe UI,Arial,sans-serif;text-align:center;';
  overlay.textContent = 'Bal Enzo-account controleren…';
  document.documentElement.appendChild(overlay);
  async function check() {
    try {
      if (!ownClient?.auth) throw new Error('De centrale authenticatie kon niet worden gestart.');
      const { data, error } = await ownClient.auth.getSession();
      if (error) throw error;
      const user = data?.session?.user;
      if (!user) { location.replace(baseUrl.href); return; }
      const { data: profile, error: profileError } = await ownClient.from('profiles').select('id').eq('id', user.id).maybeSingle();
      if (profileError) throw profileError;
      if (!profile) throw new Error('Je centrale spelersprofiel ontbreekt.');
      try { localStorage.setItem(ACTIVE_KEY, 'darts'); } catch {}
      overlay.remove();
    } catch (error) {
      console.warn('Bal Enzo-accountcontrole mislukt:', error);
      location.replace(baseUrl.href);
    }
  }
  check();
})();
