#!/usr/bin/env bash
# Content installer.
#   sudo ./install.sh              interactive checklist
#   sudo bash install.sh --defaults   everything marked "on" in manifest.psv, no prompts
#   sudo bash install.sh --local      download nothing; use the files already in the content folder
#   sudo ./install.sh wikimed ifixit   specific ids
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
[[ $EUID -eq 0 ]] || exec sudo -E bash "$0" "$@"
source "$HERE/scripts/common.sh"
export OFFLINE_ROOT MAP_BBOX

STATE="$OFFLINE_ROOT/.installed"
mkdir -p "$OFFLINE_ROOT"/zim "$OFFLINE_ROOT"/maps "$OFFLINE_ROOT"/docs "$OFFLINE_ROOT"/apps; touch "$STATE"

load_manifest

is_done() { grep -qx "$1" "$STATE"; }
free_gb() { df -BG --output=avail "$OFFLINE_ROOT" | tail -1 | tr -dc '0-9'; }

LOCAL=0; [[ "${1:-}" == "--local" ]] && LOCAL=1
SELECTED=()
if [[ $LOCAL -eq 1 ]]; then
  SELECTED=("${IDS[@]}")
elif [[ "${1:-}" == "--defaults" ]]; then
  for id in "${IDS[@]}"; do [[ "${DEF[$id]}" == "on" ]] && SELECTED+=("$id"); done
elif [[ $# -gt 0 ]]; then
  SELECTED=("$@")
else
  args=()
  for id in "${IDS[@]}"; do
    st=${DEF[$id]^^}; tag="${LABEL[$id]} (~${SIZE[$id]} GB)"
    if is_done "$id"; then st=OFF; tag="$tag [installed]"; fi
    args+=("$id" "$tag" "$st")
  done
  choice=$(whiptail --title "Offline Hub content" --separate-output --checklist \
    "$(free_gb) GB free. Space selects, Enter confirms." 24 80 14 "${args[@]}" 3>&1 1>&2 2>&3) || exit 0
  mapfile -t SELECTED <<< "$choice"
fi

if [[ $LOCAL -eq 0 ]]; then
  need=0
  for id in "${SELECTED[@]}"; do
    [[ -n "$id" && -n "${SIZE[$id]:-}" ]] || continue
    is_done "$id" || need=$(awk "BEGIN{print $need+${SIZE[$id]}}")
  done
  echo "Selected content needs ~${need} GB; $(free_gb) GB free."
  if awk "BEGIN{exit !($need > $(free_gb))}"; then die "Not enough space. Deselect items or point OFFLINE_ROOT at a bigger drive."; fi
fi

FAILED=()
for id in "${SELECTED[@]}"; do
  [[ -n "$id" ]] || continue
  [[ -n "${TYPE[$id]:-}" ]] || { echo "Unknown id: $id"; FAILED+=("$id"); continue; }
  if is_done "$id"; then echo "[skip] $id already installed"; continue; fi
  out="$OFFLINE_ROOT/${FILE[$id]}"; mkdir -p "$(dirname "$out")"
  if [[ $LOCAL -eq 1 ]]; then
    if [[ -s "$out" ]] && { [[ "$out" != *.zim ]] || [[ $(stat -c%s "$out") -ge 1000000 ]]; }; then
      echo "[found]   ${LABEL[$id]}"; echo "$id" >> "$STATE"
    elif [[ "${TYPE[$id]}" == "cmd" ]]; then
      echo "[not built yet] ${LABEL[$id]}  (the Pi builds it: sudo bash install.sh $id)"
    else
      echo "[missing] ${LABEL[$id]}  (expected at $out)"; FAILED+=("$id")
    fi
    continue
  fi
  log "${LABEL[$id]}"
  ok=1
  case "${TYPE[$id]}" in
    http)
      # Download to .part (-c resumes), then rename, so a failed download never leaves a bad file.
      if wget -c -nv --show-progress -O "$out.part" "${SRC[$id]}" && mv "$out.part" "$out"; then
        if [[ "$out" == *.zim && $(stat -c%s "$out") -lt 1000000 ]]; then
          echo "The downloaded file is too small, so the link is probably wrong: ${SRC[$id]}"
          rm -f "$out"; ok=0
        fi
      else
        ok=0
      fi ;;
    cmd)  ( cd "$HERE" && bash -c "${SRC[$id]//\{out\}/$out}" ) || ok=0 ;;
    *)    ok=0 ;;
  esac
  if [[ $ok -eq 1 ]]; then echo "$id" >> "$STATE"; else FAILED+=("$id"); fi
done

# Refresh the Kiwix library and restart the server so new ZIMs appear.
lib="$OFFLINE_ROOT/library.xml"; rm -f "$lib"
for z in "$OFFLINE_ROOT"/zim/*.zim; do
  [[ -e "$z" ]] || continue
  kiwix-manage "$lib" add "$z" >/dev/null || echo "Skipping $z (not a valid ZIM file; delete it)"
done
[[ -f "$lib" ]] || echo '<?xml version="1.0" encoding="UTF-8"?><library version="20110515"/>' > "$lib"
chmod -R a+rX "$OFFLINE_ROOT" 2>/dev/null || true   # exFAT/NTFS drives ignore this
systemctl restart kiwix-serve 2>/dev/null || true

if [[ $LOCAL -eq 1 ]]; then
  if [[ ${#FAILED[@]} -gt 0 ]]; then
    echo; echo "Not found on the drive: ${FAILED[*]}"
    echo "Download those files on your laptop, save them in the drive's hub folder (see Option B in the README), then run: sudo bash install.sh --local"
  fi
  echo; echo "Content check complete."; exit 0
fi
if [[ ${#FAILED[@]} -gt 0 ]]; then
  echo; echo "These failed (rerun to resume): ${FAILED[*]}"; exit 1
fi
echo; echo "Content install complete."
