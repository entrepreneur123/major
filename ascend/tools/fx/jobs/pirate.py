"""해적: powder. A muzzle flash thrown forward, the smoke rolls over it, and sparks spit out of the smoke."""
from brush import *

TINT = (0, 106, 112)


def hit(f, v):
    p = Page(360, 320, 40 * v + f, (150, 160))
    x, y = p.c
    if f == 0:
        p.flare((x + 4, y), 92, 9, WHT, .54, 7, lean=.3)
        p.flare((x + 10, y), 48, 7, COL, .6, 0, None, lean=.3)
    elif f == 1:
        p.cloud((x - 16, y), 92, 9, WHT, 6.5)
        p.flare((x + 14, y), 84, 9, COL, .56, 6, lean=.5)
        p.flare((x + 16, y), 40, 7, WHT, .6, 0, None, lean=.4)
        for i in range(4):
            p.dash(p.rng.uniform(-.7, .7), 128, p.rng.uniform(150, 176), 10, INK, tail=.9)
    elif f == 2:
        p.cloud((x - 6, y - 4), 102, 9, WHT, 6.5)
        p.flare((x + 20, y + 4), 56, 8, COL, .6, 6, lean=.5)
        for i in range(5):
            p.dash(p.rng.uniform(-.8, .8), 130, p.rng.uniform(150, 180), 9, INK, tail=.9)
    elif f == 3:
        p.cloud((x - 52, y - 44), 46, 7, WHT, 6)
        p.cloud((x + 46, y - 52), 40, 7, WHT, 6)
        p.cloud((x + 6, y + 48), 50, 7, COL if v else WHT, 6)
        for i in range(4):
            a = p.rng.uniform(-.9, .9)
            p.drop(polar(p.c, a, p.rng.uniform(140, 170)), a, 16, 8, COL if i % 2 else INK)
    else:
        for a, l, r in ((-2.4, 96, 22), (-.75, 112, 18), (1.2, 98, 24), (.2, 132, 14)):
            p.cloud(polar(p.c, a + .2 * v, l), r, 6, WHT, 5, curls=False)
    return p


BOOK = {"hit": (hit, 5, 2, False)}
