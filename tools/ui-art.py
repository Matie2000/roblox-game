#!/usr/bin/env python3
"""Картинки интерфейса, нарисованные SVG → PNG с прозрачным фоном.

    python3 tools/ui-art.py <папка>

seed.png    — иконка «семечко с ростком» в стиле пака @gvesster «1st Outline»
              (толстая тёмная обводка, глянцевый блик): в паке нет ни семечка,
              ни ростка, а закладка Seeds звала рюкзаком (27 сентября 2026).
pattern.png — бесшовная плитка 256×256 из белых искр и точек: узор на фоне
              окон, чтобы белая плита не читалась пустой. Цвет задаёт
              ImageColor3 в игре.

Chrome headless отдаёт непрозрачный фон, поэтому страница рисуется дважды —
на белом и на чёрном — и альфа восстанавливается по разнице (ffmpeg).
Заливаются в Roblox через MCP upload_image с локального http-сервера.
"""
import os, subprocess, sys, tempfile, time

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

INK = "#2a1a12"

SEED = f"""
<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='0 0 256 256'>
 <defs>
  <linearGradient id='body' x1='0' y1='0' x2='1' y2='1'>
   <stop offset='0' stop-color='#f0b774'/><stop offset='0.55' stop-color='#c67b3c'/><stop offset='1' stop-color='#8a4c22'/>
  </linearGradient>
  <linearGradient id='leaf' x1='0' y1='0' x2='0' y2='1'>
   <stop offset='0' stop-color='#b6f06e'/><stop offset='1' stop-color='#3fa82c'/>
  </linearGradient>
 </defs>
 <g stroke='{INK}' stroke-width='11' stroke-linejoin='round' stroke-linecap='round'>
  <path d='M128 104 C126 86 128 70 134 56' fill='none'/>
  <path d='M132 64 C112 36 78 34 56 48 C72 74 108 80 132 64 Z' fill='url(#leaf)'/>
  <path d='M136 58 C156 24 196 18 218 34 C204 64 166 76 136 58 Z' fill='url(#leaf)'/>
  <ellipse cx='128' cy='166' rx='70' ry='80' transform='rotate(-18 128 166)' fill='url(#body)'/>
 </g>
 <path d='M132 64 C112 36 78 34 56 48' fill='none' stroke='#e6ffc0' stroke-width='5' stroke-linecap='round' opacity='0.7'/>
 <path d='M136 58 C156 24 196 18 218 34' fill='none' stroke='#e6ffc0' stroke-width='5' stroke-linecap='round' opacity='0.7'/>
 <path d='M150 104 C176 132 184 176 170 216' fill='none' stroke='#7a4019' stroke-width='6' stroke-linecap='round' opacity='0.55'/>
 <ellipse cx='98' cy='140' rx='16' ry='30' transform='rotate(-24 98 140)' fill='#fff' opacity='0.75'/>
 <ellipse cx='92' cy='186' rx='6' ry='9' transform='rotate(-24 92 186)' fill='#fff' opacity='0.5'/>
</svg>"""


def sparkle(x, y, r, rot=0):
    w = r * 0.28
    return (f"<path transform='translate({x} {y}) rotate({rot})' fill='#fff' d='M0 {-r} C{w} {-w} {w} {-w} {r} 0 "
            f"C{w} {w} {w} {w} 0 {r} C{-w} {w} {-w} {w} {-r} 0 C{-w} {-w} {-w} {-w} 0 {-r} Z'/>")


def pattern_svg():
    # ровная сетка со сдвигом рядов: так плитка бесшовная сама собой
    shapes = []
    pts = [(32, 32, 13, 0), (160, 32, 9, 20), (96, 96, 11, 10), (224, 96, 14, -10),
           (32, 160, 10, 15), (160, 160, 14, 0), (96, 224, 9, -20), (224, 224, 12, 5)]
    for x, y, r, rot in pts:
        shapes.append(sparkle(x, y, r, rot))
    dots = [(96, 32, 4), (224, 32, 3), (32, 96, 3), (160, 96, 4), (96, 160, 3), (224, 160, 4), (32, 224, 4), (160, 224, 3),
            (64, 64, 2.5), (192, 64, 2.5), (64, 192, 2.5), (192, 192, 2.5), (128, 128, 2.5)]
    for x, y, r in dots:
        shapes.append(f"<circle cx='{x}' cy='{y}' r='{r}' fill='#fff'/>")
    return ("<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='0 0 256 256'>"
            + "".join(shapes) + "</svg>")


def shot(svg, size, bg, out):
    page = os.path.join(tempfile.gettempdir(), "uiart_page.html")
    with open(page, "w") as f:
        f.write(f"<!doctype html><html><head><style>html,body{{margin:0;padding:0;background:{bg};"
                f"width:{size}px;height:{size}px;overflow:hidden}} svg{{display:block}}</style></head><body>{svg}</body></html>")
    if os.path.exists(out):
        os.remove(out)
    proc = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                             "--user-data-dir=" + tempfile.mkdtemp(prefix="uiart_"), "--force-device-scale-factor=1",
                             f"--window-size={size},{size}", "--screenshot=" + out, "file://" + page],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    deadline, last = time.time() + 30, -1
    while time.time() < deadline and proc.poll() is None:
        if os.path.exists(out):
            now = os.path.getsize(out)
            if now > 0 and now == last:
                break
            last = now
        time.sleep(0.4)
    if proc.poll() is None:
        proc.kill(); proc.wait()


def render(svg, size, out):
    tmp = tempfile.mkdtemp(prefix="uiart_")
    w, k = os.path.join(tmp, "w.png"), os.path.join(tmp, "k.png")
    shot(svg, size, "#ffffff", w)
    shot(svg, size, "#000000", k)
    # альфа = 255 − (белый − чёрный); цвет = чёрный / альфа (снять домножение)
    fc = ("[0:v]format=gbrp[w];[1:v]format=gbrp,split[k1][k2];"
          "[w][k1]blend=all_expr='255-(A-B)'[a];[a]split[a1][a2];"
          "[k2][a1]blend=all_expr='if(gt(B,0),min(255,A*255/B),0)'[c];"
          "[a2]extractplanes=g[al];[c]format=rgb24[c2];[c2][al]alphamerge,format=rgba[out]")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-i", k, "-filter_complex", fc,
                    "-map", "[out]", "-frames:v", "1", out], check=True)
    print("ok", out)


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(folder, exist_ok=True)
    render(SEED, 256, os.path.join(folder, "seed.png"))
    render(pattern_svg(), 256, os.path.join(folder, "pattern.png"))


if __name__ == "__main__":
    main()
