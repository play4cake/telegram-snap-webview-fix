<p align="center"><img src="docs/banner.png" alt="telegram-snap-webview-fix" width="100%"></p>

<p align="center">
  <a href="https://github.com/play4cake/telegram-snap-webview-fix/releases"><img src="https://img.shields.io/github/v/release/play4cake/telegram-snap-webview-fix?style=flat-square&amp;color=7cc4ff&amp;labelColor=1a2740" alt="Release"></a>
  <a href="https://github.com/play4cake/telegram-snap-webview-fix/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/play4cake/telegram-snap-webview-fix/ci.yml?branch=main&amp;label=CI&amp;style=flat-square&amp;labelColor=1a2740" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/play4cake/telegram-snap-webview-fix?style=flat-square&amp;color=8fa6c8&amp;labelColor=1a2740" alt="License: MIT"></a>
  <img src="docs/badges/ubuntu.svg" alt="Ubuntu 26.04">
  <img src="docs/badges/snap.svg" alt="snap telegram-desktop">
  <img src="docs/badges/bash.svg" alt="bash 5+">
  <img src="docs/badges/no-sudo.svg" alt="Home folder only, no sudo">
  <img src="docs/badges/undo.svg" alt="One command to undo">
</p>

<p align="center"><a href="#english">🇬🇧 English</a> · <a href="#russian">🇷🇺 Русский</a></p>

<a id="contents"></a>

## 📖 Contents · Содержание

| 🇬🇧 English | 🇷🇺 Русский |
| --- | --- |
| [🛠️ telegram-snap-webview-fix](#english) | [🛠️ telegram-snap-webview-fix](#russian) |
| [🔎 Symptoms](#en-symptoms) | [🔎 Признаки](#ru-symptoms) |
| [🧠 Cause](#en-cause) | [🧠 Причина](#ru-cause) |
| [🚀 Install](#en-install) | [🚀 Установка](#ru-install) |
| [✅ Check](#en-check) | [✅ Проверка](#ru-check) |
| [↩️ Undo](#en-undo) | [↩️ Откат](#ru-undo) |
| [⚠️ Limits](#en-limits) | [⚠️ Ограничения](#ru-limits) |
| [🔒 Safety](#en-safety) | [🔒 Безопасность](#ru-safety) |
| [📄 License](#en-license) | [📄 Лицензия](#ru-license) |

<a id="english"></a>

# 🛠️ telegram-snap-webview-fix

Mini Apps (bots, wallets, games) in the **snap** build of Telegram Desktop open an empty window that says **Could not initialize WebView**. This repo fixes it without Flatpak and without changing the snap: one script, home folder only, no sudo.

<p align="center"><img src="docs/preview-before-after.png" alt="Before and after (drawing)" width="100%"></p>

<a id="en-symptoms"></a>
## 🔎 Symptoms

- a Mini App opens a blank window with **Could not initialize WebView**
- in Telegram's log (`~/snap/telegram-desktop/current/.local/share/TelegramDesktop/log.txt`): `WebView Error: Inter-process communication failure`
- in the journal (`journalctl --user | grep 'GTK 2/3'`): `GTK 2/3 symbols detected. Using GTK 2/3 and GTK 4 in the same process is not supported`

Found on Ubuntu 26.04 with snap `telegram-desktop` 7.4.6 (base `core26`, runtime `gnome-core26`). Still working after the update to 7.5.2.

<a id="en-cause"></a>
## 🧠 Cause

1. The snap binary is linked with **GTK 3** (`readelf -d /snap/telegram-desktop/current/usr/bin/telegram-desktop | grep gtk`).
2. A Mini App is shown by a helper process, the **same binary** started with `-webviewhelper`, so GTK 3 is already loaded in it.
3. The helper looks for WebKit in this order: `libwebkitgtk-6.0.so.4` (GTK 4) → `libwebkit2gtk-4.1.so.0` (GTK 3) → `libwebkit2gtk-4.0.so.37`. The `gnome-core26` runtime has both the GTK 4 and the GTK 3 WebKit, so the first one wins and the process dies in `gtk_init`.

Snap permissions, CPU rendering, XWayland and `GTK_MODULES=` do **not** help: it breaks while libraries load, before any drawing.

<p align="center"><img src="docs/preview-how.png" alt="How the fix works" width="100%"></p>

**The fix:** put a broken `libwebkitgtk-6.0.so.4` in front. It depends on a library that does not exist, so `dlopen()` fails and Telegram falls back to `libwebkit2gtk-4.1`, which is already inside the snap.

Two details:
- snap-confine is setuid and **drops** an outer `LD_LIBRARY_PATH`, so the launcher sets it inside the sandbox with `snap run --shell`.
- Inside the snap `$HOME` is `~/snap/telegram-desktop/<rev>`, so the stub lives in `~/snap/telegram-desktop/common`, which survives snap updates.

<p align="center"><img src="docs/fix-in-detail.png" alt="The whole path: menu entry, launcher, snap run --shell, library path, telegram-desktop, the webview helper, the search for WebKit; without the fix an empty window, with the fix libwebkit2gtk-4.1 and a working Mini App" width="100%"></p>

<a id="en-install"></a>
## 🚀 Install

```sh
git clone https://github.com/play4cake/telegram-snap-webview-fix.git
cd telegram-snap-webview-fix
bash install.sh
```

Needs `gcc` (`sudo apt install build-essential`) and `python3`. The script:

| Step | Where |
|---|---|
| builds the stub from `stub.c`, checks that it does **not** load | `~/snap/telegram-desktop/common/webkit6-block/` |
| installs the launcher | `~/.local/bin/telegram-snap-webview-fix` |
| copies the snap's menu entry with `Exec=` on the launcher (same file name, so it overrides the system one; `tg://` links go through it too) | `~/.local/share/applications/` |
| moves Telegram's autostart onto the launcher, if it was on | `~/.config/autostart/` |

Then quit Telegram from the tray menu (**Quit**, not the window cross) and start it from the menu.

<a id="en-check"></a>
## ✅ Check

```sh
bash install.sh --check
journalctl --user --since '-5min' | grep 'GTK 2/3'
pgrep -af 'webkit2gtk-4.1/WebKit'
```

- `install.sh --check` tells you if the stub, the launcher and the menu entry are in place. It changes nothing.
- `journalctl` must print nothing.
- `pgrep` shows the WebKit processes while a Mini App is open.

Then open any Mini App.

<p align="center"><img src="docs/terminal-install.svg" alt="Terminal (drawing): install.sh builds the stub, installs the launcher and the menu entry, moves the autostart; --check reports three times ok; no GTK 2/3 errors in the journal" width="90%"><br><sub>The home folder is shortened to <code>~</code>, the snap revision is an example</sub></p>

<a id="en-undo"></a>
## ↩️ Undo

```sh
bash rollback.sh
```

Removes everything `install.sh` added. The snap itself is never touched.

<p align="center"><img src="docs/terminal-rollback.svg" alt="Terminal (drawing): rollback.sh lists the removed files; --check then reports FAIL for the stub, the launcher and the menu entry" width="90%"></p>

<a id="en-limits"></a>
## ⚠️ Limits

- It works only when Telegram is started **from the menu or the launcher**. The `telegram-desktop` command in a terminal starts it without the fix.
- If the error comes back after a snap update, check: the order of libraries in Telegram's `lib_webview`, whether `webkit2gtk-4.1` is still in the runtime (`ls /snap/telegram-desktop/current/gnome-platform/usr/lib/x86_64-linux-gnu | grep webkit`), and whether the `Exec=` line of the system menu entry changed (`install.sh` stops and says so).
- If Telegram is ever built without GTK 3 or loads WebKit in a better order, the fix is not needed: `bash rollback.sh`.
- Alternative: the Flatpak `org.telegram.desktop` from Flathub (another build, another session folder).
- The images in `docs/` are drawings, not screenshots.

<a id="en-safety"></a>
## 🔒 Safety

- The scripts refuse to run as root and write only inside your home folder. No network access, no downloads, no prebuilt binaries: the stub is compiled on your machine from the 3 lines in `stub.c`.
- `tools/audit.sh` scans for keys, tokens, e-mail addresses, IPs and home paths and runs in CI on every change.
- `rollback.sh` removes only what `install.sh` created and keeps a menu entry it did not write. Both scripts refuse an empty or `/` home folder, and installed files are never group- or world-writable.
- Details and private vulnerability reporting: [SECURITY.md](SECURITY.md).
- **Please read a script before you run it.** They are short.

<a id="en-license"></a>
## 📄 License

[MIT](LICENSE).

<a id="russian"></a>

# 🛠️ telegram-snap-webview-fix

Mini App (боты, кошельки, игры) в **snap**-версии Telegram Desktop открывают пустое окно с надписью **Could not initialize WebView**. Репозиторий чинит это без Flatpak и без изменения snap: один скрипт, только домашняя папка, без sudo.

<p align="center"><img src="docs/preview-before-after.png" alt="До и после (рисунок)" width="100%"></p>

<a id="ru-symptoms"></a>
## 🔎 Признаки

- Mini App открывается пустым окном с **Could not initialize WebView**
- в логе Telegram (`~/snap/telegram-desktop/current/.local/share/TelegramDesktop/log.txt`): `WebView Error: Inter-process communication failure`
- в журнале (`journalctl --user | grep 'GTK 2/3'`): `GTK 2/3 symbols detected. Using GTK 2/3 and GTK 4 in the same process is not supported`

Найдено на Ubuntu 26.04 со snap `telegram-desktop` 7.4.6 (база `core26`, рантайм `gnome-core26`). Продолжает работать после обновления до 7.5.2.

<a id="ru-cause"></a>
## 🧠 Причина

1. Бинарник snap слинкован с **GTK 3** (`readelf -d /snap/telegram-desktop/current/usr/bin/telegram-desktop | grep gtk`).
2. Mini App показывает процесс-помощник. Это **тот же бинарник** с ключом `-webviewhelper`, поэтому GTK 3 в нём уже загружен.
3. Помощник ищет WebKit по порядку: `libwebkitgtk-6.0.so.4` (GTK 4) → `libwebkit2gtk-4.1.so.0` (GTK 3) → `libwebkit2gtk-4.0.so.37`. В рантайме `gnome-core26` есть WebKit и для GTK 4, и для GTK 3, поэтому берётся первая библиотека, и процесс падает в `gtk_init`.

Права snap, рендер через CPU, XWayland и `GTK_MODULES=` **не помогают**: падение происходит при загрузке библиотек, до любой отрисовки.

<p align="center"><img src="docs/preview-how.png" alt="Как работает фикс" width="100%"></p>

**Решение:** подставить впереди «сломанную» `libwebkitgtk-6.0.so.4`. Она зависит от несуществующей библиотеки, `dlopen()` падает, и Telegram переходит на `libwebkit2gtk-4.1`, которая уже есть внутри snap.

Две тонкости:
- snap-confine работает как setuid и **выбрасывает** внешний `LD_LIBRARY_PATH`, поэтому обёртка задаёт его внутри песочницы через `snap run --shell`.
- Внутри snap `$HOME` указывает на `~/snap/telegram-desktop/<ревизия>`, поэтому заглушка лежит в `~/snap/telegram-desktop/common`: путь не меняется при обновлениях.

<p align="center"><img src="docs/fix-in-detail.png" alt="Весь путь: ярлык, обёртка, snap run --shell, путь к библиотекам, telegram-desktop, помощник webview, поиск WebKit; без фикса — пустое окно, с фиксом — libwebkit2gtk-4.1 и рабочий Mini App" width="100%"></p>

<a id="ru-install"></a>
## 🚀 Установка

```sh
git clone https://github.com/play4cake/telegram-snap-webview-fix.git
cd telegram-snap-webview-fix
bash install.sh
```

Нужны `gcc` (`sudo apt install build-essential`) и `python3`. Скрипт:

| Шаг | Куда |
|---|---|
| собирает заглушку из `stub.c` и проверяет, что она **не** загружается | `~/snap/telegram-desktop/common/webkit6-block/` |
| ставит обёртку запуска | `~/.local/bin/telegram-snap-webview-fix` |
| копирует ярлык snap с `Exec=` на обёртку (имя файла то же, поэтому он перекрывает системный; ссылки `tg://` тоже идут через него) | `~/.local/share/applications/` |
| переносит автозапуск Telegram на обёртку, если он был включён | `~/.config/autostart/` |

Затем закройте Telegram через меню в трее (**Выход**, а не крестик окна) и запустите из меню приложений.

<a id="ru-check"></a>
## ✅ Проверка

```sh
bash install.sh --check
journalctl --user --since '-5min' | grep 'GTK 2/3'
pgrep -af 'webkit2gtk-4.1/WebKit'
```

- `install.sh --check` скажет, на месте ли заглушка, обёртка и ярлык. Он ничего не меняет.
- `journalctl` не должен ничего вывести.
- `pgrep` показывает процессы WebKit, пока открыт Mini App.

Потом откройте любой Mini App.

<p align="center"><img src="docs/terminal-install.svg" alt="Терминал (рисунок): install.sh собирает заглушку, ставит обёртку и ярлык, переносит автозапуск; --check три раза отвечает ok; в журнале нет ошибок GTK 2/3" width="90%"><br><sub>Домашняя папка сокращена до <code>~</code>, ревизия snap взята для примера</sub></p>

<a id="ru-undo"></a>
## ↩️ Откат

```sh
bash rollback.sh
```

Убирает всё, что добавил `install.sh`. Сам snap не затрагивается.

<p align="center"><img src="docs/terminal-rollback.svg" alt="Терминал (рисунок): rollback.sh перечисляет удалённые файлы; --check после этого пишет FAIL про заглушку, обёртку и ярлык" width="90%"></p>

<a id="ru-limits"></a>
## ⚠️ Ограничения

- Работает, только если Telegram запущен **из меню или через обёртку**. Команда `telegram-desktop` в терминале запускает без фикса.
- Если после обновления snap ошибка вернулась, проверьте: порядок библиотек в `lib_webview` Telegram, есть ли ещё `webkit2gtk-4.1` в рантайме (`ls /snap/telegram-desktop/current/gnome-platform/usr/lib/x86_64-linux-gnu | grep webkit`) и не изменилась ли строка `Exec=` в системном ярлыке (`install.sh` остановится и скажет об этом).
- Если Telegram соберут без GTK 3 или исправят порядок загрузки, фикс не нужен: `bash rollback.sh`.
- Альтернатива: Flatpak `org.telegram.desktop` с Flathub (другая сборка и другая папка сессии).
- Картинки в `docs/` нарисованы, это не скриншоты.

<a id="ru-safety"></a>
## 🔒 Безопасность

- Скрипты отказываются работать от root и пишут только в домашнюю папку. Без сети, без загрузок, без готовых бинарников: заглушка собирается у вас из 3 строк в `stub.c`.
- `tools/audit.sh` ищет ключи, токены, e-mail, IP и домашние пути и запускается в CI при каждом изменении.
- `rollback.sh` удаляет только то, что создал `install.sh`, и не трогает чужой файл меню. Оба скрипта отказываются работать с пустым или `/` домашним каталогом, установленные файлы не доступны на запись группе и остальным.
- Подробности и приватное сообщение об уязвимости: [SECURITY.md](SECURITY.md).
- **Прочитайте скрипт перед запуском.** Они короткие.

<a id="ru-license"></a>
## 📄 Лицензия

[MIT](LICENSE).
