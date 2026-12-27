"""꺽다리: all legs and neck with a tiny head on top, and a straw longer than a man to spit with. (0, 0) = the middle of the head, or the end
of the straw he has in his mouth. His cheeks say how near the shot is."""
from foebase import *


def head(f, v):
    """0 nothing in his cheeks · 1 half full · 2 full to bursting · 3 all of it gone, sucked in · 4 gasping. He looks right; the mouth is at the front."""
    p = pg(56, 28, 121 + f * 3 + v, 22)
    if f in (0, 4):
        form(p, [(8.6, -2.6), (10.4, 1.2), (8.6, 4.8), (3.6, 8.6), (-3.6, 8.4), (-8, 3.6), (-8.4, -3.4), (-4.4, -8.6), (2, -9.6), (7, -7.4)], lw=3.5)
        if f == 4:
            p.blot(P(p, [(6.4, 3.6)])[0], 2.6 * U, INK, .08, 1.3)
    elif f == 1:
        form(p, [(8.4, -4), (12.4, -1.4), (15, 3.4), (12, 9.4), (4, 11.6), (-4.6, 10.4), (-9, 4.4), (-8.6, -3.4), (-4.4, -8.8), (2, -9.8), (6.8, -7.8)], lw=3.5)
        ln(p, [(2.6, 5.6), (5.4, 8), (9, 7.4)], 2.0)
    elif f == 2:
        form(p, [(7.6, -6.6), (14, -6.4), (19.4, .4), (17.6, 9.6), (9, 15.2), (-1.6, 14.6), (-9.4, 8.4), (-9.6, -1.6), (-5, -8.8), (1.6, -10.4), (5.4, -9.2)], lw=3.5)
        ln(p, [(-1, 6.4), (2.4, 10.6), (8, 11)], 2.2)
        ln(p, [(12.4, -2.4), (14.6, .4), (14.4, 3.6)], 1.9)
    else:
        form(p, [(8, -4.6), (9.6, -1.4), (12.6, .6), (12.6, 3.4), (8.6, 4.2), (5, 6), (3.4, 9), (-3.4, 8.8), (-8, 3.8), (-8.4, -3.4), (-4.4, -8.6), (2, -9.6), (6.6, -7.8)], lw=3.5)
        ln(p, [(.4, 1.4), (3.4, 3), (7, 2.6)], 2.0)
    # two hairs: they stand up when he is full of air
    hs = {0: ([(-1, -9), (-3, -14), (-8, -16)], [(1.6, -9.4), (1.4, -15), (-2.4, -19)]), 1: ([(-1, -9), (-2.6, -15), (-6, -18)], [(1.6, -9.4), (2.4, -16), (0, -21)]),
          2: ([(-1.4, -9.6), (-3, -16), (-5, -21.6)], [(1.4, -10), (2.6, -17), (2.4, -23.4)]), 3: ([(-1, -9), (-7, -13), (-13, -12)], [(1.6, -9.4), (-3, -16), (-10, -18)]),
          4: ([(-1, -9), (-5, -13), (-10, -11.4)], [(1.6, -9.4), (-1.4, -14.6), (-7, -16)])}[f]
    for h in hs:
        ln(p, h, 2.4, head=.1, tail=.7)
    return p


def straw(f, v):
    """The straw: from the mouth (0, 0) to its tip (94, 0), a little piece behind the mouth. It has a stripe running round it."""
    p = Page(118 * U, 18 * U, 131 + f, (14 * U, 9 * U), 100)
    form(p, [(-5, -3), (30, -3.3), (70, -3), (94, -3.4), (94.4, 3.2), (70, 2.9), (30, 3.2), (-5, 2.9)], WHT, 3.0, (0, 3, 4, 7))
    for x in range(8, 92, 14):
        p.poly(P(p, [(x, -2.6), (x + 5, -2.6), (x + 1.6, 2.6), (x - 3.4, 2.6)]), GRY)
    p.poly(P(p, [(88.4, -3.2), (94.4, -3.4), (94.4, 3.2), (88.4, 3)]), INK)
    return p


BOOK = {"sniper_head": (head, 5, 1, False), "sniper_straw": (straw, 1, 1, False)}
