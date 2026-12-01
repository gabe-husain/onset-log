#!/bin/sh
# Builds the installable web app into dist/ from index.html (which is also the claude.ai artifact body).
#   ./build.sh            -> dist/
#   ./build.sh --vercel   -> dist/, then copies it to the Vercel site at /onset/
set -e
cd "$(dirname "$0")"
OUT=dist
VERCEL_DIR="${VERCEL_DIR:-/Users/gabrielhusain/Documents/Proj/vercelSite/public/onset}"

rm -rf "$OUT" && mkdir -p "$OUT"
VERSION=$(cat index.html assets/*.png | shasum | cut -c1-10)

# index.html: a full document around the artifact body, plus install metadata and service worker registration
{
cat <<'HEAD'
<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="robots" content="noindex,nofollow">
<meta name="referrer" content="no-referrer">
<link rel="manifest" href="manifest.webmanifest">
<link rel="icon" href="favicon-32.png" sizes="32x32">
<link rel="apple-touch-icon" href="icon-180.png">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="Onset">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="theme-color" content="#EDF0F5" media="(prefers-color-scheme: light)">
<meta name="theme-color" content="#0C1018" media="(prefers-color-scheme: dark)">
<style>:root{color-scheme:light dark;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}body{margin:0}img{max-width:100%}[hidden]{display:none!important}</style>
</head><body>
HEAD
cat index.html
cat <<'TAIL'
<script>
if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost')) {
  navigator.serviceWorker.register('sw.js').catch(function () {});
}
</script>
</body></html>
TAIL
} > "$OUT/index.html"

cp assets/icon-180.png assets/icon-192.png assets/icon-512.png assets/icon-maskable-512.png assets/favicon-32.png "$OUT/"

cat > "$OUT/manifest.webmanifest" <<'JSON'
{
  "name": "Onset Log",
  "short_name": "Onset",
  "description": "Private journal for when caffeine and medications kick in, peak and wear off.",
  "start_url": "index.html",
  "scope": "./",
  "display": "standalone",
  "orientation": "portrait",
  "background_color": "#0C1018",
  "theme_color": "#2C4CD3",
  "icons": [
    { "src": "icon-192.png", "sizes": "192x192", "type": "image/png" },
    { "src": "icon-512.png", "sizes": "512x512", "type": "image/png" },
    { "src": "icon-maskable-512.png", "sizes": "512x512", "type": "image/png", "purpose": "maskable" }
  ]
}
JSON

# Service worker: the page is fetched fresh when online (3 s limit) and from cache when offline.
cat > "$OUT/sw.js" <<JS
const CACHE = 'onset-$VERSION';
const SHELL = ['index.html', 'manifest.webmanifest', 'icon-180.png', 'icon-192.png', 'icon-512.png', 'icon-maskable-512.png', 'favicon-32.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('onset-') && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== location.origin) return;
  if (req.mode === 'navigate') {
    e.respondWith((async () => {
      const cache = await caches.open(CACHE);
      try {
        const res = await Promise.race([fetch(req), new Promise((_, rej) => setTimeout(() => rej(new Error('slow')), 3000))]);
        if (res.ok) { cache.put('index.html', res.clone()); return res; }
        throw new Error('bad');
      } catch (err) { return (await cache.match('index.html')) || Response.error(); }
    })());
    return;
  }
  e.respondWith(caches.match(req).then(hit => hit || fetch(req)));
});
JS

echo "built $OUT/ (version $VERSION)"

if [ "$1" = "--vercel" ]; then
  mkdir -p "$VERCEL_DIR"
  rm -f "$VERCEL_DIR"/*
  cp "$OUT"/* "$VERCEL_DIR"/
  echo "copied to $VERCEL_DIR"
fi
