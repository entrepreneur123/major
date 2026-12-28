"""미끄덩: she cleans the alley and nobody walks on it before it is dry. A headscarf with two ears of a knot, flowered trousers as wide as they
are long, rubber gloves, and a mop that is taller than she is. (Body: feet on (0, 0); mop and gloves: the fist in the middle.)"""
from foebase import *


def flower(p, x, y, k=1.0):
    for i in range(5):
        a = math.tau * i / 5 + x
        dab(p, x + 2.7 * k * math.cos(a), y + 2.7 * k * math.sin(a), 1.7 * k)
    p.blot(P(p, [(x, y)])[0], 1.5 * k * U, WHT, .05)


def trousers(p, dx=0.0, w=0.0):
    form(p, [(-13 + dx, -37), (-19.6, -29), (-22.6 - w, -17), (-18, -8.4), (-9, -7), (-1, -10.4), (8, -7), (17.6, -8.6), (22 + w, -18), (18.4, -29.6), (13 + dx, -37)], WHT, 3.6)
    for x, y, k in ((-13, -24, 1.0), (-2.6, -30, .9), (4, -19, 1.05), (13.4, -27, .95), (-9.6, -13.6, .85), (13.6, -14.2, .85)):
        flower(p, x, y, k)


def top(p, dx, dy, deg):
    q = dict(x=dx, y=dy, deg=deg)
    form(p, [(-12.6, 2), (-14, -8), (-9.6, -16), (0, -18.6), (9.4, -16), (13.4, -8), (12.6, 2), (0, 4)], GRY, 3.5, (0, 6), **q)


def face(p, x, y, deg, open_):
    q = dict(x=x, y=y, deg=deg)
    # the knot at the back of the scarf, then the scarf, then what is left of the face
    form(p, [(-13, -2), (-21, -8.4), (-24.6, -4.6), (-17.4, 1), (-24, 5.6), (-19.6, 9.4), (-12, 3)], GRY, 3.0, (1, 4), **q)
    form(p, [(14, -2), (10.6, -11.6), (1, -16.4), (-9, -14), (-14.6, -5), (-13.6, 5), (-7, 12), (2, 13.4), (10, 10)], GRY, 3.4, **q)
    form(p, [(14.4, -3), (6.4, -7), (-1, -5.4), (-4.4, 1.6), (-1.6, 9), (4, 12.6), (11.4, 10.6), (15.6, 4)], WHT, 3.1, **q)
    if open_:
        form(p, [(5.4, 5.6), (10, 4), (13.4, 5.6), (11.4, 9.6), (7, 9.8)], INK, .8, **q)
    else:
        ln(p, [(5.6, 7.6), (9.4, 6), (13, 7.2)], 2.3, head=.2, tail=.2, **q)
    for u, w in ((-9, -8), (-3, -11.6), (5, -11)):
        p.blot(P(p, [(u, w)], **q)[0], 1.5 * U, WHT, .08)
    return p


def body(f, v):
    """0 on her way · 1 bent over the mop, she pushes · 2 upright, hands on her hips, and shouts"""
    p = pg(88, 86, 611 + f * 5 + v)
    if f == 0:
        trousers(p)
        top(p, 0, -37, 3)
        face(p, 3, -62, 3, False)
    elif f == 1:
        trousers(p, 2.4, 1.6)
        top(p, 5.6, -36, 27)
        face(p, 18.6, -55.6, 14, False)
    else:
        trousers(p, -1.6)
        top(p, -2.6, -37, -7)
        face(p, -2, -63, -9, True)
    return p


def mop(f, v):
    """The mop, her upper fist on (0, 0), its head to the right: strands, wet. 0 it is pushed (they trail) · 1 it hangs, or is wrung"""
    p = pg(138, 20, 621 + f, 20)
    limb(p, [(-26, 0), (47, 0)], 3.4)
    if f == 0:
        form(p, [(44, -9), (49, -13.6), (56, -12), (60.6, -15), (62.4, -8), (60, -3.6), (63.6, 1.4), (60.4, 6), (62.6, 12), (56, 12.4), (49, 14), (44, 9)], WHT, 3.3, (3, 6, 8))
    else:
        form(p, [(44, -7), (52, -10.6), (61, -9), (64.4, -5), (59.6, -2.6), (64.6, 1.6), (60.6, 4.6), (63, 9), (53, 10), (44, 7)], WHT, 3.3, (3, 5, 7))
    for y in (-6.4, -1.4, 4, 8):
        ln(p, [(46.4, y * .7), (52, y), (57.6, y * 1.06)], 2.0, head=.2, tail=.4)
    form(p, [(41, -8), (46, -8), (46, 8), (41, 8)], INK, 1.4, (0, 1, 2, 3))
    return p


def glove(f, v):
    """A rubber glove with a cuff, closed round the stick on (0, 0)"""
    p = pg(26, 12, 631, 14)
    form(p, [(-5.6, -4), (-1, -7), (5, -5.4), (7, 0), (4.6, 5.6), (-2, 6.4), (-6.4, 3)], WHT, 3.0)
    ln(p, [(1.6, -4), (3.4, .6), (2, 4)], 1.9, head=.2, tail=.3)
    return p


def shine(f, v):
    """What says that a floor is wet: two strokes of light on it, and a drop"""
    p = pg(56, 12, 641 + v * 3, 14)
    a = ((-17, 1), (6, -4), (14, 6))[v]
    ln(p, [(-20 + v * 3, 2), (-8, -2.4 + v), (6 + v * 4, .6)], 2.5, head=.35, tail=.5)
    ln(p, [(8 - v * 4, 6.4), (15, 4.6), (22 - v * 3, 6)], 2.0, head=.35, tail=.5)
    dab(p, a[0], a[1] - 2.6, 1.3)
    return p


BOOK = {"mop": (body, 3, 1, False), "mop_mop": (mop, 2, 1, False), "mop_glove": (glove, 1, 1, False), "mop_shine": (shine, 1, 3, False)}
