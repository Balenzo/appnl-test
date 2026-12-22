const SCOPE_SEGMENT = new URL(self.registration.scope).pathname.split('/').filter(Boolean)[0] || 'root';
const PREFIX = `balenzo-shell-${SCOPE_SEGMENT}-`;
const CACHE = PREFIX + 'v4';
const ROOT_ASSETS = ['./', './index.html', './styles.css?v=4', './gateway-config.js?v=1', './gateway.js?v=1', './manifest.json', './balenzo-clubapps.svg', './icon-192.png', './icon-512.png', './apple-touch-icon.png', './club-login-logo.png', './darts-choice.png?v=5', './pool-choice.png?v=5'];
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll(ROOT_ASSETS);
    await self.skipWaiting();
  })());
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(k => k.startsWith(PREFIX) && k !== CACHE).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});
self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  const scopePath = new URL(self.registration.scope).pathname;
  const relative = url.pathname.slice(scopePath.length);
  // Laat de Pool- en Darts-subapps hun eigen, beperktere service worker gebruiken.
  if (relative.includes('/')) return;
  event.respondWith((async () => {
    try {
      const response = await fetch(new Request(req, {cache:'no-cache'}));
      if (response.ok) (await caches.open(CACHE)).put(req, response.clone()).catch(() => {});
      return response;
    } catch {
      return (await caches.match(req)) || Response.error();
    }
  })());
});
