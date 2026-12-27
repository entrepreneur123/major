"""땅굴김씨: a mole past fifty: pot belly, moustache, the lamp helmet of his firm, and hands like two shovels."""
from foebase import *


def spot(p, u, v, r, q, fill=None, lw=3.2):
    """a dot (or, with a fill, a disc in a line) at a point of a part that is placed and turned by q"""
    c = P(p, [(u, v)], **q)[0]
    if fill is not None:
        p.blot((c[0] + lw * U * .24, c[1] + lw * U * .36), (r + lw * .5) * U, INK, .035)
    p.blot(c, (r if fill is None else r - lw * .5) * U, INK if fill is None else fill, .05)


def helmet(p, x, y, deg, k=1.0):
    """the pit helmet: a grey shell, a brim that juts out in front, a lamp"""
    q = dict(x=x, y=y, deg=deg, k=k)
    form(p, [(-14, 1), (-15, -8), (-8.5, -15), (2, -15.4), (10, -8.6), (12.4, -1.6), (19.5, -.4), (19, 3), (7, 3.4), (-7, 3)], GRY, 3.5, sharp=(0,), **q)
    ln(p, [(-9, -4.6), (-6.5, -9.6), (-1, -11.6)], 3, WHT, **q)
    spot(p, 10.8, -10.4, 5.6, q, WHT)


def hand(p, x, y, deg, k=1.0, flip=1):
    """a shovel of a hand: its wrist at (x, y), its three claws at +x"""
    q = dict(x=x, y=y, deg=deg, k=k)
    for a, b, l in ((-5.6, -8.6, 22), (.2, .8, 25), (6, 9.4, 21.5)):
        form(p, [(8, (a - 2.7) * flip), (l - 5, (b * .86 - 2.2) * flip), (l, b * flip), (l - 5.5, (b * .86 + 2) * flip), (8, (a + 2.7) * flip)], INK, .9, (2,), **q)
    form(p, [(-3.5, -3.4), (3, -7.6), (10, -8.8), (12.6, -4), (12.8, 4), (10, 9), (3, 7.8), (-3.5, 3.4)], WHT, 3.4, **q)


def snout(p, x, y, deg, k=1.0):
    """the black end of his nose at (x, y), and the moustache under it"""
    q = dict(x=x, y=y, deg=deg, k=k)
    form(p, [(-4, 3.6), (-9, 2.8), (-17.5, 9.6), (-11, 9.4), (-7.4, 7.6), (-3.6, 10.4), (-1.6, 6.4)], INK, .5, (2, 5), **q)
    spot(p, 0, 0, 5.0, q)
    c = P(p, [(-1.2, -2)], **q)[0]
    p.blot(c, 1.3 * U, WHT, .1)


def hole(p, w, back=True):
    """the hole he sits in: its far lip (behind him) or its near one (over him)"""
    if back:
        form(p, [(-w, 0), (-w * .9, -6), (-w * .3, -8.6), (w * .4, -8.2), (w * .94, -5.6), (w, 0), (w * .5, 3.4), (-w * .5, 3.6)], INK, 1.0)
    else:
        form(p, [(-w - 4, 1.4), (-w - 1, -5), (-w * .74, -3.4), (-w * .5, .6), (-w * .2, -1.8), (w * .12, 1.2), (w * .42, -1.4), (w * .7, 1), (w * .84, -4), (w + 3, -4.2), (w + 6, 1.8),
                 (w * .8, 6.2), (w * .2, 5.2), (-w * .3, 6.4), (-w * .85, 5.4)], GRY, 3.3, (1, 9))


def walk(f, v):
    """him on his feet, without what swings by itself: the helmet and the near arm are drawings of their own"""
    p = pg(92, 66, 31 + v * 3)
    j = (0, .9)[v]
    limb(p, [(10, -24), (17, -25), (22, -20.6)], 3.6)
    hand(p, 21.5, -20.6 - j * .8, 42, .84)                                      # (the far one)
    form(p, [(-14, -48), (-17, -37), (-22, -25 + j), (-22.5, -13), (-14, -6.5), (0, -5.2), (11, -7), (16, -14), (15.6, -23 - j), (12, -29), (19, -31), (30, -32.6), (34, -36), (29, -40.5), (18, -43.4), (10, -48), (0, -54)])
    snout(p, 34.2, -36.4, 10)
    return p


def arm(f, v):
    """the near arm, his shoulder in the middle of the page: it hangs, and turns round the shoulder"""
    p = pg(74, 37, 81 + v, 37)
    limb(p, [(0, 0), (-5.4, 3), (-5, 9)], 3.6)
    hand(p, -4.4, 9.4, 47, .98)
    return p


def hat(f, v):
    """his helmet, the middle of its brim in the middle of the page"""
    p = pg(60, 26, 85 + v, 12)
    helmet(p, 0, 0, 0)
    return p


def leap(f, v):
    """in the air over the spot, bent double: shovels and nose first, his boots behind him"""
    p = pg(88, 86, 91, 10)
    hand(p, 15, -21, 74, .84)
    for x, y, d in ((-15, -50, -142), (-3, -59, -112)):
        a = math.radians(d)
        limb(p, [(x, y), (x + 11 * math.cos(a), y + 11 * math.sin(a))], 4.2)
        form(p, [(-2, -4.4), (5, -5.4), (10.5, -3), (11, 2.6), (5, 5), (-2, 4)], GRY, 3.2, x=x + 10 * math.cos(a), y=y + 10 * math.sin(a), deg=d)
    form(p, [(-19, -42), (-17.6, -54), (-7, -62), (7, -60.6), (18, -51), (24, -37), (23.4, -24), (18, -11.6), (12.6, -4.4), (8, -7), (7, -15), (3, -24), (-7, -29), (-15, -34)])
    snout(p, 11.6, -4.4, 98, .94)
    limb(p, [(9, -36), (2, -33), (-2, -26)], 3.6)
    hand(p, -2.6, -25.4, 82, .98)
    return p


def dive(f, v):
    """head first into the ground: all there is to see is his seat, a tail and two soles"""
    p = pg(74, 54, 41 + v, 13)
    hole(p, 21)
    form(p, [(-17, 2), (-19.5, -12), (-14, -24), (-2, -28.5), (11, -25), (18.6, -13), (17, 2)])
    ln(p, [(-1.5, -26.5), (-3.4, -19), (-2.4, -13)], 2.8)
    form(p, [(-3.6, -28), (-7, -34), (-4.6, -38.5), (-1.2, -33), (1.4, -28.4)], WHT, 3.2, (2,))
    for x, y, d in ((-14, -26, -118), (12.5, -27, -58)):
        limb(p, [(x * .72, y + 6), (x, y - 5)], 4.2)
        form(p, [(-2, -4.4), (5, -5.4), (10.5, -3), (11, 2.6), (5, 5), (-2, 4)], GRY, 3.2, x=x, y=y - 7, deg=d)
    hole(p, 21, False)
    return p


def burst(f, v):
    """out of the ground up to the hips, nose to the sky, both shovels thrown out"""
    p = pg(124, 84, 51 + v, 13)
    hole(p, 24)
    limb(p, [(8, -21), (24, -18), (33, -25)], 4.0)
    hand(p, 33, -25, -46, 1.12)
    form(p, [(-16, 3), (-19, -10), (-17, -26), (-12, -40), (-3, -48), (8, -48.6), (17, -51), (28, -59.6), (33, -58.4), (31.4, -52.4), (22, -43), (15.4, -35), (16, -22), (18, -8), (16, 3)])
    snout(p, 32, -58, -34)
    limb(p, [(-12, -24), (-24, -24), (-30, -32)], 3.9)
    hand(p, -30, -32, -128, 1.2, -1)
    ln(p, [(10, -15), (5, -11), (-2, -10.6)], 2.4)
    hole(p, 24, False)
    return p


def stuck(f, v):
    """he does not come out any further: arms over the edge"""
    p = pg(112, 64, 61 + v, 13)
    j = (0, -1)[v]
    hole(p, 25)
    form(p, [(-18, 3), (-21, -8), (-19, -22), (-11, -34 + j), (0, -37.6 + j), (11, -35 + j), (21, -29.6 + j), (34, -27.6 + j), (37.6, -23.4 + j), (32, -19 + j), (21, -17.4 + j), (17.4, -10), (16, 3)])
    snout(p, 37.4, -24.4 + j, 14, .94)
    limb(p, [(-12, -20), (-21, -20), (-27, -11)], 3.8)
    hand(p, -27, -10.6, 164, 1.1, -1)
    hole(p, 25, False)
    limb(p, [(-6, -21), (-5, -13), (1, -8)], 3.8)
    hand(p, 1, -6.8, 10, 1.05)
    return p


def heap(f, v):
    """the ground he runs under: it bulges, breaks open on top and throws crumbs behind"""
    p = pg(80, 40, 71 + f * 7, 11)
    a = [(0, 0, 0), (2, -2.4, 1.6), (-2, 1.6, -2)][f]
    form(p, [(27, 2), (24, -7 + a[1] * .5), (16, -15 + a[2]), (9, -14), (5 + a[0], -22 + a[1]), (0, -15.5), (-7, -18 + a[2]), (-12, -10.5), (-19, -9 + a[1] * .6), (-26, 2), (-12, 4), (10, 4.2)], GRY, 3.5, (0, 4, 6, 9))
    ln(p, [(19, -5), (13 + f, -9.6), (6, -9), (3, -3.4)], 2.6)
    ln(p, [(-4, -11 + f), (-8, -5.5), (-15, -4)], 2.6)
    for i in range(3):
        x, y = [(-20, -18), (-27, -13), (-16, -27)][(i + f) % 3]
        form(p, [(-3.4, .8), (-.6, -3.4), (3.4, -1), (1.6, 3)], (GRY, INK, WHT)[i], 2.4 if i != 1 else .4, x=x - i, y=y + 2 * f, deg=50 * i + 70 * f, k=1.1 - .14 * i)
    return p


BOOK = {"mole": (walk, 1, 2, False), "mole_arm": (arm, 1, 1, False), "mole_hat": (hat, 1, 1, False), "mole_leap": (leap, 1, 1, False), "mole_dive": (dive, 1, 1, False), "mole_burst": (burst, 1, 1, False), "mole_stuck": (stuck, 1, 2, False), "mole_heap": (heap, 3, 1, False)}
