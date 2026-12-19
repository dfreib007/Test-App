/* Service Worker: macht die App installierbar und hält sie ohne Internet am Laufen.
   Mit Netz kommt immer die aktuelle Fassung vom Server, der Speicher springt nur ein, wenn das Netz fehlt.
   Neue Aufgaben sind damit sofort da, ohne dass hier etwas hochgezählt werden muss. */
const CACHE = "probetest-v1";
const SHELL = ["./", "tests.json", "cloud.json", "manifest.webmanifest", "evolit-logo.png",
  "icons/icon-192.png", "icons/icon-512.png", "icons/icon-maskable-512.png", "icons/apple-touch-icon.png"];
const FONT_HOSTS = ["fonts.googleapis.com", "fonts.gstatic.com"];

self.addEventListener("install", (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    const put = (url) => fetch(url, { cache: "no-cache" }).then((r) => (r.ok ? cache.put(url, r) : null)).catch(() => null);
    await Promise.all(SHELL.map(put));
    // Alle Fragenkataloge aus der Testliste gleich mitnehmen.
    const list = await cache.match("tests.json").then((r) => (r ? r.json() : null)).catch(() => null);
    await Promise.all(((list && list.tests) || [{ file: "questions.json" }]).map((t) => put(t.file)));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) if (key !== CACHE) await caches.delete(key);
    await self.clients.claim();
  })());
});

async function networkFirst(request) {
  const cache = await caches.open(CACHE);
  try {
    const response = await fetch(request);
    if (response.ok) cache.put(request, response.clone());
    return response;
  } catch (e) {
    const hit = await cache.match(request, { ignoreSearch: true }) || (request.mode === "navigate" ? await cache.match("./") : null);
    if (hit) return hit;
    throw e;
  }
}

async function cacheFirst(request) {
  const cache = await caches.open(CACHE);
  const hit = await cache.match(request);
  if (hit) return hit;
  const response = await fetch(request);
  if (response.ok || response.type === "opaque") cache.put(request, response.clone());
  return response;
}

self.addEventListener("fetch", (event) => {
  const request = event.request;
  if (request.method !== "GET") return;
  const url = new URL(request.url);
  if (url.origin === location.origin) event.respondWith(networkFirst(request));
  else if (FONT_HOSTS.includes(url.hostname)) event.respondWith(cacheFirst(request));
  // Alles andere (Datenbank, Korrektur) geht unverändert ins Netz.
});
