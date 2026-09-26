#!/usr/bin/env python3
"""Текстуры для мультяшного стиля карты (PS99-like), чистый Python — PIL нет.

    python3 tools/cartoon-textures.py            # пишет PNG в tools/cartoon-textures/

grass_dots.png  — 256×256, белые мягкие точки на прозрачном по шахматной
                  решётке 4×4 (тайл квадратный: на плите 9.6 студа/тайл
                  сшивается без шва по обеим осям). Кладётся Texture на
                  верхнюю грань земли, цвет — чуть светлее травы.
Заливка: локальный http (python3 -m http.server) + upload_image в Studio,
id вписать в tools/build-cartoon-base.lua (TEX).
"""
import os, struct, zlib, math

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cartoon-textures")

def png(path, w, h, rgba):
    raw = b"".join(b"\x00" + bytes(rgba[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)

def grass_dots(size=256, cells=4, radius=0.16, alpha=200):
    px = bytearray(size * size * 4)
    cell = size / cells
    r = radius * cell
    centers = []
    for j in range(cells):
        for i in range(cells):
            cx = (i + 0.5 + (0.5 if j % 2 else 0.0)) * cell
            cy = (j + 0.5) * cell
            centers.append((cx, cy))
    for y in range(size):
        for x in range(size):
            a = 0.0
            for cx, cy in centers:
                # тор: ближайшая копия центра (тайл бесшовный)
                dx = (x + 0.5 - cx + size / 2) % size - size / 2
                dy = (y + 0.5 - cy + size / 2) % size - size / 2
                d = math.hypot(dx, dy)
                if d < r + 1.5:
                    a = max(a, min(1.0, (r + 1.5 - d) / 3.0))
            o = (y * size + x) * 4
            px[o], px[o + 1], px[o + 2], px[o + 3] = 255, 255, 255, int(alpha * a)
    return px

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    png(os.path.join(OUT, "grass_dots.png"), 256, 256, grass_dots())
    print("wrote", os.listdir(OUT))
