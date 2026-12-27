"""A red puddle that stays on the ground (World.hazard_pool): frame 0 = the wet floor, 1 = its edge. Radius 1 = what hurts."""
from foebase import *


def pool(f, v):
    p = pg(112, 56, 70 + v, 56)
    g = np.random.default_rng(700 + v)
    n = 13
    a0 = g.uniform(0, TAU)
    out = []
    for i in range(n):
        a = a0 + TAU * (i + g.uniform(-.2, .2)) / n
        d = 50 * (1.035 if i % 2 else .965) * (1 + g.uniform(-.022, .022))
        out.append((math.cos(a) * d, math.sin(a) * d))
    o = sm(P(p, out), 10)
    if f == 0:
        p.poly(o, INK)
    else:
        p.poly(o, INK)
        k = [(i, j) for i, j in out]
        p.poly(sm(P(p, [(x * .91 + (-1.1 if v != 1 else 1), y * .91 - 1) for x, y in k]), 10), OFF)
        for x, y, r in [(-16, -14, 3.4), (12, 6, 4.4), (19, -17, 2.4), (-9, 19, 2.8)]:
            q = P(p, [(x * (1 if v != 1 else -1), y * (1 if v != 2 else -1))])[0]
            p.stroke([(q[0] - r * U * 1.5, q[1]), (q[0], q[1] + r * U * .5), (q[0] + r * U * 1.5, q[1] - r * U * .2)], 2.6 * U, INK, .3, .4, n=30)
    return p


BOOK = {"pool": (pool, 2, 3, False)}
