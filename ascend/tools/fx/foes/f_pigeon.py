"""닭둘기: a city pigeon that lives on chips. A ball of a chest, a head like a pea on top of it, a wing far too small, two bars on it.
Its legs are the game's (they walk); a body here ends 8 px above the floor."""
from foebase import *
import foebase

Z = .88                                            # it was sketched larger


def small(q):
    return dict(q, x=q.get("x", 0) * Z, y=q.get("y", 0) * Z, k=q.get("k", 1) * Z)


def form(p, pts, fill=WHT, lw=LINE, sharp=(), **q):
    foebase.form(p, pts, fill, lw, sharp, **small(q))


def ln(p, pts, w, head, tail, **q):
    foebase.ln(p, pts, w * .95, head=head, tail=tail, **small(q))


def beak(p, x, y, deg=0.0, gape=0.0):
    if gape:
        form(p, [(-1, 1), (9.5, 3 + gape), (0, 5 + gape * .6)], GRY, 2.6, (0, 1, 2), x=x, y=y, deg=deg)
    form(p, [(-1, -4.4), (6, -3), (12, 2.2), (5, 3), (-1, 3)], GRY, 2.8, (0, 2, 4), x=x, y=y, deg=deg)


def folded(p, dx=0.0, dy=0.0, deg=0.0):
    """The wing laid on its side, with its two bars."""
    form(p, [(6, -34), (6, -23), (-4, -15), (-18, -13), (-37, -14), (-28, -23), (-17, -35), (-4, -40)], GRY, 3.3, (4,), x=dx, y=dy, deg=deg)
    for a in (((-6, -34), (-6, -26), (-11, -18)), ((-15, -31), (-16, -25), (-21, -17.5))):
        ln(p, a, 4.6, head=.12, tail=.2, x=dx, y=dy, deg=deg)


def tail(p, dx=0.0, dy=0.0, deg=0.0):
    form(p, [(-14, -28), (-39, -19), (-43, -8), (-14, -11)], WHT, 3.4, (0, 1, 2, 3), x=dx, y=dy, deg=deg)


def walk(f, v):
    """0 head drawn in · 1 head thrown forward"""
    p = pg(92, 68, 31 + f * 5 + v, 4)
    j = [0, .9][v]
    tail(p)
    if f == 0:
        form(p, [(11, -53), (23, -49), (33, -38 + j), (35, -24), (25, -11), (8, -7), (-10, -9), (-22, -17), (-22, -30 - j), (-13, -43), (-5, -51), (-5, -60 + j), (2, -66), (10, -64), (13, -58)])
        folded(p)
        ln(p, [(-1, -51), (6, -48.5), (12, -51)], 2.6, head=.2, tail=.3)
        beak(p, 12, -59, 6)
    else:
        form(p, [(22, -48), (30, -43), (36, -34 + j), (35, -21), (25, -10), (8, -7), (-10, -9), (-22, -17), (-22, -30 - j), (-12, -42), (2, -47), (8, -52), (10, -60 + j), (18, -64), (26, -60), (26, -53)])
        folded(p)
        ln(p, [(9, -48.5), (16, -45), (22, -46.5)], 2.6, head=.2, tail=.3)
        beak(p, 25, -56, 10)
    return p


def peck(f, v):
    p = pg(104, 54, 45, 10)
    tail(p, 10, -14, 34)
    form(p, [(30, -9), (22, -5), (7, -7), (-9, -14), (-18, -27), (-16, -41), (-4, -51), (12, -52), (26, -43), (35, -31), (43, -23), (47, -14), (42, -7), (35, -6)])
    folded(p, -2, 0, 24)
    ln(p, [(29, -11), (31, -18), (38, -22)], 2.6, head=.2, tail=.3)
    beak(p, 43, -9, 76)
    return p


def up_wing(p, x, y, deg, k=1.0, fill=GRY):
    form(p, [(9, 2), (12, -14), (8, -30), (-2, -43), (-8, -35), (-16, -40), (-18, -30), (-27, -30), (-24, -20), (-18, -7), (-10, 3), (0, 7)], fill, 3.3, (3, 4, 5, 6, 7), x=x, y=y, deg=deg, k=k)


def fly(f, v):
    """0 it squats and lifts its wings · 1 wings up · 2 wings down"""
    p = pg(106, 74, 51 + f * 5, 18)
    if f == 0:
        up_wing(p, 6, -34, 34, .72, WHT)
        tail(p, 3, 6, 10)
        form(p, [(26, -36), (34, -30), (38, -19), (31, -7), (12, -2), (-10, -3), (-24, -11), (-23, -24), (-11, -34), (4, -37), (11, -46), (20, -51), (28, -47), (29, -41)])
        up_wing(p, -9, -21, -30, .78)
        beak(p, 27, -43, 18)
        return p
    if f == 1:
        up_wing(p, 8, -34, 36, .84, WHT)
    tail(p, 2, 3, 16)
    form(p, [(32, -35), (37, -26), (33, -13), (18, -4), (-1, -4), (-17, -11), (-22, -22), (-13, -34), (4, -41), (17, -43), (22, -50), (31, -52), (37, -46), (37, -39)])
    ln(p, [(-8, -5), (-18, 1), (-26, 0)], 3.2, head=.1, tail=.2)
    ln(p, [(2, -3), (-7, 4), (-16, 4.5)], 3.2, head=.1, tail=.2)
    if f == 1:
        up_wing(p, -4, -26, 6, .92)
    else:
        form(p, [(12, -29), (11, -16), (4, -3), (-7, 8), (-10, 1), (-17, 5), (-18, -5), (-27, -5), (-23, -15), (-14, -25), (-1, -32)], GRY, 3.3, (3, 4, 5, 6, 7))
        for a in (((0, -24), (-3, -15), (-9, -7)), ((-9, -21), (-13, -14), (-18, -8))):
            ln(p, a, 4.2, head=.12, tail=.2)
    beak(p, 36, -44, 8)
    return p


def pant(f, v):
    """Down again and done for: head thrown back, beak open, both wings on the floor."""
    p = pg(104, 66, 71, 12)
    tail(p, 1, 9, -6)
    form(p, [(14, -30), (33, -31), (43, -19), (45, -4), (37, -6), (34, 1), (27, -5), (12, -14)], WHT, 3.3, (3, 4, 5))
    form(p, [(12, -51), (25, -46), (34, -34), (33, -17), (22, -3), (5, .5), (-13, -2), (-24, -12), (-24, -27), (-16, -40), (-9, -48), (-10, -57), (-4, -64), (5, -64), (10, -57)])
    form(p, [(-1, -35), (1, -22), (-5, -8), (-12, 4), (-17, -3), (-23, 4), (-26, -5), (-34, -2), (-32, -14), (-24, -29), (-12, -39)], GRY, 3.3, (3, 4, 5, 6, 7))
    ln(p, [(-8, -49), (1, -46), (11, -49.5)], 2.6, head=.2, tail=.3)
    beak(p, 7, -60, -38, 5)
    return p


def mess(f, v):
    """What it drops: 0 falling · 1 it has landed · 2 it runs out"""
    p = pg(48, 17, 81 + f, 17)
    if f == 0:
        form(p, [(0, -13), (4.5, -3), (6, 4), (0, 9), (-6, 4), (-4, -4)], WHT, 3.0, (0,))
        dab(p, .3, 3.4, 2.2)
        return p
    big = [0, 1.0, .62][f]
    o = []
    for i, r in enumerate((20, 9, 16, 8, 21, 10, 14, 8, 22, 9, 17, 8, 15, 9)):
        a = TAU * i / 14 + .2
        o.append((math.cos(a) * r * big, math.sin(a) * r * .62 * big))
    form(p, o, WHT, 3.0)
    dab(p, .5, 0, 3.6 * big)
    if f == 2:
        for x, y, r in ((-17, 4, 2.4), (16, -5, 2.8), (13, 7, 1.9)):
            disc(p, x, y, r, lw=2.4, sq=.7)
    return p


BOOK = {"pigeon": (walk, 2, 2, False), "pigeon_peck": (peck, 1, 1, False), "pigeon_fly": (fly, 3, 1, False), "pigeon_pant": (pant, 1, 1, False),
        "pigeon_mess": (mess, 3, 1, False)}
