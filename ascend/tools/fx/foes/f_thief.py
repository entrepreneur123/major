"""좀도둑: a bent little burglar on thin legs (the game draws the legs and swings the sack), a cap, a mask, somebody else's things."""
from foebase import *

J = [(0, 0), (.8, -.7), (-.7, .7)]


def _guy(p, x, y, deg, v=0, grin=1, cap=0.0):
    """him from the hip (x, y) up: one bent bean, a cloth over the eyes, a cap pulled down on it"""
    j, i = J[v]
    q = dict(x=x, y=y, deg=deg)
    # the two ends of the knot fly behind his head
    for a in ([(-7, -33), (-13, -37 + i), (-19, -34.6)], [(-7, -32), (-13, -31), (-17.4, -26.6 + i)]):
        ln(p, a, 4.4, head=.1, tail=.3, **q)
    form(p, [(7, -1), (0, 1.2), (-7, -2), (-10.4 + j, -10), (-10.6, -20), (-10, -31), (-5, -40), (5, -44 + i), (15.6, -41.4), (21, -34), (20.6, -25.4), (15, -20), (9.4, -16.4), (9.4, -8)], **q)
    form(p, [(-9.4, -35.4), (4, -38), (20.4, -36), (21.6, -30), (16.4, -26.6), (10.4, -28.6), (5, -26.4), (-1.6, -27.8), (-10, -30.4)], INK, 1.0, **q)
    form(p, [(-10.6, -37 - cap), (-9, -45 - cap), (1, -50.6 - cap), (12.6, -49.4 - cap), (18.6, -43.6 - cap), (31, -40.4 - cap), (30.6, -36.6 - cap), (18, -37 - cap), (2, -39.4 - cap)], GRY, 3.2, (6,), **q)
    ln(p, [(18, -43 - cap), (10, -42 - cap), (3, -43.4 - cap)], 2.4, head=.1, tail=.4, **q)
    if grin == 1:
        ln(p, [(7, -23), (12.4, -20.8 if deg < 20 else -21.4), (17.6, -24.4)], 2.7, head=.1, tail=.2, **q)
    elif grin == 2:
        form(p, [(5.6, -24), (12, -22.6), (18.6, -25.4), (17.6, -19), (12.4, -16.4), (7, -18)], WHT, 2.4, **q)
        ln(p, [(7, -20.6), (12.4, -19.4), (17.6, -21.8)], 1.9, head=.05, tail=.05, **q)


def _at(q, x, y):
    a = math.radians(q["deg"])
    return q["x"] + x * math.cos(a) - y * math.sin(a), q["y"] + x * math.sin(a) + y * math.cos(a)


def _hand(p, x, y, r=3.7):
    disc(p, x, y, r, WHT, 2.8)


def _open(p, x, y):
    """a hand that wants something"""
    for a in (-.7, 0, .7):
        ln(p, [(x, y), (x + 7 * math.cos(a), y + 7 * math.sin(a))], 3.2, head=.05, tail=.1)
    _hand(p, x, y)


def guy(f, v):
    """0 on tiptoe, 1 runs, 2 snatches, 3 out of breath, 4 flat on his face"""
    if f == 0:
        p = pg(92, 80, 221 + v * 5)
        _guy(p, -6, -13, 7, v)
        # two paws held up in front of him: nobody hears a thing
        d = J[v][1]
        for pts, h in (([(-1, -22), (7, -12.6), (17, -17 + d)], (20.4, -13.6 + d)), ([(5, -24), (17, -21), (27, -31 - d)], (30.8, -28 - d))):
            limb(p, pts, 4.2)
            _hand(p, *h)
    elif f == 1:
        p = pg(100, 78, 241 + v * 5)
        _guy(p, -13, -14, 24, v)
        # one arm rows, the other one keeps the sack on his shoulder
        limb(p, [(-2, -25), (6, -15), (17, -16)], 4.2)
        _hand(p, 20, -16.6)
    elif f == 2:
        p = pg(124, 72, 251)
        for pts, h in (([(4, -30), (24, -27), (40, -31)], (44, -31)), ):
            limb(p, pts, 4.2)
            _open(p, *h)
        _guy(p, -17, -13, 42, 0, 2)
        limb(p, [(-10, -17), (4, -6.6), (20, -7), (35, -13)], 4.2)
        _open(p, 39, -13)
    elif f == 3:
        p = pg(100, 62, 261)
        # hands on his knees, the tongue out, the cap about to fall
        limb(p, [(2, -23), (8, -15), (3, -8)], 4.2)
        _guy(p, -19, -15, 66, 0, 0, 1.6)
        form(p, [(13, -13), (19, -13.6), (21, -6), (17, -2.6), (13, -5.4)], GRY, 2.8)
        limb(p, [(-6, -20), (-1, -11), (-9, -6.4)], 4.2)
        _hand(p, -9.6, -5.6)
    else:
        p = pg(116, 50, 271)
        # face down, arms out, the feet have not landed yet
        for a in ([(-22, -9), (-33, -10), (-37, -22)], [(-20, -7), (-31, -4), (-41, -13)]):
            limb(p, a, 4.4)
            ln(p, [a[-1], (a[-1][0] - 5, a[-1][1] - 3)], 4.2, head=.05, tail=.12)
        form(p, [(28, -1.6), (4, -1), (-18, -1.4), (-25, -6), (-22, -13), (-8, -16.6), (6, -18), (14, -24), (25, -23.4), (32, -15), (32.6, -6)])
        form(p, [(12, -20.6), (24, -20), (32.6, -13), (33, -5.6), (24, -8), (13, -14)], INK, 1.2)
        form(p, [(6.6, -18.6), (9, -29), (20, -34), (30, -29), (33.6, -21), (43.6, -14), (41, -11), (30, -16.6), (18, -20)], GRY, 3.4, (6,))
        ln(p, [(33, -21), (25, -21.6), (17, -24)], 2.5, head=.1, tail=.4)
        limb(p, [(12, -7), (24, -3.4), (36, -1.8)], 4.2)
        for a in (-.5, 0, .5):
            ln(p, [(39, -2.4), (39 + 6.4 * math.cos(a), -2.4 + 6 * math.sin(a) * .7)], 3.2, head=.05, tail=.1)
        _hand(p, 38, -2.4)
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


BOOK = {"thief": (guy, 1, 2, False), "thief_run": (lambda f, v: guy(1, v), 1, 2, False), "thief_grab": (lambda f, v: guy(2, v), 1, 1, False),
        "thief_pant": (lambda f, v: guy(3, v), 1, 1, False), "thief_flop": (lambda f, v: guy(4, v), 1, 1, False),
        "thief_sack": (sack, 2, 1, False), "thief_star": (star, 2, 1, False)}
