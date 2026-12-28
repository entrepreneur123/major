"""바꿔치기: a fox on two legs with a leaf on his forehead, as foxes wear it who can be somewhere else in a moment. A nose like a letter
opener, eyes nearly shut with cunning, a tail as big as he is; his parcel, that ticks; and the puff of smoke in which he goes.
(Body: feet on (0, 0); tail: its root; leaf, parcel, puff: the middle.)"""
from foebase import *


def ears(p, x, y, deg):
    q = dict(x=x, y=y, deg=deg)
    form(p, [(-9.6, -6), (-12.4, -22), (-1.6, -12)], WHT, 3.3, (1,), **q)
    form(p, [(1, -11.6), (7, -23.4), (9.4, -7)], WHT, 3.3, (1,), **q)
    form(p, [(-8.8, -10), (-10.4, -17), (-4.8, -11.8)], INK, .6, (1,), **q)
    form(p, [(3.6, -11.8), (6.6, -18.4), (7.6, -9.6)], INK, .6, (1,), **q)


def head(p, x, y, deg, mouth):
    q = dict(x=x, y=y, deg=deg)
    ears(p, x, y, deg)
    form(p, [(-12.6, -2), (-9.6, -10.6), (0, -13.6), (9, -10), (15.6, -4), (28, -.6), (28.4, 3.4), (16, 6.6), (7, 11), (-3, 10.6), (-10.6, 6)], WHT, 3.5, **q)
    form(p, [(25, -2.6), (29.6, -3), (32, .4), (28.8, 3), (25, 1.6)], INK, .9, **q)
    if mouth == 0:                                                              # a grin right back to the ear
        ln(p, [(23, 4), (14, 5.4), (6.6, 4), (3.4, .4)], 2.4, head=.2, tail=.3, **q)
    else:
        form(p, [(11, 3), (19, 3.4), (18, 10.4), (12.4, 11)], INK, .9, **q)
    for u, w in ((17, -.6), (20.6, .6)):
        p.blot(P(p, [(u, w)], **q)[0], .75 * U, INK, .05)


def body(f, v):
    """0 on his way, bent forward on his toes · 1 upright, both paws together before his chest: the trick · 2 hands up: it has gone wrong"""
    p = pg(96, 88, 961 + f * 5 + v)
    if f == 0:
        form(p, [(-9, -12), (-13, -21), (-9.6, -33), (0, -42), (8, -42), (11, -34), (9.4, -22), (8, -12), (0, -9.6)], WHT)
        wet(p, [(4, -38.6), (8.6, -37), (7.6, -23), (5.6, -13.8), (1, -12.8), (1.6, -26)], GRY)
        ln(p, [(-6, -30), (0, -26.6), (8.6, -29.4), (13.6, -27)], 3.4, head=.05, tail=.05)
        head(p, 8, -48, 4, 0)
    elif f == 1:
        form(p, [(-9.6, -12), (-12.6, -22), (-10, -36), (-3, -45), (6, -45), (10.6, -36), (10.6, -22), (8, -12), (0, -9.6)], WHT)
        wet(p, [(3.4, -42), (8, -40), (9, -24), (6.6, -13.6), (1.6, -12.6), (1.6, -28)], GRY)
        ln(p, [(-7.6, -35), (1, -28.6), (12, -34)], 3.4, head=.05, tail=.05)
        form(p, [(10, -31.4), (10.4, -41), (13.4, -44.4), (16.4, -41), (16.6, -31.6), (13.4, -29)], WHT, 2.7, (2,))
        head(p, 3, -53, -5, 0)
    else:
        form(p, [(-9.6, -12), (-13, -22), (-11.6, -36), (-6, -44), (3, -44.6), (8.6, -36), (9.6, -22), (8, -12), (0, -9.6)], WHT)
        wet(p, [(.6, -41), (5.6, -39), (7.6, -24), (6.4, -13.6), (1.6, -12.6), (0, -28)], GRY)
        ln(p, [(-9, -36), (-17.6, -43), (-19, -53)], 3.4, head=.05, tail=.05)
        ln(p, [(6, -36), (16.4, -38), (22, -46)], 3.4, head=.05, tail=.05)
        head(p, -2, -54, -20, 1)
    return p


def tail(f, v):
    """The brush, its root on (0, 0), standing up behind him: a white tip"""
    p = pg(86, 58, 981 + f, 14)
    d = (0, 4)[f]
    o = [(3, 1), (-8, 4), (-20, 1), (-29, -10), (-31 - d, -25), (-26 - d * 1.5, -38), (-17 - d * 2, -49), (-15 - d, -36), (-11, -27), (-8, -15), (-1, -7)]
    form(p, o, GRY, 3.6, (6,))
    wet(p, [(-29 - d, -29), (-24 - d, -32), (-20 - d, -27.6), (-14.4 - d * .7, -32.6), (-15.4 - d, -37), (-17.4 - d * 2, -46), (-25 - d * 1.5, -37)], WHT, (0, 1, 2, 3, 5))
    ln(p, [(-10, -1.6), (-18, -5), (-23, -13)], 2.2, head=.3, tail=.5)
    return p


def leaf(f, v):
    """The leaf from his forehead, its stalk on (0, 0)"""
    p = pg(30, 21, 991, 8)
    form(p, [(0, 1), (-7, -3.4), (-8, -10), (-1.6, -15.6), (6.6, -11.4), (7, -3.6)], GRY, 2.7, (0, 3))
    ln(p, [(0, 3), (-.4, -4), (-1.2, -11)], 1.8, head=.05, tail=.5)
    return p


def parcel(f, v):
    """A parcel tied with string, and a fuse where the bow should be"""
    p = pg(48, 36, 995 + v, 9)
    ln(p, [(1, -20), (-2.6, -26), (3, -29.6), (8.4, -27.6)], 2.6, head=.05, tail=.1)
    form(p, [(-14.4, -18.6), (0, -20), (14, -19), (15, -9), (14, 1.6), (0, 2.4), (-14.6, 1.4), (-15.4, -9)], WHT, 3.4, (0, 2, 4, 6))
    ln(p, [(-14.6, -9.4), (0, -8.6), (14.6, -9.4)], 2.3, head=.05, tail=.05)
    ln(p, [(-1, -19), (.4, -9), (-.6, 1)], 2.3, head=.05, tail=.05)
    form(p, [(0, -19), (-6.6, -23.4), (-7.4, -18.4)], WHT, 2.3)
    form(p, [(0, -19), (7, -22.4), (7, -17.8)], WHT, 2.3)
    return p


def puff(f, v):
    """The smoke he goes in: 0 a clap of it · 1 it opens · 2 what is left"""
    p = pg(88, 44, 1001 + f, 44)
    if f == 2:
        for x, y, r in ((-20, -4, 6), (17, 7, 7), (3, -20, 5)):
            disc(p, x, y, r, WHT, 2.8)
        return p
    k = (.8, 1.12)[f]
    form(p, [(-28, 5), (-32, -8), (-22, -18), (-16, -28), (-2, -29), (6, -34), (19, -28), (22, -17), (32, -9), (30, 5), (23, 13), (14, 24), (0, 23), (-10, 29), (-22, 20), (-23, 11)], WHT, 3.4, (0, 2, 4, 6, 8, 10, 12, 14), k=k)
    ln(p, [(-12, -4), (-4, -11), (6, -7), (5, 2), (-2, 3)], 2.6, head=.3, tail=.5, k=k)
    if f == 1:
        ln(p, [(12, 8), (18, 4), (18, -4)], 2.2, head=.3, tail=.5, k=k)
    return p


def nut(f, v):
    """An acorn out of the parcel, its middle on (0, 0)"""
    p = pg(44, 24, 1021, 22)
    form(p, [(-6.6, -2), (0, -3), (6.8, -2), (6, 6), (.6, 12.6), (-5.6, 6)], WHT, 3, (4,))
    form(p, [(-9.4, -1.6), (-8.4, -7.6), (0, -10.4), (8.6, -7.4), (9.6, -1.4), (0, -.2)], GRY, 3, (0, 4))
    ln(p, [(0, -10), (1.4, -14.4)], 2.8, head=.05, tail=.05)
    return p


BOOK = {"fox": (body, 3, 1, False), "fox_tail": (tail, 2, 1, False), "fox_leaf": (leaf, 1, 1, False), "fox_parcel": (parcel, 1, 1, False), "fox_puff": (puff, 3, 1, False), "fox_nut": (nut, 1, 1, False)}
