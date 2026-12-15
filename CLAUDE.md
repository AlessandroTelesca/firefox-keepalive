# Firefox Keepalive

GNOME Shell extension `firefox-keepalive@alessandrot`. See README.md for what it does.

## Install

```sh
gnome-extensions pack --force . && gnome-extensions install --force firefox-keepalive@alessandrot.shell-extension.zip
```

## Reload in the running session (`gext-reload`)

The user doesn't log out to try a change. After installing, load the installed version into the running shell:

```sh
gext-reload firefox-keepalive@alessandrot
```

- About the script:
  - `gext-reload` is the user's own script, at `~/.local/bin/gext-reload`. Its source is in `~/GIT/gext-reload`.
  - It copies the *installed* extension to `$XDG_RUNTIME_DIR/gext-reload/<timestamp>/<uuid>`. The shell caches code by
    path, so a new path loads fresh code.
  - In the copy it renames every `GObject.registerClass` class and `GTypeName`, so they don't clash with the
    registered ones.
  - The helper extension `gext-reload@alessandrot` then swaps the running extension for the copy over D-Bus.
  - Without the helper, it prints a Looking Glass line for the user to run instead (Super+R, `lg`, paste into the
    Evaluator).
- It loads what is installed, not this checkout, so always install first.
- Check:
  - `gnome-extensions info firefox-keepalive@alessandrot` shows State: ACTIVE.
  - `journalctl --user -b --since -1min -g "JS ERROR|firefox-keepalive"` shows no errors.
- Risks:
  - A reload runs the code in the live session. Anything `disable()` doesn't undo is left behind, such as patched
    functions or signal handlers.
  - A Clutter layout error aborts the shell, which logs the user out.
  - To recover:
    - Find the cause: `journalctl -b -g "Clutter-ERROR|ClutterBoxLayout|JS ERROR"`.
    - Then `gnome-extensions disable firefox-keepalive@alessandrot` and `gsettings set org.gnome.shell disable-user-extensions false`.
- The copy is gone after logout, and the next login loads the installed version.
- The user's full notes: `~/Dokumente/Obsidian/LinuxDocs/Customizations/15-Load-New-GNOME-Extension-Without-Relogin.md`.

## niri port (`niri/`)

Bash daemon `niri/firefox-keepalive-niri` plus systemd user unit `niri/firefox-keepalive.service`. No Python in this repo.

- Install or update: `niri/install.sh` (script to `~/.local/bin`, unit to `~/.config/systemd/user`, enable, restart).
- Check: `systemctl --user status firefox-keepalive`, `journalctl --user -u firefox-keepalive`. With the user's own Firefox running, the expected state is active and idle (waiting for it to exit). Never close the user's Firefox to test.
- The keepalive window is parked on workspace `minimized`. Contract with the dms-niri-minimize plugin: `$XDG_RUNTIME_DIR/firefox-keepalive/window-id` holds the niri window id only while parked (written before the move, removed on close/unpark/exit). `pid` and `last-window-id` in the same dir are for re-adoption.
- Env overrides (for testing with a harmless stand-in; run the script directly, not the service):
  - `FIREFOX_KEEPALIVE_CMD`: launch command, split on whitespace.
  - `FIREFOX_KEEPALIVE_PROC`: process name for "is Firefox running" (`pgrep -x`).
  - `FIREFOX_KEEPALIVE_WORKSPACE`, `FIREFOX_KEEPALIVE_DELAY`, `FIREFOX_KEEPALIVE_MIN_LIFETIME`, `FIREFOX_KEEPALIVE_SETTLE` (seconds after a launch-time park during which the parking workspace is left again if something re-focuses the window; default 10, 0 disables).
  - Example: `FIREFOX_KEEPALIVE_PROC=zenity FIREFOX_KEEPALIVE_DELAY=1 FIREFOX_KEEPALIVE_CMD="systemd-run --user --scope --quiet --collect zenity --info" niri/firefox-keepalive-niri`. Stop it with `kill -TERM <its pid>` (not `pgrep -f`, the coproc subshell matches too), and kill the stand-in by pid.
- Unpark: a workspace index resolves on the window's own monitor, so across monitors it uses `move-window-to-monitor` to the focused output; on the same monitor it uses the focused workspace's name or index.
