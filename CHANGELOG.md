# Changelog

## Unreleased

- README: a detailed scheme of the fix, terminal pictures of install, check and undo, local badges. No code changes.
- README: no comments inside code blocks, the explanations are under them. Documentation only.

## 1.0.0 — 2026-12-16

First public version. The fix has run on Ubuntu 26.04 (GNOME, Wayland, NVIDIA) since 2026-11-25 and survived snap updates 7.4.6 → 7.5.2.

- `install.sh` — builds the stub from `stub.c` (needs gcc), installs the launcher and the menu entry, moves Telegram autostart onto the launcher; `--check` shows the state and changes nothing.
- `rollback.sh` — removes everything `install.sh` added.
- No prebuilt binary in the repo: the stub is always built on your machine.
- Tests in a throw-away `$HOME` with a fake `snap`, secrets audit (`tools/audit.sh`), CI.
- Hardening: `rollback.sh` keeps a menu entry it did not create; empty or `/` HOME refused; paths with `&` or `|` handled in generated `.desktop` files; `umask 022`; SECURITY.md, Dependabot for Actions, issue template.
