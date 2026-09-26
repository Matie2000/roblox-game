#!/bin/bash
# Скрин из Studio → вертикальный кадр 1080×1920 под TikTok.
#   tiktok.sh <in.png> <out.png> "<hook text>" [crop=x:y:w:h] [focus=0..1]
# crop  — область игрового вьюпорта в исходнике (по умолчанию — окно Studio
#         2000×1300: вьюпорт x 0..1625, y 215..1195; для чистых скринов игры
#         передай crop=0:0:W:H).
# focus — где по горизонтали центр интереса (0 — левый край, 1 — правый):
#         вертикальный кадр берёт из вьюпорта полосу 9:16 вокруг этой точки,
#         а размытый исходник целиком идёт фоном сверху и снизу.
set -euo pipefail
IN="$1"; OUT="$2"; TEXT="${3:-}"; CROP="${4:-crop=0:215:1625:980}"; FOCUS="${5:-focus=0.5}"
CROP="${CROP#crop=}"; FOCUS="${FOCUS#focus=}"
IFS=: read -r CX CY CW CH <<< "$CROP"
FONT="/System/Library/Fonts/Supplemental/Arial Black.ttf"

# высота полосы сцены в кадре: вьюпорт растягивается на всю ширину 1080
SCENE_H=$(python3 -c "print(int(1080 * $CH / $CW))")
# полоса 9:16 внутри сцены — для крупного плана: ширина = CH*9/16 исходных пикселей
python3 - "$IN" "$OUT" "$TEXT" "$CX" "$CY" "$CW" "$CH" "$FOCUS" "$SCENE_H" "$FONT" <<'EOF'
import subprocess, sys, shlex
inp, out, text, cx, cy, cw, ch, focus, scene_h, font = sys.argv[1:11]
cx, cy, cw, ch, focus, scene_h = int(cx), int(cy), int(cw), int(ch), float(focus), int(scene_h)
# фон: вьюпорт, растянутый до 1080×1920 с обрезкой и размытием
# передний план: вся ширина вьюпорта на 1080, по центру кадра
esc = text.replace("\\", "\\\\").replace(":", "\\:").replace("'", "’")
lines = esc.split("|")
draw = ""
y0 = 150
for i, line in enumerate(lines):
    draw += (f",drawtext=fontfile='{font}':text='{line}':fontsize=72:fontcolor=white:borderw=6:bordercolor=black"
             f":x=(w-text_w)/2:y={y0 + i * 96}")
brand = (f",drawtext=fontfile='{font}':text='GET A SEED  ·  code REDDIT':fontsize=44:fontcolor=white:borderw=5:bordercolor=black"
         f":x=(w-text_w)/2:y=h-140")
fc = (f"[0:v]crop={cw}:{ch}:{cx}:{cy},split=2[bg][fg];"
      f"[bg]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,gblur=sigma=28,eq=brightness=-0.12[bgb];"
      f"[fg]scale=1080:{scene_h}[fgs];"
      f"[bgb][fgs]overlay=0:(H-h)/2{draw}{brand},format=rgb24")
cmd = ["ffmpeg", "-y", "-loglevel", "error", "-i", inp, "-filter_complex", fc, "-frames:v", "1", out]
subprocess.run(cmd, check=True)
print("ok", out)
EOF
