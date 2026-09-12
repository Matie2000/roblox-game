"""Прогон экономики и скорости по профилям игроков.

Не Luau и не Rojo: одноразовая модель, которую гоняют с ноутбука, когда
трогают лестницу очков, цены или длину коридора. Числа в NOTES.md
(«вулкан на 5-е сутки») сняты отсюда. Запуск: python3 tools/pace.py

Модель грубая намеренно: игрок бегает в самую глубокую локацию, куда
пускает его скорость, покупает самое дешёвое из доступного, ночь сидит
на велосипеде, четыре часа получает офлайн-доход.
"""
import math

T = 510                                   # порог базы
Z1 = [885, 1306.5, 1785, 2329.5, 2938.5, 3631.5, 4419, 5301]   # дальний край локации

SIZE_W = [78899, 20000, 1000, 100, 1]; DELIVER_SIZE = [1, 1.4, 2.2, 3.5, 6]
E_SIZE = sum(SIZE_W[i] * DELIVER_SIZE[i] for i in range(5)) / 100000
MUT = [(78000, 1), (12000, 2), (6000, 3), (2400, 5), (1000, 8), (500, 12), (90, 25), (10, 50)]
E_MUT = sum(w * m for w, m in MUT) / 100000
BANDS = {1: (1, 3), 2: (2, 5), 3: (4, 6), 4: (6, 7), 5: (8, 8)}
FILLED = {1: [1, 2, 3, 4, 6, 7, 8]}
for b in range(2, 9): FILLED[b] = [1, 2, 3, 4, 5, 6, 7, 8]

def slot_dist(b):
    p = {}
    for si, (lo, hi) in BANDS.items():
        av = [s for s in FILLED[b] if lo <= s <= hi] or FILLED[b]
        for s in av: p[s] = p.get(s, 0) + (SIZE_W[si - 1] / 100000) / len(av)
    return p
def income(b, s): return 0.55 * 5.75 ** (b - 1) * 1.38 ** (s - 1)
def e_dug(b): return sum(p * income(b, s) for s, p in slot_dist(b).items())
def e_best(b, n):
    d = sorted(slot_dist(b).items(), key=lambda kv: -kv[0]); got, acc = 0, 0.0
    for s, p in d:
        c = min(n - got, p * 60); acc += c * income(b, s); got += c
        if got >= n - 1e-9: break
    if got < n: acc += (n - got) * income(b, 1)
    return acc / n

RATE = [1000, 2000, 6000, 20000, 60000, 180000]; TRAIL = [1.2, 1.45, 1.75, 2.15, 2.6]
SLOT = [250_000, 3_000_000, 36_000_000, 432_000_000, 5_184_000_000]
BIKE = [9_000, 500_000, 8_500_000, 145_000_000, 2_500_000_000]
TRAILC = [60_000, 750_000, 9_500_000, 120_000_000, 1_500_000_000]
def bag(s): return 17_500 * 1.92 ** s

# То, что лежит в Shops.luau и Config.luau. Менять здесь И там.
CUR = dict(base=22, cap=99, scale=3e9, curve=0.32,
           refs=[22, 25, 29, 34.5, 41, 49.5, 60.5, 74],
           deliver=180_000, slack=1.15, flat=4)
OLD = dict(base=16, cap=72, scale=3e9, curve=0.32,
           refs=[16, 18, 21, 25, 30, 36, 44, 54],
           deliver=250_000, slack=1.20, flat=8)

def speed_of(cfg, pts):
    return min(cfg['cap'], cfg['base'] * (1 + (max(pts, 0) / cfg['scale']) ** cfg['curve']))
def drag(size): return min(0.35, size * 0.05)
def given(cfg, b, size=1):
    return (Z1[b - 1] - T) / (cfg['refs'][b - 1] * (1 - drag(size))) * cfg['slack'] + cfg['flat']

def run(cfg, play_h=4.0, afk_h=8.0):
    refs, dp = cfg['refs'], cfg['deliver']
    def trip(b, v): return 2 * (Z1[b - 1] - T) / v + 14
    def deliver_points(b): return dp * b ** 2.75 * E_SIZE
    D = 86400
    pts = money = 0.0; b, slots, bg, bike, trail = 1, 3, 0, 0, 0; t = 0.0; DT = 60.0
    marks = {}; done = None
    while t < 90 * D:
        into = t % D
        mode = 'play' if into < play_h * 3600 else ('afk' if into < (play_h + afk_h) * 3600 else 'off')
        while b < 8 and speed_of(cfg, pts) >= refs[b]: b += 1; marks[b] = t
        g = slots * e_best(b, slots)
        if mode == 'play':
            n = DT / trip(b, speed_of(cfg, pts)); pts += n * deliver_points(b)
            money += n * e_dug(b) * E_MUT * 300 + g * DT
        elif mode == 'afk':
            pts += DT * RATE[bike] * (TRAIL[trail - 1] if trail else 1); money += g * DT
        elif into < (play_h + afk_h) * 3600 + 4 * 3600:
            money += g * DT
        while True:
            o = []
            if slots < 8: o.append(('slot', SLOT[slots - 3]))
            if bg < 20: o.append(('bag', 2 * bag(bg)))
            if bike < 5: o.append(('bike', BIKE[bike]))
            if trail < min(bike, 5): o.append(('trail', TRAILC[trail]))
            if not o: break
            o.sort(key=lambda x: x[1]); k, c = o[0]
            if c > money: break
            money -= c
            if k == 'slot': slots += 1
            elif k == 'bag': bg += 1
            elif k == 'bike': bike += 1
            else: trail += 1
        if done is None and slots == 8 and bg == 20 and bike == 5 and trail == 5: done = t
        if b == 8 and done is not None: break
        t += DT
    return marks.get(8, 99 * D) / D, (done or 0) / D

if __name__ == '__main__':
    cfg = CUR
    print('дорога домой (мелкое семечко): дано / на опорной / запас / на опорной СЛЕДУЮЩЕЙ локации')
    for b in range(1, 9):
        road = Z1[b - 1] - T
        ref = cfg['refs'][b - 1]
        g = given(cfg, b)
        at = road / (ref * (1 - drag(1)))
        nxt = cfg['refs'][min(b, 7)]
        atn = road / (nxt * (1 - drag(1)))
        print(f'  биом {b}: {g:5.1f} с / {at:5.1f} с / {100 * (g / at - 1):3.0f}% / {atn:5.1f} с → запас {100 * (g / atn - 1):3.0f}%')
    print()
    print('колоссальное семечко (тормоз 25%): дано / на опорной')
    for b in range(1, 9):
        road = Z1[b - 1] - T
        ref = cfg['refs'][b - 1]
        g = given(cfg, b, 5)
        print(f'  биом {b}: {g:5.1f} с / {road / (ref * (1 - drag(5))):5.1f} с')
    print()
    print('сутки до вулкана · до полной выкупки (было на базе 16 → стало на 22):')
    for ph, ah, tag in [(8, 8, 'хардкор 8ч+8ч'), (4, 8, 'обычный 4ч+8ч'), (2, 8, 'вечерком 2ч+8ч'), (4, 0, 'без AFK 4ч'), (1.5, 0, 'казуал 1.5ч')]:
        a = run(OLD, ph, ah); n = run(cfg, ph, ah)
        print(f'  {tag:16s} вулкан {a[0]:5.1f} → {n[0]:5.1f} · всё {a[1]:5.1f} → {n[1]:5.1f}')
