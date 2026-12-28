"""씨름꾼: a mountain of a wrestler, wider than he is tall. A bun of black hair, no neck, and the belt (샅바) with its loop round one thigh.
He is put together from a trunk, a head, two legs and two arms, so that each can come late; whole pictures only where he throws himself forward (sumo_grab)
and where he is out of breath (sumo_spent)."""
import foebase
from foebase import *

S = .88                                   # everything below is written a tenth larger than he stands in the game (his line is not)


def _s(pts):
    return [(x * S, y * S) for x, y in pts]


def _q(q):
    return {k: (v * S if k in ("x", "y") else v) for k, v in q.items()}


def form(p, pts, *a, **q):
    return foebase.form(p, _s(pts), *a, **_q(q))


def ln(p, pts, *a, **q):
    foebase.ln(p, _s(pts), *a, **_q(q))


def P(p, pts, **q):
    return foebase.P(p, _s(pts), **_q(q))


def head(f, v):
    """a round head that sits on the trunk without a neck, hair like a cap and a bun on it; the page's middle is where it sits. His eyes are a
    drawing of their own on the same page (eyes): 0 two dabs · 1 shut · 2 cross · 3 struck · 4 cross and roaring · 5 out of breath"""
    p = pg(44, 40, 380 + f, 10)
    q = dict(x=0, y=-8.0)
    p.blot(P(p, [(0, -19.5)], **q)[0], 4.6 * U * S, INK, .07)
    form(p, [(-11.5, -2), (-10, 7.5), (0, 11), (10.5, 8), (12.5, -1), (8, -10), (0, -12.5), (-8, -10.5)], lw=3.5, **q)
    form(p, [(-12.5, 1), (-12.5, -7), (-6, -14), (3, -14.8), (10.5, -9.5), (12.5, -3.5), (6, -7), (-1.5, -7.5), (-7, -4.5), (-9.5, 2)], INK, .8, (0, 5, 9), **q)
    if f < 3:
        ln(p, [(0, 6.6), (4, 5.2), (8, 6.6)], 2.2, head=.2, tail=.2, **q)
    else:
        form(p, [(0, 5.2), (4.4, 3.4), (8.6, 5.2), (7.4, 8.2), (1.6, 8.4)], INK, .6, **q)
    return p


def eyes(f, v):
    """the eyes of head() on the same page: apart from it because eyes are black and the rest of him is not"""
    p = pg(44, 40, 390 + f, 10)
    q = dict(x=0, y=-8.0)
    a, b, y = -.8, 9.0, .9
    if f == 0:
        for x in (a, b):
            p.blot(P(p, [(x, y)], **q)[0], 2.6 * U, INK, .06)
    if f in (2, 4):
        ln(p, [(a - 2.9, y - 2.2), (a + 2.7, y + 1.4)], 3.2, head=.1, tail=.2, **q)
        ln(p, [(b + 2.9, y - 2.2), (b - 2.7, y + 1.4)], 3.2, head=.1, tail=.2, **q)
    if f in (1, 5):
        for x in (a, b):
            ln(p, [(x - 3.2, y), (x, y + .8), (x + 3.2, y)], 2.3, head=.1, tail=.1, **q)
    if f == 3:
        ln(p, [(a - 2.8, y - 2.8), (a + 2.8, y), (a - 2.8, y + 2.6)], 2.2, head=.1, tail=.1, **q)
        ln(p, [(b + 2.6, y - 2.8), (b - 2.8, y), (b + 2.6, y + 2.6)], 2.2, head=.1, tail=.1, **q)
    return p


def belt(p, pts, **q):
    form(p, pts, GRY, 3.2, **q)


HIP = (16, -34)                           # where a leg hangs on the trunk: the middle of the legs' pages


def leg(f, v):
    """hung on the hip, on the side he looks to: 0 the low stance, thigh out to the knee, shin down · 1 the knee drawn up, the foot off the ground ·
    2 out and up as high as his chest, the sole towards us · 3 far out on the floor, in a wide slide"""
    if f == 0:
        p = pg(100, 14, 310, 38)
        q = dict(x=-HIP[0], y=-HIP[1])
        form(p, [(6, -38), (32, -39), (49, -30), (50, -15), (57, -7), (57, 0), (35, 0), (33, -11), (24, -15), (4, -14)], sharp=(5, 6), **q)
    elif f == 3:
        p = pg(132, 16, 316, 38)
        form(p, [(-9, -6), (14, -9), (36, -4), (49, 6), (54, 18), (65, 26.5), (65, 34), (42, 34), (37, 23), (27, 16), (12, 18), (-10, 18)], sharp=(6, 7))
    elif f == 1:
        p = pg(116, 34, 312, 28)
        form(p, [(-9, -8), (10, -14), (30, -24), (42, -22), (47, -11), (47, 2), (54, 10), (54, 17), (32, 17), (31, 5), (24, 0), (8, 11), (-8, 12)], sharp=(6, 7, 8))
    else:
        p = pg(138, 66, 314, 24)
        q = dict(x=-14, y=30)
        form(p, [(47, -72), (49, -82), (57, -87), (70, -74), (74, -63), (66, -58), (57, -60)], **q)
        form(p, [(6, -40), (24, -47), (38, -57), (49, -69), (56, -72), (64, -65), (62, -57), (52, -43), (38, -30), (20, -20), (4, -18)], sharp=(4, 6), **q)
        belt(p, [(19, -47), (26, -49.5), (31, -36), (32, -24), (25, -20.6), (22.5, -33)], **q)
    return p


def trunk(f, v):
    """the mountain itself, with his belt: no legs, no arms, no head"""
    p = pg(90, 72, 320)
    form(p, [(0, -69), (18, -67), (31, -58), (36, -42), (34, -26), (20, -16), (0, -13), (-20, -16), (-34, -26), (-36, -42), (-31, -58), (-18, -67)])
    belt(p, [(-34.5, -29), (-18, -22.5), (4, -20.5), (24, -23.5), (34.5, -29.5), (32, -21), (18, -13), (0, -11), (-19, -13), (-32, -20)], sharp=(0, 4))
    form(p, [(5, -20), (13, -21), (14, -9), (10, -2), (5, -4), (3.5, -11)], GRY, 3.0)
    # one fold at his side, and the navel (two lines on his chest would be a second face)
    ln(p, [(-28, -50), (-29, -42), (-24, -35)], 2.8, head=.2, tail=.5)
    ln(p, [(5, -31), (7, -29.4), (9.4, -31.2)], 2.4, head=.2, tail=.2)
    return p


def arm(f, v):
    """from the shoulder (the page's middle), of the low stance, on his right side of the picture: 0 the hand on the knee, 1 lifted for the slap,
    2 straight up, the palm flat under what he carries"""
    p = pg(76, 34, 330 + f, 34) if f < 2 else pg(64, 50, 332, 50)
    if f == 0:
        form(p, [(-8, -6), (3, -9), (12, -3), (18, 9), (22, 18), (20, 24), (12, 25), (6, 17), (0, 9), (-7, 7)], sharp=(0, 9))
        ln(p, [(13, 23.5), (13.4, 20)], 2, head=.1, tail=.3)
        ln(p, [(17.5, 23.8), (17, 20.4)], 2, head=.1, tail=.3)
    elif f == 2:
        form(p, [(-9, 3), (-5, -10), (0, -20), (1.5, -34), (13, -34), (14, -18), (10, -2), (3, 9)], sharp=(3, 4))
        form(p, [(-5, -39), (-1, -45.5), (14, -45.5), (20, -39), (14, -31.5), (0, -31.5)])
        p.poly(sm(P(p, [(-13, 0), (-5, -7), (8, 2), (2, 12), (-9, 11)]), 8), WHT)
        return p
    else:
        form(p, [(-8, -5), (2, -9), (13, -7), (22, -10), (30, -15), (33, -9), (29, -1), (19, 4), (8, 7), (-6, 8)], sharp=(0, 9))
        ln(p, [(31.6, -10.4), (27.6, -9.6)], 2, head=.1, tail=.3)
        ln(p, [(30.2, -5.6), (26.6, -6)], 2, head=.1, tail=.3)
    # (the root is open: the arm grows out of the trunk)
    p.poly(sm(P(p, [(-11, -3.6), (-2, -5.6), (0, 6), (-10, 6)]), 8), WHT)
    return p


def paw(p, x, y, deg):
    """an open hand as big as his face"""
    form(p, [(-8, -7), (0, -9), (9, -10.5), (12.5, -6.5), (12, 5), (8, 10), (-1, 9), (-8, 7)], x=x, y=y, deg=deg)
    for k in (-4.6, 0, 4.6):
        ln(p, [(12, k), (4.5, k * .9)], 2.1, head=.1, tail=.35, x=x, y=y, deg=deg)


def grab(f, v):
    """he throws himself forward, both hands open (his head is put on by the game)"""
    p = pg(138, 83, 340)
    form(p, [(-20, -40), (-38, -31), (-54, -17), (-62, -8), (-64, 0), (-46, 0), (-38, -9), (-22, -17), (-6, -18)], sharp=(3, 4, 5))
    form(p, [(4, -36), (24, -35), (36, -26), (36, -12), (43, -6), (43, 0), (20, 0), (18, -12), (6, -16)], sharp=(4, 5, 6))
    belt(p, [(12, -38), (20, -37.4), (21.5, -26), (20, -13), (12.5, -14), (12.5, -27)])
    form(p, [(6, -66), (22, -65), (31, -54), (30, -40), (18, -25), (0, -16), (-18, -17), (-30, -26), (-31, -40), (-22, -53), (-8, -62)])
    belt(p, [(-32, -30), (-22, -22), (-6, -18.5), (10, -21), (22, -30), (21, -22), (8, -13), (-8, -10), (-24, -14), (-33, -22)], sharp=(0, 4))
    # arms: the far one first
    form(p, [(18, -62), (34, -63), (50, -58), (50, -48), (34, -47), (20, -49)], sharp=(0, 5))
    paw(p, 56, -54, -8)
    form(p, [(8, -56), (26, -51), (46, -44), (45, -33), (26, -35), (8, -40)], sharp=(0, 5))
    p.poly(sm(P(p, [(3, -52), (13, -51), (13, -42), (3, -43)]), 8), WHT)
    paw(p, 52, -38, 6)
    return p


def spent(f, v):
    """bent over, hands on his knees (his head, hanging, is put on by the game)"""
    p = pg(108, 70, 370)
    form(p, [(-20, -36), (-36, -33), (-42, -20), (-38, -9), (-42, -5), (-41, 0), (-20, 0), (-18, -12), (-8, -18)], sharp=(4, 5, 6))
    form(p, [(-6, -34), (12, -35), (24, -27), (23, -12), (31, -6), (31, 0), (7, 0), (6, -12), (-4, -18)], sharp=(4, 5, 6))
    form(p, [(-14, -66), (6, -65), (24, -58), (33, -46), (30, -34), (16, -27), (-4, -20), (-24, -17), (-41, -24), (-46, -38), (-40, -53), (-28, -62)])
    belt(p, [(-46, -34), (-35, -30), (-27, -22), (-22, -15), (-31, -14), (-43, -21)], sharp=(0,))
    # the near arm: down to the knee, propped
    form(p, [(8, -50), (20, -50), (24, -38), (26, -28), (22, -21), (13, -21), (10, -30), (6, -39)], sharp=(0,))
    p.poly(sm(P(p, [(7, -54), (18, -54), (19, -44), (8, -44)]), 8), WHT)
    ln(p, [(15.5, -21.5), (15.8, -25.4)], 2, head=.1, tail=.3)
    ln(p, [(20, -21.6), (19.8, -25.4)], 2, head=.1, tail=.3)
    ln(p, [(-30, -50), (-22, -57), (-10, -59)], 3.0, head=.2, tail=.5)
    return p


BOOK = {"sumo": (trunk, 1, 1, False), "sumo_head": (head, 6, 1, False), "sumo_eyes": (eyes, 6, 1, False), "sumo_leg": (leg, 4, 1, False), "sumo_arm": (arm, 3, 1, False),
    "sumo_grab": (grab, 1, 1, False), "sumo_spent": (spent, 1, 1, False)}
