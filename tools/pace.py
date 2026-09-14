"""Прогон экономики и скорости по профилям игроков.

Не Luau и не Rojo: одноразовая модель, которую гоняют с ноутбука, когда
трогают лестницу очков, цены или длину коридора. Числа в NOTES.md
(«вулкан на 5-е сутки») сняты отсюда. Запуск: python3 tools/pace.py

Модель грубая намеренно: игрок бегает в самую глубокую локацию, куда
пускает его скорость, покупает самое дешёвое из доступного, ночь сидит
на велосипеде, четыре часа получает офлайн-доход.

Сентябрь 2026: таблицы размеров, полос и мутаций приведены к игре
(колоссальная — событие 0.3 на раскладку из ~126 нор; полосы размеров
не перекрываются; мутировавших 20 %, множители ×2/×4/×6/×10/×20/×35),
мутация учитывается и в саду — игрок сажает лучшее из выкопанного,
а лучшее чаще всего с мутацией. Цены — через один множитель PRICE.
"""
import math

T = 720                                   # порог базы
Z1 = [1095, 1516.5, 1995, 2539.5, 3148.5, 3841.5, 4629, 5511]   # дальний край локации

DELIVER_SIZE = [1, 1.4, 2.2, 3.5, 6]
SIZE_W = [64000, 25000, 10000, 1000, 100000 * 0.125 / 126]    # колоссальная — событие
BANDS = {1: (1, 2), 2: (3, 4), 3: (5, 6), 4: (7, 7), 5: (8, 8)}
MUT = [(180000, 1), (10300, 2), (5160, 4), (2380, 6), (1190, 10), (560, 20), (410, 35)]
E_SIZE = sum(SIZE_W[i] * DELIVER_SIZE[i] for i in range(5)) / sum(SIZE_W)
E_MUT = sum(w * m for w, m in MUT) / sum(w for w, m in MUT)
FILLED = {1: [1, 2, 3, 4, 6, 7, 8]}
for b in range(2, 9): FILLED[b] = [1, 2, 3, 4, 5, 6, 7, 8]

def slot_dist(b):
    p = {}
    tot = sum(SIZE_W)
    for si, (lo, hi) in BANDS.items():
        av = [s for s in FILLED[b] if lo <= s <= hi] or FILLED[b]
        for s in av: p[s] = p.get(s, 0) + (SIZE_W[si - 1] / tot) / len(av)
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
SLOT0 = [250_000, 3_000_000, 36_000_000, 432_000_000, 5_184_000_000]
BIKE0 = [9_000, 500_000, 8_500_000, 145_000_000, 2_500_000_000]
TRAILC0 = [60_000, 750_000, 9_500_000, 120_000_000, 1_500_000_000]
def bag0(s): return 17_500 * 1.92 ** s

# То, что лежит в Shops.luau и Config.luau. Менять здесь И там.
# slot/bag/bike/trail — множители цен относительно лестницы до мутаций
# (SLOT0, bag0, BIKE0, TRAILC0 выше): сад ×2.5, велосипеды и трейлы ×1.5.
CUR = dict(base=22, cap=99, scale=3e9, curve=0.32,
           refs=[22, 25, 29, 34.5, 41, 49.5, 60.5, 74],
           deliver=240_000, slack=1.10, flat=3, slot=2.5, bag=2.5, bike=1.5, trail=1.5)
PREV = dict(base=22, cap=99, scale=3e9, curve=0.32,
            refs=[22, 25, 29, 34.5, 41, 49.5, 60.5, 74],
            deliver=180_000, slack=1.15, flat=4, slot=1.0, bag=1.0, bike=1.0, trail=1.0)

def speed_of(cfg, pts):
    return min(cfg['cap'], cfg['base'] * (1 + (max(pts, 0) / cfg['scale']) ** cfg['curve']))
def drag(size): return min(0.35, size * 0.05)
def given(cfg, b, size=1):
    return (Z1[b - 1] - T) / (cfg['refs'][b - 1] * (1 - drag(size))) * cfg['slack'] + cfg['flat']

def run(cfg, play_h=4.0, afk_h=8.0):
    refs, dp = cfg['refs'], cfg['deliver']
    SLOT = [c * cfg['slot'] for c in SLOT0]; BIKE = [c * cfg['bike'] for c in BIKE0]; TRAILC = [c * cfg['trail'] for c in TRAILC0]
    def bag(s): return bag0(s) * cfg['bag']
    def trip(b, v): return 2 * (Z1[b - 1] - T) / v + 14
    def deliver_points(b): return dp * b ** 2.75 * E_SIZE
    D = 86400
    pts = money = 0.0; b, slots, bg, bike, trail = 1, 3, 0, 0, 0; t = 0.0; DT = 60.0
    marks = {}; done = None
    while t < 90 * D:
        into = t % D
        mode = 'play' if into < play_h * 3600 else ('afk' if into < (play_h + afk_h) * 3600 else 'off')
        while b < 8 and speed_of(cfg, pts) >= refs[b]: b += 1; marks[b] = t
        g = slots * e_best(b, slots) * E_MUT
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
    return marks.get(8, 99 * D) / D, (done or 0) / D, {k: v / D for k, v in marks.items()}

if __name__ == '__main__':
    import sys
    cfg = CUR
    print(f'E_SIZE {E_SIZE:.3f}  E_MUT {E_MUT:.3f}')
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
    print('сутки до вулкана · до полной выкупки (прежняя лестница → нынешняя):')
    for ph, ah, tag in [(8, 8, 'хардкор 8ч+8ч'), (4, 8, 'обычный 4ч+8ч'), (2, 8, 'вечерком 2ч+8ч'), (4, 0, 'без AFK 4ч'), (1.5, 0, 'казуал 1.5ч')]:
        a = run(PREV, ph, ah); n = run(cfg, ph, ah)
        print(f'  {tag:16s} вулкан {a[0]:5.1f} → {n[0]:5.1f} · всё {a[1]:5.1f} → {n[1]:5.1f}')
    print()
    m = run(cfg, 4, 8)[2]
    print('обычный 4ч+8ч, порог локаций (сутки):', ' '.join(f'{b}:{d:.2f}' for b, d in sorted(m.items())))
