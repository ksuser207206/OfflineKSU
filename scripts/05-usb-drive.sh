#!/usr/bin/env bash
# Mounts a USB drive for all hub content and points OFFLINE_ROOT in config.env at it.
#   Default:      formats the drive as ext4 (after you type its device name to confirm).
#   PRELOADED=1:  uses a drive you already filled (exFAT, NTFS or ext4). Nothing is erased.
# Uses $USB_DEV if set (by setup.sh); otherwise finds drives and asks.
set -euo pipefail
source "$(dirname "$0")/common.sh"
MNT=/mnt/offline

point_config() {
  if [[ "${PRELOADED:-0}" == "1" ]]; then
    [[ -d "$MNT/hub" ]] || die "The drive has no 'hub' folder. Put your files in hub/zim and hub/maps (see the README), then run setup again."
  else
    mkdir -p "$MNT/hub"
  fi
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

if [[ "${PRELOADED:-0}" == "1" ]]; then
  # ---- Use a drive that is already filled. Never format. ----
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq exfatprogs ntfs-3g
  PART="$(lsblk -lnpo NAME,FSTYPE "$DEV" | awk -v d="$DEV" '$1!=d && $2!="" {print $1; exit}')"
  [[ -n "$PART" ]] || PART="$DEV"
  FSTYPE="$(blkid -s TYPE -o value "$PART" || true)"
  BASE="defaults,noatime,nofail,x-systemd.device-timeout=30"
  case "$FSTYPE" in
    ext2|ext3|ext4) MTYPE=ext4;    OPTS="$BASE" ;;
    exfat)          MTYPE=exfat;   OPTS="$BASE,umask=022" ;;
    ntfs)           MTYPE=ntfs-3g; OPTS="$BASE,umask=022" ;;
    vfat)           MTYPE=vfat;    OPTS="$BASE,umask=022"
                    echo "WARNING: this drive is FAT32, which cannot hold files over 4GB." ;;
    *) die "Cannot use a drive formatted as '${FSTYPE:-unknown}'. Use exFAT, NTFS or ext4." ;;
  esac
  UUID="$(blkid -s UUID -o value "$PART")"
  mkdir -p "$MNT"
  sed -i "\|[[:space:]]$MNT[[:space:]]|d" /etc/fstab
  echo "UUID=$UUID $MNT $MTYPE $OPTS 0 0" >> /etc/fstab
  systemctl daemon-reload
  mountpoint -q "$MNT" || mount "$MNT"
  point_config
  log "Using the content on $PART ($FSTYPE), mounted at $MNT"
  exit 0
fi

# ---- Format a drive for the Pi to fill ----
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
