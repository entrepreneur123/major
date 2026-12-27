"""윗집쿵쾅이: the man from the flat upstairs. A pear in an undershirt that has got too short, a tiny head, three-striped slippers.
His head, his legs and his arms are drawings of their own: the game walks him foot by foot, and his head comes after him."""
from foebase import *


def body(f, v):
    """the trunk; the hips are at y = -21, the neck at (1.5, -66)"""
    p = pg(78, 76, 210 + v * 3, 4)
    j, i = [(0, 0), (.8, -.6), (-.7, .7)][v]
    # shorts: the grey thing under the belly
    form(p, [(-25, -31), (25, -31), (27, -19), (24.5, -13), (4, -12.5), (1, -17), (-2.5, -12.5), (-23.5, -13), (-26.5, -20)], GRY, sharp=(4, 5, 6))
    # the pear
    form(p, [(6, -68), (14.5, -62), (20, -51), (28, -40 + i), (31.5 + j, -29), (24, -22.5), (4, -20.5), (-17, -22), (-28, -29), (-26 - j, -41), (-18, -52), (-13, -62), (-5, -68)])
    # the undershirt: a deep neck, and a hem that no longer meets the shorts
    ln(p, [(-6.5, -66), (-1, -56.5), (6, -56), (10.5, -64.5)], 2.6, head=.15, tail=.15)
    ln(p, [(-25, -35.5), (-6, -30.5), (14, -31), (29, -36.5)], 2.6, head=.12, tail=.2)
    dab(p, 10, -26, 1.5)
    return p


def head(f, v):
    """far too small, with two hairs; it sits on its neck (the page's foot)"""
    p = pg(38, 34, 225, 8)
    q = dict(x=-1.5, y=66)
    ln(p, [(-1.5, -83), (-3, -89), (2, -90.5)], 2.0, head=.1, tail=.6, **q)
    ln(p, [(2, -84), (3, -89), (8, -89)], 2.0, head=.1, tail=.6, **q)
    form(p, [(1, -85), (9, -83.5), (12.5, -76), (10, -67.5), (2, -65.5), (-6, -68), (-8, -76), (-5, -83)], lw=3.4, **q)
    ln(p, [(4.5, -70), (8, -70.6), (10.5, -69.6)], 1.9, head=.2, tail=.2, **q)
    return p


def leg(f, v):
    """hung from the hip (the page's middle): 0 standing on it, 1 lifted for a step, the slipper hanging off the heel,
    2 up for the stamp: the knee far out at his side, the slipper over the floor; 3 on its way there;
    4 reaching forward, 5 left behind, on its toes"""
    p = pg(66, 24, 230 + f, 26) if f not in (2, 3) else pg(110, 26, 230 + f, 26)
    if f == 0:
        form(p, [(-7, -5), (7, -5), (7.5, 8), (7, 16), (-6.5, 16), (-7.5, 7)], sharp=(0, 1))
        x, y, a = 3.5, 17.5, 0
    elif f == 2:
        form(p, [(8, -13), (24, -16.5), (36, -15), (43, -7), (43.5, 3), (42, 12), (30, 13), (28.5, 5), (25, 2.5), (8, 5)], sharp=(0, 9))
        form(p, [(2, -11), (18, -16), (28, -16.6), (29.5, -7), (28.5, 2.6), (18, 4.6), (2, 7)], GRY, sharp=(0, 2, 4, 6))
        x, y, a = 38, 14.5, 9
    elif f == 3:
        form(p, [(8, -11), (20, -12.5), (30, -8), (34, 1), (33, 14), (20.5, 15), (18.5, 7), (8, 6)], sharp=(0, 7))
        form(p, [(2, -10), (13, -13), (21, -12.6), (22.5, -4), (19, 6.4), (10, 7.4), (2, 7)], GRY, sharp=(0, 2, 4, 6))
        x, y, a = 29, 16.5, 13
    elif f == 4:
        form(p, [(-6, -6), (7, -5), (14, 4), (19.5, 15.5), (6.5, 16.5), (0, 8)], sharp=(0, 1))
        x, y, a = 16, 17.3, -3
    elif f == 5:
        form(p, [(-7, -5), (6, -6), (2, 5), (-4.5, 13), (-16, 13.5), (-13, 4)], sharp=(0, 1))
        x, y, a = -9.5, 15, 15
    else:
        form(p, [(-7, -5), (6, -6), (13, 0), (13, 9), (9.5, 14), (-2, 14.5), (-3, 8), (-6.5, 4)], sharp=(0, 1))
        x, y, a = 7.5, 15, 16
    # the slipper: a black slab with a black strap over the foot, three white stripes on it
    form(p, [(-10, -1.2), (10.5, -1.6), (12.5, .8), (10.5, 2.8), (-10.5, 2.8)], INK, 1.0, x=x, y=y, deg=a)
    form(p, [(-3.5, -1), (-1.5, -6.4), (5.5, -5.6), (10, -1)], INK, 1.6, (0, 3), x=x, y=y, deg=a)
    for k in (0, 2.7, 5.4):
        ln(p, [(k - 1.0, -5.0), (k + .2, -1.4)], 1.3, WHT, .1, .1, x=x, y=y, deg=a)
    return p


def arm(f, v):
    """from the shoulder (the page's middle): 0 hanging, 1 and 2 the hand on his belly, up and down, 3 thrown out"""
    p = pg(72, 36, 250 + f, 36)
    way = [[(0, 0), (-4.5, 11), (-1, 23)], [(0, 0), (-8, 13), (8, 17.5)], [(0, 0), (-7, 15), (7, 23)], [(0, 0), (-11, -1), (-20, -7)]][f]
    c = P(p, way)
    o = curve(c, 40)
    p.stroke(c, 11.6 * U, INK, press=[(0, .8), (.2, 1), (1, .9)], n=60)
    q = way[-1]
    disc(p, q[0], q[1], 5.6, lw=3.3)
    p.stroke(c, 5.4 * U, WHT, press=[(0, 1), (.5, 1), (1, 1)], n=60)
    for k in ((1.6, -2), (2.6, .6)) if f in (1, 2) else ():
        ln(p, [(q[0] + k[0], q[1] + k[1]), (q[0] + k[0] + 3.4, q[1] + k[1] + .4)], 1.7, head=.1, tail=.3)
    return p


BOOK = {"drummer": (body, 1, 3, False), "drummer_head": (head, 1, 1, False), "drummer_leg": (leg, 6, 1, False), "drummer_arm": (arm, 4, 1, False)}
