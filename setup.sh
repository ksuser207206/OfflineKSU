#!/usr/bin/env bash
# One command to build the whole hub:  sudo ./setup.sh
#   --yes            no prompts; install default content, enable hotspot
#   --skip-content   don't download content (run ./install.sh later)
#   --skip-hotspot   don't touch Wi-Fi (run scripts/40-hotspot.sh later)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
[[ $EUID -eq 0 ]] || exec sudo -E bash "$0" "$@"
cd "$HERE"
source scripts/common.sh

YES=0; SKIP_CONTENT=0; SKIP_HOTSPOT=0
for a in "$@"; do
  case "$a" in
    --yes) YES=1 ;; --skip-content) SKIP_CONTENT=1 ;; --skip-hotspot) SKIP_HOTSPOT=1 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) die "Unknown option $a" ;;
  esac
done

bash scripts/10-packages.sh
bash scripts/20-webassets.sh
bash scripts/30-services.sh

if [[ $SKIP_CONTENT -eq 0 ]]; then
  if [[ $YES -eq 1 ]]; then bash ./install.sh --defaults; else bash ./install.sh; fi
fi

if [[ $SKIP_HOTSPOT -eq 0 ]]; then
  if [[ $YES -eq 0 ]]; then
    echo; echo "The hotspot takes over the Pi's Wi-Fi. If you are connected over Wi-Fi/SSH, you will be"
    echo "disconnected. Use Ethernet or a keyboard/monitor. After this the Pi has no Wi-Fi internet."
    read -rp "Enable the hotspot now? [y/N] " ans
    [[ "$ans" =~ ^[Yy] ]] || { echo "Skipped. Run: sudo bash scripts/40-hotspot.sh"; exit 0; }
  fi
  bash scripts/40-hotspot.sh
fi
log "All done. Connect a phone to '$SSID' and open http://$HUB_IP/"
