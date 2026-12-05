# Sourced by every script.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$HERE/config.env"
log() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

# Reads manifest.psv into IDS and the TYPE/SIZE/DEF/FILE/SRC/LABEL tables.
load_manifest() {
  declare -gA TYPE SIZE DEF FILE SRC LABEL
  IDS=()
  local id type size def file src label
  while IFS='|' read -r id type size def file src label; do
    [[ -z "${id// }" || "$id" == \#* ]] && continue
    IDS+=("$id"); TYPE[$id]=$type; SIZE[$id]=$size; DEF[$id]=$def
    FILE[$id]=$file; SRC[$id]=$src; LABEL[$id]=$label
  done < "$HERE/manifest.psv"
}

# Prints each USB disk (e.g. /dev/sda) that the system is not running from.
usb_disks() {
  local d mounts
  while read -r d; do
    mounts="$(lsblk -nlo MOUNTPOINT "$d")"
    if ! grep -qx / <<< "$mounts"; then echo "$d"; fi
  done < <(lsblk -dpno NAME,TRAN,TYPE | awk '$2=="usb" && $3=="disk"{print $1}')
}
