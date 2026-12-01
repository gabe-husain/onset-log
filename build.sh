#!/bin/sh
# Builds the installable web app into dist/ from index.html (which is also the claude.ai artifact body).
# Vercel runs this on every push (see vercel.json). Locally: ./build.sh
set -e
cd "$(dirname "$0")"
OUT=dist
mkdir -p "$OUT"
for f in "$OUT"/*; do [ -f "$f" ] && rm "$f"; done

hash() { if command -v shasum >/dev/null 2>&1; then shasum; else sha1sum; fi; }
VERSION=$(cat index.html assets/*.png | hash | cut -c1-10)

# Strict Content Security Policy: only this app's own files may load or run. The app cannot contact any
# other site, embed anything, or submit forms. (vercel.json sends the same policy as an HTTP header.)
CSP="default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; manifest-src 'self'; worker-src 'self'; connect-src 'self'; base-uri 'none'; form-action 'none'; object-src 'none'"

# Split index.html: page markup goes to index.html, the inline <script> becomes app.js (so no inline script is allowed to run).
awk -v out="$OUT/app.js" '
  /^<script>$/ { inscript = 1; next }
  /^<\/script>$/ && inscript { inscript = 0; print "<script src=\"app.js\"></script>"; next }
  inscript { print > out; next }
  { print }
' index.html > "$OUT/body.html"
if [ ! -s "$OUT/app.js" ]; then echo "build failed: no <script> block found in index.html" >&2; exit 1; fi

{
cat <<HEAD
<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="$CSP">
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
cat "$OUT/body.html"
echo '<script src="register-sw.js"></script>'
echo '</body></html>'
} > "$OUT/index.html"
rm "$OUT/body.html"

cat > "$OUT/register-sw.js" <<'JS'
if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost')) {
  navigator.serviceWorker.register('sw.js').catch(function () {});
}
JS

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

# Service worker: caches only the app's own files (never journal data). Pages load fresh when online
# (3 s limit) and from cache when offline. Requests to other origins are never touched.
cat > "$OUT/sw.js" <<JS
const CACHE = 'onset-$VERSION';
const SHELL = ['index.html', 'app.js', 'build.json', 'register-sw.js', 'manifest.webmanifest', 'icon-180.png', 'icon-192.png', 'icon-512.png', 'icon-maskable-512.png', 'favicon-32.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('onset-') && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== location.origin) return;
  const fresh = async () => {
    const cache = await caches.open(CACHE);
    const path = new URL(req.url).pathname.split('/').pop() || 'index.html';
    const name = req.mode === 'navigate' ? 'index.html' : path;
    try {
      const res = await Promise.race([fetch(req), new Promise((_, rej) => setTimeout(() => rej(new Error('slow')), 3000))]);
      if (res.ok && SHELL.includes(name)) cache.put(name, res.clone());
      if (res.ok) return res;
      throw new Error('bad');
    } catch (err) { return (await cache.match(name)) || Response.error(); }
  };
  e.respondWith(fresh());
});
JS

# Build record: the commit this was built from and a SHA-256 for every file, plus one combined fingerprint.
# The app shows these in Settings, and verify.sh / the GitHub workflow compare them with the live site.
COMMIT="${VERCEL_GIT_COMMIT_SHA:-${GITHUB_SHA:-$(git rev-parse HEAD 2>/dev/null || echo unknown)}}"
sha256() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
(
  cd "$OUT"
  FILES=$(ls | grep -v '^build\.json$' | LC_ALL=C sort)
  SUMS=$(sha256 $FILES)
  FP=$(printf '%s\n' "$SUMS" | sha256 | cut -d' ' -f1)
  {
    printf '{\n  "app": "onset-log",\n  "repo": "gabe-husain/onset-log",\n  "commit": "%s",\n  "fingerprint": "%s",\n  "files": {\n' "$COMMIT" "$FP"
    printf '%s\n' "$SUMS" | awk '{ if (n++) printf(",\n"); printf("    \"%s\": \"%s\"", $2, $1) } END { printf("\n") }'
    printf '  }\n}\n'
  } > build.json
)

echo "built $OUT/ (version $VERSION, commit $(echo "$COMMIT" | cut -c1-7))"
