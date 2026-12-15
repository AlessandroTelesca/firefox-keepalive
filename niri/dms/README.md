# DMS Running Apps without the keepalive window

DankMaterialShell's built-in "Running Apps" bar widget lists every window, including the parked
firefox-keepalive one. This patches only that widget so the parked window is left out. Nothing else
changes: the dock, workspace switcher, alt-tab and auto-hide still see the window, and the widget's own
settings (all workspaces, all monitors, group by app) and menu are untouched.

## How it works

- The keepalive daemon writes the niri window id to `$XDG_RUNTIME_DIR/firefox-keepalive/window-id` only while
  the window is parked. The patched widget reads that file (re-read on file changes and on every niri window
  event) and drops the toplevel with that `niriWindowId`. The match is by id, never by title or app id, so real
  Firefox windows stay visible. No file, or an id that matches nothing, means nothing is hidden.
- `dms run` looks for its config in `~/.config/quickshell/dms` before `/usr/share/quickshell/dms`. The script
  `dms-keepalive-overlay` copies the package's config there and applies the patch (embedded in the script) to
  `Modules/DankBar/Widgets/RunningApps.qml`.
- The drop-in `dms.service.d/keepalive-overlay.conf` runs the script as `ExecStartPre=-` on each DMS start, so the
  copy always matches the installed package, including after updates.
- The script never blocks the bar. It builds in a temporary sibling dir and swaps it in only when the patch
  applied (no fuzz) and the copy differs from the package in exactly that one file. Otherwise it removes the
  overlay, logs a warning (`journalctl --user -u dms -g dms-keepalive-overlay`), and exits 0, so DMS uses the
  stock config. It only replaces or deletes a directory containing its marker file `.dms-keepalive-overlay`;
  an unmarked `~/.config/quickshell/dms` is left alone (and then DMS uses that one).
- `dms ipc` still works: `dms run` records the config path it is using, and `dms ipc` reads it.

## Install

```sh
./install.sh                    # script to ~/.local/bin, drop-in to ~/.config/systemd/user/dms.service.d, daemon-reload
systemctl --user restart dms    # builds the overlay and starts DMS with it
```

Needs `patch`. Check: `systemctl --user cat dms` shows the drop-in, `ls ~/.config/quickshell/dms/.dms-keepalive-overlay`
exists, and `ps -o args= -C qs` shows `qs -p /home/<you>/.config/quickshell/dms`.

## Uninstall

```sh
./install.sh --uninstall        # removes the overlay (if ours), script and drop-in, daemon-reload
systemctl --user restart dms
```

## After a DMS update

Nothing to do: the next DMS start rebuilds the overlay. If the update changes the code around the patched
lines, the patch fails, the overlay is removed and DMS shows the stock widget (with a warning in the journal);
then the patch embedded in `dms-keepalive-overlay` needs updating.

## Testing without touching the live session

The script honours `DMS_OVERLAY_SRC` and `DMS_OVERLAY_DEST`, so it can be run against scratch dirs. To try the
widget itself, run a nested niri under `dbus-run-session` with a private `HOME`, `XDG_CONFIG_HOME` and
`XDG_RUNTIME_DIR`, start `dms run` in it, and write a window id to
`$XDG_RUNTIME_DIR/firefox-keepalive/window-id`.
