#!/bin/sh
# Rebuilds the checked-out commit and checks that the live site serves exactly the same files, byte for byte.
#   sh verify.sh          check once
#   sh verify.sh --wait   keep checking for up to 10 minutes (used right after a deploy)
#   SITE=https://example.vercel.app sh verify.sh   check another deployment
set -e
cd "$(dirname "$0")"
SITE="${SITE:-https://onset-log.vercel.app}"
sh build.sh >/dev/null
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -d' ' -f1; else shasum -a 256 | cut -d' ' -f1; fi; }

tries=1
[ "$1" = "--wait" ] && tries=40
commit=$(git rev-parse --short HEAD 2>/dev/null || echo "this checkout")
i=0
while :; do
  i=$((i + 1)); bad=0
  for f in $(cd dist && ls | LC_ALL=C sort); do
    want=$(sha < "dist/$f")
    got=$(curl -fsS -H 'Cache-Control: no-cache' "$SITE/$f" 2>/dev/null | sha)
    if [ "$want" = "$got" ]; then echo "match     $f"; else echo "DIFFERENT $f"; bad=1; fi
  done
  if [ "$bad" = 0 ]; then echo "The live site serves exactly the files built from commit $commit."; exit 0; fi
  if [ "$i" -ge "$tries" ]; then echo "The live site does NOT match commit $commit." >&2; exit 1; fi
  echo "Not live yet, checking again in 15 s ($i/$tries)"; sleep 15
done
