"""문단속: a man who has locked up so well that he took the door with him. In front there is only the door, with its peephole;
behind it he stands in his underpants. The middle tone is the door (and his pants); it goes red when he is about to shove it."""
from foebase import *


def man(f, v):
    """0 from the front / side, 1 from behind: a bare back"""
    p = pg(66, 102, 11 + v * 3 + f)
    j = [0, .8][v]
    if f == 0:
        for a in ([(-1, -85), (-5, -91), (-11, -92)], [(3, -86), (2, -93), (-2, -97)], [(7, -85), (10, -92), (9, -96)]):
            ln(p, a, 2.6, head=.05)
    form(p, [(23, -33), (21, -20), (9, -13), (-8, -13), (-20, -20), (-23, -36 + j), (-20, -51), (-13, -59), (-13, -71), (-7, -82 - j * .5), (4, -86), (14, -80), (16.5, -69), (13, -59), (20, -50)])
    if f == 1:
        for a in ([(-1, -83), (-5, -90), (-11, -91)], [(2, -83), (2, -92), (-2, -96)], [(5, -82), (10, -90), (9, -95)]):
            ln(p, a, 2.6, head=.05)
    form(p, [(-21.5, -29), (-8, -26.5), (8, -26), (22, -28), (21, -11), (4, -9.5), (.6, -16), (-3, -9.5), (-20, -11.5)], GRY, 3.4, (0, 3, 4, 5, 6, 7, 8))
    if f == 0:
        dab(p, 9, -34, 1.7)
        ln(p, [(-14, -51), (-15.5, -43), (-12, -36)], 2.8)
        form(p, [(2, -61.5), (8, -63.5), (12, -62), (17, -63.5), (20, -60), (13, -57.6), (10, -58.6), (5, -57)], INK, .6)         # moustache
        form(p, [(9, -68), (16, -69), (18.5, -65.4), (14, -62.6), (9.4, -63.6)], WHT, 2.8)                                     # nose
    else:
        ln(p, [(0, -55), (1.4, -44), (0, -31)], 2.8)
        ln(p, [(-12, -52), (-7, -46), (-9, -39)], 2.8)
        ln(p, [(12, -52), (7.6, -46), (9.6, -39)], 2.8)
    return p


def knob(p, x, y, r=4.0):
    disc(p, x, y, r, WHT, 2.8)


def peephole(p, x, y, kx=1.0, ky=1.0):
    """dark glass with a glint in it, too small to be an eye"""
    p.blot(P(p, [(x, y)])[0], 5.6 * U * kx, INK, .04, ky / kx)
    p.stroke(P(p, [(x - 2.4 * kx, y - .6 * ky), (x - .4 * kx, y - 2.6 * ky)]), 1.7 * U, WHT, .2, .3, n=14)


def door(f, v):
    """0 its outside, 1 half turned, 2 edge on, 3 its inside. It stands on (0, 0)."""
    p = pg(64, 100, 31 + f)
    if f in (0, 3):
        form(p, [(-24, 0), (-24.6, -46), (-23.4, -92), (0, -93), (23.6, -91.4), (24.4, -44), (23.4, 0), (0, .8)], GRY, LINE, (0, 2, 4, 6))
    if f == 0:
        form(p, [(-15, -9), (-15.4, -33), (0, -33.6), (15, -32.6), (14.6, -8.6), (0, -8)], GRY, 2.4, (0, 1, 3, 4))
        form(p, [(-15, -41), (-15, -52), (0, -52.6), (8, -52.4), (7.6, -41), (-4, -40.6)], GRY, 2.4, (0, 1, 3, 4))
        peephole(p, 0, -69)
        knob(p, 16.4, -45)
    elif f == 1:
        form(p, [(-17, 0), (-17.6, -46), (-17, -91), (-10, -93), (3, -91.4), (15.6, -88.4), (16, -44), (15.4, -3), (2, -.6)], GRY, LINE, (0, 2, 5, 7))
        ln(p, [(-9.4, -90), (-9.8, -46), (-9.4, -2)], 2.6, head=.03, tail=.03)
        form(p, [(-3.4, -9), (-3.8, -33), (10, -31.6), (9.8, -9.6)], GRY, 2.4, (0, 1, 2, 3))
        form(p, [(-3.6, -40.6), (-3.6, -52), (4.4, -51.4), (4.2, -40.6)], GRY, 2.4, (0, 1, 2, 3))
        peephole(p, 4, -68.6, .86)
        knob(p, 11, -44.5, 3.8)
    elif f == 2:
        knob(p, 9.6, -45, 4.2)
        form(p, [(7, -72.5), (11.5, -72.8), (11.5, -65), (7, -65)], INK, .8, (0, 1, 2, 3))
        form(p, [(-6, 0), (-6.4, -46), (-6, -92.4), (6, -92.6), (6.6, -46), (6, 0)], GRY, LINE, (0, 2, 3, 5))
        for y in (-78, -16):
            ln(p, [(-3.4, y), (0, y - .6), (3.4, y)], 2.8, head=.1, tail=.1)
    else:
        limb(p, [(-15, -14), (0, -46), (15, -78)], 3.6)
        limb(p, [(-15, -80), (15, -80.6)], 3.6)
        limb(p, [(-15, -13), (15, -12.4)], 3.6)
    return p


def flat(f, v):
    """The door has gone down on its face: it lies on the floor in front of him."""
    p = pg(84, 34, 41, 18)
    form(p, [(-33, 4), (-24, -20), (0, -21.4), (24, -20.6), (33.6, 3.4), (33.6, 7), (0, 8.6), (-33, 8)], GRY, LINE, (0, 1, 3, 4, 5, 7))
    ln(p, [(-32, 4), (0, 4.8), (32.6, 3.8)], 2.6, head=.04, tail=.04)
    form(p, [(-23, -2), (-18.6, -13), (-3, -13.8), (-4, -1.4)], GRY, 2.4, (0, 1, 2, 3))
    peephole(p, 12, -8.4, 1.0, .55)
    return p


def crack(f, v):
    p = pg(36, 14, 51, 14)
    pts = [(-13, -7), (-6, -4.4), (-7.4, 1), (1, .6), (-.6, 5.4), (8, 3.6), (13, 8)]
    for a, b, w in zip(pts, pts[1:], (2.4, 3.2, 3.4, 3.4, 3.0, 2.2)):
        q = P(p, [a, b])
        p.stroke([q[0], q[1]], w * U, INK, .03, .03, n=20)
        p.blot(q[1], w * U * .42, INK, .05, n=16)
    ln(p, [(1, .6), (4, -5), (3, -9)], 2.4, head=.03)
    return p


def chain(f, v):
    """The door chain: what he still holds it by when it hangs."""
    p = pg(38, 12, 61, 12)
    for i, x in enumerate((-10.5, -3.5, 3.5, 10.5)):
        c = P(p, [(x, 0)])[0]
        p.stroke(ring_pts(c, (4.6 if i % 2 == 0 else 4.4) * U, 0, 360, .66 if i % 2 == 0 else .3, 17), 2.3 * U, INK, .02, .02, n=60)
    return p


BOOK = {"shield": (man, 2, 1, False), "shield_door": (door, 4, 1, False), "shield_flat": (flat, 1, 1, False), "shield_crack": (crack, 1, 1, False),
        "shield_chain": (chain, 1, 1, False)}
