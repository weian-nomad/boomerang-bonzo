"use strict";

const CACHE_NAME = "boomerang-bonzo-v2-shell";
const CACHE_PREFIX = "boomerang-bonzo-";
const SHELL_URLS = ["/", "/favicon.svg"];
const STATIC_DESTINATIONS = new Set([
  "audio",
  "font",
  "image",
  "script",
  "style",
  "video",
  "worker",
]);

function isSameOrigin(url) {
  return url.origin === self.location.origin;
}

function isCacheable(response) {
  return (
    response &&
    response.ok &&
    (response.type === "basic" || response.type === "default")
  );
}

async function fetchAndCache(cache, rawUrl) {
  try {
    const url = new URL(rawUrl, self.location.origin);
    if (!isSameOrigin(url) || !["http:", "https:"].includes(url.protocol)) {
      return;
    }

    url.hash = "";
    const request = new Request(url.href, {
      cache: "reload",
      credentials: "same-origin",
      method: "GET",
    });
    const response = await fetch(request);
    if (isCacheable(response)) {
      await cache.put(request, response.clone());
    }
  } catch {
    // Offline support is opportunistic and must never block the app.
  }
}

async function networkFirstNavigation(request) {
  const cache = await caches.open(CACHE_NAME);

  try {
    const response = await fetch(request);
    if (isCacheable(response)) {
      try {
        await cache.put(request, response.clone());
      } catch {
        // A full cache must not prevent the live response from rendering.
      }
    }
    return response;
  } catch {
    const cachedPage = await cache.match(request, { ignoreSearch: true });
    return cachedPage || (await cache.match("/")) || Response.error();
  }
}

async function staleWhileRevalidate(request, event) {
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(request);
  const refresh = fetch(request).then(async (response) => {
    if (isCacheable(response)) {
      try {
        await cache.put(request, response.clone());
      } catch {
        // Return the network response even when cache storage is unavailable.
      }
    }
    return response;
  });

  if (cached) {
    event.waitUntil(refresh.catch(() => undefined));
    return cached;
  }

  try {
    return await refresh;
  } catch {
    return (await cache.match(request)) || Response.error();
  }
}

self.addEventListener("install", (event) => {
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE_NAME);
      await Promise.allSettled(
        SHELL_URLS.map((url) => fetchAndCache(cache, url)),
      );
      await self.skipWaiting();
    })(),
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    (async () => {
      const cacheNames = await caches.keys();
      await Promise.all(
        cacheNames
          .filter(
            (cacheName) =>
              cacheName.startsWith(CACHE_PREFIX) &&
              cacheName !== CACHE_NAME,
          )
          .map((cacheName) => caches.delete(cacheName)),
      );
      await self.clients.claim();
    })(),
  );
});

self.addEventListener("message", (event) => {
  if (event.data?.type !== "CACHE_URLS" || !Array.isArray(event.data.urls)) {
    return;
  }

  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE_NAME);
      const urls = [...new Set(event.data.urls)]
        .filter((url) => typeof url === "string")
        .slice(0, 128);

      await Promise.allSettled(
        urls.map((url) => fetchAndCache(cache, url)),
      );
    })(),
  );
});

self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET") {
    return;
  }

  const url = new URL(request.url);
  if (!isSameOrigin(url)) {
    return;
  }

  if (request.mode === "navigate") {
    event.respondWith(networkFirstNavigation(request));
    return;
  }

  const isKnownStaticPath =
    url.pathname === "/favicon.svg" ||
    url.pathname === "/og.png" ||
    url.pathname.startsWith("/assets/");
  if (STATIC_DESTINATIONS.has(request.destination) || isKnownStaticPath) {
    event.respondWith(staleWhileRevalidate(request, event));
  }
});
