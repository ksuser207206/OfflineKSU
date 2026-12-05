#!/usr/bin/env bash
# Formats (after confirmation) and mounts a USB drive for all hub content,
# then points OFFLINE_ROOT in config.env at it.
# Uses $USB_DEV if set (by setup.sh); otherwise finds drives and asks.
set -euo pipefail
source "$(dirname "$0")/common.sh"
MNT=/mnt/offline

point_config() {
  mkdir -p "$MNT/hub"
  sed -i "s|^OFFLINE_ROOT=.*|OFFLINE_ROOT=\"$MNT/hub\"   # USB drive (set by 05-usb-drive.sh)|" "$HERE/config.env"
}

if mountpoint -q "$MNT"; then log "USB drive already mounted at $MNT"; point_config; exit 0; fi

log "Setting up USB drive"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq parted e2fsprogs

DEV="${USB_DEV:-}"
if [[ -z "$DEV" ]]; then
  mapfile -t usable < <(usb_disks)
  [[ ${#usable[@]} -gt 0 ]] || die "No USB drive found. Plug it in and try again."
  if [[ ${#usable[@]} -eq 1 ]]; then
    DEV="${usable[0]}"
  else
    echo "USB drives found:"; for d in "${usable[@]}"; do echo "  $d  $(lsblk -dno SIZE,MODEL "$d")"; done
    select DEV in "${usable[@]}"; do [[ -n "${DEV:-}" ]] && break; done
  fi
fi
[[ -b "$DEV" ]] || die "$DEV is not a block device. Is the drive still plugged in?"

PART="$(blkid -L OFFLINEHUB 2>/dev/null || true)"
if [[ -n "$PART" && "$PART" == "$DEV"* ]]; then
  log "Reusing existing hub drive $PART (not formatting)"
else
  echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL "$DEV"
  echo; echo "EVERYTHING on $DEV will be erased."
  read -rp "Type the device name ($DEV) to erase it and continue: " ans
  [[ "$ans" == "$DEV" ]] || die "Cancelled. Nothing was changed."
  for p in $(lsblk -lnpo NAME "$DEV" | tail -n +2); do umount "$p" 2>/dev/null || true; done
  wipefs -a "$DEV"
  parted -s "$DEV" mklabel gpt mkpart hub ext4 1MiB 100%
  partprobe "$DEV" || true; udevadm settle; sleep 2
  PART="$(lsblk -lnpo NAME "$DEV" | tail -n +2 | head -1)"
  mkfs.ext4 -F -L OFFLINEHUB -m 0 "$PART"
fi

UUID="$(blkid -s UUID -o value "$PART")"
mkdir -p "$MNT"
sed -i "\|[[:space:]]$MNT[[:space:]]|d" /etc/fstab
echo "UUID=$UUID $MNT ext4 defaults,noatime,nofail,x-systemd.device-timeout=30 0 2" >> /etc/fstab
systemctl daemon-reload
mountpoint -q "$MNT" || mount "$MNT"
point_config
log "USB drive ready: content will be stored in $MNT/hub"
