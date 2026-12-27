"""대포거북: a turtle who was never quick, and then a cannon grew out of his shell. He could not care less. Shell, head, leg and barrel are
drawings of their own: he pulls the first two in when it goes off. The middle tone is the barrel."""
from foebase import *


def shell(f, v):
    p = pg(92, 58, 11 + v * 5)
    j = [0, .7][v]
    ln(p, [(-31, -15), (-38, -12), (-42, -7)], 5.0, head=.02, tail=.7)                                             # tail
    form(p, [(-14, -42), (-12, -50), (-3, -52), (6, -50), (8, -42)], WHT, LINE, (0, 4))                             # the shell has grown up round the barrel
    form(p, [(34, -18), (32, -11.6), (18, -9.6), (0, -9), (-18, -9.6), (-32, -11.6), (-35, -18), (-31, -29 - j), (-21, -39.6), (-8, -45), (5, -45.4), (19, -40 - j), (30, -29)])
    ln(p, [(-34, -19), (-17, -17), (0, -16.4), (17, -17), (33, -19)], 3.2, head=.06, tail=.08)                      # the rim
    form(p, [(-9, -38.6), (9, -38.8), (15.4, -30), (9.4, -21.6), (-9.6, -21.6), (-15.6, -30)], WHT, 2.4, (0, 1, 2, 3, 4, 5))       # the middle plate
    ln(p, [(-15, -30), (-21, -30.6), (-29, -29)], 2.8, head=.05)
    ln(p, [(16, -30), (22, -30.6), (29, -29)], 2.8, head=.05)
    return p


def shell_front(f, v):
    """The same shell coming straight at you: half way round when he turns."""
    p = pg(92, 58, 21)
    form(p, [(-12, -42), (-10, -50), (-1, -52), (8, -50), (11, -42)], WHT, LINE, (0, 4))
    form(p, [(28, -18), (26, -11.6), (15, -9.4), (0, -9), (-15, -9.4), (-26, -11.6), (-28, -18), (-25.4, -29), (-18, -39.4), (-6, -45), (7, -45), (18.6, -39.6), (25.6, -29)])
    ln(p, [(-27, -19), (-14, -16.8), (0, -16.2), (14, -16.8), (27, -19)], 3.2, head=.06, tail=.08)
    ln(p, [(-12, -44), (-15, -33), (-13, -24)], 2.8, head=.05)
    ln(p, [(13, -43.6), (15.4, -33), (13.4, -24)], 2.8, head=.05)
    return p


def head_front(f, v):
    """... and his head, from the front. (0, 0) = the middle of the neck."""
    p = pg(40, 32, 33, 26)
    form(p, [(-7.4, 5), (-12.6, -2.4), (-13, -11), (-7, -18.4), (1, -19.6), (8.6, -17.6), (13.2, -10), (12, -1.6), (6.8, 5), (0, 6.2)])
    ln(p, [(-6.6, .2), (0, .8), (6.6, -.6)], 2.8, head=.05, tail=.05)
    dab(p, -2.4, -5.4, 1.1)
    dab(p, 2.6, -5.6, 1.1)
    return p


def head(f, v):
    """Sticks out of the front of the shell: its page's (0, 0) is where the neck goes in."""
    p = pg(84, 26, 31, 14)
    form(p, [(-12, -5.6), (2, -6.4), (8, -14), (17, -19.4), (28, -17.4), (33.6, -9.6), (31, -2.4), (22, .4), (12, 1.4), (6, 6), (-12, 6.4)])
    ln(p, [(32, -6.6), (25, -4), (18, -6)], 2.8, head=.05)
    dab(p, 29.6, -12, 1.2)
    ln(p, [(1, -2), (3.4, 1.4), (2, 4.4)], 2.4)
    return p


def leg(f, v):
    p = pg(32, 25, 41, 10)
    form(p, [(-6.6, -17), (-7.6, -6), (-7, -.4), (3, 0), (8.6, -1.4), (8, -6.4), (6.6, -17)])
    ln(p, [(1.4, -4.4), (2.2, -.4)], 2.2, head=.1, tail=.1)
    ln(p, [(5, -4.6), (5.8, -.8)], 2.2, head=.1, tail=.1)
    return p


def tube(f, v):
    """The barrel, its breech on (0, 0), pointing right."""
    p = pg(116, 20, 51, 20)
    form(p, [(-8, -6), (-3, -10.6), (12, -10.4), (28, -8.4), (38, -9), (43, -13), (48, -12), (49.4, 0), (48, 12.4), (43, 13.2), (38, 9.2), (28, 8.6), (12, 10.6), (-3, 10.6), (-8, 6)], GRY, LINE, (5, 9))
    ln(p, [(9, -9), (11, 0), (9, 9.4)], 3.0, head=.05, tail=.05)
    ln(p, [(37, -8), (39, 0), (37, 8.2)], 3.0, head=.05, tail=.05)
    form(p, [(46.4, -7.6), (49, -4.4), (49.6, 0), (49, 4.6), (46.4, 7.8), (44.6, 4), (44.2, 0), (44.6, -4)], INK, .8)
    wet(p, [(14, -6.6), (24, -5.4), (31, -5), (31, -2.6), (23, -2.8), (14, -3.4)], WHT)
    return p


def hot(f, v):
    """The mouth when the next shell sits in it."""
    p = pg(24, 18, 61, 18)
    form(p, [(0, -8.6), (4.4, -5), (5.4, 0), (4.4, 5.4), (0, 8.8), (-3, 4.6), (-3.8, 0), (-3, -4.6)], GRY, 3.0)
    return p


BOOK = {"mortar": (shell, 1, 2, False), "mortar_head": (head, 1, 1, False), "mortar_leg": (leg, 1, 1, False), "mortar_tube": (tube, 1, 1, False),
        "mortar_hot": (hot, 1, 1, False), "mortar_front": (shell_front, 1, 1, False), "mortar_face": (head_front, 1, 1, False)}
