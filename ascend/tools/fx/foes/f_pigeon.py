"""닭둘기: a city pigeon that lives on chips. A ball of a chest, a head like a pea on top of it, a wing far too small, two bars on it.
Its legs are the game's (they walk); a body here ends 8 px above the floor. When it walks its head is a drawing of its own that is
welded to the shoulders (four of them, from drawn in to thrown forward), and when it flies its wings are."""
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
    """All of it but the head."""
    p = pg(92, 54, 31 + v, 4)
    j = [0, .9][v]
    tail(p)
    form(p, [(8, -49.5), (22, -48), (33, -38 + j), (35, -23), (25, -10.5), (8, -7), (-10, -9), (-22, -17), (-22, -30 - j), (-14, -42), (-4, -48)])
    folded(p)
    return p


def head(f, v):
    """0 drawn in ... 3 thrown forward. It is cut off below, open: its white lies over the line of the shoulders, so the two are one."""
    p = pg(84, 65, 37, -30)
    u = f / 3.0
    d = 1.4 * math.sin(u * math.pi)                # half way it dips
    mix = lambda a, b: [(x + (s - x) * u, y + (t - y) * u + d * min(1, i, len(a) - 1 - i)) for i, ((x, y), (s, t)) in enumerate(zip(a, b))]
    o = mix([(-7, -47), (-5.5, -53), (-5, -60), (2, -66), (10, -64), (13, -58), (11.5, -53), (22, -47)],
            [(-6, -47), (4, -50), (9.5, -58), (17, -64), (24.5, -61.5), (27, -55), (24.5, -50), (32, -40)])
    form(p, o + [(26, -34), (4, -34), (-8, -36)])
    p.poly(P(p, [(-60, -47.6), (-8, -47.6), (10, -45), (24, -43.5), (34, -36), (60, -36), (60, 0), (-60, 0)], k=Z), OFF)
    ln(p, mix([(-1, -51), (6, -48.5), (12, -51)], [(9, -48.5), (16, -45), (22, -46.5)]), 2.6, head=.2, tail=.3)
    beak(p, 12 + 13 * u, -59 + 3 * u + d, 6 + 4 * u)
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


def wing(f, v):
    """A wing spread out, for flying: (0, 0) = its shoulder. The game beats it."""
    p = pg(64, 44, 63, 12)
    up_wing(p, 0, 0, 0)
    for a in (((-5, -17), (-4, -10), (-8, -3)), ((-13, -18), (-12, -12), (-15, -6))):
        ln(p, a, 4.4, head=.12, tail=.2)
    return p


def fly(f, v):
    """0 it squats · 1 it flies. No wings: they are the game's."""
    p = pg(106, 54, 51 + f * 5, 10)
    if f == 0:
        tail(p, 3, 6, 10)
        form(p, [(26, -36), (34, -30), (38, -19), (31, -7), (12, -2), (-10, -3), (-24, -11), (-23, -24), (-11, -34), (4, -37), (11, -46), (20, -51), (28, -47), (29, -41)])
        beak(p, 27, -43, 18)
        return p
    tail(p, 2, 3, 16)
    form(p, [(32, -35), (37, -26), (33, -13), (18, -4), (-1, -4), (-17, -11), (-22, -22), (-13, -34), (4, -41), (17, -43), (22, -50), (31, -52), (37, -46), (37, -39)])
    ln(p, [(-8, -5), (-18, 1), (-26, 0)], 3.2, head=.1, tail=.2)
    ln(p, [(2, -3), (-7, 4), (-16, 4.5)], 3.2, head=.1, tail=.2)
    beak(p, 36, -44, 8)
    return p


def front(f, v):
    """Half way round: a ball with a pea on it."""
    p = pg(76, 66, 77, 2)
    form(p, [(8, -51), (22, -46), (32, -33), (31, -17), (17, -7.5), (-1, -6.5), (-18, -8), (-31, -18), (-32, -33), (-21, -46), (-8, -51), (-9, -60), (0, -66), (9, -60)])
    for m in (-1, 1):
        form(p, [(24 * m, -42), (35 * m, -30), (34 * m, -14), (27 * m, -13), (24 * m, -26)], GRY, 3.3, (2,))
    ln(p, [(-7, -49.5), (0, -46.5), (7, -49.5)], 2.6, head=.2, tail=.3)
    form(p, [(-4, -57), (0, -59.5), (4, -57), (.3, -49)], GRY, 2.8, (0, 2, 3))
    return p


def pant(f, v):
    """Down again and done for, both wings on the floor. 0 in: chest full, head thrown back · 1 out: all of it sags, the head drops forward"""
    p = pg(104, 66 - 7 * f, 71 + f * 3, 12)
    beaks = (7, -60, -38, 5), (15, -52, -2, 6)
    tail(p, 1, 9, -6)
    if f == 0:
        form(p, [(14, -30), (33, -31), (43, -19), (45, -4), (37, -6), (34, 1), (27, -5), (12, -14)], WHT, 3.3, (3, 4, 5))
        form(p, [(12, -51), (25, -46), (34, -34), (33, -17), (22, -3), (5, .5), (-13, -2), (-24, -12), (-24, -27), (-16, -40), (-9, -48), (-10, -57), (-4, -64), (5, -64), (10, -57)])
        form(p, [(-1, -35), (1, -22), (-5, -8), (-12, 4), (-17, -3), (-23, 4), (-26, -5), (-34, -2), (-32, -14), (-24, -29), (-12, -39)], GRY, 3.3, (3, 4, 5, 6, 7))
        ln(p, [(-8, -49), (1, -46), (11, -49.5)], 2.6, head=.2, tail=.3)
    else:
        form(p, [(16, -25), (35, -24), (46, -14), (48, -1), (40, -3), (36, 3), (29, -3), (13, -10)], WHT, 3.3, (3, 4, 5))
        form(p, [(17, -42), (28, -36), (35, -26), (35, -13), (24, -2.5), (5, .5), (-14, -1), (-27, -9), (-27, -21), (-18, -32), (-6, -39), (-3, -47), (3, -55), (12, -54), (17, -48)])
        form(p, [(-2, -29), (0, -18), (-7, -6), (-14, 5), (-19, -2), (-26, 5), (-29, -4), (-37, 0), (-34, -11), (-26, -24), (-13, -32)], GRY, 3.3, (3, 4, 5, 6, 7))
        ln(p, [(0, -41), (8, -37.5), (16, -40)], 2.6, head=.2, tail=.3)
    beak(p, *beaks[f])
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


BOOK = {"pigeon": (walk, 1, 2, False), "pigeon_head": (head, 4, 1, False), "pigeon_front": (front, 1, 1, False), "pigeon_peck": (peck, 1, 1, False),
        "pigeon_fly": (fly, 2, 1, False), "pigeon_wing": (wing, 1, 1, False), "pigeon_pant": (pant, 2, 1, False), "pigeon_mess": (mess, 3, 1, False)}
