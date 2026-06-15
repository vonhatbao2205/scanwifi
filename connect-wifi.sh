#!/usr/bin/env bash
# Kết nối WiFi sau khi crack
# Usage: ./connect-wifi.sh C6-814 111111111 [bssid]
set -euo pipefail

SSID="${1:?SSID}"
PASS="${2:?password}"
BSSID="${3:-}"

nmcli connection delete "$SSID" 2>/dev/null || true

ADD=(connection add type wifi ifname wlan0 con-name "$SSID" ssid "$SSID"
  802-11-wireless-security.key-mgmt wpa-psk
  802-11-wireless-security.psk "$PASS")

[[ -n "$BSSID" ]] && ADD+=(802-11-wireless.bssid "$BSSID")

nmcli "${ADD[@]}"

# đảm bảo secret được ghi (một số NM không lưu lúc add)
nmcli connection modify "$SSID" 802-11-wireless-security.psk "$PASS"

echo "[*] Kết nối $SSID ..."
if nmcli connection up "$SSID"; then
  nmcli -g GENERAL.STATE,IP4.ADDRESS dev show wlan0
  exit 0
fi

echo "[-] Thất bại — xem log:"
journalctl -b -u NetworkManager --no-pager 2>&1 | grep -iE 'psk mismatch|C6-814|'"$SSID" | tail -5
echo ""
echo "    Nếu thấy 'psk mismatch' → pass SAI với AP hiện tại (có thể đã đổi pass)."
echo "    Bắt handshake mới: sudo ./capture-auto.sh '$SSID' 10 && ./crack-rockyou.sh '$SSID'"
exit 1
