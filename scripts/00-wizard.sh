#!/usr/bin/env bash
# Setup wizard: how the content gets onto the hub, where it is stored, and what to download.
# Writes .selection for setup.sh. Usage: 00-wizard.sh [--no-content]
set -euo pipefail
source "$(dirname "$0")/common.sh"
NO_CONTENT=0; [[ "${1:-}" == "--no-content" ]] && NO_CONTENT=1

log "Preparing the setup menu (this can take a minute)..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq whiptail parted e2fsprogs >/dev/null
load_manifest

USB_DEV=""
# Lists USB drives and sets USB_DEV. $1 = prompt text. Returns 1 if none found or cancelled.
pick_usb() {
  local disks=() items=() d dev
  mapfile -t disks < <(usb_disks)
  if [[ ${#disks[@]} -eq 0 ]]; then
    whiptail --title "No USB drive found" --msgbox "No USB drive detected. Plug one in and try again." 9 60
    return 1
  fi
  for d in "${disks[@]}"; do items+=("$d" "$(lsblk -dno SIZE,MODEL "$d" | xargs)"); done
  dev=$(whiptail --title "Choose USB drive" --menu "$1" 16 74 6 "${items[@]}" 3>&1 1>&2 2>&3) || return 1
  USB_DEV="$dev"
}

# ---- 1. How does the content get onto the hub? ----
MODE=""; STORAGE=""; CAP=0; SEL=(); need=0
while [[ -z "$MODE" ]]; do
  choice=$(whiptail --title "Offline Hub setup" --menu "How will the content (Wikipedia, maps, etc.) get onto the hub?" 16 78 2 \
    pi    "Download it on the Pi over the internet" \
    local "Use a USB drive I already put the ZIM files on (the Pi builds the map)" 3>&1 1>&2 2>&3) || { echo "Cancelled."; exit 1; }

  if [[ "$choice" == "local" ]]; then
    pick_usb "Which drive has your Wikipedia and other ZIM files on it? It will NOT be erased." || continue
    MODE=local; STORAGE=usb
    continue
  fi

  # ---- 2. Download on the Pi: where to store it ----
  STORAGE=""
  while [[ -z "$STORAGE" ]]; do
    sd_free=$(df -BG --output=avail / | tail -1 | tr -dc '0-9')
    sc=$(whiptail --title "Where to store content" --menu "Where should the content be stored?" 14 74 2 \
      usb "USB drive (recommended for large downloads)" \
      sd  "SD card (${sd_free} GB free)" 3>&1 1>&2 2>&3) || break   # Cancel goes back to the first menu
    if [[ "$sc" == "sd" ]]; then
      STORAGE=sd; CAP=$(( sd_free > 3 ? sd_free - 3 : 0 )); continue
    fi
    pick_usb "Which drive? It will be erased unless it is already an Offline Hub drive." || continue
    STORAGE=usb
    CAP=$(( $(lsblk -bdno SIZE "$USB_DEV") / 1000000000 * 97 / 100 ))
  done
  [[ -n "$STORAGE" ]] || continue
  MODE=pi
done

# ---- 3. What to download (Pi downloads only) ----
if [[ "$MODE" == "pi" && $NO_CONTENT -eq 0 ]]; then
  while true; do
    args=()
    for id in "${IDS[@]}"; do
      args+=("$id" "${LABEL[$id]} (~${SIZE[$id]} GB)" "${DEF[$id]^^}")
    done
    out=$(whiptail --title "Choose content" --separate-output --checklist \
      "About ${CAP} GB available. Space selects, Enter confirms. Only ticked items are downloaded." \
      22 78 12 "${args[@]}" 3>&1 1>&2 2>&3) || { echo "Cancelled."; exit 1; }
    SEL=(); need=0
    while read -r id; do
      [[ -n "$id" ]] || continue
      SEL+=("$id"); need=$(awk "BEGIN{print $need+${SIZE[$id]}}")
    done <<< "$out"
    if awk "BEGIN{exit !($need > $CAP)}"; then
      whiptail --title "Too big" --msgbox "Your selection needs about ${need} GB but only ${CAP} GB fits. Untick something." 10 64
      continue
    fi
    break
  done
fi

# ---- 3b. Own USB drive: what should the Pi build itself? (the map) ----
if [[ "$MODE" == "local" && $NO_CONTENT -eq 0 ]]; then
  args=()
  for id in "${IDS[@]}"; do
    [[ "${TYPE[$id]}" == "cmd" ]] || continue
    args+=("$id" "${LABEL[$id]} (~${SIZE[$id]} GB, built on the Pi)" "${DEF[$id]^^}")
  done
  if [[ ${#args[@]} -gt 0 ]]; then
    out=$(whiptail --title "Build on the Pi" --separate-output --checklist \
      "Your ZIM files should already be on the drive. Tick what the Pi should build itself, straight onto the drive. This needs internet and a map takes hours." \
      18 78 6 "${args[@]}" 3>&1 1>&2 2>&3) || { echo "Cancelled."; exit 1; }
    SEL=(); need=0
    while read -r id; do
      [[ -n "$id" ]] || continue
      SEL+=("$id"); need=$(awk "BEGIN{print $need+${SIZE[$id]}}")
    done <<< "$out"
  fi
fi

# ---- 4. Confirm ----
if [[ "$MODE" == "local" ]]; then
  list="(nothing)"; [[ ${#SEL[@]} -gt 0 ]] && list="$(printf '  - %s\n' "${SEL[@]}")"
  whiptail --title "Ready?" --yesno "Using the files already on USB drive ${USB_DEV} ($(lsblk -dno SIZE,MODEL "$USB_DEV" | xargs)). The drive is NOT erased.\n\nThe Pi will build (about ${need:-0} GB of internet downloads):\n${list}\n\nThe Pi also installs its software over the internet (a few hundred MB).\n\nContinue?" 20 78 || { echo "Cancelled."; exit 1; }
fi
if [[ "$MODE" == "pi" ]]; then
  if [[ "$STORAGE" == "usb" ]]; then
    where="USB drive $USB_DEV ($(lsblk -dno SIZE,MODEL "$USB_DEV" | xargs)) - will be erased"
  else
    where="SD card"
  fi
  list="(nothing to download)"; [[ ${#SEL[@]} -gt 0 ]] && list="$(printf '  - %s\n' "${SEL[@]}")"
  whiptail --title "Ready?" --yesno "Storage: ${where}\n\nDownloading (~${need:-0} GB):\n${list}\n\nContinue?" 20 74 || { echo "Cancelled."; exit 1; }
fi

{ echo "MODE=$MODE"; echo "STORAGE=$STORAGE"; echo "USB_DEV=$USB_DEV"; echo "ITEMS=\"${SEL[*]:-}\""; } > "$HERE/.selection"
