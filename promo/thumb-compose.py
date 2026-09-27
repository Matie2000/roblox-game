#!/usr/bin/env python3
"""Скриншот сцены из Studio → обложка/реклама 1920×1080 со стикерами.

    python3 promo/thumb-compose.py <screenshot> <x:y:w:h кадра 16:9> [out.png] [раскладка]

Кадр режется из скриншота и растягивается на 1920×1080, чуть поднимаются
насыщенность и резкость, поверх кладутся плоские 2D-стикеры в стиле HUD
(ценники с чипом SECRET, стрелка с подписью) — как у соседей в ленте Roblox:
настоящий рендер игры плюс пара наклеек. Текст и стрелки рисует Chrome
headless (у ffmpeg нет drawtext). Стикеры — таблица STICKERS, координаты
в долях кадра; PATCHES — прямоугольники, которые закрашиваются соседними
пикселями (кубик «Front» Studio в углу).
"""
import os, subprocess, sys, tempfile, time

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1920, 1080

# Раскладки стикеров: имя → список (html, left, top, width — доли кадра; поворот
# в градусах). Какую брать — четвёртым аргументом (по умолчанию "ad").
LAYOUTS = {
    "ad": [
        ("<div class='tag'><div class='name'>SKY WHALE <span class='chip'>SECRET</span></div>"
         "<div class='val'>$7.8M<span class='per'>/s</span></div></div>", 0.02, 0.12, 0.26, -4),
        ("<div class='tag'><div class='name'>GOLDEN DRAGON <span class='chip'>SECRET</span></div>"
         "<div class='val'>$833K<span class='per'>/s</span></div></div>", 0.27, 0.37, 0.28, -5),
        ("<div class='leg'>LEGENDARY SEED</div>", 0.60, 0.085, 0.2, -3),
        ("<svg viewBox='0 0 140 170' width='140' height='170'>"
         "<path d='M118 12 C 112 60, 96 100, 72 140' fill='none' stroke='#000' stroke-width='16' stroke-linecap='round'/>"
         "<path d='M118 12 C 112 60, 96 100, 72 140' fill='none' stroke='#ffd23a' stroke-width='8' stroke-linecap='round'/>"
         "<path d='M66 166 L50 126 L94 132 Z' fill='#ffd23a' stroke='#000' stroke-width='6' stroke-linejoin='round'/>"
         "</svg>", 0.755, 0.11, 0.08, 0),
    ],
    # обложка 2: кража — плашка STEALING как в игре, заголовок справа сверху
    "thumb2": [
        ("<div class='title' style='font-size:112px'>STEAL...</div>"
         "<div class='sub' style='font-size:50px;margin-left:72px'>or get stolen!</div>", 0.745, 0.03, 0.2, 3),
        ("<div class='steal'>STEALING</div>", 0.57, 0.55, 0.14, -3),
        ("<div class='price'>$16.8K/s</div>", 0.455, 0.265, 0.12, -4),
    ],
    # 26 сентября 2026, мультяшная карта — бег домой с семечком (scene-run-home.lua)
    "run2": [
        ("<div class='title'>RUN HOME</div><div class='sub'>before it sprouts!</div>", 0.025, 0.045, 0.42, -4),
        ("<div class='timer'>3s</div>", 0.60, 0.13, 0.07, 8),
        ("<div class='bang'>!!</div>", 0.655, 0.07, 0.1, 10),
    ],
    # 26 сентября 2026 — колоссальная золотая сакура в огороде (scene-grow-giant.lua)
    "grow": [
        ("<div class='title' style='font-size:118px'>GROW GIANT</div>"
         "<div class='title' style='font-size:118px;color:#ffd23a;margin-left:40px'>PLANTS!</div>", 0.50, 0.05, 0.46, 3),
        ("<div class='tag'><div class='name'>GOLDEN SAKURA <span class='chip'>COLOSSAL</span></div>"
         "<div class='val'>$36K<span class='per'>/s</span></div></div>", 0.03, 0.30, 0.3, -5),
    ],
    # та же обложка, перерисованная по кадру scene-grow-giant
    "hf_grow": [
        ("<div class='title' style='font-size:118px'>GROW GIANT</div>"
         "<div class='title' style='font-size:118px;color:#ffd23a;margin-left:40px'>PLANTS!</div>", 0.535, 0.06, 0.44, 3),
        ("<div class='tag'><div class='name'>GOLDEN SAKURA <span class='chip'>COLOSSAL</span></div>"
         "<div class='val'>$36K<span class='per'>/s</span></div></div>", 0.03, 0.30, 0.3, -5),
    ],
    # кража, перерисованная (scene-steal.lua): пузырь HEY!! закрывает
    # иероглифы, которые оказались нарисованы у нуба
    "hf_steal": [
        ("<div class='title'>STEAL...</div><div class='sub' style='margin-left:70px'>or get stolen!</div>", 0.03, 0.045, 0.42, -4),
        ("<div class='tag'><div class='name'>DIAMOND HEART <span class='chip'>LEGENDARY</span></div>"
         "<div class='val'>$64K<span class='per'>/s</span></div></div>", 0.215, 0.39, 0.26, -5),
        ("<svg viewBox='0 0 330 240' width='330' height='240'>"
         "<path d='M138 168 L150 232 L196 172 Z' fill='#fff' stroke='#000' stroke-width='9' stroke-linejoin='round'/>"
         "<ellipse cx='168' cy='98' rx='154' ry='88' fill='#fff' stroke='#000' stroke-width='9'/>"
         "<path d='M142 170 L152 214 L190 172 Z' fill='#fff'/>"
         "<text x='168' y='126' text-anchor='middle' font-family='Arial Black' font-size='82' fill='#e6232a'"
         " stroke='#000' stroke-width='7' paint-order='stroke'>HEY!!</text></svg>", 0.6625, 0.423, 0.172, 0),
        ("<svg viewBox='0 0 160 160' width='160' height='160'><polygon points='80.0,2.0 96.0,20.1 119.0,12.5 123.8,36.2 147.5,41.0 139.9,64.0 158.0,80.0 139.9,96.0 147.5,119.0 123.8,123.8 119.0,147.5 96.0,139.9 80.0,158.0 64.0,139.9 41.0,147.5 36.2,123.8 12.5,119.0 20.1,96.0 2.0,80.0 20.1,64.0 12.5,41.0 36.2,36.2 41.0,12.5 64.0,20.1' fill='#fff' stroke='#000'"
         " stroke-width='7' stroke-linejoin='round'/><g fill='none' stroke='#e6232a' stroke-width='9' stroke-linecap='round'><path d='M58 50 Q70 66 54 70'/><path d='M102 50 Q90 66 106 70'/><path d='M58 110 Q70 94 54 90'/><path d='M102 110 Q90 94 106 90'/></g></svg>", 0.763, 0.532, 0.0834, 8),
    ],
    # 27 сентября 2026 — реклама (Ads Manager, плитки 16:9) из сцен AdStage
    # замок-секрет (сцена A)
    "ad_castle": [
        ("<div class='title'>FIND</div><div class='title' style='color:#c77dff'>SECRETS!</div>", 0.03, 0.05, 0.4, -4),
        ("<div class='tag'><div class='name'>CASTLE IN THE CLOUDS <span class='chip'>SECRET</span></div>"
         "<div class='val'>1 in 18,360</div></div>", 0.55, 0.70, 0.42, -3),
    ],
    # лестница размеров, золотая сакура (сцена B)
    "ad_sizes": [
        ("<div class='title'>GROW IT</div><div class='title' style='color:#ffd23a'>HUGE!</div>", 0.03, 0.05, 0.4, -4),
        ("<div class='mx' style='background:#8fd14f'>TINY</div>", 0.13, 0.50, 0.12, -6),
        ("<div class='mx' style='background:#e6232a;font-size:64px'>COLOSSAL x6</div>", 0.60, 0.66, 0.3, -4),
    ],
    # ряд мутаций на подсолнухах (сцена C)
    "ad_mut": [
        ("<div class='title' style='font-size:112px;text-align:center'>6 MUTATIONS</div>"
         "<div class='sub' style='font-size:64px;text-align:center'>up to x25 money!</div>", 0.24, 0.03, 0.52, 0),
    ] + [
        ("<div class='mx' style='background:%s;color:%s'>%s</div>" % (bg, fg, t), fx, 0.66, 0.1, rot)
        for bg, fg, t, fx, rot in [
            ("#ffc83a", "#fff", "x1.5", 0.075, -5), ("#5ab8ff", "#fff", "x3", 0.24, 4),
            ("#b04dff", "#fff", "x4", 0.405, -4), ("#ff6a1a", "#fff", "x6", 0.565, 5),
            ("#5ddf3a", "#fff", "x10", 0.715, -4), ("#2a1640", "#fff", "x25", 0.87, 6)]
    ],
    # сакура с шестью мутациями (сцена M, после перерисовки): только маленькие
    # иксы над кронами, без заголовка (владелец: «не очень много текста»)
    "hf_mut": [
        ("<div class='mxs' style='background:%s'>%s</div>" % (bg, t), fx, fy, 0.07, rot)
        for bg, t, fx, fy, rot in [
            ("#ffc83a", "x1.5", 0.105, 0.22, -5), ("#ff6a1a", "x3", 0.265, 0.25, 4),
            ("#5ab8ff", "x4", 0.425, 0.28, -4), ("#b04dff", "x6", 0.565, 0.22, 5),
            ("#5ddf3a", "x10", 0.705, 0.28, -4), ("#2a1640", "x25", 0.87, 0.30, 6)]
    ],
    # лестница размеров на Tree of Life (сцена S, после перерисовки): иксы
    # размера норы над кронами, плашка растёт вместе с деревом
    "hf_size": [
        ("<div class='mxs' style='background:%s;font-size:%dpx'>%s</div>" % (bg, fs, t), fx - w / 2, fy, w, rot)
        for bg, t, fx, fy, w, fs, rot in [
            ("#8fd14f", "x1", 0.203, 0.50, 0.05, 30, -5), ("#5ab8ff", "x1.5", 0.29, 0.45, 0.06, 34, 4),
            ("#b04dff", "x2.5", 0.393, 0.39, 0.07, 38, -4), ("#ff6a1a", "x4", 0.56, 0.22, 0.075, 44, 5),
            ("#e6232a", "x6", 0.80, 0.06, 0.09, 56, -4)]
    ],
    # понравившаяся обложка GROW, доработанная под рекламу: взрыв NEW GAME
    "hf_grow_ad": [
        ("<div class='title' style='font-size:118px'>GROW GIANT</div>"
         "<div class='title' style='font-size:118px;color:#ffd23a;margin-left:40px'>PLANTS!</div>", 0.535, 0.06, 0.44, 3),
        ("<div class='tag'><div class='name'>GOLDEN SAKURA <span class='chip'>COLOSSAL</span></div>"
         "<div class='val'>$36K<span class='per'>/s</span></div></div>", 0.03, 0.30, 0.3, -5),
        ("<svg viewBox='0 0 260 260' width='230' height='230'><polygon points='%s' fill='#e6232a' stroke='#000'"
         " stroke-width='9' stroke-linejoin='round'/><text x='130' y='122' text-anchor='middle' font-family='Arial Black'"
         " font-size='50' fill='#fff' stroke='#000' stroke-width='7' paint-order='stroke'>NEW</text>"
         "<text x='130' y='176' text-anchor='middle' font-family='Arial Black' font-size='44' fill='#ffd23a'"
         " stroke='#000' stroke-width='7' paint-order='stroke'>GAME!</text></svg>"
         % " ".join("%.1f,%.1f" % (130 + (124 if i % 2 == 0 else 98) * __import__('math').cos(i * 3.14159 / 12),
                                   130 + (124 if i % 2 == 0 else 98) * __import__('math').sin(i * 3.14159 / 12))
                    for i in range(24)), 0.025, 0.03, 0.13, -10),
    ],
    # обложка 1: бег домой с семечком
    "thumb1": [
        ("<div class='title'>RUN HOME</div><div class='sub'>before it sprouts!</div>", 0.03, 0.05, 0.42, -4),
        ("<div class='timer'>3s</div>", 0.785, 0.29, 0.07, 6),
        ("<div class='bang'>!!</div>", 0.865, 0.33, 0.1, 8),
    ],
}
# Заплатки по раскладкам (x, y, w, h в долях): прямоугольник закрывается копией
# такого же куска, взятого левее на его ширину (точка фокуса камеры и т. п.).
PATCHES = {
    "ad": [(0.672, 0.418, 0.02, 0.035)],
    "thumb1": [],
    "thumb2": [],
    "run2": [],
    # кубик вида Studio в правом верхнем углу кадра — закрыть небом левее
    "grow": [(0.905, 0.0, 0.085, 0.135)],
}
# «Чистые» раскладки — тот же кадр, грейдинг и заплатки, но без единой наклейки:
# это то, что отдаётся на перекраску под стиль топовых обложек (текст
# он рисует сам или кладём поверх потом).
for _name in list(LAYOUTS):
    LAYOUTS[_name + "_clean"] = []
    PATCHES[_name + "_clean"] = PATCHES.get(_name, [])

CSS = """
* { margin: 0; padding: 0; }
html, body { width: %(w)dpx; height: %(h)dpx; background: transparent; overflow: hidden;
  font-family: "Arial Black", Arial, sans-serif; }
.st { position: absolute; }
.tag { display: inline-block; white-space: nowrap; }
.name { color: #fff; font-size: 30px; line-height: 1.1; letter-spacing: 1px;
  -webkit-text-stroke: 6px #000; paint-order: stroke fill; }
.chip { display: inline-block; color: #fff; background: #e6232a; border: 4px solid #000;
  border-radius: 8px; padding: 0 10px; font-size: 24px; line-height: 34px; vertical-align: 4px;
  -webkit-text-stroke: 0; margin-left: 6px; box-shadow: 3px 4px 0 rgba(0,0,0,.5); }
.val { color: #ffd23a; font-size: 84px; line-height: 1; letter-spacing: -2px;
  -webkit-text-stroke: 9px #000; paint-order: stroke fill; }
.per { font-size: 44px; letter-spacing: 0; -webkit-text-stroke: 7px #000; }
.title { color: #fff; font-size: 128px; line-height: 0.95; letter-spacing: -2px; white-space: nowrap;
  -webkit-text-stroke: 12px #000; paint-order: stroke fill; }
.sub { color: #ffd23a; font-size: 56px; line-height: 1.1; margin-top: 6px; margin-left: 8px; white-space: nowrap;
  -webkit-text-stroke: 8px #000; paint-order: stroke fill; }
.timer { display: inline-block; color: #fff; background: #e6232a; border: 5px solid #000; border-radius: 12px;
  padding: 2px 16px; font-size: 54px; line-height: 64px; box-shadow: 4px 6px 0 rgba(0,0,0,.5); }
.bang { color: #ff2a2a; font-size: 130px; line-height: 0.9;
  -webkit-text-stroke: 10px #fff; paint-order: stroke fill;
  filter: drop-shadow(5px 7px 0 rgba(0,0,0,.6)); }
.steal { display: inline-block; color: #fff; background: #d81f26; border: 5px solid #000; border-radius: 10px;
  padding: 4px 18px; font-size: 44px; line-height: 52px; letter-spacing: 2px; box-shadow: 4px 6px 0 rgba(0,0,0,.5); }
.price { color: #ffd23a; font-size: 44px; line-height: 1; white-space: nowrap;
  -webkit-text-stroke: 7px #000; paint-order: stroke fill; }
.mx { display: inline-block; color: #fff; border: 6px solid #000; border-radius: 14px; padding: 0 16px;
  font-size: 58px; line-height: 70px; white-space: nowrap; -webkit-text-stroke: 7px #000; paint-order: stroke fill;
  box-shadow: 5px 7px 0 rgba(0,0,0,.55); }
.mxs { display: inline-block; color: #fff; border: 4px solid #000; border-radius: 10px; padding: 0 10px;
  font-size: 38px; line-height: 46px; white-space: nowrap; -webkit-text-stroke: 5px #000; paint-order: stroke fill;
  box-shadow: 3px 5px 0 rgba(0,0,0,.5); }
.leg { color: #ffd23a; font-size: 34px; line-height: 1; letter-spacing: 1px; white-space: nowrap;
  -webkit-text-stroke: 6px #000; paint-order: stroke fill; transform: rotate(-3deg); }
"""


def render(html_body, out_png, bg="transparent"):
    # Chrome headless (new) отдаёт непрозрачный фон, поэтому наклейки
    # рисуются ДВАЖДЫ — на белом и на чёрном, а прозрачность восстанавливается
    # по разнице в ffmpeg (см. main): out = база·(Б−Ч)/255 + Ч.
    page = os.path.join(tempfile.gettempdir(), "thumb_page.html")
    with open(page, "w") as f:
        f.write("<!doctype html><html><head><meta charset='utf-8'><style>%s html,body{background:%s !important}</style></head><body>%s</body></html>"
                % (CSS % {"w": W, "h": H}, bg, html_body))
    if os.path.exists(out_png):
        os.remove(out_png)
    proc = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                             "--user-data-dir=" + tempfile.mkdtemp(prefix="thumb_chrome_"),
                             "--force-device-scale-factor=1", "--default-background-color=00000000",
                             "--window-size=%d,%d" % (W, H), "--screenshot=" + out_png, "file://" + page],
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
    out = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(__file__), "out", "thumb_1920.png")
    layout = sys.argv[4] if len(sys.argv) > 4 else "ad"
    stickers, patches = LAYOUTS[layout], PATCHES.get(layout, [])
    x, y, w, h = map(int, rect.split(":"))
    work = tempfile.mkdtemp(prefix="thumb_")

    body = ""
    for html, left, top, width, rot in stickers:
        body += ("<div class='st' style='left:%dpx;top:%dpx;width:%dpx;transform:rotate(%ddeg)'>%s</div>"
                 % (left * W, top * H, width * W, rot, html))
    over_w = os.path.join(work, "over_w.png")
    over_k = os.path.join(work, "over_k.png")
    render(body, over_w, "#ffffff")
    render(body, over_k, "#000000")

    fc = "[0:v]crop=%d:%d:%d:%d,scale=%d:%d:flags=lanczos[b0]" % (w, h, x, y, W, H)
    last = "b0"
    for i, (px, py, pw, ph) in enumerate(patches):
        X, Y, PW, PH = int(px * W), int(py * H), int(pw * W), int(ph * H)
        fc += ";[%s]split[s%d][t%d];[t%d]crop=%d:%d:%d:%d[p%d];[s%d][p%d]overlay=%d:%d[b%d]" % (
            last, i, i, i, PW, PH, X - PW - 8, Y, i, i, i, X, Y, i + 1)
        last = "b%d" % (i + 1)
    fc += (";[%s]eq=saturation=1.15:contrast=1.05,unsharp=5:5:0.5,format=gbrp[base];"
           "[1:v]format=gbrp[w];[2:v]format=gbrp,split[k1][k2];[w][k1]blend=all_mode=difference[d];"
           "[base][d]blend=all_mode=multiply[m];[m][k2]blend=all_mode=addition,format=rgb24[out]" % last)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-i", over_w, "-i", over_k,
                    "-filter_complex", fc, "-map", "[out]", "-frames:v", "1", out], check=True)
    print("ok", out)


if __name__ == "__main__":
    main()
