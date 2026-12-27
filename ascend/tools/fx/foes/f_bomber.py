"""조마조마: a bomb who knows what he is and cannot bear it. Black iron, a big white shine, eyes like saucers. Frame 1 is the same bomb in
the game's middle tone: red while his fuse burns, white on the frames he is struck. Lip, hands and sweat are things of their own (the
game makes them shake); legs, arms and the fuse are the game's lines."""
from foebase import *


def body(f, v):
    p = pg(56, 62, 11 + v * 3)
    ink = f == 0
    form(p, [(-9, -46), (-8, -52.5), (0, -54.5), (7, -53), (8, -46), (0, -43)], GRY, 3.2, (1, 3))                    # the cap
    form(p, [(20, -29), (17.5, -18), (9, -11.5), (-3, -10.5), (-14, -14.5), (-20, -25), (-19, -36), (-11, -45), (1, -47.5), (12.5, -44), (18.6, -37)], INK if ink else GRY, LINE)
    wet(p, [(-14.5, -29), (-13.5, -36), (-7, -41.5), (-4.4, -40), (-9.6, -34.4), (-11.4, -28.4)], WHT)               # the shine
    return p


def lip(f, v):
    """A mouth that is about to cry: white, for a face of iron."""
    p = pg(24, 10, 31 + v, 10)
    pts = [[(-7.5, 2), (-4, -2), (0, 1.6), (4, -2.4), (7.5, 1.6)], [(-7.5, .6), (-4, 2.6), (0, -2), (4, 2.2), (7.5, -.6)], [(-7, 2.6), (-3, -1.4), (1, .4), (4.4, -1.4), (7.4, 3)]][v]
    p.stroke(P(p, pts), 3.0 * U, WHT, .12, .16, n=50)
    return p


def hand(f, v):
    """A mitten."""
    p = pg(24, 12, 41, 12)
    form(p, [(-6, -2), (-3, -6.4), (3, -6), (6.4, -1), (4, 5), (-2, 6), (-5.6, 3)], WHT, 3.0)
    ln(p, [(-1, 1.5), (2.4, .4), (3.4, -2.4)], 2.0)
    return p


def sweat(f, v):
    p = pg(20, 12, 51, 12)
    form(p, [(0, -8), (3.4, -1), (3.8, 3), (0, 6), (-3.8, 3), (-3.4, -1)], WHT, 2.6, (0,))
    return p


BOOK = {"bomber": (body, 2, 1, False), "bomber_lip": (lip, 1, 3, False), "bomber_hand": (hand, 1, 1, False), "bomber_sweat": (sweat, 1, 1, False)}
