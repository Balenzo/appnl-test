const SCOPE_SEGMENT = new URL(self.registration.scope).pathname.split('/').filter(Boolean)[0] || 'root';
const CACHE_PREFIX = `bal-enzo-pool-${SCOPE_SEGMENT}-`;
const CACHE_NAME = CACHE_PREFIX + 'v85';

const FILES_TO_CACHE = [
  './',
  './index.html',
  './style.css?v=71',
  './app.js?v=2.5',
  './translations.js?v=3',
  './manifest.json',
  './icon.png',
  './logo.png',
  './pool-hero-lockup-v2.png',
  './switcher.css?v=3',
  './switcher.js?v=5',
  './module-guard.js?v=6',
  './auth.js?v=8',
  './supabase-config.js?v=2',
  '../gateway-config.js?v=2',
  './berichten.jpg',
  '../darts/push-config.js?v=7.10.29',
  '../darts/notifications.js?v=7.10.30',
  '../club-update.js?v=1'
];

// Installatie: bestanden vooraf cachen
self.addEventListener('install', event => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then(cache => cache.addAll(FILES_TO_CACHE))
  );

  self.skipWaiting();
});

// Activatie: oude caches verwijderen
self.addEventListener('activate', event => {
  event.waitUntil(
    caches.keys().then(keys =>
      Promise.all(
        keys
          .filter(key => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME)
          .map(key => caches.delete(key))
      )
    ).then(() => self.clients.claim())
  );
});

// Altijd eerst netwerk proberen
self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;

  event.respondWith(
    fetch(event.request)
      .then(response => {
        const clone = response.clone();

        caches.open(CACHE_NAME).then(cache => {
          cache.put(event.request, clone);
        });

        return response;
      })
      .catch(() => caches.match(event.request))
  );
});

// Laat een nieuwe service worker onmiddellijk actief worden
self.addEventListener('message', event => {
  if (event.data && event.data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  }
});

// Pushmelding ontvangen (Pool gebruikt dezelfde club-pushservice als Darts).
self.addEventListener('push', event => {
  let notificationData = {};
  if (event.data) {
    const messageText = event.data.text();
    try { notificationData = JSON.parse(messageText); }
    catch { notificationData = { body: messageText }; }
  }
  const route = typeof notificationData.route === 'string' && /^#[a-zA-Z0-9/_-]*$/.test(notificationData.route)
    ? notificationData.route : '';
  const options = {
    body: notificationData.body || 'Je hebt een nieuwe melding.',
    icon: './icon.png',
    badge: './icon.png',
    data: { route, url: notificationData.url || '' }
  };
  if (notificationData.tag) { options.tag = notificationData.tag; options.renotify = true; }
  event.waitUntil(self.registration.showNotification(notificationData.title || 'Bal Enzo Club App', options));
});

self.addEventListener('notificationclick', event => {
  event.notification.close();
  let targetUrl;
  const route = typeof event.notification.data?.route === 'string' ? event.notification.data.route : '';
  try {
    if (route === '#pool-moneygames') {
      targetUrl = new URL('./?open=moneygames', self.registration.scope).href;
    } else if (route) {
      const target = new URL('../darts/', self.registration.scope);
      target.searchParams.set('return', 'pool');
      target.hash = route.slice(1) || 'home';
      targetUrl = target.href;
    } else {
      // Oude Pool/Sparring Match-meldingen blijven naar Mijn Matches gaan.
      const legacyUrl = event.notification.data?.url;
      const requested = legacyUrl ? new URL(legacyUrl, self.registration.scope) : new URL('./?open=moneygames', self.registration.scope);
      if (requested.origin === self.location.origin && requested.href.startsWith(self.registration.scope)) {
        requested.searchParams.set('open', 'moneygames');
        targetUrl = requested.href;
      } else {
        targetUrl = new URL('./?open=moneygames', self.registration.scope).href;
      }
    }
  } catch {
    targetUrl = new URL('./?open=moneygames', self.registration.scope).href;
  }
  event.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(async windowClients => {
    const target = new URL(targetUrl);
    const matching = windowClients.find(client => {
      try { const current = new URL(client.url); return current.origin === target.origin && current.pathname === target.pathname; }
      catch { return false; }
    });
    if (matching) {
      await matching.navigate(target.href).catch(() => {});
      return matching.focus();
    }
    return self.clients.openWindow(target.href);
  }));
});
