// Pushinstellingen voor Bal Enzo Club App. Private VAPID-gegevens worden nooit naar de browser gestuurd.
(function () {
  const SUPABASE_URL = 'https://yqrmubeihisuasgnvahn.supabase.co';
  const SUPABASE_KEY = 'sb_publishable_vxx5T3477wTrysXB2P7Srg_AAgsCASD';
  const client = window.supabase?.createClient(SUPABASE_URL, SUPABASE_KEY);

  function vapidBytes(value) {
    const normalized = String(value || '').replace(/-/g, '+').replace(/_/g, '/');
    const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '=');
    return Uint8Array.from(atob(padded), ch => ch.charCodeAt(0));
  }

  const isIOS = () => /iphone|ipad|ipod/i.test(navigator.userAgent);
  const isStandalone = () => window.matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;

  window.renderDartsPushSettings = async function (root) {
    if (!root) return;
    root.innerHTML = `
      <h2>Pushmeldingen op dit toestel</h2>
      <p>Ontvang meldingen voor privéberichten, wedstrijdvoorstellen, nieuwe wedstrijden en belangrijke uitslagen.</p>
      <p data-push-status role="status" aria-live="polite">Pushinstellingen controleren…</p>
      <div class="push-actions">
        <button type="button" class="auth-secondary" data-push-toggle disabled>Pushmeldingen inschakelen</button>
        <button type="button" class="auth-primary" data-push-test disabled>Testmelding sturen</button>
      </div>`;
    const status = root.querySelector('[data-push-status]');
    const toggle = root.querySelector('[data-push-toggle]');
    const test = root.querySelector('[data-push-test]');
    const say = message => { if (status && root.isConnected) status.textContent = message; };
    const setButtons = (enabled, busy=false, available=true) => {
      if (!root.isConnected) return;
      toggle.disabled = busy || !available;
      test.disabled = busy || !enabled;
      toggle.textContent = enabled ? 'Pushmeldingen uitschakelen' : 'Pushmeldingen inschakelen';
    };

    if (!client) {
      say('Pushmeldingen konden niet worden geladen: de verbinding met Supabase ontbreekt.');
      setButtons(false, false, false);
      return;
    }
    if (!window.isSecureContext || !('serviceWorker' in navigator) || !('PushManager' in window) || !('Notification' in window)) {
      say('Deze browser ondersteunt geen pushmeldingen op deze pagina. Gebruik de beveiligde, geïnstalleerde Bal Enzo Club App.');
      setButtons(false, false, false);
      return;
    }
    if (isIOS() && !isStandalone()) {
      say('Open Bal Enzo Club App via het beginschermicoon. Pushmeldingen werken op iPhone/iPad niet in een gewone Safari-tab.');
      setButtons(false, false, false);
      return;
    }

    const publicKey = window.DARTS_VAPID_PUBLIC_KEY || '';
    if (!/^[A-Za-z0-9_-]{80,100}$/.test(publicKey)) {
      say('De publieke pushconfiguratie is niet geladen. Sluit de app volledig, open ze opnieuw en probeer nog eens.');
      setButtons(false, false, false);
      return;
    }

    let registration;
    let subscription;
    let enabled = false;
    try {
      // A force-updated service worker prevents an older cached app shell from hiding the VAPID key.
      if (window.__BALENZO_SW_READY__) await window.__BALENZO_SW_READY__;
      registration = await navigator.serviceWorker.ready;
      subscription = await registration.pushManager.getSubscription();
      if (subscription) {
        const check = await client.rpc('v7_push_registered', {p_endpoint: subscription.endpoint});
        if (check.error) throw check.error;
        enabled = check.data === true;
      }
      if (!root.isConnected) return;
      const permissionBlocked = Notification.permission === 'denied';
      if (permissionBlocked) {
        say('Meldingen zijn geblokkeerd in de iPhone-/browserinstellingen. Zet meldingen voor Bal Enzo Club App daar eerst weer aan.');
      } else {
        say(enabled ? 'Pushmeldingen staan aan op dit toestel.' : 'Pushconfiguratie geladen. Schakel meldingen in op dit toestel.');
      }
      setButtons(enabled, false, !permissionBlocked);

      toggle.onclick = async () => {
        setButtons(enabled, true, true);
        try {
          if (enabled && subscription) {
            const removed = await client.rpc('v7_push_remove', {p_endpoint: subscription.endpoint});
            if (removed.error) throw removed.error;
            await subscription.unsubscribe();
            subscription = null;
            enabled = false;
            say('Pushmeldingen zijn uitgeschakeld op dit toestel.');
          } else {
            const permission = await Notification.requestPermission();
            if (permission !== 'granted') throw Error('Geen toestemming. Schakel meldingen voor Bal Enzo Club App in via de iPhone-instellingen.');
            if (!subscription) {
              subscription = await registration.pushManager.subscribe({
                userVisibleOnly: true,
                applicationServerKey: vapidBytes(publicKey)
              });
            }
            const keys = subscription.toJSON().keys || {};
            const saved = await client.rpc('v7_push_save', {
              p_endpoint: subscription.endpoint,
              p_p256dh: keys.p256dh,
              p_auth: keys.auth
            });
            if (saved.error) throw saved.error;
            enabled = true;
            say('Pushmeldingen staan aan op dit toestel. Stuur nu een testmelding om de verbinding te controleren.');
          }
        } catch (error) {
          say(error?.message || 'Pushinstelling kon niet worden opgeslagen.');
        } finally {
          setButtons(enabled, false, true);
        }
      };

      test.onclick = async () => {
        setButtons(enabled, true, true);
        try {
          const result = await client.rpc('v7_push_test');
          if (result.error) throw result.error;
          const queued = Number(result.data?.queued || 0);
          if (!queued) throw Error('Er is geen actieve pushinschrijving op dit toestel gevonden. Schakel meldingen eerst in.');
          say('Testmelding in wachtrij gezet. Ze wordt normaal binnen ongeveer één minuut bezorgd.');
        } catch (error) {
          say(error?.message || 'De testmelding kon niet worden ingepland. Controleer de Supabase pushserver en Cron.');
        } finally {
          setButtons(enabled, false, true);
        }
      };
    } catch (error) {
      say('Pushinstellingen konden niet worden geladen: ' + (error?.message || String(error)));
      setButtons(false, false, false);
    }
  };
})();
