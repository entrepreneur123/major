"""돌팔이: a quack. The mirror on his forehead says doctor, the one arm that is as thick as the rest of him says stones.
On the Rig's bones (src/enemies/slinger.gd): (0, 0) = the middle of the head, the elbow, the shoulder."""
from foebase import *


def head(f, v):
    """0 sly · 1 the teeth clenched (he throws) · 2 out of breath"""
    p = pg(52, 32, 51 + f * 3 + v, 20)
    form(p, [(13, -1.5), (12.4, 6), (6.5, 12.4), (-3.5, 13), (-11.2, 7.6), (-13.2, -1.5), (-9.4, -10.4), (-.5, -13.4), (8.6, -11)])
    # a thin moustache, twirled: a quack has one
    for s in (1, -1):
        ln(p, [(5.4, 6.4), (5.4 + s * 4.4, 8.2), (5.4 + s * 9.2, 4)], 3.3, head=.4, tail=.55)
    if f == 1:
        form(p, [(2, 9), (9, 8.8), (8, 12), (2.8, 12.2)], WHT, 1.8, (0, 1, 2, 3))
        ln(p, [(5.5, 9), (5.5, 12)], 1.4, head=.1, tail=.1)
    elif f == 2:
        p.blot(P(p, [(5.4, 10.6)])[0], 2.5 * U, INK, .08, 1.1)
    # the band, and the mirror with the hole in it over the front of it
    form(p, [(-13, -5.6), (-1, -8.4), (12.6, -6.4), (13, -2.4), (-1, -4), (-13.2, -1.2)], INK, .8, (0, 2, 3, 5))
    disc(p, 10.4, -12.6, 9.3, GRY, 3.3)
    ln(p, [(4.8, -14.4), (6.8, -18), (10.2, -19)], 2.4, WHT, .4, .4)
    p.blot(P(p, [(10.7, -12.4)])[0], 2.7 * U, INK, .06)
    return p


def upper(f, v):
    """The upper arm, from the shoulder (0, 0) to the elbow (17, 0)."""
    p = pg(56, 14, 61, 14)
    form(p, [(-5, -1), (-2, -6), (7, -8.2), (16, -6.2), (19.6, 0), (16, 6), (7, 7), (-2, 5.6)])
    return p


def fore(f, v):
    """The forearm and the fist in one line, from the elbow (0, 0) to the knuckles: 0 shut round a stone · 1 flung open, empty"""
    p = pg(104, 20, 64 + f, 20)
    if f == 0:
        form(p, [(-6.4, .4), (-3.6, -6.4), (5, -10.6), (14, -10), (21, -5.6), (25, -8.8), (32.4, -8.8), (36.8, -3.4), (36.6, 4.4), (31.6, 9), (24.6, 8.8), (20.6, 5.8), (13, 9.6), (4, 9.2), (-3.6, 6.4)])
        for y in (-3.8, .4, 4.4):
            ln(p, [(29.6, y), (35.6, y + .2)], 2.1, head=.4, tail=.1)
    else:
        form(p, [(-6.4, .4), (-3.6, -6.4), (5, -10.6), (14, -10), (21, -5.4), (26, -12), (30.4, -14.6), (32.6, -11.4), (30, -7), (38.6, -9.4), (40.4, -5.8), (33.4, -2.2), (42, -2), (42, 1.8), (33.6, 2.2),
                 (39.4, 5), (37.6, 8.6), (28, 7.6), (20.6, 5.6), (13, 9.6), (4, 9.2), (-3.6, 6.4)])
    ln(p, [(4, 4.4), (10, 5.8), (16, 3.8)], 2.4)
    return p


def stone(f, v):
    """What he throws: a lump with corners. The middle on (0, 0)."""
    p = pg(38, 18, 71 + v * 3, 18)
    d = [(0, 0), (1.2, -.8)][v]
    form(p, [(10.4, -2 + d[0]), (7, 7.6), (-2, 9.8 + d[1]), (-9.6, 5), (-10.2 + d[1], -3.4), (-4, -9.8), (5.4, -9 + d[0])], GRY, sharp=(0, 1, 2, 3, 4, 5, 6))
    ln(p, [(-5.4, -3.6), (-1.6, -5.8), (3.4, -4.6)], 2.2, WHT, .3, .5)
    return p


BOOK = {"slinger_head": (head, 3, 1, False), "slinger_upper": (upper, 1, 1, False), "slinger_fore": (fore, 2, 1, False), "slinger_stone": (stone, 1, 2, False)}
