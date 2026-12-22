// Tsigo Offline-First PWA Service Worker
// Uses Network-First for the app shell & Dart bundle so deployments update
// automatically on launch without logging out or clearing cache, while still
// booting offline in airplane mode from the cached copy.

const CACHE_NAME = 'tsigo-app-shell-v10';

const PRECACHE_URLS = [
  './',
  './index.html',
  './manifest.json',
  './flutter_bootstrap.js',
  './main.dart.js',
  './favicon.png',
  './icons/Icon-192.png',
  './icons/Icon-512.png',
  './assets/FontManifest.json',
  './assets/AssetManifest.bin.json',
];

const NETWORK_FIRST_PATHS = new Set([
  '/',
  '/index.html',
  '/manifest.json',
  '/flutter_bootstrap.js',
  '/main.dart.js',
  '/flutter.js',
  '/version.json',
]);

const CACHEABLE_EXTERNAL_HOSTS = new Set([
  'www.gstatic.com',
  'fonts.googleapis.com',
  'fonts.gstatic.com',
]);

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then(async (cache) => {
      await Promise.allSettled(
        PRECACHE_URLS.map(async (url) => {
          try {
            const response = await fetch(url, { cache: 'reload' });
            if (response.ok) {
              await cache.put(url, response);
            }
          } catch (_) {
            // Skip optional assets that differ between debug and release builds.
          }
        }),
      );
      await self.skipWaiting();
    }),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then(async (keys) => {
      await Promise.all(
        keys
          .filter((key) => key.startsWith('tsigo-app-shell-') && key !== CACHE_NAME)
          .map((key) => caches.delete(key)),
      );
      await self.clients.claim();
    }),
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);

  // Never cache Supabase Auth, PostgREST, or Realtime endpoints.
  if (url.hostname.endsWith('.supabase.co')) return;

  const isSameOrigin = url.origin === self.location.origin;
  const isCacheableExternal = CACHEABLE_EXTERNAL_HOSTS.has(url.hostname);
  if (!isSameOrigin && !isCacheableExternal) return;

  // Navigation & core app code: Network-First with offline cache fallback so
  // new releases take effect immediately when online and still boot offline.
  if (request.mode === 'navigate' || (isSameOrigin && NETWORK_FIRST_PATHS.has(url.pathname))) {
    event.respondWith(
      fetch(request, { cache: 'no-cache' })
        .then((response) => {
          if (response && response.ok) {
            const clone = response.clone();
            const cacheKey = request.mode === 'navigate' ? './index.html' : request;
            caches.open(CACHE_NAME).then((cache) => cache.put(cacheKey, clone));
          }
          return response;
        })
        .catch(async () => {
          const cache = await caches.open(CACHE_NAME);
          if (request.mode === 'navigate') {
            return (
              (await cache.match('./index.html')) ||
              (await cache.match('./')) ||
              Response.error()
            );
          }
          return (await cache.match(request)) || Response.error();
        }),
    );
    return;
  }

  // Heavy static assets (CanvasKit, fonts, icons): Stale-While-Revalidate.
  event.respondWith(
    caches.open(CACHE_NAME).then(async (cache) => {
      const cached = await cache.match(request);
      const networkFetch = fetch(request)
        .then((response) => {
          if (response && (response.ok || response.type === 'opaque')) {
            cache.put(request, response.clone());
          }
          return response;
        })
        .catch(() => cached);

      return cached || networkFetch;
    }),
  );
});
