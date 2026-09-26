#!/usr/bin/env python3
"""Промо-карточка из скрина: 1080×1920 (TikTok) или 1600×900 (Reddit/Discord).

  python3 card.py in.png out.png --hook "line 1|line 2" [--sub "..."] \
      [--crop x,y,w,h] [--zoom 0.5] [--wide] [--brand "GET A SEED"] [--code REDDIT]

--crop  область игрового вьюпорта в скрине Studio (по умолчанию окно 2000×1300:
        0,215,1625,980; для чистого скрина игры — 0,0,W,H).
--zoom  вертикальный режим: вместо полосы во всю ширину взять из вьюпорта
        кусок 9:16 вокруг точки (доля по X, 0..1) — на весь экран.
--wide  1600×900 для реддита: скрин целиком и текст снизу.
Текст рисует headless Chrome (ffmpeg собран без drawtext, PIL нет):
собирается HTML с CSS-размытием и обводкой, снимается в PNG.
"""
import argparse, base64, os, subprocess, sys, tempfile

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

ap = argparse.ArgumentParser()
ap.add_argument("inp"); ap.add_argument("out")
ap.add_argument("--hook", default="")
ap.add_argument("--sub", default="")
ap.add_argument("--crop", default="0,215,1625,980")
ap.add_argument("--zoom", type=float, default=None)
ap.add_argument("--trim", default="0.10,0.11", help="в режиме zoom срезать долю сверху и снизу вьюпорта (HUD)")
ap.add_argument("--wide", action="store_true")
ap.add_argument("--panel", action="store_true", help="вертикально: скрин целиком сверху, тёмная панель с текстом снизу (как --wide)")
ap.add_argument("--brand", default="GET A SEED 🌱")
ap.add_argument("--code", default="REDDIT")
ap.add_argument("--nobrand", action="store_true", help="без плашек GET A SEED / code внизу")
a = ap.parse_args()
def pills():
    if a.nobrand: return ""
    return f"<div class='brand'>{esc(a.brand)}</div><div class='code'>code {esc(a.code)}</div>"

cx, cy, cw, ch = [int(v) for v in a.crop.split(",")]
W, H = (1600, 900) if a.wide else (1080, 1920)
if a.zoom is not None and not a.wide:
    # HUD сверху (SHOPS / таймер) и хотбар снизу — за кадром крупного плана
    t_top, t_bot = [float(v) for v in a.trim.split(",")]
    cy, ch = cy + int(ch * t_top), int(ch * (1 - t_top - t_bot))

# 1. вырезать вьюпорт (sips режет по прямоугольнику)
tmp = tempfile.mkdtemp()
crop_png = os.path.join(tmp, "crop.png")
subprocess.run(["sips", "-c", str(ch), str(cw), "--cropOffset", str(cy), str(cx), a.inp, "--out", crop_png],
               check=True, capture_output=True)
data = base64.b64encode(open(crop_png, "rb").read()).decode()
src = f"data:image/png;base64,{data}"

def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;")

hook_lines = [esc(l.strip()) for l in a.hook.split("|") if l.strip()]
hook_html = "".join(f"<div class='hook'>{l}</div>" for l in hook_lines)
sub_html = f"<div class='sub'>{esc(a.sub)}</div>" if a.sub else ""

if a.wide:
    # реддит: скрин вписан в верхние 640 px (по высоте), ниже полоса с текстом
    fg_h = 640
    fg_w = min(W, int(fg_h * cw / ch))
    body = f"""
    <div class='bg' style="background-image:url('{src}')"></div>
    <img class='fg' src='{src}' style='width:{fg_w}px;height:{fg_h}px;top:0;left:{(W - fg_w) // 2}px'>
    <div class='panel' style='top:{fg_h + 16}px;height:{H - fg_h - 16}px'>
      <div class='hookwrap'>{hook_html}{sub_html}</div>
      <div>{pills()}</div>
    </div>"""
elif a.panel:
    # вертикальная версия широкой: скрин целиком сверху, панель с текстом под ним
    fg_w = W - 40
    fg_h = int(fg_w * ch / cw)
    top = 150
    body = f"""
    <div class='bg' style="background-image:url('{src}')"></div>
    <img class='fg' src='{src}' style='width:{fg_w}px;height:{fg_h}px;top:{top}px;left:20px'>
    <div class='vpanel' style='top:{top + fg_h + 40}px;bottom:0'>
      <div>{hook_html}{sub_html}</div>
      <div style='margin-top:48px'>{pills()}</div>
    </div>"""
else:
    if a.zoom is not None:
        # кусок 9:16 из вьюпорта вокруг точки zoom по X — на весь экран
        zw = int(ch * 9 / 16)
        zx = int(max(0, min(cw - zw, a.zoom * cw - zw / 2)))
        scale = H / ch
        body = f"""
        <div class='bg' style="background-image:url('{src}')"></div>
        <div class='zoomwrap'><img src='{src}' style='height:{H}px;width:{int(cw * scale)}px;margin-left:{-int(zx * scale)}px'></div>
        <div class='top'>{hook_html}{sub_html}</div>
        <div class='bottom'>{pills()}</div>"""
    else:
        fg_h = int(W * ch / cw)
        body = f"""
        <div class='bg' style="background-image:url('{src}')"></div>
        <img class='fg' src='{src}' style='width:{W}px;height:{fg_h}px;top:{(H - fg_h) // 2}px;left:0'>
        <div class='top'>{hook_html}{sub_html}</div>
        <div class='bottom'>{pills()}</div>"""

html = f"""<!doctype html><html><head><meta charset='utf-8'><style>
  html,body{{margin:0;width:{W}px;height:{H}px;overflow:hidden;background:#0d1a12;font-family:'Arial Black','Arial Rounded MT Bold',Arial,sans-serif}}
  .bg{{position:absolute;inset:-40px;background-size:cover;background-position:center;filter:blur(34px) brightness(.55) saturate(1.2)}}
  .fg{{position:absolute;box-shadow:0 30px 80px rgba(0,0,0,.6);border:6px solid #0a0a0e;border-radius:18px}}
  .zoomwrap{{position:absolute;inset:0;overflow:hidden}}
  .top{{position:absolute;left:0;right:0;top:{int(H * 0.06)}px;text-align:center;padding:0 48px}}
  .bottom{{position:absolute;left:0;right:0;bottom:{int(H * 0.05)}px;text-align:center}}
  .hook{{font-size:{86 if not a.wide else 64}px;line-height:1.08;color:#fff;font-weight:900;text-transform:uppercase;
        -webkit-text-stroke:{8 if not a.wide else 6}px #000;paint-order:stroke fill;text-shadow:0 10px 24px rgba(0,0,0,.7)}}
  .sub{{margin-top:22px;font-size:{44 if not a.wide else 34}px;color:#ffe066;font-weight:900;-webkit-text-stroke:5px #000;paint-order:stroke fill}}
  .brand{{display:inline-block;font-size:{56 if not a.wide else 44}px;color:#fff;font-weight:900;-webkit-text-stroke:6px #000;paint-order:stroke fill;
         background:linear-gradient(#4ad63a,#2caa32);border:5px solid #0a0a0e;border-radius:18px;padding:14px 40px;box-shadow:0 12px 0 #1a5a20}}
  .code{{display:inline-block;margin-top:18px;font-size:{40 if not a.wide else 32}px;color:#fff;font-weight:900;-webkit-text-stroke:4px #000;paint-order:stroke fill;
        background:#f4be20;border:5px solid #0a0a0e;border-radius:14px;padding:10px 28px;margin-left:16px}}
  .panel{{position:absolute;left:0;right:0;background:rgba(10,12,20,.78);display:flex;align-items:center;justify-content:space-between;padding:0 60px;box-sizing:border-box}}
  .hookwrap{{text-align:left}}
  .vpanel{{position:absolute;left:0;right:0;background:rgba(10,12,20,.78);display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:0 40px;box-sizing:border-box}}
</style></head><body>{body}</body></html>"""

html_path = os.path.join(tmp, "card.html")
open(html_path, "w", encoding="utf-8").write(html)
out = os.path.abspath(a.out)
subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                f"--window-size={W},{H}", f"--screenshot={out}", f"file://{html_path}"],
               check=True, capture_output=True)
print("ok", out)
