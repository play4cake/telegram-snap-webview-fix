# Security policy

## What this project touches

`install.sh` runs as your own user (it refuses root) and writes only inside your home folder:

- `~/snap/telegram-desktop/common/webkit6-block/` (the stub library and its source)
- `~/.local/bin/telegram-snap-webview-fix` (the launcher)
- `~/.local/share/applications/telegram-desktop_telegram-desktop.desktop` (menu entry)
- `~/.config/autostart/telegram-snap-webview-fix.desktop` (only if autostart was on)

It needs no `sudo`, downloads nothing and opens no network connection. The stub is compiled
locally from `stub.c` (7 lines), so there is no prebuilt binary to trust. `rollback.sh` removes
exactly these files, and keeps a menu entry it did not create.

The stub is loaded only inside the Telegram snap sandbox, through `LD_LIBRARY_PATH` set by the
launcher. Its directory is writable by your user only; anyone who can write there can already
run code as you.

## Reporting a vulnerability

Please use GitHub's private reporting: **Security → Report a vulnerability** on this repository.
Do not open a public issue for security problems. You can expect a first answer within a week.

## Supported versions

Only the latest release.
