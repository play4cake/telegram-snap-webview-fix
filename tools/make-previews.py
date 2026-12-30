#!/usr/bin/env python3
"""EN: Draws docs/*.svg (banner, before/after, how it works, social preview). These are drawings, not screenshots.
  Run: python3 -I tools/make-previews.py && tools/render-images.sh   (needs Chrome/Chromium)
RU: Рисует docs/*.svg (баннер, до и после, как это работает, картинка для соцсетей). Это рисунки, не снимки экрана.
  Запуск: python3 -I tools/make-previews.py && tools/render-images.sh   (нужен Chrome/Chromium)
"""
import os

BG1, BG2, WIN, BAR, LINE = "#0e1a2e", "#16294a", "#17212f", "#1f2c40", "#2c3d57"
FG, DIM, TG, GOOD, BAD, WARN = "#e6edf7", "#7f93b0", "#2aabee", "#5fd38d", "#ff6b7a", "#f0b45a"
FONT = "Ubuntu, 'Ubuntu Sans', 'DejaVu Sans', sans-serif"
MONO = "'Ubuntu Mono', 'DejaVu Sans Mono', monospace"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs")


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;")


def t(x, y, s, size=16, fill=FG, weight=500, anchor="start", family=FONT):
    return f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}">{esc(s)}</text>'


def svg(w, h, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>'
            f'<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{BG1}"/><stop offset="1" stop-color="{BG2}"/></linearGradient></defs>'
            f'<rect width="{w}" height="{h}" fill="url(#bg)"/>{body}</svg>')


def plane(cx, cy, s=1.0, fill=TG):
    """EN: Paper-plane mark (own drawing, not a logo).
    RU: Знак «бумажный самолётик» (свой рисунок, не логотип).
    """
    p = [(-40, -2), (40, -34), (22, 34), (2, 14), (-10, 30), (-12, 8)]
    d = "M" + " L".join(f"{cx + x*s:.1f} {cy + y*s:.1f}" for x, y in p) + "Z"
    return f'<path d="{d}" fill="{fill}"/><path d="M{cx-12*s:.1f} {cy+8*s:.1f} L{cx+40*s:.1f} {cy-34*s:.1f}" stroke="{BG1}" stroke-width="{2.5*s:.1f}" fill="none"/>'


def window(x, y, w, h, title, body, ok):
    g = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="12" fill="{WIN}" stroke="{GOOD if ok else BAD}" stroke-width="2"/>'
    g += f'<path d="M{x} {y+40} V{y+12} a12 12 0 0 1 12 -12 H{x+w-12} a12 12 0 0 1 12 12 V{y+40}Z" fill="{BAR}"/>'
    for i, c in enumerate((BAD, WARN, GOOD)):
        g += f'<circle cx="{x+22+i*20}" cy="{y+20}" r="6" fill="{c}"/>'
    g += t(x + w / 2, y + 26, title, 14, DIM, 500, "middle")
    return g + body


def banner(w=1280, h=320):
    b = plane(150, h / 2, 2.2)
    b += t(280, 150, "telegram-snap-webview-fix", 54, FG, 700)
    b += t(282, 200, "Mini Apps in the snap Telegram, working again", 26, DIM, 500)
    b += t(282, 248, "Ubuntu · snap telegram-desktop · no sudo · one command to undo", 19, TG, 500)
    return svg(w, h, b)


def social():
    b = plane(640, 190, 3.2)
    b += t(640, 340, "telegram-snap-webview-fix", 62, FG, 700, "middle")
    b += t(640, 400, "“Could not initialize WebView” in the snap Telegram — fixed", 26, DIM, 500, "middle")
    b += t(640, 470, "install.sh · rollback.sh · no sudo · MIT", 22, TG, 500, "middle")
    return svg(1280, 640, b)


def before_after():
    W, H = 1280, 520
    b = t(640, 50, "The same Mini App, before and after", 28, FG, 700, "middle")
    # before · до
    bd = t(320, 250, "Could not initialize WebView", 24, BAD, 600, "middle") + t(320, 290, "Inter-process communication failure", 16, DIM, 500, "middle")
    b += window(60, 90, 520, 330, "Mini App", bd, False)
    b += t(320, 455, "Before", 20, BAD, 700, "middle") + t(320, 482, "GTK 4 WebKit is loaded into a GTK 3 process", 15, DIM, 500, "middle")
    # after · после
    ad = f'<rect x="720" y="150" width="440" height="40" rx="8" fill="{BAR}"/>' + t(740, 176, "Bot menu", 16, FG, 600)
    for i, s in enumerate(("Wallet", "Games", "Stickers", "Support")):
        ad += f'<rect x="720" y="{205+i*50}" width="440" height="40" rx="8" fill="{BAR}"/>' + t(740, 231 + i * 50, s, 16, FG, 500)
        ad += f'<circle cx="1136" cy="{225+i*50}" r="6" fill="{TG}"/>'
    b += window(700, 90, 480, 330, "Mini App", ad, True)
    b += t(940, 455, "After", 20, GOOD, 700, "middle") + t(940, 482, "falls back to WebKitGTK 4.1 (GTK 3), as intended", 15, DIM, 500, "middle")
    b += f'<path d="M595 255 h90" stroke="{TG}" stroke-width="4"/><path d="M675 243 l14 12 l-14 12" stroke="{TG}" stroke-width="4" fill="none"/>'
    return svg(W, H, b)


def how():
    W, H = 1280, 470
    b = t(640, 48, "How the fix works", 28, FG, 700, "middle")
    b += t(70, 100, "WebView helper looks for WebKit in this order:", 17, DIM, 500)

    def box(x, y, w, title, sub, col, mark):
        g = f'<rect x="{x}" y="{y}" width="{w}" height="104" rx="12" fill="{WIN}" stroke="{col}" stroke-width="2"/>'
        g += t(x + 20, y + 40, title, 20, FG, 600, family=MONO) + t(x + 20, y + 72, sub, 15, DIM, 500)
        g += t(x + w - 22, y + 40, mark, 24, col, 700, "end")
        return g
    b += box(70, 130, 380, "libwebkitgtk-6.0", "GTK 4 · tried first", BAD, "✗")
    b += box(450 + 40, 130, 340, "libwebkit2gtk-4.1", "GTK 3 · the one we want", GOOD, "✓")
    b += box(450 + 40 + 340 + 40, 130, 320, "libwebkit2gtk-4.0", "GTK 3 · last resort", DIM, "·")
    b += f'<path d="M450 182 h40" stroke="{DIM}" stroke-width="3"/><path d="M830 182 h40" stroke="{DIM}" stroke-width="3"/>'
    b += t(70, 290, "Without the fix", 20, BAD, 700) + t(70, 320, "the first library loads, GTK 4 meets GTK 3 in one process, the helper dies.", 17, FG, 500)
    b += t(70, 372, "With the fix", 20, GOOD, 700)
    b += t(70, 402, "a stub with that name sits first in LD_LIBRARY_PATH; it needs a library that does not exist, so dlopen() fails", 17, FG, 500)
    b += t(70, 430, "and the helper moves on to libwebkit2gtk-4.1.", 17, FG, 500)
    return svg(W, H, b)


os.makedirs(OUT, exist_ok=True)
for name, content in (("banner", banner()), ("social-preview", social()), ("preview-before-after", before_after()), ("preview-how", how())):
    with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
        f.write(content)
    print("wrote", name + ".svg")
