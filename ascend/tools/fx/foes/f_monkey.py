"""바나나투수: a monkey who has watched too much baseball. Cap, big ears, bandy legs, a tail with a will of its own.

His arms are not in the drawing: they are as long as he is and the game bends them (juggling, scratching, the wind-up, the
throw, the catch). SHOULDER in monkey.gd says where they hang on, for each pose."""
from foebase import *


def spot(p, u, v, r, col=INK, **q):
    p.blot(P(p, [(u, v)], **q)[0], r * U, col, .07)


def head(p, x, y, deg, v=0):
    q = dict(x=x, y=y, deg=deg)
    j = v * .8
    # skull, near ear, and the snout with half his face in it
    form(p, [(-12, -2), (-11.5, -10), (-4, -15), (5, -14.5), (11, -8), (11, 1), (6, 8), (-3, 9.5), (-10, 5)], **q)
    form(p, [(-8, -4.5), (-13, -10.5), (-20.5, -9 - j), (-23, -1.5), (-18, 4 + j), (-10.5, 3)], WHT, 3.4, **q)
    wet(p, [(-12, -3.4), (-15.4, -6.2), (-18.6, -4), (-18, .2), (-13.2, .6)], GRY, **q)
    form(p, [(-3.4, 6), (0, .6), (7, -1.4), (13.6, -2), (19.6, 1), (21.4, 7), (17.4, 12.4), (8, 14.6), (0, 12.6)], GRY, 3.4, **q)
    ln(p, [(1.6, 7), (6, 10.6), (13, 10.4), (19.4, 5.4)], 3.0, head=.25, tail=.1, n=30, **q)
    spot(p, 15.2, .8, 1.2, **q)
    spot(p, 18.6, 2.2, 1.1, **q)
    # the cap, worn low
    form(p, [(-12.8, -6), (-13.4, -14), (-6, -20.6), (3, -20), (10.4, -13), (11.4, -8), (0, -9.4)], INK, 2.0, sharp=(0, 5), **q)
    form(p, [(4, -11.4), (15, -13.6), (24.6, -11), (25.4, -7.8), (16, -7.6), (6, -6.4)], INK, 2.0, **q)
    spot(p, -2, -20.8, 2.1, **q)
    ln(p, [(-8, -10), (-7.6, -14.6), (-3.4, -17.6)], 2.4, WHT, n=20, **q)


def foot(p, x, y, deg=0, k=1.0):
    form(p, [(-5, .4), (-5.5, -4), (0, -6), (7, -4.6), (10.5, -1.6), (9, .6)], WHT, 3.2, x=x, y=y, deg=deg, k=k)


def torso(p, pts):
    form(p, pts)


def body(f, v):
    p = pg(108, 86, 131 + f * 5 + v)
    j = [0, 1.2][v]
    if f == 0:                                    # he stands about on bandy legs
        limb(p, [(-8, -19), (-19, -14), (-30, -18), (-36, -29 - j), (-31, -38 - j), (-24, -35), (-27, -29)], 3.8)
        limb(p, [(-6, -19), (-15, -12), (-9, -3)], 4.8)
        limb(p, [(4, -19), (14, -12), (8, -3)], 4.8)
        foot(p, -9, 0)
        foot(p, 9, 0)
        torso(p, [(-8, -40), (3, -41), (8.5, -32), (10 + j * .5, -22), (5, -15), (-5, -15), (-11, -21), (-11.5, -31)])
        ln(p, [(-2, -20.5), (2.4, -19), (6, -21.5)], 2.4)
        head(p, 0, -52, 0, v)
    elif f == 1:                                  # the wind-up: all of him on the back leg, the other knee under his chin
        limb(p, [(-15, -20), (-28, -16), (-38, -22), (-41, -34 - j), (-34, -41), (-29, -35), (-34, -31)], 3.8)
        limb(p, [(-10, -20), (-15, -11), (-11, -3)], 4.8)
        foot(p, -12, 0)
        torso(p, [(-16, -42), (-5, -43.5), (1, -35), (1, -24), (-5, -17), (-14, -17.5), (-19, -25), (-20, -35)])
        limb(p, [(-3, -23), (13, -36 - j), (19, -19)], 4.8)
        foot(p, 20, -15 - j, 20)
        head(p, -9, -55, -10, v)
    else:                                         # thrown: he hangs over the front leg, the other flies up behind
        limb(p, [(-15, -27), (-26, -27), (-32, -36), (-28, -46 - j), (-20, -45), (-22, -38)], 3.8)
        limb(p, [(-11, -23), (-21, -14), (-35, -16 - j)], 4.8)
        foot(p, -38, -16 - j, 112)
        limb(p, [(2, -20), (16, -17), (13, -3)], 4.8)
        foot(p, 14, 0)
        torso(p, [(0, -42), (9, -38), (11, -29), (4, -21), (-6, -17), (-15, -20), (-17, -28), (-10, -37)])
        head(p, 12, -46, 16, v)
    return p


def banana(f, v):
    """0 whole, 1 its skin on the floor"""
    p = pg(50, 20, 151 + f, 18)
    if f == 0:
        form(p, [(-17, -8), (-13.5, -8.6), (-9.5, -1.6), (0, 2.4), (10, -1), (16, -7.5), (18.6, -6), (16, 3), (8, 9), (-3, 10), (-12, 5.4), (-16, -1.6)], GRY, 3.2, sharp=(0, 6))
        form(p, [(-18, -11), (-14.6, -12), (-13.4, -7.6), (-16.8, -6.4)], INK, 1.4)
        ln(p, [(-10, 3), (-1, 6.4), (9, 4)], 2.2)
    else:
        form(p, [(-2, -9), (3, -9), (6, -3), (15, -1), (19, 4), (9, 5), (2, 3), (-3, 9), (-9, 9), (-6, 3), (-17, 3), (-17, -1), (-6, -3)], GRY, 3.0, sharp=(4, 8, 10))
        dab(p, .4, -9.6, 2.4)
    return p


BOOK = {
    "monkey": (body, 3, 2, False),
    "monkey_banana": (banana, 2, 1, False),
}
