#!/usr/bin/env python3
"""Облёт карты и витрины из Studio → вертикальный ролик 1080×1920 под TikTok.

    python3 promo/tiktok-map.py "<запись.mp4>" [out.mp4]

Тот же приём, что promo/tiktok-video.py (полоса записи сверху, размытый
фон, подписи по времени, текст — Chrome headless в PNG), плюс три вещи
под запись ИЗ STUDIO, а не из игры: из кадра вырезается один вьюпорт
(CROP — без панели инструментов и командной строки), кубик «Back»
в правом верхнем углу вьюпорта затирается delogo по соседним пикселям
(CUBE), а в конце на END_SECONDS вклеивается скриншот страницы игры
(END_IMAGE) с последней подписью — владелец: «и в конце видео вставь
скрин этот, на протяжении секунды».

Раскладка: полоса записи на SCENE_Y (ниже, чем в первом ролике: кадр
2:1 низкий, у верхнего края под ним зияло полэкрана фона), подписи
над нижней третью — в безопасной зоне TikTok (кнопки справа, подпись
снизу). Звук записи выбрасывается — голос кладётся в TikTok/CapCut.
Тайминги CAPTIONS сняты с контактного листа записи 20 сентября 2026
(база 0–4.5, локации 4.5–28.4, витрина с 28.4): новую запись — сверять.
"""
import os, subprocess, sys, tempfile, time, html

# ---- подписи: (с, по, заголовок, подстрочник). "|" — перенос строки. ----------
# Времена — по ИСХОДНОЙ записи; ускорение SPEED пересчитывает их само.
CAPTIONS = [
    ( 0.0,  4.5, "I MADE A ROBLOX|GAME SOLO",       "1 month of work · no team"),
    ( 4.5, 17.5, "THE MAP:|10 ZONES",               "meadow → jungle → ocean → volcano…"),
    (17.5, 28.4, "…THEN SPACE|& SKY ISLANDS",       "zones 9 and 10 — the deepest ones"),
    (28.4, 33.0, "EVERY PLANT|IN THE GAME",          "91 plants · one stand per zone"),
    (33.0, 37.5, "8 SEEDS PER ZONE",                 "common → rare → epic → legendary"),
    (37.5, 42.0, "+12 SECRET PLANTS",                "hatch from eggs · rarer than legendary"),
    (42.0, 99.0, "6 MUTATIONS|5 BURROW SIZES",       "shadow + colossal = x150 money"),
]
# Ускоренные куски записи: (с, по, во сколько раз). Облёт локаций (от ворот
# базы до склейки на витрину) идёт вдвое быстрее — владелец: «ускорь момент,
# где я летел по зонам»; база и витрина в своём темпе.
SPEED = [(5.0, 28.4, 2.0)]
END_CAPTION = ("OUT NOW ON ROBLOX", "search «Get a Seed» · code WELCOME")

W, H = 1080, 1920
CROP = (4, 243, 2204, 1086)          # вьюпорт Studio в записи 2214×1440: x, y, w, h
CUBE = (2056, 42, 116, 124)          # кубик «Back» в осях вырезанного вьюпорта
SCENE_X, SCENE_Y, SCENE_W = 25, 440, 1030
SCENE_Y_END = 300                    # скрин страницы выше (он 3:2): подпись под ним не накрывается
RADIUS = 22
HEAD_BOTTOM, SUB_TOP = 1240, 1272    # заголовок растёт вверх от, подстрочник — вниз от
END_IMAGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "in", "game-page.png")
END_SECONDS = 1.0
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

CSS = """
* { margin: 0; padding: 0; }
html, body { width: %dpx; height: %dpx; background: transparent; overflow: hidden;
  font-family: "Arial Black", Arial, sans-serif; }
.head { position: absolute; left: 40px; right: 40px; bottom: %dpx; text-align: center;
  color: #fff; font-size: 92px; line-height: 1.0; text-transform: uppercase;
  -webkit-text-stroke: 9px #000; paint-order: stroke fill; letter-spacing: 1px; }
.sub  { position: absolute; left: 40px; right: 40px; top: %dpx; text-align: center;
  color: #f6d24a; font-size: 46px; line-height: 1.15;
  -webkit-text-stroke: 6px #000; paint-order: stroke fill; }
e { -webkit-text-stroke: 0; font-family: "Apple Color Emoji"; }
.frame { position: absolute; left: %dpx; top: %dpx; width: %dpx; height: %dpx;
  border-radius: %dpx; box-shadow: 0 0 0 3px rgba(0,0,0,.85), 0 18px 40px rgba(0,0,0,.45); }
.mask { position: absolute; left: 0; top: 0; width: %dpx; height: %dpx;
  background: #fff; border-radius: %dpx; }
"""


def render(html_body, out_png, scene_h, width=W, height=H, scene_y=None):
    page = os.path.join(tempfile.gettempdir(), "tt_map_page.html")
    with open(page, "w") as f:
        f.write("<!doctype html><html><head><meta charset='utf-8'><style>%s</style></head><body>%s</body></html>"
                % (CSS % (W, H, H - HEAD_BOTTOM, SUB_TOP, SCENE_X, scene_y or SCENE_Y, SCENE_W, scene_h, RADIUS,
                          SCENE_W, scene_h, RADIUS), html_body))
    # Chrome headless снимок пишет, а сам не выходит — ждём файл и убиваем.
    if os.path.exists(out_png):
        os.remove(out_png)
    proc = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                             "--user-data-dir=" + tempfile.mkdtemp(prefix="tt_chrome_"),
                             "--force-device-scale-factor=1", "--default-background-color=00000000",
                             "--window-size=%d,%d" % (width, height), "--screenshot=" + out_png,
                             "file://" + page], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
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


def caption_html(head, sub):
    h = html.escape(head, quote=False).replace("|", "<br>").replace("&lt;e&gt;", "<e>").replace("&lt;/e&gt;", "</e>")
    s = html.escape(sub, quote=False)
    return "<div class='head'>%s</div><div class='sub'>%s</div>" % (h, s)


def tmap(t):
    """Время исходной записи → время ролика с учётом SPEED."""
    out, cur = 0.0, 0.0
    for a, b, k in sorted(SPEED):
        if t <= a:
            break
        out += a - cur
        out += (min(t, b) - a) / k
        cur = b
        if t <= b:
            return out
    return out + (t - cur)


def speed_chain(dur):
    """Фильтры: split по кускам, setpts на каждом, concat обратно — один
    источник, конечные куски, виснуть нечему (в отличие от concat с картинками)."""
    cuts = []
    pos = 0.0
    for a, b, k in sorted(SPEED):
        if a > pos:
            cuts.append((pos, a, 1.0))
        cuts.append((a, min(b, dur), k))
        pos = b
    if pos < dur:
        cuts.append((pos, dur, 1.0))
    names = "".join("[s%d]" % i for i in range(len(cuts)))
    fc = "split=%d%s" % (len(cuts), names)
    for i, (a, b, k) in enumerate(cuts):
        fc += ";[s%d]trim=%.3f:%.3f,setpts=(PTS-STARTPTS)/%.4f[p%d]" % (i, a, b, k, i)
    fc += ";" + "".join("[p%d]" % i for i in range(len(cuts))) + "concat=n=%d:v=1:a=0" % len(cuts)
    return fc


def probe(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=width,height:format=duration", "-of", "csv=p=0", path],
                         check=True, capture_output=True, text=True).stdout.split()
    w, h = map(int, out[0].split(",")[:2])
    dur = float(out[-1].split(",")[-1]) if len(out) > 1 and out[-1] != "N/A" else 0.0
    return w, h, dur


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "tiktok_map.mp4")
    _, _, dur = probe(src)
    cx, cy, cw, ch = CROP
    scene_h = int(round(SCENE_W * ch / cw)) // 2 * 2
    ew, eh, _ = probe(END_IMAGE)
    end_h = int(round(SCENE_W * eh / ew)) // 2 * 2

    work = tempfile.mkdtemp(prefix="ttm_")
    render("<div class='mask'></div>", os.path.join(work, "mask.png"), scene_h, SCENE_W, scene_h)
    render("<div class='frame'></div>", os.path.join(work, "frame.png"), scene_h)
    render("<div class='mask'></div>", os.path.join(work, "mask_end.png"), end_h, SCENE_W, end_h)
    render("<div class='frame'></div>", os.path.join(work, "frame_end.png"), end_h, scene_y=SCENE_Y_END)
    render(caption_html(*END_CAPTION), os.path.join(work, "cap_end.png"), end_h)
    layers = []
    out_dur = tmap(dur)
    for i, (t0, t1, head, sub) in enumerate(CAPTIONS):
        png = os.path.join(work, "cap%02d.png" % i)
        render(caption_html(head, sub), png, scene_h)
        layers.append((tmap(t0), tmap(min(t1, dur)), png))
        print("caption", i, "%.2f–%.2f →" % layers[-1][:2], png)

    # Три прогона ffmpeg, а не один граф с concat: пока идёт запись, concat
    # не читает второй сегмент, очередь кадров зацикленного скрина
    # переполняется, и ffmpeg встаёт намертво (0 % CPU, файл не растёт) —
    # и на 47 секундах, и на трёхсекундной пробе. Каждый прогон конечен.
    def still(path, seconds):
        return ["-loop", "1", "-t", "%.3f" % seconds, "-i", path]

    # 1. запись: вьюпорт → полоса, фон, рамка, подписи по времени
    inputs = ["-i", src]
    inputs += still(os.path.join(work, "mask.png"), dur + 1)
    inputs += still(os.path.join(work, "frame.png"), dur + 1)
    for _, _, png in layers:
        inputs += still(png, dur + 1)
    first_cap = 3
    dx, dy, dw, dh = CUBE
    fc = ("[0:v]fps=30,crop=%d:%d:%d:%d,delogo=x=%d:y=%d:w=%d:h=%d,%s,split[a][b];"
          "[a]scale=%d:%d:force_original_aspect_ratio=increase,crop=%d:%d,gblur=sigma=28,"
          "eq=brightness=-0.24:saturation=0.8,format=rgba[bg];"
          "[b]scale=%d:%d[fgs];[1:v]alphaextract[m];[fgs][m]alphamerge[fga];"
          "[bg][fga]overlay=%d:%d[v0];[v0][2:v]overlay=0:0[v1]"
          % (cw, ch, cx, cy, dx, dy, dw, dh, speed_chain(dur), W, H, W, H, SCENE_W, scene_h, SCENE_X, SCENE_Y))
    last = "v1"
    for i, (t0, t1, _) in enumerate(layers):
        nxt = "c%d" % i
        fc += ";[%s][%d:v]overlay=0:0:enable='between(t,%.2f,%.2f)'[%s]" % (last, first_cap + i, t0, t1, nxt)
        last = nxt
    fc += ";[%s]format=yuv420p[out]" % last
    main_mp4 = os.path.join(work, "main.mp4")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-stats"] + inputs + [
        "-filter_complex", fc, "-map", "[out]", "-an", "-t", "%.3f" % out_dur,
        "-c:v", "libx264", "-preset", "medium", "-crf", "19", main_mp4], check=True)
    print("main", main_mp4)

    # 2. концовка: скрин страницы игры тем же приёмом — размытый он же фоном,
    # сам он полосой со скруглёнными углами, подпись под ним
    end_mp4 = os.path.join(work, "end.mp4")
    einputs = still(END_IMAGE, END_SECONDS + 1) + still(os.path.join(work, "mask_end.png"), END_SECONDS + 1) \
        + still(os.path.join(work, "frame_end.png"), END_SECONDS + 1) + still(os.path.join(work, "cap_end.png"), END_SECONDS + 1)
    efc = ("[0:v]fps=30,split[ea][eb];"
           "[ea]scale=%d:%d:force_original_aspect_ratio=increase,crop=%d:%d,gblur=sigma=28,"
           "eq=brightness=-0.24:saturation=0.8,format=rgba[ebg];"
           "[eb]scale=%d:%d[efgs];[1:v]alphaextract[em];[efgs][em]alphamerge[efga];"
           "[ebg][efga]overlay=%d:%d[e0];[e0][2:v]overlay=0:0[e1];[e1][3:v]overlay=0:0,format=yuv420p[out]"
           % (W, H, W, H, SCENE_W, end_h, SCENE_X, SCENE_Y_END))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error"] + einputs + [
        "-filter_complex", efc, "-map", "[out]", "-an", "-t", "%.3f" % END_SECONDS,
        "-c:v", "libx264", "-preset", "medium", "-crf", "19", end_mp4], check=True)
    print("end", end_mp4)

    # 3. склейка двух конечных файлов
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", main_mp4, "-i", end_mp4,
                    "-filter_complex", "[0:v][1:v]concat=n=2:v=1:a=0,format=yuv420p[out]",
                    "-map", "[out]", "-an", "-c:v", "libx264", "-preset", "medium", "-crf", "19",
                    "-movflags", "+faststart", out], check=True)
    print("ok", out)


if __name__ == "__main__":
    main()
