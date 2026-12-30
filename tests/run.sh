#!/usr/bin/env bash
# EN: Runs install.sh / rollback.sh in a throw-away HOME with a fake snap. Needs gcc and python3.
# RU: Запускает install.sh / rollback.sh во временном HOME с поддельным snap. Нужны gcc и python3.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export HOME="$T/home" PATH="$ROOT/tests/stubs:$PATH"
mkdir -p "$HOME" "$T/sys"
export SNAP_DESKTOP_FILE="$T/sys/telegram-desktop_telegram-desktop.desktop"
cat > "$SNAP_DESKTOP_FILE" <<'D'
[Desktop Entry]
Name=Telegram Desktop
Exec=/snap/bin/telegram-desktop -- %U
Actions=Quit;

[Desktop Action Quit]
Name=Quit Telegram
Exec=/snap/bin/telegram-desktop -quit
D
mkdir -p "$HOME/snap/telegram-desktop/current/.config/autostart"
printf '[Desktop Entry]\nName=Telegram Desktop\nExec=/snap/bin/telegram-desktop -autostart\n' \
  > "$HOME/snap/telegram-desktop/current/.config/autostart/telegram-desktop_telegram-desktop.desktop"

fail=0
t() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

out=$(bash install.sh 2>&1) || { echo "$out"; echo "FAIL install.sh exited with an error"; exit 1; }
# EN: used inside the quoted checks below, ShellCheck does not see it
# RU: используется внутри проверок в кавычках ниже, ShellCheck этого не видит
# shellcheck disable=SC2034
STUB="$HOME/snap/telegram-desktop/common/webkit6-block/libwebkitgtk-6.0.so.4"
D="$HOME/.local/share/applications/telegram-desktop_telegram-desktop.desktop"
t "stub is built"                      '[ -x "$STUB" ]'
t "stub is a shared object"            'file -L "$STUB" | grep -q "shared object"'
t "stub does not load (dlopen fails)"  '! python3 -I -c "import ctypes,sys; ctypes.CDLL(sys.argv[1])" "$STUB" 2>/dev/null'
t "launcher installed"                 '[ -x "$HOME/.local/bin/telegram-snap-webview-fix" ]'
t "menu entry Exec= is the launcher"   'grep -q "^Exec=$HOME/.local/bin/telegram-snap-webview-fix -- %U$" "$D"'
t "Quit action left untouched"         'grep -q "^Exec=/snap/bin/telegram-desktop -quit$" "$D"'
t "autostart moved to the launcher"    'grep -q "^Exec=$HOME/.local/bin/telegram-snap-webview-fix -autostart$" "$HOME/.config/autostart/telegram-snap-webview-fix.desktop" && [ ! -e "$HOME/snap/telegram-desktop/current/.config/autostart/telegram-desktop_telegram-desktop.desktop" ]'
t "--check passes after install"       'bash install.sh --check >/dev/null'
t "second install is harmless"         'bash install.sh >/dev/null 2>&1'

bash rollback.sh >/dev/null
t "rollback removes the stub folder"   '[ ! -e "$HOME/snap/telegram-desktop/common/webkit6-block" ]'
t "rollback removes launcher + entry"  '[ ! -e "$HOME/.local/bin/telegram-snap-webview-fix" ] && [ ! -e "$D" ]'
t "rollback removes moved autostart"   '[ ! -e "$HOME/.config/autostart/telegram-snap-webview-fix.desktop" ]'
t "--check fails after rollback"       '! bash install.sh --check >/dev/null'
t "refuses an unknown Exec= line"      'printf "[Desktop Entry]\nExec=/snap/bin/telegram-desktop %%U\n" > "$SNAP_DESKTOP_FILE"; ! bash install.sh >/dev/null 2>&1 && [ ! -e "$D" ]'

# --- hardening · защита от ошибок ---
printf '[Desktop Entry]\nName=Telegram Desktop\nExec=/snap/bin/telegram-desktop -- %%U\n' > "$SNAP_DESKTOP_FILE"
t "rollback keeps a foreign menu entry" 'mkdir -p "$(dirname "$D")"; printf "[Desktop Entry]\nName=mine\n" > "$D"; bash rollback.sh >/dev/null 2>&1; grep -q "^Name=mine$" "$D"'
rm -f "$D"
t "empty HOME is refused (install)"    '! env HOME= bash install.sh >/dev/null 2>&1'
t "empty HOME is refused (rollback)"   '! env HOME= bash rollback.sh >/dev/null 2>&1'
t "root-like HOME=/ is refused"        '! env HOME=/ bash install.sh >/dev/null 2>&1'
t "installed files are not group/world-writable" 'bash install.sh >/dev/null 2>&1; [ -z "$(find "$HOME/.local/bin" "$HOME/snap/telegram-desktop/common/webkit6-block" "$HOME/.local/share/applications" -perm /022 -type f)" ]'
bash rollback.sh >/dev/null 2>&1
# EN: a HOME with sed-special characters must not break the generated Exec= line
# RU: HOME со спецсимволами sed не должен портить созданную строку Exec=
SPH="$T/h&me|x"; mkdir -p "$SPH"
t "HOME with & and | gives a correct Exec=" 'HOME="$SPH" bash install.sh >/dev/null 2>&1 && grep -qF "Exec=$SPH/.local/bin/telegram-snap-webview-fix -- %U" "$SPH/.local/share/applications/telegram-desktop_telegram-desktop.desktop"'
HOME="$SPH" bash rollback.sh >/dev/null 2>&1
exit $fail
