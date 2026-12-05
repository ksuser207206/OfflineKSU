#!/usr/bin/env bash
# Setup wizard: where to store content (USB drive or SD card) and what to download.
# Writes .selection for setup.sh. Usage: 00-wizard.sh [--no-content]
set -euo pipefail
source "$(dirname "$0")/common.sh"
NO_CONTENT=0; [[ "${1:-}" == "--no-content" ]] && NO_CONTENT=1

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq whiptail parted e2fsprogs >/dev/null
load_manifest

# ---- 1. Where to store content ----
STORAGE=""; USB_DEV=""; CAP=0
while [[ -z "$STORAGE" ]]; do
  sd_free=$(df -BG --output=avail / | tail -1 | tr -dc '0-9')
  choice=$(whiptail --title "Offline Hub setup" --menu "Where should the content be stored?" 14 74 2 \
    usb "USB drive (recommended for large downloads)" \
    sd  "SD card (${sd_free} GB free)" 3>&1 1>&2 2>&3) || { echo "Cancelled."; exit 1; }

  if [[ "$choice" == "sd" ]]; then
    STORAGE=sd; CAP=$(( sd_free > 3 ? sd_free - 3 : 0 )); continue
  fi

  mapfile -t DISKS < <(usb_disks)
  if [[ ${#DISKS[@]} -eq 0 ]]; then
    whiptail --title "No USB drive found" --msgbox "No USB drive detected. Plug one in, then choose USB again. Or choose the SD card." 10 64
    continue
  fi
  items=()
  for d in "${DISKS[@]}"; do
    items+=("$d" "$(lsblk -dno SIZE,MODEL "$d" | xargs)")
  done
  dev=$(whiptail --title "Choose USB drive" --menu "Which drive? It will be erased unless it is already an Offline Hub drive." \
    16 74 6 "${items[@]}" 3>&1 1>&2 2>&3) || continue
  STORAGE=usb; USB_DEV="$dev"
  bytes=$(lsblk -bdno SIZE "$dev")
  CAP=$(( bytes / 1000000000 * 97 / 100 ))
done

# ---- 2. What to download ----
SEL=()
if [[ $NO_CONTENT -eq 0 ]]; then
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

# ---- 3. Confirm ----
if [[ "$STORAGE" == "usb" ]]; then
  where="USB drive $USB_DEV ($(lsblk -dno SIZE,MODEL "$USB_DEV" | xargs))"
else
  where="SD card"
fi
list="(nothing to download)"; [[ ${#SEL[@]} -gt 0 ]] && list="$(printf '  - %s\n' "${SEL[@]}")"
whiptail --title "Ready?" --yesno "Storage: ${where}\n\nDownloading (~${need:-0} GB):\n${list}\n\nContinue?" 20 74 || { echo "Cancelled."; exit 1; }

{ echo "STORAGE=$STORAGE"; echo "USB_DEV=$USB_DEV"; echo "ITEMS=\"${SEL[*]:-}\""; } > "$HERE/.selection"
