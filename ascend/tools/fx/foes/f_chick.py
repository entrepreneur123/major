"""삐약이: what comes out of the egg of the hen, and the egg. It keeps the lid of its shell on as a hat."""
from foebase import *


def zig(p, pts, w=2.4):
    p.stroke(P(p, pts), w * U, INK, press=[(0, .8), (1, .8)], n=80)


def chick(f, v):
    """0 its wing hangs · 1 its wing is up: it runs, it hops, it falls. Its hat is a drawing of its own: it does not sit fast."""
    p = pg(52, 36, 31 + v + 7 * f, 7)
    j = [0, .7][v]
    form(p, [(12, -17), (13.5, -9 + j), (7, -4), (-4, -3.6), (-12, -8), (-13.5, -17 - j), (-9, -25), (0, -28), (8.5, -25)], lw=3.4)
    if f == 0:
        form(p, [(-5, -14), (-10, -15), (-17, -10), (-10, -6.5), (-5, -8)], GRY, 2.6, (2,))
    else:
        form(p, [(-4, -11), (-6, -16), (-13, -22), (-20, -21.5), (-17, -14), (-10, -8.5)], GRY, 2.6, (3,))
    form(p, [(12, -17), (19, -13.5), (12.5, -10.5)], GRY, 2.4, (0, 1, 2))
    return p


def hat(f, v):
    """The lid of its shell. (0, 0) = the middle of its rim, on top of its head."""
    p = pg(34, 16, 35, 8)
    form(p, [(-12, 0), (-8, 2.5), (-4.5, -1), (0, 2), (4, -1.5), (8, 1.5), (11.5, -1.5), (7.5, -8.5), (0, -11), (-8, -8.5)], lw=3.0, sharp=(0, 1, 2, 3, 4, 5, 6))
    return p


def egg(f, v):
    p = pg(42, 41, 41 + f, 9)
    form(p, [(0, -34), (8.5, -28), (13, -15), (10, -4), (0, 0), (-10, -4), (-13, -15), (-8.5, -28)], lw=3.4)
    if f == 0:
        dab(p, -5, -18, 1.5)
        dab(p, 4, -23, 1.2)
        dab(p, 5, -9, 1.4)
    elif f == 1:
        zig(p, [(12, -19), (7, -15), (4, -21), (-1, -15), (-4, -19)])
        dab(p, 5, -7, 1.4)
    else:
        zig(p, [(12.5, -17), (7, -13), (4, -19), (-1, -12), (-5, -18), (-9, -13), (-12.5, -17)])
        p.poly(P(p, [(-6.5, -17), (-1, -11.5), (4.5, -18.5), (7.5, -13.2), (8, -22), (2, -26.5), (-5, -23.5)]), INK)
        zig(p, [(3, -26), (5, -30)])
    return p


BOOK = {"chick": (chick, 2, 2, False), "chick_hat": (hat, 1, 1, False), "chick_egg": (egg, 3, 1, False)}
