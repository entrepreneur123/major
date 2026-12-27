"""뿔났소: a bull who is furious before anybody has done anything. All hump and forehead, a ring in his nose, a tail that will not keep
still. The middle tone is his horns (the game turns them red when he means it). His legs and his tail are the game's: they walk, scrape, swish.
His HEAD is a drawing of its own, hung on his neck at (23, -46): it nods, tosses, goes down and is thrown up while the body does something else."""
from foebase import *


def tail(p, pts):
    ln(p, pts, 3.4, head=.05, tail=.05)
    x, y = pts[-1]
    a, b = pts[-2]
    d = math.degrees(math.atan2(y - b, x - a))
    form(p, [(-2.5, -1.5), (3, -4.4), (12, -1), (4, 4.2), (-2.5, 1.6)], INK, 1.0, (2,), x=x, y=y, deg=d)


def horn(p, x, y, deg, k=1.0):
    """From his poll forward and up to a point (drawn for a head that hangs at 50 degrees)."""
    form(p, [(-1, -3.4), (9, -5), (19, -9), (28, -21), (26, -5.5), (17, 2.4), (4, 4.4)], GRY, LINE, (3,), x=x, y=y, deg=deg - 50, k=k)


def ring(p, x, y, r, a0, a1):
    p.stroke(ring_pts(P(p, [(x, y)])[0], r * U, a0, a1, 1.0, 13), 2.7 * U, INK, .08, .08, n=50)


def head(p, x, y, deg, k=1.0, tongue=False):
    """His poll at (x, y), his long face falling away at `deg` (90 = nose straight down)."""
    q = dict(x=x, y=y, deg=deg, k=k)
    form(p, [(-8, -3), (-3, -11), (8, -12.5), (20, -8.5), (28, -9), (36, -8.5), (39.5, -1), (37, 7), (29, 9), (18, 10), (8, 14), (-4, 12)], **q)
    p.blot(P(p, [(33.5, -3)], **q)[0], 1.9 * U, INK, .07)                 # nostril
    if not tongue:
        ln(p, [(36.5, 4.4), (31, 3.6), (25, 5.4)], 2.4, **q)              # mouth
    form(p, [(-10, -4), (-4, -13), (5, -15), (3, -11), (10, -9.5), (2, -7), (6, -3), (-3, -2.5)], INK, .8, (2, 4, 6), **q)      # forelock
    c = P(p, [(42.5, 2)], **q)[0]
    ring(p, (c[0] - p.c[0]) / U, (c[1] - p.c[1]) / U, 4.4, deg - 200, deg + 100)


def bull(f, v):
    """The body he stands, walks and paws with"""
    p = pg(90, 72, 21 + v * 5)
    j = [0, .8, -.7][v]
    form(p, [(-38, -28), (-37, -40 + j * .4), (-26, -45), (-12, -46 - j * .5), (-2, -55), (9, -60 + j * .5), (21, -56), (29, -42), (26, -26), (16, -15), (1, -13), (-14, -17), (-27, -14), (-35, -18)])
    ln(p, [(-24, -37), (-17, -28), (-22, -19)], 3.0)
    return p


def gallop(f, v):
    """0 gathered: his back is a bow and all four legs are under him, 1 stretched out long"""
    p = pg(100, 78, 26 + f * 5)
    if f == 0:
        form(p, [(-33, -25), (-34, -38), (-26, -48), (-14, -54), (-2, -60), (10, -63), (21, -58), (28, -44), (25, -29), (16, -18), (3, -18), (-10, -21), (-21, -13), (-30, -15)])
        ln(p, [(-20, -40), (-13, -31), (-18, -21)], 3.0)
    else:
        form(p, [(-44, -31), (-42, -42), (-30, -45), (-15, -43), (-3, -51), (9, -57), (22, -54), (31, -41), (29, -25), (19, -14), (3, -11), (-14, -15), (-30, -17), (-40, -21)])
        ln(p, [(-29, -38), (-22, -30), (-28, -21)], 3.0)
    return p


def skull(f, v):
    """His head, round the point it hangs on (0, 0)."""
    p = pg(108, 50, 24, 46)
    horn(p, -6, -7, 44, .9)
    form(p, [(-4, 0), (-14, -6), (-22, -2), (-17, 5), (-7, 7)], WHT, 3.2, (2,))      # ear
    head(p, 0, 0, 50, 1.14)
    horn(p, -3, -5, 50)
    return p


def dazed(f, v):
    """Sat down on his own brakes, his tongue out."""
    p = pg(122, 82, 41)
    limb(p, [(8, -22), (17, -12), (25, -2)], 4.4)
    limb(p, [(2, -20), (8, -10), (13, -1.6)], 4.4)
    for x, y in ((26, -2), (14, -1.6)):
        form(p, [(-3, -4), (4, -3), (6, 2.5), (-3, 2.5)], INK, .8, x=x, y=y)
    horn(p, 9, -51, 30, .85)
    form(p, [(-36, -10), (-34, -25), (-23, -40), (-9, -52), (3, -54), (15, -47), (20, -34), (13, -20), (0, -10), (-9, -1.6), (-24, 0), (-33, -2)])
    ln(p, [(-18, -29), (-8, -21), (-10, -11)], 3.0)
    ln(p, [(-12, 1), (-3, 1), (5, 1)], 4.4, head=.1, tail=.1)
    form(p, [(11, -42), (0, -47), (-7, -42), (-2, -35), (9, -35)], WHT, 3.2, (2,))
    form(p, [(33, -20), (41, -20), (43, -9), (39, -3.6), (34, -8)], WHT, 3.0)
    head(p, 14, -43, 42, 1.06, True)
    horn(p, 11, -47, 40, .95)
    return p


def side_horn(p, s, x, y, k=1.0):
    form(p, [(s * -2, -3.6), (s * 9, -5), (s * 17, -11), (s * 21, -26), (s * 25, -9), (s * 18, 2.4), (s * 1, 4.4)], GRY, LINE, (3,), x=x, y=y, k=k)


def front(f, v):
    """Head on: when the lane comes down the page."""
    p = pg(92, 84, 51)
    form(p, [(-30, -28), (-27, -48), (-14, -61), (1, -65), (15, -61), (27, -47), (30, -28), (25, -15), (12, -12), (0, -11), (-12, -12), (-25, -16)])
    ln(p, [(-19, -50), (-12, -56), (-4, -58)], 3.0)
    form(p, [(-12, -40), (-22, -41), (-30, -34), (-22, -28), (-11, -31)], WHT, 3.2, (2,))
    form(p, [(12, -40), (22, -42), (30, -35), (22, -28), (11, -31)], WHT, 3.2, (2,))
    form(p, [(-14, -49), (0, -53), (14, -49), (17, -38), (11, -21), (12.5, -11), (7, -4), (0, -3), (-7, -4), (-12.5, -11), (-11, -21), (-17, -38)])
    side_horn(p, -1, -11, -47)
    side_horn(p, 1, 11, -47, 1.04)
    form(p, [(-9, -54), (0, -57), (9, -54), (6, -47), (3, -49), (0, -43), (-3, -49), (-6, -46)], INK, .8, (3, 4, 5, 6, 7))
    dab(p, -5.6, -13, 1.9)
    dab(p, 5.6, -13, 1.9)
    ring(p, 0, -5, 5.2, -20, 200)
    return p


def rear(f, v):
    """From behind: when the lane goes up the page."""
    p = pg(92, 84, 61)
    side_horn(p, -1, -12, -51)
    side_horn(p, 1, 12, -51)
    form(p, [(-29, -28), (-27, -44), (-16, -56), (0, -60), (16, -56), (27, -44), (29, -28), (24, -14), (11, -11), (0, -15), (-11, -11), (-24, -14)])
    ln(p, [(-1, -33), (1, -25), (0, -16)], 3.0)
    tail(p, [(0, -45), (8, -51), (16, -46), (17, -36)])
    return p


def puff(f, v):
    """What comes out of his nose: 0 thick, 1 opened up, 2 the last of it"""
    p = pg(32, 16, 71 + f, 16)
    if f == 0:
        form(p, [(-8, 1), (-3, -5), (4, -5.5), (8.5, 0), (4, 5), (-3, 4)], WHT, 3.0)
    elif f == 1:
        form(p, [(-9, 2), (-6, -4), (-1, -4.5), (3, -8), (9, -3), (8, 3.5), (2, 4), (-2, 7.5), (-7, 6)], WHT, 2.8)
        ln(p, [(0, 1), (4, 0), (4.5, -3)], 2.2)
    else:
        ln(p, [(-8, 3), (-6, -4), (0, -4)], 3.0)
        ln(p, [(3, 6), (8, 3), (7, -3)], 3.0)
    return p


BOOK = {"charger": (bull, 1, 2, False), "charger_run": (gallop, 2, 1, False), "charger_head": (skull, 1, 1, False), "charger_dazed": (dazed, 1, 1, False),
        "charger_front": (front, 1, 1, False), "charger_rear": (rear, 1, 1, False), "charger_puff": (puff, 3, 1, False)}
