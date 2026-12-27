"""코찔찔이: a lump of a kid behind a nose that has been running since autumn."""
from foebase import *
from toys_cards import tear

J = [(0, 0), (.8, -.8), (-.8, .7)]


def _nose(p, x, y, deg=0.0, k=1.0, holes=1):
    """the nose: the biggest thing about him"""
    form(p, [(-9, 7.6), (-12.5, 0), (-9, -8), (0, -11), (9, -9.6), (14.6, -3), (14, 5), (8, 9.6), (-1, 10)], GRY, x=x, y=y, deg=deg, k=k)
    for hole in ((7.4, 4.6), (-.6, 5.8))[:holes]:
        p.blot(P(p, [hole], x=x, y=y, deg=deg, k=k)[0], 2.4 * U, INK, .07)
    ln(p, [(-3, -6.4), (2, -7.4), (6.4, -5.6)], 2.6, WHT, x=x, y=y, deg=deg, k=k)


def _hair(p, x, y, deg=0.0):
    """three hairs his mother could not comb down"""
    for a in ([(0, 1), (-3.4, -6), (-9, -8.6)], [(1.6, 1), (1.4, -7), (-2, -12.4)], [(3.4, 1), (6.4, -5), (7.4, -9.6)]):
        ln(p, a, 3.6, x=x, y=y, deg=deg, head=.05, tail=.5)


def body(f, v):
    """0 stands there, 1 breathes in, 2 lets go, 3 sits and wipes"""
    j, i = J[v]
    if f == 0:
        p = pg(80, 76, 121 + v * 5)
        _hair(p, -1, -54.4 + i)
        form(p, [(17, -6.4), (2, -5), (-13, -5.6), (-23, -11), (-24.4 + j, -22), (-20.4, -36), (-14, -48), (-2, -55 + i), (10, -53.6), (18.6, -45), (22, -32), (22.4 + j, -17)])
        ln(p, [(-13, -27), (-17.4, -20), (-15.4, -12.6), (-10.6, -12)], 3.4, head=.08, tail=.3)
        ln(p, [(0, -13.4), (4.4, -15.6), (8.4, -13.4), (12.6, -15.4)], 2.9, head=.1, tail=.2)
        _nose(p, 15, -29.4 + i * .5, 4)
    elif f == 1:
        p = pg(88, 86, 141)
        _hair(p, -21, -58, -34)
        # all of it chest: the head has gone back over the shoulders, the nose looks at the ceiling
        form(p, [(18, -6), (2, -5), (-13, -5.6), (-23.6, -12), (-26, -26), (-30.6, -39), (-30, -52), (-20.6, -60), (-8.6, -59), (1.6, -52), (12.4, -46), (24, -37), (30, -24), (27.4, -12)])
        form(p, [(4, -43.4), (11, -43.6), (14.4, -38), (12, -31.6), (5, -31), (.6, -36)], INK, 1.0)
        form(p, [(4.6, -34.6), (8, -36), (11.4, -33.4), (8, -31.6)], GRY, 1.0)
        _nose(p, -2, -56.6, -58, 1.0, 2)
        ln(p, [(9, -12.4), (18.4, -13), (23.4, -20)], 2.8)
        ln(p, [(-15, -30), (-21, -23), (-19, -14)], 3.4, head=.08, tail=.3)
    elif f == 2:
        p = pg(104, 72, 151)
        _hair(p, -6, -46, 34)
        # thrown forward over its own toes, more mouth than face
        form(p, [(20, -5), (0, -5), (-16, -6.4), (-26, -14), (-27, -27), (-20, -39), (-7, -47), (9, -49.6), (24, -47), (33, -39), (37, -29.6), (27, -28), (24, -21), (30, -15.4), (40, -13.6), (39, -6.4), (31, -4.4)])
        form(p, [(37, -29), (24, -31.4), (11, -27.6), (6, -18), (10, -9.6), (22, -7.4), (39, -8.4), (38.6, -13), (28.6, -14), (22.4, -21), (26.6, -27.4)], INK, 1.0)
        form(p, [(11, -10.6), (13, -16.6), (22, -15.6), (31, -10.6), (22, -8.8)], GRY, 1.6)
        _nose(p, 29, -39.6, -14)
        ln(p, [(-11, -26), (-17.6, -21), (-19, -13)], 3.4, head=.08, tail=.3)
    else:
        p = pg(92, 68, 161)
        _hair(p, -5, -44.6, -8)
        # he has sat down where he stood
        form(p, [(16, -2.4), (0, -1.6), (-16, -2), (-26, -7), (-27, -17), (-22, -31), (-15, -41), (-4, -46), (8, -44.6), (17, -37), (21.4, -26), (22, -10)])
        for x, k in ((25, 1.0), (12.6, 1.06)):
            form(p, [(-7, 0), (-7.4, -8), (-3, -12.4), (3, -11.6), (6.4, -5.6), (6, 0), (0, 1)], WHT, 3.3, x=x, y=-.6, k=k)
        _nose(p, 14, -26, 8)
        # the whole arm goes along under it
        limb(p, [(-15, -22), (-8, -13.4), (2, -13.6), (12, -18.6)], 5.0)
        form(p, [(9, -15.4), (9.4, -21.6), (15, -24.4), (21, -21.6), (21.6, -15.6), (15.6, -12.4)], WHT, 3.2)
    return p


def drop(f, v):
    """what hangs from it, from the nose down"""
    p = Page(48, 68, 171, (24, 12), 100)
    form(p, [(0, -1), (3, 5), (6.6, 11.6), (5.4, 18), (0, 20.6), (-5.4, 18), (-6.6, 11.6), (-3, 5)], WHT, 2.9, (0,))
    ln(p, [(-2.6, 11), (-2.4, 15)], 2.0, GRY)
    return p


def spray(f, v):
    """HA-CHOO: from the nose (left edge) to the right, three pictures"""
    p = Page(200, 176, 181 + f, (14, 88), 170)
    c = p.c
    if f == 0:
        # one wet lump of air
        p.shape(sm([(c[0] + x, c[1] + y) for x, y in [(0, 0), (26, -14), (50, -34), (62, -26), (84, -44), (92, -24), (116, -20), (104, -4), (124, 8), (100, 18), (104, 38), (80, 30), (62, 40), (50, 24), (24, 14)]], 7, (0,)), WHT, 4.4)
        for a, r0, r1 in ((-.22, 34, 78), (.05, 40, 92), (.26, 34, 70)):
            p.dash(a, r0, r1, 6, COL, head=.2, tail=.6)
    for i in range((0, 9, 7)[f]):
        a = -.58 + 1.16 * (i + .5) / (9 if f == 1 else 7) + p.rng.uniform(-.05, .05)
        r = (112 + 34 * (i % 2) if f == 1 else 142 + 18 * (i % 2)) * (1 - .2 * abs(a) / .6)
        w = p.rng.uniform(6.4, 9.6) * (1 if f == 1 else .7)
        q = polar(c, a, r)
        tear(p, q[0] - c[0], q[1] - c[1], a, w, w * (3.4 if f == 1 else 2.2), WHT, 3.4)
    if f == 1:
        for i in range(6):
            a = -.52 + 1.04 * (i + .5) / 6 + p.rng.uniform(-.04, .04)
            p.dash(a, p.rng.uniform(24, 40), p.rng.uniform(66, 92), p.rng.uniform(4, 6.5), INK if i % 2 else COL, head=.25, tail=.7)
    return p


BOOK = {"sneezer": (body, 1, 3, False), "sneezer_in": (lambda f, v: body(1, v), 1, 1, False), "sneezer_out": (lambda f, v: body(2, v), 1, 1, False),
        "sneezer_wipe": (lambda f, v: body(3, v), 1, 1, False), "sneezer_drop": (drop, 1, 1, False), "sneezer_spray": (spray, 3, 1, False)}
