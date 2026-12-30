#!/usr/bin/env bash
# EN: Telegram (snap): fixes Mini Apps that show "Could not initialize WebView". See README.md.
#
#   Everything lands in your home folder, no sudo needed:
#     1) builds a stub libwebkitgtk-6.0.so.4 (needs gcc) -> ~/snap/telegram-desktop/common/webkit6-block/
#     2) the launcher                                       -> ~/.local/bin/telegram-snap-webview-fix
#     3) a copy of the snap's .desktop file with Exec= on the launcher -> ~/.local/share/applications/
#     4) if Telegram autostart is on, moves it to the launcher
#
#   Usage:  bash install.sh           install
#           bash install.sh --check   show the current state, change nothing
#   Undo:   bash rollback.sh
# RU: Telegram (snap): исправляет Mini Apps, которые показывают "Could not initialize WebView". См. README.md.
#
#   Всё ставится в вашу домашнюю папку, sudo не нужен:
#     1) собирает заглушку libwebkitgtk-6.0.so.4 (нужен gcc) -> ~/snap/telegram-desktop/common/webkit6-block/
#     2) запускающий скрипт                                   -> ~/.local/bin/telegram-snap-webview-fix
#     3) копия файла .desktop из snap, где Exec= ведёт на этот скрипт -> ~/.local/share/applications/
#     4) если автозапуск Telegram включён, переводит его на этот скрипт
#
#   Запуск:  bash install.sh           установить
#            bash install.sh --check   показать текущее состояние, ничего не менять
#   Откат:   bash rollback.sh
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID -ne 0 ]] || { echo "Run as your own user, not root" >&2; exit 1; }
[[ -n ${HOME:-} && $HOME != / && -d $HOME ]] || { echo "HOME is not set to a real directory" >&2; exit 1; }
umask 022

APP=telegram-desktop_telegram-desktop.desktop
SYS_DESKTOP=${SNAP_DESKTOP_FILE:-/var/lib/snapd/desktop/applications/$APP}
STUB_DIR="$HOME/snap/telegram-desktop/common/webkit6-block"
STUB="$STUB_DIR/libwebkitgtk-6.0.so.4"
WRAPPER="$HOME/.local/bin/telegram-snap-webview-fix"
USER_DESKTOP="$HOME/.local/share/applications/$APP"
SNAP_AUTOSTART="$HOME/snap/telegram-desktop/current/.config/autostart/$APP"
USER_AUTOSTART="$HOME/.config/autostart/telegram-snap-webview-fix.desktop"

# EN: the stub must NOT load: that is the whole trick
# RU: заглушка НЕ должна загружаться: в этом весь приём
stub_fails_to_load() {
  python3 -I -c "import ctypes,sys
try: ctypes.CDLL(sys.argv[1])
except OSError: sys.exit(0)
sys.exit(1)" "$1"
}

if [[ ${1:-} == --check ]]; then
  rc=0
  ok()  { echo "  ok    $*"; }
  bad() { echo "  FAIL  $*"; rc=1; }
  snap list telegram-desktop 2>/dev/null | awk 'NR==2{print "  snap  telegram-desktop " $2 " (rev " $3 ")"}'
  [[ -f $STUB ]] && { stub_fails_to_load "$STUB" && ok "stub is in place and does not load" || bad "stub loads, the fix will not work"; } || bad "stub missing: $STUB"
  [[ -x $WRAPPER ]] && ok "launcher: $WRAPPER" || bad "launcher missing"
  grep -q "^Exec=$WRAPPER" "$USER_DESKTOP" 2>/dev/null && ok "menu entry uses the launcher" || bad "menu entry does not use the launcher"
  [[ -f $SYS_DESKTOP ]] && ! grep -q '^Exec=/snap/bin/telegram-desktop -- %U$' "$SYS_DESKTOP" \
    && echo "  note  Exec= line of the snap's .desktop file changed; install.sh may need an update"
  exit $rc
fi

snap list telegram-desktop >/dev/null 2>&1 || { echo "snap telegram-desktop is not installed: sudo snap install telegram-desktop" >&2; exit 1; }
[[ -r $SYS_DESKTOP ]] || { echo "No $SYS_DESKTOP - start Telegram once and run this again" >&2; exit 1; }
command -v gcc >/dev/null || { echo "gcc is needed to build the stub: sudo apt install build-essential" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is needed for the self-check" >&2; exit 1; }

echo "==> stub -> $STUB_DIR"
mkdir -p "$STUB_DIR"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
echo 'void webkit6_missing(void) {}' > "$tmp/missing.c"
gcc -shared -fPIC -o "$tmp/libwebkit6-block-missing.so" "$tmp/missing.c"
gcc -shared -fPIC -o "$tmp/libwebkitgtk-6.0.so.4" stub.c \
    -Wl,-soname,libwebkitgtk-6.0.so.4 -Wl,--no-as-needed -L"$tmp" -lwebkit6-block-missing
install -m 755 "$tmp/libwebkitgtk-6.0.so.4" "$STUB"
install -m 644 stub.c "$STUB_DIR/stub.c"
stub_fails_to_load "$STUB" || { echo "ERROR: the stub loaded, the fix cannot work" >&2; exit 1; }
echo "    built from stub.c; self-check: dlopen fails, as it should"

echo "==> launcher -> $WRAPPER"
mkdir -p "$(dirname "$WRAPPER")"
install -m 755 telegram-snap-webview-fix "$WRAPPER"

echo "==> menu entry -> $USER_DESKTOP"
mkdir -p "$(dirname "$USER_DESKTOP")"
{ echo "# Copy of the snap's launcher that starts Telegram through $WRAPPER (WebView fix)."
  echo '# Undo: delete this file, the system entry takes over again.'
  W=$(printf '%s' "$WRAPPER" | sed -e 's/[\\&|]/\\&/g')
  sed -e "s|^Exec=/snap/bin/telegram-desktop -- %U\$|Exec=$W -- %U|" "$SYS_DESKTOP"; } > "$USER_DESKTOP"
grep -q "^Exec=$WRAPPER" "$USER_DESKTOP" || { rm -f "$USER_DESKTOP"; echo "ERROR: the Exec= line in $SYS_DESKTOP is different; edit the menu entry by hand" >&2; exit 1; }
if command -v update-desktop-database >/dev/null; then update-desktop-database "$HOME/.local/share/applications" || true; fi

# EN: The autostart switch inside Telegram goes through snap userd and never sees the launcher.
# RU: Переключатель автозапуска внутри Telegram работает через snap userd и о нашем скрипте не знает.
if [[ -e $SNAP_AUTOSTART ]]; then
  echo "==> autostart is on in Telegram, moving it to the launcher"
  mkdir -p "$(dirname "$USER_AUTOSTART")"
  { echo '# Telegram autostart through the WebView-fix launcher (replaces the snap autostart).'
    W=$(printf '%s' "$WRAPPER" | sed -e 's/[\\&|]/\\&/g')
    sed -e "s|^Exec=.*|Exec=$W -autostart|" "$SNAP_AUTOSTART"; } > "$USER_AUTOSTART"
  rm -f "$SNAP_AUTOSTART"
  echo "    the switch in Telegram settings will show off now; that is expected"
fi

echo
echo "Done. Quit Telegram from the tray menu (Quit, not the window cross), start it from the menu, open any Mini App."
echo "Check without clicking:  bash install.sh --check"
echo "                         journalctl --user --since '-2min' | grep 'GTK 2/3'   # must print nothing"
