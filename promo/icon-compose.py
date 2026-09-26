#!/usr/bin/env python3
"""Скриншот сцены из Studio → иконка игры 1024×1024 (+512) со стикерами.

    python3 promo/icon-compose.py <screenshot> <x:y:w:h квадрата> [out_dir]

Квадрат режется из скриншота, чуть поднимается насыщенность и резкость,
сверху кладутся плоские 2D-стикеры в стиле HUD (ценник над семечком, «!!»
над догоняющим) — как у топовых иконок: настоящий рендер игры + пара
наклеек поверх. Текст рисует Chrome headless (у ffmpeg нет drawtext).
Стикеры и их места — таблица STICKERS ниже, координаты в долях квадрата.
"""
import os, subprocess, sys, tempfile, time

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SIZE = 1024

# (html, left, top, ширина в долях; поворот в градусах)
STICKERS = [
    ("<div class='tag'><div class='val'>$1,207,800</div><div class='rar'>LEGENDARY</div></div>", 0.05, 0.02, 0.44, -4),
    ("<div class='bang'>!!</div>", 0.80, 0.30, 0.18, 8),
]

CSS = """
* { margin: 0; padding: 0; }
html, body { width: %(s)dpx; height: %(s)dpx; background: transparent; overflow: hidden;
  font-family: "Arial Black", Arial, sans-serif; }
.st { position: absolute; text-align: center; }
.val { color: #fff; font-size: 74px; line-height: 1; letter-spacing: -1px;
  -webkit-text-stroke: 8px #000; paint-order: stroke fill; }
.rar { color: #ffd23a; font-size: 62px; line-height: 1.05; text-transform: uppercase;
  -webkit-text-stroke: 8px #000; paint-order: stroke fill; letter-spacing: 2px; }
.bang { color: #ff2a2a; font-size: 190px; line-height: 0.9;
  -webkit-text-stroke: 12px #fff; paint-order: stroke fill;
  filter: drop-shadow(0 0 0 #000) drop-shadow(6px 8px 0 rgba(0,0,0,.55)); }
"""


def render(html_body, out_png):
    page = os.path.join(tempfile.gettempdir(), "icon_page.html")
    with open(page, "w") as f:
        f.write("<!doctype html><html><head><meta charset='utf-8'><style>%s</style></head><body>%s</body></html>"
                % (CSS % {"s": SIZE}, html_body))
    if os.path.exists(out_png):
        os.remove(out_png)
    proc = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                             "--user-data-dir=" + tempfile.mkdtemp(prefix="icon_chrome_"),
                             "--force-device-scale-factor=1", "--default-background-color=00000000",
                             "--window-size=%d,%d" % (SIZE, SIZE), "--screenshot=" + out_png, "file://" + page],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    deadline, size = time.time() + 40, -1
    while time.time() < deadline and proc.poll() is None:
        if os.path.exists(out_png):
            now = os.path.getsize(out_png)
            if now > 0 and now == size:
                break
            size = now
        time.sleep(0.5)
    if proc.poll() is None:
        proc.kill(); proc.wait()
    if not os.path.exists(out_png):
        raise RuntimeError("Chrome не отдал " + out_png)


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    src, rect = sys.argv[1], sys.argv[2]
    out_dir = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(__file__), "out")
    x, y, w, h = map(int, rect.split(":"))
    work = tempfile.mkdtemp(prefix="icon_")

    body = ""
    for html, left, top, width, rot in STICKERS:
        body += ("<div class='st' style='left:%dpx;top:%dpx;width:%dpx;transform:rotate(%ddeg)'>%s</div>"
                 % (left * SIZE, top * SIZE, width * SIZE, rot, html))
    overlay = os.path.join(work, "overlay.png")
    render(body, overlay)

    out1024 = os.path.join(out_dir, "icon_1024.png")
    out512 = os.path.join(out_dir, "icon_512.png")
    fc = ("[0:v]crop=%d:%d:%d:%d,scale=%d:%d:flags=lanczos,"
          "eq=saturation=1.18:contrast=1.06,unsharp=5:5:0.6,format=rgba[base];"
          "[base][1:v]overlay=0:0,format=rgb24[out]" % (w, h, x, y, SIZE, SIZE))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-i", overlay,
                    "-filter_complex", fc, "-map", "[out]", "-frames:v", "1", out1024], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", out1024, "-vf", "scale=512:512:flags=lanczos",
                    "-frames:v", "1", out512], check=True)
    print("ok", out1024, out512)


if __name__ == "__main__":
    main()
