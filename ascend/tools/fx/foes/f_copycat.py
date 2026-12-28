"""따라쟁이: a boy with a paper plate for a face and his mother's wrapping cloth for a cape. On the plate he has drawn the face of the one he
follows. In his fist a sparkler: burning (the game paints the star red), and burnt out. (0, 0) = the middle of the plate, the knot, the fist."""
from foebase import *


def plate(f, v):
    """The mask: a plate with a wavy rim, a mouth done with a crayon. 0 a line · 1 a big O: he is caught, or it has gone out"""
    p = pg(64, 31, 411 + f * 3 + v, 26)
    # his own hair stands up behind it
    for a, b in (((-7, -13), (-10.6, -21.6)), ((-1, -15), (-1.8, -24.4)), ((5, -14), (8, -22))):
        ln(p, [a, ((a[0] + b[0]) / 2 - 1.6, (a[1] + b[1]) / 2), b], 3.2, head=.1, tail=.55)
    q = []
    for i in range(18):
        a = math.tau * i / 18
        r = 16.6 if i % 2 else 14.9
        q.append((r * math.cos(a) * .97, r * math.sin(a)))
    form(p, q, WHT, 3.4)
    ln(p, [(-7.6, -10.4), (0, -12.6), (7.4, -10.2)], 1.6, GRY, .3, .3)
    ln(p, [(-10.6, 5), (-6, 9.8), (0, 11.6)], 1.6, GRY, .3, .3)
    ln(p, [(-15.6, .4), (-20.6, 1.4), (-22.6, -2)], 2.0, head=.1, tail=.3)          # the string it is tied on with
    if f == 0:
        ln(p, [(-1.6, 6.6), (3, 5.6), (8.4, 6.8)], 2.6, head=.1, tail=.15)
    else:
        disc(p, 3.6, 7, 3.2, WHT, 2.3)
    return p


def cape(f, v):
    """The cloth from its knot under his chin, blowing to the left: a hem with a stripe"""
    p = pg(92, 14, 421 + f, 42)
    d = [(0, 0, 0), (3.4, -4, 5), (-3, 4, -4.4)][f]
    form(p, [(3, -3), (-9, -4.6), (-21, -2 + d[0]), (-34, -4.6 + d[1]), (-37.6, 6 + d[1]), (-39.6, 19 + d[2]), (-28.6, 23 - d[1]), (-17, 24.6 + d[0]), (-7.4, 17 - d[2] * .4), (-1.6, 7)], GRY, 3.4, (3, 5))
    ln(p, [(-31.6, 1.6 + d[1]), (-33, 9 + d[1] * .6), (-34.4, 17 + d[2])], 2.6, WHT, .2, .2)
    ln(p, [(-11, 3), (-17, 9 + d[0]), (-19.6, 16 + d[0])], 2.2, head=.4, tail=.5)
    form(p, [(4.6, -2.4), (3.6, 3.4), (-1.6, 4.4), (-4, 0), (-1, -4.6)], WHT, 3.0)
    return p


def star(f, v):
    """The burning end of the sparkler: a star that is never the same twice"""
    p = pg(58, 29, 431 + v * 7, 29)
    r = [(23, 18, 21, 17, 24, 19, 21, 17, 22), (18, 23, 17, 22, 19, 24, 17, 21, 20), (21, 17, 24, 18, 20, 17, 23, 19, 24)][v]
    q = []
    for i in range(9):
        a = math.tau * i / 9 + v * .37
        q.append((r[i] * math.cos(a), r[i] * math.sin(a)))
        q.append((7.4 * math.cos(a + math.tau / 18), 7.4 * math.sin(a + math.tau / 18)))
    form(p, q, GRY, 2.6, tuple(range(0, 18)))
    p.blot(P(p, [(0, 0)])[0], 3.6 * U, WHT, .1)
    return p


def stick(f, v):
    """The sparkler: a wire, the fist on (0, 0). 0 new · 1 burnt: it hangs down, and smokes a little"""
    p = pg(56, 14, 441 + f, 14)
    if f == 0:
        limb(p, [(-5, 1), (22, -.6)], 2.3)
        limb(p, [(12, 0), (23, -.6)], 4.4)
    else:
        limb(p, [(-5, 1), (9, -1), (17, 1.6), (22, 7.6)], 2.3)
    return p


BOOK = {"copycat_plate": (plate, 2, 1, False), "copycat_cape": (cape, 3, 1, False), "copycat_star": (star, 1, 3, False), "copycat_stick": (stick, 2, 1, False)}
