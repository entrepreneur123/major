"""뒤통수: you only ever see the back of his head: the crown, two ears, the knot of his scarf. When he strikes he turns round, and there are
the eyes. (0, 0) = the middle of the head, the knot, the fist."""
from foebase import *


SKULL = [(14.2, -1.4), (13, 7), (7.4, 13.4), (-1, 14.6), (-8.6, 12.4), (-13.6, 6), (-14.6, -2.6), (-10.6, -11.4), (-1, -15.4), (9, -12.6)]


def head(f, v):
    """0 from behind · 1 half round, coming about · 2 the face: a fringe, the scarf over the nose"""
    p = pg(56, 26, 141 + f * 3 + v, 24)
    for s in (-1, 1) if f != 1 else (-1,):                    # the ears stick out on both sides: that is what makes it a back of a head
        form(p, [(s * 12, -4), (s * 18, -5.6), (s * 19.8, .4), (s * 16, 6), (s * 11.6, 4)], WHT, 3.4)
    form(p, SKULL, GRY)
    if f == 0:
        # cropped hair down to the nape, and the crown it turns round
        wet(p, [(12.6, 7), (9.4, 8), (5.6, 5.8), (.4, 9), (-4.6, 6), (-9.2, 7.6), (-13, 6.4), (-8.6, 12.4), (-1, 14.6), (7.4, 13.4)], WHT, (0, 2, 4, 6))
        ln(p, [(-.6, -4), (1.6, -5), (2.8, -2.4), (-.4, -.2), (-4.2, -2.6), (-3.2, -7.6), (2, -9), (6.8, -5.4), (6.4, .6), (1, 3.4)], 2.7, head=.1, tail=.6, n=120)
    elif f == 1:
        wet(p, [(9.4, -12.2), (6.2, -6), (7.2, -1), (2.8, 2.4), (.6, 8.4), (-6, 7), (-13, 6.4), (-8.6, 12.4), (-1, 14.6), (7.4, 13.4), (13, 7), (14.2, -1.4)], WHT, (0, 2, 4, 6))
        ln(p, [(-8, -3), (-6.6, -8), (-1.6, -10), (2.4, -8)], 2.5, head=.2, tail=.5)
    else:
        wet(p, [(14, -3.4), (9.4, -6.6), (6, -4.2), (2, -7.6), (-2.4, -4.4), (-6.8, -7.2), (-14.4, -3.4), (-13.4, 6), (0, 9), (13, 7)], WHT, (0, 2, 4, 6))
        form(p, [(14, 3.8), (12.6, 8.6), (6.6, 13.8), (-1, 15), (-8, 13), (-12.8, 8), (-13.8, 3.4), (-6, 5.8), (0, 5), (7, 6)], INK, .8, (0, 6))
    ln(p, [(-1.6, -15), (-.6, -20.4), (4, -23)] if f != 1 else [(-1.6, -15), (-3.8, -20.4), (-1.6, -23.4)], 2.9, head=.1, tail=.6)      # a hair that never lies down
    return p


def scarf(f, v):
    """The two ends of the scarf, streaming to the left of their knot."""
    p = pg(96, 24, 151 + f, 24)
    d = [(0, 0, 0), (-4, 3, -5), (3.6, -4, 4)][f]
    form(p, [(2, -2.6), (-12, -7 + d[0] * .6), (-24, -4 + d[1]), (-39, -10 + d[2]), (-41.6, -3 + d[2]), (-25, 3.6 + d[1]), (-12, -.4 + d[0] * .6), (2, 2)], INK, .8, (3, 4))
    form(p, [(1, 0), (-10, 3 - d[0] * .5), (-20, 9 - d[1]), (-31, 8 - d[2]), (-31.4, 14.4 - d[2]), (-19, 15.6 - d[1]), (-9, 9 - d[0] * .5), (1, 4)], INK, .8, (3, 4))
    form(p, [(4.6, -2), (3.6, 4), (-1.6, 4.8), (-4.4, 0), (-1, -4.4)], WHT, 3.2)
    return p


def dagger(f, v):
    """Short and broad. The fist on (0, 0), the point to the right."""
    p = pg(76, 14, 161, 14)
    form(p, [(6, -5), (18, -5.4), (31, .2), (18, 5.2), (6, 4.8)], WHT, 3.3, (0, 2, 4))
    ln(p, [(9, -.2), (22, 0)], 2.0, GRY, .2, .5)
    limb(p, [(5.4, -8), (5.8, 8)], 4.2)
    limb(p, [(-6.4, 0), (4, 0)], 5.2)
    return p


BOOK = {"stalker_head": (head, 3, 1, False), "stalker_scarf": (scarf, 3, 1, False), "stalker_dagger": (dagger, 1, 1, False)}
