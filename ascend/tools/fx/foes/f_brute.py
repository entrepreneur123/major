"""큰형님: the big brother. A white shirt over a mountain, a tie that gave up half way down, trousers, two tiny legs, a flat-top one could
land on, black glasses, a toothpick. Body, tie, head, sleeve, forearm and leg are drawings of their own: the game swings them (and the
tie goes across his chest when he turns). The middle tone is his trousers - and his fist, which the game paints white, and red when he
means it."""
from foebase import *


def torso(f, v):
    """(0, 0) is his hip; the shoulders are 90 px above it."""
    p = pg(134, 112, 11, 38)
    form(p, [(-52, -86), (-59, -66), (-52, -34), (-43, -8), (-37, 10), (0, 15), (40, 10), (50, -10), (56, -36), (59, -66), (51, -88), (26, -100), (-26, -100)])
    # trousers, high over the belly
    form(p, [(-42, -8), (-20, -3), (4, -1.6), (30, -4), (49.4, -11), (46, 10), (36, 25), (8, 27), (1, 18), (-6, 27), (-31, 25), (-39, 10)], GRY, LINE, (0, 4, 6, 7, 8, 9, 10))
    ln(p, [(-42, -9), (-20, -3.6), (4, -2.2), (30, -4.6), (49.6, -11.4)], 6.4, head=.02, tail=.02)
    form(p, [(-.4, -7), (10, -7.6), (10.8, 2.2), (.2, 3)], WHT, 2.6, (0, 1, 2, 3))
    # the shirt is too small: folds at the armpit
    ln(p, [(-46, -44), (-36, -40), (-29, -43)], 2.8)
    ln(p, [(52, -42), (44, -38), (38, -40)], 2.8)
    return p


def tie(f, v):
    """Collar, short tie, and two buttons that have had enough. (0, 0) is the knot, 92 px above his hip."""
    p = pg(48, 16, 11, 72)
    form(p, [(-5, 0), (4, -1), (5.4, 7), (10, 34), (2.6, 43), (-4.6, 35), (-2, 8)], INK, .8, (0, 1, 4))
    ln(p, [(-19, -7), (-12, 6), (-2, 1)], 3.2, head=.05, tail=.1)
    ln(p, [(15, -5), (10, 6), (2, 1)], 3.2, head=.05, tail=.1)
    dab(p, 2.6, 51, 2.0)
    dab(p, 1.6, 62, 2.0)
    return p


def head(f, v):
    """(0, 0) is where the neck goes in. 0 bored, 1 roaring, 2 his glasses have slipped."""
    p = pg(72, 62, 31 + f, 18)
    form(p, [(-15, 6), (-19, -8), (-19.6, -26), (-17, -38), (16, -39), (19.6, -26), (21.4, -8), (18, 5), (6, 9.6), (-7, 9.4)])
    # the flat-top
    form(p, [(-21, -29), (-23, -53), (0, -54.6), (23, -54), (20.6, -35), (3, -34), (-9, -33.4), (-12, -25), (-13, -17), (-18.6, -17)], INK, 1.2, (0, 1, 3, 4, 6, 8, 9))
    disc(p, -11, -13, 4.6, WHT, 2.8, 1.25)                                                                      # an ear
    q = {} if f < 2 else {"x": 9, "y": -12.4, "deg": 13}
    o = (0, 0) if f < 2 else (7, -21)
    s = lambda pts: [(a - o[0], b - o[1]) for a, b in pts]
    if f == 2:
        for x in (2.6, 14.6):                                                                                   # small eyes, without them
            dab(p, x, -24.4, 2.3)
        ln(p, [(-2, -30), (4, -29.4)], 2.4)
        ln(p, [(12.6, -29.6), (18.4, -30)], 2.4)
    ln(p, s([(-10, -21), (0, -22.4), (6, -22)]), 3.4, head=.03, tail=.03, **q)
    form(p, s([(-3.6, -26.6), (9.4, -27.4), (9, -18.6), (4, -15.4), (-1.8, -17.4)]), INK, 1.4, (0, 1), **q)
    form(p, s([(11.6, -27.4), (23.6, -26.8), (22.8, -18), (18, -15.6), (12.8, -18.4)]), INK, 1.4, (0, 1), **q)
    ln(p, s([(8, -26), (13, -26)]), 3.4, head=.02, tail=.02, **q)
    ln(p, s([(-.4, -23.6), (2.6, -20.4)]), 2.0, WHT, .1, .1, **q)
    ln(p, s([(14.6, -23.6), (17.4, -20.4)]), 2.0, WHT, .1, .1, **q)
    if f == 0:
        ln(p, [(1, -4.6), (9, -3.8), (17, -5)], 3.4, head=.05, tail=.05)
        ln(p, [(14, -4.6), (22, -1.6), (29, 1.6)], 2.4, head=.02, tail=.1)                                      # the toothpick
    elif f == 1:
        form(p, [(-1, -9.6), (9, -11), (19.4, -9.6), (18.4, 1.6), (9, 5), (.8, 2)], INK, 1.4)
        wet(p, [(1.6, -7.8), (9, -8.8), (17.4, -7.8), (17, -5), (9, -5.6), (2, -5)], WHT)
        wet(p, [(3.6, 1.2), (9, .6), (15.6, 1), (9, 3.2)], WHT)
    else:
        form(p, [(3.6, -1.6), (9, -3.4), (14.6, -1.2), (14, 3.6), (9, 5.4), (4.2, 3.6)], INK, 1.0)
    return p


def sleeve(f, v):
    """The upper arm in its rolled-up sleeve: from the shoulder on (0, 0) to the elbow, 58 px to the right."""
    p = pg(152, 28, 51, 28)
    form(p, [(-17, -11), (-8, -19.6), (12, -20.6), (36, -18.4), (57, -18.8), (66, -18), (67.4, 0), (66, 18.6), (57, 19.4), (36, 18.4), (12, 20.4), (-8, 19.4), (-17, 11)], WHT, LINE, (5, 7))
    ln(p, [(54.6, -17.6), (56.6, 0), (54.6, 18)], 3.0, head=.04, tail=.04)
    ln(p, [(48, 9), (40, 7), (34, 11)], 2.6)
    return p


def fore(f, v):
    """Forearm and fist: from the elbow on (0, 0) to the middle of the fist, 62 px to the right. The fist is in the middle tone: white
    in the game, red when it is about to hurt."""
    p = pg(200, 36, 61, 36)
    form(p, [(-13, -10), (0, -16), (20, -17.4), (38, -14), (46, -13), (46, 13), (38, 14), (20, 17.4), (0, 16), (-13, 10)])
    ln(p, [(14, 9), (24, 10.4), (33, 7.6)], 2.6)
    form(p, [(39, -14), (44, -25), (58, -28.6), (74, -27), (86, -20), (89.6, -6), (88.4, 10), (82, 22), (68, 27.6), (52, 27), (41, 19), (37, 3)], GRY, 4.0)
    for a in ([(88, -10.6), (80, -9.4), (73, -10.4)], [(89, 1.6), (80, 2), (72.6, 1)], [(86.6, 13), (79, 12.6), (73, 11)]):
        ln(p, a, 3.2, head=.05)
    ln(p, [(47, 24.6), (54, 15), (64, 13.4), (68.6, 18.6), (63, 23.6)], 3.2, head=.05, tail=.2)                # the thumb
    return p


def leg(f, v):
    """A tiny leg: its hip on (0, 0), the sole 40 px below."""
    p = pg(54, 12, 71, 48)
    form(p, [(-11, -4), (-11.4, 14), (-10, 28), (9.4, 28), (11, 14), (11.4, -4)], GRY, LINE, (2, 3))
    form(p, [(-11, 40), (-11.6, 31), (-4, 28.6), (7, 28.8), (17, 32), (20, 40), (4, 41)], INK, 1.2, (0, 5))
    ln(p, [(5, 32), (11, 33)], 1.8, WHT, .1, .3)
    return p


BOOK = {"brute": (torso, 1, 1, False), "brute_tie": (tie, 1, 1, False), "brute_head": (head, 3, 1, False), "brute_sleeve": (sleeve, 1, 1, False), "brute_fist": (fore, 1, 1, False),
        "brute_leg": (leg, 1, 1, False)}
