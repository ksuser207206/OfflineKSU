#!/usr/bin/env bash
# Builds the offline web-map bundle (MapLibre + PMTiles + Protomaps style, fonts, sprites).
set -euo pipefail
source "$(dirname "$0")/common.sh"

WEB="$OFFLINE_ROOT/www"
mkdir -p "$WEB/vendor" "$WEB/assets"
if [[ -f "$WEB/vendor/hub.js" && -d "$WEB/assets/fonts" && -z "${FORCE:-}" ]]; then
  log "Web map assets already built (set FORCE=1 to rebuild)"; exit 0
fi

log "Building web map assets"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
npm init -y >/dev/null
npm install --no-audit --no-fund maplibre-gl@4 pmtiles@3 @protomaps/basemaps esbuild
cat > entry.js <<'JS'
import { Protocol } from 'pmtiles';
import { layers, namedFlavor } from '@protomaps/basemaps';
window.hub = { Protocol, layers, namedFlavor };
JS
./node_modules/.bin/esbuild entry.js --bundle --minify --format=iife --outfile="$WEB/vendor/hub.js"
cp node_modules/maplibre-gl/dist/maplibre-gl.js node_modules/maplibre-gl/dist/maplibre-gl.css "$WEB/vendor/"

git clone --depth 1 https://github.com/protomaps/basemaps-assets "$tmp/assets"
cp -r "$tmp/assets/fonts" "$tmp/assets/sprites" "$WEB/assets/"
log "Web map assets ready"
