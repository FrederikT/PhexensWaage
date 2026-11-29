"""Erzeugt eine nahtlos kachelbare Ledertextur (Narbenleder) ohne fremde Vorlagen.

Worley-Rauschen auf einem Torus (Abstände mit Umlauf) ergibt die Narben,
dazu feines Rauschen für die Hautstruktur. Ausgabe als PPM.
"""
import math
import random
import sys

SIZE = 384
CELLS = 34  # Narben pro Kantenlänge
random.seed(1026)

# Ein Zufallspunkt je Gitterzelle, damit die Suche lokal bleibt.
step = SIZE / CELLS
points = [[(i * step + random.random() * step, j * step + random.random() * step)
           for j in range(CELLS)] for i in range(CELLS)]
grain = [[random.random() for _ in range(SIZE)] for _ in range(SIZE)]


def tile_noise(x, y):
    """Glattes, kachelbares Wertrauschen für großflächige Farbwolken."""
    total = 0.0
    for scale, weight in ((4, 0.6), (8, 0.3), (16, 0.1)):
        gx, gy = x / SIZE * scale, y / SIZE * scale
        x0, y0 = int(gx) % scale, int(gy) % scale
        x1, y1 = (x0 + 1) % scale, (y0 + 1) % scale
        fx, fy = gx - int(gx), gy - int(gy)

        def r(a, b):
            return random.Random(a * 7919 + b * 104729 + scale).random()

        top = r(x0, y0) * (1 - fx) + r(x1, y0) * fx
        bottom = r(x0, y1) * (1 - fx) + r(x1, y1) * fx
        total += weight * (top * (1 - fy) + bottom * fy)
    return total


out = bytearray()
for y in range(SIZE):
    for x in range(SIZE):
        ci, cj = int(x / step), int(y / step)
        d1 = d2 = 1e9
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                pi, pj = (ci + di) % CELLS, (cj + dj) % CELLS
                px, py = points[pi][pj]
                dx = abs(x - px)
                dy = abs(y - py)
                dx = min(dx, SIZE - dx)
                dy = min(dy, SIZE - dy)
                d = math.hypot(dx, dy)
                if d < d1:
                    d1, d2 = d, d1
                elif d < d2:
                    d2 = d
        edge = min(1.0, (d2 - d1) / (step * 0.35))  # 0 an der Furche
        dome = 1.0 - min(1.0, d1 / (step * 0.75))  # Wölbung der Narbe
        cloud = tile_noise(x, y)
        fine = (grain[y][x] + grain[y][(x + 1) % SIZE] + grain[(y + 1) % SIZE][x]) / 3
        shade = 0.55 + 0.25 * edge + 0.12 * dome + 0.18 * (cloud - 0.5) + 0.08 * (fine - 0.5)
        shade = max(0.0, min(1.2, shade))
        r = int(min(255, 74 * shade))
        g = int(min(255, 49 * shade))
        b = int(min(255, 33 * shade))
        out += bytes((r, g, b))

with open(sys.argv[1], 'wb') as handle:
    handle.write(b'P6\n%d %d\n255\n' % (SIZE, SIZE))
    handle.write(out)
