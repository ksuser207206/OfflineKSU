#!/usr/bin/env bash
# Usage: extract-map.sh <output.pmtiles> <maxzoom>
# Finds the newest Protomaps daily build and extracts MAP_BBOX from it.
set -euo pipefail
source "$(dirname "$0")/common.sh"
out="$1"; maxzoom="$2"
url=""
for i in $(seq 0 30); do
  d=$(date -d "-$i day" +%Y%m%d)
  if curl -sfI "https://build.protomaps.com/$d.pmtiles" >/dev/null; then
    url="https://build.protomaps.com/$d.pmtiles"; break
  fi
done
[[ -n "$url" ]] || die "No Protomaps build found in the last 30 days (is the internet up, and is the clock correct?)"
log "Extracting from $url (zoom 0-$maxzoom). This can take a while."
pmtiles extract "$url" "$out.tmp" --bbox="$MAP_BBOX" --maxzoom="$maxzoom"
mv "$out.tmp" "$out"
