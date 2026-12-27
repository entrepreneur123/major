"""건들지마: a cactus in a pot, in a bad mood. Its flesh is the grey tone (the game lets it go pale when its needles are gone), the pot is white.
The pot is a drawing of its own, hard; the plant in it is soft, and the game swings it about its root (the foot of the plants' pages = ROOT over the floor).
0 as it stands · cactus_ball: blown up, every needle out · cactus_bald: limp and naked, one needle left."""
from foebase import *

ROOT = 22.0


def plant(w, up, seed, down=14):
    """a page whose foot is the root: what is drawn on it is measured from the floor all the same"""
    p = pg(w, up - ROOT, seed, down)
    p.root = p.c
    p.c = (p.c[0], p.c[1] + ROOT * U)
    return p


def done(p):
    p.c = p.root
    return p


def pot(f, v):
    p = pg(52, 32, 400, 8)
    dy = 0.0
    form(p, [(-15, -19 + dy), (15, -19 + dy), (11.5, -1), (10, 0), (-10, 0), (-11.5, -1)], WHT, 3.4, (0, 1, 2, 5), 6)
    form(p, [(-18.5, -25 + dy), (18.5, -25 + dy), (17.5, -17.5 + dy), (-17.5, -17.5 + dy)], WHT, 3.4, (0, 1, 2, 3), 6)
    return p


def prick(p, pts, ln_=6.5, w=2.0):
    """needles: (x, y, the way they point in degrees)"""
    for x, y, a in pts:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        p.stroke(P(p, [(x - c * 1.5, y - s * 1.5), (x + c * ln_, y + s * ln_)]), w * U, INK, .1, .8, n=24)


def body(f, v):
    p = plant(74, 84, 410 + v * 3)
    j = [0, .8, -.7][v]
    # the arm behind, bent up; the near one lower
    form(p, [(-8, -36), (-17, -36), (-24, -41), (-25.5, -52 + j), (-20, -56 + j), (-15.5, -51), (-15, -46), (-8, -45)], GRY)
    form(p, [(8, -31), (17, -31), (24.5, -36), (26.5, -44 - j), (21.5, -49 - j), (16.5, -45), (15.5, -41), (8, -40)], GRY)
    form(p, [(-12, -16), (-14.5, -36), (-14.5, -54), (-11, -67 + j), (0, -73), (11, -67 - j), (14.5, -54), (14.5, -36), (12, -16)], GRY, sharp=(0, 8))
    p.poly(sm(P(p, [(-12.6, -36.6), (-6, -36.6), (-6, -44.2), (-12.6, -44.2)]), 6, (0, 1, 2, 3)), GRY)
    p.poly(sm(P(p, [(12.6, -31.8), (6, -31.8), (6, -39.2), (12.6, -39.2)]), 6, (0, 1, 2, 3)), GRY)
    prick(p, [(-6.5, -72, -115), (4, -74, -78), (12, -66, -35), (15, -57, -10), (-15, -61, -165), (-26, -48, 185), (-20, -57, -100), (27.5, -41, 0), (22, -50, -75), (-15.5, -29, 170)])
    ln(p, [(-7.5, -35), (-7.8, -29), (-7, -25)], 2.2, head=.3, tail=.5)
    # a mouth that says no
    ln(p, [(-.5, -45), (4.5, -47.5), (9.5, -45)], 2.6, head=.15, tail=.15)
    return done(p)


def ball(f, v):
    """swollen: round as a balloon over its pot"""
    p = plant(118, 108, 430 + v * 3)
    j = [0, 1.0][v]
    n = 17
    for i in range(n):
        a = math.radians(-205 + 230.0 * i / (n - 1) + p.rng.uniform(-3, 3))
        r0, r1 = 34, 47 + (4 if i % 2 else 0) + p.rng.uniform(-1.5, 1.5)
        p.stroke(P(p, [(math.cos(a) * r0, -52 + math.sin(a) * r0), (math.cos(a) * r1, -52 + math.sin(a) * r1)]), 3.4 * U, INK, .05, .85, n=24)
    form(p, [(0, -91 - j), (22, -86), (37 + j, -68), (39, -50), (30, -31), (13, -17), (-13, -17), (-30, -31), (-39, -50), (-37 - j, -68), (-22, -86)], GRY)
    # what is left of its arms
    form(p, [(-33, -45), (-41, -48), (-43, -55), (-38, -59), (-32, -55)], GRY, 3.4)
    form(p, [(33, -40), (41, -43), (43.5, -50), (38, -54), (32, -50)], GRY, 3.4)
    prick(p, [(-20, -70, -130), (-24, -42, 160), (19, -36, 50), (-4, -80, -95), (25, -70, -35)], 5.5, 2.2)
    # cheeks full of air
    ln(p, [(-5, -47), (-8.5, -52), (-6, -57)], 2.6, head=.3, tail=.4)
    ln(p, [(17.5, -47), (21, -52), (18.5, -57)], 2.6, head=.3, tail=.4)
    disc(p, 6.5, -48.5, 2.4, INK, .4)
    return done(p)


def bald(f, v):
    """every needle gone but one: it hangs over the edge of its pot"""
    p = plant(82, 74, 450 + v, 20)
    form(p, [(-6, -33), (-16, -31), (-23, -26), (-26, -17), (-22, -12), (-17, -15), (-15.5, -21), (-6, -23)], GRY)
    form(p, [(-12, -16), (-15.5, -36), (-13, -50), (-3, -60), (10, -62), (21, -55), (24, -44), (18, -36.5), (13.5, -33), (12, -16)], GRY, sharp=(0, 9))
    form(p, [(10, -34), (20, -31), (25, -23), (25.5, -14), (20, -11), (15.5, -15), (14.5, -22), (9, -25)], GRY)
    p.poly(sm(P(p, [(-12.4, -24.6), (-4, -24.6), (-4, -31.4), (-12.8, -31.4)]), 6, (0, 1, 2, 3)), GRY)
    p.poly(sm(P(p, [(12.0, -26.4), (4, -26), (4, -34), (12.4, -32.6)]), 6, (0, 1, 2, 3)), GRY)
    p.stroke(P(p, [(4, -62), (6, -68), (3.5, -71.5)]), 2.2 * U, INK, .1, .6, n=24)
    ln(p, [(5, -40.5), (9, -43), (13, -40), (17, -42.5)], 2.4, head=.15, tail=.15)
    return done(p)


def needle(f, v):
    """what it shoots: all red in the game"""
    p = pg(40, 10, 470 + f, 10)
    p.stroke(P(p, [(-17, 0), (-2, .6 * (1 - f)), (16.5, 0)]), 5.6 * U, INK, .16, .9, n=44)
    p.stroke(P(p, [(-15, 0), (-18.2, -2.6)]), 2.2 * U, INK, .1, .5, n=20)
    p.stroke(P(p, [(-15, 0), (-18.2, 2.6)]), 2.2 * U, INK, .1, .5, n=20)
    return p


BOOK = {"cactus": (body, 1, 3, False), "cactus_pot": (pot, 1, 1, False), "cactus_ball": (ball, 1, 2, False), "cactus_bald": (bald, 1, 1, False), "cactus_needle": (needle, 2, 1, False)}
