(() => {
  'use strict';
  const appBase = new URL('./', window.location.href);
  const ACTIVE_KEY = 'balenzo-active-app-v1:' + appBase.pathname;
  const LAST_AUTH_KEY = 'balenzo-last-auth-provider-v1';
  const config = window.BALENZO_AUTH_CONFIG;
  const loginView = document.getElementById('login-view');
  const chooseView = document.getElementById('choose-view');
  const form = document.getElementById('login-form');
  const status = document.getElementById('login-status');
  const loginButton = document.getElementById('login-button');
  const envTag = document.getElementById('environment-tag');
  let clients = {};
  loginButton.disabled = true;

  const isTestPath = /(^|\/)appnltest(\/|$)/i.test(window.location.pathname);
  envTag.hidden = !isTestPath;

  function routeTo(app) {
    if (!['pool', 'darts'].includes(app)) return;
    try { localStorage.setItem(ACTIVE_KEY, app); } catch {}
    window.location.replace(new URL(app + '/', appBase).href);
  }

  function showLogin(message = '') {
    loginView.hidden = false;
    chooseView.hidden = true;
    status.textContent = message;
  }

  function showChooser() {
    loginView.hidden = true;
    chooseView.hidden = false;
  }

  async function getSignedInProviders() {
    const found = [];
    for (const name of ['pool', 'darts']) {
      try {
        const { data, error } = await clients[name].auth.getSession();
        if (!error && data?.session) found.push(name);
      } catch (error) {
        console.warn('Sessiecontrole ' + name + ' niet gelukt:', error);
      }
    }
    return found;
  }

  async function initialise() {
    if (!window.supabase?.createClient || !config?.pool || !config?.darts) {
      showLogin('De inlogdienst kon niet laden. Controleer je internetverbinding en vernieuw de pagina.');
      return;
    }
    try {
      clients.pool = window.supabase.createClient(config.pool.url, config.pool.key);
      clients.darts = window.supabase.createClient(config.darts.url, config.darts.key);
      const providers = await getSignedInProviders();
      if (providers.length) {
        let preferred = '';
        try { preferred = localStorage.getItem(ACTIVE_KEY) || ''; } catch {}
        if (preferred && ['pool', 'darts'].includes(preferred)) {
          routeTo(preferred);
          return;
        }
        showChooser();
      } else {
        showLogin();
      }
      loginButton.disabled = false;
    } catch (error) {
      console.error(error);
      showLogin('De inlogdienst kon niet worden gestart. Vernieuw de pagina.');
      loginButton.disabled = true;
    }
  }

  form.addEventListener('submit', async event => {
    event.preventDefault();
    const email = String(form.elements.namedItem('email')?.value || '').trim();
    const password = String(form.elements.namedItem('password')?.value || '');
    if (!email || !password) return;
    loginButton.disabled = true;
    status.textContent = 'Account controleren…';
    const failures = [];
    // Een gebruiker kan in één van beide, of in beide afzonderlijke projecten bestaan.
    for (const name of ['pool', 'darts']) {
      try {
        const { data, error } = await clients[name].auth.signInWithPassword({ email, password });
        if (!error && data?.session) {
          try { localStorage.setItem(LAST_AUTH_KEY, name); } catch {}
          status.textContent = '';
          let preferred = '';
          try { preferred = localStorage.getItem(ACTIVE_KEY) || ''; } catch {}
          if (preferred && ['pool', 'darts'].includes(preferred)) routeTo(preferred);
          else showChooser();
          loginButton.disabled = false;
          return;
        }
        failures.push(error || new Error('Geen sessie ontvangen.'));
      } catch (error) {
        failures.push(error);
      }
    }
    console.warn('Inloggen mislukt bij beide Bal Enzo-accounts:', failures);
    status.textContent = 'Inloggen mislukt. Controleer je e-mailadres en wachtwoord. Gebruik je bestaande Pool- of Darts-account.';
    loginButton.disabled = false;
  });

  document.getElementById('toggle-password').addEventListener('click', event => {
    const input = document.getElementById('password');
    const visible = input.type === 'password';
    input.type = visible ? 'text' : 'password';
    event.currentTarget.textContent = visible ? 'Verberg' : 'Toon';
    event.currentTarget.setAttribute('aria-label', visible ? 'Wachtwoord verbergen' : 'Wachtwoord tonen');
  });

  document.querySelectorAll('[data-sport]').forEach(card => {
    card.addEventListener('click', event => {
      event.preventDefault();
      routeTo(card.dataset.sport);
    });
  });

  document.getElementById('logout-button').addEventListener('click', async () => {
    const button = document.getElementById('logout-button');
    button.disabled = true;
    try {
      await Promise.all(['pool', 'darts'].map(async name => {
        if (clients[name]) await clients[name].auth.signOut();
      }));
      try { localStorage.removeItem(ACTIVE_KEY); localStorage.removeItem(LAST_AUTH_KEY); } catch {}
      form.reset();
      showLogin('Je bent uitgelogd.');
    } catch (error) {
      console.error('Uitloggen mislukt:', error);
      showLogin('Uitloggen is niet volledig gelukt. Probeer opnieuw.');
    } finally {
      button.disabled = false;
    }
  });

  initialise();
})();
