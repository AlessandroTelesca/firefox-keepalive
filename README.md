# Firefox Keepalive

Keeps Firefox running in the background so clicking it in the dock opens a window instantly instead of waiting for Firefox to start. Two versions: a GNOME Shell extension and a niri daemon.

- When Firefox isn't running, it starts `firefox --private-window about:blank` (in its own systemd scope) and hides that window. Windows you open afterwards are normal.
- If Firefox quits, it is started again a few seconds later. If it exits before ever opening a window, it stops relaunching rather than looping.
- Turning it off makes the hidden window visible again; Firefox keeps running and is picked up again when it is turned back on.

Both look for the distro-packaged Firefox (`org.mozilla.firefox.desktop`, launched as `firefox`); the Flatpak and Snap builds are not supported.

## GNOME

The window is minimized and left out of the dock, the overview and Alt+Tab.

Limit: hiding the window relies on GNOME Shell and Dash to Dock reading `skip_taskbar` from JS, so a Shell update can break it.

Install:

```sh
gnome-extensions pack --force . && gnome-extensions install --force firefox-keepalive@alessandrot.shell-extension.zip
```

then log out and in, and `gnome-extensions enable firefox-keepalive@alessandrot`.

GNOME Shell 50.

## niri

`niri/firefox-keepalive-niri` is a bash daemon (`niri msg` + `jq`) run as the systemd user service `firefox-keepalive`. It does not start under GNOME (`ConditionEnvironment=NIRI_SOCKET`).

niri has no minimize, so the keepalive window is parked on the named workspace `minimized` (override with `FIREFOX_KEEPALIVE_WORKSPACE`). Define that workspace in the niri config:

```kdl
workspace "minimized"
```

Limits:

- niri's own Alt+Tab / recent-windows still lists the window.
- The window lives on the `minimized` workspace. To keep it out of the [dms-niri-minimize](https://github.com/AlessandroTelesca/dms-niri-minimize) bar widget, the plugin must skip it: the daemon writes the window's niri id to `$XDG_RUNTIME_DIR/firefox-keepalive/window-id` while it is parked, and the plugin reads that file.
- If Firefox is already running when the service starts, the daemon waits until it exits, then starts the keepalive.

Install (copies the script to `~/.local/bin`, the unit to `~/.config/systemd/user`, enables and starts it):

```sh
niri/install.sh
```

Check: `systemctl --user status firefox-keepalive`, `journalctl --user -u firefox-keepalive`.

Stop: `systemctl --user stop firefox-keepalive` moves the window back to the focused workspace; Firefox keeps running and is picked up again on the next start.

Uninstall:

```sh
systemctl --user disable --now firefox-keepalive
rm ~/.local/bin/firefox-keepalive-niri ~/.config/systemd/user/firefox-keepalive.service
systemctl --user daemon-reload
```

License: GPL-2.0-or-later, see `LICENSE`.
