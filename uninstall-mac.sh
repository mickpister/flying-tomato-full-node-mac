#!/bin/sh
# Uninstalls Flying Tomato Full Node services from macOS Desktop or Mac Server.
# Preserves Application Support data by default unless --purge-data is passed.
set -eu
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PURGE="0"
NETWORK="all"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --purge-data) PURGE="1"; shift ;;
    --network) NETWORK="${2:-all}"; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

UID_NUM="$(id -u)"
NETS="live testnet"
[ "$NETWORK" != "all" ] && NETS="$NETWORK"

for net in $NETS; do
  for kind in node gui; do
    USER_PLIST="${HOME}/Library/LaunchAgents/com.flyingtomato.${kind}.${net}.plist"
    SYS_PLIST="/Library/LaunchDaemons/com.flyingtomato.${kind}.${net}.plist"
    if [ -f "$USER_PLIST" ]; then
      launchctl bootout "gui/${UID_NUM}" "$USER_PLIST" 2>/dev/null || true
      rm -f "$USER_PLIST"
    fi
    if [ -f "$SYS_PLIST" ]; then
      sudo launchctl bootout system "$SYS_PLIST" 2>/dev/null || true
      sudo rm -f "$SYS_PLIST"
    fi
  done
done

rm -rf "/Applications/Flying Tomato Node.app" 2>/dev/null || true
rm -f /opt/homebrew/bin/ft-node-mac /usr/local/bin/ft-node-mac 2>/dev/null || true

if [ -f /Library/LaunchDaemons/com.flyingtomato.pf.plist ]; then
  sudo launchctl bootout system /Library/LaunchDaemons/com.flyingtomato.pf.plist 2>/dev/null || true
  sudo rm -f /Library/LaunchDaemons/com.flyingtomato.pf.plist
fi
if [ -f /etc/pf.anchors/com.flyingtomato.exit ] || [ -f /etc/pf.anchors/com.flyingtomato.exit.nat ]; then
  sudo sh "${SCRIPT_DIR}/mac/ft-exit-mac.sh" --remove || true
fi

if [ "$PURGE" = "1" ]; then
  for net in $NETS; do
    rm -rf "${HOME}/Library/Application Support/FlyingTomato/${net}" "${HOME}/Library/Logs/FlyingTomato/${net}" 2>/dev/null || true
    sudo rm -rf "/Library/Application Support/FlyingTomato/${net}" "/Library/Logs/FlyingTomato/${net}" 2>/dev/null || true
  done
  echo "Removed Flying Tomato macOS services and purged data (${NETWORK})."
else
  echo "Removed Flying Tomato macOS services (${NETWORK}). Data preserved in Application Support."
fi
