/* EN: Stub for libwebkitgtk-6.0.so.4, used by the snap telegram-desktop WebView fix.
 *
 *   install.sh links this file against a library that does not exist, so dlopen() on the
 *   stub always fails. Telegram then skips WebKitGTK 6 (GTK 4) and falls back to
 *   libwebkit2gtk-4.1 (GTK 3), which matches the GTK 3 binary. The function below only
 *   gives the object something to export.
 * RU: Заглушка libwebkitgtk-6.0.so.4 для исправления WebView в snap telegram-desktop.
 *
 *   install.sh связывает этот файл с библиотекой, которой нет, поэтому dlopen() для
 *   заглушки всегда завершается ошибкой. Тогда Telegram пропускает WebKitGTK 6 (GTK 4) и берёт
 *   libwebkit2gtk-4.1 (GTK 3), которая подходит к программе на GTK 3. Функция ниже нужна
 *   только для того, чтобы объекту было что экспортировать.
 */
void webkit6_block_stub(void) {}
