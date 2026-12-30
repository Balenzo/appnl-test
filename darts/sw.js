const APP_VERSION = '7.10.53-pool-push-release-notes-message-zoom';
const SCOPE_SEGMENT = new URL(self.registration.scope).pathname.split('/').filter(Boolean)[0] || 'root';
const CACHE_PREFIX = `balenzo-darts-${SCOPE_SEGMENT}-`;
const CACHE_NAME = `${CACHE_PREFIX}${APP_VERSION}`;
const PRECACHE = [
  './',
  './index.html',
  './style.css?v=7.10.51',
  './app.js?v=7.10.52',
  './auth.js?v=7.10.32',
  './push-config.js?v=7.10.29',
  './notifications.js?v=7.10.30',
  './manifest.json',
  './tablet.html',
  './tablet.css?v=7.10.35',
  './tablet.js?v=7.10.29',
  './tablet-manifest.json',
  './hero.jpg',
  './logo.png',
  './icon-192.png',
  './icon-512.png',
  './apple-touch-icon.png',
  './admin.html',
  './admin.js?v=7.10.42',
  './admin.css?v=7.10.29',
  './switcher.css?v=3',
  './switcher.js?v=5',
  './module-guard.js?v=2',
  '../gateway-config.js?v=2',
  '../club-update.js?v=1'
];

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    // Bypass the browser's HTTP cache while precaching the new release.
    for (const asset of PRECACHE) {
      const request = new Request(asset, { cache: 'reload' });
      const response = await fetch(request);
      if (!response.ok) throw new Error(`Precache failed (${response.status}): ${asset}`);
      await cache.put(request, response);
    }
    // Do not skip the waiting phase: a live scoreboard must never be reloaded mid-match.
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys
      .filter(key => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME)
      .map(key => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  // Leave browser navigation and fresh app assets network-first. The reload cache
  // mode bypasses stale HTTP-cache entries served by the browser or hosting layer.
  event.respondWith((async () => {
    try {
      const freshRequest = new Request(request, { cache: 'reload' });
      const response = await fetch(freshRequest);
      if (response && response.ok) {
        const cache = await caches.open(CACHE_NAME);
        await cache.put(request, response.clone()).catch(() => {});
      }
      return response;
    } catch (error) {
      const cached = await caches.match(request);
      if (cached) return cached;
      // Query-string cache busting may differ between the online/offline request.
      const noQuery = new URL(request.url);
      noQuery.search = '';
      const fallback = await caches.match(noQuery.href);
      return fallback || Response.error();
    }
  })());
});

self.addEventListener('push', event => {
  let payload = {};
  try { payload = event.data ? event.data.json() : {}; }
  catch { payload = { body: event.data?.text?.() || '' }; }
  const route = typeof payload.route === 'string' && /^#[a-zA-Z0-9/_-]*$/.test(payload.route) ? payload.route : '#home';
  const title = String(payload.title || 'Bal Enzo Darts').slice(0, 120);
  const options = {
    body: String(payload.body || 'Er is een nieuwe update in Bal Enzo Darts.').slice(0, 500),
    icon: './icon-192.png',
    badge: './icon-192.png',
    tag: String(payload.tag || 'bal-enzo-darts').slice(0, 120),
    data: { route }
  };
  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener('notificationclick', event => {
  event.notification.close();
  const route = typeof event.notification.data?.route === 'string' && /^#[a-zA-Z0-9/_-]*$/.test(event.notification.data.route)
    ? event.notification.data.route : '#home';
  event.waitUntil((async () => {
    // Sparring Match-pushmeldingen worden centraal verstuurd vanuit Darts,
    // maar de volledige Sparring Match-interface staat in de Pool-module.
    const isMoneygame = route === '#pool-moneygames';
    const target = isMoneygame
      ? new URL('../pool/?open=moneygames', self.registration.scope)
      : new URL(self.registration.scope);
    if (!isMoneygame) target.hash = route.slice(1);
    const scopePath = isMoneygame
      ? new URL('../pool/', self.registration.scope).pathname
      : new URL(self.registration.scope).pathname;
    const windows = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    const client = windows.find(item => {
      try {
        const current = new URL(item.url);
        return current.origin === target.origin && current.pathname.startsWith(scopePath);
      } catch { return false; }
    });
    if (client) {
      try { await client.navigate(target.href); } catch {}
      return client.focus();
    }
    return self.clients.openWindow(target.href);
  })());
});
