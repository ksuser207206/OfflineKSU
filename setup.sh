#!/usr/bin/env bash
# One command to build the whole hub:  sudo bash setup.sh
# A wizard asks where to store content (USB drive or SD card) and what to download.
#   --yes            skip the wizard: default content, storage as set in config.env
#   --skip-content   don't download content (run bash install.sh later)
#   --skip-hotspot   don't touch Wi-Fi (run bash scripts/40-hotspot.sh later)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
[[ $EUID -eq 0 ]] || exec sudo -E bash "$0" "$@"
cd "$HERE"
source scripts/common.sh

YES=0; SKIP_CONTENT=0; SKIP_HOTSPOT=0
for a in "$@"; do
  case "$a" in
    --yes) YES=1 ;; --skip-content) SKIP_CONTENT=1 ;; --skip-hotspot) SKIP_HOTSPOT=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) die "Unknown option $a" ;;
  esac
done

ITEMS=""; MODE=pi
if [[ $YES -eq 0 ]]; then
  wiz=(); if [[ $SKIP_CONTENT -eq 1 ]]; then wiz+=(--no-content); fi
  bash scripts/00-wizard.sh "${wiz[@]}"
  source "$HERE/.selection"
  if [[ "$MODE" == "local" ]]; then
    PRELOADED=1 USB_DEV="$USB_DEV" bash scripts/05-usb-drive.sh
  elif [[ "$STORAGE" == "usb" ]]; then
    USB_DEV="$USB_DEV" bash scripts/05-usb-drive.sh
  else
    sed -i 's|^OFFLINE_ROOT=.*|OFFLINE_ROOT="/srv/offline"   # SD card (chosen in setup)|' config.env
  fi
fi

bash scripts/10-packages.sh

# Problems in the next two steps must not stop setup before the hotspot starts.
WEB_FAILED=0; DL_FAILED=0
bash scripts/20-webassets.sh || WEB_FAILED=1
bash scripts/30-services.sh

if [[ $SKIP_CONTENT -eq 0 ]]; then
  if [[ "$MODE" == "local" ]]; then
    bash ./install.sh --local || true
    if [[ -n "$ITEMS" ]]; then
      # shellcheck disable=SC2086
      bash ./install.sh $ITEMS || DL_FAILED=1
    fi
  elif [[ $YES -eq 1 ]]; then
    bash ./install.sh --defaults || DL_FAILED=1
  elif [[ -n "$ITEMS" ]]; then
    # shellcheck disable=SC2086
    bash ./install.sh $ITEMS || DL_FAILED=1
  fi
fi

if [[ $WEB_FAILED -eq 1 ]]; then
  echo; echo "NOTE: the map viewer could not be built, so the map page will not work yet."
  echo "      Later, with the Pi online, run: sudo bash scripts/20-webassets.sh"
fi
if [[ $DL_FAILED -eq 1 ]]; then
  echo; echo "NOTE: some downloads failed (see the messages above). Fix the link in manifest.psv, then"
  echo "      put the Pi back online (sudo bash scripts/network-mode.sh online) and run: sudo bash install.sh"
fi

if [[ $SKIP_HOTSPOT -eq 0 ]]; then
  if [[ $YES -eq 0 ]]; then
    echo
    echo "The hotspot takes over the Pi's Wi-Fi. Your SSH session will end and the Pi will leave the"
    echo "outside network. To log in afterwards, join the hub's Wi-Fi and use ssh to $HUB_IP."
    read -rp "Enable the hotspot now? [y/N] " ans
    [[ "$ans" =~ ^[Yy] ]] || { echo "Skipped. Start it later with: sudo bash scripts/40-hotspot.sh"; exit 0; }
  fi
  bash scripts/40-hotspot.sh
fi
log "All done. Connect a phone to '$SSID' and open http://$HUB_IP/"
