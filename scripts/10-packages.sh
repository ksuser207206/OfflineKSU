#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

log "Installing system packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y nginx kiwix-tools wget curl git whiptail ca-certificates \
  network-manager dnsmasq-base nodejs npm

if ! command -v pmtiles >/dev/null; then
  log "Installing pmtiles CLI"
  case "$(uname -m)" in
    aarch64) pat="Linux_arm64" ;;
    armv7l|armv6l) pat="Linux_armv6" ;;
    x86_64) pat="Linux_x86_64" ;;
    *) die "Unsupported CPU: $(uname -m)" ;;
  esac
  url=$(curl -fsSL https://api.github.com/repos/protomaps/go-pmtiles/releases/latest \
    | grep -o "\"browser_download_url\": *\"[^\"]*${pat}[^\"]*\.tar\.gz\"" | head -1 | cut -d'"' -f4)
  [[ -n "$url" ]] || die "Could not find a pmtiles release for $pat"
  curl -fsSL "$url" | tar -xz -C /usr/local/bin pmtiles
  chmod +x /usr/local/bin/pmtiles
fi
pmtiles version || true
