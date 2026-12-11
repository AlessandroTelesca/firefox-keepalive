#!/bin/sh
# Install the niri keepalive daemon as a systemd user service and start it.
set -eu
cd "$(dirname "$0")"

command -v jq >/dev/null || { echo "jq is required" >&2; exit 1; }
command -v niri >/dev/null || { echo "niri is required" >&2; exit 1; }

install -Dm755 firefox-keepalive-niri "$HOME/.local/bin/firefox-keepalive-niri"
install -Dm644 firefox-keepalive.service "$HOME/.config/systemd/user/firefox-keepalive.service"
systemctl --user daemon-reload
systemctl --user enable firefox-keepalive.service
# restart so a reinstall picks up the new script
systemctl --user restart firefox-keepalive.service
systemctl --user --no-pager status firefox-keepalive.service || true
