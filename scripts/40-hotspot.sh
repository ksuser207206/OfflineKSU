#!/usr/bin/env bash
# Turns wlan0 into the hub's Wi-Fi hotspot with a captive-portal style DNS catch-all.
# Uses NetworkManager (default on Raspberry Pi OS Bookworm).
set -euo pipefail
source "$(dirname "$0")/common.sh"

command -v nmcli >/dev/null || die "NetworkManager not found. Use Raspberry Pi OS Bookworm."
systemctl is-active --quiet NetworkManager || die "NetworkManager is not running."
if [[ -n "$WIFI_PASSWORD" && ${#WIFI_PASSWORD} -lt 8 ]]; then die "WIFI_PASSWORD must be 8+ characters (or empty for an open network)."; fi

log "Configuring hotspot '$SSID'"
command -v raspi-config >/dev/null && raspi-config nonint do_wifi_country "$WIFI_COUNTRY" || true
rfkill unblock wifi || true

# Every DNS lookup from a client resolves to the hub, so any URL lands on the portal.
mkdir -p /etc/NetworkManager/dnsmasq-shared.d
echo "address=/#/$HUB_IP" > /etc/NetworkManager/dnsmasq-shared.d/hub-captive.conf

nmcli con delete hub >/dev/null 2>&1 || true
args=(con add type wifi ifname wlan0 con-name hub ssid "$SSID"
  802-11-wireless.mode ap 802-11-wireless.band bg 802-11-wireless.channel 6
  802-11-wireless.powersave 2
  ipv4.method shared ipv4.addresses "$HUB_IP/24" ipv6.method disabled
  connection.autoconnect yes connection.autoconnect-priority 100)
if [[ -n "$WIFI_PASSWORD" ]]; then args+=(wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$WIFI_PASSWORD"); fi
nmcli "${args[@]}"
nmcli con up hub
log "Hotspot up: SSID '$SSID' at http://$HUB_IP/"
