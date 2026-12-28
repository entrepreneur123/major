"""뚝딱비버: a beaver who cannot see an open space without building on it. Two teeth, a carpenter's belt, a tail like a paving slab; and his
timber: a log, and a stack of logs that is one piece of a dam. (Body and stack: feet on (0, 0); tail: its root; log: its middle.)"""
from foebase import *


def body(f, v):
    """0 on his way · 1 the log is thrown: he follows it with his belly · 2 he sits, wheezing"""
    p = pg(80, 74, 811 + f * 5 + v)
    j = (0, .8)[v]
    if f == 2:
        pts = [(-20, -3), (-24, -14), (-20.6, -27), (-12.6, -36), (-6.4, -44), (3, -47), (12.6, -45), (19.6, -41), (27.4, -37.4), (28, -31.4), (20.6, -28.4), (18.4, -22), (22, -13), (19.4, -3), (0, -1.6)]
        dx, dy = 1.0, 15.0
    else:
        s = (0, 3.0)[f]
        pts = [(-17, -7), (-22.4, -18), (-20.6, -32), (-13 + s, -43), (-8.6 + s, -53), (0 + s, -59.6), (10 + s, -60), (17.6 + s, -56), (26 + s, -52), (27.4 + s, -45.6), (19.6 + s, -42), (18.6 + s * .7, -34), (22, -23 - j), (20.6, -11), (14, -5.6), (0, -4.6)]
        dx, dy = s, 0.0
    form(p, pts, WHT)
    # teeth, then nose
    form(p, [(17 + dx, -43.4 + dy), (23.4 + dx, -44.6 + dy), (23.6 + dx, -35.4 + dy), (17.6 + dx, -34.8 + dy)], WHT, 2.6, (0, 1, 2, 3))
    ln(p, [(20.4 + dx, -43.4 + dy), (20.7 + dx, -36.4 + dy)], 1.7, head=.05, tail=.05)
    form(p, [(21 + dx, -53.6 + dy), (26.4 + dx, -54.8 + dy), (30.6 + dx, -51 + dy), (27.6 + dx, -46.8 + dy), (22.4 + dx, -48.4 + dy)], INK, 1.0)
    form(p, [(-6.6 + dx, -54 + dy), (-9.4 + dx, -60.6 + dy), (-4 + dx, -64.4 + dy), (1.4 + dx, -60.4 + dy), (.6 + dx, -56 + dy)], WHT, 3.1)
    ln(p, [(8.6 + dx, -41.6 + dy), (13 + dx, -39.8 + dy), (16.4 + dx, -41 + dy)], 2.2, head=.3, tail=.3)
    # the belt: a strap and a pouch with a hammer in it
    if f != 2:
        form(p, [(-22, -21.6), (-8, -17.4), (8, -17.4), (22, -21), (21.8, -15), (8, -11.4), (-8, -11.4), (-21, -15.4)], GRY, 2.8, (0, 3, 4, 7))
        limb(p, [(-8.4, -13), (-10, -25)], 2.5)
        form(p, [(-15.6, -25.4), (-15, -29.6), (-6.6, -30.6), (-4.6, -27), (-6.4, -24.6)], INK, 1.0, (0, 1))
        form(p, [(-13.6, -17), (-4, -16.4), (-4.8, -7.6), (-12.6, -7.8)], GRY, 2.8, (0, 1))
    else:
        form(p, [(-23.4, -13), (-9, -9.4), (8, -9.4), (21.6, -13), (21, -7), (8, -4), (-9, -4), (-22, -7)], GRY, 2.8, (0, 3, 4, 7))
    return p


def tail(f, v):
    """The slab, its root on (0, 0), hanging out to the left; scored across like a tile. 0 at rest · 1 seen flat from above: it comes down"""
    p = pg(90, 24, 831 + f, 24)
    if f == 0:
        form(p, [(3, -4), (-6, -5.4), (-15, -9.6), (-28, -10), (-36.4, -4), (-37, 3), (-29, 8.4), (-15, 7.8), (-6, 4), (3, 3.4)], GRY, 3.4)
        for x in (-14.6, -21.4, -28.4):
            ln(p, [(x + 1.6, -6.6), (x - .6, 0), (x + 1, 5.4)], 2.0, head=.25, tail=.25)
        ln(p, [(-9, -.4), (-20, -.8), (-32, -1.4)], 2.0, head=.3, tail=.4)
    else:
        form(p, [(3, -4.4), (-7, -7), (-16, -14), (-28, -15), (-37.4, -8), (-38.4, 3), (-32, 12.4), (-18, 13), (-8, 6.4), (3, 4)], GRY, 3.4)
        for x in (-14.6, -21.8, -29.4):
            ln(p, [(x + 2, -10.4), (x - 1, 0), (x + 1.4, 9)], 2.0, head=.25, tail=.25)
        ln(p, [(-9, -.4), (-20, -.8), (-33, -1.4)], 2.0, head=.3, tail=.4)
    return p


def sawn(p, x, y, r):
    """The sawn end of a log: no rings in it (with a dot in the middle it is an eye), a crack from its edge"""
    form(p, [(x - r * .72, y - r * .8), (x + r * .2, y - r), (x + r * .85, y - r * .3), (x + r * .8, y + r * .6), (x, y + r), (x - r * .8, y + r * .5)], WHT, 2.6)
    ln(p, [(x + r * .1, y - r * .8), (x - r * .12, y - r * .15)], 1.6, head=.1, tail=.6)


def log(f, v):
    """One log, gnawed to a point at the far end, its middle on (0, 0)"""
    p = pg(66, 13, 841 + v, 13)
    form(p, [(-22, -6.6), (0, -7), (17, -6.4), (27.6, -.6), (17, 6.2), (0, 6.6), (-22, 6.6)], GRY, 3.2, (3,))
    sawn(p, -21.6, 0, 6.4)
    ln(p, [(-10, -2), (-2, -2.6), (6, -2)], 1.9, head=.3, tail=.5)
    ln(p, [(-4, 2.6), (4, 2.2), (11, 2.8)], 1.9, head=.3, tail=.5)
    ln(p, [(17, -5), (19.4, 0), (17, 5)], 1.9, head=.1, tail=.1)
    return p


def stack(f, v):
    """A piece of the dam, 44 px across: two logs, one on the other, and a stake that holds them"""
    p = pg(64, 38, 851 + v * 5, 9)
    d = (0, 1.6, -1.6)[v]
    limb(p, [(6 + d * 2, 3), (9 + d * 3, -31)], 5.2)
    form(p, [(-22, -12.6), (0, -13.6 - d), (22, -12), (24, -6), (22, 2.6), (0, 2.4), (-22, 3)], GRY, 3.3, (0, 2, 4, 6))
    form(p, [(-19.6 + d, -25), (0, -27 + d), (18, -25.6), (19.6, -19), (18, -12.8), (0, -13), (-19.6 + d, -12)], GRY, 3.3, (0, 2, 4, 6))
    sawn(p, -21.6, -4.8, 6.9)
    sawn(p, 18 + d, -19, 6.0)
    ln(p, [(-6, -8), (4, -8.6), (13, -7.4)], 1.9, head=.3, tail=.5)
    ln(p, [(-12, -20.6), (-4, -21.4), (4, -20.4)], 1.9, head=.3, tail=.5)
    ln(p, [(-4, -1.8), (6, -2), (12, -1.6)], 1.9, head=.3, tail=.5)
    limb(p, [(-8 - d * 2, 4.4), (-11 - d, -29)], 5.0)
    return p


BOOK = {"beaver": (body, 3, 1, False), "beaver_tail": (tail, 2, 1, False), "beaver_log": (log, 1, 1, False), "beaver_stack": (stack, 1, 3, False)}
