import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

const [serviceWorker, registrationHelper] = await Promise.all([
  readFile(new URL("../public/sw.js", import.meta.url), "utf8"),
  readFile(new URL("../app/game/offline.ts", import.meta.url), "utf8"),
]);

test("defines the versioned app shell and resilient cache strategies", () => {
  assert.match(serviceWorker, /boomerang-bonzo-v2-shell/);
  assert.match(serviceWorker, /SHELL_URLS\s*=\s*\["\/",\s*"\/favicon\.svg"\]/);
  assert.match(serviceWorker, /request\.mode\s*===\s*"navigate"/);
  assert.match(serviceWorker, /cache\.match\("\/"\)/);
  assert.match(serviceWorker, /staleWhileRevalidate/);
  assert.match(serviceWorker, /cacheName\.startsWith\(CACHE_PREFIX\)/);
  assert.match(serviceWorker, /cacheName\s*!==\s*CACHE_NAME/);
});

test("pre-caches same-origin assets without one failure aborting the batch", () => {
  assert.match(serviceWorker, /CACHE_URLS/);
  assert.match(serviceWorker, /Promise\.allSettled/);
  assert.match(serviceWorker, /url\.origin\s*===\s*self\.location\.origin/);
  assert.match(registrationHelper, /script\[src\]/);
  assert.match(registrationHelper, /link\[rel~="stylesheet"\]\[href\]/);
  assert.match(registrationHelper, /link\[rel~="modulepreload"\]\[href\]/);
  assert.match(registrationHelper, /img\[src\]/);
  assert.match(registrationHelper, /\/favicon\.svg/);
  assert.match(registrationHelper, /\/og\.png/);
  assert.match(
    registrationHelper,
    /url\.origin\s*!==\s*window\.location\.origin/,
  );
});

test("registers only the local service worker in an eligible browser context", () => {
  assert.match(registrationHelper, /window\.isSecureContext/);
  assert.match(registrationHelper, /localhost/);
  assert.match(registrationHelper, /"serviceWorker"\s+in\s+navigator/);
  assert.match(
    registrationHelper,
    /serviceWorker\.register\(\s*"\/sw\.js"/,
  );

  const combinedSource = `${serviceWorker}\n${registrationHelper}`;
  assert.doesNotMatch(combinedSource, /https?:\/\/(?!localhost\b)/i);
  assert.doesNotMatch(
    combinedSource,
    /google-analytics|googletagmanager|segment\.com|mixpanel|facebook\.net/i,
  );
});
