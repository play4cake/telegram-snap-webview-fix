/* Stub for libwebkitgtk-6.0.so.4, used by the snap telegram-desktop WebView fix.
 *
 * install.sh links this file against a library that does not exist, so dlopen() on the
 * stub always fails. Telegram then skips WebKitGTK 6 (GTK 4) and falls back to
 * libwebkit2gtk-4.1 (GTK 3), which matches the GTK 3 binary. The function below only
 * gives the object something to export. */
void webkit6_block_stub(void) {}
