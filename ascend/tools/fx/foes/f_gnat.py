"""앵앵이: a mosquito too fat to fly that drinks through a bendy straw. Drawn round the middle of its body (it hangs in the air),
only the drawing of it stuck in the floor stands on the tip of its straw. While it flies its straw is a drawing of its own: it dangles."""
from foebase import *

Z = .77                                            # it was sketched larger: a swarm must leave room for the hero


def straw(p, pts, bend=None, w=7.8, stripes=(), full=True):
    """Its nose: a striped drinking straw, open in front. `bend` = (x, y, deg): where it has its folds."""
    c = P(p, pts, k=Z)
    p.stroke([(x + .8, y + 1.2) for x, y in c], w * U, INK, press=[(0, 1), (1, 1)], rough=.02, n=60)
    p.stroke(c, w * U, INK, press=[(0, 1), (1, 1)], rough=.02, n=60)
    p.stroke(c, (w - 4.7) * U, WHT, press=[(0, 1), (.95, 1), (.951, 0), (1, 0)] if full else [(0, 1), (1, 1)], rough=.02, n=60)
    for x, y, a in stripes:
        p.poly(P(p, [(-1.7, -1.7), (.8, -1.7), (1.8, 1.7), (-.7, 1.7)], x * Z, y * Z, a), INK)
    if bend:
        x, y, a = bend
        for i in (-.5, .5):
            p.stroke(P(p, [(i * 4.0, -4.8), (i * 4.0, 5.0)], x * Z, y * Z, a), 2.3 * U, INK, press=[(0, 1), (1, 1)], n=12)


def legs(p, rows):
    for r in rows:
        ln(p, r, 2.4, head=.04, tail=.12, k=Z)


def fold(p, pts):
    ln(p, pts, 2.7, head=.2, tail=.3, k=Z)


def head(p, x, y, r=7.3):
    disc(p, x * Z, y * Z, r, lw=3.4)


def belly(p, pts):
    form(p, pts, lw=3.5, k=Z)


def body(f, v):
    j = [0, 1.0][v]
    p = pg(82, 30, 21 + f * 5 + v, 32)
    if f == 0:                                     # it hangs there: all of it is belly, and it pulls the rest down
        legs(p, [[(-12, 14), (-23, 20 - j), (-21, 35)], [(-3, 17), (-10, 27), (-5, 38 - j)], [(5, 10), (16, 17 + j), (13, 33)]])
        belly(p, [(10, -9), (13, 1 + j), (9, 12), (-2, 20), (-15, 20 + j), (-24, 11), (-23, -1 - j), (-13, -9), (0, -14)])
        fold(p, [(-20, 0), (-13.5, 8), (-15, 18)])
        fold(p, [(-8, -8), (-1.5, 5), (-4, 17)])
        head(p, 9, -11)
    elif f == 1:                                   # it takes aim: belly drawn in, legs pulled up, the straw dead straight
        legs(p, [[(-12, 9), (-23, 13), (-24, 22 + j)], [(-4, 11), (-11, 19), (-7, 27)], [(5, 7), (10, 15 + j), (4, 22)]])
        straw(p, [(12, 0), (26, 0), (47, 0)], (23, 0, 0), stripes=[(30.5, 0, 0), (37.5, 0, 0)])
        belly(p, [(8, -8), (11, 2 + j), (4, 11), (-10, 14), (-24, 11), (-31, 2 + j), (-26, -7), (-13, -12), (-1, -12)])
        fold(p, [(-22, -6), (-17, 2), (-19, 10)])
        fold(p, [(-10, -9), (-5, 1), (-7, 12)])
        head(p, 9, -4)
    else:                                          # it shoots: one long drop with a straw in front, its legs trail behind
        legs(p, [[(-12, 4), (-26, 9), (-43, 6 + j)], [(-6, 6), (-20, 16), (-36, 16 - j)]])
        straw(p, [(10, 0), (24, 0), (49, 0)], stripes=[(28, 0, 0), (35, 0, 0), (41.5, 0, 0)])
        belly(p, [(10, -6), (11, 3), (0, 8.5), (-14, 8), (-28, 2 + j), (-41, -4), (-27, -8.5), (-10, -10.5), (1, -10.5)])
        fold(p, [(-15, -7), (-11, 0), (-14, 6)])
        head(p, 9, -3, 7.0)
    return p


def nose(f, v):
    """The straw while it dangles: it swings from its face. (0, 0) = where it goes in."""
    p = pg(52, 13, 37, 26)
    straw(p, [(0, 0), (9, -2), (16, 0), (19, 6), (23.5, 24)], (14.2, .6, 40), stripes=[(20.2, 10.5, 72), (22, 17, 72)])
    return p


def stuck(f, v):
    """Head down, its straw in the floor and folded up, everything else in the air. (0, 0) is the hole."""
    p = pg(66, 60, 41 + f * 3 + v)
    j = [0, 2.4][f]
    legs(p, [[(-12, -38), (-25, -40 + j), (-31, -54 - j)], [(6, -40), (20, -39), (27, -52 + j)], [(3, -47), (16, -52 - j), (18, -68)]])
    straw(p, [(-4, -26), (5.5, -20.5), (-4, -14.5), (4.5, -8.5), (0, 1)], full=False)
    for a in ((-8, 0, -17, -5), (8, 0, 16, -5.5), (-9, 4, -18, 3.6), (9, 4, 17, 3.6)):
        ln(p, [(a[0], a[1]), (a[2], a[3])], 2.4, head=.1, tail=.5, k=Z)
    belly(p, [(5, -34), (10, -44 + j), (6, -58), (-5, -65), (-18, -61 + j), (-23, -49), (-17, -37), (-6, -31)])
    fold(p, [(-20, -52), (-8, -49), (6, -54)])
    head(p, -5, -31, 7.6)
    return p


def wing(f, v):
    """Its wings, faster than the eye: one petal in a line, the rest a smear. (0, 0) = where they grow."""
    p = pg(64, 36, 61 + f * 3, 22)
    a = [-6, 34, 66][f]
    for k, w in ((-24, 10.5), (25, 9.5)):
        q = P(p, [(-3, 0), (-14, -4), (-31, -1)], deg=a + k, k=Z)
        p.stroke(q, w * U, COL, head=.5, tail=.3, dry=.5, n=60)
    form(p, [(0, 1), (-8, -7), (-21, -10.5), (-32, -5), (-30, 3), (-15, 5)], sharp=(0,), lw=3.0, deg=a, k=Z)
    return p


BOOK = {"gnat": (body, 3, 2, False), "gnat_nose": (nose, 1, 1, False), "gnat_stuck": (stuck, 2, 1, False), "gnat_wing": (wing, 3, 1, False)}
