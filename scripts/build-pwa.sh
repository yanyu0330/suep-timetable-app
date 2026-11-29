#!/usr/bin/env bash
# Copy the shared web app into docs/pwa so GitHub Pages (source: main /docs)
# serves an installable PWA at /pwa/.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/crossplatform/web"
DEST="$ROOT/docs/pwa"

[[ -f "$SRC/index.html" ]] || { echo "missing $SRC/index.html" >&2; exit 1; }
case "$DEST" in
  "$ROOT"/docs/pwa) ;;
  *) echo "refusing to clean unexpected path: $DEST" >&2; exit 1 ;;
esac

rm -rf "$DEST"
mkdir -p "$DEST"
cp -R "$SRC"/. "$DEST"/
find "$DEST" -name '.DS_Store' -delete

echo "PWA copied to docs/pwa"
du -sh "$DEST"
