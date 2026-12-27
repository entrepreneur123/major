"""좀도둑: a bent little burglar in a mask; his thin arms and legs, his cap and his sack hang on him by the game's springs."""
from foebase import *

J = [(0, 0), (.8, -.7), (-.7, .7)]


def _guy(p, v=0, face=0):
    """him from the hip (0, 0) up, standing straight: one bent bean with a cloth over the eyes (cap, arms and legs are the game's)"""
    j, i = J[v]
    # the two ends of the knot fly behind his head
    for a in ([(-7, -33), (-13, -37 + i), (-19, -34.6)], [(-7, -32), (-13, -31), (-17.4, -26.6 + i)]):
        ln(p, a, 4.4, head=.1, tail=.3)
    form(p, [(7, -1), (0, 1.2), (-7, -2), (-10.4 + j, -10), (-10.6, -20), (-10, -31), (-5, -40), (5, -44 + i), (15.6, -41.4), (21, -34), (20.6, -25.4), (15, -20), (9.4, -16.4), (9.4, -8)])
    form(p, [(-9.4, -35.4), (4, -38), (20.4, -36), (21.6, -30), (16.4, -26.6), (10.4, -28.6), (5, -26.4), (-1.6, -27.8), (-10, -30.4)], INK, 1.0)
    if face == 0:
        ln(p, [(7, -23), (12.4, -20.8), (17.6, -24.4)], 2.7, head=.1, tail=.2)
    elif face == 1:
        form(p, [(5.6, -24), (12, -22.6), (18.6, -25.4), (17.6, -19), (12.4, -16.4), (7, -18)], WHT, 2.4)
        ln(p, [(7, -20.6), (12.4, -19.4), (17.6, -21.8)], 1.9, head=.05, tail=.05)
    else:
        # his tongue hangs out of the front of him: he is bent double then, so that way is down
        form(p, [(9.4, -22.8), (15, -24.4), (23.6, -21.6), (26.4, -17), (22, -13.6), (14.6, -16.6)], GRY, 2.8)


def guy(f, v):
    """0 he grins, 1 with all his teeth, 2 the tongue out"""
    p = pg(74, 56, 221 + v * 5 + f * 11, 10)
    _guy(p, v, f)
    return p


def cap(f, v):
    """his cap: it lies on his head and no more than that (the page's middle = where it sits)"""
    p = Page(132, 84, 236, (56, 58), 100)
    form(p, [(-12.6, 1), (-11, -7), (-1, -12.6), (10.6, -11.4), (16.6, -5.6), (29, -2.4), (28.6, 1.4), (16, 1), (0, -1.4)], GRY, 3.2, (6,))
    ln(p, [(16, -5), (8, -4), (1, -5.4)], 2.4, head=.1, tail=.4)
    return p


def hand(f, v):
    """0 a paw, 1 a hand that wants something; the arm comes from the left"""
    p = Page(48, 44, 246 + f, None, 100)
    if f == 1:
        for a in (-.75, 0, .75):
            ln(p, [(0, 0), (7.6 * math.cos(a), 7.6 * math.sin(a))], 3.3, head=.05, tail=.1)
    disc(p, 0, 0, 3.7, WHT, 2.8)
    return p


def flop(f, v):
    """0 flat on his face, 1 where is he? (his legs are the game's)"""
    if f == 0:
        p = pg(96, 34, 271)
        form(p, [(28, -1.6), (4, -1), (-18, -1.4), (-25, -6), (-22, -13), (-8, -16.6), (6, -18), (12, -24.6), (22, -27.4), (31, -23.4), (34.6, -14), (33.6, -6)])
        form(p, [(9.6, -22), (22, -21.4), (34.6, -13.6), (34.8, -5.6), (24, -8), (12, -14.6)], INK, 1.2)
        limb(p, [(12, -7), (24, -3.4), (36, -1.8)], 4.2)
        for a in (-.5, 0, .5):
            ln(p, [(39, -2.4), (39 + 6.4 * math.cos(a), -2.4 + 6 * math.sin(a) * .7)], 3.2, head=.05, tail=.1)
        disc(p, 38, -2.4, 3.7, WHT, 2.8)
    else:
        p = pg(92, 46, 276)
        ln(p, [(4, -29), (-2, -33), (-8, -31)], 4.4, head=.1, tail=.3)
        form(p, [(24, -4), (8, -1.4), (-18, -1.4), (-25, -6), (-22, -13), (-8, -16), (2, -19), (4.6, -28), (11, -36), (21, -39), (31, -35.4), (36, -27), (35, -18), (29, -12)])
        form(p, [(4.4, -30.6), (18, -33), (34.6, -31), (36.6, -25), (31, -21.6), (25, -23.6), (19.6, -21.4), (12, -22.8), (4, -25)], INK, 1.0)
        ln(p, [(20, -15.6), (25, -18), (30.4, -16)], 2.7, head=.1, tail=.2)
        for x, y in ((12, -8), (3, -7)):
            limb(p, [(x, y), (x + 12, -4), (x + 24, -1.8)], 4.2)
            disc(p, x + 26, -2.6, 3.7, WHT, 2.8)
    return p


def sack(f, v):
    """his sack, hanging from its neck (the page's middle): 0 nothing in it yet, 1 full"""
    p = Page(124, 142, 281 + f, (64, 34), 100)
    if f == 0:
        form(p, [(3, -1), (6.6, 6), (10.4, 17), (8, 27), (0, 29.6), (-8, 28), (-9.4, 17), (-6, 6), (-3, -1)], GRY, 3.4)
        ln(p, [(-2.4, 8), (-3.6, 16), (-1, 22)], 2.4)
    else:
        form(p, [(3.4, -1), (8, 5), (17, 10), (22, 20), (19.6, 32), (22, 36), (14, 42), (2, 43.6), (-9, 41.6), (-18, 35), (-17, 28), (-20.6, 19), (-15, 9.6), (-7, 5), (-3.4, -1)], GRY, 3.4)
        ln(p, [(-3, 7), (-8, 12), (-10, 20)], 2.6)
    form(p, [(-6, -3.4), (-7.6, -9.6), (-2.4, -7.6), (0, -11.4), (3, -7.6), (8, -9), (6, -3), (0, -1)], GRY, 3.0)
    ln(p, [(-5.4, -2), (0, -.4), (5.6, -1.6)], 4.4, head=.1, tail=.1)
    return p


def star(f, v):
    """what is in it: the skill he took off you (two drawings, it twinkles)"""
    p = Page(76, 76, 291 + f)
    o = []
    for i in range(10):
        a = -math.pi / 2 + TAU * i / 10 + (.1, -.12)[f] + p.rng.uniform(-.05, .05)
        r = (10.6 if i % 2 == 0 else 5.0) * p.rng.uniform(.95, 1.06)
        o.append((math.cos(a) * r, math.sin(a) * r))
    p.poly_ink([(p.c[0] + x * U, p.c[1] + y * U) for x, y in o], WHT, 5.6)
    for i in range(5):
        a = -math.pi / 2 + TAU * (i + .5) / 5 + (.1, -.12)[f]
        p.dash(a, 24 + 3 * f, 33 + 2 * f, 5.4, INK, head=.2, tail=.5)
    return p


BOOK = {"thief": (guy, 3, 2, False), "thief_cap": (cap, 1, 1, False), "thief_hand": (hand, 2, 1, False), "thief_flop": (flop, 2, 1, False),
        "thief_sack": (sack, 2, 1, False), "thief_star": (star, 2, 1, False)}
