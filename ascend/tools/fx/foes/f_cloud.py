"""심술구름: a small cloud that has been told no. Two heavy brows, a lip pushed out as far as it goes, a dark wet belly."""
from foebase import *


def lumps(p, L, lw=LINE, fill=WHT, core=()):
    """round lumps run together in one line: (x, y, r); `core` = a patch that closes what gaps are left between them"""
    w = lw * U
    c = [(P(p, [(x, y)])[0], r * U) for x, y, r in L]
    for (x, y), r in c:
        p.blot((x + w * .28, y + w * .42), r + w * .36, INK, .03)
        p.blot((x, y), r + w * .3, INK, .03)
    for (x, y), r in c:
        p.blot((x, y), r - w * .55, fill, .03)
    if core:
        p.poly(P(p, core), fill)


def brow(p, x, y, deg, k=1.0):
    form(p, [(-8, -2.4), (0, -4), (8, -2), (8.4, 2.2), (0, 1), (-7.6, 1.8)], INK, .9, x=x, y=y, deg=deg, k=k)


def pout(p, x, y, k=1.0, deg=0.0):
    """a mouth pulled down at both ends, the lower lip hanging out under it"""
    q = dict(x=x, y=y, k=k, deg=deg)
    ln(p, [(-9.6, 3.6), (-5.4, -2.2), (0, -4), (5.4, -2.4), (10, 3.8)], 3.8, INK, .3, .3, **q)
    ln(p, [(-6.4, 4), (-1, 7.4), (6, 3.8)], 3.2, INK, .3, .35, **q)


def body(f, v):
    p = pg(90, 62, 21 + v * 3, 12)
    j, i = [(0, 0), (1.0, -.8), (-.9, .9)][v]
    lumps(p, [(-21, -20 + i, 12.5), (-3, -30 + j, 16), (19, -24 - i, 14.5), (29, -10, 9.6), (-31, -8, 8.4), (-15, -5.6, 9), (3, -5, 10.4), (18, -5.4, 9.6)],
          core=[(-28, -9), (-20, -22), (0, -34), (20, -26), (30, -9), (18, -1), (4, 1), (-14, -1)])
    wet(p, [(-37, -8), (-32, -12), (-24, -9.4 + j), (-17, -13), (-9, -8 + i), (-3, -4), (8, -.6), (19, -3), (25, -10 + j), (33, -12.4), (37, -8), (32, -3), (22, 0), (12, 1.6), (0, 2.6), (-10, .6), (-19, 1), (-27, -2.8)], GRY)
    ln(p, [(-27.6, -21), (-24.6, -26), (-19, -27.6)], 2.8)
    return p


def face(f, v):
    """its face, which slides over the cloud as it looks round: 0 sulking · 1 "hmph": brows up, lips pressed out to blow"""
    p = pg(70, 48, 25 + f, 6)
    if f == 0:
        pout(p, 11.6, -11)
        brow(p, 1, -29.4, 17)
        brow(p, 21, -28, -17, .96)
    else:
        form(p, [(8, -11.6), (12.6, -14.6), (17, -11.4), (15.6, -7.4), (10, -7.2)], INK, 1.0)
        ln(p, [(2.4, -14.6), (4.2, -10.4), (2, -6.4)], 2.8)
        ln(p, [(22.6, -14.6), (20.8, -10.4), (23, -6.4)], 2.8)
        brow(p, .6, -31.6, -4)
        brow(p, 21.4, -31, 3, .96)
    return p


def puffed(f, v):
    """angry: twice the cloud, cheeks full, all of its belly black weather"""
    p = pg(114, 80, 31, 14)
    lumps(p, [(-29, -29, 17), (-6, -45, 21), (21, -37, 18.5), (35, -17, 13.6), (-37, -11, 11.6), (-17, -6.4, 11.6), (6, -5, 13), (24, -7, 11)],
          core=[(-36, -11), (-28, -32), (-4, -50), (22, -40), (36, -16), (24, -1), (6, 3), (-16, -1)])
    wet(p, [(-46, -11), (-40, -19), (-31, -15), (-21, -22), (-11, -15), (-6, -8), (8, -4.6), (22, -8), (28, -18), (37, -22), (45.6, -17), (41, -8), (31, -1.6), (20, 1), (8, 4.6), (-4, 3), (-16, 2.6), (-27, -1), (-38, -2)], GRY)
    form(p, [(3.6, -13.6), (9, -17.4), (15, -14), (13, -9.6), (6, -9.2)], INK, 1.2)
    ln(p, [(-3, -22), (-.6, -16), (-3.8, -10)], 3.0)
    ln(p, [(22, -22), (19.6, -16), (23, -10)], 3.0)
    brow(p, -2.4, -37, 26, 1.3)
    brow(p, 21, -36, -25, 1.2)
    ln(p, [(-39, -31), (-35, -38), (-28, -40.6)], 3)
    return p


def wrung(f, v):
    """afterwards: twisted out like a floor cloth"""
    p = pg(76, 62, 41 + v * 3, 12)
    j = (0, 1)[v]
    form(p, [(-15, -28), (-12, -19), (-14.6, -12), (-9, -7), (-11.4, -1 + j), (-6, 3.6 + j), (-1.6, -.6), (3, -5.4), (1.4, -10.6), (9, -15.6), (8, -20), (17, -28)], GRY, 3.5)
    for a, b, c in (((-12, -19), (-1, -14.6), (9.6, -20.4)), ((-13.6, -11), (-6, -7.6), (3.4, -11.4)), ((-10.4, -2.6), (-6, -1), (-.4, -5))):
        ln(p, [a, b, c], 3.2, INK, .2, .35)
    lumps(p, [(-20, -31, 9), (-9, -42 + j, 10.4), (8, -43 - j, 11.6), (21, -33, 9.6), (14, -26, 8.4), (-10, -26, 8.4), (2, -26, 8)], 3.6, core=[(-20, -30), (-8, -42), (8, -44), (22, -32), (14, -24), (-10, -24)])
    ln(p, [(2, -24.6), (5.6, -27.6), (10, -27.4), (13.6, -23.8)], 3.2)
    brow(p, -3, -41, -17, .8)
    brow(p, 13, -39.6, 21, .76)
    return p


def bolt(f, v):
    """the thunderbolt, from the sky to the floor: whole · its light gone, in three pieces"""
    p = pg(62, 110, 51 + v * 5 + f, 9)
    m = 1 if v == 0 else -1
    if f == 0:
        p.poly_ink(P(p, [(x * m, y) for x, y in [(1, -104), (18, -102), (7, -73), (22, -76), (6, -41), (15, -43), (-3, 3), (-6, -31), (-15, -26), (-7, -62), (-20, -57)]]), COL, 3.1 * U)
        for a in ([(8, -96), (0, -78), (-11, -63)], [(9, -68), (2, -52), (-8, -34)], [(4, -36), (0, -22), (-3, -8)]):
            p.stroke(P(p, [(x * m, y) for x, y in a]), 3.8 * U, WHT, .3, .6, .06)
    else:
        for a in ([(4, -88), (11, -86), (-1, -64), (-12, -60)], [(4, -66), (13, -68), (1, -40), (-8, -36), (-1, -54)], [(2, -34), (8, -36), (-2, 2), (-4, -20)]):
            p.poly_ink(P(p, [(x * m, y) for x, y in a]), COL, 2.8 * U)
    return p


def bit(f, v):
    """what comes off it: 0 a puff knocked loose, 1 the puff smaller, 2 a drop"""
    p = pg(30, 15, 61 + f, 15)
    if f == 0:
        lumps(p, [(-4.4, 1, 5.8), (3.6, -1.4, 6.6), (1, 3, 5)], 3.2)
    elif f == 1:
        lumps(p, [(-2, 1, 4.6), (2.4, -1, 5)], 3.0)
    else:
        form(p, [(0, -8.6), (4, -.6), (3.6, 4.6), (0, 6.4), (-3.6, 4.6), (-3.8, -.4)], GRY, 2.8, (0,))
    return p


BOOK = {"cloud": (body, 1, 3, False), "cloud_face": (face, 2, 1, False), "cloud_puffed": (puffed, 1, 1, False), "cloud_wrung": (wrung, 1, 2, False), "cloud_bolt": (bolt, 2, 1, False), "cloud_bit": (bit, 3, 1, False)}
