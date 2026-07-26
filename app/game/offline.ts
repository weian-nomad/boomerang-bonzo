const LOCAL_HOSTNAMES = new Set(["localhost", "127.0.0.1", "::1"]);

function isEligibleContext() {
  if (
    typeof window === "undefined" ||
    typeof navigator === "undefined" ||
    typeof document === "undefined"
  ) {
    return false;
  }

  const hostname = window.location.hostname;
  const isLocalhost =
    LOCAL_HOSTNAMES.has(hostname) || hostname.endsWith(".localhost");

  return (
    "serviceWorker" in navigator &&
    (window.isSecureContext || isLocalhost)
  );
}

function collectSameOriginAssetUrls() {
  const urls = new Set<string>();

  const add = (rawUrl: string | null) => {
    if (!rawUrl) return;

    try {
      const url = new URL(rawUrl, window.location.href);
      if (
        url.origin !== window.location.origin ||
        !["http:", "https:"].includes(url.protocol)
      ) {
        return;
      }

      url.hash = "";
      urls.add(url.href);
    } catch {
      // Ignore malformed or unavailable optional asset URLs.
    }
  };

  document
    .querySelectorAll<HTMLScriptElement>("script[src]")
    .forEach((element) => add(element.getAttribute("src")));
  document
    .querySelectorAll<HTMLLinkElement>('link[rel~="stylesheet"][href]')
    .forEach((element) => add(element.getAttribute("href")));
  document
    .querySelectorAll<HTMLLinkElement>('link[rel~="modulepreload"][href]')
    .forEach((element) => add(element.getAttribute("href")));
  document
    .querySelectorAll<HTMLImageElement>("img[src]")
    .forEach((element) => add(element.getAttribute("src")));
  document
    .querySelectorAll<HTMLLinkElement>('link[rel~="icon"][href]')
    .forEach((element) => add(element.getAttribute("href")));
  document
    .querySelectorAll<HTMLMetaElement>(
      'meta[property="og:image"][content], meta[name="twitter:image"][content]',
    )
    .forEach((element) => add(element.getAttribute("content")));

  add("/favicon.svg");
  add("/og.png");

  return [...urls];
}

export async function registerOfflineShell(): Promise<void> {
  if (!isEligibleContext()) {
    return;
  }

  try {
    const registration = await navigator.serviceWorker.register("/sw.js", {
      scope: "/",
    });
    await navigator.serviceWorker.ready;

    const worker =
      registration.active ??
      navigator.serviceWorker.controller ??
      registration.waiting;
    if (!worker) {
      return;
    }

    worker.postMessage({
      type: "CACHE_URLS",
      urls: collectSameOriginAssetUrls(),
    });
  } catch {
    // The game remains fully playable online when offline setup is unavailable.
  }
}
