/* 上电课表 PWA Service Worker · 离线缓存与更新 */
'use strict';

const CACHE_NAME = 'suep-timetable-pwa-v1';
const APP_SHELL = [
  './',
  './index.html',
  './styles.css',
  './app.js',
  './manifest.webmanifest',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/maskable-192.png',
  './icons/maskable-512.png',
  './icons/apple-touch-icon.png',
  './icons/favicon-32.png'
];

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await cache.addAll(APP_SHELL);
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(key => key !== CACHE_NAME).map(key => caches.delete(key)));
    if (self.registration.navigationPreload) {
      try { await self.registration.navigationPreload.enable(); } catch (e) {}
    }
    await self.clients.claim();
  })());
});

self.addEventListener('message', event => {
  if (event.data === 'SKIP_WAITING') self.skipWaiting();
});

async function putIfOk(request, response) {
  if (!response || !response.ok) return response;
  const cache = await caches.open(CACHE_NAME);
  await cache.put(request, response.clone());
  return response;
}

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  // App shell navigation: network first, fall back to cached index for offline.
  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      try {
        const response = await fetch(request);
        if (response && response.ok) {
          const cache = await caches.open(CACHE_NAME);
          await cache.put('./index.html', response.clone());
        }
        return response;
      } catch (e) {
        return (await caches.match('./index.html')) || (await caches.match('./')) ||
          new Response('<h1>上电课表离线缓存尚未准备好</h1><p>请联网打开一次，之后即可离线使用。</p>', {
            status: 200,
            headers: { 'Content-Type': 'text/html; charset=utf-8' }
          });
      }
    })());
    return;
  }

  // Static assets: stale-while-revalidate, so a cached shell opens instantly.
  const cachedPromise = caches.match(request);
  const network = fetch(request).then(response => putIfOk(request, response)).catch(() => null);
  // Keep the worker alive long enough to refresh the cache in the background.
  event.waitUntil(network);
  event.respondWith((async () => {
    const cached = await cachedPromise;
    if (cached) return cached;
    return (await network) || new Response('', { status: 504, statusText: 'Offline' });
  })());
});
