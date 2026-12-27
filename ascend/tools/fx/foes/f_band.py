"""고무줄남매: two children and one long rubber band. The same child twice, but he has a cap and she has a pigtail; the band
between them is the game's (one curve), and so are their legs while they stand and the arm that swings it or draws the sling."""
from foebase import *

WALK, HEELS, SAT, SLING, FLUNG, NYAH = range(6)
#        hip          neck         head             its turn, pigtail
POSES = [((-1, -11), (0, -23), (1, -34.6), 0, 0), ((-9, -9), (-14, -20), (-17.6, -31.2), -15, 4), ((-4, -5), (-7, -15), (-9.4, -26.6), -12, 3),
         ((-2, -11), (-3, -23), (-3.4, -34.6), -4, 0), ((-2, -13), (-12, -19.4), (-19.4, -28.4), -36, -4), ((-1, -11), (-1.4, -23), (-1.6, -34.4), -10, 0)]


def kid(girl, f, v):
    p = pg(98, 62, 61 + f * 5 + v * 3 + girl * 40)
    j = [0, .8][v]
    hip, neck, hd, dg, k0 = POSES[f]
    if f == HEELS:                                  # heels in the ground, all his weight on the band
        limb(p, [hip, (0, -7), (8, -1.4), (10.4, -5.4)], 3.1)
        limb(p, [hip, (-3, -4), (2, -1.4), (4.6, -5.6)], 3.1)
    elif f == SAT:                                  # sat down hard
        limb(p, [hip, (6, -5), (15, -2.4), (16, -7)], 3.1)
        limb(p, [hip, (3, -2.4), (10, -1), (11.6, -5)], 3.1)
        limb(p, [neck, (-14, -11), (-17, -2.4)], 3.0)
    elif f == FLUNG:                                # off its feet, all of it behind its bottom
        limb(p, [hip, (6, -18), (14, -16), (16.4, -21)], 3.1)
        limb(p, [hip, (5, -10), (13, -7.4), (16.6, -11)], 3.1)
        limb(p, [(-10, -18), (-18, -12), (-26, -14)], 3.0)
    elif f == WALK:                                 # (the far arm first, then the shirt over it)
        limb(p, [(-1, -21), (-8, -18), (-9, -12 + j)], 3.0)
    elif f == NYAH:                                 # its thumb in its ear
        limb(p, [(-2, -21), (-17, -20), (-17.6, -31)], 3.0)
        for x, y in ((-25, -33), (-24, -38.6), (-18.6, -40.4)):
            ln(p, [(-17.6, -32), (x, y)], 2.4, head=.1, tail=.15)
    a = math.atan2(hip[1] - neck[1], hip[0] - neck[0])
    ax, ay = math.cos(a), math.sin(a)
    q = lambda along, side: (neck[0] + ax * along - ay * side, neck[1] + ay * along + ax * side)
    form(p, [q(-1, -3.6), q(6, -5.4), q(13.4, -8), q(14.6, 0), q(13.4, 8), q(6, 5), q(-1, 3.4)], WHT, 3.0, (2, 4))
    if f == HEELS:
        limb(p, [(-12, -17), (-2, -16), (9, -19 + j)], 3.0)
        limb(p, [(-12, -19), (-3, -21), (9, -19 + j)], 3.0)
    elif f == SAT:
        limb(p, [(-5, -14), (2, -13), (6, -7 - j)], 3.0)
    elif f == SLING:                                # alone: two fingers for a fork
        limb(p, [(-2, -20), (8, -22), (17, -24)], 3.0)
        ln(p, [(16, -24), (19.4, -28.6)], 2.6, head=.1, tail=.2)
        ln(p, [(16, -24), (20.6, -22)], 2.6, head=.1, tail=.2)
    elif f == FLUNG:
        limb(p, [(-9, -18), (0, -24), (5, -32)], 3.0)
    x, y = hd
    if girl:                                        # her pigtail stands up like a question
        ln(p, [(-8, -9), (-13.6, -14.4), (-17 - k0, -11.4 - j), (-18.8 - k0, -4 + j), (-22.4 - k0 * .6, -5)], 6.4, head=.3, tail=.5, x=x, y=y, deg=dg)
    disc(p, x, y, 12.6, WHT, 3.1, .95)
    if girl:
        form(p, [(-12.4, 1.6), (-12.8, -5.6), (-7, -12.6), (2, -13.8), (10, -9.8), (12.4, -4), (7.6, -4.6), (4, -8), (-1.6, -5), (-7.6, -5)], INK, 1.0, (0, 5), x=x, y=y, deg=dg)
        form(p, [(-12.4, -10.8), (-10, -13.4), (-7.4, -11), (-9.8, -8.2)], WHT, 2.0, x=x, y=y, deg=dg)
    else:
        form(p, [(-13, -3), (-12.6, -9.4), (-5.6, -15.4), (3.4, -15.4), (10.8, -10.4), (12.4, -6), (0, -4.6)], GRY, 3.0, (0, 5), x=x, y=y, deg=dg)
        form(p, [(7.6, -8.2), (15.6, -7.6), (21.4, -4.6), (13, -3.6), (6.6, -4.2)], GRY, 2.6, (2,), x=x, y=y, deg=dg)
    if f == HEELS:                                  # clenched teeth
        form(p, [(-3, 5.4), (.8, 4.6), (4.8, 5.4), (4.2, 8.2), (.8, 8.8), (-2.4, 8)], WHT, 1.7, x=x, y=y, deg=dg)
        ln(p, [(.9, 5), (.9, 8.4)], 1.3, head=.1, tail=.1, x=x, y=y, deg=dg)
    elif f == SAT:
        ln(p, [(-3.6, 7.4), (-1.2, 5.4), (1, 7.4), (3.4, 5.4), (5.6, 7)], 1.9, head=.15, tail=.15, x=x, y=y, deg=dg)
    elif f == FLUNG:                                # it did not expect that
        form(p, [(-1.6, 6), (1.6, 3.4), (5, 5.6), (4.4, 9), (1.4, 10), (-1.2, 8.8)], INK, .8, x=x, y=y, deg=dg)
    elif f == NYAH:                                 # and its tongue out
        form(p, [(-.6, 5.4), (-1, 11), (1.8, 13.6), (4.8, 11), (4.8, 5)], GRY, 2.0, (2,), x=x, y=y, deg=dg)
        ln(p, [(-3.6, 4), (1, 5.6), (6.4, 3.4)], 2.2, head=.2, tail=.2, x=x, y=y, deg=dg)
    else:                                           # a grin with a tooth out
        form(p, [(-3.6, 4), (.8, 5.2), (5.4, 3.8), (3.8, 8), (.8, 9), (-2, 7.8)], INK, .8, (0, 2), x=x, y=y, deg=dg)
        ln(p, [(-.6, 5.6), (1.2, 5.8)], 1.9, WHT, head=.1, tail=.1, x=x, y=y, deg=dg)
    return p


BOOK = {"band": (lambda f, v: kid(0, f, v), 1, 2, False), "band_sis": (lambda f, v: kid(1, f, v), 1, 2, False),
        "band_act": (lambda f, v: kid(0, f + 1, v), 5, 1, False), "band_sis_act": (lambda f, v: kid(1, f + 1, v), 5, 1, False)}
