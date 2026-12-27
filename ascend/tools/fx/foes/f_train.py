"""기차놀이: a row of small children playing trains. A smock, a head, two short legs (the game's), hands on the one in front.

The three heads are three children: the long one with a sprout, the broad one with a bowl cut and a runny nose, the pointed one with
pigtails. Whoever is in front wears the cap. A head is as big as all the rest and sits loose on it, so it is a drawing of its own."""
from foebase import *


def spot(p, u, v, r, col=INK, **q):
    p.blot(P(p, [(u, v)], **q)[0], r * U, col, .07)


def smock(p, j, wide=0):
    form(p, [(-7, -25), (6, -25), (9 + wide, -16), (13 + wide, -7 + j), (4, -5), (-6, -5.4), (-13 - wide, -7), (-10 - wide, -16)], sharp=(3, 6))


NECK = 23             # a head turns on this: its page has it at (0, 0)


def frock(f, v):
    p = pg(42, 33, 171 + f * 7 + v, 3)
    j = [0, .9][v]
    smock(p, j, [0, 1.5, 0][f])
    if f == 0:
        spot(p, 2, -13, 1.5)
    elif f == 2:
        ln(p, [(-9, -13), (0, -11.4), (11, -13)], 2.6, n=30)
    return p


def head(f, v):
    p = pg(74, 45, 173 + f * 7 + v, 10)
    j = [0, .9][v]

    def up(*pts):
        return [(x, y + NECK) for x, y in pts]

    if f == 0:                                    # the long one: one sprout on his head
        limb(p, up((0, -51), (-2, -58), (-9 - j, -61), (-12, -57)), 3.4)
        limb(p, up((0, -51), (3, -59), (10 + j, -60)), 3.4)
        form(p, up((-10, -30), (-9.5, -44), (-3, -52), (5, -51.5), (11, -44), (12.5, -33), (10, -24), (1, -21), (-8, -23.5)))
        ln(p, up((3, -29), (7, -27.4), (11, -29.6)), 2.6, n=20)
    elif f == 1:                                  # the broad one: a bowl cut, and it runs from his nose
        form(p, up((-17, -30), (-15, -41), (-5, -46.5), (7, -46), (16, -40), (18, -30), (13, -22.5), (0, -20), (-13, -22)))
        form(p, up((-19, -29), (-17.5, -42 - j), (-6, -50), (8, -49.5), (18, -42 - j), (19, -36), (6, -37.5), (-8, -36), (-11, -28.5)), INK, 2.0, sharp=(5, 8))
        ln(p, up((-9, -41), (-3, -45), (4, -45.6)), 2.4, WHT, n=20)
        form(p, up((11.4, -29), (13.4, -29), (14.4, -24.4 + j), (12.6, -22 + j), (10.8, -24.4 + j)), WHT, 2.0)
        ln(p, up((3, -25.6), (6, -26.6), (8.4, -25.2)), 2.4, n=20)
    else:                                         # the pointed one: pigtails
        form(p, up((-10, -36), (-15, -38), (-22, -36), (-28, -28 - j), (-26, -22 - j), (-20, -27), (-14, -31)), GRY, 3.2, sharp=(4,))
        form(p, up((10, -40), (16, -45), (23, -46), (29, -41 - j), (28, -35 - j), (21, -38), (14, -36)), GRY, 3.2, sharp=(4,))
        form(p, up((-13, -31), (-10, -42), (-1, -49), (6, -48), (12, -41), (14, -31), (9, -23), (-1, -20.6), (-11, -23.5)))
        form(p, up((-13.4, -31), (-11, -42), (-2, -50), (6, -49.6), (13, -41), (14, -35), (8, -38), (3, -43), (-2, -37), (-8, -34)), GRY, 3.2, sharp=(0, 5, 7))
        ln(p, up((2, -28), (6, -25.6), (11, -27.6)), 2.6, n=20)
    return p


def cap(f, v):
    """The conductor's: stands on (0, 0), the bill to the right."""
    p = pg(58, 26, 191, 10)
    form(p, [(-14, -2), (-17, -9), (-14, -15), (0, -18), (14, -15), (17, -9), (13, -2), (0, -.6)], WHT, 3.4)
    form(p, [(-14.4, -4.4), (0, -3), (13.6, -4.4), (13, 2), (0, 3.4), (-13.6, 2)], INK, 2.0)
    form(p, [(4, 0), (14, -2), (23, 2.4), (23.6, 5.4), (13, 5), (4, 4.6)], INK, 2.0)
    spot(p, 4.6, -10, 2.7)
    return p


BOOK = {
    "train_smock": (frock, 3, 2, False),
    "train_head": (head, 3, 2, False),
    "train_cap": (cap, 1, 1, False),
}
