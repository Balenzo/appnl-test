(() => {
  'use strict';
  const appBase = new URL('./', window.location.href);
  const ACTIVE_KEY = 'balenzo-active-app-v1:' + appBase.pathname;
  const config = window.BALENZO_AUTH_CONFIG?.darts;
  const loginView = document.getElementById('login-view');
  const registerView = document.getElementById('register-view');
  const form = document.getElementById('login-form');
  const status = document.getElementById('login-status');
  const loginButton = document.getElementById('login-button');
  const envTag = document.getElementById('environment-tag');
  let client = null;
  let recoveryPending = false;

  const isTestPath = /(^|\/)appnltest(\/|$)/i.test(window.location.pathname);
  if (envTag) envTag.hidden = !isTestPath;

  function routeTo(app) {
    const sport = app === 'pool' ? 'pool' : 'darts';
    try { localStorage.setItem(ACTIVE_KEY, sport); } catch {}
    window.location.replace(new URL(sport + '/', appBase).href);
  }

  function showLogin(message = '') {
    loginView.hidden = false;
    registerView.hidden = true;
    status.textContent = message;
  }

  function showRegister() {
    loginView.hidden = true;
    registerView.hidden = false;
    document.getElementById('register-status').textContent = '';
  }

  function explainAuthError(error) {
    const message = String(error?.message || error || 'Onbekende fout');
    if (/invalid login credentials/i.test(message)) return 'E-mailadres of wachtwoord is niet correct.';
    if (/email not confirmed/i.test(message)) return 'Bevestig eerst je e-mailadres via de mail die je ontvangen hebt.';
    if (/fetch|network|failed to connect|load failed/i.test(message)) return 'De verbinding met Bal Enzo is mislukt. Controleer je internetverbinding en probeer opnieuw.';
    return message;
  }

  async function getPreferredSport(userId) {
    const { data, error } = await client
      .from('profiles')
      .select('preferred_sport')
      .eq('id', userId)
      .maybeSingle();
    if (error) throw error;
    return data?.preferred_sport === 'pool' ? 'pool' : 'darts';
  }

  async function openUserHome(user) {
    if (!user?.id) throw new Error('Je centrale account kon niet worden geladen.');
    routeTo(await getPreferredSport(user.id));
  }

  function isPasswordRecoveryReturn() {
    try {
      const params = new URLSearchParams(window.location.hash.replace(/^#/, ''));
      return params.get('type') === 'recovery';
    } catch {
      return false;
    }
  }

  async function initialise() {
    if (!window.supabase?.createClient || !config?.url || !config?.key) {
      showLogin('De centrale inlogdienst kon niet laden. Vernieuw de pagina.');
      return;
    }
    try {
      client = window.supabase.createClient(config.url, config.key);
      client.auth.onAuthStateChange(event => {
        if (event === 'PASSWORD_RECOVERY') recoveryPending = true;
      });
      const { data, error } = await client.auth.getSession();
      if (error) throw error;
      if (data?.session?.user) {
        // Password recovery is completed in the Darts profile screen.
        // Do not route recovery links to a preferred Pool home.
        if (recoveryPending || isPasswordRecoveryReturn()) routeTo('darts');
        else await openUserHome(data.session.user);
        return;
      }
      showLogin();
      loginButton.disabled = false;
    } catch (error) {
      console.error('Centrale accountcontrole mislukt:', error);
      showLogin('De accountcontrole is mislukt. Vernieuw de pagina en probeer opnieuw.');
      loginButton.disabled = false;
    }
  }

  form.addEventListener('submit', async event => {
    event.preventDefault();
    const email = String(form.elements.namedItem('email')?.value || '').trim();
    const password = String(form.elements.namedItem('password')?.value || '');
    if (!email || !password || !client) return;
    loginButton.disabled = true;
    status.textContent = 'Je centrale account wordt gecontroleerd…';
    try {
      const { data, error } = await client.auth.signInWithPassword({ email, password });
      if (error) throw error;
      await openUserHome(data?.user);
    } catch (error) {
      console.warn('Centrale login mislukt:', error);
      status.textContent = explainAuthError(error);
      loginButton.disabled = false;
    }
  });

  document.getElementById('toggle-password').addEventListener('click', event => {
    const input = document.getElementById('password');
    const visible = input.type === 'password';
    input.type = visible ? 'text' : 'password';
    event.currentTarget.textContent = visible ? 'Verberg' : 'Toon';
    event.currentTarget.setAttribute('aria-label', visible ? 'Wachtwoord verbergen' : 'Wachtwoord tonen');
  });

  document.getElementById('open-register').addEventListener('click', showRegister);
  document.getElementById('back-to-login').addEventListener('click', () => showLogin());

  document.getElementById('register-form').addEventListener('submit', async event => {
    event.preventDefault();
    const registerForm = event.currentTarget;
    const output = document.getElementById('register-status');
    const button = document.getElementById('register-button');
    const values = Object.fromEntries(new FormData(registerForm));
    const firstName = String(values.first_name || '').trim();
    const lastName = String(values.last_name || '').trim();
    const email = String(values.email || '').trim();
    const password = String(values.password || '');
    const preferredSport = String(values.preferred_sport || '');
    if (!firstName || !lastName || !email || password.length < 8 || !['pool', 'darts'].includes(preferredSport)) {
      output.textContent = 'Vul alle gegevens in en kies verplicht Pool of Darts.';
      return;
    }
    button.disabled = true;
    output.textContent = 'Je centrale account wordt aangemaakt…';
    try {
      const { data, error } = await client.auth.signUp({
        email,
        password,
        options: {
          emailRedirectTo: appBase.href,
          data: {
            first_name: firstName,
            last_name: lastName,
            display_name: `${firstName} ${lastName}`.trim(),
            preferred_sport: preferredSport
          }
        }
      });
      if (error) throw error;
      try {
        const { error: syncError } = await client.functions.invoke('mailblue_sync', {
          body: { email: email.toLowerCase(), firstName, lastName, sport: preferredSport }
        });
        if (syncError) console.warn('MailBlue-synchronisatie niet voltooid:', syncError);
      } catch (syncError) {
        console.warn('MailBlue-synchronisatie niet voltooid:', syncError);
      }
      if (data?.session?.user) {
        await openUserHome(data.session.user);
        return;
      }
      registerForm.reset();
      showLogin('Je account is aangemaakt. Bevestig je e-mailadres via de ontvangen e-mail en log daarna hier in.');
    } catch (error) {
      console.warn('Accountregistratie mislukt:', error);
      output.textContent = explainAuthError(error);
    } finally {
      button.disabled = false;
    }
  });

  document.querySelectorAll('[data-sport]').forEach(card => {
    card.addEventListener('click', event => {
      event.preventDefault();
      routeTo(card.dataset.sport);
    });
  });

  const logoutButton = document.getElementById('logout-button');
  if (logoutButton) logoutButton.addEventListener('click', async () => {
    if (client) await client.auth.signOut();
    showLogin('Je bent uitgelogd.');
  });

  initialise();
})();
