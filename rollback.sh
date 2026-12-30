#!/usr/bin/env bash
# EN: Removes everything install.sh added. The snap itself is not touched.
#   Usage:  bash rollback.sh
# RU: Удаляет всё, что добавил install.sh. Сам snap не трогается.
#   Запуск: bash rollback.sh
set -euo pipefail
[[ $EUID -ne 0 ]] || { echo "Run as your own user, not root" >&2; exit 1; }

[[ -n ${HOME:-} && $HOME != / && -d $HOME ]] || { echo "HOME is not set to a real directory" >&2; exit 1; }

USER_AUTOSTART="$HOME/.config/autostart/telegram-snap-webview-fix.desktop"
USER_DESKTOP="$HOME/.local/share/applications/telegram-desktop_telegram-desktop.desktop"
# EN: Remove the menu entry only if install.sh wrote it (marker line); never a file the user made.
# RU: Пункт меню удаляется, только если его записал install.sh (строка-метка); файл пользователя не удаляется никогда.
if [[ -f $USER_DESKTOP ]]; then
  if grep -q '^# Copy of the snap.s launcher that starts Telegram through' "$USER_DESKTOP"; then
    rm -fv "$USER_DESKTOP"
  else
    echo "Kept $USER_DESKTOP: it was not created by install.sh" >&2
  fi
fi
rm -fv "$HOME/.local/bin/telegram-snap-webview-fix"
rm -rfv -- "$HOME/snap/telegram-desktop/common/webkit6-block"
if [[ -e $USER_AUTOSTART ]]; then
  rm -fv "$USER_AUTOSTART"
  echo "Autostart went through the launcher; turn it on again in Telegram: Settings -> Advanced -> Launch at system startup."
fi
if command -v update-desktop-database >/dev/null; then update-desktop-database "$HOME/.local/share/applications" || true; fi
echo "Done. Restart Telegram; Mini Apps show the WebView error again, as before the fix."
