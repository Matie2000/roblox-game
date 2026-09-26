#!/usr/bin/env python3
"""Обложка и иконка в «нарисованном» стиле из кадров Studio + Adobe (26 сентября 2026).

    python3 promo/adobe-compose.py <папка с материалами> <папка вывода>

В папке с материалами (всё, кроме ink.png, делает Adobe через коннектор):
  grow_vec.png  — векторизация чистого кадра GROW (image_vectorize → SVG → Chrome)
  ink.png       — контурные линии того же кадра (ffmpeg edgedetect, негатив)
  run_vec_t.svg — векторизованная вырезка героя из кадра RUN (image_remove_background
                  → image_vectorize; первый контур — белая подложка на весь холст — вырезан)
Собирает Chrome (как thumb-compose.py): лучи от кроны, надписи, иконка с лучами
и обводкой-наклейкой. Стили надписей берутся из thumb-compose.py.
"""
import importlib.util, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("tc", os.path.join(HERE, "thumb-compose.py"))
tc = importlib.util.module_from_spec(spec); spec.loader.exec_module(tc)

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)


def shot(html, path, w, h):
    page = os.path.join(src, "_page.html")
    with open(page, "w") as f:
        f.write("<!doctype html><html><head><meta charset='utf-8'><style>%s</style></head><body>%s</body></html>"
                % (tc.CSS % {"w": w, "h": h}, html))
    if os.path.exists(path):
        os.remove(path)
    import tempfile, time
    proc = subprocess.Popen([tc.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                             "--allow-file-access-from-files",
                             "--user-data-dir=" + tempfile.mkdtemp(prefix="adobe_chrome_"),
                             "--force-device-scale-factor=1", "--window-size=%d,%d" % (w, h),
                             "--virtual-time-budget=4000", "--screenshot=" + path, "file://" + page],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    deadline, size = time.time() + 240, -1
    while time.time() < deadline and proc.poll() is None:
        if os.path.exists(path):
            now = os.path.getsize(path)
            if now > 0 and now == size:
                break
            size = now
        time.sleep(0.5)
    if proc.poll() is None:
        proc.kill(); proc.wait()


# ОБЛОЖКА: векторизация + линии (умножение) + лучи от кроны (экран) + надписи
rays = ("<div style='position:absolute;left:760px;top:330px;width:3200px;height:3200px;margin:-1600px 0 0 -1600px;"
        "background:repeating-conic-gradient(from 0deg,rgba(255,250,200,.55) 0deg 5deg,rgba(255,250,200,0) 5deg 15deg);"
        "-webkit-mask:radial-gradient(circle,#000 0%,rgba(0,0,0,.6) 18%,transparent 45%);"
        "mix-blend-mode:screen;opacity:.55'></div>")
stick = ""
for html, left, top, width, rot in tc.LAYOUTS["grow"]:
    stick += ("<div class='st' style='left:%dpx;top:%dpx;width:%dpx;transform:rotate(%ddeg)'>%s</div>"
              % (left * 1920, top * 1080, width * 1920, rot, html))
thumb = ("<div style='position:absolute;inset:0;overflow:hidden;background:#000'>"
         "<img src='grow_vec.png' style='position:absolute;left:0;top:0;width:1920px;height:1080px'>"
         "<img src='ink.png' style='position:absolute;left:0;top:0;width:1920px;height:1080px;mix-blend-mode:multiply;opacity:.55'>"
         + rays +
         "<div style='position:absolute;inset:0;box-shadow:inset 0 0 220px rgba(40,20,0,.35)'></div>"
         + stick + "</div>")
shot(thumb, os.path.join(out, "thumb_adobe_1920.png"), 1920, 1080)

# ИКОНКА 1024: солнечные лучи, герой-вырезка с белой и чёрной обводкой, искры
S = 1.2                       # масштаб вырезки: герой 750 → 900
X0, Y0 = -748, -116           # сдвиг холста 1920×1080 вырезки
outline = " ".join("drop-shadow(%dpx %dpx 0 #fff)" % (dx, dy) for dx, dy in
                   [(9, 0), (-9, 0), (0, 9), (0, -9), (6, 6), (-6, 6), (6, -6), (-6, -6)])
outline += " " + " ".join("drop-shadow(%dpx %dpx 0 #111)" % (dx, dy) for dx, dy in
                          [(4, 0), (-4, 0), (0, 4), (0, -4)])
stars = "".join("<div style='position:absolute;left:%dpx;top:%dpx;font-size:%dpx;color:%s;"
                "-webkit-text-stroke:4px #000;paint-order:stroke fill;transform:rotate(%ddeg)'>✦</div>"
                % (x, y, s, c, r) for x, y, s, c, r in
                [(70, 90, 110, "#fff", 10), (820, 120, 90, "#ffe24a", -12), (880, 520, 70, "#fff", 8),
                 (60, 640, 80, "#ffe24a", -6), (180, 860, 60, "#fff", 14)])
icon = ("<div style='position:absolute;inset:0;overflow:hidden;"
        "background:radial-gradient(circle at 52% 42%,#fffbd0 0%,#ffe35a 22%,#8fe05a 55%,#1f9a45 100%)'>"
        "<div style='position:absolute;left:532px;top:430px;width:2400px;height:2400px;margin:-1200px 0 0 -1200px;"
        "background:repeating-conic-gradient(from 3deg,rgba(255,255,255,.34) 0deg 7deg,rgba(255,255,255,0) 7deg 18deg)'></div>"
        + stars +
        "<div style='position:absolute;inset:0;filter:@OUTLINE@'>"
        "<div style='position:absolute;inset:0;clip-path:polygon(190px 0,1024px 0,1024px 1024px,292px 1024px,292px 560px,250px 560px,250px 330px,190px 330px)'>"
        "<img src='run_vec_t.svg' style='position:absolute;left:@X@px;top:@Y@px;width:@W@px;height:@H@px'>"
        "</div></div>"
        "<div style='position:absolute;inset:0;box-shadow:inset 0 0 120px rgba(0,60,20,.45)'></div>"
        "</div>")
icon = (icon.replace("@OUTLINE@", outline).replace("@X@", str(X0)).replace("@Y@", str(Y0))
        .replace("@W@", str(int(1920 * S))).replace("@H@", str(int(1080 * S))))
shot(icon, os.path.join(out, "icon_adobe_1024.png"), 1024, 1024)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(out, "icon_adobe_1024.png"),
                "-vf", "scale=512:512:flags=lanczos", os.path.join(out, "icon_adobe_512.png")], check=True)
print("ok")
