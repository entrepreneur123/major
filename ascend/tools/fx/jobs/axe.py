"""집행자: a log splits. The head comes down across the way of the blow, wide and black, and splinters jump out of the split."""
from brush import *

TINT = (58, 47, 107)


def sliver(p, q, t, l, w, fill, lw=4.4):
    """A torn splinter of wood: long, one end snapped off in teeth, the other run out to a point."""
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    R = p.rng.uniform
    P = [(-.5, -.5), (-.1, -.62), (.3, -.34), (.62, -.06 + R(-.2, .2)), (.24, .3), (-.12, .42), (-.44, .5), (-.3, .2), (-.62, .12), (-.36, -.12), (-.7, -.3)]
    p.poly_ink([(q[0] + d[0] * l * a + n[0] * w * b, q[1] + d[1] * l * a + n[1] * w * b) for a, b in P], fill, lw)


def hit(f, v):
    p = Page(370, 350, 40 * v + f, (146, 175))
    x, y = p.c
    b = 8 if v else 0
    if f == 0:
        p.stroke([(x - 16, y - 124), (x + 16 + b, y - 24), (x - 2, y + 104)], 72, INK, .25, .5, .05)
        p.stroke([(x - 10, y - 104), (x + 12 + b, y - 20), (x + 2, y + 78)], 36, WHT, .3, .5, .05)
    elif f in (1, 2):
        g = f - 1
        p.stroke([(x - 22, y - 134), (x + 20 + b, y - 26), (x - 8, y + 124 + 8 * g)], 70 - 12 * g, INK, .22, .72, .07, dry=.35 + .3 * g, tines=5)
        p.stroke([(x - 10, y - 108), (x + 16 + b, y - 22), (x + 2, y + 76)], 36 - 14 * g, COL, .35, .65, .07, dry=.2)
        if g == 0:
            p.stroke([(x - 2, y - 78), (x + 17 + b, y - 18), (x + 8, y + 40)], 13, WHT, .4, .6)
        for i, (a, l) in enumerate(((-.62, 98), (-.05, 122), (.5, 92), (2.55, 70), (3.6, 78))):
            a += p.rng.uniform(-.1, .1)
            p.dash(a, 26 + 26 * g, l + 14 * g, 24 - 5 * g, INK, head=.1, tail=.9, dry=.3 * g)
            if i < 3:
                p.dash(a, 40 + 26 * g, l - 14 + 14 * g, 9, COL, head=.2, tail=.8)
    elif f == 3:
        p.stroke([(x - 24, y - 134), (x + 22, y - 86), (x + 34, y - 26)], 32, INK, .3, .8, dry=.9, tines=4)
        p.stroke([(x + 8, y + 24), (x - 2, y + 76), (x - 22, y + 122)], 28, INK, .2, .8, dry=.8, tines=3)
        for i, (a, l, k) in enumerate(((-.74, 116, 40), (-.12, 140, 50), (.42, 116, 33), (.86, 100, 25), (2.5, 90, 28), (3.65, 96, 36))):
            a += p.rng.uniform(-.09, .09)
            sliver(p, polar((x, y), a, l), a + p.rng.uniform(-.55, .55), k, k * .3 + 4, COL if i % 2 else WHT)
    else:
        p.stroke([(x - 8, y - 136), (x + 22, y - 112), (x + 36, y - 80)], 11, INK, .3, .8, dry=.9)
        for i, (a, l, k) in enumerate(((-.78, 138, 24), (-.14, 164, 30), (.46, 134, 20), (2.45, 108, 17), (3.7, 114, 22))):
            a += p.rng.uniform(-.09, .09)
            sliver(p, polar((x, y), a, l), a + p.rng.uniform(-1.2, 1.2), k, k * .26 + 2, WHT if i % 2 else INK, 3.4)
    return p


BOOK = {"hit": (hit, 5, 2, False)}
