#!/bin/sh
# Install the DMS overlay script and its systemd drop-in. Does not restart DMS:
# the overlay is built on the next DMS start (or run dms-keepalive-overlay yourself first).
# Uninstall: ./install.sh --uninstall
set -eu
cd "$(dirname "$0")"

DROPIN="$HOME/.config/systemd/user/dms.service.d/keepalive-overlay.conf"
BIN="$HOME/.local/bin/dms-keepalive-overlay"

if [ "${1:-}" = "--uninstall" ]; then
    [ -x "$BIN" ] && "$BIN" --remove
    rm -f "$DROPIN" "$BIN"
    rmdir "$HOME/.config/systemd/user/dms.service.d" 2>/dev/null || true
    systemctl --user daemon-reload
    echo "Uninstalled. Restart DMS to go back to the stock Running Apps widget: systemctl --user restart dms"
    exit 0
fi

command -v patch >/dev/null || { echo "patch is required" >&2; exit 1; }

install -Dm755 dms-keepalive-overlay "$BIN"
install -Dm644 keepalive-overlay.conf "$DROPIN"
systemctl --user daemon-reload
echo "Installed. Apply with: systemctl --user restart dms"
