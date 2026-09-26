#!/usr/bin/env python3
"""Запись экрана → вертикальный ролик 1080×1920 под TikTok.

    python3 promo/tiktok-video.py "<in.mov>" [out.mp4]

Раскладка как у promo/tiktok.sh: сама запись — полосой сверху со скруглёнными
углами, под ней размытый и притемнённый тот же кадр фоном, ниже — подписи,
которые сменяются по времени (CAPTIONS: начало, конец, заголовок, подстрочник).

Текст рисует Chrome headless в PNG со слоем прозрачности — у ffmpeg из Homebrew
9.x нет drawtext (сборка без freetype), а PIL/ImageMagick в системе нет.
Звук записи выбрасывается: микрофон Cmd+Shift+5 пишет тишину (−59 dB), голос
кладётся поверх уже в TikTok или CapCut.
"""
import os, subprocess, sys, tempfile, time, html

# ---- подписи: (с, по, заголовок, подстрочник). "|" — перенос строки. ----------
CAPTIONS = [
    ( 0.0,  4.0, "I MADE A ROBLOX|GAME SOLO",        "here's how it works"),
    ( 4.0,  8.0, "DIG UP SEEDS",                      "out in the wild"),
    ( 8.0, 12.5, "THE BEACON =|HOW RARE IT IS",       "what grows out of it is a mystery"),
    (12.5, 17.0, "NOW RUN HOME",                      "sprouts in your hands = you're done"),
    (17.0, 21.5, "MADE IT HOME?|IT'S YOURS",          "the seed's in your bag"),
    (21.5, 26.0, "PLANT IT",                          "it makes money while you sleep"),
    (26.0, 30.0, "OR JUST STEAL <e>👀</e>",           "from your neighbor's garden"),
    (30.0, 34.0, "BIKES, TRAILS|& GEAR",              "get faster, dig deeper"),
    (34.0, 99.0, "RATE IT 1–10 <e>👇</e>",            "free seed with code REDDIT"),
]

W, H = 1080, 1920
SCENE_X, SCENE_Y, SCENE_W = 25, 150, 1030          # полоса записи: x, y, ширина
RADIUS = 22                                         # скругление углов полосы
HEAD_BOTTOM, SUB_TOP = 1330, 1362                   # заголовок растёт вверх от, подстрочник — вниз от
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


def render(html_body, out_png, width=W, height=H):
    page = os.path.join(tempfile.gettempdir(), "tt_page.html")
    with open(page, "w") as f:
        f.write("<!doctype html><html><head><meta charset='utf-8'><style>%s</style></head><body>%s</body></html>"
                % (CSS % (W, H, H - HEAD_BOTTOM, SUB_TOP, SCENE_X, SCENE_Y, SCENE_W, SCENE_H, RADIUS,
                          SCENE_W, SCENE_H, RADIUS), html_body))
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


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "out", "tiktok.mp4")
    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                            "stream=width,height:format=duration", "-of", "csv=p=0", src],
                           check=True, capture_output=True, text=True).stdout.split()
    sw, sh = map(int, probe[0].split(",")[:2])
    dur = float(probe[-1].split(",")[-1])
    global SCENE_H
    SCENE_H = int(round(SCENE_W * sh / sw)) // 2 * 2

    work = tempfile.mkdtemp(prefix="tt_")
    # маска скруглённых углов (белое на прозрачном → альфа полосы) и рамка-тень
    render("<div class='mask'></div>", os.path.join(work, "mask.png"), SCENE_W, SCENE_H)
    render("<div class='frame'></div>", os.path.join(work, "frame.png"))
    layers = []
    for i, (t0, t1, head, sub) in enumerate(CAPTIONS):
        h = html.escape(head, quote=False).replace("|", "<br>").replace("&lt;e&gt;", "<e>").replace("&lt;/e&gt;", "</e>")
        s = html.escape(sub, quote=False)
        png = os.path.join(work, "cap%02d.png" % i)
        render("<div class='head'>%s</div><div class='sub'>%s</div>" % (h, s), png)
        layers.append((t0, min(t1, dur), png))
        print("caption", i, "→", png)

    inputs = ["-i", src, "-loop", "1", "-i", os.path.join(work, "mask.png"),
              "-loop", "1", "-i", os.path.join(work, "frame.png")]
    for _, _, png in layers:
        inputs += ["-loop", "1", "-i", png]

    fc = ("[0:v]fps=30,split[a][b];"
          "[a]scale=%d:%d:force_original_aspect_ratio=increase,crop=%d:%d,gblur=sigma=28,"
          "eq=brightness=-0.24:saturation=0.8,format=rgba[bg];"
          "[b]scale=%d:%d[fgs];[1:v]alphaextract[m];[fgs][m]alphamerge[fga];"
          "[bg][fga]overlay=%d:%d[v0];[v0][2:v]overlay=0:0[v1]"
          % (W, H, W, H, SCENE_W, SCENE_H, SCENE_X, SCENE_Y))
    last = "v1"
    for i, (t0, t1, _) in enumerate(layers):
        nxt = "c%d" % i
        fc += ";[%s][%d:v]overlay=0:0:enable='between(t,%.2f,%.2f)'[%s]" % (last, 3 + i, t0, t1, nxt)
        last = nxt
    fc += ";[%s]format=yuv420p[out]" % last

    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-stats"] + inputs + [
        "-filter_complex", fc, "-map", "[out]", "-an", "-t", "%.3f" % dur,
        "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-movflags", "+faststart", out]
    subprocess.run(cmd, check=True)
    print("ok", out)


if __name__ == "__main__":
    main()
