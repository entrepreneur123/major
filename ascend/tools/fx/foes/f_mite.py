"""막내: the youngest of the triplets, let loose. Late as ever, out of breath, one tooth. 0 = running after them, 1 = he is about to bite (the
middle tone is in his mouth: red), 2 = he has bitten: all his teeth, 3 = out of breath, his tongue out. Legs and eyes are the
game's; the curl on his head is a drawing of its own: it swings after him."""
from foebase import *

K = .9


def body(f, v):
    p = pg(46, 42, 11 + v * 3 + f, 8)
    if f == 0:
        form(p, [(-9, -3.4), (-14, -9), (-14, -17), (-8, -23.6), (1, -25), (10, -22), (14.6, -14), (13, -6), (7, -3), (-1, -2.6)], WHT, 3.4, k=K)
        form(p, [(2, -9.8), (7.6, -11.4), (12, -9.4), (10.4, -5.4), (5, -5)], INK, 1.0, k=K)
        wet(p, [(5, -9.8), (8.6, -10.2), (8.4, -7.6), (5.6, -7.6)], WHT, (0, 1, 2, 3), k=K)
    elif f == 1:
        form(p, [(-9, -3.4), (-14, -9), (-14, -19), (-8, -26), (1, -28), (11, -25), (16, -17), (15, -7), (8, -3), (-1, -2.6)], WHT, 3.4, k=K)
        form(p, [(-1.6, -14.4), (8, -17), (17, -14), (15, -5.4), (8, -3.6), (1, -5.6)], GRY, 2.8, (0, 2), k=K)
        wet(p, [(2.6, -13.8), (6.4, -14.8), (6, -10.2)], WHT, (0, 1, 2), k=K)
        wet(p, [(9.4, -14.8), (13.8, -13.6), (11.4, -9.8)], WHT, (0, 1, 2), k=K)
    elif f == 2:
        form(p, [(-9, -3.2), (-14.6, -8), (-14, -15), (-7.4, -20.6), (2, -22), (12, -19.6), (17.6, -12.6), (16.4, -5.6), (9, -2.8), (-1, -2.6)], WHT, 3.4, k=K)
        form(p, [(1.4, -10.4), (9, -12), (16.6, -10), (15.2, -5), (8.4, -3.8), (2.2, -5)], WHT, 2.8, (0, 2), k=K)
        ln(p, [(2.4, -7.6), (9, -8.2), (15.6, -7.4)], 2.0, head=.04, tail=.04, k=K)
        ln(p, [(6.6, -11), (6.8, -4.6)], 2.0, head=.04, tail=.04, k=K)
        ln(p, [(11.6, -11), (11.4, -4.6)], 2.0, head=.04, tail=.04, k=K)
    else:
        form(p, [(-10, -3), (-15, -9), (-14, -17), (-7.6, -23), (1, -24.4), (10, -21.6), (14.8, -14), (13.6, -5.6), (7, -2.8), (-1, -2.4)], WHT, 3.4, k=K)
        form(p, [(2, -11), (8, -12.4), (13, -10.6), (11.8, -5.6), (6.4, -4.6), (2.6, -6.6)], INK, 1.0, k=K)
        form(p, [(5.4, -8), (10.6, -8), (11.6, -2.4), (8.6, .4), (5.6, -2)], GRY, 2.2, k=K)
    return p


def curl(f, v):
    """It grows out of the middle of the page."""
    p = pg(26, 17, 14, 7)
    ln(p, [(0, 1.5), (-1.6, -7), (3, -11), (7, -8.6), (4.6, -5.6)], 2.8, head=.04, tail=.3, k=K)
    return p


BOOK = {"mite": (body, 4, 1, False), "mite_curl": (curl, 1, 1, False)}
