"""뭘봐: one huge eyeball on two short legs in shoes nobody has tied. It has nothing but a stare.

The ball, what looks out of it and the lid are three drawings laid on each other: the game moves the pupil to the hero and
lets the lid sink and fly up. The legs are lines of the game; the shoes are drawn."""
from foebase import *

C, R = (0, -60), 31.0                            # the middle of the ball above its feet, and how big it is


def ang(d, r=R, k=1.0):
    a = math.radians(d)
    return (C[0] + math.cos(a) * r * 1.03, C[1] + math.sin(a) * r * k)


def ball(f, v):
    p = pg(84, 104, 41 + v)
    j = [0, .9][v]
    form(p, [ang(-90, R - .4), ang(-52, R + j), ang(-15, R + .6), ang(20, R + .4), ang(55, R + 1.6), ang(90, R - 1.0 + j), ang(128, R + 1.8), ang(165, R + 1.0 - j), ang(-160, R - .6), ang(-125, R - 1.2)])
    ln(p, [ang(150, R - 8), ang(124, R - 6.6), ang(98, R - 8.2)], 3.2)                      # it is round and wet
    return p


def cord(f, v):
    """The cord it has torn itself loose with: a little tail. It hangs on the ball at (0, 0) and swings after it."""
    p = pg(72, 14, 47, 14)
    limb(p, [(1, 0), (-4, 6.4), (-12, 4), (-13, -4), (-21, -7), (-25, -1)], 4.2)
    return p


def iris(f, v):
    """0 looking, 1 glaring (all its white shows), 2 swimming in water"""
    p = pg(44, 21, 51 + f, 21)
    r = [13.5, 11.0, 14.5][f]
    disc(p, 0, 0, r, GRY, 3.0)
    dab(p, .4, .3, [7.2, 4.4, 8.4][f])
    dab(p, -4.4, -5.2, [3.0, 2.2, 3.6][f], WHT)
    if f == 2:
        dab(p, 4.6, 4.8, 2.2, WHT)
    return p


def lid(f, v):
    """0 heavy, 1 flung open, 2 nearly shut, 3 shut, 4 squeezed, 5 on its way up (between 0 and 1)"""
    p = pg(112, 116, 61 + f)
    # where its edge meets the ball (degrees), and how far it hangs through in the middle
    a, b, sag = [(-168, -22, 9), (-140, -62, 0), (176, 0, 14), (160, 22, 17), (166, 12, 5), (-155, -41, 5)][f]
    l, r = ang(a, R + 1), ang(b, R + 1)
    turn = [ang(t, R + 1.6) for t in np.linspace(a if a < 0 else a - 360, b, 9)[1:-1]]
    m = ((l[0] + r[0]) / 2 + 2, (l[1] + r[1]) / 2 + sag)
    q = ((r[0] + m[0]) / 2 + 2, (r[1] + m[1]) / 2 + sag * .28)
    w = ((l[0] + m[0]) / 2 - 2, (l[1] + m[1]) / 2 + sag * .28)
    form(p, [l] + turn + [r, q, m, w], GRY, sharp=(0, len(turn) + 1))
    if f in (0, 2):                              # the fold of a lid that has seen it all
        o = -11 if f == 0 else -14
        ln(p, [(w[0] + 1, w[1] + o), (m[0], m[1] + o - 1), (q[0] - 1, q[1] + o)], 2.6)
    # the lashes: (where on the edge, how far they bend, where they end)
    L = {0: [(.02, (-9, 1), (-15, -8)), (.13, (-9, 5), (-18, 1)), (.76, (8, 6), (17, 3)), (.88, (10, 4), (20, -4)), (.98, (8, 0), (15, -12))],
         1: [(.02, (-9, -1), (-14, -10)), (.26, (-5, -7), (-10, -17)), (.54, (1, -9), (2, -20)), (.8, (6, -6), (13, -15)), (.98, (9, 0), (17, -7))],
         2: [(.03, (-8, 3), (-15, 0)), (.15, (-7, 6), (-15, 8)), (.74, (7, 8), (15, 12)), (.87, (9, 6), (18, 6)), (.98, (9, 3), (16, -2))],
         3: [(.03, (-7, 4), (-14, 3)), (.2, (-6, 7), (-13, 11)), (.5, (1, 7), (2, 14)), (.78, (7, 7), (14, 11)), (.97, (8, 3), (16, 2))],
         4: [(.02, (-8, -2), (-14, -8)), (.15, (-7, 4), (-16, 5)), (.76, (7, 6), (15, 9)), (.88, (9, 3), (18, 2)), (.98, (8, -2), (15, -10))],
         5: [(.02, (-9, 0), (-15, -10)), (.2, (-8, -2), (-15, -10)), (.8, (8, -2), (14, -11)), (.98, (9, 0), (17, -9))]}[f]
    e = sm([l, w, m, q, r], 12, (0, 4))[:48]
    for t, b1, b2 in L:
        c = e[min(47, int(t * 47))]
        p.stroke(P(p, [(c[0], c[1]), (c[0] + b1[0], c[1] + b1[1]), (c[0] + b2[0], c[1] + b2[1])]), 5.4 * U, press=[(0, 1), (.35, .9), (.75, .5), (1, .08)], n=40)
    if f == 4:
        ln(p, [(-15, -72), (-4, -64), (12, -66)], 3.0)
        ln(p, [(-13, -44), (-2, -48), (13, -43)], 3.0)
    return p


def shoe(f, v):
    """A tired trainer, its lace on the floor. 0 on the ground, 1 stepping (the lace flies)"""
    p = pg(74, 26, 71 + f, 9)
    form(p, [(-10, -1), (-10, -9), (-5, -13), (2, -12), (6, -8), (13, -6.5), (16.5, -2), (13.5, 0), (0, .4)], sharp=(0,))
    wet(p, [(-9, -.6), (-9.2, -3.4), (14.6, -3.4), (15.2, -.8), (0, .4)], INK)
    q = [(4, -10), (11, -17), (19, -14), (21, -4), (28, -1), (34, .8)] if f == 0 else [(4, -10), (2, -19), (-8, -22), (-15, -15), (-24, -17)]
    ln(p, q, 2.8, head=.1, tail=.18)
    ln(p, [(-1, -8), (4.4, -11.4)], 2.4, head=.1, tail=.1, n=14)
    return p


def tear(f, v):
    p = pg(24, 13, 81 + f, 11)
    if f == 0:
        form(p, [(0, -8), (3.8, -.5), (2.6, 4.4), (-2.4, 4.6), (-3.8, -.2)], WHT, 2.6, (0,))
    else:
        for x, y in ((-5, -2), (4.6, -3.4), (.4, 1)):
            dab(p, x, y, 1.9)
    return p


BOOK = {
    "eye_ball": (ball, 1, 2, False),
    "eye_cord": (cord, 1, 1, False),
    "eye_iris": (iris, 3, 1, False),
    "eye_lid": (lid, 6, 1, False),
    "eye_shoe": (shoe, 2, 1, False),
    "eye_tear": (tear, 2, 1, False),
}
